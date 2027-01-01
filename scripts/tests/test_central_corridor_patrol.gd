extends SceneTree
## Last Signal — central_corridor patrol robot «گشت‌زن» tests.
## Run under Xvfb. Exit 0 = all pass.
##
## Covers: presence in standalone + assembled level (dual sync),
## fixed-route patrol, radar-pulse investigation, chase with long
## telegraph and gentle damage, spawn safe zone, and the door
## limitation (robot never leaves corridor floor).

const TestLib := preload("res://scripts/tests/test_lib.gd")
const PLAY_SCENE := "res://scenes/levels/rooms/central_corridor/play_central_corridor.tscn"
const REASSEMBLED_SCENE := "res://scenes/levels/level_01_reassembled.tscn"
const MapData := preload("res://scripts/levels/rooms/central_corridor/ship_map_data_central_corridor.gd")

var t = TestLib.new()


func _initialize() -> void:
	await run_tests()
	quit(t.report("test_central_corridor_patrol"))


func _wait_physics(frames: int) -> void:
	for i in frames:
		await physics_frame


func _on_floor(point: Vector2) -> bool:
	var inside := false
	for poly in MapData.floor_polygons():
		if Geometry2D.is_point_in_polygon(point, poly):
			inside = true
	if not inside:
		return false
	for poly in MapData.hole_polygons():
		if Geometry2D.is_point_in_polygon(point, poly):
			return false
	return true


func run_tests() -> void:
	# --- Standalone corridor: robot present and patrolling ---
	t.begin("standalone patrol")
	var play: Node2D = load(PLAY_SCENE).instantiate()
	root.add_child(play)
	await _wait_physics(10)
	var robots := get_nodes_in_group("central_corridor_patrol")
	t.size_eq(robots, 1, "exactly one patrol robot standalone")
	var robot: CharacterBody2D = robots[0] if robots.size() == 1 else null
	var player: CharacterBody2D = get_first_node_in_group("player")
	t.exists(robot, "patrol robot exists")
	t.exists(player, "player exists")
	if robot == null or player == null:
		return
	var combat: Node = robot.combat
	t.exists(combat, "combat system wired")
	t.eq(robot.state_name(), "patrol", "starts patrolling (player in safe zone)")
	var start_pos := robot.global_position
	await _wait_physics(150)  # 2.5 s of patrol
	t.gt(robot.global_position.distance_to(start_pos), 60.0,
		"patrol robot moves along its route")
	t.truthy(_on_floor(robot.global_position), "robot stays on corridor floor")
	t.eq(combat.player_health, 100.0, "no damage while player in safe zone")

	# --- Radar pulse investigation ---
	t.begin("radar investigation")
	player.global_position = Vector2(360, 382) * 3.0
	player.velocity = Vector2.ZERO
	await _wait_physics(5)
	player.pulse_emitted.emit(player.global_position, 160.0)
	await _wait_physics(5)
	t.gte(robot.pulses_heard, 1, "robot heard the radar pulse")
	t.truthy(robot.state_name() in ["suspicious", "chase"],
		"robot investigates pulse origin (state=%s)" % robot.state_name())

	# --- Chase, telegraph, gentle damage ---
	t.begin("chase and telegraph")
	# Open lane, player east of robot inside vision but outside the
	# safe zone; stationary player must get a long warning first.
	robot.global_position = Vector2(760, 360) * 3.0
	robot.velocity = Vector2.ZERO
	player.global_position = Vector2(860, 360) * 3.0
	player.velocity = Vector2.ZERO
	var saw_telegraph := false
	var frames := 0
	while frames < 420 and combat.player_health >= 100.0:
		await physics_frame
		frames += 1
		if robot.is_attacking():
			saw_telegraph = true
	t.truthy(saw_telegraph, "attack is telegraphed before firing")
	t.gte(robot.telegraphs_started, 1, "telegraph started")
	t.gte(robot.shots_fired, 1, "robot fired after telegraph")
	t.truthy(combat.player_health < 100.0, "stationary player took damage")
	t.gte(combat.player_health, 84.0,
		"damage is gentle (at most two 8-damage hits, hp=%s)"
		% combat.player_health)
	t.truthy(combat.sounds_played.has("warning"),
		"audible warning played")
	t.truthy(combat.sounds_played.has("laser"), "laser sound played")

	# --- Safe zone: robot will not enter or fire into spawn ---
	t.begin("safe zone")
	player.global_position = Vector2(520, 350) * 3.0
	player.velocity = Vector2.ZERO
	robot.global_position = Vector2(620, 350) * 3.0
	robot.velocity = Vector2.ZERO
	var hp_before: float = combat.player_health
	await _wait_physics(180)
	t.eq(combat.player_health, hp_before, "no damage inside safe zone")
	t.gte(robot.global_position.distance_to(Vector2(520, 350) * 3.0),
		85.0, "robot stays out of safe zone")
	t.truthy(robot.state_name() != "chase",
		"robot does not chase into safe zone")

	# --- Door limitation: investigation outside the room is clamped ---
	t.begin("door limitation")
	player.global_position = Vector2(520, 350) * 3.0
	robot.global_position = Vector2(310, 360) * 3.0
	robot.velocity = Vector2.ZERO
	robot.on_radar_pulse(Vector2(180, 345) * 3.0, 160.0)  # pilot cabin side
	await _wait_physics(180)
	t.truthy(_on_floor(robot.global_position),
		"robot never leaves corridor floor toward a door")
	play.queue_free()
	await process_frame
	await process_frame

	# --- Assembled level: same robot, exactly once (dual sync) ---
	t.begin("assembled level")
	var level: Node2D = load(REASSEMBLED_SCENE).instantiate()
	root.add_child(level)
	await _wait_physics(15)
	var assembled := get_nodes_in_group("central_corridor_patrol")
	t.size_eq(assembled, 1, "exactly one patrol robot in assembled level")
	if assembled.size() == 1:
		t.truthy(_on_floor(assembled[0].global_position),
			"assembled robot on corridor floor")
		t.exists(assembled[0].combat, "assembled combat wired")
	level.queue_free()
	await process_frame
