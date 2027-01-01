extends SceneTree
## Eight-direction movement for EVERY character (director rule
## 2026-01-01, Telegram 1603): player (main + 7 room copies), guide
## robot (main + 3 room copies), explorer robots (main, laboratory,
## medical, corridor patrol) and security/scanner robot all travel
## in 8 directions with normalized diagonal speed and an 8-way
## move_sector. Run under Xvfb like the other suites.

var passed := 0
var failed := 0

const CHARACTER_SCRIPTS := [
	"res://scripts/characters/player.gd",
	"res://scripts/characters/guide_robot.gd",
	"res://scripts/characters/enemy_robot.gd",
	"res://scripts/enemies/security_robot.gd",
	"res://scripts/levels/rooms/central_corridor/player_central_corridor.gd",
	"res://scripts/levels/rooms/command_center/player_command_center.gd",
	"res://scripts/levels/rooms/communications/player_communications.gd",
	"res://scripts/levels/rooms/engine_room/player_engine_room.gd",
	"res://scripts/levels/rooms/laboratory/player_laboratory.gd",
	"res://scripts/levels/rooms/medical_wing/player_medical_wing.gd",
	"res://scripts/levels/rooms/pilot_cabin/player_pilot_cabin.gd",
	"res://scripts/levels/rooms/engine_room/guide_robot_engine_room.gd",
	"res://scripts/levels/rooms/laboratory/guide_robot_laboratory.gd",
	"res://scripts/levels/rooms/medical_wing/guide_robot_medical_wing.gd",
	"res://scripts/levels/rooms/central_corridor/enemy_robot_central_corridor.gd",
	"res://scripts/levels/rooms/laboratory/enemy_robot_laboratory.gd",
	"res://scripts/levels/rooms/medical_wing/enemy_robot_medical_wing.gd",
]

const DIRS := {
	"right": Vector2.RIGHT, "down_right": Vector2(1, 1),
	"down": Vector2.DOWN, "down_left": Vector2(-1, 1),
	"left": Vector2.LEFT, "up_left": Vector2(-1, -1),
	"up": Vector2.UP, "up_right": Vector2(1, -1),
}


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _initialize() -> void:
	await process_frame
	# 1. Every character script classifies all 8 sectors.
	for path in CHARACTER_SCRIPTS:
		var script: GDScript = load(path)
		_check(script != null, "loads " + path.get_file())
		if script == null:
			continue
		for name in DIRS:
			_check(script.sector8(DIRS[name]) == name,
				"%s sector8 %s" % [path.get_file(), name])
	# 2. Diagonal speed equals cardinal speed (player target velocity
	# is normalized; robots move normalized()*speed by construction).
	for path in CHARACTER_SCRIPTS:
		if "player" not in path:
			continue
		var script: GDScript = load(path)
		var diag: Vector2 = script.compute_target_velocity(
			Vector2(1, 1).normalized(), 200.0)
		var card: Vector2 = script.compute_target_velocity(
			Vector2.RIGHT, 200.0)
		_check(absf(diag.length() - card.length()) < 0.01,
			"%s diagonal speed == cardinal" % path.get_file())
	# 3. Live: corridor standalone, player walks diagonally.
	var scene: Node = load(
		"res://scenes/levels/rooms/central_corridor/play_central_corridor.tscn"
	).instantiate()
	root.add_child(scene)
	for i in 30:
		await physics_frame
	var player: CharacterBody2D = get_first_node_in_group("player")
	_check(player != null, "corridor player present")
	if player != null:
		player.global_position = Vector2(1560, 1050)
		player.velocity = Vector2.ZERO
		var cam: Camera2D = player.get_node_or_null("Camera2D")
		if cam != null:
			cam.reset_smoothing()
		for i in 5:
			await physics_frame
		Input.action_press("move_right")
		Input.action_press("move_down")
		for i in 18:
			await physics_frame
		if cam != null:
			cam.reset_smoothing()
		print("  live diagonal vel=%s sector=%s facing=%s" % [
			player.velocity, player.move_sector, player.facing_direction])
		_check(player.move_sector == "down_right",
			"live move_sector down_right")
		_check(player.velocity.x > 20.0 and player.velocity.y > 20.0,
			"live diagonal velocity both axes")
		_check(absf(player.velocity.length() - player.speed) < 30.0,
			"live diagonal speed near full (not sqrt2 faster)")
		await _save_shot("/tmp/eight_direction_diagonal.png")
		Input.action_release("move_right")
		Input.action_release("move_down")
		# Patrol robot in the same room reports an 8-way sector too.
		var enemies := get_nodes_in_group("enemies")
		_check(enemies.size() > 0, "corridor patrol present")
		if enemies.size() > 0:
			_check(DIRS.has(enemies[0].move_sector),
				"patrol move_sector valid: " + enemies[0].move_sector)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("shot saved: ", path)
