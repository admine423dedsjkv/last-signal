extends SceneTree
## Last Signal — team docs integrity suite (tester role, 2027-01-01).
##
## The multi-role team works from files in docs/team/, so a missing role
## doc or a duplicated dialogue id silently breaks the next role's work.
## This suite guards: every role doc exists, the README lists every role,
## the shared team chat exists, and the writer's dialogue ids (D-01..D-68,
## W-01..W-83) are unique and contiguous in the dialogue tables.
## Exit code 0 = all passed, 1 = any failure.

const T := preload("res://scripts/tests/test_lib.gd")

const ROLE_DOCS := [
	"00-team-lead.md",
	"01-game-designer.md",
	"02-sound-designer.md",
	"03-character-enemy-designer.md",
	"04-coder.md",
	"05-level-designer.md",
	"06-puzzle-designer.md",
	"07-writer.md",
	"08-tester.md",
]

var t


func _initialize() -> void:
	t = T.new()
	await run()
	var code: int = t.report("team docs")
	quit(code)


func _read(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func run() -> void:
	await process_frame
	_suite_role_docs()
	_suite_dialogue_ids()


func _suite_role_docs() -> void:
	t.begin("team role docs")
	var readme := _read("res://docs/team/README.md")
	t.truthy(readme != "", "docs/team/README.md exists and is non-empty")
	for doc in ROLE_DOCS:
		var body := _read("res://docs/team/" + doc)
		t.truthy(body.length() > 200, "role doc %s exists and is substantive" % doc)
		t.truthy(readme.contains(doc), "README lists %s" % doc)
	var chat := _read("res://docs/team/TEAM-CHAT.md")
	t.truthy(chat != "", "shared team chat docs/team/TEAM-CHAT.md exists")
	var story := _read("res://docs/storyline-fa.md")
	t.truthy(story != "", "official storyline docs/storyline-fa.md exists")


func _suite_dialogue_ids() -> void:
	t.begin("writer dialogue ids")
	var body := _read("res://docs/team/07-writer.md")
	t.truthy(body != "", "07-writer.md readable")
	# Dialogue rows are markdown table rows whose first cell is the id.
	var seen := {}
	var d_nums: Array[int] = []
	var w_nums: Array[int] = []
	for line in body.split("\n"):
		var s := line.strip_edges()
		if not s.begins_with("|"):
			continue
		var cells := s.split("|")
		if cells.size() < 3:
			continue
		var id := cells[1].strip_edges()
		if id.length() == 4 and (id.begins_with("D-") or id.begins_with("W-")) \
				and id.substr(2).is_valid_int():
			t.falsy(seen.has(id), "dialogue id %s is unique" % id)
			seen[id] = true
			if id.begins_with("D-"):
				d_nums.append(int(id.substr(2)))
			else:
				w_nums.append(int(id.substr(2)))
	d_nums.sort()
	w_nums.sort()
	t.eq(d_nums.size(), 68, "68 designer dialogue lines D-01..D-68")
	t.eq(w_nums.size(), 83, "83 writer dialogue lines W-01..W-83")
	var d_ok := d_nums.size() == 68
	for i in d_nums.size():
		if d_nums[i] != i + 1:
			d_ok = false
	t.truthy(d_ok, "D ids are contiguous 1..68")
	var w_ok := w_nums.size() == 83
	for i in w_nums.size():
		if w_nums[i] != i + 1:
			w_ok = false
	t.truthy(w_ok, "W ids are contiguous 1..83")
	t.truthy(body.contains("اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن"),
		"locked final-warning line present verbatim")
