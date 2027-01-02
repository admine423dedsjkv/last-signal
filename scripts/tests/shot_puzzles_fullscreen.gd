extends SceneTree
## Screenshots: every fullscreen puzzle front view (Telegram 1694).
## Run under Xvfb; saves /tmp/puzzle_<room>.png for medical_wing,
## engine_room, laboratory, pilot_cabin, communications,
## command_center and central_corridor. Required items are granted
## first so each shot shows the real (unlocked, assembled-mode)
## panel, not the locked page or the training note.


func _capture(path: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


func _shot_existing_ui(script_path: String, mode: String, state: Dictionary,
		path: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 95
	root.add_child(layer)
	var panel: Control = load(script_path).new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	layer.add_child(panel)
	await process_frame
	panel.call("open", mode, state)
	await _capture(path)
	layer.queue_free()
	await process_frame
	await process_frame


func _shot_room(room: String, node_name: String, required: String,
		path: String) -> void:
	var inv: Node = root.get_node("Inventory")
	inv.call("clear")
	if required != "":
		inv.call("add", required, 1)
	var room_node: Node2D = load(
		"res://scenes/levels/rooms/%s/%s.tscn" % [room, room]).instantiate()
	root.add_child(room_node)
	await process_frame
	await process_frame
	var puzzle: Node = room_node.get_node(node_name)
	puzzle.call("open_puzzle")
	await _capture(path)
	room_node.queue_free()
	await process_frame
	await process_frame


func _initialize() -> void:
	await process_frame
	await _shot_existing_ui("res://scripts/ui/medbay_puzzle_ui.gd", "prescription", {
		"slots": [{"compound": "analgesic", "dose": 250},
			{"compound": "antiinflam", "dose": 150},
			{"compound": "", "dose": 0}],
		"made": false, "taken": false, "fail_hint": "",
		"clues": {"board": true, "label": true, "log": false},
	}, "/tmp/puzzle_medical_wing.png")
	await _shot_room("engine_room", "PuzzleEngineRoom", "med_key",
		"/tmp/puzzle_engine_room.png")
	await _shot_existing_ui("res://scripts/ui/lab_puzzle_ui.gd", "optics", {
		"mirrors": {Vector2i(2, 1): "/", Vector2i(2, 3): "/", Vector2i(4, 3): "\\"},
		"solved": false, "ai_event": false, "dim": false, "message": "",
	}, "/tmp/puzzle_laboratory.png")
	await _shot_room("pilot_cabin", "PuzzlePilotCabin", "keycard",
		"/tmp/puzzle_pilot_cabin.png")
	await _shot_room("communications", "PuzzleCommunications", "antenna_code",
		"/tmp/puzzle_communications.png")
	await _shot_room("command_center", "PuzzleCommandCenter", "signal_key",
		"/tmp/puzzle_command_center.png")
	await _shot_room("central_corridor", "PuzzleCentralCorridor", "",
		"/tmp/puzzle_central_corridor.png")
	quit()
