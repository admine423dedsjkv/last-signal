extends SceneTree
## Last Signal — Orion rooms separation tests (worker B4, 2026-11-30).
## Run: godot --headless --path . --script res://scripts/tests/test_orion_rooms.gd
## Exit code 0 = all pass, 1 = any failure. No bare assert() (it hangs the run).
## Same runner pattern as scripts/tests/test_runner.gd; this file is
## additive — test_runner.gd is untouched. Walk constants come from the
## verified partition (work/partition-analysis/partition8_report.json):
## 45 image px each side of each door centre along the passage axis,
## straight segment verified inside the floor polygon.

var passed := 0
var failed := 0

## room key -> {name, standalone door count, spawn (world), rect centre (world), wall segments}
const ROOMS := {
	"central_corridor": {"name": "راهروی مرکزی", "doors": 8, "spawn": Vector2(1560, 1050), "centre": Vector2(1890, 1020), "walls": 135},
	"laboratory": {"name": "آزمایشگاه تحقیقاتی", "doors": 2, "spawn": Vector2(1464, 672), "centre": Vector2(1464, 597), "walls": 46},
	"command_center": {"name": "کنترل مرکزی", "doors": 2, "spawn": Vector2(2490, 726), "centre": Vector2(2490, 726), "walls": 47},
	"medical_wing": {"name": "بخش پزشکی", "doors": 2, "spawn": Vector2(1425, 1509), "centre": Vector2(1422, 1509), "walls": 27},
	"engine_room": {"name": "نیروگاه", "doors": 1, "spawn": Vector2(2487, 1527), "centre": Vector2(2487, 1527), "walls": 29},
	"pilot_cabin": {"name": "کابین خلبان", "doors": 1, "spawn": Vector2(528, 1059), "centre": Vector2(528, 1059), "walls": 26},
	"communications": {"name": "محوطه‌ی مخابرات", "doors": 0, "spawn": Vector2(3330, 1056), "centre": Vector2(3330, 1056), "walls": 40},
}

## Canonical doors (level_01.gd:48-58 + sides): pos/rot (world), the room
## on the far side, and the verified walk-through start/target + action.
const DOORS := [
	{"index": 1, "pos": Vector2(2112, 744), "rot": 90.0, "room": "command_center", "start": Vector2(1977, 744), "target": Vector2(2247, 744), "action": "move_right", "axis": "x"},
	{"index": 2, "pos": Vector2(1251, 789), "rot": 0.0, "room": "laboratory", "start": Vector2(1251, 924), "target": Vector2(1251, 654), "action": "move_up", "axis": "y"},
	{"index": 3, "pos": Vector2(1563, 870), "rot": 0.0, "room": "laboratory", "start": Vector2(1563, 1005), "target": Vector2(1563, 735), "action": "move_up", "axis": "y"},
	{"index": 4, "pos": Vector2(2505, 966), "rot": 0.0, "room": "command_center", "start": Vector2(2505, 1101), "target": Vector2(2505, 831), "action": "move_up", "axis": "y"},
	{"index": 5, "pos": Vector2(837, 1035), "rot": 90.0, "room": "pilot_cabin", "start": Vector2(972, 1035), "target": Vector2(702, 1035), "action": "move_left", "axis": "x"},
	{"index": 6, "pos": Vector2(1254, 1224), "rot": 0.0, "room": "medical_wing", "start": Vector2(1254, 1089), "target": Vector2(1254, 1359), "action": "move_down", "axis": "y"},
	{"index": 7, "pos": Vector2(2475, 1317), "rot": 0.0, "room": "engine_room", "start": Vector2(2475, 1182), "target": Vector2(2475, 1452), "action": "move_down", "axis": "y"},
	{"index": 8, "pos": Vector2(1812, 1470), "rot": 90.0, "room": "medical_wing", "start": Vector2(1947, 1470), "target": Vector2(1677, 1470), "action": "move_left", "axis": "x"},
]

## Comms has no door: open-floor walk from the corridor east arm.
const COMMS_WALK := {"start": Vector2(3000, 1050), "target": Vector2(3330, 1056), "room": "communications"}


func _initialize() -> void:
	await run_tests()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func assert_true(value: bool, label: String) -> void:
	assert_eq(value, true, label)


