extends Node2D
## Last Signal — Level 01 reassembled from the separated Orion rooms (2026-11-30).
##
## The 7 room modules (scripts/levels/rooms/<room>/) are instanced at
## GLOBAL coordinates, then FLATTENED into this level per the medbay/matin
## precedent: the rooms' wall shapes move into the single "ShipWalls"
## body and the empty room nodes are freed, so level.get_node("Player"),
## level.get_node("Mission") and level.get_node("AutoDoor1") resolve
## exactly as they did on the original level_01.tscn. The rooms
## contribute collision only in reassembly: their visuals are skipped
## (standalone == false) and their door copies are suppressed — this
## level draws the ONE full-texture ship sprite and instantiates the
## 8 canonical doors from the DOORS table below, exactly once each.
## Exactly ONE player (the corridor's copy, spawn (1560,1050)) and ONE
## mission (the corridor's copy) exist; exactly ONE wiring pass runs,
## owned by this level (O-5). HUD/minimap/audio come from Main unchanged.
## Main (scenes/main.tscn) is untouched: this level plugs in where
## level_01.tscn was. The original level_01.gd / ship_map_data.gd stay
## as the reference; nothing here re-derives geometry from them except
## the minimap's full outline (same call the original level made).

const MapData := preload("res://scripts/levels/ship_map_data.gd")
const MedbayMissionScript := preload("res://scripts/systems/medbay_mission.gd")
const LabPuzzlesMissionScript := preload("res://scripts/systems/lab_puzzles_mission.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/interaction/door.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/effects/fx_ring.tscn")
## The map keeps the traced shape but is MAP_SCALE times larger.
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE

## The single player + mission in reassembly are the corridor's copies
## (spawn + $Mission live there — O-2).
const PLAYER_SCENE: PackedScene = preload("res://scenes/levels/rooms/central_corridor/player_central_corridor.tscn")
const MISSION_SCRIPT: Script = preload("res://scripts/levels/rooms/central_corridor/mission_central_corridor.gd")

const HUB_NAME := "راهروی مرکزی"
const SPAWN := Vector2(520, 350) * MAP_SCALE
const PUZZLE_TOTAL := 3
const STAGE_HINTS := {}
const AREA_HINTS := {}

## Room objective banner (playtest fix 2027-01-01): entering a room
## announces the room name AND its storyline objective in Persian, so
## the player always knows why they are there (missions 1-5).
## Central-AI spoken line on first entry to each room (writer 07 §9).
const ROOM_AI_LINES := {
	"بخش پزشکی": "d07_first_contact",
	"راهروی مرکزی": "d12_corridor_consoles",
	"نیروگاه": "d21_power_warning",
	"محوطه‌ی مخابرات": "d67_console_away",
	"کنترل مرکزی": "d42_core_door",
}
var _ai_room_lines_spoken: Dictionary = {}
const ROOM_OBJECTIVES := {
	"راهروی مرکزی": "هدف: راه سفینه را پیدا کن؛ گشت‌زن در راهروست — مسیرش ثابت است، از آن دوری کن.",
	"بخش پزشکی": "هدف مأموریت ۱: داروی مسکن بساز و بخور تا درد آرام شود.",
	"نیروگاه": "هدف مأموریت ۲: قطعات ربات راهنما را پیدا کن و برق سفینه را برگردان.",
	"آزمایشگاه تحقیقاتی": "هدف مأموریت ۳: کارت دسترسی هسته را از آزمایشگاه بردار.",
	"کابین خلبان": "هدف: کابین را بگرد؛ شاید از خدمهٔ گمشده سرنخی مانده باشد.",
	"محوطه‌ی مخابرات": "هدف: سامانهٔ مخابرات را بررسی کن؛ سیگنال از کنترل مرکزی فرستاده می‌شود.",
	"کنترل مرکزی": "هدف مأموریت ۵: با کنسول ارسال، سیگنال اضطراری را به زمین بفرست.",
}

## Named areas (bounding rects of the rooms, in image pixels). Anything else
## is the central corridor. Tints are unused (transparent).
const AREAS := [
	{"name": "راهروی مرکزی", "rect": Rect2(280, 240, 700, 200), "tint": Color(0, 0, 0, 0)},
	{"name": "آزمایشگاه تحقیقاتی", "rect": Rect2(360, 130, 256, 138), "tint": Color(0, 0, 0, 0)},
	{"name": "کنترل مرکزی", "rect": Rect2(710, 158, 240, 168), "tint": Color(0, 0, 0, 0)},
	{"name": "بخش پزشکی", "rect": Rect2(342, 412, 264, 182), "tint": Color(0, 0, 0, 0)},
	{"name": "نیروگاه", "rect": Rect2(702, 438, 254, 142), "tint": Color(0, 0, 0, 0)},
	{"name": "کابین خلبان", "rect": Rect2(80, 258, 192, 190), "tint": Color(0, 0, 0, 0)},
	{"name": "محوطه‌ی مخابرات", "rect": Rect2(1030, 232, 160, 240), "tint": Color(0, 0, 0, 0)},
]

