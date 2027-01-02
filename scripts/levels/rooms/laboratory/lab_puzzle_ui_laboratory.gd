extends Control
## Room-local copy of scripts/ui/lab_puzzle_ui.gd (no class_name).
## Panel logic verbatim; LabPuzzles -> room-local Puzzles preload.

const Puzzles := preload("res://scripts/levels/rooms/laboratory/lab_puzzles_laboratory.gd")
## ORION lab puzzles 1-3 — first-person close-up puzzle panels.
##
## Same pattern as MedbayPuzzleUI (full-screen Overlay UI, keyboard-
## only, state in a Dictionary owned by the caller, pure-logic checks
## in LabPuzzles). One Control, three modes; the board state lives in
## a Dictionary owned by the mission controller (reference type, so
## edits land there). The panel draws everything itself (no child
## Controls); mouse input is ignored on purpose. Colours come from
## the doc's 12-colour palette (Puzzles.PALETTE); violet/green/
## red are used only for light and clues.
##
## Modes:
## - "optics": the 6x4 beam grid. A/D selects a mirror (A/B/C),
##   Enter/Space toggles it. The beam (Line2D-style polyline) is
##   drawn from Puzzles.trace_path; filters colour the beam after
##   each pass. Solved when the beam reaches the sensor as V->G->R.
##   First near-miss (beam passes V,G then dies): the AI event fires
##   once — lights cut (dim), mirror A is scrambled, AI speaks.
## - "tracker": the chip tracker. A/D selects a chip (V/G/R/X),
##   Enter places it. The selected chip's log is shown with a
##   typewriter effect. Gray chip = glitch (rejected); wrong order =
##   noise (slots cleared); right order = the full rhythm plays
##   (the mission drives the beeps + wristband pulse).
## - "touchpad": the vault heartbeat pad. NO guide is shown (the doc:
##   "هیچ راهنمایی روی آن نیست"). Hold Space/Enter and release:
##   the press duration is classified S (<0.25s) / M (<0.6s) / L.
##   Six taps matching S,S,S,L,M,M open the vault.
## Esc closes any panel.

signal solved(mode: String)
signal failed(mode: String, reason: String)
signal closed(mode: String)

const BG := Color(0.02, 0.03, 0.06, 1.0)  # opaque: fullscreen, nothing shows through
const PANEL_BG := Color(0.05, 0.08, 0.15)
const BORDER := Color(0.24, 0.78, 0.88)
const RED := Color(0.84, 0.16, 0.22)
const AMBER := Color(0.96, 0.65, 0.16)
const GREEN := Color(0.22, 0.85, 0.54)
const DIM := Color(0.55, 0.62, 0.72)

const PANEL_SIZE := Vector2(560, 330)
## Side-column width in the optics panel: the sensor readout starts at
## sx = panel.x + 356, so only 560 - 356 - 20 = 184 px remain before
## the panel's right edge. Measured with the real default font at
## size 14 (2026-12-01 review): the waiting text is 220 px and the
## solved text 289 px — drawn on one line they overflowed the panel
## border by 16 / 105 px. They must wrap at this width, not at the
## full-panel width _draw_wrapped used to assume.
const SENSOR_COL_WIDTH := 184.0
const GRID_CELL := 52.0
const GRID_ORIGIN := Vector2(20, 52)

var mode := ""
var state: Dictionary = {}
var _sel := 0
var _done := false
var _typed := 0
var _type_timer := 0.0
var _holding := false
var _press_t0 := 0.0


## Fullscreen front-facing view (director instruction, Telegram
## 1694): the panel fills the WHOLE viewport (640x360) with an
## opaque background on CanvasLayer 95 (above HUD and the inventory
## panel at 90), so it never overlaps any other frame. PANEL_SIZE
## stays the 560x330 content design size; the content is scaled up
## and centred to fill the screen in _draw().
func panel_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_viewport_rect().size)


