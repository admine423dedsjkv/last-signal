extends SceneTree
## Last Signal — engine_room guide-robot parts puzzle tests
## (2027-01-01, director instruction Telegram 1531).
## Run: godot --path . --script res://scripts/tests/test_engine_room_guide.gd
## (under Xvfb, not --headless). Exit 0 = all checks pass.
##
## The guide robot is found powered down in the engine room; the
## player collects its three parts (battery, processor, servo) and
## activates it by interacting with the body. Verifies: parts exist
## inside the floor polygon with Persian labels, the inactive robot
## does not follow or open talk dialogue, collecting updates the
## count and feedback message, activation is gated on all three
## parts, the activated robot talks/follows, and the whole setup is
## present in BOTH the standalone room and the assembled level_01
## (dual sync).

const MapData := preload("res://scripts/levels/rooms/engine_room/ship_map_data_engine_room.gd")
const PuzzleData := preload("res://scripts/levels/rooms/engine_room/guide_parts_puzzle_engine_room.gd")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/engine_room/engine_room.tscn")
const REASSEMBLED_SCENE: PackedScene = preload("res://scenes/levels/level_01_reassembled.tscn")

var _passed := 0
var _failed := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
		print("PASS ", label)
	else:
		_failed += 1
		push_error("FAIL " + label)
		print("FAIL ", label)


func _inside_floor(image_pos: Vector2) -> bool:
	var world := image_pos * MapData.MAP_SCALE
	for poly in MapData.floor_polygons():
		if Geometry2D.is_point_in_polygon(world, poly):
			return true
	return false


func _initialize() -> void:
	# --- data checks ---
	_check(PuzzleData.PARTS.size() == 3, "exactly 3 guide parts")
	var keys := {}
	for part in PuzzleData.PARTS:
		keys[part["key"]] = true
		_check(load(part["texture"]) != null,
			"part texture loads: " + str(part["key"]))
		_check(_inside_floor(part["pos"]),
			"part inside floor polygon: " + str(part["key"]))
		_check(str(part["name_fa"]).length() > 3,
			"Persian part name: " + str(part["key"]))
		_check((part["pos"] as Vector2).distance_to(MapData.SPAWN_IMAGE) > 13.0,
			"part clear of spawn interact range: " + str(part["key"]))
	_check(keys.has("battery") and keys.has("processor") and keys.has("servo"),
		"parts are battery + processor + servo")

	# --- live room (standalone flag false: must build anyway) ---
	var room: Node2D = ROOM_SCENE.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var robot: Node2D = room.get_node_or_null("GuideRobot")
	_check(robot != null, "GuideRobot body built without standalone")
	var puzzle: Node = room.get_node_or_null("GuidePartsPuzzle")
	_check(puzzle != null, "GuidePartsPuzzle built without standalone")
	if robot == null or puzzle == null:
		_finish()
		return
	_check(robot.is_in_group("guide_robot"), "robot in guide_robot group")
	_check(robot.is_in_group("interactable"), "robot in interactable group")
	_check(_inside_floor(robot.position / MapData.MAP_SCALE),
		"robot body inside floor polygon")
	_check(robot.get("activated") == false, "robot starts powered down")
	_check(int(robot.get("parts_found")) == 0, "robot parts_found starts 0")
	_check(int(robot.get("parts_needed")) == 3, "robot parts_needed is 3")

	var pickups: Array = puzzle.call("pickups")
	_check(pickups.size() == 3, "3 part pickups built (got %d)" % pickups.size())
	for pickup in pickups:
		_check(pickup.is_in_group("interactable"),
			"pickup interactable: " + str(pickup.get("part_key")))
		_check(str(pickup.get("interact_label")).begins_with("برداشتن"),
			"Persian pickup label: " + str(pickup.get("part_key")))

	# Inactive: examining the body reports missing parts, no talk.
	var start_pos: Vector2 = robot.position
	robot.call("interact")
	await process_frame
	_check(robot.call("is_dialogue_open"), "examining body opens report")
	_check(robot.get("activated") == false, "still inactive after examine")
	_check(str(robot.get("_lines")[0]).contains("خاموش"),
		"report says robot is powered down")
	robot.call("_close")
	for i in 30:
		await physics_frame
	_check(robot.position == start_pos, "inactive robot does not follow/move")

	# Collect two parts: count + feedback, activation still gated.
	pickups[0].call("interact")
	_check(int(puzzle.get("parts_found")) == 1, "parts_found 1 after first pickup")
	_check(int(robot.get("parts_found")) == 1, "robot told about first part")
	_check(str(pickups[0].get("message")).contains("۱ از ۳"),
		"feedback message shows ۱ از ۳")
	_check(not pickups[0].is_in_group("interactable"),
		"collected pickup leaves interactable group")
	pickups[1].call("interact")
	_check(int(robot.get("parts_found")) == 2, "robot told about second part")
	robot.call("interact")
	await process_frame
	_check(robot.get("activated") == false,
		"activation gated with only 2 of 3 parts")
	robot.call("_close")

	# Third part completes the set; body interaction activates.
	pickups[2].call("interact")
	_check(bool(puzzle.call("is_complete")), "puzzle complete after 3 parts")
	_check(str(pickups[2].get("message")).contains("۳ از ۳"),
		"feedback message shows ۳ از ۳")
	_check(str(robot.get("interact_label")).contains("فعال"),
		"robot label invites assembly when complete")
	robot.call("interact")
	await process_frame
	_check(robot.get("activated") == true, "robot activates with all parts")
	_check(robot.call("is_dialogue_open"), "activation dialogue opens")
	_check(str(robot.get("_lines")[0]).contains("ربات راهنمای سفینه"),
		"activation line introduces the guide")
	robot.call("_close")

	# Activated: talk works and answers are engine-room flavoured.
	robot.call("interact")
	await process_frame
	_check(robot.call("is_dialogue_open"), "activated robot talks")
	robot.call("_close")
	var answer: String = robot.call("_answer_for", "برق اضطراری چطور برمی‌گرده؟")
	_check(answer.contains("نیروگاه"), "guide answers about emergency power")
	room.queue_free()
	for i in 5:
		await process_frame

	# --- dual sync: assembled level_01 carries body + puzzle ---
	var level: Node2D = REASSEMBLED_SCENE.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	var level_puzzle: Node = level.get_node_or_null("GuidePartsPuzzle")
	_check(level_puzzle != null, "GuidePartsPuzzle in assembled level")
	if level_puzzle != null:
		_check(level_puzzle.call("pickups").size() == 3,
			"3 part pickups in assembled level")
	var engine_robot: Node = null
	for node in get_nodes_in_group("guide_robot"):
		if node.get("parts_needed") != null \
				and int(node.get("parts_needed")) == 3 \
				and node.get("activated") == false:
			engine_robot = node
	_check(engine_robot != null,
		"powered-down engine guide robot in assembled level")
	level.queue_free()
	_finish()


func _finish() -> void:
	print("RESULTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
