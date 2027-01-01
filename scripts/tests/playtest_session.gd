extends SceneTree
## Playtester session: plays the real game like a user.
## Menu -> settings/help -> start -> walk/interact -> engine-room guide
## parts -> corridor patrol -> pause. Screenshots /tmp/playtest_*.png,
## log lines prefixed PT|.

var shot_i := 0

func log_pt(msg: String) -> void:
	print("PT| ", msg)

func shot(name: String) -> void:
	for i in 3:
		await process_frame
	var path := "/tmp/playtest_%02d_%s.png" % [shot_i, name]
	shot_i += 1
	root.get_texture().get_image().save_png(path)
	log_pt("SHOT " + path)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func player() -> Node2D:
	return get_first_node_in_group("player")

func release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

## Walk toward a world position using real input actions, like a player.
func walk_to(target: Vector2, max_frames: int = 900, arrive: float = 40.0) -> bool:
	var p := player()
	if p == null:
		return false
	var stuck := 0
	var last := p.global_position
	for i in max_frames:
		var d: Vector2 = target - p.global_position
		if d.length() < arrive:
			release_all()
			return true
		release_all()
		if d.x > 12.0: Input.action_press("move_right")
		elif d.x < -12.0: Input.action_press("move_left")
		if d.y > 12.0: Input.action_press("move_down")
		elif d.y < -12.0: Input.action_press("move_up")
		await physics_frame
		if i % 60 == 59:
			if p.global_position.distance_to(last) < 4.0:
				stuck += 1
				if stuck >= 3:
					release_all()
					log_pt("STUCK walking to %s at %s" % [target, p.global_position])
					return false
			else:
				stuck = 0
			last = p.global_position
	release_all()
	log_pt("TIMEOUT walking to %s at %s" % [target, p.global_position])
	return false

