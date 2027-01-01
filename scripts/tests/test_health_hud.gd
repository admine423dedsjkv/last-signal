extends SceneTree
## Last Signal — health HUD suite (director instruction 2027-01-01,
## Telegram 1561): player health shown beautifully at the top-right.
## Pins the anchoring, value updates, colour thresholds and Persian
## digits, and that combat forwards health to the shared HUD.

const T := preload("res://scripts/tests/test_lib.gd")
const HEALTH := preload("res://scripts/ui/health_hud.gd")

var t


func _initialize() -> void:
	t = T.new()
	await run()
	var code: int = t.report("health hud")
	quit(code)


func run() -> void:
	await process_frame
	_suite_colour_thresholds()
	_suite_persian_digits()
	await _suite_hud_scene()
	_suite_combat_forwards_health()


func _suite_colour_thresholds() -> void:
	var green: Color = HEALTH.color_for_fraction(1.0)
	var amber: Color = HEALTH.color_for_fraction(0.45)
	var red: Color = HEALTH.color_for_fraction(0.2)
	t.truthy(green.g > green.r, "full health is green")
	t.truthy(amber.r > 0.9 and amber.g > 0.6, "mid health is amber")
	t.truthy(red.r > 0.9 and red.g < 0.45, "low health is red")
	t.eq(HEALTH.color_for_fraction(0.56), green, "above 55% stays green")
	t.eq(HEALTH.color_for_fraction(0.3), red, "30% is already red (low)")
	# Sci-fi vital-signs status readout (Telegram 1573 redesign).
	t.eq(HEALTH.status_for_fraction(1.0), "پایدار", "full health status stable")
	t.eq(HEALTH.status_for_fraction(0.45), "هشدار", "mid health status warning")
	t.eq(HEALTH.status_for_fraction(0.2), "بحرانی", "low health status critical")


func _suite_persian_digits() -> void:
	t.eq(HEALTH.to_persian_digits("100"), "۱۰۰", "100 in Persian digits")
	t.eq(HEALTH.to_persian_digits("0"), "۰", "0 in Persian digits")
	t.eq(HEALTH.to_persian_digits("47"), "۴۷", "47 in Persian digits")


func _suite_hud_scene() -> void:
	var hud: Node = load("res://scenes/ui/hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var panel: Control = hud.get_node_or_null("HealthPanel")
	t.truthy(panel != null, "HUD has HealthPanel")
	if panel == null:
		hud.queue_free()
		return
	# Top-right anchoring: right edge pinned, near the top.
	t.eq(panel.anchor_left, 1.0, "health panel anchored right (left)")
	t.eq(panel.anchor_right, 1.0, "health panel anchored right (right)")
	t.eq(panel.anchor_top, 0.0, "health panel anchored top")
	t.truthy(panel.offset_right <= -8.0, "health panel right margin")
	t.truthy(panel.offset_top >= 0.0 and panel.offset_top <= 16.0,
		"health panel at the top")
	t.truthy(panel.visible, "health panel visible by default")
	t.truthy(is_equal_approx(panel.health_fraction(), 1.0),
		"health starts full")
	# Value updates through the HUD API.
	hud.set_health(45.0, 100.0)
	t.truthy(is_equal_approx(panel.health_fraction(), 0.45),
		"set_health updates fraction")
	hud.set_health(150.0, 100.0)
	t.truthy(is_equal_approx(panel.health_fraction(), 1.0),
		"overheal clamps to full")
	hud.set_health(-5.0, 100.0)
	t.truthy(is_equal_approx(panel.health_fraction(), 0.0),
		"negative health clamps to zero")
	# Battery/minimap moved below the health panel, no overlap.
	var battery: Control = hud.get_node("BatteryBar")
	var minimap: Control = hud.get_node("Minimap")
	t.truthy(battery.offset_top >= panel.offset_bottom,
		"battery bar below health panel")
	t.truthy(minimap.offset_top >= battery.offset_bottom,
		"minimap below battery bar")
	hud.queue_free()


func _suite_combat_forwards_health() -> void:
	# Every combat copy forwards player health to the shared HUD, so
	# standalone lab/medbay and the assembled level all stay in sync.
	for path in [
		"res://scripts/systems/combat_system.gd",
		"res://scripts/levels/rooms/laboratory/combat_system_laboratory.gd",
		"res://scripts/levels/rooms/medical_wing/combat_system_medical_wing.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		t.truthy(src.contains("hud.set_health(player_health"),
			"combat forwards health: " + path.get_file())
