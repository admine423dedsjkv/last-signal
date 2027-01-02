## Last Signal — room-local copy for medical_wing (rooms-sync, 2026-12-01).
## No class_name here: the canonical file declares it, and a second
## declaration would break the whole project. Room code reaches this
## file only through a preload const.
extends Node
## Last Signal — NEW GAME, missions 1-2, medical_wing room copy.
##
## Adapted from scripts/systems/medbay_mission.gd (same flow, same
## numbers, same S/E prompt rules). Differences, all deliberate:
## - ALWAYS ACTIVE: the standalone room IS the new game, so there is
##   no new_game_enabled gate and no class_name (the canonical file
##   declares MedbayMission).
## - WAKE = the player's current position (the room spawn): nothing
##   repositions the player — test_orion_rooms asserts the player
##   stays within 1.0 px of spawn after the play scene loads.
## - DIRECT WORLD POSITIONS (Orion clinic, world px = image px x 3.0)
##   instead of MedbayData.to_world/CELL grid cells.
## - Doors are found via group "doors" under the play root (the room
##   owns the door copies; they are children of the ROOM node, not
##   of the play root, so no fixed node path works).
## - Locker texture is the shared asset path; cabinet scale 0.6, the
##   same world-px size as level_01 (the room player is the same
##   15x32 stack, so the cabinet matches the player, not the map).
##
## PLACEMENT (Orion clinic, image px -> world px; every point was
## validated with /tmp/placement_medbay.py: inside FLOOR_POLYGONS,
## outside HOLE_POLYGONS, a standable neighbour cell, BFS-reachable
## from spawn (474, 503) on a 2-image-px walkability grid).
## - wake/spawn: (475, 503) -> (1425, 1509) — treatment centre (nudged +1 image px east 2026-12-01, see medical_wing.gd SPAWN).
## - doctor's log: (460, 490) -> (1380, 1470) — terminal by the wake.
## - cabinet: (392, 428) -> (1176, 1284) — pharmacy, north wall.
## - dosage board: (352, 470) -> (1056, 1410) — pharmacy, west wall.
## - shelf label: (404, 446) -> (1212, 1338) — next to the cabinet
##   (65 world px away, as in level_01: E/S prompts can overlap, so
##   the E-prompt deference below matters here too).
## - valve rear: (585, 510) -> (1755, 1530) — rear room, east side.
## - valve storage: (360, 520) -> (1080, 1560) — storage, west side.
## - valve cryo: (430, 440) -> (1290, 1320) — cryo, north side.
## Valve pressures (ascending = correct order): rear 1.2, storage 2.8,
## cryo 4.1 bar.

const Puzzles := preload("res://scripts/levels/rooms/medical_wing/medbay_puzzles_medical_wing.gd")
const PuzzleUI := preload("res://scripts/levels/rooms/medical_wing/medbay_puzzle_ui_medical_wing.gd")
const DestinyBoard := preload("res://scripts/levels/rooms/medical_wing/destiny_board_medical_wing.gd")
const NoteScript := preload("res://scripts/levels/rooms/medical_wing/medbay_note_medical_wing.gd")

## S prompt range (px). The player's E-interact range is 40; S stations
## get a little more room because the cabinet/valve sits on a wall.
const S_RANGE := 48.0

## World positions (see PLACEMENT above).
const CABINET_POS := Vector2(1176, 1284)
const BOARD_POS := Vector2(1056, 1410)
const LABEL_POS := Vector2(1212, 1338)
const LOG_POS := Vector2(1380, 1470)
const VALVE_POS := {"rear": Vector2(1755, 1530), "storage": Vector2(1080, 1560), "cryo": Vector2(1290, 1320)}

