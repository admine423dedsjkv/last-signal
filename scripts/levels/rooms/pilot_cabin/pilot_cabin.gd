extends Node2D
## Last Signal — Orion room module: pilot_cabin (کابین خلبان), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_pilot_cabin.gd in this folder; its
## player, mission, radar, fx ring, door and wiring copies live here too.
## Only sprite/texture art (assets/) is still shared — art, not logic.
## All positions are GLOBAL (world) coordinates, the same as level_01.gd:
## the room builds its floor polygon, walls and doors exactly where the
## original level built them. Standalone play shows the room at its true
## map position with the camera limited to the room's floor bbox.
## Walls: one SegmentShape2D per wall edge (O-6 fallback (i) —
## CollisionPolygon2D BUILD_SEGMENTS closes the loop, so polygon runs
## cannot express the door-span gaps). Doors are built ONLY when
## standalone == true; the reassembly level owns the single canonical
## door instances (door contract, inventory §4).

const MapData := preload("res://scripts/levels/rooms/pilot_cabin/ship_map_data_pilot_cabin.gd")
const PUZZLE_SCRIPT: Script = preload("res://scripts/levels/rooms/pilot_cabin/puzzle_pilot_cabin.gd")
const PATROL_SCRIPT: Script = preload("res://scripts/levels/rooms/pilot_cabin/patrol_system_pilot_cabin.gd")
const PropsData := preload("res://scripts/levels/rooms/pilot_cabin/pilot_props_data_pilot_cabin.gd")
const PropInteractable := preload("res://scripts/levels/rooms/pilot_cabin/prop_interactable_pilot_cabin.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/pilot_cabin/door_pilot_cabin.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/pilot_cabin/fx_ring_pilot_cabin.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "pilot_cabin"
const AREA_NAME := "کابین خلبان"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(176, 353) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_walls()
	_build_floor()
	_build_props()
	_build_patrol()
	_build_puzzle()
	if standalone:
		_build_doors()


## Fullscreen puzzle (Telegram 1694): built UNCONDITIONALLY like
## the patrol, so flatten reparents it into assembled level_01
## exactly once and standalone play uses the same node. Standalone
## is training mode (required item assumed); assembled enforces
## the item chain.
func _build_puzzle() -> void:
	var puzzle: Node2D = PUZZLE_SCRIPT.new()
	puzzle.name = "PuzzlePilotCabin"
	puzzle.set("standalone_training", standalone)
	add_child(puzzle)


## This room's own patrol robot «سایه» (director msg 1626: every
## room has its own patrol robot): built unconditionally like the
## floor/props, so the same patrol node (and robot child) is
## reparented into assembled level_01 and exists standalone
## (dual sync, exactly once). The robot clamps movement to this
## room's floor and never follows the player through a door.
func _build_patrol() -> void:
	var patrol: Node2D = PATROL_SCRIPT.new()
	patrol.name = "PilotPatrolSystem"
	add_child(patrol)


func spawn_world() -> Vector2:
	return SPAWN


## Bounding box of this room's floor polygon(s), in world px (camera limits).
func room_bbox() -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in MapData.floor_polygons():
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	return Rect2(lo, hi - lo)


## Walls = this room's wall segments as SegmentShape2D shapes on one
## static body. Door spans / cut lines are never wall segments: the
## closed door is the only blocker across each gap.
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "ShipWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for seg in MapData.wall_segments():
		var shape := CollisionShape2D.new()
		var segment := SegmentShape2D.new()
		segment.a = seg[0]
		segment.b = seg[1]
		shape.shape = segment
		body.add_child(shape)


## Standalone only: this room's door copies seal its doorway(s).
func _build_doors() -> void:
	for door_data in MapData.DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % int(door_data["index"])
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)


## Real floor: SPLURT turf tiles (wood/carpet/dark iron, adapted
## from the BoxStation captain-quarters crop) on a 12.8 image-px
## grid, centres inside the floor polygon, z -5. Built
## UNCONDITIONALLY like the props (dual sync: standalone +
## reassembled level_01 via flatten reparenting), so the room
## never shows dark void instead of floor.
func _build_floor() -> void:
	var layer := Node2D.new()
	layer.name = "PilotFloor"
	layer.z_index = -5
	add_child(layer)
	var textures := {}
	for zone in PropsData.FLOOR_TEXTURES:
		textures[zone] = load(PropsData.FLOOR_TEXTURES[zone])
	var polys: Array = MapData.floor_polygons()
	var bbox := room_bbox()
	var cell_world: float = PropsData.FLOOR_CELL * MAP_SCALE
	var col := 0
	var x := bbox.position.x + cell_world / 2.0
	while x < bbox.end.x:
		var row := 0
		var y := bbox.position.y + cell_world / 2.0
		while y < bbox.end.y:
			var centre := Vector2(x, y)
			var inside := false
			for poly in polys:
				if Geometry2D.is_point_in_polygon(centre, poly):
					inside = true
					break
			if inside:
				var img := centre / MAP_SCALE
				var tile := Sprite2D.new()
				tile.name = "FloorTile_%d_%d" % [col, row]
				tile.texture = textures[PropsData.floor_zone(img, col, row)]
				tile.position = centre
				tile.scale = Vector2.ONE * PropsData.PROP_SCALE
				layer.add_child(tile)
			row += 1
			y += cell_world
		col += 1
		x += cell_world


## Furniture from pilot_props_data_pilot_cabin.gd (SPLURT sprites,
## scale 1.2, one tile = 38.4 world px). Built UNCONDITIONALLY:
## standalone play shows them in this room, and the reassembly
## level reparents room children when flattening, so the assembled
## level_01 gets the same props (dual sync). Solid props get a
## StaticBody2D + rect shape; decor is a bare sprite on a z -1
## layer (rug tiles z -2). Entries with a message become this
## room's interactables (flight console, personal locker).
func _build_props() -> void:
	var s: float = PropsData.PROP_SCALE
	var props_layer := Node2D.new()
	props_layer.name = "PilotProps"
	props_layer.z_index = -1
	add_child(props_layer)
	for entry in PropsData.PROPS:
		var key: String = entry["key"]
		var pos: Vector2 = (entry["pos"] as Vector2) * MAP_SCALE
		var tex: Texture2D = load(entry["texture"])
		var sprite := Sprite2D.new()
		sprite.name = "Sprite2D"
		sprite.texture = tex
		sprite.scale = Vector2.ONE * s
		if entry.has("message"):
			var node := StaticBody2D.new()
			node.set_script(PropInteractable)
			node.name = "Interactable_" + key
			node.position = pos
			node.collision_layer = 1
			node.collision_mask = 0
			node.set("interact_label", entry.get("label", "استفاده"))
			node.set("message", entry["message"])
			node.add_child(sprite)
			node.add_child(_prop_collision(tex, s))
			add_child(node)
		elif entry["solid"]:
			var body := StaticBody2D.new()
			body.name = "Prop_" + key
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			body.add_child(sprite)
			body.add_child(_prop_collision(tex, s))
			add_child(body)
		else:
			sprite.name = "Decor_" + key
			sprite.position = pos
			if entry.has("z"):
				sprite.z_index = int(entry["z"]) + 1
			props_layer.add_child(sprite)


func _prop_collision(tex: Texture2D, s: float) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = tex.get_size() * s
	shape.shape = rect
	return shape
