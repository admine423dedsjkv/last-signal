extends SceneTree
## Playtester full playthrough: menu -> medical -> corridor -> engine
## (standalone parts puzzle) -> lab -> pilot -> comms -> command ->
## transmit/win attempt. Screenshots /tmp/playthrough_*.png, PT| logs.
## Assisted steps (teleport when walk is blocked) are logged ASSISTED.

var shot_i := 0

func log_pt(m: String) -> void: print("PT| ", m)

func shot(n: String) -> void:
	for i in 3: await process_frame
	var path := "/tmp/playthrough_%02d_%s.png" % [shot_i, n]
	shot_i += 1
	root.get_texture().get_image().save_png(path)
	log_pt("SHOT " + path)

func frames(n: int) -> void:
	for i in n: await physics_frame

func player() -> Node2D: return get_first_node_in_group("player")

func release_all() -> void:
	for a in ["move_left","move_right","move_up","move_down"]:
		Input.action_release(a)

func walk_to(target: Vector2, max_frames: int = 1500, arrive: float = 45.0) -> bool:
	var p := player()
	if p == null: return false
	var stuck := 0
	var last := p.global_position
	for i in max_frames:
		var d: Vector2 = target - p.global_position
		if d.length() < arrive:
			release_all(); return true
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
					log_pt("STUCK to %s at %s" % [target, p.global_position])
					return false
			else: stuck = 0
			last = p.global_position
	release_all()
	log_pt("TIMEOUT to %s at %s" % [target, p.global_position])
	return false

## Walk, and if blocked teleport near target (marked assisted).
func go(target: Vector2, label: String, arrive: float = 45.0) -> void:
	if await walk_to(target, 1500, arrive):
		log_pt("WALKED " + label)
	else:
		var p := player()
		p.global_position = target + Vector2(0, 35)
		p.velocity = Vector2.ZERO
		await frames(15)
		log_pt("ASSISTED teleport near " + label)