## Automatic doors, in image pixels (times MAP_SCALE at build): pos = centre,
## rot = 0 for a door in a horizontal wall, 90 for a door in a vertical wall.
## `sides` is the door contract (inventory §4): each door is instantiated
## exactly ONCE, by this level — neither adjacent room owns it.
const DOORS := [
	{"pos": Vector2(704, 248), "rot": 90.0, "sides": ["central_corridor", "command_center"]},   # corridor <-> Command Centre
	{"pos": Vector2(417, 263), "rot": 0.0, "sides": ["central_corridor", "laboratory"]},    # corridor <-> Research Lab (west)
	{"pos": Vector2(521, 290), "rot": 0.0, "sides": ["central_corridor", "laboratory"]},    # corridor <-> Research Lab
	{"pos": Vector2(835, 322), "rot": 0.0, "sides": ["central_corridor", "command_center"]},   # corridor <-> Command Centre
	{"pos": Vector2(279, 345), "rot": 90.0, "sides": ["central_corridor", "pilot_cabin"]},   # corridor <-> Pilot Cabin
	{"pos": Vector2(418, 408), "rot": 0.0, "sides": ["central_corridor", "medical_wing"]},   # corridor <-> Medical Wing
	{"pos": Vector2(825, 439), "rot": 0.0, "sides": ["central_corridor", "engine_room"]},    # corridor <-> Engineering Room
	{"pos": Vector2(604, 490), "rot": 90.0, "sides": ["central_corridor", "medical_wing"]},   # corridor <-> Medical Wing (east)
]

## Room scenes, instanced at global coordinates (no offset).
const ROOM_SCENES := {
	"central_corridor": "res://scenes/levels/rooms/central_corridor/central_corridor.tscn",
	"laboratory": "res://scenes/levels/rooms/laboratory/laboratory.tscn",
	"command_center": "res://scenes/levels/rooms/command_center/command_center.tscn",
	"medical_wing": "res://scenes/levels/rooms/medical_wing/medical_wing.tscn",
	"engine_room": "res://scenes/levels/rooms/engine_room/engine_room.tscn",
	"pilot_cabin": "res://scenes/levels/rooms/pilot_cabin/pilot_cabin.tscn",
	"communications": "res://scenes/levels/rooms/communications/communications.tscn",
}
const ROOM_NODE_NAMES := {
	"central_corridor": "CentralCorridor",
	"laboratory": "Laboratory",
	"command_center": "CommandCenter",
	"medical_wing": "MedicalWing",
	"engine_room": "EngineRoom",
	"pilot_cabin": "PilotCabin",
	"communications": "CommunicationsYard",
}

var _puzzles_solved: int = 0
## Area the player is currently in (test hook + HUD naming).
var current_area: String = HUB_NAME
## Added in _ready (not in the scene): exactly one player, one mission.
var player: CharacterBody2D = null
var mission: Node = null
var _instanced_rooms: Array[Node2D] = []


func _ready() -> void:
	_instance_rooms()
	_flatten_rooms()
	_build_doors()
	_add_player_and_mission()
	_apply_camera_limits()
	# Storyline mission controllers (ported from the old shipped
	# level_01.gd, playtest fix 2027-01-01): dormant unless the main
	# menu set MedbayMission.new_game_enabled. They need the Player
	# node and the canonical doors, both built above; medbay door
	# names AutoDoor6/AutoDoor8 match this level's DOORS order.
	var medbay_mission := MedbayMissionScript.new()
	medbay_mission.name = "MedbayMissions"
	add_child(medbay_mission)
	var lab_mission := LabPuzzlesMissionScript.new()
	lab_mission.name = "LabPuzzles"
	add_child(lab_mission)
	_wire_interactables()
	current_area = _area_name_at(player.global_position)
	player.pulse_emitted.connect(_on_pulse_for_minimap)
	# Deferred: the HUD's @onready vars are not assigned yet when this
	# level readies (siblings ready in tree order).
	call_deferred("_update_objective_hud")
	call_deferred("_setup_minimap")