func assert_near(actual: float, expected: float, tol: float, label: String) -> void:
	if absf(actual - expected) <= tol:
		passed += 1
		print("PASS %s (%.1f ~= %.1f)" % [label, actual, expected])
	else:
		failed += 1
		push_error("FAIL %s: expected %.1f +/- %.1f, got %.1f" % [label, expected, tol, actual])


func run_tests() -> void:
	await process_frame
	for t in ["test_room_data_identity", "test_room_scenes_load", "test_standalone_rooms",
			"test_reassembly_loads", "test_reassembly_area_names",
			"test_reassembly_walk_throughs", "test_reassembly_closed_door_blocks_ray"]:
		paused = false
		var v = await call(t)
		if v == true:
			passed += 1
			print("PASS %s" % t)
		else:
			failed += 1
			push_error("FAIL %s: did not return true (runtime error?)" % t)
		# Let freed nodes leave their groups before the next test.
		await process_frame


func _poly_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5


func _total_area(polys: Array) -> float:
	var a := 0.0
	for p in polys:
		a += _poly_area(p)
	return a


func _room_data(key: String):
	return load("res://scripts/levels/rooms/%s/ship_map_data_%s.gd" % [key, key])


## (a) Geometry identity: union of the 7 room floors == the original
## floor, with no overlaps; hole parts sum to the original holes; wall
## segment lengths sum to the original outline + hole perimeters.
## Data files round to 0.001 image px, so tolerances are in world px^2.
func test_room_data_identity() -> bool:
	var orig = load("res://scripts/levels/ship_map_data.gd")
	# The outline encloses the holes, so the true floor area is the
	# outline area MINUS the hole areas (all in world px^2).
	var orig_floor := _total_area(orig.polygons(false)) - _total_area(orig.polygons(true))
	var orig_holes := _total_area(orig.polygons(true))
	var all_floors: Array[PackedVector2Array] = []
	var room_sum := 0.0
	var hole_sum := 0.0
	var wall_len := 0.0
	var hole_parts := 0
	for key in ROOMS.keys():
		var data = _room_data(key)
		var floors: Array = data.floor_polygons()
		for p in floors:
			all_floors.append(p)
		room_sum += _total_area(floors)
		var holes: Array = data.hole_polygons()
		hole_parts += holes.size()
		hole_sum += _total_area(holes)
		for seg in data.wall_segments():
			wall_len += (seg[1] as Vector2).distance_to(seg[0])
	# No overlaps: pairwise intersection area (a - (a - b)) must be ~0.
	var max_overlap := 0.0
	for i in all_floors.size():
		for j in range(i + 1, all_floors.size()):
			var inter := _total_area([all_floors[i]]) - _total_area(Geometry2D.clip_polygons(all_floors[i], all_floors[j]))
			max_overlap = maxf(max_overlap, inter)
	assert_true(max_overlap < 1.0, "room floors do not overlap (max %.2f px^2)" % max_overlap)
	# Union via pairwise merge_polygons (two single polygons -> union).
	var acc: Array = []
	for p in all_floors:
		acc = _union_one(acc, p)
	var union_area := _total_area(acc)
	assert_near(room_sum, orig_floor, 200.0, "room floor areas sum == original floor")
	assert_near(union_area, orig_floor, 200.0, "union of room floors == original floor")
	assert_near(hole_sum, orig_holes, 100.0, "hole parts sum == original holes")
	assert_eq(hole_parts, 8, "4 holes split into 8 parts")
	assert_near(wall_len, 6732.28 * 3.0, 5.0, "wall length == original perimeter x3")
	# Each room contains its own rect centre and no other room's.
	for key in ROOMS.keys():
		var data = _room_data(key)
		var centre: Vector2 = ROOMS[key]["centre"]
		var inside := false
		for p in data.floor_polygons():
			if Geometry2D.is_point_in_polygon(centre, p):
				inside = true
		assert_true(inside, "room %s contains its rect centre" % key)
	return true


