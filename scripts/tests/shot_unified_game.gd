extends SceneTree
## Screenshots: shipped game (main.tscn) — furnished corridor with
## patrol, then transmit win screen. Saves /tmp/unified_corridor.png
## and /tmp/unified_win.png. Run under Xvfb.

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await physics_frame
	var level: Node2D = main.get_node("Level01")
	var player: CharacterBody2D = level.get_node("Player")
	var robot: CharacterBody2D = get_first_node_in_group("central_corridor_patrol")
	robot.global_position = Vector2(700, 360) * 3.0
	robot.velocity = Vector2.ZERO
	player.global_position = Vector2(610, 360) * 3.0
	player.velocity = Vector2.ZERO
	var camera: Camera2D = player.get_node("Camera2D")
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()
	for i in 30:
		await physics_frame
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/unified_corridor.png")
	print("saved /tmp/unified_corridor.png")
	# Transmit ending.
	var console: Node2D = level.get_node("TransmitConsole")
	player.global_position = console.global_position + Vector2(0, 80)
	player.velocity = Vector2.ZERO
	camera.reset_smoothing()
	await physics_frame
	level._on_interacted(console)
	var waited := 0.0
	while waited < 8.0 and not main.get_node("WinScreen").visible:
		await create_timer(0.25).timeout
		waited += 0.25
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/unified_win.png")
	print("saved /tmp/unified_win.png win_visible=", main.get_node("WinScreen").visible)
	quit()
