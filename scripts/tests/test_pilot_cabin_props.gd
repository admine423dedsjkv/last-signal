extends SceneTree
## Last Signal — pilot_cabin furniture tests (2027-01-01).
## Run: godot --path . --script res://scripts/tests/test_pilot_cabin_props.gd
## (under Xvfb, not --headless). Exit 0 = all checks pass.
##
## The furnished pilot cabin: SPLURT props from
## pilot_props_data_pilot_cabin.gd must build in BOTH standalone play
## and the plain room scene (standalone == false, the form the
## reassembly level instances and flattens — dual sync), sit inside
## the floor polygon, keep spawn clear, and expose the flight
## console + personal locker as Persian-message interactables.

const PropsData := preload("res://scripts/levels/rooms/pilot_cabin/pilot_props_data_pilot_cabin.gd")
const MapData := preload("res://scripts/levels/rooms/pilot_cabin/ship_map_data_pilot_cabin.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/pilot_cabin/play_pilot_cabin.tscn")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/pilot_cabin/pilot_cabin.tscn")

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS ", label)
	else:
		_failed += 1
		push_error("FAIL " + label)


func _prop_nodes(room: Node) -> Array:
	var out: Array = []
	for child in room.get_children():
		var n := String(child.name)
		if n.begins_with("Prop_") or n.begins_with("Interactable_"):
			out.append(child)
		elif n == "PilotProps":
			for decor in child.get_children():
				out.append(decor)
	return out


func _initialize() -> void:
	# --- data sanity ---
	_check(PropsData.PROPS.size() >= 85, "at least 85 prop placements (%d)" % PropsData.PROPS.size())
	_check(absf(PropsData.PROP_SCALE - 1.2) < 0.001, "prop scale is 1.2")
	for zone in PropsData.FLOOR_TEXTURES:
		_check(load(PropsData.FLOOR_TEXTURES[zone]) != null, "floor texture loads: " + zone)
	var textures := {}
	for entry in PropsData.PROPS:
		textures[entry["texture"]] = true
		_check(load(entry["texture"]) != null, "texture loads: " + entry["key"])
	_check(textures.size() >= 8, "at least 8 distinct sprites (%d)" % textures.size())

	# --- standalone play builds every prop ---
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	var room: Node2D = play.room
	_check(room != null, "standalone room exists")
	var nodes := _prop_nodes(room)
	_check(nodes.size() == PropsData.PROPS.size(),
		"standalone prop count %d == data %d" % [nodes.size(), PropsData.PROPS.size()])
	var floor_layer: Node = room.get_node_or_null("PilotFloor")
	_check(floor_layer != null, "standalone floor layer exists")
	if floor_layer != null:
		_check(floor_layer.get_child_count() > 100,
			"standalone floor tiles > 100 (%d)" % floor_layer.get_child_count())
		_check(floor_layer.z_index == -5, "floor layer z is -5")

	# --- positions inside floor, spawn clear of solids ---
	var polys: Array = MapData.floor_polygons()
	var spawn: Vector2 = room.spawn_world()
	for entry in PropsData.PROPS:
		var world: Vector2 = (entry["pos"] as Vector2) * MapData.MAP_SCALE
		var inside := false
		for poly in polys:
			if Geometry2D.is_point_in_polygon(world, poly):
				inside = true
		_check(inside, "inside floor polygon: " + entry["key"])
	for node in nodes:
		if node is StaticBody2D:
			for child in node.get_children():
				if child is CollisionShape2D and child.shape is RectangleShape2D:
					var rect := Rect2(node.global_position - child.shape.size / 2.0, child.shape.size)
					_check(not rect.has_point(spawn), "spawn clear of " + String(node.name))
					var door_world := Vector2(279, 345) * MapData.MAP_SCALE
					_check(not rect.has_point(door_world), "door clear of " + String(node.name))
					var path_rect := Rect2(Vector2(170, 336) * MapData.MAP_SCALE,
						Vector2(110, 26) * MapData.MAP_SCALE)
					_check(not rect.intersects(path_rect), "spawn-door path clear of " + String(node.name))

	# --- interactables with Persian messages ---
	var interactables: Array = []
	for node in nodes:
		if node.is_in_group("interactable"):
			interactables.append(node)
	_check(interactables.size() >= 2, "at least 2 interactables (%d)" % interactables.size())
	for node in interactables:
		_check(str(node.get("message")).length() > 10,
			"Persian message on " + String(node.name))
		_check(str(node.get("interact_label")).length() > 0,
			"interact label on " + String(node.name))
		_check(node.has_method("interact") and node.has_method("set_highlighted"),
			"interact interface on " + String(node.name))
	play.queue_free()
	await process_frame

	# --- dual sync: plain room (standalone == false) builds props too ---
	var plain: Node2D = ROOM_SCENE.instantiate()
	root.add_child(plain)
	await process_frame
	await process_frame
	_check(plain.standalone == false, "plain room is not standalone")
	_check(_prop_nodes(plain).size() == PropsData.PROPS.size(),
		"assembled-form prop count matches data")
	var plain_floor: Node = plain.get_node_or_null("PilotFloor")
	_check(plain_floor != null and plain_floor.get_child_count() > 100,
		"assembled-form floor tiles > 100 (%d)" % (plain_floor.get_child_count() if plain_floor != null else 0))
	plain.queue_free()

	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