## Union one polygon into a set: merge with each member until it joins
## one (merge of two disjoint polygons returns both, unchanged).
func _union_one(acc: Array, p: PackedVector2Array) -> Array:
	var out: Array = []
	var pending := p
	for q in acc:
		var m: Array = Geometry2D.merge_polygons(q, pending)
		if m.size() == 1:
			pending = m[0]
		else:
			out.append(q)
	out.append(pending)
	return out


## (b) Each room scene loads, builds its walls, and (not standalone)
## builds no runtime visuals and no doors. FLOOR BAKE (2026-12-05):
## the room scene now CARRIES its floor baked in (ShipMap in every
## room; LabBlock/LabFloor in the lab; MedbayFloor in the medbay) —
## that is the point of the bake (visible in the editor). What must
## still hold in reassembly mode is that the room builds NOTHING at
## runtime: no doors, no block walls, no props. The baked floor
## itself is dropped again by _flatten_rooms in reassembly, so the
## level keeps its single canonical floor (see test_reassembly_loads).
func test_room_scenes_load() -> bool:
	for key in ROOMS.keys():
		var scene: PackedScene = load("res://scenes/levels/rooms/%s/%s.tscn" % [key, key])
		assert_true(scene != null, "room scene loads: " + key)
		var room: Node2D = scene.instantiate()
		root.add_child(room)
		await process_frame
		var walls: StaticBody2D = room.get_node_or_null("ShipWalls")
		assert_true(walls != null, "room has ShipWalls: " + key)
		var shapes := 0
		for child in walls.get_children():
			if child is CollisionShape2D:
				shapes += 1
		assert_eq(shapes, ROOMS[key]["walls"], "room wall segments: " + key)
		assert_true(room.get_node_or_null("ShipMap") != null, "room has baked ShipMap: " + key)
		if key == "laboratory":
			var floor: Node = room.get_node_or_null("LabBlock/LabFloor")
			assert_true(floor != null and floor.get_child_count() == 948, "room has baked LabFloor (948): " + key)
		elif key == "medical_wing":
			var floor2: Node = room.get_node_or_null("MedbayFloor")
			assert_true(floor2 != null and floor2.get_child_count() == 525, "room has baked MedbayFloor (525): " + key)
		else:
			assert_true(room.get_node_or_null("LabBlock") == null and room.get_node_or_null("MedbayFloor") == null, "room has no block floor: " + key)
		assert_true((key != "laboratory" or room.find_child("LabWalls", true, false) != null) and (key != "medical_wing" or room.find_child("MedbayClinicWalls", true, false) != null), "clinic/lab block walls build unconditionally (dual sync): " + key)
		assert_true((key != "laboratory" or room.find_child("LabProps", true, false) != null) and (key != "medical_wing" or room.find_child("MedbayProps", true, false) != null), "clinic/lab props build unconditionally (dual sync): " + key)
		assert_true(room.find_child("AutoDoor*", true, false) == null, "room builds no doors in reassembly mode: " + key)
		room.queue_free()
		await process_frame
	return true


## (c) Each standalone room loads via its launcher, spawns its player
## at its spawn, has its mission + its door copies, and the player can
## move (max displacement over 4 directions >= 50 world px).
func test_standalone_rooms() -> bool:
	for key in ROOMS.keys():
		var scene: PackedScene = load("res://scenes/levels/rooms/%s/play_%s.tscn" % [key, key])
		assert_true(scene != null, "play scene loads: " + key)
		var play: Node2D = scene.instantiate()
		root.add_child(play)
		await process_frame
		await physics_frame
		await physics_frame
		var player: CharacterBody2D = play.get_node_or_null("Player")
		assert_true(player != null, "standalone has Player: " + key)
		assert_true(play.get_node_or_null("Mission") != null, "standalone has Mission: " + key)
		assert_eq(play.current_area, ROOMS[key]["name"], "standalone area name: " + key)
		var spawn: Vector2 = ROOMS[key]["spawn"]
		assert_true(player.global_position.distance_to(spawn) < 1.0, "player at spawn: " + key)
		var doors := 0
		for node in get_nodes_in_group("doors"):
			if play.is_ancestor_of(node):
				doors += 1
		assert_eq(doors, ROOMS[key]["doors"], "standalone door copies: " + key)
		# A room with a destiny board opens it once on entry and
		# freezes the player while it is open: dismiss it first,
		# the way a player would, so the movement check measures
		# the player, not the modal. (The Esc/B paths are covered
		# in the room's own suite.)
		var mission: Node = play.get_node_or_null("Mission")
		if mission != null and mission.has_method("_close_board"):
			mission._close_board()
		var max_move := 0.0
		for action in ["move_right", "move_left", "move_down", "move_up"]:
			player.global_position = spawn
			player.velocity = Vector2.ZERO
			Input.action_press(action)
			for i in 30:
				await physics_frame
			Input.action_release(action)
			max_move = maxf(max_move, player.global_position.distance_to(spawn))
		assert_true(max_move >= 50.0, "player can move in standalone room: %s (max %.0f px)" % [key, max_move])
		play.queue_free()
		await process_frame
	return true


