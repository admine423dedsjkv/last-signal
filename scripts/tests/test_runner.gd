extends SceneTree
## Last Signal — headless test runner for the still-valid legacy checks.
##
## 2026-12-22 rewrite/retire pass: this suite used to carry 117 tests
## written for the pre-Orion level_01 (consoles, towers, breaker/wire/fuse
## puzzles, hidden caches, SecurityRobot/ScannerRobot patrols, the
## Level01Enemy FSM, crate navigation). That content is gone, and 62 of
## those tests were failing (89 assertion failures) on upstream main.
## The 62 were removed from here:
##   * 17 rewritten against the current architecture in
##     scripts/tests/test_level_current.gd
##   * 45 retired with an individual reason in
##     scripts/tests/retired/RETIRED.md; their original code is archived in
##     scripts/tests/retired/test_legacy_level_suite.gd (never run)
## The 55 tests that still describe the shipped game stay here unchanged.
## All suites: bash scripts/tests/run_all_tests.sh
## Pattern: awesome-gamedev-agent-skills godot-gdscript-headless-testing.
## Run: godot --path . --script res://scripts/tests/test_runner.gd
## Exit code 0 = all pass, 1 = any failure. No bare assert() (it hangs the run).

var passed := 0
var failed := 0


func _initialize() -> void:
	await run_tests()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func assert_true(value: bool, label: String) -> void:
	assert_eq(value, true, label)


func run_tests() -> void:
	await process_frame
	for t in ["test_input_actions_exist", "test_compute_velocity", "test_player_stack_heading_angles", "test_level_loads_camera_limits", "test_player_moves_and_wall_blocks", "test_diagonal_speed_capped", "test_player_stops_and_is_moving", "test_interact_action_exists", "test_floor_variation", "test_door_toggle", "test_radar_action_exists", "test_pulse_cooldown_and_signal", "test_hud_radar_status", "test_battery_drains", "test_radar_costs_battery", "test_radar_blocked_when_battery_low", "test_transmit_blocked_early", "test_main_menu_loads", "test_pause_menu_toggles", "test_pause_stops_player", "test_audio_manager_generates_sounds", "test_fx_ring_frees_itself", "test_hud_flash", "test_battery_bar_red_when_low", "test_effect_spam_stress", "test_radar_investigates_inside_radius", "test_radar_ignores_outside_radius", "test_radar_boundary_investigates", "test_radar_does_not_interrupt_chase", "test_radar_multiple_enemies_by_distance", "test_ambient_has_no_fade", "test_sfx_still_fade", "test_ambient_pause_resume_volume", "test_enemy_no_grid_fallback", "test_area_wall_blocks_except_doorway", "test_radar_reveals_with_line_of_sight", "test_radar_blocked_by_alcove_wall", "test_minimap_action_exists", "test_minimap_in_hud", "test_minimap_world_to_map", "test_minimap_tracks_player", "test_minimap_toggle", "test_minimap_area_label", "test_wall_texture_file", "test_wall_texture_applied", "test_persian_font_file", "test_mission_stage_accessor", "test_help_screen_loads", "test_main_menu_help_button", "test_pause_menu_help_button", "test_battery_reserve_prevents_softlock", "test_battery_recovers_to_reserve", "test_menu_backdrop_animates", "test_stack_slices_vary_with_height", "test_stunned_robot_cannot_catch"]:
		# A failed pause test must not leave the tree paused: physics
		# frames stop while paused, and later tests await them.
		paused = false
		# await works for sync and async test functions alike; a test that
		# aborts on a runtime error yields null instead of true.
		var v = await call(t)
		if v == true:
			passed += 1
			print("PASS %s" % t)
		else:
			failed += 1
			push_error("FAIL %s: did not return true (runtime error?)" % t)


func test_input_actions_exist() -> bool:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		assert_true(InputMap.has_action(action), "input action exists: " + action)
	return true


func test_compute_velocity() -> bool:
	var script: GDScript = load("res://scripts/characters/player.gd")
	assert_eq(script.compute_target_velocity(Vector2(1, 0), 200.0), Vector2(200, 0), "velocity right")
	assert_eq(script.compute_target_velocity(Vector2(0, -1), 200.0), Vector2(0, -200), "velocity up")
	assert_eq(script.compute_target_velocity(Vector2.ZERO, 200.0), Vector2.ZERO, "velocity zero")
	return true


## Orion map (2026-11-30 rewrite): the world is 3840x2160 now, and there
## is no TileMapLayer floor by design — the flat ship_map.png render +
## polygon collision replaced the tile floor. So this test asserts the new
## camera limits and that no Floor node exists, instead of the old 80x58
## tile grid and 1280x928 limits.
func test_level_loads_camera_limits() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	assert_true(level.get_node_or_null("Floor") == null, "no TileMapLayer floor on the ship map (flat render by design)")
	var player: CharacterBody2D = level.get_node("Player")
	assert_true(player != null, "level has Player")
	var camera: Camera2D = player.get_node("Camera2D")
	assert_eq(camera.limit_left, 0, "camera limit_left 0")
	assert_eq(camera.limit_top, 0, "camera limit_top 0")
	assert_eq(camera.limit_right, 3840, "camera limit_right 3840")
	assert_eq(camera.limit_bottom, 2160, "camera limit_bottom 2160")
	level.queue_free()
	return true


