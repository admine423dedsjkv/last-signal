extends SceneTree
## Last Signal — engine_room (نیروگاه) furnishing tests (2027-01-01).
## Run: godot --path . --script res://scripts/tests/test_engine_room_props.gd
## (under Xvfb, not --headless). Exit 0 = all checks pass.
##
## Verifies the SPLURT prop layout: data sanity (count, distinct
## sprites, textures load, positions inside the floor polygon, spawn
## and doorway clear of solid props) and the live room scene (props
## built unconditionally, so standalone AND reassembled level_01 both
## get them; two interactable consoles with Persian messages).

const PropsData := preload("res://scripts/levels/rooms/engine_room/engine_props_data_engine_room.gd")
const MapData := preload("res://scripts/levels/rooms/engine_room/ship_map_data_engine_room.gd")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/engine_room/engine_room.tscn")

var _passed := 0
var _failed := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
		print("PASS ", label)
	else:
		_failed += 1
		push_error("FAIL " + label)
		print("FAIL ", label)


func _inside_floor(image_pos: Vector2) -> bool:
	var world := image_pos * MapData.MAP_SCALE
	for poly in MapData.floor_polygons():
		if Geometry2D.is_point_in_polygon(world, poly):
			return true
	return false


func _initialize() -> void:
	# --- data checks ---
	_check(PropsData.PROPS.size() >= 65, "at least 65 prop placements (%d)" % PropsData.PROPS.size())
	_check(PropsData.PROP_SCALE == 1.2, "prop scale is 1.2 (SS13 tile parity)")
	var textures := {}
	var consoles := 0
	var half_cell: float = PropsData.CELL * PropsData.PROP_SCALE * 0.5
	for prop in PropsData.PROPS:
		textures[prop["texture"]] = true
		var tex: Texture2D = load(prop["texture"])
		_check(tex != null, "texture loads: " + str(prop["key"]))
		_check(_inside_floor(prop["pos"]), "inside floor polygon: " + str(prop["key"]))
		if str(prop.get("message", "")) != "":
			consoles += 1
			_check(str(prop["message"]).length() > 10, "Persian console message: " + str(prop["key"]))
		if bool(prop["solid"]):
			var world: Vector2 = (prop["pos"] as Vector2) * MapData.MAP_SCALE
			var rect := Rect2(world - Vector2(half_cell, half_cell), Vector2(half_cell, half_cell) * 2.0)
			_check(not rect.has_point(MapData.SPAWN_IMAGE * MapData.MAP_SCALE),
				"spawn clear of solid prop: " + str(prop["key"]))
			for door in MapData.DOORS:
				_check(not rect.has_point((door["pos"] as Vector2) * MapData.MAP_SCALE),
					"doorway clear of solid prop: " + str(prop["key"]))
	_check(textures.size() >= 8, "at least 8 distinct sprites (%d)" % textures.size())
	_check(consoles >= 2, "at least 2 interactable consoles (%d)" % consoles)

	# --- live scene checks (standalone flag left false on purpose:
	# props must build unconditionally for the reassembled level too) ---
	var room: Node2D = ROOM_SCENE.instantiate()
	root.add_child(room)
	await process_frame
	var layer: Node = room.get_node_or_null("EngineProps")
	_check(layer != null, "EngineProps layer built without standalone")
	var floor_layer: Node = room.get_node_or_null("EngineFloor")
	_check(floor_layer != null, "EngineFloor layer built without standalone")
	if floor_layer != null:
		_check(floor_layer.get_child_count() > 80,
			"floor tile count > 80 (%d)" % floor_layer.get_child_count())
		var spawn_world: Vector2 = MapData.SPAWN_IMAGE * MapData.MAP_SCALE
		var cell_world: float = PropsData.FLOOR_CELL_IMAGE * MapData.MAP_SCALE
		var spawn_covered := false
		for tile in floor_layer.get_children():
			if (tile as Node2D).position.distance_to(spawn_world) < cell_world:
				spawn_covered = true
		_check(spawn_covered, "floor tiles cover the spawn cell")
	var built := 0
	var live_consoles := 0
	for child in room.get_children():
		if String(child.name).begins_with("Prop_") or String(child.name).begins_with("Console_"):
			built += 1
		# Guide robot + its part pickups are interactables too, but not
		# consoles (own suite: test_engine_room_guide).
		if child.is_in_group("interactable") \
				and String(child.name).begins_with("Console_"):
			live_consoles += 1
			_check(child.has_signal("interacted"), "console has interacted signal: " + String(child.name))
			_check(str(child.get("message")).length() > 10, "console message live: " + String(child.name))
			_check(child.get("is_transmit_console") == false, "not a transmit console: " + String(child.name))
	if layer != null:
		built += layer.get_child_count()
	_check(built == PropsData.PROPS.size(), "all props built in scene (%d/%d)" % [built, PropsData.PROPS.size()])
	_check(live_consoles >= 2, "live interactable consoles (%d)" % live_consoles)
	room.queue_free()

	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