## Locker sprite: shared art (assets/ is shared, logic is not).
const LOCKER_TEXTURE := "res://assets/sprites/medbay/locker_cabinet.png"
## Same world-px size as level_01 (MEDBAY_SCALE 0.6 on the 32x48
## locker): 19x29 world px against the same 15x32 player stack.
const CABINET_SCALE := 0.6
## Destiny Board title (the board itself is generic — it takes the
## title as data on open(); the room owns its own title here).
const BOARD_TITLE := "تابلوی سرنوشت — بخش پزشکی"


## Stages: 0 = mission 1 (make the medicine), 1 = mission 2 (valves),
## 2 = medbay done (doors open, walk out to the corridor).
var stage: int = 0
## Dizziness 0..1 (0.7 at wake, +0.15 per failed mix, 0 after medicine).
var blur_level: float = 0.0
var valves_opened: Array = []
var clues_found: Dictionary = {"board": false, "label": false, "log": false}
var read_pressures: Dictionary = {"rear": false, "storage": false, "cryo": false}

var _active := false
var _panel_open := false
var _board_open := false
var _board_shown := false
var _s_prompt_visible := false
var _level: Node2D
var _player: CharacterBody2D
var _panel: Control
var _board: Control
var _blur_layer: CanvasLayer
var _blur_haze: ColorRect
var _blur_vignette: TextureRect
var _stations: Array = []
var _rx_state: Dictionary = {
	"slots": [
		{"compound": "", "dose": 0},
		{"compound": "", "dose": 0},
		{"compound": "", "dose": 0},
	],
	"made": false,
	"taken": false,
	"fail_hint": "",
	"clues": {"board": false, "label": false, "log": false},
}
var _valve_states: Dictionary = {}


func _ready() -> void:
	_level = get_parent() as Node2D
	if _level == null:
		return
	_player = _level.get_node_or_null("Player") as CharacterBody2D
	if _player == null:
		return  # no Player: stay dormant, never crash on _ready.
	_active = true
	# Wake = the player's current position (the room spawn). The
	# standalone room IS the new game, so nothing repositions the
	# player here (test_orion_rooms asserts the player stays within
	# 1.0 px of spawn after the play scene loads).
	_player.velocity = Vector2.ZERO
	_lock_medbay_doors(true)
	_build_blur_overlay()
	_build_panel()
	_build_board()
	_spawn_stations()
	_spawn_notes()
	call_deferred("_apply_objective")
	call_deferred("_show_board_once")


func current_text() -> String:
	match stage:
		0:
			return "هدف: ساخت دارو — به داروخانه برو و از روی نسخه دارو بساز"
		1:
			return "هدف: باز کردن در — شیرهای فشار را از کم به زیاد باز کن"
		_:
			return "بخش پزشکی کامل شد — از درِ شمالی به راهرو برو"


func _apply_objective() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(current_text())


func _get_hud() -> CanvasLayer:
	return get_tree().get_first_node_in_group("hud")


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _lock_medbay_doors(locked: bool) -> void:
	# Doors are children of the ROOM node, not of the play root, so
	# find them via group "doors" filtered by play-root ancestry.
	for door in get_tree().get_nodes_in_group("doors"):
		if not _level.is_ancestor_of(door):
			continue
		if door.has_method("set_locked"):
			door.set_locked(locked)


## --- blur overlay (vignette + haze, CanvasLayer 0: above the world,
## below the HUD at layer 1) + camera sway on the player. ---
func _build_blur_overlay() -> void:
	_blur_layer = CanvasLayer.new()
	_blur_layer.name = "BlurOverlay"
	_blur_layer.layer = 0
	add_child(_blur_layer)
	_blur_haze = ColorRect.new()
	_blur_haze.color = Color(0.05, 0.05, 0.1, 1)
	_blur_haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur_layer.add_child(_blur_haze)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0))
	grad.add_point(0.6, Color(0, 0, 0, 0.25))
	grad.set_color(1, Color(0, 0, 0, 1))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 640
	tex.height = 360
	_blur_vignette = TextureRect.new()
	_blur_vignette.texture = tex
	_blur_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_blur_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_blur_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur_layer.add_child(_blur_vignette)
	_set_blur(Puzzles.BLUR_WAKE)