func is_fullscreen() -> bool:
	return panel_rect().size == get_viewport_rect().size


var _hidden_huds: Array = []


## Hide the HUD while the puzzle owns the screen; restored on close.
func _hide_hud() -> void:
	_hidden_huds.clear()
	for hud in get_tree().get_nodes_in_group("hud"):
		if hud is CanvasLayer and (hud as CanvasLayer).visible:
			(hud as CanvasLayer).visible = false
			_hidden_huds.append(hud)
	# The backpack must not overlap the puzzle either.
	var inv_panel: Node = get_node_or_null("/root/Inventory/InventoryPanel")
	if inv_panel != null and inv_panel.has_method("is_open") and bool(inv_panel.call("is_open")):
		inv_panel.call("close")


func _restore_hud() -> void:
	for hud in _hidden_huds:
		if is_instance_valid(hud):
			(hud as CanvasLayer).visible = true
	_hidden_huds.clear()


func _play(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play"):
		audio.play(sound_name)


func open(p_mode: String, p_state: Dictionary) -> void:
	mode = p_mode
	state = p_state
	_sel = 0
	_done = false
	_typed = 0
	_type_timer = 0.0
	_holding = false
	# Fresh open, fresh message: a fail hint left over from the
	# previous visit is stale (same rule as MedbayPuzzleUI).
	if p_mode == "optics":
		p_state["message"] = ""
		# Fresh open, lights back on: the AI's one-time cut lasts
		# only for the session it fired in.
		p_state["dim"] = false
	elif p_mode == "tracker":
		p_state["message"] = ""
		p_state["log_chip"] = "V"
	elif p_mode == "touchpad":
		p_state["message"] = ""
		p_state["got"] = []
	add_to_group("modal_panel")  # Esc closes the panel, not pause
	_hide_hud()
	visible = true
	mouse_filter = MOUSE_FILTER_IGNORE
	queue_redraw()


func close() -> void:
	visible = false
	_restore_hud()
	closed.emit(mode)
	mode = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		queue_redraw()


func _process(delta: float) -> void:
	# Typewriter effect for the selected chip log (tracker mode).
	if mode != "tracker" or not visible:
		return
	var chip: String = str(state.get("log_chip", ""))
	var log: Dictionary = Puzzles.CHIP_LOGS.get(chip, {})
	var text: String = str(log.get("text", ""))
	if _typed < text.length():
		_type_timer += delta
		var step := 0.03
		while _type_timer >= step and _typed < text.length():
			_type_timer -= step
			_typed += 1
		queue_redraw()


func _font() -> Font:
	return get_theme_default_font()


func _wrap_text(f: Font, text: String, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for word in text.split(" "):
		var trial: String = word if current == "" else current + " " + word
		if f.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_width:
			current = trial
		else:
			if current != "":
				lines.append(current)
			current = word
	if current != "":
		lines.append(current)
	return lines


func _draw_wrapped(f: Font, text: String, x: float, y: float, font_size: int, color: Color, p_max_width: float = -1.0) -> void:
	var max_w := PANEL_SIZE.x - 40.0 if p_max_width <= 0.0 else p_max_width
	var lines := _wrap_text(f, text, font_size, max_w)
	var step := 18.0 if font_size >= 15 else 16.0
	var y0 := y - step * float(lines.size() - 1)
	for i in lines.size():
		draw_string(f, Vector2(x, y0 + i * step), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _pal(key: String) -> Color:
	return Puzzles.PALETTE.get(key, Color.WHITE)


func _control_count() -> int:
	if mode == "optics":
		return 3  # mirrors A, B, C
	if mode == "tracker":
		return 4  # chips V, G, R, X
	return 0


func _draw() -> void:
	if mode == "":
		return
	var f := _font()
	var vp := get_viewport_rect().size
	# Opaque fullscreen background + frame at the screen edge: no
	# world, HUD or backpack pixel shows around the puzzle.
	draw_rect(Rect2(Vector2.ZERO, vp), BG)
	draw_rect(Rect2(Vector2(2, 2), vp - Vector2(4, 4)), BORDER, false, 2.0)
	# Content (560x330 design) scaled to fill the height, centred.
	var cs := minf(vp.x / PANEL_SIZE.x, vp.y / PANEL_SIZE.y)
	var coff := Vector2((vp.x - PANEL_SIZE.x * cs) / 2.0, (vp.y - PANEL_SIZE.y * cs) / 2.0)
	draw_set_transform(coff, 0.0, Vector2(cs, cs))
	var pr := Rect2(Vector2.ZERO, PANEL_SIZE)
	draw_rect(pr, PANEL_BG)
	var titles := {
		"optics": "میز اپتیک — بازسازی نور",
		"tracker": "دستگاه ردیاب — سه پرونده، یک ضربان",
		"touchpad": "گاوصندوق نمونه‌ها — صفحه‌ی ضربان",
		"locked": "میز اپتیک — برق ندارد",
	}
	draw_string(f, pr.position + Vector2(20, 30), titles.get(mode, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.95, 1))
	if mode == "optics":
		_draw_optics(f, pr)
	elif mode == "tracker":
		_draw_tracker(f, pr)
	elif mode == "touchpad":
		_draw_touchpad(f, pr)
	elif mode == "locked":
		_draw_locked(f, pr)
	var hint := "A/D: انتخاب — Enter: تایید — Esc: بستن"
	if mode == "touchpad":
		hint = "Space/Enter را نگه دار و رها کن — Esc: بستن"
	elif mode == "locked":
		hint = "Esc: بستن"
	draw_string(f, pr.position + Vector2(20, pr.size.y - 12), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _grid_pos(cell: Vector2i, pr: Rect2) -> Vector2:
	return pr.position + GRID_ORIGIN + Vector2((cell.x + 0.5) * GRID_CELL, (cell.y + 0.5) * GRID_CELL)


func _draw_optics(f: Font, pr: Rect2) -> void:
	var mirrors: Dictionary = state.get("mirrors", {})
	var go := pr.position + GRID_ORIGIN
	# Grid.
	for gy in Puzzles.SIZE.y:
		for gx in Puzzles.SIZE.x:
			var r := Rect2(go + Vector2(gx * GRID_CELL, gy * GRID_CELL), Vector2(GRID_CELL, GRID_CELL))
			draw_rect(r, _pal("metal_dark"))
			draw_rect(r, _pal("metal_light"), false, 1.0)
	# Filters (coloured squares + letter).
	for cell in Puzzles.FILTERS.keys():
		var c: Vector2i = cell
		var letter: String = str(Puzzles.FILTERS[c])
		var ctr := _grid_pos(c, pr)
		var r := Rect2(ctr - Vector2(20, 20), Vector2(40, 40))
		draw_rect(r, Puzzles.colour_of(letter))
		draw_rect(r, _pal("cold_white"), false, 2.0)
		draw_string(f, ctr + Vector2(-5, 6), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, _pal("black"))
	# Emitter (start cell) and sensor.
	var start_ctr := _grid_pos(Vector2i(0, 1), pr)
	draw_circle(start_ctr, 14, _pal("orange"))
	draw_string(f, start_ctr + Vector2(-5, 6), "◉", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _pal("black"))
	var sens_ctr := _grid_pos(Puzzles.SENSOR, pr)
	var solved_now: bool = bool(state.get("solved", false))
	draw_rect(Rect2(sens_ctr - Vector2(20, 20), Vector2(40, 40)), _pal("green") if solved_now else _pal("gray_fake"))
	draw_rect(Rect2(sens_ctr - Vector2(20, 20), Vector2(40, 40)), _pal("cold_white"), false, 2.0)
	# Mirrors (diagonal line per orientation).
	for i in Puzzles.MIRROR_CELLS.size():
		var cell: Vector2i = Puzzles.MIRROR_CELLS[i]
		var ctr := _grid_pos(cell, pr)
		var m: String = str(mirrors.get(cell, "/"))
		var sel := _sel == i
		var col := _pal("cyan") if sel else _pal("cold_white")
		if m == "\\":
			draw_line(ctr + Vector2(-18, -18), ctr + Vector2(18, 18), col, 4.0)
		else:
			draw_line(ctr + Vector2(-18, 18), ctr + Vector2(18, -18), col, 4.0)
		draw_string(f, ctr + Vector2(-22, -22), Puzzles.MIRROR_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
	# Beam (polyline through the traced path; colour follows the
	# last filter passed).
	var path: Array = Puzzles.trace_path(mirrors)
	var beam_col := _pal("cold_white")
	for i in range(1, path.size()):
		var cell: Vector2i = path[i]
		if Puzzles.FILTERS.has(cell):
			beam_col = Puzzles.colour_of(str(Puzzles.FILTERS[cell]))
		draw_line(_grid_pos(path[i - 1], pr), _grid_pos(cell, pr), beam_col, 3.0)
	# Side readout: sensor text + seen colours + mirror states.
	var sx := pr.position.x + 356.0
	draw_string(f, Vector2(sx, pr.position.y + 62), "حسگر:", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	# Sensor text wraps at the side-column width (SENSOR_COL_WIDTH),
	# not the full panel width: at 14 px it is 220 px waiting / 289 px
	# solved, wider than the 184 px column. Drawn at y + 100 so the
	# wrapped second line (lines at 84/100) clears the "حسگر:" label
	# at y + 62 and the "seen colours" label at y + 132.
	_draw_wrapped(f, Puzzles.SENSOR_TEXT if not solved_now else "سیگنال بازسازی شد: بنفش ← سبز ← قرمز", sx, pr.position.y + 100, 14, _pal("green") if solved_now else _pal("yellow"), SENSOR_COL_WIDTH)
	var seen: Array = Puzzles.trace(mirrors)
	var sy := pr.position.y + 132.0
	draw_string(f, Vector2(sx, sy), "رنگ‌های دیده‌شده:", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
	for i in seen.size():
		var dot := Vector2(sx + 14.0 + i * 28.0, sy + 22.0)
		draw_circle(dot, 9, Puzzles.colour_of(str(seen[i])))
	if seen.is_empty():
		draw_string(f, Vector2(sx, sy + 30), "— پرتو به جایی نرسید", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	var my := pr.position.y + 196.0
	draw_string(f, Vector2(sx, my), "آینه‌ها (A/D + Enter):", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
	for i in Puzzles.MIRROR_CELLS.size():
		var cell2: Vector2i = Puzzles.MIRROR_CELLS[i]
		var m2: String = str(mirrors.get(cell2, "/"))
		draw_string(f, Vector2(sx, my + 22.0 + i * 20.0), "%s: %s" % [Puzzles.MIRROR_NAMES[i], m2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _pal("cyan") if _sel == i else Color.WHITE)
	# AI event: lights cut.
	if bool(state.get("dim", false)):
		draw_rect(Rect2(go, Vector2(Puzzles.SIZE.x * GRID_CELL, Puzzles.SIZE.y * GRID_CELL)), Color(0, 0, 0, 0.55))
		draw_string(f, go + Vector2(60, 110), "چراغ قطع شد!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, _pal("orange"))
	if str(state.get("message", "")) != "":
		_draw_wrapped(f, str(state.get("message", "")), pr.position.x + 20.0, pr.position.y + 296.0, 13, AMBER)


func _draw_tracker(f: Font, pr: Rect2) -> void:
	var slots: Array = state.get("slots", [])
	# Slots (3).
	draw_string(f, pr.position + Vector2(20, 56), "اسلات‌های ردیاب:", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	for i in 3:
		var r := Rect2(pr.position + Vector2(20 + i * 70, 66), Vector2(60, 40))
		draw_rect(r, _pal("metal_dark"))
		draw_rect(r, _pal("metal_light"), false, 1.0)
		if i < slots.size():
			var letter: String = str(slots[i])
			draw_rect(r, Puzzles.colour_of(letter))
			draw_string(f, r.position + Vector2(22, 28), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, _pal("black"))
	# Chip buttons (4).
	var names := {"V": "بنفش", "G": "سبز", "R": "قرمز", "X": "خاکستری"}
	var ids: Array[String] = ["V", "G", "R", "X"]
	for i in ids.size():
		var cid: String = ids[i]
		var r2 := Rect2(pr.position + Vector2(20 + i * 130, 126), Vector2(120, 44))
		draw_rect(r2, Puzzles.colour_of(cid))
		draw_rect(r2, _pal("cyan") if _sel == i else _pal("cold_white"), false, 3.0 if _sel == i else 1.0)
		draw_string(f, r2.position + Vector2(10, 28), "%s %s" % [cid, str(names[cid])], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, _pal("black"))
	# Selected chip's log (typewriter) + its rhythm pattern.
	var chip: String = str(state.get("log_chip", "V"))
	var log: Dictionary = Puzzles.CHIP_LOGS.get(chip, {})
	draw_string(f, pr.position + Vector2(20, 196), str(log.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Puzzles.colour_of(chip))
	var full: String = str(log.get("text", ""))
	var shown: String = full.substr(0, _typed)
	_draw_wrapped(f, shown, pr.position.x + 20.0, pr.position.y + 234.0, 14, Color.WHITE)
	draw_string(f, pr.position + Vector2(20, 272), "الگوی صوتی: %s" % str(log.get("beats", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _pal("cyan"))
	if str(state.get("message", "")) != "":
		_draw_wrapped(f, str(state.get("message", "")), pr.position.x + 20.0, pr.position.y + 296.0, 13, AMBER)


func _draw_touchpad(f: Font, pr: Rect2) -> void:
	var got: Array = state.get("got", [])
	# The pad (no guide anywhere: the player must know the rhythm
	# from puzzle 2).
	var pad := Rect2(pr.position + Vector2(180, 66), Vector2(200, 130))
	draw_rect(pad, _pal("cyan") if _holding else _pal("metal_dark"))
	draw_rect(pad, _pal("cold_white"), false, 3.0)
	draw_string(f, pad.position + Vector2(52, 72), "ضربان" if not _holding else "•••", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, _pal("black") if _holding else _pal("cyan"))
	# Tapped pattern so far (S/M/L letters, coloured by class).
	draw_string(f, pr.position + Vector2(20, 232), "ضربه‌های زده‌شده:", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	var x := pr.position.x + 20.0
	for t in got:
		var letter: String = str(t)
		var col := _pal("green") if letter == "S" else (_pal("yellow") if letter == "M" else _pal("red"))
		draw_string(f, Vector2(x, 272), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
		x += 28.0
	if got.is_empty():
		draw_string(f, Vector2(x, 272), "—", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, DIM)
	if str(state.get("message", "")) != "":
		_draw_wrapped(f, str(state.get("message", "")), pr.position.x + 20.0, pr.position.y + 296.0, 13, AMBER)


## Item-chain gate (Telegram 1694): without the power fuse the
## optics table is a fullscreen locked page naming exactly what is
## missing and where it comes from — never a blind dead end.
func _draw_locked(f: Font, pr: Rect2) -> void:
	draw_rect(Rect2(pr.position + Vector2(150, 70), Vector2(260, 120)), _pal("metal_dark"))
	draw_rect(Rect2(pr.position + Vector2(150, 70), Vector2(260, 120)), RED, false, 3.0)
	draw_string(f, pr.position + Vector2(215, 140), "قفل است", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, RED)
	_draw_wrapped(f, str(state.get("message", "")), pr.position.x + 20.0, pr.position.y + 240.0, 16, AMBER)
	draw_string(f, pr.position + Vector2(20, 272), "فیوز قدرت را از تابلوی برق نیروگاه بیاور.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)


func _unhandled_key_input(event: InputEvent) -> void:
	if mode == "" or not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.echo:
			return
		var code: Key = k.physical_keycode
		if code == KEY_NONE:
			code = k.keycode
		if mode == "locked":
			if k.pressed and code in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
				close()
			return
		if mode == "touchpad":
			match code:
				KEY_ESCAPE:
					if k.pressed:
						close()
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					if k.pressed:
						_holding = true
						_press_t0 = Time.get_ticks_msec() / 1000.0
						queue_redraw()
					else:
						_release_pad()
			return
		if not k.pressed:
			return
		match code:
			KEY_ESCAPE:
				close()
			KEY_LEFT, KEY_A:
				_play("blip")
				_sel = (_sel - 1 + _control_count()) % maxi(1, _control_count())
				_on_select_changed()
				queue_redraw()
			KEY_RIGHT, KEY_D:
				_play("blip")
				_sel = (_sel + 1) % maxi(1, _control_count())
				_on_select_changed()
				queue_redraw()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate(_sel)
				queue_redraw()


func _on_select_changed() -> void:
	if mode == "tracker":
		var ids: Array[String] = ["V", "G", "R", "X"]
		state["log_chip"] = ids[_sel]
		_typed = 0
		_type_timer = 0.0


func _release_pad() -> void:
	if not _holding:
		return
	_holding = false
	if _done:
		queue_redraw()
		return
	var d := Time.get_ticks_msec() / 1000.0 - _press_t0
	var cls := Puzzles.classify_press(d)
	var got: Array = state.get("got", [])
	got.append(cls)
	if got.size() == Puzzles.TARGET.size():
		if Puzzles.rhythm_matches(got):
			_done = true
			state["message"] = Puzzles.VAULT_TEXT
			solved.emit(mode)
		else:
			got.clear()
			state["message"] = "ریتم اشتباه است — دوباره بزن."
			failed.emit(mode, "wrong")
	queue_redraw()


func _activate(i: int) -> void:
	if _done:
		return
	if mode == "optics":
		var mirrors: Dictionary = state.get("mirrors", {})
		var cell: Vector2i = Puzzles.MIRROR_CELLS[i]
		Puzzles.toggle_mirror(mirrors, cell)
		if Puzzles.is_solved(mirrors):
			state["solved"] = true
			state["message"] = Puzzles.AI_LINES["p1_solved"]
			_done = true
			solved.emit(mode)
		elif Puzzles.is_near_miss(mirrors) and not bool(state.get("ai_event", false)):
			# AI event (once): lights cut + mirror A scrambled.
			state["ai_event"] = true
			state["dim"] = true
			Puzzles.toggle_mirror(mirrors, Puzzles.MIRROR_CELLS[0])
			state["message"] = Puzzles.AI_LINES["p1_near"]
			failed.emit(mode, "ai_event")
	elif mode == "tracker":
		var ids: Array[String] = ["V", "G", "R", "X"]
		var cid: String = ids[i]
		var slots: Array = state.get("slots", [])
		var res: Dictionary = Puzzles.chip_try(slots, cid)
		if str(res.get("reason", "")) == "glitch":
			state["message"] = Puzzles.AI_LINES["p2_gray"]
			failed.emit(mode, "glitch")
		elif str(res.get("reason", "")) == "wrong":
			state["message"] = "ریتم بی‌معنی است — نویز. ترتیب را از اول بچین."
			failed.emit(mode, "wrong")
		elif bool(res.get("solved", false)):
			state["message"] = "ریتم کامل: " + Puzzles.RHYTHM_GLYPHS
			_done = true
			solved.emit(mode)
