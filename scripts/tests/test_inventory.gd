extends SceneTree
## Last Signal — inventory/backpack tests (2027-01-01, director
## instruction Telegram 1562). Items picked up are stored in the
## Inventory autoload, shown in a Persian RTL panel (Tab/I), survive
## room changes and death/respawn, and leave the backpack when
## consumed (guide parts on assembly).

const T := preload("res://scripts/tests/test_lib.gd")
const ROOM_SCENE: PackedScene = preload(
	"res://scenes/levels/rooms/engine_room/engine_room.tscn")

var t
var inv: Node


func _initialize() -> void:
	t = T.new()
	await run()
	quit(t.report("inventory"))


func run() -> void:
	await process_frame
	inv = root.get_node_or_null("Inventory")
	t.truthy(inv != null, "Inventory autoload exists")
	if inv == null:
		return
	inv.call("clear")

	t.begin("api")
	t.truthy(bool(inv.call("is_empty")), "starts empty")
	inv.call("add", "energy_cell", 2)
	inv.call("add", "energy_cell", 1)
	t.eq(int(inv.call("count", "energy_cell")), 3, "add stacks counts")
	t.truthy(bool(inv.call("has", "energy_cell")), "has() true")
	inv.call("remove", "energy_cell", 1)
	t.eq(int(inv.call("count", "energy_cell")), 2, "remove decrements")
	inv.call("remove", "energy_cell", 5)
	t.falsy(bool(inv.call("has", "energy_cell")), "remove past zero erases")

	t.begin("catalog")
	for item_id in ["energy_cell", "fuse", "guide_battery",
			"guide_processor", "guide_servo", "keycard", "medicine"]:
		inv.call("add", item_id, 1)
	var entries: Array = inv.call("entries")
	t.eq(entries.size(), 7, "seven catalogue entries listed")
	for e in entries:
		t.truthy(str(e["name_fa"]).length() > 2,
			"Persian name: " + str(e["id"]))
		t.truthy(str(e["desc_fa"]).length() > 5,
			"Persian description: " + str(e["id"]))
		t.truthy(ResourceLoader.exists(str(e["icon"])),
			"icon exists: " + str(e["id"]))

	t.begin("panel")
	var panel: Node = inv.get_node_or_null("InventoryPanel")
	t.truthy(panel != null, "panel built by autoload")
	t.falsy(bool(panel.call("is_open")), "panel starts closed")
	panel.call("open")
	await process_frame
	t.truthy(bool(panel.call("is_open")), "panel opens")
	t.truthy(paused, "game pauses while panel open")
	panel.call("close")
	t.falsy(bool(panel.call("is_open")), "panel closes")
	t.falsy(paused, "game resumes after close")
	t.truthy(InputMap.has_action("inventory_toggle"),
		"inventory_toggle action exists (Tab/I)")

	t.begin("pickup wiring + respawn")
	inv.call("clear")
	var room: Node2D = ROOM_SCENE.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var puzzle: Node = room.get_node_or_null("GuidePartsPuzzle")
	t.truthy(puzzle != null, "guide parts puzzle present")
	if puzzle != null:
		for pickup in puzzle.call("pickups"):
			pickup.call("interact")
		await process_frame
		t.eq(int(inv.call("count", "guide_battery")), 1,
			"battery pickup stored in backpack")
		t.eq(int(inv.call("count", "guide_processor")), 1,
			"processor pickup stored in backpack")
		t.eq(int(inv.call("count", "guide_servo")), 1,
			"servo pickup stored in backpack")
		var robot: Node = room.get_node_or_null("GuideRobot")
		t.truthy(robot != null, "guide robot present")
		if robot != null:
			robot.call("interact")
			await process_frame
			t.falsy(bool(inv.call("has", "guide_battery")),
				"parts leave backpack on assembly")
	# Death/respawn only repositions the player (wiring copies);
	# the autoload backpack must be untouched by it.
	inv.call("add", "keycard", 1)
	var player: Node = get_first_node_in_group("player")
	if player != null:
		player.set("global_position", Vector2.ZERO)
	await process_frame
	t.eq(int(inv.call("count", "keycard")), 1,
		"backpack survives respawn repositioning")
	room.queue_free()
	inv.call("clear")