func test_diagonal_speed_capped() -> bool:
	var script: GDScript = load("res://scripts/characters/player.gd")
	var diagonal: Vector2 = Vector2(1, 1).normalized()
	var v: Vector2 = script.compute_target_velocity(diagonal, 200.0)
	assert_true(absf(v.length() - 200.0) < 0.01, "diagonal speed capped at 200")
	return true


func test_player_stops_and_is_moving() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	Input.action_press("move_right")
	for i in 20:
		await physics_frame
	assert_true(player.is_moving, "player is_moving while walking")
	Input.action_release("move_right")
	for i in 40:
		await physics_frame
	assert_true(player.velocity.length() < 1.0, "player fully stops after release")
	assert_true(not player.is_moving, "player is_moving false after stop")
	level.queue_free()
	return true


func test_interact_action_exists() -> bool:
	assert_true(InputMap.has_action("interact"), "action interact exists")
	assert_true(InputMap.action_get_events("interact").size() > 0, "interact has a key event")
	return true


func test_floor_variation() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var ship: Sprite2D = level.get_node("ShipMap")
	var ship_tex: Texture2D = load("res://assets/sprites/environment/ship_map.png")
	assert_true(ship != null, "ship render present")
	assert_true(ship.texture == ship_tex, "ship render uses ship_map.png")
	assert_eq(ship_tex.get_width(), 3840, "ship render is 3840 px wide")
	assert_eq(ship_tex.get_height(), 2160, "ship render is 2160 px tall")
	var map_data: GDScript = load("res://scripts/levels/ship_map_data.gd")
	var outlines: Array = map_data.polygons(false)
	var holes: Array = map_data.polygons(true)
	var walls: Node = level.get_node_or_null("ShipWalls")
	assert_true(walls != null, "ship walls built")
	if walls == null:
		level.queue_free()
		return true
	var shapes: Array[CollisionPolygon2D] = []
	for child in walls.get_children():
		if child is CollisionPolygon2D:
			shapes.append(child)
	assert_eq(shapes.size(), outlines.size() + holes.size(), "one collision outline per traced polygon")
	var matched := 0
	for shape in shapes:
		for poly in outlines + holes:
			if shape.polygon == poly:
				matched += 1
				break
	assert_eq(matched, shapes.size(), "every collision outline matches a traced polygon")
	level.queue_free()
	return true


func test_door_toggle() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	# AutoDoor6 guards the Medical Wing (world 1254,1224); the player
	# starts at the spawn, far outside its sensor.
	var door: StaticBody2D = level.get_node("AutoDoor6")
	var shape: CollisionShape2D = door.get_node("CollisionShape2D")
	assert_true(not door.is_open, "auto door starts closed")
	assert_true(not shape.disabled, "door collision enabled while closed")
	player.global_position = Vector2(1254, 1150)
	player.velocity = Vector2.ZERO
	for i in 5:
		await physics_frame
	assert_true(door.is_open, "auto door opens for the player in sensor range")
	assert_true(shape.disabled, "door collision disabled while open")
	player.global_position = Vector2(1560, 1050)
	player.velocity = Vector2.ZERO
	for i in 40:
		await physics_frame
	assert_true(not door.is_open, "auto door closes after the player leaves")
	assert_true(not shape.disabled, "door collision enabled while closed")
	level.queue_free()
	return true


func test_radar_action_exists() -> bool:
	assert_true(InputMap.has_action("radar_pulse"), "action radar_pulse exists")
	assert_true(InputMap.action_get_events("radar_pulse").size() > 0, "radar_pulse has a key event")
	return true


func test_pulse_cooldown_and_signal() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	var fired: Array = []
	player.pulse_emitted.connect(func(origin: Vector2, radius: float) -> void: fired.append([origin, radius]))
	Input.action_press("radar_pulse")
	for i in 3:
		await physics_frame
	Input.action_release("radar_pulse")
	assert_eq(player.pulses_emitted, 1, "first pulse emitted")
	assert_eq(fired.size(), 1, "pulse_emitted signal fired once")
	assert_eq(fired[0][1], 160.0, "pulse signal carries max radius 160")
	Input.action_press("radar_pulse")
	for i in 3:
		await physics_frame
	Input.action_release("radar_pulse")
	assert_eq(player.pulses_emitted, 1, "second pulse blocked during cooldown")
	player._pulse_cooldown_remaining = 0.0
	Input.action_press("radar_pulse")
	for i in 3:
		await physics_frame
	Input.action_release("radar_pulse")
	assert_eq(player.pulses_emitted, 2, "pulse emits again after cooldown reset")
	level.queue_free()
	return true


func test_hud_radar_status() -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	var hud: CanvasLayer = main.get_node("HUD")
	var radar_label: Label = hud.get_node("RadarLabel")
	var player: CharacterBody2D = main.get_node("Level01/Player")
	for i in 3:
		await physics_frame
	assert_true(radar_label.text.contains("آماده"), "HUD radar status starts ready")
	Input.action_press("radar_pulse")
	for i in 3:
		await physics_frame
	Input.action_release("radar_pulse")
	assert_true(radar_label.text.contains("شارژ"), "HUD radar status shows recharging after pulse")
	player._pulse_cooldown_remaining = 0.0
	for i in 3:
		await physics_frame
	assert_true(radar_label.text.contains("آماده"), "HUD radar status returns to ready")
	main.queue_free()
	return true


