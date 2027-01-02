extends SceneTree
## ORION lab puzzles 1-3 — tests for the lab missions.
## Run: godot --headless --path . --script res://scripts/tests/test_lab_puzzles.gd
## Exit 0 = all checks pass.
##
## Two halves: pure-logic tests on LabPuzzles (no scene) and scene
## tests on a live level_01 with MedbayMission.new_game_enabled set
## (the new-game flag — the stale test_runner suite never sets it,
## so it sees no change). The scene half drives the real flow: S
## opens each panel, the AI event fires once on a near-miss, the
## chip order + gray rejection, the touchpad rhythm (real press
## durations), the chain locks, and the keycard pickup. Placement
## is validated twice: cell rules (floor of the named part, not a
## wall, not a solid prop's centre) and BFS reachability from the
## lab's door-1 entry cell over walkable cells.

const LabPuzzles := preload("res://scripts/systems/lab_puzzles.gd")
const LabData := preload("res://scripts/levels/lab_block_data.gd")
const LabMission := preload("res://scripts/systems/lab_puzzles_mission.gd")
const MedbayMission := preload("res://scripts/systems/medbay_mission.gd")
const AudioManagerScript := preload("res://scripts/audio/audio_manager.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")

## Door 1 (lab south door, cols 11-12): the cell just inside.
const DOOR1_ENTRY := Vector2i(12, 26)

var _passed := 0
var _failed := 0
var _level: Node2D
var _mission: Node
var _player: CharacterBody2D
var _audio: Node
var _solved_signal_ids: Array = []
var _gs: Node


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


## Minimal HUD stand-in (same methods the level, missions and
## player call). Copied from test_medbay_missions.gd + flash().
class StubHUD extends CanvasLayer:
	var objective_text := ""
	var prompt_text := ""
	var prompt_visible := false
	var message_text := ""
	var message_calls := 0
	var messages: Array = []
	var flash_calls := 0

	func show_prompt(t: String) -> void:
		prompt_text = t
		prompt_visible = true

	func hide_prompt() -> void:
		prompt_visible = false

	func show_message(t: String) -> void:
		message_text = t
		message_calls += 1
		messages.append(t)

	func set_objective(t: String) -> void:
		objective_text = t

	func flash(_c: Color) -> void:
		flash_calls += 1

	func set_minimap_area(_a: String) -> void:
		pass

	func set_radar_status(_t: String) -> void:
		pass

	func set_battery(_v: float, _m: float) -> void:
		pass

	func set_inventory_text(_t: String) -> void:
		pass


func _initialize() -> void:
	_gs = root.get_node("GameState")
	_gs.reset_all()
	_gs.puzzle_solved.connect(_on_puzzle_solved)
	_test_trace()
	_test_chips()
	_test_rhythm()
	_test_chain_and_state()
	await _test_scene()
	_finish()


func _on_puzzle_solved(id: int) -> void:
	_solved_signal_ids.append(id)


