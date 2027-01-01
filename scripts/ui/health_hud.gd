extends Control
## Last Signal — player health display (director instructions
## 2027-01-01, Telegram 1561 + 1573): «بالا سمت راست جون بازیکن رو
## نشون بده زیبا و جذاب» + «طرح قسمت جان خیلی ساده هست باید در
## سبک فضایی باشه».
##
## A sci-fi spaceship vital-signs monitor drawn entirely in code:
## chamfered holographic panel with layered frames, corner brackets,
## rivets, scanlines and a hex-dot texture; a beating heart inside a
## rotating reticle ring; a live scrolling ECG waveform; the Persian
## «علائم حیاتی» header with status + heart-rate readouts and blinking
## indicator lights; and an angled segmented energy bar filling from
## the right (RTL). Colour runs green -> amber -> red as health
## falls; a pale "ghost" trails recent damage, damage flashes the
## frame, and low health (<30%) pulses with a breathing red frame.
##
## The HUD (scripts/ui/hud.gd) owns this control and forwards
## set_health() calls from the combat systems. Default is full
## health, so rooms without combat still show the player's جان.

const FONT: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")
const SEGMENTS := 20
const LOW_FRACTION := 0.3
const CYAN := Color(0.30, 0.85, 1.0)
const CYAN_DIM := Color(0.30, 0.85, 1.0, 0.45)

var _value: float = 100.0
var _maximum: float = 100.0
var _displayed: float = 100.0  # animated bar value
var _ghost: float = 100.0  # trailing damage indicator
var _flash: float = 0.0  # damage flash 0..1
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(true)


func set_health(value: float, maximum: float) -> void:
	maximum = maxf(maximum, 1.0)
	value = clampf(value, 0.0, maximum)
	if is_equal_approx(value, _value) and is_equal_approx(maximum, _maximum):
		return
	if value < _value:
		_flash = 1.0
	_value = value
	_maximum = maximum
	queue_redraw()


func health_fraction() -> float:
	return clampf(_value / _maximum, 0.0, 1.0)


## Bar/heart colour for a health fraction: green when healthy, amber
## in the middle, red when low. Static so tests can pin the thresholds.
static func color_for_fraction(fraction: float) -> Color:
	if fraction > 0.55:
		return Color(0.35, 0.95, 0.55)
	if fraction > LOW_FRACTION:
		return Color(1.0, 0.75, 0.25)
	return Color(1.0, 0.32, 0.28)


## Persian status word for the vital-signs readout.
static func status_for_fraction(fraction: float) -> String:
	if fraction > 0.55:
		return "پایدار"
	if fraction > LOW_FRACTION:
		return "هشدار"
	return "بحرانی"


## Persian digits for the numeric readout (۰۱۲۳۴۵۶۷۸۹).
static func to_persian_digits(text: String) -> String:
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var out := ""
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= 48 and c <= 57:
			out += digits[c - 48]
		else:
			out += text[i]
	return out


func _process(delta: float) -> void:
	_time += delta
	var target := _value
	_displayed = move_toward(_displayed, target, delta * _maximum * 1.6)
	# Ghost drains slower, lingering where health just was.
	_ghost = move_toward(_ghost, target, delta * _maximum * 0.45)
	if _ghost < _displayed:
		_ghost = _displayed
	_flash = maxf(_flash - delta * 2.4, 0.0)
	# Always redraw: heart, ECG and lights animate continuously.
	queue_redraw()


# ---------------------------------------------------------------- panel

## Chamfered sci-fi panel outline: cut top-left and bottom-right
## corners, the classic spaceship-console silhouette.
func _chamfer_points(rect: Rect2, cut_tl: float, cut_br: float) \
		-> PackedVector2Array:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	return PackedVector2Array([
		Vector2(x + cut_tl, y),
		Vector2(x + w, y),
		Vector2(x + w, y + h - cut_br),
		Vector2(x + w - cut_br, y + h),
		Vector2(x, y + h),
		Vector2(x, y + cut_tl),
	])


