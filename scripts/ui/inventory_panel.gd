extends CanvasLayer
## Last Signal — inventory panel (director instruction 2027-01-01,
## Telegram 1562). Built in code by the Inventory autoload so it is
## present in every room and the assembled level without editing the
## shared HUD scene (health HUD lives top-right; this panel is
## centred and only visible while open). Toggle: Tab or I.
## Persian RTL throughout (Vazirmatn project font, text_direction=2).

const COLUMNS := 6
const SLOTS := 18

var _root: Control
var _grid: GridContainer
var _desc: Label
var _title_count: Label
var _selected_id: String = ""


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	_inv().changed.connect(_refresh)


## Autoload lookup (not the identifier: the autoload preloads this
## panel, so a direct reference would be a compile cycle).
func _inv() -> Node:
	return get_node("/root/Inventory")


func is_open() -> bool:
	return _root.visible


func toggle() -> void:
	if _root.visible:
		close()
	else:
		# Never open over a fullscreen puzzle / destiny board: the
		# backpack (layer 90) would sit hidden under the puzzle
		# (layer 95) while pausing the tree, freezing the puzzle
		# keys (playtest 2027-01-02). Esc closes the puzzle first.
		for panel in get_tree().get_nodes_in_group("modal_panel"):
			if panel != _root and panel is CanvasItem \
					and (panel as CanvasItem).visible:
				return
		open()


func open() -> void:
	_refresh()
	_root.visible = true
	get_tree().paused = true


func close() -> void:
	_root.visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory_toggle"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _root.visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func _style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	return s


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	# Modal like the puzzle panels: Esc closes the backpack itself,
	# the pause menu must not also open on the same press.
	_root.add_to_group("modal_panel")
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
		_style(Color(0.07, 0.10, 0.16, 0.97), Color(0.25, 0.85, 1.0, 0.85), 14))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(470, 332)
	panel.position = Vector2(-235, -166)
	_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	header.layout_direction = Control.LAYOUT_DIRECTION_RTL
	vbox.add_child(header)
	var title := _label("کوله‌پشتی", 22, Color(0.85, 0.97, 1.0))
	header.add_child(title)
	_title_count = _label("", 13, Color(0.55, 0.80, 0.90))
	_title_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_count)
	var close_btn := Button.new()
	close_btn.text = "بستن ✕"
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_grid)

	_desc = _label("روی یک وسیله بزن تا توضیحش رو ببینی.", 13,
		Color(0.80, 0.90, 0.95))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(438, 30)
	vbox.add_child(_desc)

	var hint := _label("باز و بسته کردن کوله: Tab یا I", 11,
		Color(0.50, 0.65, 0.75))
	vbox.add_child(hint)


func _refresh() -> void:
	if _grid == null:
		return
	for child in _grid.get_children():
		child.queue_free()
	var entries: Array = _inv().entries()
	_title_count.text = "وسایل برداشته‌شده: %s" % _fa(entries.size())
	for i in SLOTS:
		_grid.add_child(_slot(entries[i] if i < entries.size() else {}))
	if entries.is_empty():
		_desc.text = "کوله خالیه؛ وسایلی که توی سفینه برمی‌داری اینجا ذخیره می‌شن."
	elif _selected_id == "" or not _inv().has(_selected_id):
		_select(entries[0])


func _slot(entry: Dictionary) -> Control:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(66, 58)
	btn.clip_contents = true
	var filled := not entry.is_empty()
	var selected := filled and str(entry["id"]) == _selected_id
	btn.add_theme_stylebox_override("normal", _style(
		Color(0.10, 0.16, 0.24, 0.95) if filled else Color(0.06, 0.08, 0.12, 0.8),
		Color(0.25, 0.85, 1.0) if selected else Color(0.25, 0.40, 0.52, 0.7), 8))
	btn.add_theme_stylebox_override("hover", _style(
		Color(0.14, 0.22, 0.32, 0.98), Color(0.25, 0.85, 1.0), 8))
	btn.add_theme_stylebox_override("pressed", btn.get_theme_stylebox("hover"))
	btn.disabled = not filled
	if filled:
		var icon_path := str(entry["icon"])
		if icon_path != "" and ResourceLoader.exists(icon_path):
			var tex := TextureRect.new()
			tex.texture = load(icon_path)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tex.set_anchors_preset(Control.PRESET_FULL_RECT)
			tex.offset_left = 14
			tex.offset_right = -14
			tex.offset_top = 2
			tex.offset_bottom = -18
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tex)
		var name_l := _label(str(entry.get("short_fa", entry["name_fa"])), 9, Color(0.88, 0.96, 1.0))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_l.offset_top = -18
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(name_l)
		if int(entry["count"]) > 1:
			var count_l := _label("×%s" % _fa(int(entry["count"])), 11,
				Color(1.0, 0.85, 0.40))
			count_l.set_anchors_preset(Control.PRESET_TOP_LEFT)
			count_l.offset_left = 4
			count_l.offset_top = 2
			count_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(count_l)
		btn.pressed.connect(_select.bind(entry))
	return btn


func _select(entry: Dictionary) -> void:
	_selected_id = str(entry["id"])
	_desc.text = "%s — %s" % [str(entry["name_fa"]), str(entry["desc_fa"])]
	# Rebuild slot borders for the new selection without recursion:
	# _refresh calls _select only when selection is invalid.
	for child in _grid.get_children():
		child.queue_free()
	var entries: Array = _inv().entries()
	for i in SLOTS:
		_grid.add_child(_slot(entries[i] if i < entries.size() else {}))


static func _fa(n: int) -> String:
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var s := str(n)
	var out := ""
	for ch in s:
		out += digits[ch.to_int()] if ch.is_valid_int() else ch
	return out