func _finish() -> void:
	print("test_lab_puzzles: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## --- Pure logic: puzzle 1 (beam trace). ---
func _test_trace() -> void:
	var solved: Dictionary = LabPuzzles.MIRRORS_SOLVED.duplicate()
	_check(LabPuzzles.trace(solved) == ["V", "G", "R"], "trace: solved mirrors give [V,G,R]", str(LabPuzzles.trace(solved)))
	_check(LabPuzzles.is_solved(solved), "trace: is_solved true for the solution")
	var init: Dictionary = LabPuzzles.MIRRORS_INITIAL.duplicate()
	_check(LabPuzzles.trace(init) == [], "trace: initial mirrors lose the beam", str(LabPuzzles.trace(init)))
	_check(not LabPuzzles.is_solved(init), "trace: is_solved false initially")
	# Toggle flips both ways.
	var m: Dictionary = LabPuzzles.MIRRORS_INITIAL.duplicate()
	LabPuzzles.toggle_mirror(m, Vector2i(2, 1))
	_check(str(m[Vector2i(2, 1)]) == "\\", "trace: toggle / -> \\")
	LabPuzzles.toggle_mirror(m, Vector2i(2, 1))
	_check(str(m[Vector2i(2, 1)]) == "/", "trace: toggle \\ -> /")
	# Enumerate all 8 mirror states: exactly one reaches the sensor
	# (the solution), exactly one is a near-miss ([V,G]), and no
	# beam ever visits a decoy cell (1,0) or (5,1).
	var reaching := 0
	var near_misses := 0
	var decoy_hit := false
	for bits in 8:
		var mm := {}
		for i in 3:
			mm[LabPuzzles.MIRROR_CELLS[i]] = "\\" if (bits >> i) & 1 == 1 else "/"
		var seen: Array = LabPuzzles.trace(mm)
		if not seen.is_empty() and LabPuzzles.trace_path(mm).has(LabPuzzles.SENSOR):
			reaching += 1
			_check(seen == ["V", "G", "R"], "trace: the only reaching state is [V,G,R]", str(seen))
		if LabPuzzles.is_near_miss(mm):
			near_misses += 1
			_check(mm == {Vector2i(2, 1): "\\", Vector2i(2, 3): "\\", Vector2i(4, 3): "\\"}, "trace: near-miss is exactly (\\,\\,\\)", str(mm))
		var path: Array = LabPuzzles.trace_path(mm)
		if path.has(Vector2i(1, 0)) or path.has(Vector2i(5, 1)):
			decoy_hit = true
	_check(reaching == 1, "trace: exactly 1 of 8 states reaches the sensor", str(reaching))
	_check(near_misses == 1, "trace: exactly 1 of 8 states is a near-miss", str(near_misses))
	_check(not decoy_hit, "trace: no beam ever visits a decoy cell")
	# The solved path goes start -> A -> V -> B -> G -> C -> R -> sensor.
	var spath: Array = LabPuzzles.trace_path(solved)
	_check(spath == [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0)], "trace: solved path cells in order", str(spath))


## --- Pure logic: puzzle 2 (chips). ---
func _test_chips() -> void:
	var slots: Array = []
	var res: Dictionary = LabPuzzles.chip_try(slots, "X")
	_check(not bool(res["ok"]) and str(res["reason"]) == "glitch", "chips: gray chip is a glitch")
	_check(slots.is_empty(), "chips: gray chip is not added to slots")
	res = LabPuzzles.chip_try(slots, "V")
	_check(bool(res["ok"]) and not bool(res["solved"]), "chips: V placed, not solved yet")
	_check(slots == ["V"], "chips: slots hold V after one placement", str(slots))
	# chip_try judges only the completed triplet: a wrong second
	# chip is still "ok" until the third chip completes the order.
	res = LabPuzzles.chip_try(slots, "R")
	_check(bool(res["ok"]) and not bool(res["solved"]), "chips: R as second chip is still ok (judged at the third)")
	_check(slots == ["V", "R"], "chips: slots hold V,R after two placements", str(slots))
	res = LabPuzzles.chip_try(slots, "G")
	_check(not bool(res["ok"]) and str(res["reason"]) == "wrong", "chips: V,R,G is the wrong order")
	_check(slots.is_empty(), "chips: wrong order clears the slots")
	slots.clear()
	LabPuzzles.chip_try(slots, "V")
	LabPuzzles.chip_try(slots, "G")
	res = LabPuzzles.chip_try(slots, "V")
	_check(not bool(res["ok"]) and str(res["reason"]) == "wrong", "chips: V,G,V is the wrong order")
	_check(slots.is_empty(), "chips: wrong order clears the slots")
	slots.clear()
	LabPuzzles.chip_try(slots, "V")
	LabPuzzles.chip_try(slots, "V")
	LabPuzzles.chip_try(slots, "V")
	_check(slots.is_empty(), "chips: V,V,V is wrong and clears")
	slots.clear()
	LabPuzzles.chip_try(slots, "V")
	LabPuzzles.chip_try(slots, "G")
	res = LabPuzzles.chip_try(slots, "R")
	_check(bool(res["ok"]) and bool(res["solved"]), "chips: V,G,R solves")
	_check(slots == ["V", "G", "R"], "chips: solved slots stay V,G,R", str(slots))


