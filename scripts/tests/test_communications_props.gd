extends SceneTree
## Last Signal — communications room furnishing tests (2027-01-01).
## Run: godot --path . --script res://scripts/tests/test_communications_props.gd
## (under Xvfb, not --headless: the room scene instantiates sprites.)
## Exit 0 = all checks pass.

const PropsData := preload("res://scripts/levels/rooms/communications/comms_props_data_communications.gd")
const MapData := preload("res://scripts/levels/rooms/communications/ship_map_data_communications.gd")
const ROOM_SCENE := "res://scenes/levels/rooms/communications/communications.tscn"
const SPAWN_IMAGE := Vector2(1110, 352)

var passed := 0
var failed := 0


func _initialize() -> void:
	await _run()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _inside_floor(image_pos: Vector2) -> bool:
	for poly in MapData.floor_polygons():
		# floor_polygons() returns WORLD px; scale back to image px.
		var image_poly := PackedVector2Array()
		for p in poly:
			image_poly.append(p / MapData.MAP_SCALE)
		if Geometry2D.is_point_in_polygon(image_pos, image_poly):
			return true
	return false


func _run() -> void:
	var props: Array = PropsData.PROPS
	check(props.size() >= 55, "at least 55 prop placements (got %d)" % props.size())

	var textures := {}
	var interactables := 0
	for prop in props:
		textures[prop["texture"]] = true
		if String(prop["message"]) != "":
			interactables += 1
		check(_inside_floor(prop["pos"]), "prop %s inside floor polygon" % prop["key"])
		var tex: Texture2D = load(prop["texture"])
		check(tex != null, "texture loads for %s" % prop["key"])
		# Spawn must not sit inside a solid prop rect (image px).
		if prop["solid"]:
			var half := 16.0 * float(prop["scale"])
			var rect := Rect2((prop["pos"] as Vector2) - Vector2(half, half), Vector2(half, half) * 2.0)
			check(not rect.has_point(SPAWN_IMAGE), "spawn clear of solid prop %s" % prop["key"])
	check(textures.size() >= 8, "at least 8 distinct sprites (got %d)" % textures.size())
	check(interactables >= 2, "at least 2 interactable consoles (got %d)" % interactables)

	# Standalone room builds every prop; assembled (standalone=false)
	# builds them too (dual sync via reassembly flatten).
	for standalone in [true, false]:
		var room: Node2D = load(ROOM_SCENE).instantiate()
		room.set("standalone", standalone)
		root.add_child(room)
		await process_frame
		var built := 0
		var consoles := 0
		for child in room.get_children():
			if String(child.name).begins_with("Prop_"):
				built += 1
				if child.is_in_group("interactable"):
					consoles += 1
					check(String(child.get("message")) != "", "console %s has a message" % child.name)
			elif child.name == "CommsProps":
				built += child.get_child_count()
			elif child.name == "CommsFloor":
				check(child.get_child_count() > 60, "room standalone=%s floor tiles > 60 (got %d)" % [standalone, child.get_child_count()])
		check(built == props.size(), "room standalone=%s builds all %d props (got %d)" % [standalone, props.size(), built])
		check(consoles == interactables, "room standalone=%s has %d interactable consoles" % [standalone, interactables])
		root.remove_child(room)
		room.queue_free()