## Instance the 7 room scenes at global position (no offset). Each room's
## _ready builds its walls at the same world coordinates as the original
## level; visuals and door copies are skipped (standalone == false).
func _instance_rooms() -> void:
	for room_key in ROOM_SCENES.keys():
		var path: String = ROOM_SCENES[room_key]
		if not ResourceLoader.exists(path):
			continue
		var room: Node2D = load(path).instantiate()
		room.name = ROOM_NODE_NAMES[room_key]
		add_child(room)
		_instanced_rooms.append(room)


## Flatten the rooms into this level per the precedent: each room's
## ShipWalls children (the per-edge SegmentShape2D shapes) move into
## the level's single ShipWalls body; any other room children are
## reparented directly; the empty room nodes are freed. Node paths
## (Player, Mission, AutoDoor1…) therefore resolve exactly as before.
## BAKED FLOORS (2026-12-05): the room scenes now carry their floor
## visuals baked in (ShipMap in every room; LabBlock in the lab;
## MedbayFloor in the medbay). Those are the rooms' STANDALONE
## visuals and are DROPPED here, not reparented: the reassembled
## level owns its own floor (its ShipMap is baked into
## level_01_reassembled.tscn) and — by design — has no medbay/lab
## per-cell blocks; the rooms contribute collision only.
func _flatten_rooms() -> void:
	var walls := StaticBody2D.new()
	walls.name = "ShipWalls"
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	for room in _instanced_rooms:
		for child in room.get_children():
			if child.name == "ShipWalls" and child is StaticBody2D:
				for shape in child.get_children():
					child.remove_child(shape)
					walls.add_child(shape)
				child.queue_free()
			elif String(child.name) == "ShipMap":
				# Per-room ShipMap crop: the level owns the one
				# full-texture ship sprite; drop the crop.
				child.queue_free()
			# LabBlock / MedbayFloor (baked per-cell clinic/lab
			# floors) are KEPT and reparented like all other room
			# furnishing (dual sync, playtest fix 2027-01-01) — the
			# old level's canonical copies no longer exist now that
			# this reassembled level is the shipped game.
			else:
				room.remove_child(child)
				add_child(child)
		room.queue_free()
	_instanced_rooms.clear()


## Exactly one player (the corridor's copy) at the canonical spawn, and
## exactly one mission (the corridor's copy — O-2).
func _add_player_and_mission() -> void:
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	player.position = SPAWN
	add_child(player)
	mission = MISSION_SCRIPT.new()
	mission.name = "Mission"
	add_child(mission)


## The HUD is a sibling of this level under Main. Resolve it by the
## sibling path first: get_first_node_in_group("hud") can return a
## stale HUD from a just-freed scene (queue_free deletes at end of
## frame, but a deferred call can run while it still lingers in the
## group — measured 2026-11-12: the minimap stayed empty in the test
## suite because setup landed on the previous test's HUD). Falls back
## to the group lookup for level-only tests, where there is no Main.
func _get_hud() -> CanvasLayer:
	var parent: Node = get_parent()
	if parent != null:
		var sibling: Node = parent.get_node_or_null("HUD")
		if sibling is CanvasLayer:
			return sibling
	return get_tree().get_first_node_in_group("hud")


func _update_objective_hud() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		_set_objective_text(hud)


## While the new-game medbay mission is active its objective wins
## over the legacy tracker text (same rule as old level_01.gd).
func _set_objective_text(hud: CanvasLayer) -> void:
	var medbay: Node = get_node_or_null("MedbayMissions")
	if medbay != null and MedbayMissionScript.new_game_enabled and bool(medbay.get("_active")):
		hud.set_objective(medbay.current_text())
		return
	hud.set_objective(mission.current_text())


## Show the hint for the mission's current stage (the standing guide:
## which key to press next). Null-safe in level-only tests (no HUD).
func _update_stage_hint() -> void:
	# No mission in this version: the standing hint stays hidden.
	pass


## Feed the minimap the ship outline. Null-safe in level-only tests
## (no HUD there).
func _setup_minimap() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud == null:
		return
	var no_walls: Array[Rect2] = []
	hud.setup_minimap(AREAS, no_walls, player, [], [], [])
	hud.set_minimap_outline(MapData.polygons(false), MapData.polygons(true))
	hud.set_minimap_area(current_area)


func _on_pulse_for_minimap(origin: Vector2, radius: float) -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.mark_minimap_enemies(origin, radius)


## The flat-colour ship render is baked into
## level_01_reassembled.tscn (ShipMap, z -10) — see
## scripts/tests/bake_floor.gd. ONE full-texture sprite — zero
## visual difference by construction.


