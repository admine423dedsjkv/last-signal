extends SceneTree
## Last Signal — every room's own patrol robot (director msg 1626).
## Run under Xvfb. Exit 0 = all pass.
##
## Covers: exactly one patrol per room in the assembled level and in
## standalone play (dual sync), patrol routes on room floor outside
## safe zones, per-variant special power/limitation smoke checks
## (nurse stutter, furnace dormant->wake, analyst dodge, shadow
## pulse-flee, jammer pulse, commander inert silence), and the
## ship-wide max-one-attacker lock.

const TestLib := preload("res://scripts/tests/test_lib.gd")
const REASSEMBLED_SCENE := "res://scenes/levels/level_01_reassembled.tscn"

const ROOMS := [
	"medical_wing", "central_corridor", "engine_room", "laboratory",
	"pilot_cabin", "communications", "command_center",
]

var t = TestLib.new()


func _initialize() -> void:
	await run_tests()
	quit(t.report("test_room_patrols"))


func _wait_physics(frames: int) -> void:
	for i in frames:
		await physics_frame


func _on_floor(point: Vector2, map_data) -> bool:
	var inside := false
	for poly in map_data.floor_polygons():
		if Geometry2D.is_point_in_polygon(point, poly):
			inside = true
	if not inside:
		return false
	for poly in map_data.hole_polygons():
		if Geometry2D.is_point_in_polygon(point, poly):
			return false
	return true