# Enemy FSM states (must match security_robot.gd enum order).
const E_PATROL := 0
const E_INVESTIGATE := 1
const E_CHASE := 2


func test_battery_drains() -> bool:
	await _free_leaked_levels()
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	for i in 60:
		await physics_frame
	assert_true(player.battery > 99.2 and player.battery < 99.8, "battery drains 0.5/s (got %s)" % player.battery)
	level.queue_free()
	return true


func test_radar_costs_battery() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.battery = 100.0
	Input.action_press("radar_pulse")
	for i in 3:
		await physics_frame
	Input.action_release("radar_pulse")
	assert_eq(player.pulses_emitted, 1, "pulse emitted")
	assert_true(player.battery > 84.0 and player.battery < 86.0, "pulse costs 15 battery (got %s)" % player.battery)
	level.queue_free()
	return true


func test_radar_blocked_when_battery_low() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.battery = 10.0
	Input.action_press("radar_pulse")
	for i in 3:
		await physics_frame
	Input.action_release("radar_pulse")
	assert_eq(player.pulses_emitted, 0, "no pulse below the 15 battery cost")
	assert_true(player.battery < 10.5, "no battery spent on a blocked pulse")
	level.queue_free()
	return true


func _free_leaked_levels() -> void:
	for node in root.get_children():
		var s: Script = node.get_script()
		if s != null and (s.resource_path == "res://scripts/levels/level_01.gd" or s.resource_path == "res://scripts/main.gd"):
			node.queue_free()
	await process_frame


func _teleport_and_press(player: CharacterBody2D, pos: Vector2) -> void:
	player.global_position = pos
	for i in 5:
		await physics_frame
	Input.action_press("interact")
	for i in 3:
		await physics_frame
	Input.action_release("interact")


func test_transmit_blocked_early() -> bool:
	await _free_leaked_levels()
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var mission: Node = level.get_node("Mission")
	var player: CharacterBody2D = level.get_node("Player")
	# TransmitConsole (2460, 690): stand 24 px south of it.
	await _teleport_and_press(player, Vector2(2460, 714))
	assert_true(mission.is_complete == false, "transmitter does nothing before the towers are online")
	assert_true(mission.current_text().contains("وصل کردن برق"), "mission still on the puzzles stage")
	level.queue_free()
	return true


func test_main_menu_loads() -> bool:
	var scene: PackedScene = load("res://scenes/ui/main_menu.tscn")
	var menu: Control = scene.instantiate()
	root.add_child(menu)
	await process_frame
	var title: Label = menu.get_node("TitleLabel")
	assert_true(title.text.contains("آخرین سیگنال"), "menu shows the game title")
	var start_button: Button = menu.get_node("StartButton")
	var quit_button: Button = menu.get_node("QuitButton")
	assert_true(start_button.pressed.is_connected(menu._on_start_pressed), "Start button is wired")
	assert_true(quit_button.pressed.is_connected(menu._on_quit_pressed), "Quit button is wired")
	assert_true(menu.get_node("ControlsLabel").text.contains("پالس رادار"), "menu lists the controls")
	menu.queue_free()
	return true


func test_pause_menu_toggles() -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	var pause_menu: CanvasLayer = main.get_node("PauseMenu")
	assert_true(pause_menu.visible == false, "pause menu starts hidden")
	Input.action_press("pause")
	for i in 3:
		await process_frame
	Input.action_release("pause")
	assert_true(paused, "Esc pauses the tree")
	assert_true(pause_menu.visible, "pause menu shows while paused")
	Input.action_press("pause")
	for i in 3:
		await process_frame
	Input.action_release("pause")
	assert_true(paused == false, "Esc again resumes the tree")
	assert_true(pause_menu.visible == false, "pause menu hides on resume")
	main.queue_free()
	return true


func test_pause_stops_player() -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	var player: CharacterBody2D = main.get_node("Level01/Player")
	var start_pos := player.global_position
	Input.action_press("pause")
	for i in 3:
		await process_frame
	Input.action_release("pause")
	assert_true(paused, "tree is paused for this test")
	Input.action_press("move_right")
	for i in 5:
		await process_frame
	Input.action_release("move_right")
	assert_eq(player.global_position, start_pos, "player does not move while paused")
	Input.action_press("pause")
	for i in 3:
		await process_frame
	Input.action_release("pause")
	main.queue_free()
	return true


func test_audio_manager_generates_sounds() -> bool:
	var audio: Node = load("res://scripts/audio/audio_manager.gd").new()
	root.add_child(audio)
	await process_frame
	for name in ["click", "blip", "pulse", "chime", "error", "sting", "tower", "fanfare", "ambient"]:
		assert_true(audio.has_sound(name), "audio manager has sound: " + name)
		var stream: AudioStreamWAV = audio.streams[name]
		assert_true(stream.data.size() > 0, "sound has generated data: " + name)
		assert_eq(stream.mix_rate, 22050, "sound mix rate: " + name)
	audio.play("pulse")
	audio.queue_free()
	return true


