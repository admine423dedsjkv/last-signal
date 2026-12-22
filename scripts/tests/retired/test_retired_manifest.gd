extends SceneTree
## Last Signal — retirement manifest test (2026-12-22).
##
## Guards the rewrite/retire pass: the retired tests must stay
## documented, archived and out of the active suites, the active runner
## must keep exactly the kept tests, and the rewritten behaviour must
## still live in scripts/tests/test_level_current.gd.
## Exit 0 = the retirement is consistent, 1 = it drifted.
##
## Run:
##   godot --path . --script res://scripts/tests/retired/test_retired_manifest.gd

const T := preload("res://scripts/tests/test_lib.gd")
const RUNNER := "res://scripts/tests/test_runner.gd"
const ARCHIVE := "res://scripts/tests/retired/test_legacy_level_suite.gd"
const MANIFEST := "res://scripts/tests/retired/RETIRED.md"
const REWRITTEN_SUITE := "res://scripts/tests/test_level_current.gd"
const LEGACY_TOTAL := 117
const KEPT := 55

## Retired on 2026-12-22, each with a reason in RETIRED.md.
const RETIRED := [
	"test_area_entry_shows_hint",
	"test_breaker_correct_order_solves",
	"test_breaker_wrong_order_resets",
	"test_console_interact",
	"test_enemy_chases_when_player_visible",
	"test_enemy_does_not_see_through_walls",
	"test_enemy_investigates_pulse",
	"test_enemy_loses_player",
	"test_enemy_navigates_around_crate",
	"test_enemy_path_avoids_crate",
	"test_enemy_path_through_doorway",
	"test_enemy_patrols",
	"test_full_playthrough",
	"test_fuse_box_needs_fuse",
	"test_fuse_box_solves_with_fuse",
	"test_fuse_pickup_collects",
	"test_hidden_objects_start_hidden",
	"test_hidden_pickup_collects",
	"test_hud_battery_and_inventory",
	"test_hud_objective",
	"test_hud_puzzle_counter",
	"test_hud_stage_hint",
	"test_medical_doorways_stay_open",
	"test_medical_fuse_texture",
	"test_minimap_enemies_revealed_by_pulse",
	"test_minimap_hidden_objects_only_when_revealed",
	"test_minimap_tower_states",
	"test_mission_objectives_advance",
	"test_one_robot_per_area",
	"test_player_caught_respawn",
	"test_pulse_reveals_near_hidden",
	"test_pulse_stun_only_in_range",
	"test_pulse_stuns_robot_two_seconds",
	"test_radar_blocked_by_crate",
	"test_robots_patrol_own_area",
	"test_scanner_chases_visible_player",
	"test_scanner_returns_to_post",
	"test_scanner_stays_at_post_and_scans",
	"test_tower_activates_after_puzzle",
	"test_tower_blocked_without_power",
	"test_transmission_completes_mission",
	"test_visible_pickup_collects",
	"test_win_screen_blocks_pause",
	"test_win_screen_shows",
	"test_wire_panel_solves"
]

## Rewritten on 2026-12-22 into test_level_current.gd.
const REWRITTEN := [
	"test_player_scene_loads",
	"test_player_walk_up",
	"test_player_walk_down",
	"test_player_walk_left",
	"test_player_walk_right",
	"test_player_idle_preserves_facing",
	"test_player_diagonal_turns_diagonally",
	"test_player_animation_stops_at_wall",
	"test_player_stack_complete",
	"test_walk_bob_and_camera_lookahead",
	"test_interactables_present",
	"test_hud_prompt",
	"test_areas_reachable_by_walking",
	"test_area_medical_entry",
	"test_environment_props_exist",
	"test_medical_floor_uses_medical_atlas",
	"test_medical_props_exist"
]

var t


func _initialize() -> void:
	t = T.new()
	await run()
	quit(t.report("retirement manifest"))


func run() -> void:
	await process_frame
	_suite_files()
	_suite_archive()
	_suite_active_runner()
	_suite_no_active_reference()
	_suite_manifest()


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var text := f.get_as_text()
	f.close()
	return text


func _removed() -> Array:
	var out := []
	for name in RETIRED:
		out.append(name)
	for name in REWRITTEN:
		out.append(name)
	return out


## --- the pass left the four files it promises ----------------------
func _suite_files() -> void:
	t.begin("retirement files")
	t.truthy(_read(RUNNER) != "", "active runner exists")
	t.truthy(_read(MANIFEST) != "", "RETIRED.md exists")
	t.truthy(_read(ARCHIVE) != "", "archived legacy suite exists")
	t.truthy(_read(REWRITTEN_SUITE) != "", "rewritten suite exists")
	var archived = load(ARCHIVE)
	t.truthy(archived is GDScript, "archived legacy suite is a parseable script")


