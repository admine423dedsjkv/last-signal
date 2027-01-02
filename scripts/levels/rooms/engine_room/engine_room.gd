extends Node2D
## Last Signal — Orion room module: engine_room (نیروگاه), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_engine_room.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/engine_room/ship_map_data_engine_room.gd")
const PUZZLE_SCRIPT: Script = preload("res://scripts/levels/rooms/engine_room/puzzle_engine_room.gd")
const PATROL_SCRIPT: Script = preload("res://scripts/levels/rooms/engine_room/patrol_system_engine_room.gd")
const PropsData := preload("res://scripts/levels/rooms/engine_room/engine_props_data_engine_room.gd")
const ConsoleScript := preload("res://scripts/levels/rooms/engine_room/engine_console_engine_room.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/engine_room/door_engine_room.tscn")
const GUIDE_ROBOT_SCENE: PackedScene = preload("res://scenes/levels/rooms/engine_room/guide_robot_engine_room.tscn")
const GuidePartsPuzzle := preload("res://scripts/levels/rooms/engine_room/guide_parts_puzzle_engine_room.gd")
## Powered-down guide robot body (image px), west of spawn in the
## open centre of the room; its parts are scattered by the puzzle.
const GUIDE_ROBOT_IMAGE_POS := Vector2(820, 492)
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/engine_room/fx_ring_engine_room.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "engine_room"
const AREA_NAME := "نیروگاه"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(829, 509) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_walls()
	_build_floor()
	_build_props()
	_build_guide_robot()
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
	puzzle.name = "PuzzleEngineRoom"
	puzzle.set("standalone_training", standalone)
	add_child(puzzle)


## This room's own patrol robot «کوره» (director msg 1626: every
## room has its own patrol robot): built unconditionally like the
## floor/props, so the same patrol node (and robot child) is
## reparented into assembled level_01 and exists standalone
## (dual sync, exactly once). The robot clamps movement to this
## room's floor and never follows the player through a door.
func _build_patrol() -> void:
	var patrol: Node2D = PATROL_SCRIPT.new()
	patrol.name = "EnginePatrolSystem"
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


## Floor (2027-01-01 upgrade): real SPLURT turf sprites tiled over the
## whole floor polygon, adapted from the BoxStation engineering crop
## (plating/engine turf, dark border, hazard-trim ring around the
## supermatter). Built UNCONDITIONALLY like the props (dual sync:
## standalone + reassembled level_01 via child reparenting). One tile
## = 12.8 image px = 38.4 world px; a 32px turf sprite at scale 1.2
## covers exactly one cell. z -5, under props (-1) and actors.
func _build_floor() -> void:
	var layer := Node2D.new()
	layer.name = "EngineFloor"
	layer.z_index = -5
	add_child(layer)
	var textures := {}
	for key in PropsData.FLOOR_TEXTURES:
		textures[key] = load(PropsData.FLOOR_TEXTURES[key])
	var polys := MapData.floor_polygons()
	var bbox := room_bbox()
	var cell_world: float = PropsData.FLOOR_CELL_IMAGE * MAP_SCALE
	var sm_world: Vector2 = PropsData.SUPERMATTER_POS * MAP_SCALE
	var col := 0
	var x: float = bbox.position.x + cell_world * 0.5
	while x < bbox.end.x:
		var row := 0
		var y: float = bbox.position.y + cell_world * 0.5
		while y < bbox.end.y:
			var centre := Vector2(x, y)
			if _point_in_floor(centre, polys):
				var key := "engine"
				if col % 4 == 3 or row % 4 == 3:
					key = "plating"
				if (col + row) % 7 == 0:
					key = "large"
				var dist_sm: float = centre.distance_to(sm_world) / MAP_SCALE
				if dist_sm > 34.0 and dist_sm < 43.0 and (col + row) % 2 == 0:
					key = "hazard"
				if not _point_in_floor(centre + Vector2(cell_world, 0), polys) \
						or not _point_in_floor(centre - Vector2(cell_world, 0), polys) \
						or not _point_in_floor(centre + Vector2(0, cell_world), polys) \
						or not _point_in_floor(centre - Vector2(0, cell_world), polys):
					key = "dark"
				var tile := Sprite2D.new()
				tile.name = "Floor_%d_%d" % [col, row]
				tile.texture = textures[key]
				tile.position = centre
				tile.scale = Vector2.ONE * PropsData.PROP_SCALE
				layer.add_child(tile)
			y += cell_world
			row += 1
		x += cell_world
		col += 1


func _point_in_floor(world_pos: Vector2, polys: Array) -> bool:
	for poly in polys:
		if Geometry2D.is_point_in_polygon(world_pos, poly):
			return true
	return false


## Furnishing (2027-01-01): SPLURT props from engine_props_data, built
## UNCONDITIONALLY so the room is furnished both standalone and in the
## reassembled level_01 (which reparents room children, then frees the
## room node — props carry over, dual sync). Solid props follow the
## SS13 tile parity (StaticBody2D + cell rect, scale 1.2); decor sits
## on a z -1 layer; consoles are this room's own interactable copy.
func _build_props() -> void:
	var s: float = PropsData.PROP_SCALE
	var props_layer := Node2D.new()
	props_layer.name = "EngineProps"
	props_layer.z_index = -1
	add_child(props_layer)
	for i in range(PropsData.PROPS.size()):
		var prop: Dictionary = PropsData.PROPS[i]
		var pos: Vector2 = (prop["pos"] as Vector2) * MAP_SCALE
		var tex: Texture2D = load(prop["texture"])
		var message: String = str(prop.get("message", ""))
		if message != "":
			var console: StaticBody2D = ConsoleScript.new()
			console.name = "Console_%s" % prop["key"]
			console.position = pos
			console.collision_layer = 1
			console.collision_mask = 0
			console.add_to_group("interactable")
			console.set("message", message)
			console.set("interact_label", "استفاده از " + str(prop["name_fa"]))
			console.call("setup", tex, s, float(PropsData.CELL))
			add_child(console)
		elif bool(prop["solid"]):
			var body := StaticBody2D.new()
			body.name = "Prop_%s" % prop["key"]
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			var sprite := Sprite2D.new()
			sprite.texture = tex
			sprite.scale = Vector2.ONE * s
			body.add_child(sprite)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(PropsData.CELL, PropsData.CELL) * s
			shape.shape = rect
			body.add_child(shape)
			add_child(body)
		else:
			var decor := Sprite2D.new()
			decor.name = "Decor_%s" % prop["key"]
			decor.texture = tex
			decor.position = pos
			decor.scale = Vector2.ONE * s
			props_layer.add_child(decor)


## Guide robot (2027-01-01, director instruction): found powered
## down in this room; the player collects its three scattered parts
## (battery, processor, servo) and activates it here. Built
## UNCONDITIONALLY like the props (dual sync: standalone + the
## reassembled level_01 flatten step reparents both children, and
## the puzzle's robot reference stays valid).
func _build_guide_robot() -> void:
	var robot: CharacterBody2D = GUIDE_ROBOT_SCENE.instantiate()
	robot.name = "GuideRobot"
	robot.position = GUIDE_ROBOT_IMAGE_POS * MAP_SCALE
	add_child(robot)
	var puzzle: Node2D = GuidePartsPuzzle.new()
	puzzle.name = "GuidePartsPuzzle"
	add_child(puzzle)
	puzzle.call("setup", robot)
