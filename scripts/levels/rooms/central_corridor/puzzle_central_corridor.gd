extends Node2D
## Last Signal — central_corridor fullscreen puzzle (director instruction,
## Telegram 1694; design docs/team/06-puzzle-designer.md section 7).
##
## Optional signpost puzzle at the corridor info console: the
## direction signs are scrambled; cycle each sign to the room the
## ship map (shown on the same screen) puts in that direction.
##
## Room separation: this file is central_corridor's OWN copy — it references no
## other room and no shared puzzle code (only the Inventory autoload,
## the "hud"/"audio"/"player" groups and assets/). Built
## UNCONDITIONALLY as a room child in central_corridor.gd _ready, so the
## assembled level_01 flatten step reparents it exactly once and
## standalone play uses the same node (dual sync).
##
## Fullscreen rule: the panel fills the whole 640x360 viewport with
## an opaque background on CanvasLayer 95 (above the HUD and the
## inventory panel at 90), the HUD is hidden while it is open, the
## player is frozen, Esc closes only the puzzle (modal_panel group)
## and progress survives closing. Item chain: no requirement; reward energy_cell (radar charge).
## Standalone training mode: the required item is assumed (note on
## the panel) so the room alone stays playable; the assembled game
## enforces the chain with a fullscreen locked page.

signal puzzle_solved
signal puzzle_closed

const ROOM_KEY := "central_corridor"
const TITLE := "تابلوی جهت‌یابی راهرو — تابلوهای نیم‌سوخته"
const REQUIRED_ITEM := ""
const REQUIRED_NAME_FA := ""
const REQUIRED_WHERE_FA := ""
const REWARD_ITEM := "energy_cell"
const REWARD_NAME_FA := "سلول انرژی"
const STATION_LABEL := "تعمیر تابلوی جهت‌یابی"
const STATION_IMAGE_POS := Vector2(565, 326)
const MAP_SCALE := 3.0
const PANEL_LAYER := 95

## Set by the room before add_child: true only in standalone play.
var standalone_training: bool = false
var solved: bool = false

var _rewarded: bool = false
var _open: bool = false
var _panel: Control = null
var _station: Node2D = null
var _hidden_huds: Array = []


## Interactable station in front of the thematic prop: no collision
## of its own (the prop keeps its), a glowing marker the player
## stands on and presses E. The controller owns the puzzle; the
## wiring/level only shows `message`, which stays empty here.
class Station extends Node2D:
	signal interacted(station: Node2D)

	var interact_label: String = ""
	var message: String = ""
	var use_count: int = 0
	var _highlighted: bool = false

	func _ready() -> void:
		add_to_group("interactable")
		set_meta("fullscreen_puzzle_station", true)

	func interact() -> void:
		use_count += 1
		interacted.emit(self)

	func set_highlighted(highlighted: bool) -> void:
		_highlighted = highlighted
		queue_redraw()

	func _draw() -> void:
		var col := Color(1.0, 0.78, 0.25) if _highlighted else Color(0.35, 0.85, 0.95, 0.85)
		var r := 13.0 if _highlighted else 10.0
		draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.22))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, col, 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0)]), col)


func _ready() -> void:
	add_to_group("fullscreen_puzzle")
	set_meta("room_key", ROOM_KEY)
	_station = Station.new()
	_station.name = "PuzzleStation"
	_station.position = STATION_IMAGE_POS * MAP_SCALE
	_station.set("interact_label", STATION_LABEL)
	add_child(_station)
	_station.interacted.connect(_on_station_interacted)
	_build_panel()


func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PuzzlePanelLayer"
	layer.layer = PANEL_LAYER
	add_child(layer)
	_panel = PuzzlePanel.new()
	_panel.name = "PuzzlePanel"
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	layer.add_child(_panel)
	_panel.solved.connect(_on_panel_solved)
	_panel.failed.connect(_on_panel_failed)
	_panel.closed.connect(_on_panel_closed)


func station() -> Node2D:
	return _station


