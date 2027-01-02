extends Node
class_name LabPuzzlesMission
## ORION lab puzzles 1-3 — mission controller for the lab block in
## level_01 (the SPLURT lab fitted at 0.45 scale).
##
## Created by level_01.gd at the end of _ready; stays DORMANT unless
## MedbayMission.new_game_enabled is true (the new game). With the
## flag off the level behaves exactly as before: no stations, no
## panels, no objective changes. With the flag on the controller:
## - spawns the optics table (E), the 4 wall chips + tracker (V)
##   and the sample vault (Z) at validated lab-block cells (see
##   PLACEMENT below),
## - polls for the S prompt near the stations and opens the
##   first-person panels (same S/E prompt rules as MedbayMission),
## - drives the chain locks (tracker locked until puzzle 1, vault
##   locked until puzzle 2), the AI event in puzzle 1, the
##   wristband pulse when the rhythm plays, and the vault opening
##   + keycard pickup.
##
## PLACEMENT (lab-block grid cells, 14.4 px pre-scale; world =
## LabData.to_world(cell centre)). Validated with
## scripts/tests/check_lab_placement.gd: floor cell of the named
## part, not a perimeter wall, not a solid prop's centre cell.
## - optics table: E (0, 21) — experimental lab, west wall.
## - chips: V (23, 10/11/12/13) — server room, vertical column.
## - tracker: V (24, 12) — east of the chips.
## - vault: Z (23, 20) — xenobiology, west wall.

const LabData := preload("res://scripts/levels/lab_block_data.gd")
const LabPuzzles := preload("res://scripts/systems/lab_puzzles.gd")
const LabPuzzleUI := preload("res://scripts/ui/lab_puzzle_ui.gd")
const ChipScript := preload("res://scripts/interaction/lab_chip.gd")
const DestinyBoard := preload("res://scripts/ui/destiny_board.gd")

## The lab's area name in level_01.gd AREAS — the level's own
## section detection (current_area) is what the board's entry
## detection reads, so the two can never disagree about where the
## player is.
const LAB_AREA := "آزمایشگاه تحقیقاتی"
## The room's board title — kept here, never in the generic board.
const BOARD_TITLE := "تابلوی سرنوشت — آزمایشگاه"

## Same flag as the medbay new game (set by the main menu's Start
## button, and by tests / shot scripts). One flag, one new game.
## S prompt range (px) — same as the medbay stations.
const S_RANGE := 48.0
## The lab block's world rect (AREAS lab rect).
const LAB_RECT := Rect2(1080, 390, 768, 414)

## Real DMI sprites reused from the extracted lab (rule 2026-11-28:
## everything except our own character and the guard robots comes
## from the game repo itself). The puzzle panels are code-drawn in
## the doc's palette (same precedent as the medbay valves).
const OPTICS_TABLE_TEX := "res://assets/sprites/lab/table.png"
const OPTICS_LASER_TEX := "res://assets/sprites/lab/stock_parts_micro_laser.png"
const TRACKER_TEX := "res://assets/sprites/lab/analyzer.png"
const VAULT_TEX := "res://assets/sprites/lab/secure_safe_directional_south.png"
const KEYCARD_TEX := "res://assets/sprites/lab/pai_card.png"

var _gs: Node
var _active := false
var _panel_open := false
var _board_open := false
var _last_area := ""
var _s_prompt_visible := false
var _level: Node2D
var _player: CharacterBody2D
var _panel: Control
var _board: Control
var _stations: Array = []
var _vault: Node2D
var _keycard: Sprite2D
var _wrist_layer: CanvasLayer
var _wrist_vignette: TextureRect
var _last_objective := ""
var _rhythm_playing := false
var _chips_read: Dictionary = {"V": false, "G": false, "R": false, "X": false}
var _optics_state: Dictionary = {
	"mirrors": {Vector2i(2, 1): "/", Vector2i(2, 3): "/", Vector2i(4, 3): "\\"},
	"solved": false, "ai_event": false, "dim": false, "message": "",
}
var _tracker_state: Dictionary = {
	"slots": [], "read": _chips_read, "message": "", "log_chip": "V",
}
var _touchpad_state: Dictionary = {"got": [], "message": ""}


