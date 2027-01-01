extends SceneTree
## Last Signal — project integrity suite (2026-12-22, additive).
##
## Covers every script/scene/resource that the other suites do not
## instantiate: a file that fails to parse or load is a broken part of
## the game, so this suite sweeps the whole project instead of a
## hand-picked list. Exit code 0 = all passed, 1 = any failure.
##
## Run:
##   godot --headless --path . --script res://scripts/tests/test_project_integrity.gd

const T := preload("res://scripts/tests/test_lib.gd")

var t


func _initialize() -> void:
	t = T.new()
	await run()
	var code: int = t.report("project integrity")
	quit(code)


func run() -> void:
	await process_frame
	_suite_config()
	_suite_entry_chain()
	_suite_input_actions()
	_suite_scripts_parse()
	_suite_scenes_load()
	_suite_resources_load()
	_suite_scene_refs()
	_suite_interaction_contract()
	_suite_autoload()


## --- project settings ---------------------------------------------
func _suite_config() -> void:
	t.begin("project config")
	t.eq(ProjectSettings.get_setting("application/config/name"), "Last Signal", "project name")
	var features: PackedStringArray = ProjectSettings.get_setting("application/config/features")
	t.truthy(features.has("4.7"), "engine feature version 4.7 (%s)" % str(features))
	t.truthy(features.has("GL Compatibility"), "GL Compatibility renderer feature declared")
	t.eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 640, "viewport width 640 (pixel art base resolution)")
	t.eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 360, "viewport height 360")
	t.eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "stretch mode canvas_items")
	t.eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep", "stretch aspect keep")
	# Persian UI: the theme font must be a real file, or every label falls
	# back to the engine font and the game ships unreadable in fa-IR.
	var font_path: String = str(ProjectSettings.get_setting("gui/theme/default_font"))
	t.truthy(font_path.ends_with("Vazirmatn-Regular.ttf"), "theme font is Vazirmatn (%s)" % font_path)
	t.truthy(FileAccess.file_exists(font_path), "theme font file exists")
	t.eq(ProjectSettings.get_setting("gui/theme/default_font_size"), 16, "base font size 16")
	var icon_path: String = str(ProjectSettings.get_setting("application/config/icon"))
	t.truthy(FileAccess.file_exists(icon_path), "project icon file exists (%s)" % icon_path)
	t.truthy(FileAccess.file_exists("res://export_presets.cfg"), "export presets present")


## The playable chain: menu -> main -> level. A stale path here means the
## shipped game cannot start, so the chain is asserted by text + existence.
func _suite_entry_chain() -> void:
	t.begin("entry chain")
	var main_scene: String = str(ProjectSettings.get_setting("application/run/main_scene"))
	t.eq(main_scene, "res://scenes/ui/main_menu.tscn", "main scene is the main menu")
	t.truthy(FileAccess.file_exists(main_scene), "main menu scene exists")
	var menu_src := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	t.truthy(menu_src.contains("res://scenes/main.tscn"), "menu Start loads res://scenes/main.tscn")
	t.truthy(FileAccess.file_exists("res://scenes/main.tscn"), "main.tscn exists")
	var main_src := FileAccess.get_file_as_string("res://scenes/main.tscn")
	t.truthy(main_src.contains("level_01_reassembled.tscn"), "main.tscn instantiates the reassembled level scene")
	t.truthy(menu_src.contains("res://scenes/ui/help_screen.tscn") or menu_src.contains("help_screen"), "menu has a help entry")
	t.truthy(FileAccess.file_exists("res://scenes/ui/help_screen.tscn"), "help screen scene exists")