## (d) Reassembly: exactly 1 Player at (1560,1050), 1 Mission, 8 doors
## with original pos/rot from the canonical script, 350 wall shapes,
## one full-texture sprite, no per-room door copies (all 8 doors use
## the shared door script).
func test_reassembly_loads() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01_reassembled.tscn")
	assert_true(scene != null, "reassembly scene loads")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	await physics_frame
	var player: CharacterBody2D = level.get_node_or_null("Player")
	assert_true(player != null, "reassembly has Player")
	assert_eq(player.global_position, Vector2(1560, 1050), "player at canonical spawn")
	var players := 0
	for node in get_nodes_in_group("player"):
		if level.is_ancestor_of(node):
			players += 1
	assert_eq(players, 1, "exactly one Player")
	assert_true(level.get_node_or_null("Mission") != null, "reassembly has Mission")
	var missions := 0
	for child in level.get_children():
		if child.name == "Mission":
			missions += 1
	assert_eq(missions, 1, "exactly one Mission")
	var walls: StaticBody2D = level.get_node_or_null("ShipWalls")
	assert_true(walls != null, "reassembly has ShipWalls")
	var shapes := 0
	for child in walls.get_children():
		if child is CollisionShape2D:
			shapes += 1
	assert_eq(shapes, 350, "reassembly wall shapes == 350")
	var sprite: Sprite2D = level.get_node_or_null("ShipMap")
	assert_true(sprite != null, "reassembly has ShipMap sprite")
	assert_true(sprite.texture != null and sprite.texture is Texture2D, "ShipMap has texture")
	assert_eq(sprite.scale, Vector2.ONE, "ShipMap scale 1.0 (full texture)")
	# FLOOR BAKE (2026-12-05): the rooms' baked floor visuals are
	# dropped by _flatten_rooms — the level keeps exactly one ShipMap
	# (its own, baked into level_01_reassembled.tscn) and no per-cell
	# block floors.
	var shipmaps := 0
	for child in level.get_children():
		if child.name == "ShipMap":
			shipmaps += 1
	assert_eq(shipmaps, 1, "reassembly has exactly one ShipMap")
	assert_true(level.get_node_or_null("LabBlock") != null, "reassembly keeps baked LabBlock (dual sync)")
	assert_true(level.get_node_or_null("MedbayFloor") != null, "reassembly keeps baked MedbayFloor (dual sync)")
	for d in DOORS:
		var door: Node = level.get_node_or_null("AutoDoor%d" % d["index"])
		assert_true(door != null, "door present: AutoDoor%d" % d["index"])
		assert_eq(door.position, d["pos"], "door pos: AutoDoor%d" % d["index"])
		assert_eq(door.rotation_degrees, d["rot"], "door rot: AutoDoor%d" % d["index"])
		assert_eq(door.get_script().resource_path, "res://scripts/interaction/door.gd",
			"door uses shared script: AutoDoor%d" % d["index"])
	assert_eq(level.current_area, "راهروی مرکزی", "reassembly starts in corridor")
	level.queue_free()
	await process_frame
	return true


## (e) All 7 area names resolve: teleporting the player to each room
## rect centre reports that room's name via current_area.
func test_reassembly_area_names() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01_reassembled.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	await physics_frame
	var player: CharacterBody2D = level.get_node("Player")
	for key in ROOMS.keys():
		player.global_position = ROOMS[key]["centre"]
		player.velocity = Vector2.ZERO
		await physics_frame
		await physics_frame
		assert_eq(level.current_area, ROOMS[key]["name"], "area name at centre: " + key)
	level.queue_free()
	await process_frame
	return true


