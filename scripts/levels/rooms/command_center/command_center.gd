extends Node2D
## Last Signal — Orion room module: command_center (کنترل مرکزی), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_command_center.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/command_center/ship_map_data_command_center.gd")
const PropsData := preload("res://scripts/levels/rooms/command_center/command_props_data_command_center.gd")
const ConsoleScript: Script = preload("res://scripts/levels/rooms/command_center/console_command_center.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/door_command_center.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/fx_ring_command_center.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "command_center"
const AREA_NAME := "کنترل مرکزی"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(830, 242) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_walls()
	# Props are built ALWAYS (not gated on standalone): in reassembly
	# the level reparents this room's children into itself, so the
	# same props appear in the assembled level_01 and in standalone
	# play (dual sync). TransmitConsole stays a direct child so it
	# lands as a direct child of the level after flattening.
	_build_props()
	if standalone:
		_build_doors()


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


## Furnish the room from command_props_data_command_center.gd
## (SPLURT sprites, scale 0.6 like the medbay clinic props): solid
## props are StaticBody2D + rect shape as direct children, decor
## sprites go on the CommandProps layer at z -1, and consoles with a
## message (or the transmit flag) get this room's own console script
## and join the "interactable" group.
func _build_props() -> void:
	var s: float = PropsData.PROP_SCALE
	var props_layer := Node2D.new()
	props_layer.name = "CommandProps"
	props_layer.z_index = -1
	add_child(props_layer)
	for i in range(PropsData.PROPS.size()):
		var prop: Dictionary = PropsData.PROPS[i]
		var key: String = prop["key"]
		var pos: Vector2 = (prop["pos"] as Vector2) * MAP_SCALE
		var tex: Texture2D = load(prop["texture"])
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.scale = Vector2.ONE * s
		if not prop["solid"]:
			sprite.name = "Decor_%s_%d" % [key, i]
			sprite.position = pos
			props_layer.add_child(sprite)
			continue
		var body := StaticBody2D.new()
		var is_console: bool = prop.has("message") or prop.get("is_transmit_console", false)
		if is_console:
			body.set_script(ConsoleScript)
			body.set("interact_label", prop.get("interact_label", "استفاده از کنسول"))
			body.set("message", prop.get("message", ""))
			body.set("is_transmit_console", prop.get("is_transmit_console", false))
		body.name = "TransmitConsole" if prop.get("is_transmit_console", false) else "Prop_%s_%d" % [key, i]
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		sprite.name = "Sprite2D"
		body.add_child(sprite)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = tex.get_size() * s
		shape.shape = rect
		body.add_child(shape)
		add_child(body)
