extends SceneTree
## Screenshots: new per-room patrol robots (director msg 1626).
## Run under Xvfb; saves /tmp/patrol_<room>.png for engine_room
## (furnace awake, telegraphing), laboratory (analyst) and
## command_center (commander inert by the transmit console).

func _shot(room: String, robot_pos: Vector2, player_pos: Vector2,
		wake: bool, wait_telegraph: bool) -> void:
	var play: Node2D = load(
		"res://scenes/levels/rooms/%s/play_%s.tscn" % [room, room]
	).instantiate()
	root.add_child(play)
	for i in 10:
		await physics_frame
	# Close any destiny-board modal so the room itself is visible.
	for modal in get_nodes_in_group("modal_panel"):
		if modal is CanvasItem:
			modal.visible = false
	var robot: CharacterBody2D = get_first_node_in_group(room + "_patrol")
	var player: CharacterBody2D = get_first_node_in_group("player")
	if wake and robot.has_method("wake"):
		robot.wake()
	robot.global_position = robot_pos * 3.0
	robot.velocity = Vector2.ZERO
	player.global_position = player_pos * 3.0
	player.velocity = Vector2.ZERO
	player.set("input_frozen", false)
	if player.has_node("Camera2D"):
		var camera: Camera2D = player.get_node("Camera2D")
		camera.zoom = Vector2.ONE
		camera.position_smoothing_enabled = false
		camera.reset_smoothing()
	if wait_telegraph:
		var frames := 0
		while frames < 420 and not robot.is_attacking():
			await physics_frame
			frames += 1
	else:
		for i in 30:
			await physics_frame
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/patrol_%s.png" % room)
	print("saved /tmp/patrol_%s.png state=%s" % [room, robot.state_name()])
	play.queue_free()
	await process_frame
	await process_frame


func _initialize() -> void:
	await _shot("engine_room", Vector2(829, 515), Vector2(895, 515),
		true, true)
	await _shot("laboratory", Vector2(500, 200), Vector2(565, 200),
		false, true)
	await _shot("command_center", Vector2(880, 285), Vector2(820, 245),
		false, false)
	quit()