## (f) Corridor -> each room walk-throughs: the player walks through
## each door (sensor opens it) and ends up on the room side with the
## room's area name; comms walks the open east arm (no door).
func test_reassembly_walk_throughs() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01_reassembled.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	await physics_frame
	var player: CharacterBody2D = level.get_node("Player")
	for d in DOORS:
		var ok := await _walk_once(level, player, d["start"], d["target"], d["action"], d["axis"], d["pos"], d["room"])
		assert_true(ok, "walk through door %d into %s" % [d["index"], d["room"]])
		assert_eq(level.current_area, ROOMS[d["room"]]["name"], "area after door %d" % d["index"])
	var ok_comms := await _walk_once(level, player, COMMS_WALK["start"], COMMS_WALK["target"],
		"move_right", "x", Vector2(3090, 1050), "communications")
	assert_true(ok_comms, "walk into communications (open floor)")
	assert_eq(level.current_area, ROOMS["communications"]["name"], "area after comms walk")
	level.queue_free()
	await process_frame
	return true


## Walk from `start` toward `target` along `axis`, pressing `action`.
## Crossed when the player is >20 world px past the door centre on the
## target side; the walk continues until the player is within 60 px of
## the target, so current_area has settled inside the room's rect
## (stopping just past the door can leave the player outside the rect:
## e.g. D3's crossing point y=850 is south of the lab rect bottom 804).
## Returns false if not crossed within 150 physics frames.
func _walk_once(level: Node2D, player: CharacterBody2D, start: Vector2,
		target: Vector2, action: String, axis: String, door_pos: Vector2, room: String) -> bool:
	player.global_position = start
	player.velocity = Vector2.ZERO
	await physics_frame
	await physics_frame
	var target_sign := 1.0 if (target[axis] - door_pos[axis]) > 0.0 else -1.0
	Input.action_press(action)
	var crossed := false
	for i in 150:
		await physics_frame
		var past: float = (player.global_position[axis] - door_pos[axis]) * target_sign
		if past > 20.0:
			crossed = true
		if player.global_position.distance_to(target) < 60.0:
			break
	Input.action_release(action)
	if not crossed:
		push_error("walk into %s: player stuck at %s (door %s)" % [room, player.global_position, door_pos])
	return crossed


## (g) A closed door blocks: a layer-1 ray across D2 hits the door; with
## the door forced open the same ray passes; a ray at a wall hits ShipWalls.
func test_reassembly_closed_door_blocks_ray() -> bool:
	var scene: PackedScene = load("res://scenes/levels/level_01_reassembled.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState2D = level.get_world_2d().direct_space_state
	var door: Node = level.get_node("AutoDoor2")
	assert_true(not door.is_open, "D2 starts closed")
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(1251, 950), Vector2(1251, 620), 1))
	assert_true(not hit.is_empty(), "ray across closed D2 hits something")
	if not hit.is_empty():
		assert_eq(hit["collider"], door, "ray across closed D2 hits the door")
	door._set_open(true)
	# The door self-closes 0.35 s after the last body leaves (close
	# timer starts at 0 with nobody in the sensor), so hold it open
	# while the ray is cast.
	door._close_timer = 10.0
	await physics_frame
	await physics_frame
	assert_true(door.is_open, "D2 forced open")
	var clear: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(1251, 950), Vector2(1251, 660), 1))  # just inside the door; lab furniture beyond is legitimate
	assert_true(clear.is_empty(), "ray across open D2 passes")
	door._set_open(false)
	await physics_frame
	await physics_frame
	# North from (2000, 1050): crosses no door (D1/D3/D4 are all east
	# of x=2064) and hits the outline north edge near y=618.
	var wall_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(2000, 1050), Vector2(2000, 300), 1))
	assert_true(not wall_hit.is_empty(), "ray north hits a wall")
	if not wall_hit.is_empty():
		assert_eq((wall_hit["collider"] as Node).name, "ShipWalls", "wall ray hits ShipWalls")
	level.queue_free()
	await process_frame
	return true
