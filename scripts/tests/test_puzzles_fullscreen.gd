extends SceneTree
## Last Signal — fullscreen puzzles + item chain (director
## instruction, Telegram 1694; design 06 section 7).
##
## Every puzzle opens front-facing fullscreen (panel rect == the
## 640x360 viewport, opaque, modal_panel group, HUD hidden while
## open, restored on close), each room puzzle is gated by the item
## the previous room rewards, solving grants the next item, the
## medical valves grant med_key, the transmit console cannot win
## without signal_key, and the assembled level carries exactly one
## puzzle controller per room.

const T := preload("res://scripts/tests/test_lib.gd")

var t
var inv: Node
var hud: CanvasLayer


class StubHUD extends CanvasLayer:
	var message_text := ""

	func _ready() -> void:
		add_to_group("hud")

	func show_prompt(_text: String) -> void:
		pass

	func hide_prompt() -> void:
		pass

	func show_message(text: String) -> void:
		message_text = text

	func set_objective(_text: String) -> void:
		pass

	func show_area_hint(_text: String) -> void:
		pass

	func clear_hint() -> void:
		pass

	func flash(_color: Color) -> void:
		pass

	func set_puzzles_solved(_solved: int, _total: int) -> void:
		pass

	func setup_minimap(_a, _b, _c, _d, _e, _f) -> void:
		pass

	func set_minimap_outline(_a, _b) -> void:
		pass

	func set_minimap_area(_area: String) -> void:
		pass

	func mark_minimap_enemies(_origin: Vector2, _radius: float) -> void:
		pass

	func set_battery(_value: float, _max_value: float) -> void:
		pass

	func set_radar_status(_text: String) -> void:
		pass

	func set_inventory_text(_text: String) -> void:
		pass

	func set_health(_value: float, _max_value: float) -> void:
		pass


class StubPanel extends Control:
	func close() -> void:
		visible = false


func _initialize() -> void:
	t = T.new()
	await run()
	quit(t.report("fullscreen puzzles"))


func frames(n: int) -> void:
	for i in n:
		await process_frame


func key(panel: Control, code: Key) -> void:
	panel.call("handle_key", code)


func keys(panel: Control, codes: Array) -> void:
	for code in codes:
		key(panel, code)


func run() -> void:
	await process_frame
	inv = root.get_node_or_null("Inventory")
	t.truthy(inv != null, "Inventory autoload exists")
	if inv == null:
		return
	hud = StubHUD.new()
	root.add_child(hud)
	await frames(2)

	_test_catalog()
	await _test_existing_panels_fullscreen()
	await _test_room_puzzle("central_corridor", "PuzzleCentralCorridor", "", "energy_cell",
		[KEY_S, KEY_D, KEY_S, KEY_D, KEY_S, KEY_D, KEY_S, KEY_ENTER])
	await _test_room_puzzle("engine_room", "PuzzleEngineRoom", "med_key", "power_fuse",
		[KEY_D, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER, KEY_D, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER])
	await _test_room_puzzle("pilot_cabin", "PuzzlePilotCabin", "keycard", "antenna_code",
		[KEY_ENTER, KEY_D, KEY_ENTER, KEY_D, KEY_ENTER, KEY_A, KEY_A, KEY_ENTER],
		[KEY_ENTER, KEY_ENTER, KEY_ENTER, KEY_ENTER])
	await _test_room_puzzle("communications", "PuzzleCommunications", "antenna_code", "signal_key",
		[KEY_D, KEY_D, KEY_W, KEY_W, KEY_ENTER])
	await _test_room_puzzle("command_center", "PuzzleCommandCenter", "signal_key", "",
		[KEY_W, KEY_W, KEY_D, KEY_S, KEY_S, KEY_S, KEY_D, KEY_W, KEY_W, KEY_W, KEY_W, KEY_ENTER])
	await _test_standalone_training()
	await _test_medical_reward()
	await _test_assembled()


func _test_catalog() -> void:
	t.begin("item chain catalog")
	for item_id in ["med_key", "power_fuse", "antenna_code", "signal_key"]:
		var meta: Dictionary = inv.CATALOG.get(item_id, {})
		t.truthy(not meta.is_empty(), "catalog has " + item_id)
		t.truthy(str(meta.get("name_fa", "")).length() > 2, "Persian name: " + item_id)
		t.truthy(str(meta.get("desc_fa", "")).length() > 5, "Persian desc: " + item_id)
		t.truthy(ResourceLoader.exists(str(meta.get("icon", ""))), "icon exists: " + item_id)


func _check_fullscreen(panel: Control, label: String) -> void:
	t.eq(panel.call("panel_rect"), Rect2(Vector2.ZERO, Vector2(640, 360)),
		label + ": panel rect == viewport 640x360")
	t.truthy(panel.is_in_group("modal_panel"), label + ": in modal_panel group (Esc closes puzzle)")
	t.falsy(hud.visible, label + ": HUD hidden while open")


