extends Node2D
## Last Signal — Orion room module: communications (محوطه‌ی مخابرات), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_communications.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/communications/ship_map_data_communications.gd")
const PUZZLE_SCRIPT: Script = preload("res://scripts/levels/rooms/communications/puzzle_communications.gd")
const PATROL_SCRIPT: Script = preload("res://scripts/levels/rooms/communications/patrol_system_communications.gd")
const PropsData := preload("res://scripts/levels/rooms/communications/comms_props_data_communications.gd")
const ConsoleScript := preload("res://scripts/levels/rooms/communications/comms_console_communications.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/door_communications.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/fx_ring_communications.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "communications"
const AREA_NAME := "محوطه‌ی مخابرات"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(1110, 352) * MAP_SCALE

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
	puzzle.name = "PuzzleCommunications"
	puzzle.set("standalone_training", standalone)
	add_child(puzzle)


## This room's own patrol robot «پارازیت» (director msg 1626: every
## room has its own patrol robot): built unconditionally like the
## floor/props, so the same patrol node (and robot child) is
## reparented into assembled level_01 and exists standalone
## (dual sync, exactly once). The robot clamps movement to this
## room's floor and never follows the player through a door.
func _build_patrol() -> void:
	var patrol: Node2D = PATROL_SCRIPT.new()
	patrol.name = "CommunicationsPatrolSystem"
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


## Floor (2027-01-01): real SPLURT turf tiles adapted from the
## BoxStation tcommsat crop (dark telecomms iron + circuit
## mainframe accents). Cell 12.8 image px (38.4 world px); a tile
## is placed where its centre is inside the floor polygon, so the
## whole room incl. the east alcove is floored. Built
## UNCONDITIONALLY (dual sync, like the props). z -5 under decor.
const FLOOR_CELL_IMAGE := 12.8
const FLOOR_TILES := {
	"dark": "res://assets/sprites/communications/floor_dark.png",
	"dark2": "res://assets/sprites/communications/floor_dark2.png",
	"circuit": "res://assets/sprites/communications/floor_circuit.png",
	"circuit_red": "res://assets/sprites/communications/floor_circuit_red.png",
	"plating": "res://assets/sprites/communications/floor_plating.png",
}


func _build_floor() -> void:
	var layer := Node2D.new()
	layer.name = "CommsFloor"
	layer.z_index = -5
	add_child(layer)
	var textures := {}
	for key in FLOOR_TILES:
		textures[key] = load(FLOOR_TILES[key])
	var bbox := room_bbox()
	var lo := bbox.position / MAP_SCALE
	var hi := bbox.end / MAP_SCALE
	var polys: Array = []
	for poly in MapData.floor_polygons():
		var image_poly := PackedVector2Array()
		for p in poly:
			image_poly.append(p / MAP_SCALE)
		polys.append(image_poly)
	var row := 0
	var y := lo.y + FLOOR_CELL_IMAGE * 0.5
	while y < hi.y:
		var col := 0
		var x := lo.x + FLOOR_CELL_IMAGE * 0.5
		while x < hi.x:
			var centre := Vector2(x, y)
			var inside := false
			for image_poly in polys:
				if Geometry2D.is_point_in_polygon(centre, image_poly):
					inside = true
					break
			if inside:
				var tile := Sprite2D.new()
				# Circuit mainframe accents under the machine banks
				# (north row + east alcove), dark iron elsewhere.
				if x > 1195.0 and (col + row) % 2 == 0:
					tile.texture = textures["circuit_red"]
				elif y < 318.0 and (col + row) % 3 == 0:
					tile.texture = textures["circuit"]
				elif (col + row) % 2 == 0:
					tile.texture = textures["dark"]
				else:
					tile.texture = textures["dark2"]
				tile.position = centre * MAP_SCALE
				tile.scale = Vector2.ONE * (FLOOR_CELL_IMAGE * MAP_SCALE / 32.0)
				layer.add_child(tile)
			col += 1
			x += FLOOR_CELL_IMAGE
		row += 1
		y += FLOOR_CELL_IMAGE


## Furnishing (2027-01-01): telecomms machines, consoles and chairs
## from comms_props_data_communications.gd (SPLURT sprites extracted
## to assets/sprites/communications/). Built UNCONDITIONALLY so the
## props appear both in standalone play and in the reassembled
## level_01, whose flatten step reparents room children into the
## level (dual sync). Solid props get a StaticBody2D + rect shape
## (medbay clinic precedent); entries with a message become
## interactable consoles (room-local ConsoleScript); the rest of
## the decor sits on a z -1 layer under the player.
func _build_props() -> void:
	var props_layer := Node2D.new()
	props_layer.name = "CommsProps"
	props_layer.z_index = -1
	add_child(props_layer)
	for i in range(PropsData.PROPS.size()):
		var prop: Dictionary = PropsData.PROPS[i]
		var key: String = prop["key"]
		var pos: Vector2 = (prop["pos"] as Vector2) * MAP_SCALE
		var tex: Texture2D = load(prop["texture"])
		var s: float = prop["scale"]
		var message: String = prop["message"]
		if message != "":
			var console: StaticBody2D = ConsoleScript.new()
			console.name = "Prop_%s_%d" % [key, i]
			console.position = pos
			console.collision_layer = 1
			console.collision_mask = 0
			console.set("message", message)
			console.set("interact_label", "استفاده از " + String(prop["name_fa"]))
			console.set("sprite_texture", tex)
			console.set("sprite_scale", s)
			var cshape := CollisionShape2D.new()
			var crect := RectangleShape2D.new()
			crect.size = Vector2(32, 32) * s
			cshape.shape = crect
			console.add_child(cshape)
			add_child(console)
		elif prop["solid"]:
			var body := StaticBody2D.new()
			body.name = "Prop_%s_%d" % [key, i]
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			var sprite := Sprite2D.new()
			sprite.texture = tex
			sprite.scale = Vector2.ONE * s
			body.add_child(sprite)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(32, 32) * s
			shape.shape = rect
			body.add_child(shape)
			add_child(body)
		else:
			var decor := Sprite2D.new()
			decor.name = "Decor_%s_%d" % [key, i]
			decor.texture = tex
			decor.position = pos
			decor.scale = Vector2.ONE * s
			props_layer.add_child(decor)