## --- the archive keeps every removed test's original code ----------
func _suite_archive() -> void:
	t.begin("retired code is archived")
	var src := _read(ARCHIVE)
	var archived_funcs := _func_names(src)
	t.eq(archived_funcs.size(), LEGACY_TOTAL, "archive holds the whole legacy suite (117 tests)")
	for name in _removed():
		t.truthy(archived_funcs.has(name), "archive keeps the original function: " + name)
	t.truthy(src.contains("RETIRED"), "archive is marked RETIRED")


## --- the active runner keeps only the still-valid tests ------------
func _suite_active_runner() -> void:
	t.begin("active runner is trimmed")
	var src := _read(RUNNER)
	var funcs := _func_names(src)
	t.eq(funcs.size(), KEPT, "runner keeps exactly the still-valid tests (55)")
	var reg := _registered_names(src)
	t.eq(reg.size(), KEPT, "runner registers exactly 55 tests")
	var leftovers: Array = []
	for name in _removed():
		if funcs.has(name) or reg.has(name):
			leftovers.append(name)
	t.eq(leftovers.size(), 0, "no half-removed test left behind (function and registration both gone)")
	for line in leftovers:
		printerr("    leftover: %s" % line)
	var missing: Array = []
	for name in reg:
		if not funcs.has(name):
			missing.append(name)
	t.eq(missing.size(), 0, "every registered test exists as a function")
	for name in REWRITTEN:
		t.falsy(reg.has(name), "rewritten test is not double-registered here: " + name)


## --- no active suite resurrects a removed test ---------------------
func _suite_no_active_reference() -> void:
	t.begin("no active suite references a removed test")
	var files := _test_files()
	t.gte(files.size(), 10, "test directory scanned (%d files)" % files.size())
	var offenders: Array = []
	for path in files:
		var src := _read(path)
		for name in _removed():
			if src.contains("func " + name + "(") or src.contains('"' + name + '"'):
				offenders.append("%s -> %s" % [path, name])
	t.eq(offenders.size(), 0, "no active suite defines or registers a removed test")
	for line in offenders:
		printerr("    offender: %s" % line)


## --- the manifest documents each retired test ----------------------
func _suite_manifest() -> void:
	t.begin("RETIRED.md documents each retirement")
	var md := _read(MANIFEST)
	t.truthy(md.contains("## Retired (45)"), "manifest has the retired section")
	t.truthy(md.contains("## Rewritten"), "manifest has the rewritten section")
	var undocumented: Array = []
	for name in RETIRED:
		if not md.contains("`" + name + "`"):
			undocumented.append(name)
	t.eq(undocumented.size(), 0, "every retired test is documented with its reason (%d retired)" % RETIRED.size())
	var unpointed: Array = []
	for name in REWRITTEN:
		if not md.contains("`" + name + "`"):
			unpointed.append(name)
	t.eq(unpointed.size(), 0, "every rewrite is pointed at from the manifest (%d rewritten)" % REWRITTEN.size())
	t.truthy(md.contains("scripts/tests/retired/test_legacy_level_suite.gd"), "manifest points at the archive")


## --- helpers -------------------------------------------------------
func _func_names(src: String) -> Array:
	var out := []
	var re := RegEx.create_from_string("func (test_[a-z_0-9]+)\\(")
	for m in re.search_all(src):
		out.append(m.get_string(1))
	return out


func _registered_names(src: String) -> Array:
	var out := []
	for line in src.split("\n"):
		var stripped := line.strip_edges()
		if not stripped.begins_with("for t in ["):
			continue
		var re := RegEx.create_from_string("\"([a-z_0-9]+)\"")
		for m in re.search_all(stripped):
			out.append(m.get_string(1))
	return out


func _test_files() -> Array:
	var out := []
	var dir := DirAccess.open("res://scripts/tests")
	if dir == null:
		return out
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if dir.current_is_dir():
			if entry != "retired" and not entry.begins_with("."):
				_gather(entry, out)
		elif entry.ends_with(".gd"):
			out.append("res://scripts/tests/" + entry)
		entry = dir.get_next()
	dir.list_dir_end()
	return out


func _gather(sub: String, out: Array) -> void:
	var dir := DirAccess.open("res://scripts/tests/" + sub)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.ends_with(".gd"):
			out.append("res://scripts/tests/%s/%s" % [sub, entry])
		entry = dir.get_next()
	dir.list_dir_end()
