extends SceneTree
## Combat system test + screenshots (2026-12-13): laser gun, smart
## dodging robots that LEARN the player's cadence, death disassembly.
##   Xvfb :99 -screen 0 1280x720x24 &
##   DISPLAY=:99 godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/test_combat.gd
## Prints measured hit rates (first 10 vs last 10 rhythmic shots)
## and COMBAT TEST PASS on success.

func _initialize() -> void:
	# Armed combat lives in the reference level_01 (the shipped game is
	# the reassembled room level with the corridor patrol; see
	# test_unified_game / test_central_corridor_patrol).
	var main: Node = load("res://scenes/levels/level_01.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var player: CharacterBody2D = get_first_node_in_group("player")
	var guide: Node2D = get_first_node_in_group("guide_robot")
	var combat: Node2D = main.find_child("CombatSystem", true, false)
	_check(player != null and guide != null, "player/guide missing")
	_check(combat != null, "combat system missing")
	var enemies := get_nodes_in_group("enemies")
	print("enemies spawned: ", enemies.size())
	_check(enemies.size() == 5, "expected 5 enemy robots")

	# --- Learning measurement: rhythmic fire, aim at current pos ---
	var robot: CharacterBody2D = enemies[0]
	robot.max_health = 100000.0
	robot.health = 100000.0
	player.global_position = Vector2(1700, 1050)
	robot.global_position = Vector2(1700 + 300, 1050)
	for i in 20:
		await physics_frame
	var hits_at_10 := 0
	var shots := 0
	while shots < 30:
		# Keep the duel in the open corridor.
		player.global_position = Vector2(1700, 1050)
		if robot.global_position.distance_to(player.global_position) > 420.0:
			robot.global_position = player.global_position + Vector2(300, 0)
		# Scripted player LEADS the moving robot (skilled aim).
		var travel: float = robot.global_position.distance_to(
			player.global_position) / 950.0
		var fired: bool = combat.fire_at(robot.global_position
			+ robot.velocity * travel + Vector2(0, -4))
		if fired:
			shots += 1
			if shots == 3:
				await _save_shot("/tmp/combat_firing.png")
			for i in 30:  # 0.5 s cadence, perfectly rhythmic
				await physics_frame
		else:
			for i in 2:
				await physics_frame
		if shots == 10:
			hits_at_10 = int(combat.shots_hit)
	var hits_first10 := hits_at_10
	var hits_last20: int = int(combat.shots_hit) - hits_at_10
	print("LEARNING: hits first10=", hits_first10,
		" hits last20=", hits_last20,
		" adaptation=", combat.brain.adaptation_level(),
		" cadence_mean=", combat.brain.cadence_mean,
		" predictable=", combat.brain.cadence_predictable(),
		" dodges=", robot.dodges_done,
		" pre_dodges=", robot.pre_dodges_done)
	_check(combat.brain.adaptation_level() > 0.9, "brain did not adapt")
	_check(robot.dodges_done > 3, "robot rarely dodged")
	_check(float(hits_last20) / 20.0 < float(hits_first10) / 10.0,
		"hit rate did not drop after learning")
	await _save_shot("/tmp/combat_dodge.png")

	# --- Death disassembly ---
	var victim: CharacterBody2D = enemies[1]
	victim.health = 20.0
	victim.global_position = player.global_position + Vector2(240, 40)
	for i in 10:
		await physics_frame
	var guard := 0
	while is_instance_valid(victim) and guard < 40:
		combat.fire_at(victim.global_position + Vector2(0, -4))
		for i in 16:
			await physics_frame
		guard += 1
	_check(not is_instance_valid(victim), "robot did not die")
	_check(combat.kills >= 1, "kill not counted")
	var debris: Node2D = null
	for node in get_nodes_in_group("enemies"):
		pass
	debris = main.find_child("RobotDebris", true, false)
	_check(debris != null, "debris missing after death")
	print("debris parts: ", debris.part_count())
	_check(debris.part_count() >= 7, "too few parts")
	for i in 8:
		await physics_frame
	var sep_early: float = debris.parts_separated()
	await _save_shot("/tmp/combat_debris.png")
	for i in 40:
		await physics_frame
	var sep_late: float = debris.parts_separated()
	print("DEBRIS separation early=", sep_early, " late=", sep_late)
	_check(sep_late > sep_early + 12.0, "parts did not fly apart")

	# --- Player damage + enemy bolt ---
	combat.player_health = 100.0
	combat._respawn_timer = 0.0
	player.input_frozen = false
	player.global_position = Vector2(1700, 1050)
	for i in 5:
		await physics_frame
	var hp_before: float = combat.player_health
	combat.spawn_enemy_bolt(player.global_position + Vector2(160, -4),
		player.global_position + Vector2(0, -4))
	for i in 90:
		await physics_frame
	print("player hp ", hp_before, " -> ", combat.player_health)
	_check(combat.player_health < hp_before, "enemy bolt did no damage")

	# --- Standalone rooms carry their own combat copies ---
	for room in ["medical_wing", "laboratory"]:
		var play: Node = load(
			"res://scenes/levels/rooms/%s/play_%s.tscn" % [room, room]
			).instantiate()
		root.add_child(play)
		for i in 40:
			await process_frame
		var room_combat: Node = play.find_child("CombatSystem", true, false)
		_check(room_combat != null, room + " combat missing")
		var room_enemies := 0
		for node in get_nodes_in_group("enemies"):
			if play.is_ancestor_of(node):
				room_enemies += 1
		print(room, " enemies: ", room_enemies)
		_check(room_enemies == 2, room + " expected 2 robots")
		play.queue_free()
		for i in 10:
			await process_frame

	print("COMBAT TEST PASS")
	quit(0)


func _save_shot(path: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("saved ", path)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		print("COMBAT TEST FAIL: ", msg)
		quit(1)