## --- Pure logic: puzzle 3 (rhythm). ---
func _test_rhythm() -> void:
	_check(LabPuzzles.classify_press(0.1) == "S", "rhythm: 0.10s is S")
	_check(LabPuzzles.classify_press(0.24) == "S", "rhythm: 0.24s is S")
	_check(LabPuzzles.classify_press(0.25) == "M", "rhythm: 0.25s boundary is M")
	_check(LabPuzzles.classify_press(0.4) == "M", "rhythm: 0.40s is M")
	_check(LabPuzzles.classify_press(0.59) == "M", "rhythm: 0.59s is M")
	_check(LabPuzzles.classify_press(0.6) == "L", "rhythm: 0.60s boundary is L")
	_check(LabPuzzles.classify_press(0.8) == "L", "rhythm: 0.80s is L")
	_check(LabPuzzles.classify_press(1.5) == "L", "rhythm: 1.50s is L")
	_check(LabPuzzles.rhythm_matches(["S", "S", "S", "L", "M", "M"]), "rhythm: target matches")
	_check(not LabPuzzles.rhythm_matches(["S", "S", "S", "L", "M", "S"]), "rhythm: last tap wrong does not match")
	_check(not LabPuzzles.rhythm_matches(["S", "S", "S", "L", "M"]), "rhythm: short pattern does not match")
	# The doc's beats classify to the target.
	var classes: Array = []
	for b in LabPuzzles.BEATS:
		classes.append(LabPuzzles.classify_press(float(b)))
	_check(classes == ["S", "S", "S", "L", "M", "M"], "rhythm: doc beats classify to the target", str(classes))


## --- Pure logic: chain locks + _gs. ---
func _test_chain_and_state() -> void:
	var none := {1: false, 2: false, 3: false}
	_check(LabPuzzles.lock_message(1, none) == "", "chain: puzzle 1 never locked")
	_check(LabPuzzles.lock_message(2, none) != "", "chain: puzzle 2 locked until 1 solved")
	_check(LabPuzzles.lock_message(3, none) != "", "chain: puzzle 3 locked until 2 solved")
	var one := {1: true, 2: false, 3: false}
	_check(LabPuzzles.lock_message(2, one) == "", "chain: puzzle 2 opens after 1")
	_check(LabPuzzles.lock_message(3, one) != "", "chain: puzzle 3 still locked after 1")
	var two := {1: true, 2: true, 3: false}
	_check(LabPuzzles.lock_message(3, two) == "", "chain: puzzle 3 opens after 2")
	_check(_gs.light_order == ["V", "G", "R"], "state: light_order is V,G,R")
	_check(not bool(_gs.solved.get(1, true)) and not bool(_gs.solved.get(2, true)) and not bool(_gs.solved.get(3, true)), "state: nothing solved at start")
	_check(_gs.has_keycard == false, "state: no keycard at start")
	_solved_signal_ids.clear()
	_gs.solve(1)
	_check(bool(_gs.solved.get(1, false)), "state: solve(1) marks puzzle 1")
	_check(_solved_signal_ids == [1], "state: solve(1) emits puzzle_solved(1)", str(_solved_signal_ids))
	_gs.reset_all()
	_check(not bool(_gs.solved.get(1, true)), "state: reset_all clears puzzle 1")