func _set_blur(level: float) -> void:
	blur_level = clampf(level, 0.0, 1.0)
	if _blur_layer != null:
		_blur_haze.modulate.a = blur_level * 0.18
		_blur_vignette.modulate.a = blur_level * 0.9
		_blur_layer.visible = blur_level > 0.01 and not _panel_open
	if _player != null:
		_player.sway_strength = blur_level * 6.0


func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PuzzlePanelLayer"
	layer.layer = 95  # above HUD + inventory (90): fullscreen puzzle
	add_child(layer)
	_panel = PuzzleUI.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	layer.add_child(_panel)
	_panel.solved.connect(_on_panel_solved)
	_panel.failed.connect(_on_panel_failed)
	_panel.closed.connect(_on_panel_closed)


## --- Destiny Board: the 8-row mission summary, shown once on room
## entry and reopenable with B. The board is a dumb generic view —
## it holds no mission reference; the mission passes the title and
## the objectives in (the data contract: get_objectives() returns
## Array of {"id", "title", "hint", "done"}).
## Opening freezes the player (same as a puzzle panel); closing
## unfreezes, unless a puzzle panel is open.
func get_objectives() -> Array:
	return [
		{"id": "mission_drug", "title": "مأموریت ۱ — ساخت دارو", "hint": "دارو را از روی نسخه بساز و بخور", "done": bool(_rx_state.get("taken", false))},
		{"id": "mission_valves", "title": "مأموریت ۲ — شیرهای فشار", "hint": "شیرها را به ترتیب فشار باز کن تا درِ شمالی باز شود", "done": valves_opened.size() >= Puzzles.VALVES.size()},
	]


func _build_board() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DestinyBoardLayer"
	layer.layer = 2
	add_child(layer)
	_board = DestinyBoard.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.visible = false
	layer.add_child(_board)
	_board.closed.connect(_on_board_closed)


func _show_board_once() -> void:
	if _board_shown or not _active:
		return
	_board_shown = true
	_open_board()


func _open_board() -> void:
	if _board == null or _panel_open:
		return
	_board.open(BOARD_TITLE, get_objectives())
	_board_open = true
	if _player != null:
		_player.input_frozen = true
		_player.velocity = Vector2.ZERO


func _close_board() -> void:
	if _board == null or not _board_open:
		return
	_board.close()


func _on_board_closed() -> void:
	_board_open = false
	if _player != null and not _panel_open:
		_player.input_frozen = false


func _refresh_board() -> void:
	if _board != null and _board.visible:
		_board.refresh(get_objectives())


func _spawn_stations() -> void:
	# Medicine cabinet (pharmacy): a locker sprite, wall-mounted.
	var cabinet := Node2D.new()
	cabinet.name = "MedicineCabinet"
	cabinet.position = CABINET_POS
	var spr := Sprite2D.new()
	spr.texture = load(LOCKER_TEXTURE)
	spr.scale = Vector2.ONE * CABINET_SCALE
	cabinet.add_child(spr)
	add_child(cabinet)
	_stations.append({"node": cabinet, "kind": "cabinet", "id": "", "label": "S — باز کردن کابینت دارو"})
	# Pressure valves: code-drawn wheels (no valve sprite exists).
	for vid in Puzzles.VALVES.keys():
		var vinfo: Dictionary = Puzzles.VALVES[vid]
		var valve := Node2D.new()
		valve.name = "Valve_%s" % vid
		valve.position = VALVE_POS[vid]
		var wheel := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * float(i) / 24.0
			pts.append(Vector2(cos(a), sin(a)) * 11.0)
		wheel.polygon = pts
		wheel.color = Color(0.75, 0.6, 0.2)
		valve.add_child(wheel)
		var hub := Polygon2D.new()
		var hpts := PackedVector2Array()
		for i in 12:
			var a2 := TAU * float(i) / 12.0
			hpts.append(Vector2(cos(a2), sin(a2)) * 4.0)
		hub.polygon = hpts
		hub.color = Color(0.3, 0.28, 0.2)
		valve.add_child(hub)
		add_child(valve)
		_stations.append({"node": valve, "kind": "valve", "id": vid, "label": "S — شیر فشار %s" % str(vinfo["name"])})
		_valve_states[vid] = {
			"valve": vid, "open": false, "error": "",
			"read": read_pressures, "opened": valves_opened,
		}


