## Last Signal — room-local copy for medical_wing (rooms-sync, 2026-12-01).
## No class_name here: the canonical file declares it, and a second
## declaration would break the whole project. Room code reaches this
## file only through a preload const.
extends Control

const Puzzles := preload("res://scripts/levels/rooms/medical_wing/medbay_puzzles_medical_wing.gd")
## NEW GAME, missions 1-2 — first-person close-up puzzle panels.
##
## Pattern: K-17's puzzle_ui.gd (full-screen Overlay UI, keyboard-only,
## state in a Dictionary owned by the caller, pure-logic checks in
## MedbayPuzzles). One Control, two modes; the board state lives in a
## Dictionary owned by the mission controller (reference type, so edits
## land there). The panel draws everything itself (no child Controls);
## mouse input is ignored on purpose.
##
## Modes:
## - "prescription": the medicine cabinet. 3 slots (compound + dose
##   each) + a MIX button. A/D moves the selection, W/S adjusts the
##   selected control (compound cycles, dose +-50 mg), Enter mixes
##   (or takes the medicine once made), Esc closes.
## - "valve": a pressure valve. Shows the gauge, the recorded
##   pressures and an OPEN button. Enter opens (the controller checks
##   the order), Esc closes.
##
## The viewport is 640x360 (stretch canvas_items), so the panel is
## 560x330 centred — K-17's 600x468 panel would not fit here.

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
const COMPOUND_OPTIONS: Array = ["", "analgesic", "antiinflam", "neurostab"]

var mode := ""
var state: Dictionary = {}
var _sel := 0
var _done := false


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
	# Fresh open, fresh message: a fail hint / valve error left over
	# from the previous visit is stale and must not already be
	# showing when the panel reopens (Esc out, then back in).
	if p_mode == "prescription":
		p_state["fail_hint"] = ""
	elif p_mode == "valve":
		p_state["error"] = ""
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


func _font() -> Font:
	return get_theme_default_font()


## Word-wrap text to fit max_width px at font_size (splits on spaces;
## Persian words contain no spaces, so no word is ever split). A
## single over-long word is returned as its own line regardless.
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