func test_fx_ring_frees_itself() -> bool:
	var scene: PackedScene = load("res://scenes/effects/fx_ring.tscn")
	var ring: Node2D = scene.instantiate()
	ring.duration = 0.2
	root.add_child(ring)
	# Wait on real elapsed time, not a frame count: at uncapped FPS
	# (Xvfb/llvmpipe) 30 frames can pass in well under 0.2s.
	var deadline := Time.get_ticks_msec() + 2000
	while is_instance_valid(ring) and Time.get_ticks_msec() < deadline:
		await process_frame
	assert_true(is_instance_valid(ring) == false, "ring frees itself after its duration")
	return true


func test_hud_flash() -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	var hud: CanvasLayer = main.get_node("HUD")
	hud.flash(Color(1, 0, 0))
	assert_true(hud.get_node("FlashRect").modulate.a > 0.1, "flash sets the overlay visible")
	# Headless frames run faster than real time, so a fixed frame count
	# is not a fixed duration: wait until the 0.5 s fade actually lands.
	for i in 600:
		if hud.get_node("FlashRect").modulate.a < 0.05:
			break
		await process_frame
	assert_true(hud.get_node("FlashRect").modulate.a < 0.05, "flash fades back to transparent")
	main.queue_free()
	return true


func test_battery_bar_red_when_low() -> bool:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	var player: CharacterBody2D = main.get_node("Level01/Player")
	var hud: CanvasLayer = main.get_node("HUD")
	var bar: ProgressBar = hud.get_node("BatteryBar")
	player.battery = 10.0
	for i in 3:
		await physics_frame
	assert_true(bar.modulate.g < 0.5, "battery bar is red when low")
	player.battery = 100.0
	for i in 3:
		await physics_frame
	assert_true(bar.modulate.g > 0.9, "battery bar is white again when full")
	main.queue_free()
	return true


func test_effect_spam_stress() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var rings: Array[Node2D] = []
	for i in 20:
		var ring: Node2D = load("res://scenes/effects/fx_ring.tscn").instantiate()
		ring.position = Vector2(320, 184)
		level.add_child(ring)
		rings.append(ring)
	for i in 5:
		var pulse: Node2D = load("res://scenes/systems/radar_pulse.tscn").instantiate()
		level.add_child(pulse)
		pulse.global_position = Vector2(320, 184)
	# Headless frames run faster than real time: wait until the effects
	# actually finish instead of counting frames.
	for i in 600:
		var alive := false
		for ring in rings:
			if is_instance_valid(ring):
				alive = true
				break
		if not alive:
			break
		await process_frame
	for ring in rings:
		assert_true(is_instance_valid(ring) == false, "all spam rings freed themselves")
	var player: CharacterBody2D = level.get_node("Player")
	var start_pos := player.global_position
	Input.action_press("move_right")
	for i in 5:
		await physics_frame
	Input.action_release("move_right")
	assert_true(player.global_position != start_pos, "game still runs after the effect spam")
	level.queue_free()
	return true


func test_player_moves_and_wall_blocks() -> bool:
	await _free_leaked_levels()
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	var start_x: float = player.global_position.x
	Input.action_press("move_right")
	for i in 30:
		await physics_frame
	Input.action_release("move_right")
	assert_true(player.global_position.x > start_x + 10.0, "player moves right")
	# Push into the west hull: the ship outline at y=1050 is x=240, so the
	# player (half width 6) stops at x=246. Stand 30 px east of it.
	player.global_position = Vector2(270, 1050)
	player.velocity = Vector2.ZERO
	await physics_frame
	Input.action_press("move_left")
	for i in 60:
		await physics_frame
	Input.action_release("move_left")
	assert_true(player.global_position.x >= 240.0, "left wall blocks player (x=%s)" % player.global_position.x)
	assert_true(player.global_position.x <= 3840.0 and player.global_position.y <= 2160.0, "player stays in the world")
	level.queue_free()
	return true

# --- 2026-11-12 v1.1 fixes: radar radius, ambient audio, walk animation,
# --- pathfinding, areas, scanner, radar occlusion, environment props.
# --- (TDD: each test was written against the pre-fix behavior first.)

func test_radar_investigates_inside_radius() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var enemy: CharacterBody2D = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	enemy.global_position = Vector2(0, 0)
	enemy.investigate(Vector2(100, 0), 160.0)
	assert_eq(enemy.state, E_INVESTIGATE, "enemy inside radius investigates")
	assert_true(enemy._investigate_target.distance_to(Vector2(100, 0)) < 1.0, "investigate target is the pulse origin")
	enemy.queue_free()
	return true


func test_radar_ignores_outside_radius() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var enemy: CharacterBody2D = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	enemy.global_position = Vector2(0, 0)
	enemy.investigate(Vector2(200, 0), 160.0)
	assert_eq(enemy.state, E_PATROL, "enemy outside radius stays in PATROL")
	enemy.queue_free()
	return true


func test_radar_boundary_investigates() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var enemy: CharacterBody2D = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	enemy.global_position = Vector2(0, 0)
	enemy.investigate(Vector2(160, 0), 160.0)
	assert_eq(enemy.state, E_INVESTIGATE, "enemy exactly at the radius investigates")
	enemy.queue_free()
	return true