func press(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await frames(12)

func key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code; ev.pressed = true
	Input.parse_input_event(ev)
	await frames(5)
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(10)

func labels() -> String:
	var out: Array[String] = []
	for n in root.find_children("*", "Label", true, false):
		if n.is_visible_in_tree() and n.text.strip_edges() != "":
			out.append(n.text.replace("\n", " / "))
	return " || ".join(out.slice(0, 10))

func find_named(name: String) -> Node:
	for n in root.find_children("*", "", true, false):
		if n.name == name: return n
	return null

func interact_nearest(count: int, tag: String) -> void:
	var p := player()
	var inters := get_nodes_in_group("interactable")
	inters.sort_custom(func(a,b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	for k in mini(count, inters.size()):
		var it: Node2D = inters[k]
		await go(it.global_position, tag + " " + it.name, 55.0)
		await press("interact")
		await frames(20)
		log_pt(tag + " E on " + it.name + " labels: " + labels())

func _initialize() -> void:
	# ===== Stage 0: menu -> start =====
	var menu: Node = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await frames(30)
	await shot("menu")
	menu.get_node("StartButton").pressed.emit()
	await frames(90)
	var p := player()
	log_pt("STAGE medical start player=%s scene=%s" % [p.global_position, current_scene.name if current_scene else "?"])
	await shot("medical_wake_board")
	await key(KEY_ESCAPE)
	for n in root.find_children("*", "Button", true, false):
		if n.text == "ادامه" and n.is_visible_in_tree(): n.pressed.emit()
	await frames(20)
	paused = false
	log_pt("medical labels: " + labels())
	await shot("medical_wake")

	# ===== Stage 1: medical stations (cabinet + valves, S key) =====
	for st_name in ["MedicineCabinet", "Valve_rear", "Valve_storage", "Valve_cryo"]:
		var st := find_named(st_name)
		if st == null:
			log_pt("medical station MISSING " + st_name); continue
		await go(st.global_position, "medical " + st_name, 42.0)
		await press("move_down")
		await frames(30)
		await shot("medical_" + st_name.to_lower())
		log_pt("medical S at %s labels: %s" % [st_name, labels()])
		await key(KEY_ESCAPE)
		for n in root.find_children("*", "Button", true, false):
			if n.text == "ادامه" and n.is_visible_in_tree(): n.pressed.emit()
		paused = false
		await frames(15)
	await interact_nearest(2, "medical")

	# ===== Stage 2: corridor via door 6 (418,408)*3, patrol is standalone;
	# in shipped level enemies patrol spots =====
	await go(Vector2(418, 380) * 3, "door6 corridor side")
	await go(Vector2(418, 345) * 3, "through door6 into corridor")
	await go(Vector2(520, 350) * 3, "corridor centre")
	await shot("corridor")
	log_pt("corridor labels: " + labels())
	var enemies := get_nodes_in_group("enemy")
	log_pt("enemies in shipped level: %d" % enemies.size())
	for e in enemies:
		log_pt("enemy %s at %s" % [e.name, e.global_position])

	# ===== Stage 3: engine room in shipped level, then standalone parts =====
	await go(Vector2(825, 400) * 3, "door7 corridor side")
	await go(Vector2(825, 470) * 3, "through door7 engine")
	await go(Vector2(829, 509) * 3, "engine centre")
	await shot("engine_shipped")
	log_pt("engine shipped interactables=%d labels: %s" % [get_nodes_in_group("interactable").size(), labels()])

	change_scene_to_file("res://scenes/levels/rooms/engine_room/play_engine_room.tscn")
	await frames(70)
	p = player()
	await shot("engine_standalone")
	var parts: Array = []
	for n in get_nodes_in_group("interactable"):
		parts.append(n)
		log_pt("engine interactable %s at %s" % [n.name, n.global_position])
	# parts first (names contain Part), body last
	parts.sort_custom(func(a,b): return str(a.name) < str(b.name))
	for it in parts:
		if "Part" in it.name or "part" in it.name:
			await go(it.global_position, "engine part " + it.name, 50.0)
			await press("interact"); await frames(20)
			log_pt("picked " + it.name + " labels: " + labels())
	await shot("engine_parts_done")
	for it in parts:
		if not ("Part" in it.name or "part" in it.name):
			await go(it.global_position, "engine body/console " + it.name, 55.0)
			await press("interact"); await frames(30)
			log_pt("engine E " + it.name + " labels: " + labels())
	await shot("engine_guide_activated")

	# ===== Stage 4: laboratory standalone =====
	change_scene_to_file("res://scenes/levels/rooms/laboratory/play_laboratory.tscn")
	await frames(70)
	p = player()
	log_pt("lab player=%s interactables=%d" % [p.global_position, get_nodes_in_group("interactable").size()])
	await shot("lab")
	await interact_nearest(3, "lab")
	await shot("lab_after")

	# ===== Stage 5: pilot cabin standalone =====
	change_scene_to_file("res://scenes/levels/rooms/pilot_cabin/play_pilot_cabin.tscn")
	await frames(70)
	await shot("pilot")
	await interact_nearest(2, "pilot")
	await shot("pilot_after")

	# ===== Stage 6: communications standalone =====
	change_scene_to_file("res://scenes/levels/rooms/communications/play_communications.tscn")
	await frames(70)
	await shot("comms")
	await interact_nearest(2, "comms")
	await shot("comms_after")

	# ===== Stage 7: command centre standalone, transmit attempt =====
	change_scene_to_file("res://scenes/levels/rooms/command_center/play_command_center.tscn")
	await frames(70)
	p = player()
	var tc := find_named("TransmitConsole")
	log_pt("command transmit console=%s player=%s" % [tc.global_position if tc else null, p.global_position])
	await shot("command")
	if tc:
		await go(tc.global_position, "transmit console", 55.0)
		await press("interact"); await frames(40)
		await shot("command_transmit_attempt")
		log_pt("transmit attempt labels: " + labels())
	var win := get_first_node_in_group("win")
	log_pt("win screen present=%s visible=%s" % [win != null, win.visible if win else false])

	# ===== Stage 8: corridor standalone patrol + death/respawn check =====
	change_scene_to_file("res://scenes/levels/rooms/central_corridor/play_central_corridor.tscn")
	await frames(70)
	p = player()
	var robot: Node2D = get_first_node_in_group("central_corridor_patrol")
	await shot("corridor_standalone")
	if robot:
		await go(robot.global_position, "patrol robot", 220.0)
		await shot("corridor_patrol_encounter")
		log_pt("patrol at %s player %s" % [robot.global_position, p.global_position])

	log_pt("PLAYTHROUGH DONE shots=%d" % shot_i)
	quit()
