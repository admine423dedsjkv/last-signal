extends SceneTree
## Playtester driver (independent verification, 2027-01-02): plays the
## fullscreen-puzzle item chain in the ASSEMBLED shipped game
## (main menu -> Start -> main.tscn / level_01_reassembled) the way a
## user does: stand at each station, open with E (room puzzles) or S
## (medical/lab stations), solve with real simulated key events
## (A/D/W/S/Enter via Input.parse_input_event), Esc closes only the
## puzzle (pause must NOT open, HUD must come back), item granted,
## next gate opens. Transmit is tried locked (no signal_key) before
## communications, then solved after it -> transmit sequence -> win.
## Finally the engine room standalone (training mode, no med_key).
##
## Teleports to stations are ASSISTED (logged): walking the whole
## ship was covered by playthrough_session.gd; this driver verifies
## the puzzle chain itself. Screenshots: /tmp/playtest_puzzle_<room>.png
## Exit code 0 iff every check passed.

var _pass := 0
var _fail := 0
var _main: Node = null
var _level: Node = null
var _player: Node2D = null
var _inv: Node = null


func log_pt(m: String) -> void:
	print("PT| ", m)


func check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		log_pt("PASS " + label)
	else:
		_fail += 1
		log_pt("FAIL " + label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func pframes(n: int) -> void:
	for i in n:
		await process_frame


func shot(path: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(path)
	log_pt("SHOT " + path)


## One real key tap through the input pipeline (panels read
## physical_keycode in _unhandled_key_input). Events are flushed
## immediately: under Xvfb/llvmpipe a frame can take ~0.4 s, and
## queued dispatch would stretch a tap past the touchpad's
## short/medium thresholds (measured: taps classified "L").
func key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await pframes(1)
	ev.pressed = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await pframes(1)


func keys(codes: Array) -> void:
	for code in codes:
		await key(code)


## Hold a key for `secs` (lab touchpad rhythm presses).
func hold_key(code: Key, secs: float) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	# Real-time hold: a SceneTreeTimer only fires on frame
	# boundaries, and at Xvfb frame rates (~0.4 s/frame) that
	# stretches a 0.10 s tap to a "medium" press. delay_msec
	# keeps the press duration the panel measures honest.
	OS.delay_msec(int(secs * 1000.0))
	ev.pressed = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await pframes(2)


## Press an input action (E interact / S station) like the player.
func action(name: String) -> void:
	Input.action_press(name)
	await frames(2)
	Input.action_release(name)
	await frames(3)


func find_named(n: String) -> Node:
	for node in root.find_children("*", "", true, false):
		if node.name == n:
			return node
	return null


func has_item(item_id: String) -> bool:
	return _inv != null and bool(_inv.call("has", item_id))


func hud_visible() -> bool:
	if _main == null:
		return true
	var hud: Node = _main.get_node_or_null("HUD")
	return hud != null and bool(hud.get("visible"))


func pause_visible() -> bool:
	if _main == null:
		return false
	var pm: Node = _main.get_node_or_null("PauseMenu")
	return pm != null and bool(pm.get("visible"))


func any_modal_visible() -> bool:
	for panel in get_nodes_in_group("modal_panel"):
		if panel is CanvasItem and (panel as CanvasItem).visible:
			return true
	return false


## ASSISTED: stand just south of a station (inside E/S range).
func go_station(node: Node2D, label: String, offset := Vector2(0, 28)) -> void:
	_player.global_position = node.global_position + offset
	_player.velocity = Vector2.ZERO
	await frames(6)
	log_pt("ASSISTED teleport to " + label + " player=" + str(_player.global_position))


## Close a destiny board if one auto-opened on room entry (Esc).
func close_board_if_open(label: String) -> void:
	await frames(8)
	if any_modal_visible() and not paused:
		log_pt("board/modal auto-open at " + label + " -> Esc")
		await key(KEY_ESCAPE)
		await frames(6)
		check(not paused and not pause_visible(),
			label + ": Esc on board does not open pause")
		check(not any_modal_visible(), label + ": board closed by Esc")


## Esc must close ONLY the puzzle: no pause, HUD back, player free.
func esc_closes_only_puzzle(label: String) -> void:
	await key(KEY_ESCAPE)
	await frames(8)
	check(not paused, label + ": Esc does not pause the tree")
	check(not pause_visible(), label + ": Esc does not open pause menu")
	check(hud_visible(), label + ": HUD restored after Esc")
	check(not bool(_player.get("input_frozen")),
		label + ": player unfrozen after Esc")


func _initialize() -> void:
	await run()
	log_pt("RESULT pass=%d fail=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func run() -> void:
	_inv = root.get_node_or_null("Inventory")
	check(_inv != null, "Inventory autoload present")
	if _inv != null:
		# Simulate a previous run's leftovers: Start (new game) must
		# clear them or the whole item chain is pre-solved.
		_inv.call("clear")
		_inv.call("add", "signal_key", 1)
		_inv.call("add", "med_key", 1)

	# ===== Menu -> Start (real new-game entry) =====
	var menu: Node = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	# Make the menu the current scene like the real boot, so Start's
	# change_scene_to_file frees it (otherwise its focused StartButton
	# stays alive and a later Enter re-presses Start -> scene reload).
	current_scene = menu
	await frames(20)
	menu.get_node("StartButton").pressed.emit()
	await frames(60)
	_main = current_scene
	check(_main != null and _main.name == "Main", "Start loads main scene")
	if _main == null:
		return
	_level = _main.get_node_or_null("Level01")
	_player = _level.get_node_or_null("Player") if _level != null else null
	check(_level != null and _player != null, "assembled level + player present")
	check(not has_item("signal_key") and not has_item("med_key"),
		"new game Start clears previous run's chain items")
	if _player == null:
		return
	log_pt("wake player=" + str(_player.global_position)
		+ " area=" + str(_level.get("current_area")))
	await close_board_if_open("medical wake")

	# ===== Gate checks before any item: engine + lab locked =====
	var engine_puzzle: Node = _level.get_node_or_null("PuzzleEngineRoom")
	check(engine_puzzle != null, "engine puzzle controller in assembled level")
	await go_station(engine_puzzle.call("station"), "engine station (locked check)")
	await action("interact")
	await frames(6)
	check(bool(engine_puzzle.call("is_open")), "engine: E opens fullscreen page")
	check(bool(engine_puzzle.call("is_locked")), "engine: locked without med_key")
	check(not hud_visible(), "engine locked: HUD hidden")
	await shot("/tmp/playtest_puzzle_locked_engine.png")
	await esc_closes_only_puzzle("engine locked")
	check(not has_item("power_fuse"), "engine locked: no fuse granted")

	var lab_mission: Node = _level.get_node_or_null("LabPuzzles")
	check(lab_mission != null, "lab mission controller in assembled level")
	var optics: Node2D = find_named("OpticsTable")
	check(optics != null, "lab optics station present")
	await go_station(optics, "lab optics (locked check)")
	await close_board_if_open("lab entry")
	await go_station(optics, "lab optics (locked check, after board)")
	await action("move_down")  # S opens lab stations
	await frames(6)
	var lab_panel: Control = lab_mission.get("_panel")
	check(lab_panel != null and lab_panel.visible, "lab: S opens fullscreen page")
	check(str(lab_panel.get("mode")) == "locked",
		"lab: optics locked without power_fuse (mode=" + str(lab_panel.get("mode")) + ")")
	check(not hud_visible(), "lab locked: HUD hidden")
	await esc_closes_only_puzzle("lab locked")

	# ===== 1) Medical: prescription + valves -> med_key =====
	var med_mission: Node = _level.get_node_or_null("MedbayMissions")
	check(med_mission != null, "medbay mission controller in assembled level")
	var cabinet: Node2D = find_named("MedicineCabinet")
	check(cabinet != null, "medicine cabinet station present")
	# Read the three dosage clues with E like a user (optional but real).
	# Teleporting back into the medbay re-opens the destiny board and
	# freezes the player, so close it before reading clues.
	await go_station(cabinet, "medical re-entry (board)")
	await close_board_if_open("medical re-entry")
	for clue_name in ["Clue_board", "Clue_label", "Clue_log"]:
		var clue: Node2D = find_named(clue_name)
		if clue != null:
			await go_station(clue, clue_name, Vector2(0, 24))
			await action("interact")
			await frames(4)
	log_pt("clues found: " + str(med_mission.get("clues_found")))
	var clues: Dictionary = med_mission.get("clues_found")
	check(bool(clues.get("board", false)) and bool(clues.get("label", false))
		and bool(clues.get("log", false)),
		"medical: all three dosage clues readable with E")
	await go_station(cabinet, "medicine cabinet")
	await close_board_if_open("medical re-entry")
	await go_station(cabinet, "medicine cabinet (after board)")
	await action("move_down")
	await frames(6)
	var med_panel: Control = med_mission.get("_panel")
	check(med_panel != null and med_panel.visible, "medical: S opens cabinet panel")
	check(str(med_panel.get("mode")) == "prescription", "medical: prescription mode")
	check(not hud_visible(), "medical: HUD hidden while panel open")
	check(bool(_player.get("input_frozen")), "medical: player frozen while panel open")
	await shot("/tmp/playtest_puzzle_medical_wing.png")
	# Esc mid-puzzle, reopen: progress (slots) must survive.
	await key(KEY_W)  # slot 0 compound -> analgesic
	await esc_closes_only_puzzle("medical prescription")
	await go_station(cabinet, "medicine cabinet (reopen)")
	await action("move_down")
	await frames(6)
	check(med_panel.visible, "medical: cabinet reopens after Esc")
	# Solve: analgesic 250 / antiinflam 150 / neurostab 50, mix, take.
	# Selection starts at slot0 compound (already analgesic from before Esc
	# if progress survived; W again would cycle away, so verify first).
	var slots: Array = (med_panel.get("state") as Dictionary).get("slots", [])
	var kept: bool = slots.size() > 0 and str(slots[0].get("compound", "")) == "analgesic"
	check(kept, "medical: Esc kept slot progress (analgesic kept)")
	if not kept:
		await key(KEY_W)
	await keys([KEY_D, KEY_W, KEY_W, KEY_W, KEY_W, KEY_W])       # dose 250
	await keys([KEY_D, KEY_W, KEY_W])                            # antiinflam
	await keys([KEY_D, KEY_W, KEY_W, KEY_W])                     # dose 150
	await keys([KEY_D, KEY_W, KEY_W, KEY_W])                     # neurostab
	await keys([KEY_D, KEY_W])                                   # dose 50
	await keys([KEY_D, KEY_ENTER])                               # mix
	await frames(6)
	check(bool((med_panel.get("state") as Dictionary).get("made", false)),
		"medical: medicine mixed with clue doses")
	await key(KEY_ENTER)                                         # take medicine
	await frames(10)
	check(int(med_mission.get("stage")) == 1, "medical: stage 1 after taking medicine")
	check(not med_panel.visible, "medical: panel closed after solve")
	check(hud_visible(), "medical: HUD back after solve")
	check(not paused and not pause_visible(), "medical: no pause after solve")

	# Valves in ascending pressure: rear 1.2 -> storage 2.8 -> cryo 4.1.
	for vid in ["rear", "storage", "cryo"]:
		var valve: Node2D = find_named("Valve_" + vid)
		check(valve != null, "valve station present: " + vid)
		await go_station(valve, "valve " + vid)
		await action("move_down")
		await frames(6)
		check(med_panel.visible and str(med_panel.get("mode")) == "valve",
			"valve " + vid + ": panel opens fullscreen")
		if vid == "rear":
			await shot("/tmp/playtest_puzzle_medical_valve.png")
		await key(KEY_ENTER)  # open valve
		await frames(10)
		check(not med_panel.visible, "valve " + vid + ": opened, panel closed")
	check(int(med_mission.get("stage")) == 2, "medical: stage 2 after all valves")
	check(has_item("med_key"), "medical reward granted: med_key")

	# ===== 2) Corridor signpost (optional) -> energy_cell =====
	var corridor_puzzle: Node = _level.get_node_or_null("PuzzleCentralCorridor")
	check(corridor_puzzle != null, "corridor puzzle controller present")
	await go_station(corridor_puzzle.call("station"), "corridor signpost")
	await action("interact")
	await frames(6)
	check(bool(corridor_puzzle.call("is_open")), "corridor: E opens signpost puzzle")
	check(not hud_visible(), "corridor: HUD hidden")
	await shot("/tmp/playtest_puzzle_central_corridor.png")
	await esc_closes_only_puzzle("corridor")
	await go_station(corridor_puzzle.call("station"), "corridor signpost (reopen)")
	await action("interact")
	await frames(6)
	await keys([KEY_S, KEY_D, KEY_S, KEY_D, KEY_S, KEY_D, KEY_S, KEY_ENTER])
	await frames(6)
	check(bool(corridor_puzzle.get("solved")), "corridor: signpost solved")
	check(has_item("energy_cell"), "corridor reward granted: energy_cell")
	await key(KEY_ENTER)  # close solved page
	await frames(6)
	check(not bool(corridor_puzzle.call("is_open")), "corridor: solved page closes")
	check(hud_visible() and not paused, "corridor: HUD back, no pause")

	# ===== 3) Engine breaker order -> power_fuse =====
	await go_station(engine_puzzle.call("station"), "engine station (with med_key)")
	await action("interact")
	await frames(6)
	check(bool(engine_puzzle.call("is_open")), "engine: E opens breaker puzzle")
	check(not bool(engine_puzzle.call("is_locked")),
		"engine: gate opened by med_key (not locked)")
	check(not hud_visible(), "engine: HUD hidden")
	await shot("/tmp/playtest_puzzle_engine_room.png")
	# Tab during the puzzle must not open the backpack over/under it
	# (it would pause the tree and freeze the puzzle keys).
	await key(KEY_TAB)
	await frames(6)
	var inv_panel: Node = root.get_node_or_null("Inventory/InventoryPanel")
	check(inv_panel != null and not bool(inv_panel.call("is_open")),
		"engine: Tab does not open inventory during puzzle")
	check(not paused and bool(engine_puzzle.call("is_open")),
		"engine: puzzle still open and unpaused after Tab")
	# Wrong breaker first (circuit 3): feedback, reset, still open.
	await key(KEY_ENTER)
	await frames(4)
	var engine_panel: Control = engine_puzzle.call("panel")
	check(str(engine_panel.get("message")) != "",
		"engine: wrong breaker gives feedback")
	check(bool(engine_puzzle.call("is_open")), "engine: wrong attempt keeps puzzle open")
	await esc_closes_only_puzzle("engine")
	await go_station(engine_puzzle.call("station"), "engine station (reopen)")
	await action("interact")
	await frames(6)
	# Circuits left->right [3,1,4,2]; press 1,2,3,4. Selection is where
	# the wrong attempt left it (index 0); navigate from there.
	await keys([KEY_D, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER,
		KEY_D, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER])
	await frames(6)
	check(bool(engine_puzzle.get("solved")), "engine: breakers solved in circuit order")
	check(has_item("power_fuse"), "engine reward granted: power_fuse")
	await key(KEY_ENTER)
	await frames(6)
	check(hud_visible() and not paused, "engine: HUD back, no pause after solve")
	# Backpack in normal play: Tab opens, Esc closes ONLY it.
	await key(KEY_TAB)
	await frames(6)
	check(bool(inv_panel.call("is_open")), "inventory: Tab opens backpack in play")
	await shot("/tmp/playtest_puzzle_inventory.png")
	await key(KEY_ESCAPE)
	await frames(8)
	check(not bool(inv_panel.call("is_open")), "inventory: Esc closes backpack")
	check(not paused and not pause_visible(),
		"inventory: Esc on backpack does not open pause")

	# ===== 4) Lab chain: optics -> tracker -> vault -> keycard =====
	await go_station(optics, "lab optics (with power_fuse)")
	await close_board_if_open("lab re-entry")
	await go_station(optics, "lab optics (after board)")
	await action("move_down")
	await frames(6)
	check(lab_panel.visible and str(lab_panel.get("mode")) == "optics",
		"lab: gate opened by power_fuse (optics mode)")
	check(not hud_visible(), "lab optics: HUD hidden")
	await shot("/tmp/playtest_puzzle_laboratory.png")
	await esc_closes_only_puzzle("lab optics")
	await go_station(optics, "lab optics (reopen)")
	await action("move_down")
	await frames(6)
	# Mirrors start / / \ and must end \ \ /. Toggling A then B hits
	# the near-miss state (\,\,\) and the AI event scrambles A back
	# (by design); a user then re-toggles A and finally C.
	await keys([KEY_ENTER, KEY_D, KEY_ENTER])
	await frames(6)
	check(bool((lab_panel.get("state") as Dictionary).get("ai_event", false)),
		"lab optics: near-miss AI event scrambles mirror A (feedback)")
	check(lab_panel.visible, "lab optics: still open after AI event")
	await keys([KEY_A, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER])
	await frames(10)
	check(not lab_panel.visible, "lab optics: solved, panel closed")
	var tracker: Node2D = find_named("ChipTracker")
	if tracker == null:
		for st in lab_mission.get("_stations"):
			if str(st.get("kind", "")) == "tracker":
				tracker = st.get("node")
	check(tracker != null, "lab tracker station present")
	await go_station(tracker, "lab tracker")
	await action("move_down")
	await frames(6)
	check(lab_panel.visible and str(lab_panel.get("mode")) == "tracker",
		"lab tracker: opens after optics")
	# Chips V -> G -> R (selection order V,G,R,X).
	await keys([KEY_ENTER, KEY_D, KEY_ENTER, KEY_D, KEY_ENTER])
	await frames(10)
	check(not lab_panel.visible, "lab tracker: solved, panel closed")
	# Rhythm playback runs ~3.4 s; wait it out like a user would.
	await create_timer(4.0).timeout
	var vault: Node2D = find_named("SampleVault")
	check(vault != null, "lab vault station present")
	await go_station(vault, "lab vault")
	await action("move_down")
	await frames(6)
	check(lab_panel.visible and str(lab_panel.get("mode")) == "touchpad",
		"lab vault: touchpad opens after tracker")
	await shot("/tmp/playtest_puzzle_laboratory_vault.png")
	# Rhythm S S S L M M (short <0.25, long >0.6, medium between).
	# Under Xvfb/llvmpipe the frame rate is low, so input dispatch
	# latency stretches every hold; a user who misses the rhythm
	# just retries (wrong rhythm = feedback, no dead end), and so
	# does this driver, with shorter medium holds on each attempt.
	var rhythm_ok := false
	for attempt in 3:
		var medium: float = [0.42, 0.35, 0.48][attempt]
		await hold_key(KEY_ENTER, 0.10)
		await hold_key(KEY_ENTER, 0.10)
		await hold_key(KEY_ENTER, 0.10)
		await hold_key(KEY_ENTER, 0.85)
		await hold_key(KEY_ENTER, medium)
		await hold_key(KEY_ENTER, medium)
		await frames(12)
		if not lab_panel.visible:
			rhythm_ok = true
			log_pt("lab vault: rhythm accepted on attempt %d" % (attempt + 1))
			break
		log_pt("lab vault: rhythm attempt %d rejected (got=%s), retrying"
			% [attempt + 1, str((lab_panel.get("state") as Dictionary).get("got", []))])
	check(rhythm_ok, "lab vault: rhythm eventually accepted")
	check(not lab_panel.visible, "lab vault: rhythm accepted, panel closed")
	check(has_item("keycard"), "lab reward granted: keycard")
	check(hud_visible() and not paused, "lab: HUD back, no pause after chain")

	# ===== 5) Pilot locker symbol lock -> antenna_code =====
	var pilot_puzzle: Node = _level.get_node_or_null("PuzzlePilotCabin")
	check(pilot_puzzle != null, "pilot puzzle controller present")
	await go_station(pilot_puzzle.call("station"), "pilot locker (with keycard)")
	await action("interact")
	await frames(6)
	check(bool(pilot_puzzle.call("is_open")), "pilot: E opens locker puzzle")
	check(not bool(pilot_puzzle.call("is_locked")),
		"pilot: gate opened by keycard (not locked)")
	check(not hud_visible(), "pilot: HUD hidden")
	await shot("/tmp/playtest_puzzle_pilot_cabin.png")
	await esc_closes_only_puzzle("pilot")
	await go_station(pilot_puzzle.call("station"), "pilot locker (reopen)")
	await action("interact")
	await frames(6)
	# Note sequence: star, wave, moon, star.
	await keys([KEY_ENTER, KEY_D, KEY_ENTER, KEY_D, KEY_ENTER,
		KEY_A, KEY_A, KEY_ENTER])
	await frames(6)
	check(bool(pilot_puzzle.get("solved")), "pilot: locker solved with note sequence")
	check(has_item("antenna_code"), "pilot reward granted: antenna_code")
	await key(KEY_ENTER)
	await frames(6)
	check(hud_visible() and not paused, "pilot: HUD back, no pause")

	# ===== 6) Transmit locked WITHOUT signal_key =====
	var console: Node2D = _level.get_node_or_null("TransmitConsole")
	var command_puzzle: Node = _level.get_node_or_null("PuzzleCommandCenter")
	check(console != null and command_puzzle != null,
		"transmit console + command puzzle present")
	await go_station(console, "transmit console (locked check)", Vector2(0, 36))
	await action("interact")
	await frames(8)
	check(bool(command_puzzle.call("is_open")), "command: E opens fullscreen page")
	check(bool(command_puzzle.call("is_locked")),
		"command: transmit locked without signal_key")
	check(not hud_visible(), "command locked: HUD hidden")
	await shot("/tmp/playtest_puzzle_locked_command.png")
	await esc_closes_only_puzzle("command locked")
	check(not bool(_level.get("signal_sent")), "command locked: no win without signal_key")
	var win: Node = _main.get_node_or_null("WinScreen")
	check(win != null and not bool(win.get("visible")),
		"command locked: win screen not shown")

	# ===== 7) Communications frequency -> signal_key =====
	var comms_puzzle: Node = _level.get_node_or_null("PuzzleCommunications")
	check(comms_puzzle != null, "communications puzzle controller present")
	await go_station(comms_puzzle.call("station"), "antenna control (with antenna_code)")
	await action("interact")
	await frames(6)
	check(bool(comms_puzzle.call("is_open")), "comms: E opens frequency puzzle")
	check(not bool(comms_puzzle.call("is_locked")),
		"comms: gate opened by antenna_code (not locked)")
	check(not hud_visible(), "comms: HUD hidden")
	await shot("/tmp/playtest_puzzle_communications.png")
	await esc_closes_only_puzzle("comms")
	await go_station(comms_puzzle.call("station"), "antenna control (reopen)")
	await action("interact")
	await frames(6)
	# 138.0 -> D D (+4.0) -> W W (+0.8) = 142.8 MHz, Enter locks.
	await keys([KEY_D, KEY_D, KEY_W, KEY_W, KEY_ENTER])
	await frames(6)
	check(bool(comms_puzzle.get("solved")), "comms: frequency locked at 142.8")
	check(has_item("signal_key"), "comms reward granted: signal_key")
	await key(KEY_ENTER)
	await frames(6)
	check(hud_visible() and not paused, "comms: HUD back, no pause")

	# ===== 8) Command alignment -> transmit -> win =====
	await go_station(console, "transmit console (with signal_key)", Vector2(0, 36))
	await action("interact")
	await frames(8)
	check(bool(command_puzzle.call("is_open")), "command: E opens alignment puzzle")
	check(not bool(command_puzzle.call("is_locked")),
		"command: gate opened by signal_key (not locked)")
	check(not hud_visible(), "command: HUD hidden")
	await shot("/tmp/playtest_puzzle_command_center.png")
	await esc_closes_only_puzzle("command")
	await go_station(console, "transmit console (reopen)", Vector2(0, 36))
	await action("interact")
	await frames(8)
	check(bool(command_puzzle.call("is_open")), "command: alignment reopens after Esc")
	# Waves [2,5,1] -> targets [4,2,5]: W W | D S S S | D W W W W, Enter.
	await keys([KEY_W, KEY_W, KEY_D, KEY_S, KEY_S, KEY_S,
		KEY_D, KEY_W, KEY_W, KEY_W, KEY_W, KEY_ENTER])
	await frames(6)
	check(bool(command_puzzle.get("solved")), "command: waves aligned")
	await key(KEY_ENTER)  # close solved page -> transmit sequence
	var waited := 0.0
	while waited < 10.0 and not bool(_level.get("signal_sent")):
		await create_timer(0.25).timeout
		waited += 0.25
	check(bool(_level.get("signal_sent")), "command: transmit sequence sent the signal")
	await frames(10)
	check(win != null and bool(win.get("visible")), "command: win screen shown")
	await shot("/tmp/playtest_puzzle_win.png")
	if win != null and win.has_method("hide_win"):
		win.call("hide_win")
	paused = false
	await frames(6)

	# ===== 9) Standalone engine room: training bypass =====
	_inv.call("clear")
	check(not has_item("med_key"), "standalone: inventory cleared (no med_key)")
	change_scene_to_file("res://scenes/levels/rooms/engine_room/play_engine_room.tscn")
	await frames(60)
	_main = null  # standalone has no Main HUD/PauseMenu
	var room_player: Node2D = get_first_node_in_group("player")
	check(room_player != null, "standalone engine: player present")
	_player = room_player
	var solo_puzzle: Node = find_named("PuzzleEngineRoom")
	check(solo_puzzle != null, "standalone engine: puzzle controller present")
	if solo_puzzle != null and _player != null:
		check(bool(solo_puzzle.get("standalone_training")),
			"standalone engine: training mode flagged")
		await go_station(solo_puzzle.call("station"), "standalone engine station")
		await action("interact")
		await frames(8)
		check(bool(solo_puzzle.call("is_open")), "standalone engine: E opens puzzle")
		check(not bool(solo_puzzle.call("is_locked")),
			"standalone engine: not locked without med_key (training)")
		check(bool(solo_puzzle.call("panel").get("training")),
			"standalone engine: training note on panel")
		await shot("/tmp/playtest_puzzle_standalone_engine.png")
		await keys([KEY_D, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER,
			KEY_D, KEY_ENTER, KEY_D, KEY_D, KEY_ENTER])
		await frames(6)
		check(bool(solo_puzzle.get("solved")), "standalone engine: puzzle solvable")
		check(has_item("power_fuse"), "standalone engine: reward granted")
		await key(KEY_ESCAPE)
		await frames(8)
		check(not bool(solo_puzzle.call("is_open")),
			"standalone engine: Esc closes puzzle")
		check(not paused, "standalone engine: Esc does not pause")
	log_pt("inventory at end: " + str(_inv.call("entries")))