func test_radar_does_not_interrupt_chase() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var enemy: CharacterBody2D = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	enemy.global_position = Vector2(0, 0)
	enemy.state = E_CHASE
	enemy.investigate(Vector2(10, 0), 160.0)
	assert_eq(enemy.state, E_CHASE, "pulse never interrupts a chase")
	enemy.queue_free()
	return true


func test_radar_multiple_enemies_by_distance() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var near: CharacterBody2D = scene.instantiate()
	var far: CharacterBody2D = scene.instantiate()
	root.add_child(near)
	root.add_child(far)
	await process_frame
	near.global_position = Vector2(50, 0)
	far.global_position = Vector2(500, 0)
	near.investigate(Vector2(0, 0), 160.0)
	far.investigate(Vector2(0, 0), 160.0)
	assert_eq(near.state, E_INVESTIGATE, "near enemy investigates")
	assert_eq(far.state, E_PATROL, "far enemy ignores the same pulse")
	near.queue_free()
	far.queue_free()
	return true


func test_ambient_has_no_fade() -> bool:
	var audio: Node = load("res://scripts/audio/audio_manager.gd").new()
	root.add_child(audio)
	await process_frame
	var stream: AudioStreamWAV = audio.streams["ambient"]
	assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "ambient loops forward")
	assert_eq(stream.loop_end, 44100, "ambient loop covers the full 2 s")
	var data: PackedByteArray = stream.data
	var first_max := 0
	for i in 2205:
		first_max = maxi(first_max, absi(data.decode_s16(i * 2)))
	var last_max := 0
	for i in range(44100 - 2205, 44100):
		last_max = maxi(last_max, absi(data.decode_s16(i * 2)))
	assert_true(first_max > 5000, "ambient starts loud (got %s)" % first_max)
	assert_true(last_max > first_max * 0.5, "ambient does not fade out at the loop end (first %s, last %s)" % [first_max, last_max])
	audio.queue_free()
	return true


func test_sfx_still_fade() -> bool:
	var audio: Node = load("res://scripts/audio/audio_manager.gd").new()
	root.add_child(audio)
	await process_frame
	var stream: AudioStreamWAV = audio.streams["pulse"]
	var data: PackedByteArray = stream.data
	var samples := data.size() / 2
	var first_max := 0
	for i in 220:
		first_max = maxi(first_max, absi(data.decode_s16(i * 2)))
	var last_max := 0
	for i in range(samples - 220, samples):
		last_max = maxi(last_max, absi(data.decode_s16(i * 2)))
	assert_true(first_max > 5000, "pulse SFX starts loud")
	assert_true(last_max < first_max * 0.2, "pulse SFX still fades out (first %s, last %s)" % [first_max, last_max])
	audio.queue_free()
	return true


func test_ambient_pause_resume_volume() -> bool:
	var audio: Node = load("res://scripts/audio/audio_manager.gd").new()
	root.add_child(audio)
	await process_frame
	audio.start_ambient()
	assert_true(audio._ambient_player.stream_paused == false, "ambient unpaused after start")
	audio.pause_ambient()
	assert_true(audio._ambient_player.stream_paused == true, "ambient pauses")
	audio.resume_ambient()
	assert_true(audio._ambient_player.stream_paused == false, "ambient resumes")
	audio.set_ambient_volume_db(-12.0)
	assert_eq(audio._ambient_player.volume_db, -12.0, "ambient volume control works")
	audio.stop_ambient()
	audio.queue_free()
	return true


func test_player_stack_heading_angles() -> bool:
	var script: GDScript = load("res://scripts/characters/player.gd")
	assert_true(absf(script._heading_angle(Vector2(0, 1)) - 0.0) < 0.001, "down is turn 0")
	assert_true(absf(script._heading_angle(Vector2(1, 0)) - (-PI / 2.0)) < 0.001, "right is turn -PI/2")
	assert_true(absf(script._heading_angle(Vector2(0, -1)) - (-PI)) < 0.001, "up is turn -PI")
	assert_true(absf(script._heading_angle(Vector2(-1, 0)) - (PI / 2.0)) < 0.001, "left is turn +PI/2")
	assert_true(absf(script._heading_angle(Vector2(1, -1)) - (-3.0 * PI / 4.0)) < 0.001, "diagonal right-up is turn -3PI/4")
	return true


func test_enemy_no_grid_fallback() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var enemy: CharacterBody2D = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	assert_true(enemy.nav_grid == null, "standalone robot has no nav grid")
	enemy.global_position = Vector2(0, 0)
	var arrived: bool = enemy._move_toward(Vector2(100, 0), 70.0)
	assert_true(not arrived, "not arrived yet")
	assert_true(enemy.velocity.x > 0.0 and absf(enemy.velocity.y) < 0.01, "fallback steers directly at the target")
	enemy.queue_free()
	return true


func test_area_wall_blocks_except_doorway() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	# Corridor -> Medical Wing wall away from any doorway: walk south at
	# x=1100 (AutoDoor6 is at x=1254); the wall runs at y~1232 and the
	# Medical Wing rect starts at y=1236.
	player.global_position = Vector2(1100, 1150)
	player.velocity = Vector2.ZERO
	await physics_frame
	Input.action_press("move_down")
	for i in 60:
		await physics_frame
	Input.action_release("move_down")
	assert_true(player.global_position.y < 1236.0, "wall blocks entry away from the doorway (y=%s)" % player.global_position.y)
	assert_eq(level.current_area, "راهروی مرکزی", "player is still in the central corridor")
	level.queue_free()
	return true


