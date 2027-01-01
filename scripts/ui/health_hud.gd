extends Control
## Last Signal — player health display (director instruction 2027-01-01,
## Telegram 1561): «بالا سمت راست جون بازیکن رو نشون بده زیبا و جذاب».
##
## A polished top-right panel drawn in code: dark translucent rounded
## panel with a soft border, a beating heart, the Persian label «جان»
## with Persian digits, and a segmented health bar that fills from the
## right (RTL). Colour runs green -> amber -> red as health falls; a
## pale "ghost" segment trails behind recent damage, damage flashes
## the panel edge, and low health (<30%) pulses gently.
##
## The HUD (scripts/ui/hud.gd) owns this control and forwards
## set_health() calls from the combat systems. Default is full health,
## so rooms without combat still show the player's جان.

const FONT: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")
const SEGMENTS := 20
const LOW_FRACTION := 0.3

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
	# Always redraw: the heart beats even at full health.
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var fraction := clampf(_displayed / _maximum, 0.0, 1.0)
	var ghost_fraction := clampf(_ghost / _maximum, 0.0, 1.0)
	var accent := color_for_fraction(health_fraction())
	var low := health_fraction() <= LOW_FRACTION
	var pulse := 0.5 + 0.5 * sin(_time * 5.2) if low else 0.0

	# Panel: dark translucent, rounded, soft border that flashes on
	# damage and breathes red at low health.
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.02, 0.05, 0.09, 0.78)
	panel.border_color = Color(1.0, 0.35, 0.3, 0.55 + 0.45 * pulse) if low \
		else Color(0.35, 0.8, 0.95, 0.45)
	if _flash > 0.0:
		panel.border_color = panel.border_color.lerp(
			Color(1.0, 0.3, 0.25, 1.0), _flash)
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(10)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 6
	panel.shadow_offset = Vector2(0, 2)
	draw_style_box(panel, rect)

	# Heart on the right (RTL start), beating faster when hurt.
	var beat_speed := 7.0 if low else 3.4
	var beat := 1.0 + 0.10 * pow(0.5 + 0.5 * sin(_time * beat_speed), 3.0)
	var heart_center := Vector2(size.x - 24.0, 17.0)
	_draw_heart(heart_center, 10.5 * beat, accent, low, pulse)

	# «جان» label right of the bar area, number at the left end.
	var label := "جان"
	var label_size := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	draw_string(FONT, Vector2(size.x - 44.0 - label_size.x, 22.0), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.92, 0.97, 1.0))
	var number := to_persian_digits(str(int(round(_value)))) + "٪"
	var number_size := FONT.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_string(FONT, Vector2(12.0, 22.0), number,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
		Color(1.0, 0.55, 0.5) if low else Color(0.75, 0.92, 1.0))
	# Thin divider under the header.
	draw_line(Vector2(12, 27), Vector2(size.x - 12, 27),
		Color(0.5, 0.8, 0.95, 0.18), 1.0)

	# Segmented bar, filling from the right (RTL).
	var bar := Rect2(Vector2(12, 31), Vector2(size.x - 24, 9))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.12, 0.18, 0.95)
	track.set_corner_radius_all(4)
	draw_style_box(track, bar)
	var gap := 1.5
	var seg_w := (bar.size.x - gap * float(SEGMENTS - 1)) / float(SEGMENTS)
	for i in SEGMENTS:
		# i = 0 is the rightmost segment (first to fill in RTL).
		var x := bar.position.x + bar.size.x - (float(i + 1) * seg_w + float(i) * gap)
		var seg := Rect2(Vector2(x, bar.position.y), Vector2(seg_w, bar.size.y))
		var seg_start := float(i) / float(SEGMENTS)
		if seg_start < ghost_fraction and seg_start >= fraction:
			# Recent damage ghost: pale red-white.
			draw_rect(seg, Color(1.0, 0.75, 0.7, 0.55))
		elif seg_start < fraction:
			# One accent colour for the whole bar (by current health),
			# slightly deeper toward the empty end for depth.
			var seg_color := accent.lerp(Color(0.05, 0.2, 0.25),
				seg_start * 0.25)
			if low:
				seg_color.a = 0.75 + 0.25 * pulse
			draw_rect(seg, seg_color)
			# Glossy top highlight.
			draw_rect(Rect2(seg.position, Vector2(seg.size.x, 3.0)),
				Color(1, 1, 1, 0.28))


func _draw_heart(center: Vector2, radius: float, color: Color,
		low: bool, pulse: float) -> void:
	# Soft glow behind the heart.
	var glow_alpha := 0.16 + (0.22 * pulse if low else 0.0) + 0.25 * _flash
	draw_circle(center, radius * 1.45, Color(color.r, color.g, color.b, glow_alpha))
	# Parametric heart curve.
	var points := PackedVector2Array()
	for i in 33:
		var t := TAU * float(i) / 32.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) \
			- 2.0 * cos(3.0 * t) - cos(4.0 * t)
		points.append(center + Vector2(x, -y) * (radius / 17.0))
	draw_colored_polygon(points, color)
	# Highlight dot for a glossy feel.
	draw_circle(center + Vector2(-radius * 0.34, -radius * 0.36),
		radius * 0.20, Color(1, 1, 1, 0.55))