## Draw text that may wrap, at absolute position (x, y baseline).
## When it wraps to N lines the block starts higher (one step/line)
## so the last line still clears the hint bar at the panel bottom.
## NOTE on size: between the button (bottom 274) and the hint bar
## (top ~304) there are only 30 px — two 15 px lines (ascent 17 +
## descent 5 each) provably do not fit there, so the result lines
## are drawn at 13 px, where the real messages fit on one line
## (the valve error is 506 px at 13 px vs a 520 px interior).
func _draw_wrapped(f: Font, text: String, x: float, y: float, font_size: int, color: Color) -> void:
	var lines := _wrap_text(f, text, font_size, PANEL_SIZE.x - 40.0)
	var step := 18.0 if font_size >= 15 else 16.0
	var y0 := y - step * float(lines.size() - 1)
	for i in lines.size():
		draw_string(f, Vector2(x, y0 + i * step), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _compound_name(cid: String) -> String:
	for c in Puzzles.COMPOUNDS:
		if str(c["id"]) == cid:
			return str(c["name"])
	return "—"


func _control_count() -> int:
	if mode == "prescription":
		return 7  # 3 slots x (compound, dose) + MIX
	if mode == "valve":
		return 1  # OPEN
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
		"prescription": "کابینت دارو — نسخه‌ی نیمه‌پاک",
		"valve": "شیر فشار — %s" % str(Puzzles.VALVES.get(state.get("valve", ""), {}).get("room", "")),
	}
	draw_string(f, pr.position + Vector2(20, 30), titles.get(mode, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.95, 1))
	if mode == "prescription":
		_draw_prescription(f, pr)
	elif mode == "valve":
		_draw_valve(f, pr)
	var hint := "A/D: انتخاب — W/S: تنظیم — Enter: تایید — Esc: بستن"
	draw_string(f, pr.position + Vector2(20, pr.size.y - 12), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_prescription(f: Font, pr: Rect2) -> void:
	# The faded prescription: order printed, doses smudged.
	var y := 56.0
	for i in Puzzles.COMPOUNDS.size():
		var c: Dictionary = Puzzles.COMPOUNDS[i]
		draw_string(f, pr.position + Vector2(20, y), "%d) %s — دوز: ؟؟؟ میلی‌گرم" % [i + 1, str(c["name"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		y += 18.0
	# Clues found so far (doses shown once read; "؟؟؟" before that).
	var parts: Array[String] = []
	for cid in ["board", "label", "log"]:
		var found: bool = bool((state.get("clues", {}) as Dictionary).get(cid, false))
		if found:
			var clue: Dictionary = Puzzles.CLUES[cid]
			var dose := 0
			for c2 in Puzzles.COMPOUNDS:
				if str(c2["id"]) == str(clue["compound"]):
					dose = int(c2["dose"])
			parts.append("%s %d" % [_compound_name(str(clue["compound"])), dose])
		else:
			parts.append("؟؟؟")
	draw_string(f, pr.position + Vector2(20, 126.0), "سرنخ‌های خوانده‌شده: " + " | ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
	# Slots: 3 columns, compound box above the dose box.
	var slots: Array = state.get("slots", [])
	for i in 3:
		var x := pr.position.x + 20.0 + i * 175.0
		var slot: Dictionary = slots[i] if i < slots.size() else {}
		var comp_rect := Rect2(x, pr.position.y + 140.0, 160, 38)
		var dose_rect := Rect2(x, pr.position.y + 186.0, 160, 38)
		var comp_sel := _sel == i * 2
		var dose_sel := _sel == i * 2 + 1
		draw_rect(comp_rect, Color(0.1, 0.12, 0.2))
		draw_rect(comp_rect, BORDER if comp_sel else DIM, false, 3.0 if comp_sel else 1.0)
		draw_string(f, comp_rect.position + Vector2(10, 26), _compound_name(str(slot.get("compound", ""))), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		draw_rect(dose_rect, Color(0.1, 0.12, 0.2))
		draw_rect(dose_rect, BORDER if dose_sel else DIM, false, 3.0 if dose_sel else 1.0)
		draw_string(f, dose_rect.position + Vector2(10, 26), "%d میلی‌گرم" % int(slot.get("dose", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	# MIX / TAKE button.
	var made: bool = bool(state.get("made", false))
	var mix_rect := Rect2(pr.position.x + 200.0, pr.position.y + 238.0, 160, 36)
	draw_rect(mix_rect, GREEN if made else Color(0.1, 0.12, 0.2))
	draw_rect(mix_rect, BORDER, false, 3.0 if _sel == 6 else 1.0)
	draw_string(f, mix_rect.position + Vector2(20, 25), "خوردن دارو" if made else "ترکیب دارو", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE if made else DIM)
	# Result line (wrapped: the fail hint used to run past the panel).
	if made:
		draw_string(f, pr.position + Vector2(20, 296.0), "دارو ساخته شد! Enter: خوردن دارو", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GREEN)
	elif str(state.get("fail_hint", "")) != "":
		_draw_wrapped(f, str(state.get("fail_hint", "")), pr.position.x + 20.0, pr.position.y + 296.0, 13, AMBER)


func _draw_valve(f: Font, pr: Rect2) -> void:
	var vid: String = str(state.get("valve", ""))
	var vinfo: Dictionary = Puzzles.VALVES.get(vid, {})
	var pressure := float(vinfo.get("pressure", 0.0))
	# Recorded pressures (only valves whose panel was opened).
	var read: Dictionary = state.get("read", {})
	var parts: Array[String] = []
	for oid in Puzzles.valve_order():
		if bool(read.get(oid, false)):
			parts.append("%s %.1f" % [str(Puzzles.VALVES[oid]["name"]), float(Puzzles.VALVES[oid]["pressure"])])
		else:
			parts.append("%s ؟؟؟" % str(Puzzles.VALVES[oid]["name"]))
	draw_string(f, pr.position + Vector2(20, 56.0), "فشارهای خوانده‌شده: " + " | ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
	# Gauge: arc + needle (0..5 bar maps to PI*0.9 .. PI*0.1).
	var cx := pr.position.x + pr.size.x / 2.0
	var cy := pr.position.y + 150.0
	draw_arc(Vector2(cx, cy), 52, PI, TAU, 32, BORDER, 3.0)
	var frac := clampf(pressure / 5.0, 0.0, 1.0)
	var ang := lerpf(PI * 0.9, PI * 0.1, frac)
	draw_line(Vector2(cx, cy), Vector2(cx + cos(ang) * 46, cy - sin(ang) * 46), AMBER, 3.0)
	draw_string(f, Vector2(cx - 40, cy + 78), "فشار: %.1f بار" % pressure, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	var open_now: bool = bool(state.get("open", false))
	draw_string(f, pr.position + Vector2(20, 216.0), "وضعیت: " + ("باز است" if open_now else "بسته است"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GREEN if open_now else DIM)
	var open_rect := Rect2(pr.position.x + 200.0, pr.position.y + 238.0, 160, 36)
	draw_rect(open_rect, Color(0.1, 0.12, 0.2))
	draw_rect(open_rect, BORDER, false, 3.0 if _sel == 0 else 1.0)
	draw_string(f, open_rect.position + Vector2(24, 25), "باز کردن شیر", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	if str(state.get("error", "")) != "":
		# Wrapped at 13 px: the full error at 15 px is 583 px wide,
		# wider than the 520 px panel interior — drawn as one line
		# it ran past the panel's right border and off-screen. At
		# 13 px it fits on one line (506 px); the wrap is the
		# fallback for longer text. (Two 15 px lines cannot fit
		# vertically between the button and the hint bar — see
		# _draw_wrapped — so the size drop is part of the fix.)
		_draw_wrapped(f, str(state.get("error", "")), pr.position.x + 20.0, pr.position.y + 296.0, 13, RED)


func _unhandled_key_input(event: InputEvent) -> void:
	if mode == "" or not visible:
		return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		var code: Key = k.physical_keycode
		if code == KEY_NONE:
			code = k.keycode
		match code:
			KEY_ESCAPE:
				close()
			KEY_LEFT, KEY_A:
				_play("blip")
				_sel = (_sel - 1 + _control_count()) % maxi(1, _control_count())
				queue_redraw()
			KEY_RIGHT, KEY_D:
				_play("blip")
				_sel = (_sel + 1) % maxi(1, _control_count())
				queue_redraw()
			KEY_UP, KEY_W:
				_play("blip")
				_nudge(_sel, 1)
				queue_redraw()
			KEY_DOWN, KEY_S:
				_play("blip")
				_nudge(_sel, -1)
				queue_redraw()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate(_sel)
				queue_redraw()


func _nudge(i: int, dir: int) -> void:
	if mode == "prescription":
		var slots: Array = state.get("slots", [])
		if i < 6:
			var slot: Dictionary = slots[i / 2]
			if i % 2 == 0:
				# Compound cycles through the options.
				var cur: int = COMPOUND_OPTIONS.find(str(slot.get("compound", "")))
				cur = (cur + dir + COMPOUND_OPTIONS.size()) % COMPOUND_OPTIONS.size()
				slot["compound"] = COMPOUND_OPTIONS[cur]
			else:
				slot["dose"] = clampi(int(slot.get("dose", 0)) + dir * Puzzles.DOSE_STEP, Puzzles.DOSE_MIN, Puzzles.DOSE_MAX)


func _activate(i: int) -> void:
	if _done:
		return
	if mode == "prescription":
		if i != 6:
			return
		if bool(state.get("made", false)):
			state["taken"] = true
			_done = true
			solved.emit(mode)
			return
		var slots: Array = state.get("slots", [])
		if Puzzles.check_mix(slots):
			state["made"] = true
			state["fail_hint"] = ""
		else:
			state["fail_hint"] = Puzzles.mix_hint(slots)
			failed.emit(mode, str(state["fail_hint"]))
	elif mode == "valve":
		if i != 0 or bool(state.get("open", false)):
			return
		# The order check lives here (K-17 pattern: the panel checks
		# completion via the pure-logic script). state["opened"] is the
		# controller's shared array of already-open valve ids.
		var opened: Array = state.get("opened", [])
		var res: Dictionary = Puzzles.valve_try_open(opened, str(state.get("valve", "")))
		if bool(res.get("ok", false)):
			state["open"] = true
			opened.append(str(state.get("valve", "")))
			_done = true
			solved.emit(mode)
		else:
			state["error"] = "جهش فشار! ترتیب اشتباه است — شیر ریست شد. فشارها را از کم به زیاد باز کن."
			failed.emit(mode, str(res.get("reason", "")))