func _ready() -> void:
	_gs = get_tree().root.get_node_or_null("GameState")
	_level = get_parent() as Node2D
	if _level == null:
		return
	_player = _level.get_node_or_null("Player") as CharacterBody2D
	if not MedbayMission.new_game_enabled:
		return  # dormant: the stale suite sees no change at all
	if _player == null:
		return  # no Player to wake: stay dormant, never crash
	_active = true
	_build_wristband()
	_build_panel()
	_build_board()
	_spawn_stations()
	_spawn_chips()
	# Live board ticks: GameState emits puzzle_solved on every solve,
	# so a board open while a puzzle is solved rebuilds at once.
	if _gs != null and _gs.has_signal("puzzle_solved"):
		_gs.puzzle_solved.connect(_on_lab_puzzle_solved)
	# Lab music is panel-gated (2026-12-01): it starts when a
	# puzzle panel opens and stops when it closes — never while
	# walking around the lab. See _open_station/_on_panel_closed.


## World position of a lab-block grid cell's centre.
static func cell_world(cell: Vector2i) -> Vector2:
	return LabData.to_world(Vector2(cell.x * LabData.CELL + LabData.CELL / 2, cell.y * LabData.CELL + LabData.CELL / 2))


func current_text() -> String:
	var solved: Dictionary = _gs.solved
	if bool(solved.get(3, false)):
		return "کی‌کارت را برداشتی — نمونه‌ی صفر، تطابق ۱۰۰٪"
	if bool(solved.get(2, false)):
		return "هدف: گاوصندوق — ریتم را روی صفحه‌ی ضربان بزن"
	if bool(solved.get(1, false)):
		return "هدف: ردیاب — تراشه‌ها را به ترتیب رنگ‌های نور بچین"
	return "هدف: بازسازی نور — به میز اپتیک در آزمایشگاه تجربی برو"


func _get_hud() -> CanvasLayer:
	return get_tree().get_first_node_in_group("hud")


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _ai_say(key: String) -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.show_message("AI: " + str(LabPuzzles.AI_LINES.get(key, "")))
	_play_sound("glitch")


