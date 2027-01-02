extends Node2D
## Last Signal — Orion room module: central_corridor (راهروی مرکزی), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_central_corridor.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/central_corridor/ship_map_data_central_corridor.gd")
const PUZZLE_SCRIPT: Script = preload("res://scripts/levels/rooms/central_corridor/puzzle_central_corridor.gd")
const PropsData := preload("res://scripts/levels/rooms/central_corridor/corridor_props_data_central_corridor.gd")
const CONSOLE_SCRIPT: Script = preload("res://scripts/levels/rooms/central_corridor/corridor_console_central_corridor.gd")
const COMBAT_SCRIPT: Script = preload("res://scripts/levels/rooms/central_corridor/combat_system_central_corridor.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/central_corridor/door_central_corridor.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/central_corridor/fx_ring_central_corridor.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "central_corridor"
const AREA_NAME := "راهروی مرکزی"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(520, 350) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_walls()
	# Floor + props build unconditionally (not gated on standalone):
	# the reassembly level instances this room, reparents its
	# children and frees the room node, so the same floor and props
	# appear in the assembled level_01 and in standalone play
	# (dual sync).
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
	puzzle.name = "PuzzleCentralCorridor"
	puzzle.set("standalone_training", standalone)
	add_child(puzzle)


## Corridor patrol robot «گشت‌زن» (combat sprint): built
## unconditionally like the floor/props, so the same combat node
## (and its robot child) is reparented into the assembled level_01
## and exists in standalone play (dual sync). The robot clamps its
## own movement to this room's floor, so it can never follow the
## player through a door into another room.
func _build_patrol() -> void:
	var combat: Node2D = COMBAT_SCRIPT.new()
	combat.name = "CorridorCombatSystem"
	add_child(combat)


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


## Corridor floor (2027-01-01 upgrade, adapted from the BoxStation
## primary central hallway): SPLURT iron turf tiles on a 12.8
## image-px grid, centres inside the floor polygon and outside the
## hole islands, z -5 so the whole corridor is floored (no dark
## void). Checker of iron/large tiles, plating on border tiles,
## a dark spine lane along the corridor arms with trimline decals
## (z -4) guiding the walk lanes, like the SS13 hallway trimlines.
func _build_floor() -> void:
	var layer := Node2D.new()
	layer.name = "CorridorFloor"
	layer.z_index = -5
	add_child(layer)
	var trim_layer := Node2D.new()
	trim_layer.name = "CorridorTrim"
	trim_layer.z_index = -4
	add_child(trim_layer)
	var textures := {}
	for key in PropsData.FLOOR_TEXTURES:
		textures[key] = load(PropsData.FLOOR_TEXTURES[key])
	var bbox := room_bbox()
	var cell: float = PropsData.FLOOR_CELL * MAP_SCALE
	var col := 0
	var x := bbox.position.x + cell * 0.5
	while x < bbox.end.x:
		var row := 0
		var y := bbox.position.y + cell * 0.5
		while y < bbox.end.y:
			var centre := Vector2(x, y)
			if _is_floor_point(centre):
				var img := centre / MAP_SCALE
				var kind := "iron" if (col + row) % 2 == 0 else "large"
				if _is_spine_point(img):
					kind = "dark"
				elif not _is_floor_point(centre + Vector2(cell, 0)) \
						or not _is_floor_point(centre - Vector2(cell, 0)) \
						or not _is_floor_point(centre + Vector2(0, cell)) \
						or not _is_floor_point(centre - Vector2(0, cell)):
					kind = "plating"
				var tile := Sprite2D.new()
				tile.name = "Floor_%d_%d" % [col, row]
				tile.texture = textures[kind]
				tile.position = centre
				tile.scale = Vector2.ONE * PropsData.PROP_SCALE
				layer.add_child(tile)
				if _is_trim_point(img):
					var trim := Sprite2D.new()
					trim.name = "Trim_%d_%d" % [col, row]
					trim.texture = textures["trimline"]
					trim.position = centre
					trim.scale = Vector2.ONE * PropsData.PROP_SCALE
					trim_layer.add_child(trim)
			y += cell
			row += 1
		x += cell
		col += 1


func _is_floor_point(world: Vector2) -> bool:
	var inside := false
	for poly in MapData.floor_polygons():
		if Geometry2D.is_point_in_polygon(world, poly):
			inside = true
	if not inside:
		return false
	for poly in MapData.hole_polygons():
		if Geometry2D.is_point_in_polygon(world, poly):
			return false
	return true


## Dark spine lane (image px): the horizontal arm band plus the
## north and south lobe spines.
func _is_spine_point(img: Vector2) -> bool:
	if img.y >= 338.0 and img.y <= 362.0 and img.x >= 300.0:
		return true
	if img.x >= 650.0 and img.x <= 678.0 and img.y < 338.0:
		return true
	if img.x >= 638.0 and img.x <= 666.0 and img.y > 362.0:
		return true
	return false


## Trimline decals run along the south edge of the spine lane.
func _is_trim_point(img: Vector2) -> bool:
	return img.y >= 362.0 and img.y < 374.8 and img.x >= 300.0


## Corridor furnishing (2027-01-01): benches, plants, lockers, crates,
## signs, an info console and a vending machine from the SPLURT art
## library. Data + placement rules live in
## corridor_props_data_central_corridor.gd; every prop hugs a wall or
## corner so the hub's door walk lanes and spawn stay clear. Solid
## props follow the medbay precedent (StaticBody2D + rect shape,
## sprite scale 1.2); decor sits on a z -1 layer. Props with a
## Persian message become interactables (this room's own console
## copy) in the "interactable" group the wiring already handles.
func _build_props() -> void:
	var props_layer := Node2D.new()
	props_layer.name = "CorridorProps"
	props_layer.z_index = -1
	add_child(props_layer)
	for i in range(PropsData.PROPS.size()):
		var prop: Dictionary = PropsData.PROPS[i]
		var key: String = prop["key"]
		var pos: Vector2 = (prop["pos"] as Vector2) * MAP_SCALE
		var tex: Texture2D = load(prop["texture"])
		var sprite := Sprite2D.new()
		sprite.name = "Sprite_%s" % key
		sprite.texture = tex
		sprite.scale = Vector2.ONE * PropsData.PROP_SCALE
		# Tall (32x48) sheets draw their object in the top 32 px.
		if tex != null and tex.get_height() > tex.get_width():
			sprite.position = Vector2(0, -8) * PropsData.PROP_SCALE
		var message: String = prop["message"]
		if message != "":
			var console: Node2D = CONSOLE_SCRIPT.new()
			console.name = "Prop_%s" % key
			console.position = pos
			console.message = message
			console.interact_label = "بررسی %s" % prop["name"]
			console.sprite = sprite
			console.add_to_group("interactable")
			console.add_child(sprite)
			_add_prop_collision(console, tex)
			add_child(console)
		elif prop["solid"]:
			var body := StaticBody2D.new()
			body.name = "Prop_%s" % key
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			body.add_child(sprite)
			_add_prop_collision(body, tex)
			add_child(body)
		else:
			sprite.name = "Decor_%s" % key
			sprite.position = pos
			props_layer.add_child(sprite)


func _add_prop_collision(parent: Node2D, tex: Texture2D) -> void:
	if parent is StaticBody2D:
		(parent as StaticBody2D).collision_layer = 1
		(parent as StaticBody2D).collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var cell := 32.0
	if tex != null:
		cell = float(tex.get_width())
	rect.size = Vector2(cell, cell) * PropsData.PROP_SCALE
	shape.shape = rect
	parent.add_child(shape)
