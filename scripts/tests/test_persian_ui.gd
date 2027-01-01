extends SceneTree
## Last Signal — Persian UI suite (director instruction 2027-01-01).
##
## All dialogues and settings must be Persian, with verified Persian
## support: the default font must cover Persian glyphs, UI text nodes
## must be RTL, and no user-visible English string may ship in scenes
## or in dialogue/message/label assignments. Technical identifiers
## (node names, groups, actions, paths, debug prints) are allowlisted
## by only scanning user-visible slots.

const T := preload("res://scripts/tests/test_lib.gd")

var t


func _initialize() -> void:
	t = T.new()
	await run()
	var code: int = t.report("persian ui")
	quit(code)


func run() -> void:
	await process_frame
	_suite_font()
	_suite_scene_texts()
	_suite_script_strings()
	await _suite_settings_screen()


func _has_persian(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0x0600 and c <= 0x06FF:
			return true
	return false


func _has_latin_word(s: String) -> bool:
	var run := 0
	for i in s.length():
		var c := s.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			run += 1
			if run >= 3:
				return true
		else:
			run = 0
	return false


func _files(dir_path: String, exts: Array) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var path := dir_path + "/" + name
		if dir.current_is_dir():
			if name != "tests" and not name.begins_with("."):
				out.append_array(_files(path, exts))
		elif exts.has(name.get_extension()):
			out.append(path)
		name = dir.get_next()
	dir.list_dir_end()
	return out


func _suite_font() -> void:
	t.begin("persian font")
	var font_path: String = ProjectSettings.get_setting("gui/theme/default_font", "")
	t.truthy(font_path != "", "default font set: " + font_path)
	var font: Font = load(font_path)
	t.truthy(font != null, "default font loads")
	if font != null:
		# Persian-specific letters + ZWNJ + Persian digits must exist.
		for ch in "پچژگ‌۰۱۲۳۴۵۶۷۸۹":
			t.truthy(font.has_char(ch.unicode_at(0)), "font has glyph U+%04X" % ch.unicode_at(0))


func _suite_scene_texts() -> void:
	t.begin("scene texts persian + rtl")
	var texts := 0
	for path in _files("res://scenes", ["tscn"]):
		var content := FileAccess.get_file_as_string(path)
		t.truthy(not content.contains("text_direction = 3"),
			"no inherited text_direction in " + path)
		for line in content.split("\n"):
			if line.begins_with("text = \""):
				var value := line.trim_prefix("text = \"").trim_suffix("\"")
				if value == "!":
					continue
				texts += 1
				t.truthy(_has_persian(value), "scene text persian: " + path + " :: " + value)
	t.truthy(texts >= 20, "scene texts scanned: %d" % texts)


func _suite_script_strings() -> void:
	t.begin("script ui strings persian")
	# User-visible slots: message / interact_label / tower_name defaults
	# and any .text assignment of a literal.
	var slots := ["message", "interact_label", "tower_name"]
	var scanned := 0
	for path in _files("res://scripts", ["gd"]):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var stripped := line.strip_edges()
			if stripped.begins_with("#"):
				continue
			var is_slot := false
			for slot in slots:
				if stripped.contains(slot + ": String = \"") or stripped.contains(slot + " = \""):
					is_slot = true
			if stripped.contains(".text = \""):
				is_slot = true
			if not is_slot:
				continue
			# Only pure literal assignments; concatenations/formats pull
			# their text from data already scanned at its definition.
			if not stripped.ends_with("\"") or stripped.contains(" + "):
				continue
			var start := stripped.find("\"")
			var end := stripped.rfind("\"")
			if start < 0 or end <= start:
				continue
			var value := stripped.substr(start + 1, end - start - 1)
			if value == "" or value == "!":
				continue
			scanned += 1
			t.truthy(not _has_latin_word(value) or _has_persian(value),
				"ui string persian: " + path + " :: " + value)
	t.truthy(scanned >= 5, "script ui strings scanned: %d" % scanned)


func _suite_settings_screen() -> void:
	t.begin("settings screen persian")
	var menu: Node = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var settings_button: Button = menu.get_node_or_null("SettingsButton")
	t.truthy(settings_button != null, "settings button exists")
	if settings_button != null:
		t.eq(settings_button.text, "تنظیمات", "settings button persian")
		t.eq(settings_button.text_direction, Control.TEXT_DIRECTION_RTL, "settings button rtl")
	var screen: Control = menu.get_node_or_null("SettingsScreen")
	t.truthy(screen != null, "settings screen exists")
	if screen != null:
		screen.show_settings()
		await process_frame
		var labels: Array = []
		_collect_texts(screen, labels)
		t.truthy(labels.size() >= 6, "settings texts found: %d" % labels.size())
		for value in labels:
			t.truthy(_has_persian(value), "settings text persian: " + value)
	menu.queue_free()


func _collect_texts(node: Node, out: Array) -> void:
	if node is Label or node is Button or node is CheckBox:
		if node.text != "":
			out.append(node.text)
	for child in node.get_children():
		_collect_texts(child, out)