## --- Scene tests: live level_01, new-game flag on. ---
func _test_scene() -> void:
	MedbayMission.new_game_enabled = true
	_level = LEVEL_SCENE.instantiate()
	root.add_child(_level)
	await create_timer(0.5).timeout
	var hud := StubHUD.new()
	hud.name = "StubHUD"
	hud.add_to_group("hud")
	root.add_child(hud)
	await create_timer(0.2).timeout
	_mission = _level.get_node("LabPuzzles")
	_player = _level.get_node("Player")
	_check(_mission != null, "scene: LabPuzzles mission exists")
	_check(_player != null, "scene: player exists")
	# A real AudioManager (the level has none; the main scene owns
	# it in the game). It must exist before any panel opens.
	_audio = AudioManagerScript.new()
	_audio.name = "TestAudioManager"
	root.add_child(_audio)
	await create_timer(0.5).timeout
	_check(not bool(_audio.get("_lab_music_on")), "music: silent at mission ready — only while solving")
	_check(not _any_layer_playing(), "music: no layer playing at mission ready")
	_check(not _audio.is_ambient_playing(), "music: ambient silent at mission ready")
	_test_placement_rules()
	_test_bfs_reachability()
	_test_station_nodes()
	await _test_objective_in_lab(hud)
	await _test_destiny_board()
	await _test_tracker_lock(hud)
	await _test_optics_flow(hud)
	await _test_vault_lock(hud)
	await _test_tracker_flow(hud)
	await _test_touchpad_flow(hud)
	MedbayMission.new_game_enabled = false
	_gs.reset_all()


## Walkable cells of the lab slot: the ship's lab room is open
## floor — every cell of BLOCK_BOUNDS except the lab block's
## perimeter walls and solid prop centre cells. (Part floor cells
## are a subset; the gaps between parts and the strip between the
## south doors and the block are plain ship floor the player can
## walk on — e.g. door-1 entry (12,26) belongs to no part.)
func _walkable_cells() -> Dictionary:
	var walk := {}
	for y in range(LabData.BLOCK_BOUNDS.size.y):
		for x in range(LabData.BLOCK_BOUNDS.size.x):
			walk[Vector2i(x, y)] = true
	for row in LabData.lab_props():
		if bool(row[3]):
			var src := Vector2i(int(row[1]) / LabData.CELL, int(row[2]) / LabData.CELL)
			var final: Vector2i = LabData.transform_cell(LabData.prop_part(row), src.x, src.y)
			walk.erase(final)
	for c in LabData.perimeter_wall_cells():
		walk.erase(c)
	for c in LabData.DOOR_GAP_CELLS:
		walk[c] = true
	return walk


func _check_cell_rules(cell: Vector2i, part: String, label: String) -> void:
	var walk := _walkable_cells()
	var walls: Array = LabData.perimeter_wall_cells()
	_check(LabData.part_cells(part).has(cell), "placement: %s is floor of part %s" % [label, part], str(cell))
	_check(walk.has(cell), "placement: %s is a walkable cell" % label, str(cell))
	_check(not walls.has(cell), "placement: %s is not a perimeter wall" % label, str(cell))
	_check(not LabData.DOOR_GAP_CELLS.has(cell), "placement: %s is not on a door gap" % label, str(cell))
	var free_neighbour := false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if walk.has(cell + d):
			free_neighbour = true
	_check(free_neighbour, "placement: %s has a free neighbour to stand on" % label, str(cell))


func _test_placement_rules() -> void:
	_check_cell_rules(LabPuzzles.OPTICS_CELL, "E", "optics table")
	_check_cell_rules(LabPuzzles.TRACKER_CELL, "V", "tracker device")
	_check_cell_rules(LabPuzzles.VAULT_CELL, "Z", "sample vault")
	for cid in ["V", "G", "R", "X"]:
		_check_cell_rules(LabPuzzles.CHIP_CELLS[cid], "V", "chip " + cid)


