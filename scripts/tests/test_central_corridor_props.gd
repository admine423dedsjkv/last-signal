extends SceneTree
## Last Signal — central_corridor furnishing tests (2027-01-01).
## Run: godot --path . --script res://scripts/tests/test_central_corridor_props.gd
## (under Xvfb, not --headless). Exit 0 = all pass, 1 = any failure.
## No bare assert() (it hangs the run).

const PropsData := preload("res://scripts/levels/rooms/central_corridor/corridor_props_data_central_corridor.gd")
const MapData := preload("res://scripts/levels/rooms/central_corridor/ship_map_data_central_corridor.gd")
const ROOM_SCENE := "res://scenes/levels/rooms/central_corridor/central_corridor.tscn"

## Door walk-through segments (world px, from test_orion_rooms DOORS
## + the comms open-floor walk): solid props must stay clear of them.
const WALK_SEGMENTS := [
	[Vector2(1977, 744), Vector2(2247, 744)],
	[Vector2(1251, 924), Vector2(1251, 654)],
	[Vector2(1563, 1005), Vector2(1563, 735)],
	[Vector2(2505, 1101), Vector2(2505, 831)],
	[Vector2(972, 1035), Vector2(702, 1035)],
	[Vector2(1254, 1089), Vector2(1254, 1359)],
	[Vector2(2475, 1182), Vector2(2475, 1452)],
	[Vector2(1947, 1470), Vector2(1677, 1470)],
	[Vector2(3000, 1050), Vector2(3330, 1056)],
]

var passed := 0
var failed := 0


func _initialize() -> void:
	await run_tests()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_true(value: bool, label: String) -> void:
	if value:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s" % label)


func run_tests() -> void:
	# --- Data sanity ---
	assert_true(PropsData.PROPS.size() >= 16,
		"at least 16 prop placements (%d)" % PropsData.PROPS.size())
	var textures := {}
	var interactables := 0
	for prop in PropsData.PROPS:
		textures[prop["texture"]] = true
		if prop["message"] != "":
			interactables += 1
	assert_true(textures.size() >= 8,
		"at least 8 distinct sprites (%d)" % textures.size())
	assert_true(interactables >= 2,
		"at least 2 interactables (%d)" % interactables)
	for path in textures.keys():
		assert_true(ResourceLoader.exists(path), "texture exists: " + path)

	# --- Placement: inside floor, outside holes, clear of walks ---
	var floor_polys := MapData.floor_polygons()
	var hole_polys := MapData.hole_polygons()
	var spawn := Vector2(520, 350) * MapData.MAP_SCALE
	for prop in PropsData.PROPS:
		var pos: Vector2 = (prop["pos"] as Vector2) * MapData.MAP_SCALE
		var inside := false
		for poly in floor_polys:
			if Geometry2D.is_point_in_polygon(pos, poly):
				inside = true
		assert_true(inside, "prop inside floor: " + prop["key"])
		for poly in hole_polys:
			assert_true(not Geometry2D.is_point_in_polygon(pos, poly),
				"prop outside hole: " + prop["key"])
		assert_true(pos.distance_to(spawn) > 60.0,
			"prop clear of spawn: " + prop["key"])
		if prop["solid"]:
			# Solid rect half-extent is ~9.6 world px; keep a wide
			# margin from every door walk segment.
			for seg in WALK_SEGMENTS:
				var closest := Geometry2D.get_closest_point_to_segment(pos, seg[0], seg[1])
				assert_true(pos.distance_to(closest) > 45.0,
					"solid prop clear of walk lane: %s" % prop["key"])

	# --- Standalone room builds the props ---
	var room: Node2D = load(ROOM_SCENE).instantiate()
	room.standalone = true
	root.add_child(room)
	await process_frame
	var prop_nodes := 0
	var live_interactables := 0
	for prop in PropsData.PROPS:
		var node := room.get_node_or_null("Prop_" + prop["key"])
		if node == null:
			node = room.get_node_or_null("CorridorProps/Decor_" + prop["key"])
		assert_true(node != null, "prop node built: " + prop["key"])
		if node != null:
			prop_nodes += 1
			var sprite := node.get_node_or_null("Sprite_" + prop["key"])
			if sprite == null and node is Sprite2D:
				sprite = node
			assert_true(sprite != null and sprite.texture != null,
				"prop sprite has texture: " + prop["key"])
		if prop["message"] != "" and node != null:
			live_interactables += 1
			assert_true(node.is_in_group("interactable"),
				"interactable in group: " + prop["key"])
			assert_true(str(node.get("message")) == prop["message"],
				"interactable Persian message: " + prop["key"])
			assert_true(node.has_method("interact"),
				"interactable has interact(): " + prop["key"])
	assert_true(prop_nodes == PropsData.PROPS.size(),
		"all props built (%d/%d)" % [prop_nodes, PropsData.PROPS.size()])
	assert_true(live_interactables >= 2, "live interactables present")

	# Spawn and door centres are not inside any solid prop rect.
	var half := 32.0 * PropsData.PROP_SCALE * 0.5
	var points := [spawn]
	for door_data in MapData.DOORS:
		points.append((door_data["pos"] as Vector2) * MapData.MAP_SCALE)
	for point in points:
		for prop in PropsData.PROPS:
			if not prop["solid"]:
				continue
			var pos: Vector2 = (prop["pos"] as Vector2) * MapData.MAP_SCALE
			var rect := Rect2(pos - Vector2(half, half), Vector2(half, half) * 2.0)
			assert_true(not rect.has_point(point),
				"spawn/door clear of solid prop: " + prop["key"])
	room.queue_free()
