extends SceneTree
## Last Signal — command_center props tests (furnished 2027-01-01).
## Run: xvfb-run -a godot --path . --script res://scripts/tests/test_command_center_props.gd
## Exit 0 = all checks pass, 1 = any failure. No bare assert().
##
## Verifies the SPLURT furnishing of کنترل مرکزی: every prop in
## command_props_data_command_center.gd is built in standalone play,
## textures load, positions sit inside the floor polygon (and outside
## the hole polygons), the spawn is not inside a solid prop, the
## TransmitConsole exists as an interactable at its canonical spot,
## and the same props survive into the assembled
## level_01_reassembled (dual sync: room children are reparented).

const PropsData := preload("res://scripts/levels/rooms/command_center/command_props_data_command_center.gd")
const MapData := preload("res://scripts/levels/rooms/command_center/ship_map_data_command_center.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/play_command_center.tscn")
const REASSEMBLED_SCENE: PackedScene = preload("res://scenes/levels/level_01_reassembled.tscn")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	await _run()
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS ", label)
	else:
		_failed += 1
		push_error("FAIL " + label)


func _inside_floor(image_pos: Vector2) -> bool:
	var world := image_pos * MapData.MAP_SCALE
	var in_floor := false
	for poly in MapData.floor_polygons():
		if Geometry2D.is_point_in_polygon(world, poly):
			in_floor = true
	for poly in MapData.hole_polygons():
		if Geometry2D.is_point_in_polygon(world, poly):
			return false
	return in_floor


func _run() -> void:
	# --- Data-level checks (no scene) ---
	_check(PropsData.PROPS.size() >= 75,
		"at least 75 prop placements (got %d)" % PropsData.PROPS.size())
	_check(PropsData.PROP_SCALE >= 1.2,
		"prop scale at least 1.2 (got %s)" % PropsData.PROP_SCALE)
	var textures := {}
	var transmit_entries := 0
	for prop in PropsData.PROPS:
		textures[prop["texture"]] = true
		if prop.get("is_transmit_console", false):
			transmit_entries += 1
		_check(_inside_floor(prop["pos"]),
			"prop %s inside floor polygon" % prop["key"])
		var tex: Texture2D = load(prop["texture"])
		_check(tex != null, "texture loads for %s" % prop["key"])
	_check(textures.size() >= 8,
		"at least 8 distinct sprites (got %d)" % textures.size())
	_check(transmit_entries == 1, "exactly one transmit console entry")

	# --- Standalone scene checks ---
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	for i in 10:
		await process_frame
	var room: Node2D = play.get_node_or_null("CommandCenter")
	_check(room != null, "standalone room node exists")
	if room == null:
		play.queue_free()
		return
	var prop_nodes := 0
	var solid_rects: Array[Rect2] = []
	for child in room.get_children():
		if String(child.name).begins_with("Prop_") or child.name == "TransmitConsole":
			prop_nodes += 1
			var shape_node: CollisionShape2D = child.get_node_or_null("CollisionShape2D")
			if shape_node != null and shape_node.shape is RectangleShape2D:
				var size: Vector2 = (shape_node.shape as RectangleShape2D).size
				solid_rects.append(Rect2(child.position - size / 2.0, size))
	var floor_layer: Node2D = room.get_node_or_null("CommandFloor")
	_check(floor_layer != null, "CommandFloor layer exists standalone")
	var floor_tiles := floor_layer.get_child_count() if floor_layer != null else 0
	_check(floor_tiles > 80,
		"floor tiles > 80 standalone (got %d)" % floor_tiles)
	_check(floor_layer != null and floor_layer.z_index == -5,
		"floor layer at z -5")
	var decor_layer: Node2D = room.get_node_or_null("CommandProps")
	_check(decor_layer != null, "CommandProps decor layer exists")
	var decor_nodes := decor_layer.get_child_count() if decor_layer != null else 0
	_check(prop_nodes + decor_nodes == PropsData.PROPS.size(),
		"all props built standalone (%d solid + %d decor = %d)" % [prop_nodes, decor_nodes, PropsData.PROPS.size()])

	var spawn: Vector2 = room.spawn_world()
	var spawn_blocked := false
	for rect in solid_rects:
		if rect.grow(6.0).has_point(spawn):
			spawn_blocked = true
	_check(not spawn_blocked, "spawn not inside a solid prop rect")

	var transmit: Node2D = room.get_node_or_null("TransmitConsole")
	_check(transmit != null, "TransmitConsole exists in standalone room")
	if transmit != null:
		_check(transmit.is_in_group("interactable"),
			"TransmitConsole in interactable group")
		_check(transmit.get("is_transmit_console") == true,
			"TransmitConsole is_transmit_console == true")
		_check(transmit.position == Vector2(820, 230) * MapData.MAP_SCALE,
			"TransmitConsole at canonical world (2460, 690)")
		_check(transmit.has_method("interact") and transmit.has_signal("interacted"),
			"TransmitConsole exposes interact()/interacted")
	var interactables := 0
	for node in get_nodes_in_group("interactable"):
		if play.is_ancestor_of(node):
			interactables += 1
	_check(interactables >= 3,
		"at least 3 interactables standalone (got %d)" % interactables)
	play.queue_free()
	for i in 5:
		await process_frame

	# --- Dual sync: props survive into the assembled level ---
	var level: Node2D = REASSEMBLED_SCENE.instantiate()
	root.add_child(level)
	for i in 10:
		await process_frame
	var level_transmit: Node2D = level.get_node_or_null("TransmitConsole")
	_check(level_transmit != null,
		"TransmitConsole is a direct child of the assembled level")
	if level_transmit != null:
		_check(level_transmit.get("is_transmit_console") == true,
			"assembled TransmitConsole is_transmit_console == true")
	var level_props := 0
	for child in level.get_children():
		if String(child.name).begins_with("Prop_"):
			level_props += 1
	_check(level_props >= 10,
		"solid props present in assembled level (got %d Prop_* nodes)" % level_props)
	var level_floor: Node2D = level.get_node_or_null("CommandFloor")
	_check(level_floor != null and level_floor.get_child_count() > 80,
		"floor present in assembled level (got %d tiles)" % (level_floor.get_child_count() if level_floor != null else 0))
	level.queue_free()