## --- Wristband pulse: a cyan vignette that beats with the rhythm
## (the doc: the vignette pulses with the player's heartbeat each
## time the rhythm plays). CanvasLayer 0, above the world, below
## the HUD at layer 1 — same layering as the medbay blur. ---
func _build_wristband() -> void:
	_wrist_layer = CanvasLayer.new()
	_wrist_layer.name = "WristbandPulse"
	_wrist_layer.layer = 0
	_wrist_layer.visible = false
	add_child(_wrist_layer)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.18, 0.9, 0.96, 0))
	grad.add_point(0.55, Color(0.18, 0.9, 0.96, 0.0))
	grad.set_color(1, Color(0.18, 0.9, 0.96, 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 640
	tex.height = 360
	_wrist_vignette = TextureRect.new()
	_wrist_vignette.texture = tex
	_wrist_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wrist_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_wrist_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wrist_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wrist_layer.add_child(_wrist_vignette)


func _pulse_wristband() -> void:
	if _wrist_layer == null:
		return
	_wrist_layer.visible = true
	_wrist_vignette.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_wrist_vignette, "modulate:a", 1.0, 0.12)
	tw.tween_property(_wrist_vignette, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void: _wrist_layer.visible = false)


func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "LabPuzzlePanelLayer"
	layer.layer = 95  # above HUD + inventory (90): fullscreen puzzle
	add_child(layer)
	_panel = LabPuzzleUI.new()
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
## One row per puzzle: the board only needs to know how many puzzles
## the room has and which are solved.
func get_objectives() -> Array:
	var solved: Dictionary = {} if _gs == null else _gs.solved
	return [
		{"id": "puzzle_light", "title": "بازسازی نور", "hint": "پرتو را از فیلترها بگذران: بنفش ← سبز ← قرمز", "done": bool(solved.get(1, false))},
		{"id": "puzzle_chips", "title": "چیدن تراشه‌ها", "hint": "به ترتیب رنگ‌های نور در ردیاب بچین", "done": bool(solved.get(2, false))},
		{"id": "puzzle_rhythm", "title": "ریتم روی صفحه‌ی ضربان", "hint": "ریتم تراشه‌ها را بزن و کی‌کارت را بردار", "done": bool(solved.get(3, false))},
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
## walks into the lab, and never while a puzzle panel is open.
func _check_board_entry() -> void:
	var area := ""
	if _level != null:
		area = str(_level.get("current_area"))
	if area == LAB_AREA and _last_area != LAB_AREA:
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


func _on_lab_puzzle_solved(_id: int) -> void:
	_refresh_board()


func _spawn_stations() -> void:
	# Optics table (E): a real table + a real micro-laser emitter.
	var optics := Node2D.new()
	optics.name = "OpticsTable"
	optics.position = cell_world(LabPuzzles.OPTICS_CELL)
	var table := Sprite2D.new()
	table.texture = load(OPTICS_TABLE_TEX)
	table.scale = Vector2.ONE * LabData.LAB_SCALE
	optics.add_child(table)
	var laser := Sprite2D.new()
	laser.texture = load(OPTICS_LASER_TEX)
	laser.scale = Vector2.ONE * LabData.LAB_SCALE
	laser.position = Vector2(0, -8)
	optics.add_child(laser)
	add_child(optics)
	_stations.append({"node": optics, "kind": "optics", "id": "", "label": "S — میز اپتیک (بازسازی نور)"})
	# Tracker device (V): a real analyzer.
	var tracker := Node2D.new()
	tracker.name = "TrackerDevice"
	tracker.position = cell_world(LabPuzzles.TRACKER_CELL)
	var tspr := Sprite2D.new()
	tspr.texture = load(TRACKER_TEX)
	tspr.scale = Vector2.ONE * LabData.LAB_SCALE
	tracker.add_child(tspr)
	add_child(tracker)
	_stations.append({"node": tracker, "kind": "tracker", "id": "", "label": "S — دستگاه ردیاب"})
	# Sample vault (Z): a real secure safe. The keycard appears
	# (pai_card, a real card sprite) only after puzzle 3 opens it.
	_vault = Node2D.new()
	_vault.name = "SampleVault"
	_vault.position = cell_world(LabPuzzles.VAULT_CELL)
	var vspr := Sprite2D.new()
	vspr.texture = load(VAULT_TEX)
	vspr.scale = Vector2.ONE * LabData.LAB_SCALE
	_vault.add_child(vspr)
	_keycard = Sprite2D.new()
	_keycard.texture = load(KEYCARD_TEX)
	_keycard.scale = Vector2.ONE * LabData.LAB_SCALE
	_keycard.position = Vector2(0, 10)
	_keycard.visible = false
	_vault.add_child(_keycard)
	add_child(_vault)
	_stations.append({"node": _vault, "kind": "vault", "id": "", "label": "S — گاوصندوق نمونه‌ها"})


func _spawn_chips() -> void:
	# Four wall chips (V): E-readable notes (same interface as
	# MedbayNote). Reading one shows its log and plays its pattern.
	for cid in ["V", "G", "R", "X"]:
		var log: Dictionary = LabPuzzles.CHIP_LOGS[cid]
		var chip: Node2D = ChipScript.new()
		chip.name = "Chip_%s" % cid
		chip.position = cell_world(LabPuzzles.CHIP_CELLS[cid])
		chip.chip_id = cid
		chip.interact_label = "خواندن تراشه‌ی %s" % LabPuzzles.colour_name(cid)
		chip.message = str(log["text"])
		chip.board_color = LabPuzzles.colour_of(cid)
		add_child(chip)
		chip.interacted.connect(_on_chip_interacted)


func _on_chip_interacted(chip: Node2D) -> void:
	var cid: String = str(chip.get("chip_id"))
	if not _chips_read.has(cid):
		return
	_chips_read[cid] = true
	_refresh_board()
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.show_message(str(chip.get("message")))
	_play_chip_pattern(cid)


## Play one chip's sound pattern (short beeps for its beats).
func _play_chip_pattern(cid: String) -> void:
	var beats := {"V": 3, "G": 1, "R": 2, "X": 0}
	var n: int = int(beats.get(cid, 0))
	for i in n:
		_play_sound("beep_s" if cid == "V" else ("beep_l" if cid == "G" else "beep_m"))
		if i < n - 1:
			await get_tree().create_timer(0.25).timeout


## --- S prompt polling (same rules as MedbayMission: the E prompt
## owns the shared PromptLabel when the player has an E target; S
## must be freshly pressed). ---
func _physics_process(_delta: float) -> void:
	if not _active or _player == null:
		return
	if _panel_open:
		return
	_update_objective()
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
			if e_target == null and hud != null:
				hud.hide_prompt()
		return
	if e_target == null:
		if hud != null:
			hud.show_prompt(str(station["label"]))
		_s_prompt_visible = true
	else:
		_s_prompt_visible = false
	if Input.is_action_just_pressed("move_down"):
		_open_station(station)


func _update_objective() -> void:
	# While the player is inside the lab, the lab objective wins
	# (the medbay text belongs to the medbay; the level sets the
	# objective once at ready and never again after that).
	if not LAB_RECT.has_point(_player.global_position):
		return
	var text := current_text()
	if text != _last_objective:
		_last_objective = text
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.set_objective(text)


func _nearest_station() -> Dictionary:
	var best: Dictionary = {}
	var best_dist := S_RANGE
	var solved: Dictionary = _gs.solved
	for st in _stations:
		var node: Node2D = st["node"]
		if not is_instance_valid(node):
			continue
		if str(st["kind"]) == "optics" and bool(solved.get(1, false)):
			continue
		if str(st["kind"]) == "tracker" and bool(solved.get(2, false)):
			continue
		if str(st["kind"]) == "vault" and bool(solved.get(3, false)):
			continue
		var d: float = _player.global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = st
	return best


func _open_station(station: Dictionary) -> void:
	var kind := str(station["kind"])
	var solved: Dictionary = _gs.solved
	var lock := LabPuzzles.lock_message(2 if kind == "tracker" else (3 if kind == "vault" else 1), solved)
	if lock != "":
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.show_message(lock)
		_play_sound("error")
		return
	# Item chain (Telegram 1694): in the assembled game the optics
	# table needs the power fuse from the engine room. Without it a
	# fullscreen locked page names the missing item and its source.
	# (The standalone lab room copy has no gate: training mode.)
	if kind == "optics":
		var inv: Node = get_node_or_null("/root/Inventory")
		if inv == null or not bool(inv.call("has", "power_fuse")):
			_close_board()
			_panel_open = true
			_player.input_frozen = true
			_player.velocity = Vector2.ZERO
			var audio0: Node = get_tree().get_first_node_in_group("audio")
			if audio0 != null and audio0.has_method("puzzle_panel_opened"):
				audio0.puzzle_panel_opened()
			var hud0: CanvasLayer = _get_hud()
			if hud0 != null:
				hud0.hide_prompt()
			_s_prompt_visible = false
			_play_sound("error")
			_panel.open("locked", {"message": "میز اپتیک برق ندارد؛ فیوز قدرت کم است. فیوز را از تابلوی برق نیروگاه بیاور (با کلید مغناطیسی پزشکی باز می‌شود)."})
			return
	_close_board()
	_panel_open = true
	_player.input_frozen = true
	_player.velocity = Vector2.ZERO
	# Music only while solving: it starts with the panel (layers
	# follow the solved state) and stops in _on_panel_closed.
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("start_lab_music"):
		audio.start_lab_music()
	# The ambient hum follows the same gate.
	if audio != null and audio.has_method("puzzle_panel_opened"):
		audio.puzzle_panel_opened()
	var hud2: CanvasLayer = _get_hud()
	if hud2 != null:
		hud2.hide_prompt()
	_s_prompt_visible = false
	if kind == "optics":
		_panel.open("optics", _optics_state)
		_ai_say("p1_start")
	elif kind == "tracker":
		_panel.open("tracker", _tracker_state)
	else:
		_panel.open("touchpad", _touchpad_state)
		_ai_say("p3_rhythm")


func _close_panel() -> void:
	_panel.close()


func _on_panel_closed(_mode: String) -> void:
	_panel_open = false
	if _player != null:
		_player.input_frozen = false
	# The panel closed (Esc or solved): no more music until the
	# next puzzle is opened.
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("stop_lab_music"):
		audio.stop_lab_music()
	# The ambient hum pauses with the last open panel.
	if audio != null and audio.has_method("puzzle_panel_closed"):
		audio.puzzle_panel_closed()


func _on_panel_solved(mode: String) -> void:
	if mode == "optics":
		_gs.solve(1)
		_refresh_board()
		_play_sound("chime")
		_ai_say("p1_solved")
		_last_objective = ""
		_close_panel()
	elif mode == "tracker":
		_gs.solve(2)
		_refresh_board()
		_last_objective = ""
		_close_panel()
		_play_rhythm()
	elif mode == "touchpad":
		_gs.has_keycard = true
		get_node("/root/Inventory").add("keycard", 1)
		_gs.solve(3)
		_refresh_board()
		_open_vault()
		_play_sound("hydraulic")
		_ai_say("p3_open")
		_last_objective = ""
		_close_panel()


func _on_panel_failed(mode: String, reason: String) -> void:
	if mode == "optics" and reason == "ai_event":
		# The AI cut the lights and scrambled mirror A (the panel
		# already did both); the spark + line land here.
		_play_sound("spark")
		_ai_say("p1_near")
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.flash(Color(1.0, 0.55, 0.26))
	elif mode == "tracker" and reason == "glitch":
		_play_sound("glitch")
	elif mode == "tracker" and reason == "wrong":
		_play_sound("noise")
	elif mode == "touchpad":
		_play_sound("error")


## The full rhythm, after the tracker is solved: six beats with
## the wristband pulsing in sync + the AI's distorted line.
## (The doc's play_rhythm: beep + wristband pulse per beat, then
## the next beat after beat + 0.2 s.)
func _play_rhythm() -> void:
	if _rhythm_playing:
		return
	_rhythm_playing = true
	_ai_say("p2_rhythm")
	for beat in LabPuzzles.BEATS:
		_pulse_wristband()
		_play_sound("beep_m")
		await get_tree().create_timer(float(beat) + 0.2).timeout
	_rhythm_playing = false
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.show_message("ریتم کامل پخش شد: " + LabPuzzles.RHYTHM_GLYPHS + " — مچ‌بندت با همین ریتم می‌تپد.")


func _open_vault() -> void:
	# The safe opens: the keycard appears on it; the vault's label
	# is gone (the station is skipped once solved — see
	# _nearest_station), and the HUD names the identification.
	if _keycard != null:
		_keycard.visible = true
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.show_message(LabPuzzles.VAULT_TEXT + " — کی‌کارت را برداشتی!")
