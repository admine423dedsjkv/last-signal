extends Control
## Last Signal — room-local copy of scripts/ui/destiny_board.gd
## for laboratory. Byte-identical to the canonical file except
## this header: same contract, same rendering, same API. No
## class_name anywhere — room code reaches this file only through
## a preload const (see lab_puzzles_mission_laboratory.gd).
## Last Signal — Destiny Board (generic, reusable).
##
## The board itself contains NO room-specific logic and NO room
## strings. It renders whatever a room's mission passes in through
## the data contract:
##
##   get_objectives() -> Array of {"id": String, "title": String,
##                                  "hint": String, "done": bool}
##
## The room's mission owns the board node and supplies the title +
## the objectives on open/refresh; the board only draws the list,
## ticks done items, and rebuilds on open/refresh. Any room adopts
## it with three steps (see scripts/ui/destiny_board_template.gd):
## 1. copy this script into the room's folder,
## 2. implement get_objectives() on the room's mission/data,
## 3. hook show-on-entry + the B reopen key in the mission.
##
## Style follows scripts/ui/medbay_puzzle_ui.gd (same palette, same
## 560x330 panel, same Esc handling): dim full-screen background,
## centered panel, one row per objective with a "✓" in GREEN when
## done and a "○" in DIM when not, the title at 15 px and the hint
## at 12 px in DIM on a second line, footer hint, and a "بستن"
## button (Esc closes too). The mission freezes the player while the
## board is open, exactly like a puzzle panel.

signal closed

const BG := Color(0.02, 0.03, 0.06, 0.92)
const PANEL_BG := Color(0.05, 0.08, 0.15)
const BORDER := Color(0.24, 0.78, 0.88)
const GREEN := Color(0.22, 0.85, 0.54)
const DIM := Color(0.55, 0.62, 0.72)
const TEXT := Color(0.9, 0.95, 1.0)

const PANEL_SIZE := Vector2(560, 330)
const FOOTER := "B: باز کردن دوباره — Esc: بستن"
## 8 two-line rows must fit the 640x360 viewport: first row at
## +56, step 32 (title 15 px, hint 12 px at +14), footer at -12.
const ROW_STEP := 32.0
const ROW_TOP := 56.0

var _title := ""
var _objectives: Array = []
var _close_button: Button


func _ready() -> void:
	add_to_group("modal_panel")  # Esc closes the panel, not pause
	_close_button = Button.new()
	_close_button.text = "بستن (Esc)"
	_close_button.pressed.connect(close)
	add_child(_close_button)


func panel_rect() -> Rect2:
	var v := get_viewport_rect().size
	var x := maxf(0.0, (v.x - PANEL_SIZE.x) / 2.0)
	var y := maxf(0.0, (v.y - PANEL_SIZE.y) / 2.0)
	return Rect2(x, y, PANEL_SIZE.x, PANEL_SIZE.y)


func open(board_title: String, objectives: Array) -> void:
	_title = board_title
	_objectives = objectives.duplicate()
	visible = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_place_close_button()
	queue_redraw()


## Rebuild the rows from fresh state. Only redraws while visible —
## the mission calls this on every state change, open or not.
func refresh(objectives: Array) -> void:
	_objectives = objectives.duplicate()
	if visible:
		queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func board_title() -> String:
	return _title


func objectives() -> Array:
	return _objectives.duplicate()


func _place_close_button() -> void:
	if _close_button == null:
		return
	var pr := panel_rect()
	_close_button.position = pr.position + Vector2(pr.size.x - 120.0, pr.size.y - 44.0)
	_close_button.size = Vector2(100.0, 28.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		_place_close_button()
		queue_redraw()
	if what == NOTIFICATION_RESIZED and visible:
		_place_close_button()
		queue_redraw()


func _font() -> Font:
	return get_theme_default_font()


func _draw() -> void:
	if not visible:
		return
	var f := _font()
	var pr := panel_rect()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(pr, PANEL_BG)
	draw_rect(pr, BORDER, false, 2.0)
	draw_string(f, pr.position + Vector2(20, 30), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
	var y := ROW_TOP
	for row in _objectives:
		var r := row as Dictionary
		var done := bool(r.get("done", false))
		var title := str(r.get("title", ""))
		var hint := str(r.get("hint", ""))
		var mark := "✓" if done else "○"
		var color := GREEN if done else DIM
		draw_string(f, pr.position + Vector2(20, y), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
		draw_string(f, pr.position + Vector2(52, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT if done else DIM)
		if hint != "":
			draw_string(f, pr.position + Vector2(52, y + 14), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		y += ROW_STEP
	draw_string(f, pr.position + Vector2(20, pr.size.y - 12), FOOTER, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		# Same as the puzzle panels (medbay_puzzle_ui.gd): read the
		# physical keycode — test helpers and real keyboards set
		# physical_keycode, and keycode alone is KEY_NONE there.
		var code: Key = k.physical_keycode
		if code == KEY_NONE:
			code = k.keycode
		match code:
			KEY_ESCAPE:
				close()