func panel() -> Control:
	return _panel


func is_open() -> bool:
	return _open


func is_locked() -> bool:
	return _panel != null and bool(_panel.get("locked"))


func panel_rect() -> Rect2:
	return _panel.panel_rect() if _panel != null else Rect2()


func _inventory() -> Node:
	return get_node_or_null("/root/Inventory")


func _has_required() -> bool:
	if REQUIRED_ITEM == "":
		return true
	var inv := _inventory()
	return inv != null and bool(inv.call("has", REQUIRED_ITEM))


## Open the fullscreen front view. Without the required item (and
## not in standalone training) it is a locked page naming exactly
## what is missing and where it comes from.
func open_puzzle() -> void:
	if _open or _panel == null:
		return
	_open = true
	var has_req := _has_required()
	_panel.set("locked", not has_req and not standalone_training)
	_panel.set("training", standalone_training and REQUIRED_ITEM != "" and not has_req)
	_panel.set("already_solved", solved)
	_freeze_player(true)
	_hide_hud()
	var inv_panel: Node = get_node_or_null("/root/Inventory/InventoryPanel")
	if inv_panel != null and inv_panel.has_method("is_open") and bool(inv_panel.call("is_open")):
		inv_panel.call("close")
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("puzzle_panel_opened"):
		audio.puzzle_panel_opened()
	_play("console_beep")
	_panel.open_panel()


func close_puzzle() -> void:
	if _open and _panel != null:
		_panel.close_panel()


func _on_panel_solved() -> void:
	if not solved:
		solved = true
		if REWARD_ITEM != "" and not _rewarded:
			var inv := _inventory()
			if inv != null:
				inv.call("add", REWARD_ITEM, 1)
				_rewarded = true
		_play("fanfare")
		puzzle_solved.emit()


func _on_panel_failed() -> void:
	_play("error")


func _on_panel_closed() -> void:
	_open = false
	_restore_hud()
	_freeze_player(false)
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("puzzle_panel_closed"):
		audio.puzzle_panel_closed()
	puzzle_closed.emit()


func _freeze_player(frozen: bool) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if not frozen:
		# Another modal (destiny board) may still own the player.
		for modal in get_tree().get_nodes_in_group("modal_panel"):
			if modal != _panel and modal is CanvasItem and (modal as CanvasItem).visible:
				return
	if "input_frozen" in player:
		player.set("input_frozen", frozen)
	if frozen and player is CharacterBody2D:
		(player as CharacterBody2D).velocity = Vector2.ZERO


func _hide_hud() -> void:
	_hidden_huds.clear()
	for hud in get_tree().get_nodes_in_group("hud"):
		if hud is CanvasLayer and (hud as CanvasLayer).visible:
			(hud as CanvasLayer).visible = false
			_hidden_huds.append(hud)


func _restore_hud() -> void:
	for hud in _hidden_huds:
		if is_instance_valid(hud):
			(hud as CanvasLayer).visible = true
	_hidden_huds.clear()


