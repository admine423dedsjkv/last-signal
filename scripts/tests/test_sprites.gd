extends SceneTree
## Sprite/animation test (2026-12-13): user astronaut + red-eye
## robot sheets sliced 1:1; directional walk, idle, attack phases,
## dodge lean/ghosts, death parts, standalone room copies.
##   DISPLAY=:99 godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/test_sprites.gd

var _fail := false


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var player: CharacterBody2D = get_first_node_in_group("player")
	var combat: Node2D = main.find_child("CombatSystem", true, false)
	var enemies := get_nodes_in_group("enemies")
	_check(player != null and combat != null and enemies.size() == 5,
		"main/combat/enemies missing")
	var robot: CharacterBody2D = enemies[0]
	for i in range(1, enemies.size()):
		enemies[i].queue_free()
	robot.max_health = 100000.0
	robot.health = 100000.0
	var hud: Node = get_first_node_in_group("hud")
	if hud != null and hud.has_method("toggle_minimap"):
		hud.toggle_minimap()

	# --- Player directional walk animations ---
	var dirs := {"move_right": "walk_right", "move_left": "walk_left",
		"move_down": "walk_down", "move_up": "walk_up"}
	for action in dirs:
		player.global_position = Vector2(1560, 1050)
		player.velocity = Vector2.ZERO
		Input.action_press(action)
		for i in 14:
			await physics_frame
		Input.action_release(action)
		print("player ", action, " anim=", player.current_animation(),
			" speed_scale=", player.sprite.speed_scale)
		_check(player.current_animation() == dirs[action],
			"wrong walk anim for " + action)
		_check(player.sprite.speed_scale > 0.8,
			"stride not matched to speed")
		await _save_shot("/tmp/sprites_player_" + dirs[action] + ".png")
	for i in 30:
		await physics_frame
	print("player idle anim=", player.current_animation())
	_check(player.current_animation().begins_with("idle_"), "no idle anim")

	# --- Enemy facing + attack anticipation/strike/recovery ---
	player.global_position = Vector2(1560, 1050)
	robot.global_position = Vector2(1560 + 95, 1042)
	robot.speed = 0.0
	player.get_node("Camera2D").reset_smoothing()
	robot.velocity = Vector2.ZERO
	for i in 15:
		await physics_frame
	print("enemy anim=", robot.current_animation())
	# Facing left, or already telegraphing the attack toward the player
	# (attack_side) if the attack cycle started within the wait window.
	_check(robot.current_animation().ends_with("_left")
		or robot.current_animation() == "attack_side",
		"enemy should face player (left)")
	robot.set("_attack_timer", 0.01)
	for i in 6:
		await physics_frame
	print("enemy telegraph anim=", robot.current_animation(),
		" attacking=", robot.is_attacking())
	_check(robot.is_attacking() and robot.current_animation() == "attack_side",
		"attack anticipation missing")
	await _save_shot("/tmp/sprites_enemy_telegraph.png")
	for i in 45:
		await physics_frame
	print("enemy after strike anim=", robot.current_animation())
	_check(robot.current_animation().begins_with("attack")
		or robot.current_animation().begins_with("walk")
		or robot.current_animation().begins_with("idle"),
		"attack recovery broken")

	# --- Dodge lean/stretch + ghost trail ---
	robot.global_position = Vector2(1560 + 95, 1018)
	robot.call("_start_dodge", Vector2(0.7, -0.7))
	for i in 5:
		await physics_frame
	var ghosts := 0
	for child in robot.get_parent().get_children():
		if child is Sprite2D and child.modulate.a < 0.5:
			ghosts += 1
	print("dodge rotation=", robot.get("_sprite").rotation,
		" scale=", robot.get("_sprite").scale, " ghosts=", ghosts)
	_check(absf(robot.get("_sprite").rotation) > 0.05, "dodge lean missing")
	_check(ghosts >= 1, "dodge ghost trail missing")
	await _save_shot("/tmp/sprites_enemy_dodge.png")

	# --- Combat GIF frames: firing, recoil, dodging ---
	DirAccess.make_dir_recursive_absolute("/tmp/sprites_gif")
	for shot in 26:
		player.global_position = Vector2(1560, 1050)
		if shot % 4 == 0:
			combat.fire_at(robot.global_position + Vector2(0, -6))
		for i in 3:
			await physics_frame
		await _save_shot("/tmp/sprites_gif/f%02d.png" % shot)
	await _save_shot("/tmp/sprites_combat.png")

	# --- Death disassembly with sheet-cut parts ---
	robot.global_position = Vector2(1560 + 95, 1042)
	robot.velocity = Vector2.ZERO
	robot.max_health = 10.0
	robot.health = 10.0
	robot.take_damage(50.0, player.global_position)
	for i in 9:
		await physics_frame
	var debris: Node2D = main.find_child("RobotDebris", true, false)
	_check(debris != null, "debris missing")
	if debris != null:
		print("debris parts=", debris.part_count(),
			" separation=", debris.parts_separated())
		_check(debris.part_count() == 7, "expected 7 parts")
		_check(debris.parts_separated() > 18.0, "parts did not separate")
	await _save_shot("/tmp/sprites_death_parts.png")

	# --- Standalone room copies carry the new sprites ---
	for room in ["medical_wing", "laboratory"]:
		var pscene: PackedScene = load(
			"res://scenes/levels/rooms/%s/player_%s.tscn" % [room, room])
		var p: Node = pscene.instantiate()
		root.add_child(p)
		await process_frame
		_check(p.sprite.sprite_frames.has_animation("walk_down")
			and p.sprite.sprite_frames.get_frame_count("walk_down") == 12,
			room + " player sheet missing")
		p.queue_free()
		var escript: Script = load(
			"res://scripts/levels/rooms/%s/enemy_robot_%s.gd" % [room, room])
		var e: Node = escript.new()
		root.add_child(e)
		await process_frame
		_check(e.current_animation().begins_with("idle_"),
			room + " enemy sheet missing")
		e.queue_free()
		print(room, " sprites ok")

	print("SPRITES TEST ", "FAIL" if _fail else "PASS")
	quit(1 if _fail else 0)


func _save_shot(path: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("saved ", path)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail = true
		print("SPRITES TEST FAIL: ", msg)