func _test_existing_panels_fullscreen() -> void:
	t.begin("existing medical/lab panels fullscreen")
	var cases := [
		["res://scripts/ui/medbay_puzzle_ui.gd", "prescription",
			{"slots": [{"compound": "", "dose": 0}, {"compound": "", "dose": 0},
				{"compound": "", "dose": 0}], "made": false, "clues": {}}],
		["res://scripts/levels/rooms/medical_wing/medbay_puzzle_ui_medical_wing.gd", "valve",
			{"valve": "rear", "open": false, "read": {}, "opened": []}],
		["res://scripts/ui/lab_puzzle_ui.gd", "optics",
			{"mirrors": {}, "solved": false, "message": ""}],
		["res://scripts/levels/rooms/laboratory/lab_puzzle_ui_laboratory.gd", "locked",
			{"message": "فیوز قدرت کم است."}],
	]
	for c in cases:
		var panel: Control = load(c[0]).new()
		panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(panel)
		await frames(1)
		panel.call("open", c[1], c[2])
		await frames(1)
		var label: String = c[0].get_file() + " " + c[1]
		_check_fullscreen(panel, label)
		t.near(float(panel.BG.a), 1.0, 0.001, label + ": background opaque")
		panel.call("close")
		await frames(1)
		t.truthy(hud.visible, label + ": HUD restored on close")
		panel.free()
	# Puzzle panel layers sit above the inventory panel (90).
	for fp in ["scripts/systems/medbay_mission.gd",
			"scripts/levels/rooms/medical_wing/medbay_mission_medical_wing.gd",
			"scripts/systems/lab_puzzles_mission.gd",
			"scripts/levels/rooms/laboratory/lab_puzzles_mission_laboratory.gd"]:
		var text := FileAccess.get_file_as_string("res://" + fp)
		t.truthy(text.contains("layer.layer = 95"), fp + ": puzzle layer 95")


## One room puzzle in assembled mode (standalone=false): locked
## without the required item, solvable with it, reward granted.
func _test_room_puzzle(room: String, node_name: String, required: String,
		reward: String, solve_keys: Array, wrong_keys: Array = [KEY_ENTER]) -> void:
	t.begin("puzzle " + room)
	inv.call("clear")
	var scene: PackedScene = load("res://scenes/levels/rooms/%s/%s.tscn" % [room, room])
	var room_node: Node2D = scene.instantiate()
	root.add_child(room_node)
	await frames(2)
	var puzzle: Node = room_node.get_node_or_null(node_name)
	t.truthy(puzzle != null, room + ": puzzle controller built as room child")
	if puzzle == null:
		room_node.queue_free()
		await frames(2)
		return
	t.falsy(bool(puzzle.get("standalone_training")), room + ": assembled mode enforces chain")
	var panel: Control = puzzle.call("panel")
	t.eq(int((panel.get_parent() as CanvasLayer).layer), 95, room + ": panel layer 95")
	if room != "command_center":
		var station: Node2D = puzzle.call("station")
		t.truthy(station != null and station.is_in_group("interactable"),
			room + ": interactable station spawned")
	if required != "":
		puzzle.call("open_puzzle")
		await frames(1)
		t.truthy(bool(puzzle.call("is_open")), room + ": locked page opens")
		t.truthy(bool(puzzle.call("is_locked")), room + ": locked without " + required)
		_check_fullscreen(panel, room + " locked")
		# Confirm on the locked page closes it; nothing is granted.
		key(panel, KEY_ENTER)
		await frames(1)
		t.falsy(bool(puzzle.call("is_open")), room + ": locked page closes")
		t.truthy(hud.visible, room + ": HUD restored after locked page")
		t.falsy(bool(puzzle.get("solved")), room + ": not solvable without " + required)
		inv.call("add", required, 1)
	puzzle.call("open_puzzle")
	await frames(1)
	t.falsy(bool(puzzle.call("is_locked")), room + ": unlocked with required item")
	_check_fullscreen(panel, room)
	# Wrong attempt first: feedback, no dead end, still open.
	keys(panel, wrong_keys)
	await frames(1)
	if not bool(puzzle.get("solved")):
		t.truthy(str(panel.get("message")) != "", room + ": wrong attempt gives feedback")
		t.truthy(bool(puzzle.call("is_open")), room + ": wrong attempt keeps puzzle open")
	keys(panel, solve_keys)
	await frames(1)
	t.truthy(bool(puzzle.get("solved")), room + ": solved with clue sequence")
	if reward != "":
		t.truthy(bool(inv.call("has", reward)), room + ": reward granted: " + reward)
	key(panel, KEY_ESCAPE)
	await frames(1)
	t.falsy(bool(puzzle.call("is_open")), room + ": Esc closes puzzle")
	t.truthy(hud.visible, room + ": HUD restored after solve")
	room_node.queue_free()
	await frames(2)