func _outline(points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _draw_panel(accent: Color, low: bool, pulse: float) -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var frame := Color(1.0, 0.35, 0.3, 0.65 + 0.35 * pulse) if low \
		else Color(CYAN.r, CYAN.g, CYAN.b, 0.75)
	if _flash > 0.0:
		frame = frame.lerp(Color(1.0, 0.3, 0.25, 1.0), _flash)

	# Outer holographic glow, then the gradient hull plate.
	var outer := _chamfer_points(rect, 16.0, 16.0)
	_outline(outer, Color(frame.r, frame.g, frame.b, 0.16), 5.0)
	var top_col := Color(0.04, 0.13, 0.20, 0.93)
	var bot_col := Color(0.01, 0.04, 0.08, 0.95)
	draw_polygon(outer, PackedColorArray([
		top_col, top_col, bot_col, bot_col, bot_col, top_col]))
	_outline(outer, frame, 1.6)

	# Layered inner frame.
	var inner := _chamfer_points(rect.grow(-4.0), 13.0, 13.0)
	_outline(inner, Color(CYAN.r, CYAN.g, CYAN.b, 0.28), 1.0)

	# Scanlines + hex-dot texture inside the plate.
	var y := 7.0
	while y < size.y - 5.0:
		var inset := 14.0 if y < 14.0 else 6.0
		draw_line(Vector2(inset, y), Vector2(size.x - 6.0, y),
			Color(CYAN.r, CYAN.g, CYAN.b, 0.045), 1.0)
		y += 3.0
	var row := 0
	var hy := 10.0
	while hy < size.y - 8.0:
		var hx := 12.0 + (6.0 if row % 2 == 1 else 0.0)
		while hx < size.x - 10.0:
			draw_circle(Vector2(hx, hy), 0.8,
				Color(CYAN.r, CYAN.g, CYAN.b, 0.07))
			hx += 12.0
		hy += 9.0
		row += 1

	# Corner brackets: bright L-clamps hugging the chamfers.
	var bracket := Color(CYAN.r, CYAN.g, CYAN.b, 0.95)
	if low:
		bracket = Color(1.0, 0.45, 0.4, 0.95)
	draw_polyline(PackedVector2Array([
		Vector2(2, 22), Vector2(2, 13), Vector2(13, 2), Vector2(24, 2)]),
		bracket, 2.2, true)
	draw_polyline(PackedVector2Array([
		Vector2(size.x - 24, size.y - 2), Vector2(size.x - 13, size.y - 2),
		Vector2(size.x - 2, size.y - 13), Vector2(size.x - 2, size.y - 24)]),
		bracket, 2.2, true)
	# Short accent ticks along the top and bottom edges.
	for i in 4:
		var tx := 34.0 + float(i) * 10.0
		draw_line(Vector2(tx, 2.5), Vector2(tx + 5.0, 2.5),
			Color(CYAN.r, CYAN.g, CYAN.b, 0.5), 1.6)
		draw_line(Vector2(size.x - 34.0 - float(i) * 10.0, size.y - 2.5),
			Vector2(size.x - 39.0 - float(i) * 10.0, size.y - 2.5),
			Color(accent.r, accent.g, accent.b, 0.55), 1.6)

	# Rivets in the frame corners.
	for pos in [Vector2(9, size.y - 9), Vector2(size.x - 9, 9),
			Vector2(size.x - 9, size.y - 22), Vector2(22, 9)]:
		draw_circle(pos, 2.1, Color(0.55, 0.75, 0.85, 0.9))
		draw_circle(pos + Vector2(-0.6, -0.6), 0.8,
			Color(1, 1, 1, 0.85))


# ---------------------------------------------------------------- pieces

func _draw_heart(center: Vector2, radius: float, color: Color,
		low: bool, pulse: float) -> void:
	# Rotating reticle ring with tick marks around the heart.
	var ring_r := radius + 5.5
	draw_arc(center, ring_r, 0.0, TAU, 48,
		Color(CYAN.r, CYAN.g, CYAN.b, 0.35), 1.0, true)
	for i in 12:
		var a := _time * 0.7 + TAU * float(i) / 12.0
		var long_tick := i % 3 == 0
		var r0 := ring_r - (3.4 if long_tick else 1.8)
		draw_line(center + Vector2(cos(a), sin(a)) * r0,
			center + Vector2(cos(a), sin(a)) * (ring_r + 1.6),
			Color(CYAN.r, CYAN.g, CYAN.b, 0.8 if long_tick else 0.45),
			1.4 if long_tick else 1.0, true)
	# Sweeping arc segment, like a scanner.
	var sweep := fmod(_time * 1.9, TAU)
	draw_arc(center, ring_r + 3.0, sweep, sweep + 1.15, 20,
		Color(color.r, color.g, color.b, 0.85), 2.0, true)

	# Soft glow, then the parametric heart.
	var glow_alpha := 0.18 + (0.24 * pulse if low else 0.0) + 0.3 * _flash
	draw_circle(center, radius * 1.5,
		Color(color.r, color.g, color.b, glow_alpha))
	var points := PackedVector2Array()
	for i in 33:
		var t := TAU * float(i) / 32.0
		var hx := 16.0 * pow(sin(t), 3.0)
		var hy := 13.0 * cos(t) - 5.0 * cos(2.0 * t) \
			- 2.0 * cos(3.0 * t) - cos(4.0 * t)
		points.append(center + Vector2(hx, -hy) * (radius / 17.0))
	draw_colored_polygon(points, color)
	draw_circle(center + Vector2(-radius * 0.34, -radius * 0.36),
		radius * 0.20, Color(1, 1, 1, 0.6))


## One ECG beat shape, phase 0..1 -> amplitude -1..1.
static func _ecg_value(phase: float) -> float:
	if phase < 0.10:
		return 0.16 * sin(phase / 0.10 * PI)  # P wave
	if phase < 0.16:
		return 0.0
	if phase < 0.20:
		return -0.22 * sin((phase - 0.16) / 0.04 * PI)  # Q dip
	if phase < 0.26:
		return sin((phase - 0.20) / 0.06 * PI)  # R spike
	if phase < 0.32:
		return -0.38 * sin((phase - 0.26) / 0.06 * PI)  # S dip
	if phase < 0.52:
		return 0.30 * sin((phase - 0.32) / 0.20 * PI)  # T wave
	return 0.0


func _draw_ecg(area: Rect2, accent: Color, low: bool) -> void:
	# Monitor grid behind the trace.
	var gx := area.position.x
	while gx <= area.position.x + area.size.x:
		draw_line(Vector2(gx, area.position.y),
			Vector2(gx, area.position.y + area.size.y),
			Color(CYAN.r, CYAN.g, CYAN.b, 0.09), 1.0)
		gx += 11.0
	var mid := area.position.y + area.size.y * 0.58
	draw_line(Vector2(area.position.x, mid),
		Vector2(area.position.x + area.size.x, mid),
		Color(CYAN.r, CYAN.g, CYAN.b, 0.16), 1.0)
	# Scrolling trace; faster and weaker as health drops.
	var speed := 1.55 if low else 1.05
	var amp := area.size.y * (0.34 if low else 0.46)
	var points := PackedVector2Array()
	var steps := 72
	for i in steps + 1:
		var fx := float(i) / float(steps)
		var phase := fmod(fx * 2.2 - _time * speed, 1.0)
		if phase < 0.0:
			phase += 1.0
		points.append(Vector2(
			area.position.x + fx * area.size.x,
			mid - _ecg_value(phase) * amp))
	draw_polyline(points,
		Color(accent.r, accent.g, accent.b, 0.22), 4.0, true)
	draw_polyline(points,
		Color(accent.r, accent.g, accent.b, 0.95), 1.7, true)
	# Bright head dot at the leading (right, RTL) end.
	draw_circle(points[points.size() - 1], 2.4,
		Color(1, 1, 1, 0.9))


func _draw_bar(bar: Rect2, fraction: float, ghost_fraction: float,
		accent: Color, low: bool, pulse: float) -> void:
	# Angled track plate behind the segments.
	var slant := 3.0
	var track := PackedVector2Array([
		bar.position + Vector2(slant, 0),
		bar.position + Vector2(bar.size.x, 0),
		bar.position + Vector2(bar.size.x - slant, bar.size.y),
		bar.position + Vector2(0, bar.size.y),
	])
	draw_colored_polygon(track, Color(0.05, 0.09, 0.14, 0.95))
	_outline(track, Color(CYAN.r, CYAN.g, CYAN.b, 0.35), 1.0)

	var gap := 1.6
	var seg_w := (bar.size.x - gap * float(SEGMENTS - 1)) / float(SEGMENTS)
	for i in SEGMENTS:
		# i = 0 is the rightmost segment (first to fill in RTL).
		var x := bar.position.x + bar.size.x \
			- (float(i + 1) * seg_w + float(i) * gap)
		var seg := PackedVector2Array([
			Vector2(x + slant * 0.6, bar.position.y + 1.0),
			Vector2(x + seg_w, bar.position.y + 1.0),
			Vector2(x + seg_w - slant * 0.6, bar.position.y + bar.size.y - 1.0),
			Vector2(x, bar.position.y + bar.size.y - 1.0),
		])
		var seg_start := float(i) / float(SEGMENTS)
		if seg_start < ghost_fraction and seg_start >= fraction:
			draw_colored_polygon(seg, Color(1.0, 0.75, 0.7, 0.55))
		elif seg_start < fraction:
			var seg_color := accent.lerp(Color(0.05, 0.2, 0.25),
				seg_start * 0.25)
			if low:
				seg_color.a = 0.75 + 0.25 * pulse
			# Glow underlay, body, glossy top edge.
			var glow := PackedVector2Array()
			for p in seg:
				glow.append(p + Vector2(0, 1.2))
			draw_colored_polygon(glow,
				Color(accent.r, accent.g, accent.b, 0.30))
			draw_colored_polygon(seg, seg_color)
			draw_line(seg[0] + Vector2(0.5, 1.2), seg[1] + Vector2(-0.5, 1.2),
				Color(1, 1, 1, 0.35), 1.4, true)
		else:
			draw_colored_polygon(seg,
				Color(CYAN.r, CYAN.g, CYAN.b, 0.10))
		# Tick mark above every fifth segment.
		if i % 5 == 4:
			draw_line(Vector2(x + seg_w * 0.5, bar.position.y - 3.5),
				Vector2(x + seg_w * 0.5, bar.position.y - 1.0),
				Color(CYAN.r, CYAN.g, CYAN.b, 0.55), 1.2)


func _draw_text_right(text: String, x_end: float, baseline: float,
		font_size: int, color: Color) -> void:
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font_size).x
	draw_string(FONT, Vector2(x_end - w, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# ---------------------------------------------------------------- draw

func _draw() -> void:
	var fraction := clampf(_displayed / _maximum, 0.0, 1.0)
	var ghost_fraction := clampf(_ghost / _maximum, 0.0, 1.0)
	var health := health_fraction()
	var accent := color_for_fraction(health)
	var low := health <= LOW_FRACTION
	var pulse := 0.5 + 0.5 * sin(_time * 5.2) if low else 0.0

	_draw_panel(accent, low, pulse)

	# Blinking indicator lights, top-left.
	var led_colors := [CYAN, accent,
		Color(1.0, 0.75, 0.25) if health <= 0.55 else CYAN]
	for i in 3:
		var on := fmod(_time * (1.6 + float(i) * 0.7) + float(i) * 0.37,
			1.0) < 0.62
		var c: Color = led_colors[i]
		c.a = 0.95 if on else 0.25
		var pos := Vector2(19.0 + float(i) * 11.0, 11.0)
		if on:
			draw_circle(pos, 4.2, Color(c.r, c.g, c.b, 0.25))
		draw_circle(pos, 2.3, c)

	# Percentage, big, left side under the lights.
	var number := "٪" + to_persian_digits(str(int(round(_value))))
	draw_string(FONT, Vector2(12, 36), number,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
		Color(1.0, 0.55, 0.5) if low else Color(0.88, 0.97, 1.0))

	# Heart in its reticle, right side (RTL start).
	var beat_speed := 7.0 if low else 3.4
	var beat := 1.0 + 0.10 * pow(0.5 + 0.5 * sin(_time * beat_speed), 3.0)
	_draw_heart(Vector2(size.x - 25.0, 25.0), 9.5 * beat, accent, low, pulse)

	# Header + status readouts, right-aligned before the heart.
	_draw_text_right("علائم حیاتی", size.x - 48.0, 21.0, 14,
		Color(0.92, 0.98, 1.0))
	var bpm := int(round(68.0 + (1.0 - health) * 54.0
		+ sin(_time * 1.7) * 2.0))
	_draw_text_right("وضعیت: " + status_for_fraction(health)
		+ " · ضربان " + to_persian_digits(str(bpm)),
		size.x - 48.0, 37.0, 10,
		Color(accent.r, accent.g, accent.b, 0.95))

	# Divider with a centre diamond, under the header.
	draw_line(Vector2(12, 43), Vector2(size.x - 12, 43),
		Color(CYAN.r, CYAN.g, CYAN.b, 0.22), 1.0)
	var diamond := Vector2(size.x * 0.5, 43)
	draw_colored_polygon(PackedVector2Array([
		diamond + Vector2(0, -3), diamond + Vector2(4, 0),
		diamond + Vector2(0, 3), diamond + Vector2(-4, 0)]),
		Color(CYAN.r, CYAN.g, CYAN.b, 0.8))

	# Live ECG trace, then the angled segmented bar at the bottom.
	_draw_ecg(Rect2(Vector2(12, 46), Vector2(size.x - 24, 13)), accent, low)
	_draw_bar(Rect2(Vector2(12, size.y - 13.0), Vector2(size.x - 24, 9)),
		fraction, ghost_fraction, accent, low, pulse)
