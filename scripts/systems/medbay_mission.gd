extends Node
class_name MedbayMission
## NEW GAME, missions 1-2 — mission controller for the medical wing.
##
## The controller is created by level_01.gd at the end of _ready and
## stays DORMANT unless `new_game_enabled` is true. The flag is set by
## the main menu's Start button (and by tests / render scripts). The
## stale test_runner suite never sets it, so with the flag off the
## level behaves exactly as before: corridor spawn, unlocked doors,
## old HUD objective, no stations, no blur, no panels. With the flag
## on (the new game) the controller:
## - wakes the player in the treatment centre, dizzy (blur + sway),
## - locks both medbay doors until mission 2 completes,
## - spawns the medicine cabinet, the 3 pressure valves and the 3
##   clue notes at validated clinic cells (see PLACEMENT below),
## - polls for the S prompt near the cabinet / valves and opens the
##   first-person panels, and drives the mission stages + HUD.
##
## PLACEMENT (grid cells in the clinic block, 32 px pre-scale; world
## = MedbayData.to_world(cell centre)). Every cell was validated with
## /tmp/placement.py: floor cell of the named part, not a perimeter
## wall, not a solid prop's centre cell.
## - wake: T (27, 22) — treatment centre, near the room centre.
## - doctor's log: T (26, 22) — terminal next to the wake position.
## - cabinet: P (15, 11) — pharmacy, against the north wall.
## - dosage board: P (12, 17) — pharmacy, against the south-west wall.
## - shelf label: P (15, 15) — pharmacy, next to the locker at (15, 16).
## - valve rear: A (34, 9) — rear room, east side.
## - valve storage: O (2, 10) — storage, west side.
## - valve cryo: Y (6, 6) — cryo room, north side.
## Valve pressures (ascending = correct order): rear 1.2, storage 2.8,
## cryo 4.1 bar.

## Set by the main menu's Start button (and by tests / shot scripts).
## Sticky for the session: Play Again reloads the scene and the flag
## is still set, so a replay restarts the new game correctly.
static var new_game_enabled: bool = false

const MedbayData := preload("res://scripts/levels/medbay_clinic_data.gd")
const PuzzleUI := preload("res://scripts/ui/medbay_puzzle_ui.gd")
const NoteScript := preload("res://scripts/interaction/medbay_note.gd")
const DestinyBoard := preload("res://scripts/ui/destiny_board.gd")

## The medbay's area name in level_01.gd AREAS — the level's own
## section detection (current_area) is what the board's entry
## detection reads, so the two can never disagree about where the
## player is.
const MEDBAY_AREA := "بخش پزشکی"
## The room's board title — kept here, never in the generic board.
const BOARD_TITLE := "تابلوی سرنوشت — بخش پزشکی"

## S prompt range (px). The player's E-interact range is 40; S stations
## get a little more room because the cabinet/valve sits on a wall.
const S_RANGE := 48.0

## Grid cells (see PLACEMENT above).
const WAKE_CELL := Vector2i(27, 22)
const LOG_CELL := Vector2i(26, 22)
const CABINET_CELL := Vector2i(15, 11)
const BOARD_CELL := Vector2i(12, 17)
const LABEL_CELL := Vector2i(15, 15)
const VALVE_CELLS := {"rear": Vector2i(34, 9), "storage": Vector2i(2, 10), "cryo": Vector2i(6, 6)}

## The two medbay doors out of the wing: north (lobby) and east.
## Both stay locked until mission 2 completes — the east door is a
## second way out, so locking only the north door would not gate.
const MEDBAY_DOORS := ["AutoDoor6", "AutoDoor8"]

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
var _last_area := ""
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
	if not new_game_enabled:
		return  # dormant: the stale suite sees no change at all
	if _player == null:
		return  # no Player to wake (level without one): stay dormant
		# instead of crashing on the wake-up dereference below.
	_active = true
	# Wake up in the treatment centre, dizzy.
	_player.global_position = cell_world(WAKE_CELL)
	_player.velocity = Vector2.ZERO
	_lock_medbay_doors(true)
	_build_blur_overlay()
	_build_panel()
	_build_board()
	_spawn_stations()
	_spawn_notes()
	call_deferred("_apply_objective")


## World position of a clinic grid cell's centre.
static func cell_world(cell: Vector2i) -> Vector2:
	return MedbayData.to_world(Vector2(cell.x * MedbayData.CELL + MedbayData.CELL / 2, cell.y * MedbayData.CELL + MedbayData.CELL / 2))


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
	for door_name in MEDBAY_DOORS:
		var door: Node = _level.get_node_or_null(door_name)
		if door != null and door.has_method("set_locked"):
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
	_set_blur(MedbayPuzzles.BLUR_WAKE)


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


