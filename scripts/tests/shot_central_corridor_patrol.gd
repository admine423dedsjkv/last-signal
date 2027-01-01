extends SceneTree
## Screenshot: corridor patrol robot «گشت‌زن» telegraphing the player.
## Run under Xvfb; saves /tmp/corridor_patrol.png.

func _initialize() -> void:
	var play: Node2D = load(
		"res://scenes/levels/rooms/central_corridor/play_central_corridor.tscn"
	).instantiate()
	root.add_child(play)
	for i in 10:
		await physics_frame
	var robot: CharacterBody2D = get_first_node_in_group(
		"central_corridor_patrol")
	var player: CharacterBody2D = get_first_node_in_group("player")
	robot.global_position = Vector2(760, 360) * 3.0
	robot.velocity = Vector2.ZERO
	player.global_position = Vector2(830, 360) * 3.0
	player.velocity = Vector2.ZERO
	var camera: Camera2D = player.get_node("Camera2D")
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()
	# Wait until the telegraph is showing, then capture mid-warning.
	var frames := 0
	while frames < 420 and not robot.is_attacking():
		await physics_frame
		frames += 1
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/corridor_patrol.png")
	print("robot=",robot.global_position," player=",player.global_position)
	print("saved /tmp/corridor_patrol.png state=", robot.state_name(),
		" telegraph=", robot.telegraph_remaining())
	quit()