func _spawn_notes() -> void:
	# Dosage board (pharmacy wall), shelf label (pharmacy shelf),
	# doctor's log (treatment-centre terminal). E to read (the
	# console.gd interactable interface); reading records the clue.
	var defs := [
		{"id": "board", "pos": BOARD_POS, "label": "خواندن تابلوی دوز", "color": Color(0.85, 0.82, 0.7)},
		{"id": "label", "pos": LABEL_POS, "label": "خواندن برچسب قفسه", "color": Color(0.9, 0.8, 0.4)},
		{"id": "log", "pos": LOG_POS, "label": "خواندن لاگ دکتر", "color": Color(0.4, 0.75, 0.5)},
	]
	for d in defs:
		var clue: Dictionary = Puzzles.CLUES[d["id"]]
		var note: Node2D = NoteScript.new()
		note.name = "Clue_%s" % str(d["id"])
		note.position = d["pos"]
		note.clue_id = str(d["id"])
		note.interact_label = str(d["label"])
		note.message = str(clue["text"])
		note.board_color = d["color"]
		add_child(note)
		note.interacted.connect(_on_note_interacted)


func _on_note_interacted(note: Node2D) -> void:
	var cid: String = str(note.get("clue_id"))
	if not clues_found.has(cid):
		return
	clues_found[cid] = true
	_rx_state["clues"][cid] = true
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.show_message(str(note.get("message")))
	_play_sound("blip")
	_refresh_board()


## --- S prompt polling. ---
## The S prompt and the player's E prompt share the HUD's single
## PromptLabel, and this runs AFTER the player's _physics_process —
## so an unconditional show_prompt here would overwrite the E prompt
## every frame whenever both apply (e.g. cabinet vs shelf label,
## 76.8 px apart, E range 40 / S range 48). Rule: when the player
## has a current E target, the E prompt owns the label — the mission
## neither shows nor hides anything, it only keeps its flag truthful.
## The station still opens on a fresh S press (see below).
## The same deference kills the one-frame flicker: walking out of
## station range while standing at a note used to call hide_prompt()
## (guarded only by the stale _s_prompt_visible flag) and erase the
## E prompt for a frame; now hide_prompt() only runs when no E
## target is showing.
func _physics_process(_delta: float) -> void:
	if not _active or _player == null:
		return
	# B toggles the Destiny Board — never while a puzzle panel is
	# open. While the board is open, station polling is skipped
	# entirely (same guard as the panel).
	if not _panel_open and Input.is_action_just_pressed("destiny_board"):
		if _board_open:
			_close_board()
		else:
			_open_board()
	if _panel_open or _board_open:
		return
	var station: Dictionary = _nearest_station()
	var hud: CanvasLayer = _get_hud()
	var e_target: Node = null
	if _player.has_method("current_interactable"):
		e_target = _player.current_interactable()
	if station.is_empty():
		if _s_prompt_visible:
			_s_prompt_visible = false
			# Do not erase an E prompt the player is showing.
			if e_target == null and hud != null:
				hud.hide_prompt()
		return
	if e_target == null:
		if hud != null:
			hud.show_prompt(str(station["label"]))
		_s_prompt_visible = true
	else:
		# E prompt owns the label; the S station still opens on S.
		_s_prompt_visible = false
	# S must be FRESHLY pressed after walking into range: holding S
	# to walk south must never accidentally open a panel, so a held
	# key does nothing here — the player has to release and press S
	# again. (That is deliberate interaction design, not a bug.)
	if Input.is_action_just_pressed("move_down"):
		_open_station(station)