func press(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await frames(10)

func _initialize() -> void:
	# ---------- Stage 1: main menu ----------
	var menu: Node = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await frames(30)
	await shot("main_menu")
	var labels: Array[String] = []
	for n in menu.find_children("*", "Button", true, false):
		labels.append(n.text)
	log_pt("menu buttons: " + ", ".join(labels))
	menu.get_node("SettingsButton").pressed.emit()
	await frames(20)
	await shot("settings")
	log_pt("settings visible=" + str(menu.get_node("SettingsScreen").visible))
	# close settings via its back/close button if any
	for n in menu.get_node("SettingsScreen").find_children("*", "Button", true, false):
		log_pt("settings button: " + n.text)
	for n in menu.get_node("SettingsScreen").find_children("*", "Button", true, false):
		if n.text == "بازگشت":
			n.pressed.emit()
	await frames(10)
	log_pt("settings after back visible=" + str(menu.get_node("SettingsScreen").visible))
	menu.get_node("HelpButton").pressed.emit()
	await frames(20)
	await shot("help")
	log_pt("help visible=" + str(menu.get_node("HelpScreen").visible))

	for n in menu.get_node("HelpScreen").find_children("*", "Button", true, false):
		if n.text == "بازگشت":
			n.pressed.emit()
	await frames(10)
	log_pt("help after back visible=" + str(menu.get_node("HelpScreen").visible))

	# ---------- Stage 2: start game ----------
	menu.get_node("StartButton").pressed.emit()
	await frames(60)
	log_pt("scene after start: " + str(current_scene.name if current_scene else null))
	var p := player()
	log_pt("player at " + str(p.global_position if p else null))
	await shot("game_start")
	# destiny board opens at start and freezes player; close with Esc like a user
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await frames(5)
	esc.pressed = false
	Input.parse_input_event(esc)
	log_pt("after Esc paused=%s frozen=%s" % [paused, p.get("input_frozen")])
	# pause menu opened too; click ادامه like a user
	for n in root.find_children("*", "Button", true, false):
		if n.text == "ادامه" and n.is_visible_in_tree():
			n.pressed.emit()
			log_pt("clicked continue")
	await frames(10)
	log_pt("after continue paused=%s" % paused)
	await frames(30)
	await shot("after_esc_board")
	# objective / HUD texts
	var texts: Array[String] = []
	for n in root.find_children("*", "Label", true, false):
		if n.is_visible_in_tree() and n.text.strip_edges() != "":
			texts.append(n.text.replace("\n", " / "))
	log_pt("visible labels: " + " || ".join(texts.slice(0, 12)))

	# walk around spawn area in 4 directions, check movement works
	var start_pos: Vector2 = p.global_position
	for dir in ["move_right", "move_down", "move_left", "move_up"]:
		Input.action_press(dir)
		await frames(45)
		Input.action_release(dir)
		log_pt("after %s player at %s" % [dir, p.global_position])
	await shot("after_walk")
	log_pt("moved from spawn: %.0f px" % p.global_position.distance_to(start_pos))

	# nearest interactables: walk to first few and press E
	var inters := get_nodes_in_group("interactable")
	log_pt("interactables in level: %d" % inters.size())
	inters.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	for k in mini(3, inters.size()):
		var it: Node2D = inters[k]
		log_pt("interactable %d: %s at %s dist %.0f" % [k, it.name, it.global_position, it.global_position.distance_to(p.global_position)])
		if await walk_to(it.global_position, 1200, 55.0):
			await press("interact")
			await frames(30)
			await shot("interact_%d" % k)
			log_pt("pressed E on " + it.name)

	# radar pulse + minimap + inventory(Tab) + pause
	await press("radar_pulse")
	await frames(20)
	await shot("radar")
	Input.action_press("toggle_minimap")
	await physics_frame
	Input.action_release("toggle_minimap")
	await frames(20)
	await shot("minimap")
	# Tab: inventory is PR#9, not on this branch — check nothing breaks
	var ev := InputEventKey.new()
	ev.keycode = KEY_TAB
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(20)
	await shot("tab_inventory")
	ev.pressed = false
	Input.parse_input_event(ev)
	await press("pause")
	await frames(20)
	await shot("pause")
	log_pt("tree paused=" + str(paused))
	await press("pause")
	log_pt("tree paused after resume=" + str(paused))
	paused = false

	# ---------- Stage 3: engine room guide-parts puzzle ----------
	change_scene_to_file("res://scenes/levels/rooms/engine_room/play_engine_room.tscn")
	await frames(60)
	p = player()
	log_pt("engine room player at " + str(p.global_position if p else null))
	await shot("engine_room")
	var parts: Array = []
	for n in get_nodes_in_group("interactable"):
		parts.append(n)
		log_pt("engine interactable: %s at %s" % [n.name, n.global_position])
	parts.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	for it in parts:
		if await walk_to(it.global_position, 1500, 55.0):
			await press("interact")
			await frames(20)
			log_pt("engine E on " + it.name)
	await shot("engine_after_parts")

	# ---------- Stage 4: corridor patrol encounter ----------
	change_scene_to_file("res://scenes/levels/rooms/central_corridor/play_central_corridor.tscn")
	await frames(60)
	p = player()
	var robot: Node2D = get_first_node_in_group("central_corridor_patrol")
	log_pt("corridor player %s robot %s" % [p.global_position, robot.global_position if robot else null])
	await shot("corridor")
	if robot:
		# walk toward robot and stand in its view to take a hit
		await walk_to(robot.global_position, 1500, 220.0)
		await shot("corridor_encounter")
		var combat: Node = null
		for n in root.find_children("*", "", true, false):
			if n.get("player_health") != null:
				combat = n
		var hp_before = combat.get("player_health") if combat else null
		for i in 600:
			await physics_frame
			if combat and combat.get("player_health") != hp_before:
				break
		log_pt("health before=%s after=%s robot_state=%s" % [hp_before, combat.get("player_health") if combat else null, robot.state_name() if robot.has_method("state_name") else "?"])
		await shot("corridor_after_hit")
		# flee: run opposite direction
		var away: Vector2 = p.global_position + (p.global_position - robot.global_position).normalized() * 900.0
		await walk_to(away, 600, 60.0)
		log_pt("after flee player %s" % p.global_position)
		await shot("corridor_flee")

	log_pt("SESSION DONE shots=%d" % shot_i)
	quit()