## Each door instantiated exactly ONCE, with the same name, global
## position, scale and rotation as the original level.
func _build_doors() -> void:
	var index := 1
	for door_data in DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % index
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)
		index += 1


func _area_name_at(pos: Vector2) -> String:
	for area in AREAS:
		var scaled := Rect2((area["rect"] as Rect2).position * MAP_SCALE, (area["rect"] as Rect2).size * MAP_SCALE)
		if area["name"] != HUB_NAME and scaled.has_point(pos):
			return str(area["name"])
	return HUB_NAME


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	# Corridor/room naming without extra zones: re-check the player's area
	# and announce changes.
	var area := _area_name_at(player.global_position)
	if area != current_area:
		current_area = area
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			_show_room_banner(hud, area)
			hud.set_minimap_area(area)
		_ai_on_room_entered(area)


## Announce a room and its storyline objective (Persian banner).
func _show_room_banner(hud: CanvasLayer, area: String) -> void:
	var objective: String = str(ROOM_OBJECTIVES.get(area, ""))
	hud.show_message(area if objective == "" else area + " — " + objective)
	if objective != "":
		hud.show_area_hint(objective)


func _speak_ai(line: String, force: bool = false) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play_ai_voice"):
		audio.play_ai_voice(line, force)


func _ai_on_room_entered(area: String) -> void:
	var line: String = str(ROOM_AI_LINES.get(area, ""))
	if line != "" and not _ai_room_lines_spoken.has(area):
		_ai_room_lines_spoken[area] = true
		_speak_ai(line)


func _apply_camera_limits() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)