func _bfs(from: Vector2i, to: Vector2i, walk: Dictionary) -> bool:
	var seen := {from: true}
	var queue: Array = [from]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == to:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + d
			if walk.has(nxt) and not seen.has(nxt):
				seen[nxt] = true
				queue.append(nxt)
	return false


func _approach_cell(cell: Vector2i, walk: Dictionary) -> Vector2i:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if walk.has(cell + d):
			return cell + d
	return cell


func _test_bfs_reachability() -> void:
	var walk := _walkable_cells()
	_check(walk.has(DOOR1_ENTRY), "reach: door-1 entry cell is walkable", str(DOOR1_ENTRY))
	for station_cell in [LabPuzzles.OPTICS_CELL, LabPuzzles.TRACKER_CELL, LabPuzzles.VAULT_CELL]:
		var approach := _approach_cell(station_cell, walk)
		_check(_bfs(DOOR1_ENTRY, approach, walk), "reach: door 1 -> %s approach %s" % [str(station_cell), str(approach)])
	var chips_approach := _approach_cell(LabPuzzles.CHIP_CELLS["G"], walk)
	_check(_bfs(DOOR1_ENTRY, chips_approach, walk), "reach: door 1 -> chips approach", str(chips_approach))


func _test_station_nodes() -> void:
	for node_name in ["OpticsTable", "TrackerDevice", "SampleVault", "Chip_V", "Chip_G", "Chip_R", "Chip_X"]:
		_check(_mission.get_node_or_null(node_name) != null, "scene: station node exists: " + node_name)
	_check(_mission.get_node("OpticsTable").global_position.distance_to(LabMission.cell_world(LabPuzzles.OPTICS_CELL)) < 1.0, "scene: optics table at its cell")
	_check(_mission.get_node("TrackerDevice").global_position.distance_to(LabMission.cell_world(LabPuzzles.TRACKER_CELL)) < 1.0, "scene: tracker at its cell")
	_check(_mission.get_node("SampleVault").global_position.distance_to(LabMission.cell_world(LabPuzzles.VAULT_CELL)) < 1.0, "scene: vault at its cell")
	for cid in ["V", "G", "R", "X"]:
		_check(_mission.get_node("Chip_" + cid).global_position.distance_to(LabMission.cell_world(LabPuzzles.CHIP_CELLS[cid])) < 1.0, "scene: chip %s at its cell" % cid)


func _teleport_to_cell(cell: Vector2i, dx: float = 24.0) -> void:
	_player.global_position = LabMission.cell_world(cell) + Vector2(dx, 0)
	_player.velocity = Vector2.ZERO
	await create_timer(0.15).timeout


## Teleport next to a station and press S (medbay pattern:
## action_press + physics frames, so the mission's just_pressed
## check sees it).
func _press_s_near(cell: Vector2i, dx: float = 24.0) -> void:
	_player.global_position = LabMission.cell_world(cell) + Vector2(dx, 0)
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_down")
	await physics_frame
	await physics_frame
	Input.action_release("move_down")
	await create_timer(0.1).timeout