func _test_standalone_training() -> void:
	t.begin("standalone training bypass")
	inv.call("clear")
	var room_node: Node2D = load(
		"res://scenes/levels/rooms/engine_room/engine_room.tscn").instantiate()
	room_node.set("standalone", true)
	root.add_child(room_node)
	await frames(2)
	var puzzle: Node = room_node.get_node_or_null("PuzzleEngineRoom")
	t.truthy(puzzle != null, "standalone engine puzzle present")
	if puzzle != null:
		t.truthy(bool(puzzle.get("standalone_training")), "standalone = training mode")
		puzzle.call("open_puzzle")
		await frames(1)
		t.falsy(bool(puzzle.call("is_locked")),
			"standalone puzzle not locked without med_key")
		t.truthy(bool(puzzle.call("panel").get("training")),
			"training note flagged on panel")
		key(puzzle.call("panel"), KEY_ESCAPE)
		await frames(1)
	room_node.queue_free()
	await frames(2)


func _test_medical_reward() -> void:
	t.begin("medical valves reward med_key")
	for fp in ["res://scripts/systems/medbay_mission.gd",
			"res://scripts/levels/rooms/medical_wing/medbay_mission_medical_wing.gd"]:
		inv.call("clear")
		var mission: Node = load(fp).new()
		root.add_child(mission)
		await frames(1)
		var level_stub := Node2D.new()
		root.add_child(level_stub)
		mission.set("_level", level_stub)
		mission.set("_panel", StubPanel.new())
		mission.set("valves_opened", ["rear", "storage", "cryo"])
		mission.call("_on_panel_solved", "valve")
		await frames(1)
		t.truthy(bool(inv.call("has", "med_key")),
			fp.get_file() + ": valves solved grants med_key")
		mission.queue_free()
		level_stub.queue_free()
		await frames(2)


func _test_assembled() -> void:
	t.begin("assembled level: one controller per room + transmit gate")
	inv.call("clear")
	var level: Node2D = load("res://scenes/levels/level_01_reassembled.tscn").instantiate()
	root.add_child(level)
	await frames(3)
	var counts := {}
	for node in get_nodes_in_group("fullscreen_puzzle"):
		if level.is_ancestor_of(node):
			var room_key := str(node.get_meta("room_key"))
			counts[room_key] = int(counts.get(room_key, 0)) + 1
	for room in ["central_corridor", "engine_room", "pilot_cabin",
			"communications", "command_center"]:
		t.eq(int(counts.get(room, 0)), 1, "exactly one puzzle controller: " + room)
	var console: Node2D = level.get_node_or_null("TransmitConsole")
	t.truthy(console != null, "transmit console present")
	var puzzle: Node = level.get_node_or_null("PuzzleCommandCenter")
	t.truthy(puzzle != null, "command puzzle controller in assembled level")
	if console == null or puzzle == null:
		level.queue_free()
		await frames(2)
		return
	# Without signal_key: locked fullscreen page, no win.
	level.call("_on_interacted", console)
	await frames(1)
	t.truthy(bool(puzzle.call("is_open")), "transmit opens alignment puzzle")
	t.truthy(bool(puzzle.call("is_locked")), "transmit locked without signal_key")
	t.truthy(bool(level.get_node("Player").get("input_frozen")),
		"player frozen while puzzle open")
	_check_fullscreen(puzzle.call("panel"), "command locked")
	t.falsy(bool(level.get("signal_sent")), "no win without signal_key")
	key(puzzle.call("panel"), KEY_ESCAPE)
	await frames(1)
	t.falsy(bool(level.get("signal_sent")), "still no win after closing locked page")
	t.falsy(bool(level.get_node("Player").get("input_frozen")),
		"player unfrozen after puzzle closes")
	# With signal_key: align the waves, close, transmit runs to win.
	inv.call("add", "signal_key", 1)
	level.call("_on_interacted", console)
	await frames(1)
	t.falsy(bool(puzzle.call("is_locked")), "transmit unlocked with signal_key")
	keys(puzzle.call("panel"),
		[KEY_W, KEY_W, KEY_D, KEY_S, KEY_S, KEY_S, KEY_D, KEY_W, KEY_W, KEY_W, KEY_W, KEY_ENTER])
	await frames(1)
	t.truthy(bool(puzzle.get("solved")), "alignment solved in assembled level")
	key(puzzle.call("panel"), KEY_ENTER)
	var waited := 0.0
	while waited < 9.0 and not bool(level.get("signal_sent")):
		await create_timer(0.25).timeout
		waited += 0.25
	t.truthy(bool(level.get("signal_sent")), "solve -> transmit sequence -> signal sent")
	level.queue_free()
	await frames(2)