func _wire_interactables() -> void:
	# Scope to this level's own subtree: a freed level's nodes linger in
	# the tree for a frame, and a revealed hidden object is in BOTH groups
	# ("hidden" + "interactable") — wiring tree-wide double-connects it.
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interacted)
		if node.has_signal("collected"):
			node.collected.connect(_on_item_collected)
	for node in get_tree().get_nodes_in_group("hidden"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("revealed"):
			node.revealed.connect(_on_interacted)
		if node.has_signal("collected"):
			node.collected.connect(_on_item_collected)
	for puzzle in get_tree().get_nodes_in_group("puzzles"):
		if not is_ancestor_of(puzzle):
			continue
		if puzzle.has_signal("solved"):
			puzzle.solved.connect(_on_puzzle_solved.bind(puzzle))
	for node in get_tree().get_nodes_in_group("guide_robot"):
		if is_ancestor_of(node) and node.has_signal("guide_activated") \
				and not node.guide_activated.is_connected(_on_guide_activated_ai):
			node.guide_activated.connect(_on_guide_activated_ai)
	for tower in get_tree().get_nodes_in_group("towers"):
		if not is_ancestor_of(tower):
			continue
		if tower.has_signal("activated"):
			tower.activated.connect(_on_tower_activated)


func _on_guide_activated_ai() -> void:
	_speak_ai("d18_carrying")


func _on_puzzle_solved(puzzle: Node) -> void:
	_puzzles_solved += 1
	mission.on_puzzle_solved()
	var tower_name: String = str(puzzle.get("powers_tower"))
	var tower: StaticBody2D = get_node_or_null(tower_name)
	if tower != null:
		tower.power_restored = true
	_play_sound("chime")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_puzzles_solved(_puzzles_solved, PUZZLE_TOTAL)
		hud.set_objective(mission.current_text())
		var display: String = tower.tower_name if tower != null else tower_name
		hud.show_message("پازل حل شد! برق %s وصل شد." % display)
	_update_stage_hint()


func _on_tower_activated(tower: Node) -> void:
	mission.on_tower_activated()
	_play_sound("tower")
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("set_ai_control_percent"):
		audio.set_ai_control_percent(63)
	_speak_ai("d24_control_63")
	_spawn_ring(tower.global_position, Color(0.3, 0.9, 1.0), 48.0)
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(mission.current_text())
		hud.show_message("%s روشن شد! (%d/3 دکل)" % [tower.tower_name, mission.towers_active])
	_update_stage_hint()


func _on_interacted(node: Node) -> void:
	if node.has_meta("fullscreen_puzzle_station"):
		return  # the room puzzle controller opens its fullscreen panel
	if node.get("is_transmit_console") == true:
		_on_transmit_console()
		return
	var hud: CanvasLayer = _get_hud()
	if hud != null and node.get("message") != null:
		hud.show_message(str(node.get("message")))


## Transmit sequence state (ending, playtest fix 2027-01-01).
var _transmitting: bool = false
var signal_sent: bool = false


## Item chain gate (Telegram 1694): the transmit console opens the
## command centre's fullscreen signal-alignment puzzle. Without
## signal_key that is a locked page and the game cannot be won;
## solving it (transmit_ready) runs the sequence below.
func _on_transmit_console() -> void:
	if signal_sent or _transmitting:
		return
	var puzzle: Node = get_node_or_null("PuzzleCommandCenter")
	if puzzle != null:
		if puzzle.has_signal("transmit_ready") and not puzzle.transmit_ready.is_connected(_on_transmit_ready):
			puzzle.transmit_ready.connect(_on_transmit_ready)
		puzzle.call("open_puzzle")
		return
	_on_transmit_ready()


func _on_transmit_ready() -> void:
	if signal_sent or _transmitting:
		return
	_transmitting = true
	_speak_ai("final_warning", true)
	_run_transmit_sequence()


## Ending: the command-centre console is usable (minimal gating —
## reaching it is the gate). Persian transmit sequence, then the win
## screen with the storyline twist hint (rescue ship arrives).
func _run_transmit_sequence() -> void:
	var hud: CanvasLayer = _get_hud()
	var steps := [
		"هوش مصنوعی سفینه: «اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن.»",
		"کنسول ارسال روشن شد… سیگنال اضطراری در حال آماده‌سازی است.",
		"سیگنال فرستاده شد. سفینهٔ نجات در راه است…",
	]
	for step in steps:
		if hud != null:
			hud.show_message(step)
		_play_sound("console_beep")
		await get_tree().create_timer(1.6).timeout
	signal_sent = true
	_transmitting = false
	mission.is_complete = true
	_play_sound("fanfare")
	var console: Node2D = get_node_or_null("TransmitConsole")
	if console != null:
		_spawn_ring(console.global_position, Color(0.3, 1.0, 0.4), 64.0)
	if hud != null:
		hud.flash(Color(0.3, 1.0, 0.4))
		hud.set_objective("مأموریت کامل شد — سیگنال اضطراری فرستاده شد!")
		hud.clear_hint()
		hud.show_message("مأموریت کامل شد — سیگنال اضطراری فرستاده شد!")
	var win: CanvasLayer = get_tree().get_first_node_in_group("win")
	if win != null:
		win.show_win()


func _on_transmit_console_legacy() -> void:
	var hud: CanvasLayer = _get_hud()
	if mission.try_transmit():
		_play_sound("fanfare")
		var console: Node2D = get_node_or_null("TransmitConsole")
		if console != null:
			_spawn_ring(console.global_position, Color(0.3, 1.0, 0.4), 64.0)
		if hud != null:
			hud.flash(Color(0.3, 1.0, 0.4))
			hud.set_objective(mission.current_text())
			hud.clear_hint()
			hud.show_message("مأموریت کامل شد — سیگنال اضطراری فرستاده شد!")
		# Phase 10: the win screen pauses the game and offers Play Again
		# / Main Menu. Null-safe in level-only tests (no win screen there).
		var win: CanvasLayer = get_tree().get_first_node_in_group("win")
		if win != null:
			win.show_win()
	elif hud != null:
		hud.show_message("فرستنده خاموش است — اول هر 3 دکل را روشن کن.")


# Phase 9 helpers: sound + one-shot ring effect. Both are null-safe in
# level-only tests, where there is no AudioManager.
func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _spawn_ring(pos: Vector2, color: Color, radius: float) -> void:
	var ring: Node2D = FX_RING_SCENE.instantiate()
	ring.position = pos
	ring.ring_color = color
	ring.max_radius = radius
	add_child(ring)


func _on_item_collected(pickup: Node) -> void:
	player.add_item(pickup.item_id, pickup.amount, pickup.battery_restore)
	_play_sound("blip")
	if "keycard" in str(pickup.item_id) or "کارت" in str(pickup.display_name):
		_speak_ai("d35_keycard")
	_spawn_ring(pickup.global_position, Color(1.0, 0.85, 0.3), 24.0)
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		if pickup.battery_restore > 0.0:
			hud.show_message("%s برداشته شد (+%d باتری)." % [pickup.display_name, int(pickup.battery_restore)])
		else:
			hud.show_message("%s برداشته شد." % pickup.display_name)


func _on_player_caught() -> void:
	player.global_position = SPAWN
	player.velocity = Vector2.ZERO
	_play_sound("sting")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.flash(Color(1.0, 0.2, 0.2))
		hud.show_message("ربات امنیتی تو را گرفت! به ورودی برگشتی.")