## One key tap for the panel (medbay pattern: physical keycode +
## process frames).
func _press_key(code: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


## Hold Space for `secs` real seconds, then release (the touchpad
## classifies the press by its real duration).
func _tap(secs: float) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = KEY_SPACE
	down.pressed = true
	Input.parse_input_event(down)
	if secs > 0.05:
		await create_timer(secs).timeout
	else:
		await process_frame
	var up := InputEventKey.new()
	up.physical_keycode = KEY_SPACE
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


func _panel() -> Control:
	return _mission.get("_panel")


## Lab music (panel-gated, 2026-12-01): only while a puzzle panel
## is open. Helpers read the AudioManager's layer state.
func _layer_volumes() -> Array:
	var out := []
	for lp in (_audio.get("_layer_players") as Array):
		out.append(float(lp.volume_db))
	return out


func _any_layer_playing() -> bool:
	for lp in (_audio.get("_layer_players") as Array):
		if bool(lp.playing):
			return true
	return false


func _check_music(on: bool, vols: Array, label: String) -> void:
	_check(bool(_audio.get("_lab_music_on")) == on, "music: " + label + " on=" + str(on), "lab_music_on=" + str(_audio.get("_lab_music_on")))
	_check(_layer_volumes() == vols, "music: " + label + " volumes " + str(vols), str(_layer_volumes()))
	# The ambient hum follows the same gate: on exactly when a
	# panel is open, silent otherwise.
	_check(_audio.is_ambient_playing() == on, "music: " + label + " ambient playing=" + str(on), "is_ambient_playing=" + str(_audio.is_ambient_playing()))
	if on:
		_check(_any_layer_playing(), "music: " + label + " a layer is playing")
	else:
		_check(not _any_layer_playing(), "music: " + label + " no layer playing")


func _test_objective_in_lab(hud: StubHUD) -> void:
	await _teleport_to_cell(DOOR1_ENTRY, 0.0)
	await create_timer(0.2).timeout
	_check(hud.objective_text == _mission.current_text(), "scene: lab objective shows in the lab", hud.objective_text)
	# Walking in the lab with no panel open: silence.
	_check(not bool(_audio.get("_lab_music_on")), "music: still silent walking in the lab (no panel open)")
	_check(not _audio.is_ambient_playing(), "music: ambient still silent walking in the lab")


func _test_destiny_board() -> void:
	# Entering the lab auto-opens the board once (the player was
	# teleported in by _test_objective_in_lab).
	for i in 3:
		await physics_frame
	var board: Control = _mission.get("_board")
	_check(board != null, "board: mission builds the destiny board")
	_check(board.visible, "board: auto-opens on entering the lab")
	_check(bool(_player.get("input_frozen")), "board: player frozen while the board is open")
	var rows: Array = _mission.get_objectives()
	_check(rows.size() == 3, "board: lab has 3 objectives", str(rows.size()))
	var ids: Array = []
	for r in rows:
		ids.append(str((r as Dictionary).get("id", "")))
	_check(ids == ["puzzle_light", "puzzle_chips", "puzzle_rhythm"], "board: objective ids in order", str(ids))
	var all_undone := true
	for r in rows:
		if bool((r as Dictionary).get("done", true)):
			all_undone = false
	_check(all_undone, "board: all objectives undone at entry")
	_check(board.board_title() == "تابلوی سرنوشت — آزمایشگاه", "board: lab title", board.board_title())
	# Ticks flip: solve(1) fires puzzle_solved → live refresh.
	# Restored after, so the lock/flow tests below start from a
	# fresh mission.
	_gs.solve(1)
	rows = _mission.get_objectives()
	_check(bool(rows[0]["done"]), "board: puzzle 1 tick flips on solve")
	_check(bool(board.objectives()[0]["done"]), "board: open board refreshes live on puzzle_solved")
	_gs.reset_all()
	_mission._refresh_board()
	# B reopens after dismiss; Esc and the close button dismiss.
	_mission._close_board()
	_check(not board.visible and not bool(_mission.get("_board_open")), "board: close hides it")
	_check(not bool(_player.get("input_frozen")), "board: player unfrozen after close")
	Input.action_press("destiny_board")
	await physics_frame
	await physics_frame
	Input.action_release("destiny_board")
	_check(board.visible, "board: B reopens after dismiss")
	await _press_key(KEY_ESCAPE)
	_check(not board.visible, "board: Esc closes it")
	Input.action_press("destiny_board")
	await physics_frame
	await physics_frame
	Input.action_release("destiny_board")
	_check(board.visible, "board: B reopens again for the button test")
	var btn: Button = board.get("_close_button")
	btn.pressed.emit()
	_check(not board.visible, "board: close button closes it")


func _test_tracker_lock(hud: StubHUD) -> void:
	await _press_s_near(LabPuzzles.TRACKER_CELL)
	_check(not _panel().visible, "scene: tracker locked before puzzle 1")
	_check(hud.message_text != "", "scene: tracker lock shows a message", hud.message_text)


func _test_optics_flow(hud: StubHUD) -> void:
	# Item chain (Telegram 1694): without the engine room's power
	# fuse the optics table is a fullscreen locked page; with it,
	# the real optics panel opens.
	var inv: Node = root.get_node("Inventory")
	inv.call("clear")
	await _press_s_near(LabPuzzles.OPTICS_CELL)
	_check(_panel().visible and str(_panel().get("mode")) == "locked",
		"scene: optics locked without power_fuse")
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not _panel().visible, "scene: locked page closes with Esc")
	inv.call("add", "power_fuse", 1)
	await _press_s_near(LabPuzzles.OPTICS_CELL)
	var panel: Control = _panel()
	_check(panel.visible and str(panel.get("mode")) == "optics", "scene: S opens the optics panel")
	_test_sensor_text_fits(panel)
	# Music starts with the panel: base only (nothing solved yet).
	_check_music(true, [-6.0, -80.0, -80.0], "optics open: base only")
	# Esc closes the panel and the music stops with it; S reopens.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not panel.visible, "music: Esc closes the optics panel")
	_check_music(false, [-6.0, -80.0, -80.0], "optics closed by Esc: silent")
	await _press_s_near(LabPuzzles.OPTICS_CELL)
	_check(panel.visible and str(panel.get("mode")) == "optics", "music: S reopens the optics panel")
	_check_music(true, [-6.0, -80.0, -80.0], "optics reopened: base only")
	# Near-miss: A -> \, then B -> \ gives trace [V,G] and fires
	# the AI event exactly once.
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	var state: Dictionary = _mission.get("_optics_state")
	_check(bool(state["ai_event"]), "scene: AI event fired on the near-miss")
	_check(bool(state["dim"]), "scene: AI event cut the lights (dim)")
	_check(str(state["mirrors"][Vector2i(2, 1)]) == "/", "scene: AI event scrambled mirror A back to /")
	_check(hud.flash_calls >= 1, "scene: AI event flashed the emergency colour")
	_check(panel.visible, "scene: optics panel stays open after the AI event")
	# Solve: A -> \ and C -> / (B is already \).
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.2).timeout
	_check(bool(_gs.solved.get(1, false)), "scene: puzzle 1 solved")
	_check(not panel.visible, "scene: optics panel closed after solving")
	_check(not _player.input_frozen, "scene: player unfrozen after puzzle 1")
	# The panel closed with the solve, so the music stopped too.
	_check_music(false, [-6.0, -80.0, -80.0], "optics solved: silent after close")
	# The solved optics table no longer opens.
	await _press_s_near(LabPuzzles.OPTICS_CELL)
	_check(not panel.visible, "scene: solved optics does not reopen")