func test_radar_reveals_with_line_of_sight() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var hidden_scene: PackedScene = load("res://scenes/interaction/hidden_object.tscn")
	var hidden: Node2D = hidden_scene.instantiate()
	hidden.position = Vector2(168, 40)
	level.add_child(hidden)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.global_position = Vector2(100, 40)
	player.velocity = Vector2.ZERO
	for i in 2:
		await physics_frame
	Input.action_press("radar_pulse")
	for i in 5:
		await physics_frame
	Input.action_release("radar_pulse")
	for i in 40:
		await physics_frame
	assert_true(hidden.get("is_revealed") == true, "radar reveals with a clear line of sight")
	level.queue_free()
	return true


func test_radar_blocked_by_alcove_wall() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var hidden_scene: PackedScene = load("res://scenes/interaction/hidden_object.tscn")
	var hidden: Node2D = hidden_scene.instantiate()
	hidden.position = Vector2(560, 40)
	level.add_child(hidden)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.global_position = Vector2(320, 184)
	player.velocity = Vector2.ZERO
	for i in 2:
		await physics_frame
	Input.action_press("radar_pulse")
	for i in 5:
		await physics_frame
	Input.action_release("radar_pulse")
	for i in 40:
		await physics_frame
	assert_true(hidden.get("is_revealed") == false, "radar does not reveal inside the alcove through its wall")
	level.queue_free()
	return true


func _load_main() -> Node:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	return main


func test_minimap_action_exists() -> bool:
	assert_true(InputMap.has_action("toggle_minimap"), "action toggle_minimap exists")
	assert_true(InputMap.action_get_events("toggle_minimap").size() > 0, "toggle_minimap has a key event")
	return true


func test_minimap_in_hud() -> bool:
	var main: Node = _load_main()
	await process_frame
	var hud: CanvasLayer = main.get_node("HUD")
	var minimap: Control = hud.get_node("Minimap")
	assert_true(minimap != null, "HUD has a Minimap node")
	assert_true(minimap.visible, "minimap visible by default")
	assert_true(minimap.size == Vector2(208, 117), "minimap is 208x117")
	assert_true(hud.get_node_or_null("MinimapLabel") != null, "HUD has a MinimapLabel")
	assert_true(hud.get_node_or_null("MinimapLegend") != null, "HUD has a MinimapLegend")
	main.queue_free()
	return true


func test_minimap_world_to_map() -> bool:
	var script: GDScript = load("res://scripts/ui/minimap.gd")
	var minimap: Control = script.new()
	assert_true((minimap.world_to_map(Vector2.ZERO) - Vector2.ZERO).length() < 0.01, "map origin is (0,0)")
	assert_true((minimap.world_to_map(Vector2(3840, 2160)) - Vector2(208, 117)).length() < 0.01, "map far corner is (208,117)")
	assert_true((minimap.world_to_map(Vector2(1920, 1080)) - Vector2(104, 58.5)).length() < 0.01, "map center is (104,58.5)")
	minimap.queue_free()
	return true


func test_minimap_tracks_player() -> bool:
	var main: Node = _load_main()
	await process_frame
	await process_frame
	var hud: CanvasLayer = main.get_node("HUD")
	var minimap: Control = hud.get_node("Minimap")
	var player: CharacterBody2D = main.get_node("Level01/Player")
	# Spawn (1560,1050) in the central corridor; Power Station (2400,1500).
	player.global_position = Vector2(1560, 1050)
	assert_true((minimap.player_map_position() - Vector2(84.5, 56.875)).length() < 0.05, "player dot follows the player on the map")
	player.global_position = Vector2(2400, 1500)
	assert_true((minimap.player_map_position() - Vector2(130, 81.25)).length() < 0.05, "player dot follows into the Power Station")
	main.queue_free()
	return true


func test_minimap_toggle() -> bool:
	var main: Node = _load_main()
	await process_frame
	var hud: CanvasLayer = main.get_node("HUD")
	var minimap: Control = hud.get_node("Minimap")
	hud.toggle_minimap()
	assert_true(not minimap.visible, "M toggle hides the minimap")
	assert_true(not hud.get_node("MinimapLabel").visible, "M toggle hides the area label too")
	hud.toggle_minimap()
	assert_true(minimap.visible, "M toggle shows the minimap again")
	main.queue_free()
	return true


func test_minimap_area_label() -> bool:
	var main: Node = _load_main()
	await process_frame
	var hud: CanvasLayer = main.get_node("HUD")
	assert_eq(hud.get_node("MinimapLabel").text, "راهروی مرکزی", "area label starts at the central corridor")
	hud.set_minimap_area("بخش پزشکی")
	assert_eq(hud.get_node("MinimapLabel").text, "بخش پزشکی", "area label follows the player")
	main.queue_free()
	return true


func test_wall_texture_file() -> bool:
	assert_true(FileAccess.file_exists("res://assets/sprites/environment/wall_metal.png"), "wall tile exists")
	var tex: Texture2D = load("res://assets/sprites/environment/wall_metal.png")
	assert_true(tex != null, "wall tile loads")
	assert_eq(tex.get_width(), 16, "wall tile is 16 px wide")
	assert_eq(tex.get_height(), 16, "wall tile is 16 px tall")
	return true


