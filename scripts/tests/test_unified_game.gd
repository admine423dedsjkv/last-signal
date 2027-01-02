extends SceneTree
## Last Signal — unified shipped game (playtest fix 2027-01-01).
##
## The playtester found two divergent games: furnished standalone
## rooms vs a dark/empty shipped level with no ending. The shipped
## game (main.tscn) now runs the reassembled level built from the
## room modules. This suite asserts, on the REAL main scene:
##   * level runs level_01_reassembled.gd
##   * corridor patrol, engine guide robot + 3 parts, transmit
##     console, clinic/lab floors+props all present in the shipped game
##   * entering a room shows its Persian objective banner
##   * Esc with a modal panel open does not open pause
##   * transmit console is gated by signal_key + the alignment
##     puzzle, then runs the sequence to the win screen

const T := preload("res://scripts/tests/test_lib.gd")

var t


func _initialize() -> void:
	t = T.new()
	await run()
	quit(t.report("unified shipped game"))


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func run() -> void:
	t.begin("shipped game is the reassembled room level")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	var level: Node2D = main.get_node_or_null("Level01")
	t.truthy(level != null, "main carries Level01")
	t.eq(level.get_script().resource_path,
		"res://scripts/levels/level_01_reassembled.gd",
		"shipped level is the reassembled room level")
	t.truthy(level.get_node_or_null("Player") != null, "player present")
	t.truthy(level.get_node_or_null("Mission") != null, "mission present")
	t.truthy(level.get_node_or_null("MedbayMissions") != null, "medbay mission controller present")
	t.truthy(level.get_node_or_null("LabPuzzles") != null, "lab mission controller present")

	t.begin("furnished rooms in shipped game")
	t.truthy(get_first_node_in_group("central_corridor_patrol") != null,
		"corridor patrol robot present")
	t.truthy(level.get_node_or_null("CorridorFloor") != null, "corridor turf floor present")
	t.truthy(level.get_node_or_null("CorridorProps") != null, "corridor props present")
	t.truthy(level.get_node_or_null("GuideRobot") != null, "engine guide robot body present")
	for part in ["GuidePart_battery", "GuidePart_processor", "GuidePart_servo"]:
		t.truthy(level.find_child(part, true, false) != null, "guide part present: " + part)
	t.truthy(level.get_node_or_null("TransmitConsole") != null, "transmit console present")
	t.truthy(level.get_node_or_null("MedbayFloor") != null, "clinic floor present")
	t.truthy(level.get_node_or_null("MedbayClinicWalls") != null, "clinic walls present")
	t.truthy(level.get_node_or_null("MedbayProps") != null, "clinic props present")
	t.truthy(level.get_node_or_null("LabBlock") != null, "lab block present")
	t.truthy(level.get_node_or_null("CommandFloor") != null, "command floor present")
	t.truthy(level.get_node_or_null("EngineFloor") != null or level.get_node_or_null("EngineProps") != null,
		"engine furnishing present")

	t.begin("room objective banner")
	var player: CharacterBody2D = level.get_node("Player")
	var hud: CanvasLayer = main.get_node("HUD")
	# Teleport into the command centre; banner must name room+objective.
	player.global_position = Vector2(830, 242) * 3.0
	player.velocity = Vector2.ZERO
	await frames(4)
	t.eq(level.current_area, "کنترل مرکزی", "area tracking names command centre")
	var msg: Label = hud.get_node("MessageLabel")
	t.truthy(msg.visible and msg.text.contains("کنترل مرکزی") and msg.text.contains("هدف"),
		"objective banner shows room + objective: " + msg.text)

	t.begin("Esc closes panel, not pause")
	var panel := Control.new()
	panel.add_to_group("modal_panel")
	main.add_child(panel)
	panel.visible = true
	Input.action_press("pause")
	await frames(3)
	Input.action_release("pause")
	t.falsy(paused, "Esc with modal panel open does not pause")
	t.falsy(main.get_node("PauseMenu").visible, "pause menu stays hidden")
	panel.visible = false
	panel.free()
	await frames(2)
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 4:
		await process_frame
	t.truthy(paused, "Esc with no panel open pauses")
	main.get_node("PauseMenu").hide_pause()
	await frames(2)

	t.begin("transmit ending")
	var console: Node2D = level.get_node("TransmitConsole")
	player.global_position = console.global_position + Vector2(0, 60)
	player.velocity = Vector2.ZERO
	await frames(3)
	# Item chain (Telegram 1694): without signal_key the console is
	# a locked fullscreen page and cannot win; with it, the signal
	# alignment puzzle opens and solving it transmits.
	var inv: Node = root.get_node("Inventory")
	inv.call("clear")
	level._on_interacted(console)
	await frames(2)
	var puzzle: Node = level.get_node("PuzzleCommandCenter")
	t.truthy(bool(puzzle.call("is_locked")), "transmit locked without signal_key")
	t.falsy(level.signal_sent, "no win without signal_key")
	puzzle.call("panel").call("handle_key", KEY_ESCAPE)
	await frames(2)
	inv.call("add", "signal_key", 1)
	level._on_interacted(console)
	await frames(2)
	t.falsy(bool(puzzle.call("is_locked")), "alignment puzzle unlocked with signal_key")
	for code in [KEY_W, KEY_W, KEY_D, KEY_S, KEY_S, KEY_S, KEY_D,
			KEY_W, KEY_W, KEY_W, KEY_W, KEY_ENTER, KEY_ENTER]:
		puzzle.call("panel").call("handle_key", code)
	await frames(2)
	# Sequence: 3 steps x 1.6 s, then win screen.
	var waited := 0.0
	while waited < 8.0 and not main.get_node("WinScreen").visible:
		await create_timer(0.25).timeout
		waited += 0.25
	t.truthy(level.signal_sent, "signal sent flag set")
	t.truthy(main.get_node("WinScreen").visible, "win screen shown after transmit")
	t.truthy(paused, "win screen pauses the game")
	main.get_node("WinScreen").hide_win()
	main.free()
	await process_frame