func _test_sensor_text_fits(panel: Control) -> void:
	# Regression (review 2026-12-01): the optics sensor text was drawn
	# on one line in the side column (x = panel.x + 356, 184 px to the
	# panel edge) but wrapped at the full-panel width 520 — the waiting
	# text (220 px at size 14) overflowed the panel border by 16 px,
	# the solved text (289 px) by 105 px. The panel now wraps it at
	# SENSOR_COL_WIDTH; every wrapped line must fit the column.
	var col_w: float = panel.PANEL_SIZE.x - 356.0 - 20.0
	_check(is_equal_approx(float(panel.SENSOR_COL_WIDTH), col_w), "panel: sensor column width is 184 px", str(panel.SENSOR_COL_WIDTH))
	var f: Font = panel.get_theme_default_font()
	for label in ["waiting", "solved"]:
		var text: String = LabPuzzles.SENSOR_TEXT if label == "waiting" else "سیگنال بازسازی شد: بنفش ← سبز ← قرمز"
		var lines: Array = panel._wrap_text(f, text, 14, float(panel.SENSOR_COL_WIDTH))
		_check(lines.size() > 1, "panel: sensor %s text wraps in the column" % label, str(lines))
		var widest := 0.0
		for line in lines:
			widest = maxf(widest, f.get_string_size(str(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		_check(widest <= float(panel.SENSOR_COL_WIDTH), "panel: sensor %s text fits the 184 px column" % label, "widest %.1f px" % widest)


func _test_vault_lock(hud: StubHUD) -> void:
	await _press_s_near(LabPuzzles.VAULT_CELL)
	_check(not _panel().visible, "scene: vault locked before puzzle 2")
	_check(hud.message_text != "", "scene: vault lock shows a message", hud.message_text)


func _test_tracker_flow(hud: StubHUD) -> void:
	await _press_s_near(LabPuzzles.TRACKER_CELL)
	var panel: Control = _panel()
	_check(panel.visible and str(panel.get("mode")) == "tracker", "scene: S opens the tracker panel")
	# Puzzle 1 is solved, so the tension layer joins the base.
	_check_music(true, [-6.0, -6.0, -80.0], "tracker open: base + tension")
	# Gray chip first: glitch, slots stay empty.
	for i in 3:
		await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	var state: Dictionary = _mission.get("_tracker_state")
	_check((state["slots"] as Array).is_empty(), "scene: gray chip rejected, slots empty")
	# Wrong order: V, R, then G completes the triplet wrong.
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	state = _mission.get("_tracker_state")
	_check((state["slots"] as Array) == ["V", "R"], "scene: partial order V,R kept until the third chip", str(state["slots"]))
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	state = _mission.get("_tracker_state")
	_check((state["slots"] as Array).is_empty(), "scene: wrong order clears the slots")
	# Correct order: V, G, R (sel is 1 after the wrong triplet,
	# so one A brings it back to V).
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.3).timeout
	_check(bool(_gs.solved.get(2, false)), "scene: puzzle 2 solved")
	_check(not panel.visible, "scene: tracker panel closed after solving")
	_check_music(false, [-6.0, -6.0, -80.0], "tracker solved: silent after close")


func _test_touchpad_flow(hud: StubHUD) -> void:
	await _press_s_near(LabPuzzles.VAULT_CELL)
	var panel: Control = _panel()
	_check(panel.visible and str(panel.get("mode")) == "touchpad", "scene: S opens the touchpad panel")
	# Puzzles 1-2 solved: all three layers while solving.
	_check_music(true, [-6.0, -6.0, -6.0], "touchpad open: all three layers")
	# Wrong rhythm first: six shorts.
	for i in 6:
		await _tap(0.0)
	var state: Dictionary = _mission.get("_touchpad_state")
	_check((state["got"] as Array).is_empty(), "scene: wrong rhythm clears the taps")
	_check(panel.visible, "scene: touchpad stays open after a wrong rhythm")
	# Correct rhythm: S S S L M M (real press durations).
	await _tap(0.0)
	await _tap(0.0)
	await _tap(0.0)
	await _tap(0.8)
	await _tap(0.4)
	await _tap(0.4)
	await create_timer(0.3).timeout
	_check(bool(_gs.solved.get(3, false)), "scene: puzzle 3 solved")
	_check(_gs.has_keycard, "scene: keycard received")
	_check(not panel.visible, "scene: touchpad panel closed after solving")
	_check_music(false, [-6.0, -6.0, -6.0], "touchpad solved: silent after close")
	_check(_mission.get("_keycard").visible, "scene: keycard sprite appears on the vault")
	var vault_named := false
	for m in hud.messages:
		if str(m).contains("نمونه‌ی صفر"):
			vault_named = true
	_check(vault_named, "scene: vault message names sample zero")