## Orion map (2026-11-30 rewrite): there are no Polygon2D wall visuals
## and no AreaWalls node — the walls are the ShipWalls collision body
## (segment-mode polygons traced from ship_map_data.gd) and the visual
## is the ship_map.png render. The equivalent check: ShipWalls exists
## with the traced polygons, and the ship texture is present as the visual.
func test_wall_texture_applied() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var ship_tex: Texture2D = load("res://assets/sprites/environment/ship_map.png")
	var ship: Sprite2D = level.get_node("ShipMap")
	assert_true(ship != null and ship.texture == ship_tex, "ship texture is the wall visual")
	var map_data: GDScript = load("res://scripts/levels/ship_map_data.gd")
	var outlines: Array = map_data.polygons(false)
	var holes: Array = map_data.polygons(true)
	var walls: Node = level.get_node_or_null("ShipWalls")
	assert_true(walls != null, "ShipWalls built")
	if walls == null:
		level.queue_free()
		return true
	assert_eq((walls as StaticBody2D).collision_layer, 1, "ShipWalls on the wall layer")
	var shapes: Array[CollisionPolygon2D] = []
	for child in walls.get_children():
		if child is CollisionPolygon2D:
			shapes.append(child)
	assert_eq(shapes.size(), outlines.size() + holes.size(), "one wall shape per traced polygon")
	for shape in shapes:
		assert_eq(shape.build_mode, CollisionPolygon2D.BUILD_SEGMENTS, "wall shapes are segments")
		var matched := false
		for poly in outlines + holes:
			if shape.polygon == poly:
				matched = true
				break
		assert_true(matched, "wall shape matches a traced polygon")
	level.queue_free()
	return true


func test_persian_font_file() -> bool:
	assert_true(FileAccess.file_exists("res://assets/fonts/Vazirmatn-Regular.ttf"), "Vazirmatn Regular exists")
	assert_true(FileAccess.file_exists("res://assets/fonts/Vazirmatn-Bold.ttf"), "Vazirmatn Bold exists")
	var font: Font = load("res://assets/fonts/Vazirmatn-Regular.ttf")
	assert_true(font != null, "Vazirmatn Regular loads as a font")
	assert_true(font.get_glyph_index(0x0627, 0, 0) != 0, "font has a glyph for Persian alef")
	assert_true(font.get_glyph_index(0x06CC, 0, 0) != 0, "font has a glyph for Persian ye")
	assert_eq(ProjectSettings.get_setting("gui/theme/default_font"), "res://assets/fonts/Vazirmatn-Regular.ttf", "default UI font is Vazirmatn")
	return true


func test_mission_stage_accessor() -> bool:
	var mission: Node = load("res://scripts/systems/mission.gd").new()
	assert_eq(mission.current_stage(), 0, "mission starts at stage 0")
	assert_true(mission.current_text().contains("پازل"), "stage 0 objective is Persian")
	mission.on_puzzle_solved()
	mission.on_puzzle_solved()
	mission.on_puzzle_solved()
	assert_eq(mission.current_stage(), 1, "three puzzles advance to stage 1")
	assert_true(mission.current_text().contains("دکل"), "stage 1 objective is Persian")
	mission.on_tower_activated()
	mission.on_tower_activated()
	mission.on_tower_activated()
	assert_eq(mission.current_stage(), 2, "three towers advance to stage 2")
	assert_true(mission.current_text().contains("سیگنال"), "stage 2 objective is Persian")
	mission.free()
	return true


func test_help_screen_loads() -> bool:
	var scene: PackedScene = load("res://scenes/ui/help_screen.tscn")
	var help: Control = scene.instantiate()
	root.add_child(help)
	await process_frame
	assert_true(help.get_node("Panel/Scroll/Content/TitleLabel").text.contains("راهنما"), "help screen has the title")
	assert_true(help.get_node("Panel/Scroll/Content/GoalLabel").text.contains("پازل"), "help goal explains the puzzles")
	assert_true(help.get_node("Panel/Scroll/Content/ControlsLabel").text.contains("Q"), "help controls name the radar key")
	assert_true(help.get_node("Panel/Scroll/Content/TipsLabel").text.contains("ربات"), "help tips mention the robots")
	help.show_help()
	assert_true(help.visible, "show_help makes the help screen visible")
	help.hide_help()
	assert_true(not help.visible, "hide_help hides the help screen")
	help.queue_free()
	return true


func test_main_menu_help_button() -> bool:
	var scene: PackedScene = load("res://scenes/ui/main_menu.tscn")
	var menu: Control = scene.instantiate()
	root.add_child(menu)
	await process_frame
	var help_button: Button = menu.get_node("HelpButton")
	assert_true(help_button.text.contains("راهنما"), "main menu has a Help button")
	assert_true(help_button.pressed.is_connected(menu._on_help_pressed), "Help button is wired")
	menu._on_help_pressed()
	assert_true(menu.get_node("HelpScreen").visible, "Help button opens the help screen")
	menu.queue_free()
	return true


