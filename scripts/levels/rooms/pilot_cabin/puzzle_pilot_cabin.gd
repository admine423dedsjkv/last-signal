extends Node2D
## Last Signal — pilot_cabin fullscreen puzzle (director instruction,
## Telegram 1694; design docs/team/06-puzzle-designer.md section 7).
##
## Pilot's personal locker, front view: enter the four-symbol
## sequence from the pilot's note (shown on the locker door). The
## flight console is the thematic prop; the station stands south of
## it so it never overlaps the console row's collision.
##
## Room separation: this file is pilot_cabin's OWN copy — it references no
## other room and no shared puzzle code (only the Inventory autoload,
## the "hud"/"audio"/"player" groups and assets/). Built
## UNCONDITIONALLY as a room child in pilot_cabin.gd _ready, so the
## assembled level_01 flatten step reparents it exactly once and
## standalone play uses the same node (dual sync).
##
## Fullscreen rule: the panel fills the whole 640x360 viewport with
## an opaque background on CanvasLayer 95 (above the HUD and the
## inventory panel at 90), the HUD is hidden while it is open, the
## player is frozen, Esc closes only the puzzle (modal_panel group)
## and progress survives closing. Item chain: requires keycard (laboratory vault); reward
## antenna_code for the communications frequency.
## Standalone training mode: the required item is assumed (note on
## the panel) so the room alone stays playable; the assembled game
## enforces the chain with a fullscreen locked page.

signal puzzle_solved
signal puzzle_closed

const ROOM_KEY := "pilot_cabin"
const TITLE := "کمد شخصی خلبان — قفل نمادی"
const REQUIRED_ITEM := "keycard"
const REQUIRED_NAME_FA := "کارت دسترسی هسته"
const REQUIRED_WHERE_FA := "قفل کمد فقط با کارت دسترسی باز می‌شود؛ کارت در گاوصندوق نمونه‌های آزمایشگاه است."
const REWARD_ITEM := "antenna_code"
const REWARD_NAME_FA := "کد آنتن"
const STATION_LABEL := "باز کردن کمد شخصی خلبان"
const STATION_IMAGE_POS := Vector2(182, 312)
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

	const BG := Color(0.04, 0.05, 0.09, 1.0)
	const PANEL_BG := Color(0.09, 0.12, 0.20)
	const BORDER := Color(0.55, 0.75, 1.0)
	const ACCENT := Color(0.55, 0.75, 1.0)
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
	const SYMBOLS: Array = ["ستاره", "موج", "ماه", "خورشید"]
	const TARGET: Array = ["ستاره", "موج", "ماه", "ستاره"]
	var entered: Array = []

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
			KEY_BACKSPACE:
				if not entered.is_empty():
					entered.pop_back()
					message = ""
					_play("blip")
		queue_redraw()

	func _solve() -> void:
		solved_now = true
		message = "کمد باز شد! کد آنتن را از دفترچهٔ خلبان برداشتی."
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
		_text_r(612, 42, "کمد شخصی خلبان — قفل نمادی", 24, WHITE)
		if locked:
			_draw_locked()
		else:
			_draw_puzzle()
		if training and not locked:
			_text_r(612, 322, "حالت تمرینی اجرای جدا: آیتم پیش‌نیاز فرض گرفته شده است.", 13, AMBER)
		var hint := "A/D: انتخاب نماد — Enter: وارد کردن — Backspace: پاک کردن — Esc: بستن"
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
		_wrapped_r(612, 262, "«کارت دسترسی هسته» کم است. قفل کمد فقط با کارت دسترسی باز می‌شود؛ کارت در گاوصندوق نمونه‌های آزمایشگاه است.", 16, AMBER)


	func _apply_solved_state() -> void:
		entered = TARGET.duplicate()

	func _select(dir: int) -> void:
		sel = (sel + dir + 4) % 4
		_play("blip")

	func _adjust(dir: int) -> void:
		_select(dir)

	func _confirm() -> void:
		entered.append(str(SYMBOLS[sel]))
		_play("console_beep")
		if entered.size() < 4:
			message = ""
			return
		if entered == TARGET:
			_solve()
		else:
			entered.clear()
			_fail("قفل رد کرد؛ ترتیب نمادها اشتباه بود. یادداشت خلبان را دوباره بخوان.")

	func _draw_symbol(kind: String, c: Vector2, r: float, col: Color) -> void:
		match kind:
			"ستاره":
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2.0 + i * TAU / 10.0
					var rad := r if i % 2 == 0 else r * 0.45
					pts.append(c + Vector2(cos(a), sin(a)) * rad)
				draw_colored_polygon(pts, col)
			"موج":
				var pts2 := PackedVector2Array()
				for i in 25:
					var t := float(i) / 24.0
					pts2.append(c + Vector2((t - 0.5) * 2.0 * r, sin(t * TAU * 1.5) * r * 0.45))
				draw_polyline(pts2, col, 3.0)
			"ماه":
				draw_circle(c, r * 0.85, col)
				draw_circle(c + Vector2(r * 0.45, -r * 0.25), r * 0.72, PANEL_BG)
			"خورشید":
				draw_circle(c, r * 0.5, col)
				for i in 8:
					var a2 := i * TAU / 8.0
					draw_line(c + Vector2(cos(a2), sin(a2)) * r * 0.65, c + Vector2(cos(a2), sin(a2)) * r, col, 3.0)

	func _draw_puzzle() -> void:
		# Locker door (front view) with vents and the pilot's note.
		_box(Rect2(120, 58, 400, 166), PANEL_BG, BORDER, 2.0)
		for i in 3:
			draw_rect(Rect2(150, 76 + i * 12, 90, 5), DIM)
			draw_rect(Rect2(400, 76 + i * 12, 90, 5), DIM)
		_wrapped_r(500, 132, "یادداشت خلبان: «رمز کمد همان مسیر همیشگی است: ستاره، موج، ماه، ستاره.»", 15, AMBER, 360.0)
		# Entered-code slots.
		for i in 4:
			var x := 196.0 + i * 66.0
			_box(Rect2(x, 160, 54, 54), BG, ACCENT if i == entered.size() and not solved_now else DIM, 2.0)
			if i < entered.size():
				_draw_symbol(str(entered[i]), Vector2(x + 27, 187), 17.0, GREEN if solved_now else WHITE)
			else:
				_text_c(x + 27, 195, "؟", 20, DIM)
		# Symbol buttons.
		for i in 4:
			var x2 := 96.0 + i * 118.0
			var is_sel := sel == i and not solved_now
			_box(Rect2(x2, 232, 102, 62), PANEL_BG, ACCENT if is_sel else DIM, 3.0 if is_sel else 1.0)
			_draw_symbol(str(SYMBOLS[i]), Vector2(x2 + 51, 256), 15.0, ACCENT if is_sel else WHITE)
			_text_c(x2 + 51, 288, str(SYMBOLS[i]), 14, ACCENT if is_sel else DIM)
		if message != "":
			_wrapped_r(612, 318, message, 15, GREEN if solved_now else AMBER)