func _play(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play"):
		audio.play(sound_name)



func _on_station_interacted(_station_node: Node2D) -> void:
	open_puzzle()


## The fullscreen front-facing panel: draws everything itself (no
## child Controls), keyboard only, Persian RTL text. The clue is on
## the same screen (no blind guessing); a wrong attempt is feedback
## plus the error sound, never a dead end.
class PuzzlePanel extends Control:
	signal solved
	signal failed
	signal closed

	const BG := Color(0.03, 0.05, 0.10, 1.0)
	const PANEL_BG := Color(0.07, 0.11, 0.20)
	const BORDER := Color(0.35, 0.85, 0.95)
	const ACCENT := Color(0.35, 0.85, 0.95)
	const RED := Color(0.88, 0.25, 0.28)
	const AMBER := Color(0.98, 0.72, 0.25)
	const GREEN := Color(0.30, 0.92, 0.55)
	const DIM := Color(0.62, 0.70, 0.82)
	const WHITE := Color(0.93, 0.97, 1.0)

	var locked: bool = false
	var training: bool = false
	var already_solved: bool = false
	var solved_now: bool = false
	var message: String = ""
	var sel: int = 0
	const DIRECTIONS: Array = ["شمال", "جنوب", "شرق", "غرب"]
	const TARGET: Array = ["آزمایشگاه", "بخش پزشکی", "مخابرات", "کابین خلبان"]
	const OPTIONS: Array = ["آزمایشگاه", "بخش پزشکی", "مخابرات", "کابین خلبان"]
	# Scrambled start: every sign shows a wrong room.
	var signs: Array = ["بخش پزشکی", "مخابرات", "کابین خلبان", "آزمایشگاه"]

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func panel_rect() -> Rect2:
		return Rect2(Vector2.ZERO, get_viewport_rect().size)

	func open_panel() -> void:
		add_to_group("modal_panel")  # Esc closes the puzzle, not pause
		message = ""
		if already_solved:
			solved_now = true
			_apply_solved_state()
		visible = true
		queue_redraw()

	func close_panel() -> void:
		if not visible:
			return
		visible = false
		closed.emit()

	func _font() -> Font:
		return get_theme_default_font()

	func _play(sound_name: String) -> void:
		var audio: Node = get_tree().get_first_node_in_group("audio")
		if audio != null and audio.has_method("play"):
			audio.play(sound_name)

	func _unhandled_key_input(event: InputEvent) -> void:
		if not visible:
			return
		if event is InputEventKey:
			var k := event as InputEventKey
			if k.echo or not k.pressed:
				return
			var code: Key = k.physical_keycode
			if code == KEY_NONE:
				code = k.keycode
			handle_key(code)

	## One key press; also the test hook (tests drive the real logic).
	func handle_key(code: Key) -> void:
		if not visible:
			return
		if code == KEY_ESCAPE:
			close_panel()
			return
		if locked:
			if code in [KEY_ENTER, KEY_KP_ENTER]:
				close_panel()
			return
		if solved_now:
			if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				close_panel()
			return
		match code:
			KEY_LEFT, KEY_A:
				_select(-1)
			KEY_RIGHT, KEY_D:
				_select(1)
			KEY_UP, KEY_W:
				_adjust(1)
			KEY_DOWN, KEY_S:
				_adjust(-1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm()
		queue_redraw()

	func _solve() -> void:
		solved_now = true
		message = "تابلوها درست شدند! سلول انرژی را از پشت کنسول برداشتی."
		solved.emit()
		queue_redraw()

	func _fail(text: String) -> void:
		message = text
		failed.emit()
		queue_redraw()

	# --- drawing helpers (640x360 design, fills the viewport) ---
	func _text(x: float, y: float, text: String, font_size: int, color: Color) -> void:
		draw_string(_font(), Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	## Right-aligned (Persian RTL): text ends at x.
	func _text_r(x: float, y: float, text: String, font_size: int, color: Color) -> void:
		var w := _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(_font(), Vector2(x - w, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	func _text_c(cx: float, y: float, text: String, font_size: int, color: Color) -> void:
		var w := _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(_font(), Vector2(cx - w / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	func _wrap(text: String, font_size: int, max_width: float) -> Array:
		var lines: Array = []
		var current := ""
		for word in text.split(" "):
			var trial: String = word if current == "" else current + " " + word
			if _font().get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_width:
				current = trial
			else:
				if current != "":
					lines.append(current)
				current = word
		if current != "":
			lines.append(current)
		return lines

	func _wrapped_r(x: float, y: float, text: String, font_size: int, color: Color, max_width: float = 584.0) -> void:
		var lines := _wrap(text, font_size, max_width)
		for i in lines.size():
			_text_r(x, y + i * (font_size + 6), str(lines[i]), font_size, color)

	func _box(rect: Rect2, fill: Color, border: Color, width: float = 2.0) -> void:
		draw_rect(rect, fill)
		draw_rect(rect, border, false, width)

	func _draw() -> void:
		var vp := get_viewport_rect().size
		# Opaque fullscreen: no world/HUD/backpack pixel shows.
		draw_rect(Rect2(Vector2.ZERO, vp), BG)
		draw_rect(Rect2(Vector2(2, 2), vp - Vector2(4, 4)), BORDER, false, 2.0)
		draw_rect(Rect2(Vector2(10, 10), vp - Vector2(20, 20)), Color(BORDER.r, BORDER.g, BORDER.b, 0.35), false, 1.0)
		_text_r(612, 42, "تابلوی جهت‌یابی راهرو — تابلوهای نیم‌سوخته", 24, WHITE)
		if locked:
			_draw_locked()
		else:
			_draw_puzzle()
		if training and not locked:
			_text_r(612, 322, "حالت تمرینی اجرای جدا: آیتم پیش‌نیاز فرض گرفته شده است.", 13, AMBER)
		var hint := "A/D: انتخاب تابلو — W/S: چرخاندن نام — Enter: تایید — Esc: بستن"
		if locked or solved_now:
			hint = "Enter/Esc: بستن"
		_text(28, 344, hint, 13, DIM)

	func _draw_locked() -> void:
		_box(Rect2(190, 84, 260, 118), PANEL_BG, RED, 3.0)
		# Padlock: shackle + body + keyhole.
		draw_arc(Vector2(320, 128), 26, PI, TAU, 24, RED, 6.0)
		draw_rect(Rect2(288, 128, 64, 52), RED)
		draw_circle(Vector2(320, 148), 8, BG)
		draw_rect(Rect2(316, 148, 8, 18), BG)
		_text_c(320, 232, "قفل است", 26, RED)
		_wrapped_r(612, 262, "«» کم است. ", 16, AMBER)


	func _apply_solved_state() -> void:
		signs = TARGET.duplicate()

	func _select(dir: int) -> void:
		sel = (sel + dir + 4) % 4
		_play("blip")

	func _adjust(dir: int) -> void:
		var cur: int = OPTIONS.find(str(signs[sel]))
		cur = (cur + dir + OPTIONS.size()) % OPTIONS.size()
		signs[sel] = OPTIONS[cur]
		message = ""
		_play("console_beep")

	func _confirm() -> void:
		var correct := 0
		for i in 4:
			if str(signs[i]) == str(TARGET[i]):
				correct += 1
		if correct == 4:
			_solve()
		else:
			_fail("هنوز %d تابلو اشتباه است؛ نقشهٔ بالای صفحه را دوباره بخوان." % (4 - correct))

	func _draw_puzzle() -> void:
		_wrapped_r(612, 70, "هدف: تابلوهای جهت‌یابی نیم‌سوخته‌اند و نام اتاق‌ها جابه‌جا شده. نقشهٔ سفینه: شمال آزمایشگاه، جنوب بخش پزشکی، شرق مخابرات، غرب کابین خلبان.", 15, DIM)
		# Signpost pole + four direction boards (front view).
		draw_rect(Rect2(314, 118, 12, 158), Color(0.45, 0.50, 0.58))
		draw_circle(Vector2(320, 112), 10, ACCENT)
		var arrows: Array = ["▲", "▼", "▶", "◀"]
		for i in 4:
			var x := 36.0 + i * 148.0
			var rect := Rect2(x, 140, 136, 104)
			var is_sel := sel == i and not solved_now
			var ok := str(signs[i]) == str(TARGET[i])
			_box(rect, PANEL_BG, ACCENT if is_sel else DIM, 3.0 if is_sel else 1.0)
			_text_c(x + 68, 172, "%s %s" % [str(arrows[i]), str(DIRECTIONS[i])], 17, ACCENT if is_sel else DIM)
			_text_c(x + 68, 208, str(signs[i]), 17, GREEN if (solved_now and ok) else WHITE)
			if is_sel:
				_text_c(x + 68, 234, "W/S بچرخان", 12, AMBER)
		if message != "":
			_wrapped_r(612, 292, message, 15, GREEN if solved_now else AMBER)