func test_pause_menu_help_button() -> bool:
	var scene: PackedScene = load("res://scenes/ui/pause_menu.tscn")
	var pause_menu: CanvasLayer = scene.instantiate()
	root.add_child(pause_menu)
	await process_frame
	var help_button: Button = pause_menu.get_node("Panel/HelpButton")
	assert_true(help_button.text.contains("راهنما"), "pause menu has a Help button")
	assert_true(help_button.pressed.is_connected(pause_menu._on_help_pressed), "pause Help button is wired")
	pause_menu._on_help_pressed()
	assert_true(pause_menu.get_node("HelpScreen").visible, "pause Help button opens the help screen")
	pause_menu.queue_free()
	return true


## One robot per area: exactly one enemy inside each of the five area
## rects (positions from level_01.gd AREAS).
func test_battery_reserve_prevents_softlock() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.battery = player.radar_cost + 0.1
	for i in 120:
		await physics_frame
	assert_true(player.battery >= player.radar_cost, "passive drain stops at the radar reserve (got %s)" % player.battery)
	level.queue_free()
	return true


func test_battery_recovers_to_reserve() -> bool:
	await _free_leaked_levels()
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.battery = 0.0
	for i in 120:
		await physics_frame
	assert_true(player.battery > 0.5, "battery trickle-recharges from 0 (got %s)" % player.battery)
	assert_true(player.battery <= player.radar_cost, "recharge stops at the radar reserve")
	level.queue_free()
	return true


func test_menu_backdrop_animates() -> bool:
	var scene: PackedScene = load("res://scenes/ui/main_menu.tscn")
	var menu: Control = scene.instantiate()
	root.add_child(menu)
	await process_frame
	var backdrop: Control = menu.get_node_or_null("Backdrop")
	assert_true(backdrop != null, "menu has the animated backdrop")
	assert_true(backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "backdrop does not block clicks")
	var before: Vector2 = (backdrop._stars[0]["pos"] as Vector2)
	for i in 30:
		await process_frame
	var after: Vector2 = (backdrop._stars[0]["pos"] as Vector2)
	assert_true(before != after, "stars drift")
	menu.queue_free()
	return true


func test_stack_slices_vary_with_height() -> bool:
	# The stack's slices are genuinely different cross-sections (boots,
	# torso, helmet) — the figure is not one extruded silhouette. This is
	# the stacking equivalent of the old "side walk uses profile frames"
	# check: the figure presents different art at different heights and
	# headings instead of one flat pose.
	var sheet: Texture2D = load("res://assets/sprites/characters/voidsuit_stack.png")
	var img: Image = sheet.get_image()
	var w := img.get_width()
	var h := img.get_height()
	assert_eq(w % 32, 0, "stack sheet width divides by 32 slices")
	var sw := w / 32
	var counts := []
	for z in 32:
		var n := 0
		for y in h:
			for x in sw:
				if img.get_pixel(z * sw + x, y).a > 0.0:
					n += 1
		counts.append(n)
	assert_true(counts.max() - counts.min() > 10, "slices vary with height (boots/torso/helmet differ)")
	assert_true(counts[0] > 0 and counts[31] > 0, "ground and top slices are non-empty")
	# The voidsuit's upper slices carry its red shell (r>100, g<60, b<60);
	# the ground slice (boots) carries none. Its mid slices carry the
	# gold chest trim (r>180, g>120, b<100); upper and ground slices do
	# not — so the colours, not just the silhouettes, vary with height.
	var upper_has_red := false
	for z in range(24, 32):
		for y in h:
			for x in sw:
				var c: Color = img.get_pixel(z * sw + x, y)
				if c.r > 0.4 and c.g < 0.24 and c.b < 0.24:
					upper_has_red = true
	assert_true(upper_has_red, "upper slices have the red voidsuit shell")
	var ground_has_red := false
	for y in h:
		for x in sw:
			var c: Color = img.get_pixel(x, y)
			if c.r > 0.4 and c.g < 0.24 and c.b < 0.24:
				ground_has_red = true
	assert_true(not ground_has_red, "ground slice has no red shell")
	var mid_has_gold := false
	for z in range(8, 24):
		for y in h:
			for x in sw:
				var c2: Color = img.get_pixel(z * sw + x, y)
				if c2.r > 0.7 and c2.g > 0.47 and c2.b < 0.4:
					mid_has_gold = true
	assert_true(mid_has_gold, "mid slices have the gold chest trim")
	var upper_has_gold := false
	for z in range(24, 32):
		for y in h:
			for x in sw:
				var c3: Color = img.get_pixel(z * sw + x, y)
				if c3.r > 0.7 and c3.g > 0.47 and c3.b < 0.4:
					upper_has_gold = true
	assert_true(not upper_has_gold, "upper slices have no gold trim")
	return true


func test_stunned_robot_cannot_catch() -> bool:
	var scene: PackedScene = load("res://scenes/enemies/security_robot.tscn")
	var enemy: CharacterBody2D = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	var dummy := Node2D.new()
	root.add_child(dummy)
	enemy.player = dummy
	enemy.global_position = Vector2(100, 100)
	dummy.global_position = Vector2(104, 100)
	var caught := [false]
	enemy.player_caught.connect(func(): caught[0] = true)
	enemy.stun(2.0)
	for i in 10:
		await physics_frame
	assert_true(not caught[0], "a stunned robot cannot catch the player")
	dummy.queue_free()
	enemy.queue_free()
	return true