func _nearest_station() -> Dictionary:
	var best: Dictionary = {}
	var best_dist := S_RANGE
	for st in _stations:
		var node: Node2D = st["node"]
		if not is_instance_valid(node):
			continue
		if str(st["kind"]) == "cabinet" and stage != 0:
			continue
		if str(st["kind"]) == "valve":
			if stage != 1:
				continue
			if str(st["id"]) in valves_opened:
				continue
		var d: float = _player.global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = st
	return best


func _open_station(station: Dictionary) -> void:
	# A station panel replaces the board: close it first (its
	# closed handler unfreezes the player, then this function
	# freezes again for the panel below).
	if _board_open:
		_close_board()
	_panel_open = true
	_player.input_frozen = true
	# Ambient hum only while solving: it resumes with the panel
	# and pauses in _on_panel_closed.
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("puzzle_panel_opened"):
		audio.puzzle_panel_opened()
	# Stop the opening-frame step dead: the player's physics already
	# ran this frame (it moves before the mission freezes it), so
	# zeroing the velocity keeps the residual slide from carrying
	# the player further south while the panel is open. The ~1-frame
	# displacement from the opening press itself cannot be undone
	# from here — the player's move_and_slide() already happened.
	_player.velocity = Vector2.ZERO
	if _blur_layer != null:
		_blur_layer.visible = false
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.hide_prompt()
	_s_prompt_visible = false
	if str(station["kind"]) == "cabinet":
		_panel.open("prescription", _rx_state)
	else:
		var vid: String = str(station["id"])
		read_pressures[vid] = true
		_panel.open("valve", _valve_states[vid])


func _close_panel() -> void:
	_panel.close()


func _on_panel_closed(_mode: String) -> void:
	_panel_open = false
	if _player != null:
		_player.input_frozen = false
	_set_blur(blur_level)
	# The panel closed (Esc or solved): the hum pauses until the
	# next puzzle panel opens.
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("puzzle_panel_closed"):
		audio.puzzle_panel_closed()


func _on_panel_solved(mode: String) -> void:
	if mode == "prescription":
		# The panel only emits solved once the medicine is TAKEN.
		_set_blur(Puzzles.BLUR_CLEAR)
		stage = 1
		get_node("/root/Inventory").add("medicine", 1)
		_apply_objective()
		_play_sound("chime")
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.show_message("دارو را خوردی — تاری دید رفت! حالا در را باز کن.")
		_close_panel()
	elif mode == "valve":
		if valves_opened.size() >= Puzzles.VALVES.size():
			_lock_medbay_doors(false)
			stage = 2
			# Item chain (Telegram 1694): the valves reward the
			# magnetic medical key that opens the engine console.
			var inv: Node = get_node_or_null("/root/Inventory")
			if inv != null and not bool(inv.call("has", "med_key")):
				inv.call("add", "med_key", 1)
			_apply_objective()
			_play_sound("fanfare")
			var hud2: CanvasLayer = _get_hud()
			if hud2 != null:
				hud2.show_message("فشار یکی شد — قفل در آزاد شد و کلید مغناطیسی پزشکی را برداشتی! از درِ شمالی به راهرو برو.")
		_close_panel()
	_refresh_board()


func _on_panel_failed(mode: String, _reason: String) -> void:
	if mode == "prescription":
		_set_blur(Puzzles.blur_after_failure(blur_level))
		_play_sound("error")
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.show_message("ترکیب خراب شد — تاری دید بیشتر شد!")
	elif mode == "valve":
		_play_sound("error")
		var hud2: CanvasLayer = _get_hud()
		if hud2 != null:
			hud2.flash(Color(1.0, 0.2, 0.2))
			hud2.show_message("جهش فشار! ترتیب اشتباه است.")