func run_tests() -> void:
	# --- Routes: on floor, outside safe zone (all 7 rooms) ---
	for room in ROOMS:
		t.begin("route: " + room)
		var data = load("res://scripts/levels/rooms/%s/enemy_variant_data_%s.gd"
			% [room, room])
		var map_data = load(
			"res://scripts/levels/rooms/%s/ship_map_data_%s.gd" % [room, room])
		var safe: Vector2 = data.SAFE_POINT_IMAGE * 3.0
		var safe_radius := float(data.VARIANT["safe_zone_radius"])
		var points: Array[Vector2] = []
		for p in data.PATROL_POINTS_IMAGE:
			points.append(p * 3.0)
		t.gte(points.size(), 1, "patrol route exists")
		for i in points.size():
			t.truthy(_on_floor(points[i], map_data),
				"waypoint %d on room floor" % i)
			t.gte(points[i].distance_to(safe), safe_radius,
				"waypoint %d outside safe zone" % i)
			var q := points[(i + 1) % points.size()]
			var leg_ok := true
			for step in range(1, 20):
				if not _on_floor(points[i].lerp(q, float(step) / 20.0),
						map_data):
					leg_ok = false
			t.truthy(leg_ok, "patrol leg %d stays on floor" % i)
		t.truthy(_on_floor(data.START_POINT_IMAGE * 3.0, map_data),
			"start point on room floor")

	# --- Assembled level: exactly one patrol per room ---
	t.begin("assembled presence")
	var level: Node2D = load(REASSEMBLED_SCENE).instantiate()
	root.add_child(level)
	await _wait_physics(20)
	var robots := {}
	for room in ROOMS:
		var found := get_nodes_in_group(room + "_patrol")
		t.size_eq(found, 1, room + ": exactly one patrol in assembled level")
		if found.size() == 1:
			robots[room] = found[0]
			t.exists(found[0].combat, room + ": patrol system wired")
			t.exists(found[0].brain, room + ": patrol brain wired")
	var player: CharacterBody2D = get_first_node_in_group("player")
	t.exists(player, "player exists in assembled level")
	if robots.size() < ROOMS.size() or player == null:
		return

	# --- Commander: inert silence at the transmit console ---
	t.begin("commander inert")
	var commander: CharacterBody2D = robots["command_center"]
	t.truthy(commander.is_inert(), "commander is inert")
	var commander_pos := commander.global_position
	player.global_position = commander_pos + Vector2(120, 0)
	player.velocity = Vector2.ZERO
	await _wait_physics(150)
	t.eq(commander.global_position, commander_pos, "commander never moves")
	t.eq(commander.shots_fired, 0, "commander never attacks")
	t.eq(commander.telegraphs_started, 0, "commander never telegraphs")

	# --- Furnace: dormant until wake, then patrols ---
	t.begin("furnace dormant/wake")
	var furnace: CharacterBody2D = robots["engine_room"]
	t.truthy(furnace.is_dormant(), "furnace starts dormant (no power)")
	var furnace_pos := furnace.global_position
	await _wait_physics(90)
	t.eq(furnace.global_position, furnace_pos, "dormant furnace does not move")
	furnace.wake()
	t.truthy(not furnace.is_dormant(), "furnace wakes on power")
	player.global_position = Vector2(475, 503) * 3.0  # medical safe point
	player.velocity = Vector2.ZERO
	await _wait_physics(240)
	t.gt(furnace.global_position.distance_to(furnace_pos), 30.0,
		"awake furnace patrols")

	# --- Nurse: broken-turn stutter freezes her periodically ---
	t.begin("nurse stutter")
	var nurse: CharacterBody2D = robots["medical_wing"]
	var stutter_before: int = nurse.special_activations
	var frames := 0
	while frames < 600 and nurse.special_activations <= stutter_before:
		await physics_frame
		frames += 1
	t.gt(nurse.special_activations, stutter_before,
		"nurse stutter freeze happens (limitation)")

	# --- Shadow: radar pulse makes it flee, not investigate ---
	t.begin("shadow pulse-flee")
	var shadow: CharacterBody2D = robots["pilot_cabin"]
	player.global_position = shadow.global_position + Vector2(150, 0)
	player.velocity = Vector2.ZERO
	await _wait_physics(5)
	var flee_before: int = shadow.special_activations
	shadow.on_radar_pulse(player.global_position, 160.0)
	t.gt(shadow.special_activations, flee_before,
		"shadow flees the radar pulse (limitation)")

	# --- Analyst: capped dodge on player fire ---
	t.begin("analyst dodge")
	var analyst: CharacterBody2D = robots["laboratory"]
	var dodges_before: int = analyst.special_activations
	for i in 40:
		analyst.set("_dodge_cooldown_left", 0.0)
		analyst.on_player_fired(analyst.global_position)
	t.gt(analyst.special_activations, dodges_before,
		"analyst dodges player fire (special power)")
	t.gte(analyst.get("_shots_seen"), 40, "analyst counts player shots")

	# --- Jammer: periodic jamming pulse while player in room ---
	t.begin("jammer pulse")
	var jammer: CharacterBody2D = robots["communications"]
	player.global_position = Vector2(1110, 352) * 3.0
	player.velocity = Vector2.ZERO
	jammer.set("_special_timer", 0.05)
	await _wait_physics(30)
	t.gte(jammer.combat.jam_pulses, 1, "jammer emits jamming pulse")

	# --- Max one attacker: a telegraphing robot blocks the others ---
	t.begin("single attacker lock")
	var corridor: CharacterBody2D = robots["central_corridor"]
	corridor.set("_telegraph", 5.0)
	player.global_position = analyst.global_position + Vector2(200, 0)
	player.velocity = Vector2.ZERO
	analyst.set("_state", 2)  # CHASE
	analyst.set("_lock_time", 5.0)
	analyst.set("_attack_timer", 0.0)
	var telegraphs_before: int = analyst.telegraphs_started
	await _wait_physics(30)
	t.eq(analyst.telegraphs_started, telegraphs_before,
		"second robot holds fire while another telegraphs")
	corridor.set("_telegraph", 0.0)
	level.queue_free()
	await process_frame
	await process_frame

	# --- Standalone: exactly one patrol in each room's play scene ---
	for room in ROOMS:
		t.begin("standalone: " + room)
		var play: Node2D = load(
			"res://scenes/levels/rooms/%s/play_%s.tscn" % [room, room]
		).instantiate()
		root.add_child(play)
		await _wait_physics(15)
		t.size_eq(get_nodes_in_group(room + "_patrol"), 1,
			room + ": exactly one patrol standalone")
		play.queue_free()
		await process_frame
		await process_frame
