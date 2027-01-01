extends Control
## Last Signal — Settings screen (Persian, director instruction 2027-01-01).
##
## All settings text is Persian and RTL. Volumes map to the Music / SFX /
## AI audio buses; fullscreen toggles the window mode. Values persist in
## user://settings.cfg and are applied on startup via apply_saved().

const SAVE_PATH := "user://settings.cfg"
const BUSES := [
	{"key": "music", "bus": "Music", "label": "صدای موسیقی"},
	{"key": "sfx", "bus": "SFX", "label": "صدای افکت‌ها"},
	{"key": "ai", "bus": "AI", "label": "صدای هوش مصنوعی"},
]

var _sliders: Dictionary = {}
var _fullscreen_box: CheckBox
var _back_button: Button


static func load_values() -> Dictionary:
	var values := {"music": 1.0, "sfx": 1.0, "ai": 1.0, "fullscreen": false}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for key in values:
			values[key] = cfg.get_value("settings", key, values[key])
	return values


static func apply_saved() -> void:
	var values := load_values()
	for entry in BUSES:
		_apply_bus(entry["bus"], float(values[entry["key"]]))
	_apply_fullscreen(bool(values["fullscreen"]))


static func _apply_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
		AudioServer.set_bus_mute(idx, linear <= 0.001)


static func _apply_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-170, -168)
	panel.size = Vector2(340, 336)
	panel.add_theme_constant_override("separation", 8)
	add_child(panel)

	var title := Label.new()
	title.text = "تنظیمات"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_direction = Control.TEXT_DIRECTION_RTL
	title.add_theme_font_size_override("font_size", 26)
	panel.add_child(title)

	var values := load_values()
	for entry in BUSES:
		var label := Label.new()
		label.text = entry["label"]
		label.text_direction = Control.TEXT_DIRECTION_RTL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		panel.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(values[entry["key"]])
		slider.custom_minimum_size = Vector2(340, 24)
		slider.value_changed.connect(_on_volume_changed.bind(entry))
		panel.add_child(slider)
		_sliders[entry["key"]] = slider

	_fullscreen_box = CheckBox.new()
	_fullscreen_box.text = "تمام‌صفحه"
	_fullscreen_box.text_direction = Control.TEXT_DIRECTION_RTL
	_fullscreen_box.button_pressed = bool(values["fullscreen"])
	_fullscreen_box.toggled.connect(_on_fullscreen_toggled)
	panel.add_child(_fullscreen_box)

	_back_button = Button.new()
	_back_button.text = "بازگشت"
	_back_button.text_direction = Control.TEXT_DIRECTION_RTL
	_back_button.custom_minimum_size = Vector2(340, 44)
	_back_button.pressed.connect(hide_settings)
	panel.add_child(_back_button)


func show_settings() -> void:
	visible = true
	_back_button.grab_focus()


func hide_settings() -> void:
	visible = false


func _on_volume_changed(value: float, entry: Dictionary) -> void:
	_apply_bus(entry["bus"], value)
	_save()


func _on_fullscreen_toggled(on: bool) -> void:
	_apply_fullscreen(on)
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	for entry in BUSES:
		cfg.set_value("settings", entry["key"], _sliders[entry["key"]].value)
	cfg.set_value("settings", "fullscreen", _fullscreen_box.button_pressed)
	cfg.save(SAVE_PATH)
