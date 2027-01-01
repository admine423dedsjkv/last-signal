extends Node2D
## Last Signal — Orion room module: medical_wing (بخش پزشکی), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_medical_wing.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/medical_wing/ship_map_data_medical_wing.gd")
const PATROL_SCRIPT: Script = preload("res://scripts/levels/rooms/medical_wing/patrol_system_medical_wing.gd")
const ClinicData := preload("res://scripts/levels/rooms/medical_wing/medbay_clinic_data_medical_wing.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/medical_wing/door_medical_wing.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/medical_wing/fx_ring_medical_wing.tscn")
const WALL_SHEET_TEXTURE: Texture2D = preload("res://assets/sprites/medbay/wall_sheet.png")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "medical_wing"
const AREA_NAME := "بخش پزشکی"
## Standalone spawn (world px): the room-rect centre (474, 503),
## nudged 1 image px east to (475, 503) on 2026-12-01: the exact
## centre (1422, 1509) sits 1.2 px inside the clinic perimeter
## wall rect of cell (18, 13) (world x 1398.0-1417.2) — and 0.2 px
## inside the solid smartfridge prop at (1407.6, 1526.4) — both
## canonical level_01 collision ported the same day, invisible
## before because the room had neither collider. The nudged spawn
## (1425, 1509) is clear of both (player half-width 6) and still
## on the same floor cell (19, 13); the corridor's spawn is the
## canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(475, 503) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_walls()
	# Clinic walls/props build UNCONDITIONALLY (dual sync, playtest
	# fix 2027-01-01): the assembled level reparents them like every
	# other room's furnishing, so the shipped game shows the same
	# furnished clinic as standalone play. Only doors stay gated —
	# the level owns the canonical door instances.
	_build_clinic_walls()
	_build_clinic_props()
	_build_patrol()
	if standalone:
		_build_doors()


## This room's own patrol robot «پرستار» (director msg 1626: every
## room has its own patrol robot): built unconditionally like the
## floor/props, so the same patrol node (and robot child) is
## reparented into assembled level_01 and exists standalone
## (dual sync, exactly once). The robot clamps movement to this
## room's floor and never follows the player through a door.
func _build_patrol() -> void:
	var patrol: Node2D = PATROL_SCRIPT.new()
	patrol.name = "MedicalPatrolSystem"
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


## Standalone only: the clinic perimeter walls ported from level_01's
## _build_medbay() (2026-12-01). FLOOR (2026-12-05): the 525 per-cell
## floor sprites are BAKED into medical_wing.tscn (MedbayFloor, z -5)
## — see scripts/tests/bake_floor.gd. This function only builds the
## walls: the block's perimeter walls as merged rects (collision) +
## one real SS13 wall sprite per wall cell (wall_sheet_row junction
## art) on "MedbayClinicWalls" at z -1 — 525 floor cells, 97 wall
## cells, 58 merged rects. Same world positions as level_01
## (ClinicData.to_world(...), scale 0.60, origin (1052.4, 1248)),
## same art (assets/, shared), same z-order. Gated on standalone
## like the doors and props: in reassembly (standalone == false)
## the level owns the single canonical floor/wall instances, and
## this room node is freed after flattening.
## The existing SegmentShape2D wall collision (_build_walls) is
## KEPT — it blocks the room's outer walls and door spans, and the
## merged wall rects only add the clinic perimeter, exactly as
## level_01 has both its ShipWalls polygons and the block rects.
## The flat ShipMap atlas crop (baked into medical_wing.tscn,
## z -10) is also KEPT underneath: level_01 itself draws both the
## full ship-map texture at -10 and the per-cell floor at -5, and
## the crop is the room-local equivalent of that texture — it is
## the only visual for the room floor OUTSIDE the 525 clinic cells,
## so removing it would leave void around the block. The per-cell
## floor sprites fully cover the clinic cells, so the crop's flat
## floor is invisible there.
func _build_clinic_walls() -> void:
	var s: float = ClinicData.MEDBAY_SCALE
	# Walls: the block's own perimeter walls as merged rects
	# (collision) + one real SS13 wall sprite per wall cell.
	var walls := StaticBody2D.new()
	walls.name = "MedbayClinicWalls"
	walls.collision_layer = 1
	walls.collision_mask = 0
	walls.z_index = -1
	add_child(walls)
	for r in ClinicData.perimeter_wall_rects():
		var wr: Rect2 = ClinicData.to_world_rect(r)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = wr.size
		shape.shape = rect
		shape.position = wr.get_center()
		walls.add_child(shape)
	for cell in ClinicData.perimeter_wall_cells():
		var cx: int = cell.x
		var cy: int = cell.y
		var row: int = ClinicData.wall_sheet_row(cx, cy)
		var tex := AtlasTexture.new()
		tex.atlas = WALL_SHEET_TEXTURE
		tex.region = Rect2(0, row * ClinicData.CELL, ClinicData.CELL, ClinicData.CELL)
		var spr := Sprite2D.new()
		spr.name = "Wall_%d_%d" % [cx, cy]
		spr.texture = tex
		spr.position = ClinicData.to_world(Vector2(cx * ClinicData.CELL + ClinicData.CELL / 2, cy * ClinicData.CELL + ClinicData.CELL / 2))
		spr.scale = Vector2.ONE * s
		walls.add_child(spr)


## Standalone only: the clinic props ported from level_01's
## _build_medbay() (2026-12-01). The room shares level_01's global
## world frame, so each prop sits at exactly its level_01 world
## position — ClinicData.to_world(ClinicData.transform_point(...)),
## scale 0.60, origin (1052.4, 1248) — built from the room-local
## copy of the clinic data (medbay_clinic_data_medical_wing.gd).
## Same sprites (assets/, shared), same collision behaviour:
## solid props get a 32x32 (scaled) collision rect, decor props
## are bare sprites. 111 props (76 solid + 35 decor); none
## dropped. Gated on standalone like the doors: in reassembly
## (standalone == false) the level owns the single canonical
## prop instances, and this room node is freed after flattening.
## The flat atlas-crop floor rendering stays underneath at z -10
## (baked into medical_wing.tscn); the per-cell floor sprites at
## z -5 cover the clinic cells.
func _build_clinic_props() -> void:
	var s: float = ClinicData.MEDBAY_SCALE
	var props_layer := Node2D.new()
	props_layer.name = "MedbayProps"
	props_layer.z_index = -1
	add_child(props_layer)
	var clinic_props: Array = ClinicData.clinic_props()
	for i in range(clinic_props.size()):
		var prow: Array = clinic_props[i]
		var key: String = prow[0]
		var pos: Vector2 = ClinicData.to_world(ClinicData.transform_point(ClinicData.prop_part(prow), Vector2(prow[1], prow[2])))
		var solid: bool = prow[3]
		var tex: Texture2D = load(ClinicData.PROP_TEXTURES[key])
		if solid:
			var body := StaticBody2D.new()
			body.name = "Prop_%s_%d" % [key, i]
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			var sprite := Sprite2D.new()
			sprite.texture = tex
			sprite.scale = Vector2.ONE * s
			if key.begins_with("locker_"):
				sprite.position = Vector2(0, -8) * s
			body.add_child(sprite)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(ClinicData.CELL, ClinicData.CELL) * s
			shape.shape = rect
			body.add_child(shape)
			add_child(body)
		else:
			var sprite2 := Sprite2D.new()
			sprite2.name = "Decor_%s_%d" % [key, i]
			sprite2.texture = tex
			sprite2.position = pos
			sprite2.scale = Vector2.ONE * s
			props_layer.add_child(sprite2)