## --- Destiny Board: the room's objectives, ticked as they complete.
## The board is a dumb generic view (scripts/ui/destiny_board.gd) —
## this controller owns it and passes the objectives in through the
## get_objectives() contract: {"id", "title", "hint", "done"}.
## One row per puzzle/mission: the board only needs to know how many
## puzzles the room has and which are solved.
func get_objectives() -> Array:
	return [
		{"id": "mission_drug", "title": "مأموریت ۱ — ساخت دارو", "hint": "دارو را از روی نسخه بساز و بخور", "done": bool(_rx_state.get("taken", false))},
		{"id": "mission_valves", "title": "مأموریت ۲ — شیرهای فشار", "hint": "شیرها را به ترتیب فشار باز کن تا درِ شمالی باز شود", "done": valves_opened.size() >= MedbayPuzzles.VALVES.size()},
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


## Entry detection: the level's own current_area (level_01.gd
## _area_name_at) — the board opens once each time the player
## walks into the medbay, and never while a puzzle panel is open.
func _check_board_entry() -> void:
	var area := ""
	if _level != null:
		area = str(_level.get("current_area"))
	if area == MEDBAY_AREA and _last_area != MEDBAY_AREA:
		_open_board()
	_last_area = area


func _open_board() -> void:
	if _board == null or _board_open or _player == null:
		return
	_board_open = true
	_player.input_frozen = true
	_player.velocity = Vector2.ZERO
	_s_prompt_visible = false
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.hide_prompt()
	_board.open(BOARD_TITLE, get_objectives())


func _close_board() -> void:
	if not _board_open or _board == null:
		return
	_board.close()


func _on_board_closed() -> void:
	_board_open = false
	if _player != null and not _panel_open:
		_player.input_frozen = false


func _refresh_board() -> void:
	if _board_open and _board != null:
		_board.refresh(get_objectives())


func _spawn_stations() -> void:
	# Medicine cabinet (pharmacy): a locker sprite, wall-mounted.
	var cabinet := Node2D.new()
	cabinet.name = "MedicineCabinet"
	cabinet.position = cell_world(CABINET_CELL)
	var spr := Sprite2D.new()
	spr.texture = load(MedbayData.PROP_TEXTURES["locker_cabinet"])
	spr.scale = Vector2.ONE * MedbayData.MEDBAY_SCALE
	cabinet.add_child(spr)
	add_child(cabinet)
	_stations.append({"node": cabinet, "kind": "cabinet", "id": "", "label": "S — باز کردن کابینت دارو"})
	# Pressure valves: code-drawn wheels (no valve sprite exists).
	for vid in MedbayPuzzles.VALVES.keys():
		var vinfo: Dictionary = MedbayPuzzles.VALVES[vid]
		var valve := Node2D.new()
		valve.name = "Valve_%s" % vid
		valve.position = cell_world(VALVE_CELLS[vid])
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
		{"id": "board", "cell": BOARD_CELL, "label": "خواندن تابلوی دوز", "color": Color(0.85, 0.82, 0.7)},
		{"id": "label", "cell": LABEL_CELL, "label": "خواندن برچسب قفسه", "color": Color(0.9, 0.8, 0.4)},
		{"id": "log", "cell": LOG_CELL, "label": "خواندن لاگ دکتر", "color": Color(0.4, 0.75, 0.5)},
	]
	for d in defs:
		var clue: Dictionary = MedbayPuzzles.CLUES[d["id"]]
		var note: Node2D = NoteScript.new()
		note.name = "Clue_%s" % str(d["id"])
		note.position = cell_world(d["cell"])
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
	_refresh_board()
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.show_message(str(note.get("message")))
	_play_sound("blip")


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
	if _panel_open:
		return
	_check_board_entry()
	if _board_open:
		return
	if Input.is_action_just_pressed("destiny_board"):
		_open_board()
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
		_set_blur(MedbayPuzzles.BLUR_CLEAR)
		stage = 1
		_apply_objective()
		_refresh_board()
		_play_sound("chime")
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.show_message("دارو را خوردی — تاری دید رفت! حالا در را باز کن.")
		_close_panel()
	elif mode == "valve":
		_refresh_board()
		if valves_opened.size() >= MedbayPuzzles.VALVES.size():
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


func _on_panel_failed(mode: String, _reason: String) -> void:
	if mode == "prescription":
		_set_blur(MedbayPuzzles.blur_after_failure(blur_level))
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