## --- input map ----------------------------------------------------
func _suite_input_actions() -> void:
	t.begin("input actions")
	for action in ["move_left", "move_right", "move_up", "move_down", "interact",
			"radar_pulse", "toggle_minimap", "pause"]:
		t.truthy(InputMap.has_action(action), "action defined: %s" % action)
		t.gt(InputMap.action_get_events(action).size(), 0, "action has a bound event: %s" % action)
	# Every gameplay action must be a keyboard event: the shipped build is
	# desktop + touch, and a keyboard-less action would be unreachable.
	for action in ["interact", "radar_pulse"]:
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		var all_keys := true
		for e in events:
			if not (e is InputEventKey):
				all_keys = false
		t.truthy(all_keys, "%s is bound to keyboard keys" % action)
	t.truthy(InputMap.has_action("ui_cancel"), "ui_cancel available for menus")
	t.truthy(InputMap.has_action("ui_accept"), "ui_accept available for menu buttons")
	# WASD + arrow aliases: the doc's control scheme (docs/PLAYER_GUIDE.md).
	var left_events: Array[InputEvent] = InputMap.action_get_events("move_left")
	t.gte(left_events.size(), 2, "move_left accepts two layouts (WASD + arrows)")


## --- every .gd under res://scripts parses -------------------------
func _suite_scripts_parse() -> void:
	t.begin("scripts parse")
	var files := _walk("res://scripts", ".gd")
	t.gt(files.size(), 100, "script count sane (%d files)" % files.size())
	var bad: Array[String] = []
	for path in files:
		var script = load(path)
		if script == null:
			bad.append("%s (null)" % path)
		elif not (script is GDScript):
			bad.append("%s (not GDScript)" % path)
		elif script.get_source_code().strip_edges() == "":
			bad.append("%s (empty source)" % path)
	t.eq(bad.size(), 0, "every script under res://scripts/ compiles (%d checked)" % files.size())
	for line in bad:
		printerr("    broken script: %s" % line)
	# The room clones are part of the shipped game (each room plays standalone).
	var clones := _walk("res://scripts/levels/rooms", ".gd")
	t.gt(clones.size(), 40, "room-clone script count sane (%d files)" % clones.size())


## --- every .tscn loads --------------------------------------------
func _suite_scenes_load() -> void:
	t.begin("scenes load")
	var files := _walk("res://scenes", ".tscn")
	t.gt(files.size(), 50, "scene count sane (%d files)" % files.size())
	var bad: Array[String] = []
	for path in files:
		var packed = load(path)
		if packed == null or not (packed is PackedScene):
			bad.append(path)
	t.eq(bad.size(), 0, "every scene under res://scenes/ loads (%d checked)" % files.size())
	for line in bad:
		printerr("    broken scene: %s" % line)


## --- .tres / .res load --------------------------------------------
func _suite_resources_load() -> void:
	t.begin("resources load")
	var files := _walk("res://scenes", ".tres") + _walk("res://scripts", ".tres") + ["res://audio_bus_layout.tres"]
	var bad: Array[String] = []
	for path in files:
		var res = load(path)
		if res == null:
			bad.append(path)
	t.eq(bad.size(), 0, "resource files load (%d checked)" % files.size())
	for line in bad:
		printerr("    broken resource: %s" % line)
	t.exists(load("res://audio_bus_layout.tres"), "audio bus layout is a real resource")


## --- every ext_resource path in every scene resolves --------------
func _suite_scene_refs() -> void:
	t.begin("scene refs resolve")
	var files := _walk("res://scenes", ".tscn")
	var resolved := 0
	var missing: Array[String] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		for chunk in text.split("\n"):
			var at := chunk.find("res://")
			if at == -1:
				continue
			var raw := chunk.substr(at)
			var quote := raw.find("\"")
			if quote == -1:
				continue
			var ref := raw.substr(0, quote)
			if not ref.ends_with(".tscn") and not ref.ends_with(".gd") and not ref.ends_with(".tres"):
				continue
			if ResourceLoader.exists(ref):
				resolved += 1
			else:
				var short: String = path.replace("res://scenes/", "")
				missing.append("%s -> %s" % [short, ref])
	t.eq(missing.size(), 0, "no dangling scene reference (%d references resolved)" % resolved)
	for line in missing:
		printerr("    missing reference: %s" % line)
	# Sanity: the sweep really looked at the heavy scenes too.
	t.gt(resolved, files.size(), "more references than scenes (avg > 1 per scene)")


## --- interaction contract -----------------------------------------
func _suite_interaction_contract() -> void:
	t.begin("interaction contract")
	# docs/ARCHITECTURE.md: an interactable is a node with interact_label,
	# interact() and set_highlighted(bool); the group is set in the scene.
	var interactables: Array[String] = ["console.gd", "fuse_box.gd", "lab_chip.gd", "medbay_note.gd",
			"pickup.gd", "puzzle_switch.gd", "puzzle_terminal.gd", "tower.gd"]
	t.eq(interactables.size(), 8, "interactable script list")
	for name: String in interactables:
		var path: String = "res://scripts/interaction/" + name
		t.truthy(FileAccess.file_exists(path), "%s exists" % name)
		var text := FileAccess.get_file_as_string(path)
		t.truthy(text.contains("func interact("), "%s exposes interact()" % name)
		t.truthy(text.contains("func set_highlighted("), "%s exposes set_highlighted()" % name)
		t.truthy(text.contains("interact_label"), "%s has an interact_label" % name)
	# hidden_object inherits the interactable interface from pickup.gd and
	# only joins the group when the radar reveals it.
	var hidden_text := FileAccess.get_file_as_string("res://scripts/interaction/hidden_object.gd")
	t.truthy(hidden_text.contains("extends \"res://scripts/interaction/pickup.gd\""),
		"hidden_object inherits pickup.gd")
	t.truthy(hidden_text.contains("func reveal("), "hidden_object exposes reveal()")
	t.truthy(hidden_text.contains("add_to_group(\"interactable\")"), "reveal() joins group interactable")
	t.truthy(hidden_text.contains("visible = false"), "hidden_object starts invisible")
	# The door is a different contract: sensor-driven, no interact key.
	var door_text := FileAccess.get_file_as_string("res://scripts/interaction/door.gd")
	t.truthy(door_text.contains("add_to_group(\"doors\")"), "door joins group doors")
	t.truthy(door_text.contains("signal state_changed"), "door emits state_changed")
	t.truthy(door_text.contains("func set_locked("), "door exposes set_locked()")
	t.truthy(door_text.contains("func _ready"), "door builds its sensor in _ready")
	t.falsy(door_text.contains("func interact("), "door opens by proximity, not by the interact key")
	# Panels are containers: their children are the interactables.
	for name: String in ["wire_panel.gd", "breaker_panel.gd"]:
		var text: String = FileAccess.get_file_as_string("res://scripts/interaction/" + name)
		t.truthy(text.contains("signal solved"), "%s emits solved" % name)
		t.truthy(text.contains("is_solved"), "%s tracks is_solved" % name)
		t.truthy(text.contains("powers_tower"), "%s names the tower it powers" % name)
		t.truthy(text.contains("func _solve("), "%s has a solve path" % name)
	# Group membership lives in the scene files, so the runtime contract is
	# asserted there too (a scene edit that drops the group breaks play).
	var scene_groups := 0
	for path in _walk("res://scenes", ".tscn"):
		var text := FileAccess.get_file_as_string(path)
		if text.contains("groups=[\"interactable\""):
			scene_groups += 1
	t.gte(scene_groups, 8, "scenes tag nodes as interactable (%d scenes)" % scene_groups)


## --- autoload ------------------------------------------------------
func _suite_autoload() -> void:
	t.begin("autoload GameState")
	var setting = ProjectSettings.get_setting("autoload/GameState")
	t.exists(setting, "GameState is registered as an autoload")
	t.eq(setting, "*res://scripts/systems/game_state.gd", "autoload points at game_state.gd")
	var gs: Node = root.get_node_or_null("GameState")
	t.exists(gs, "GameState instance exists in the running tree")


## Recursively collects files with the given suffix (addons are skipped:
## third-party code, covered by its own upstream suites).
func _walk(dir_path: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	_collect(dir_path, suffix, out)
	return out


func _collect(dir_path: String, suffix: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var full: String = dir_path.path_join(entry)
		if dir.current_is_dir():
			if entry != "addons":
				_collect(full, suffix, out)
		elif entry.ends_with(suffix):
			out.append(full)
		entry = dir.get_next()
	dir.list_dir_end()
