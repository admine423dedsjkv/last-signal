extends SceneTree
## Last Signal — enemy difficulty caps (04-coder.md §5.2/§5.3).
## Run under Xvfb. Exit 0 = all pass.
##
## Discovers every enemy_variant_data_<room>.gd under
## scripts/levels/rooms/ and asserts the locked difficulty caps on
## the EFFECTIVE values (after adaptation multipliers), including
## the stricter gunless-room band. A variant that fails here does
## not enter the game; fix the room's data file, not this test.

const TestLib := preload("res://scripts/tests/test_lib.gd")
const ROOMS_DIR := "res://scripts/levels/rooms"

const MANDATORY_KEYS := [
	"variant_name_fa", "speed", "max_health", "damage",
	"vision_range", "attack_range_min", "attack_range_max",
	"telegraph_time", "attack_cooldown_min", "attack_cooldown_max",
	"bolt_speed", "special_power", "limitation",
	"retreat_health_ratio", "safe_zone_radius",
]

var t = TestLib.new()


func _initialize() -> void:
	await run_tests()
	quit(t.report("test_enemy_difficulty"))


func _variant_files() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(ROOMS_DIR)
	if dir == null:
		return out
	for room in dir.get_directories():
		var path := "%s/%s/enemy_variant_data_%s.gd" % [ROOMS_DIR, room, room]
		if ResourceLoader.exists(path):
			out.append(path)
	out.sort()
	return out


func run_tests() -> void:
	var files := _variant_files()
	t.begin("variant discovery")
	t.gte(files.size(), 1, "at least one enemy variant data file")
	t.truthy(files.has(
		"res://scripts/levels/rooms/central_corridor/enemy_variant_data_central_corridor.gd"),
		"central_corridor variant data present")
	# Director msg 1626: EVERY room has its own patrol variant.
	for room_key in ["medical_wing", "central_corridor", "engine_room",
			"laboratory", "pilot_cabin", "communications",
			"command_center"]:
		t.truthy(files.has("res://scripts/levels/rooms/%s/enemy_variant_data_%s.gd"
			% [room_key, room_key]), room_key + " variant data present")

	for path in files:
		var data = load(path)
		var v: Dictionary = data.VARIANT
		var room := path.get_file().trim_prefix("enemy_variant_data_") \
			.trim_suffix(".gd")
		t.begin("caps: " + room)
		for key in MANDATORY_KEYS:
			t.has_key(v, key, "mandatory key " + key)
		t.truthy(str(v["variant_name_fa"]) != "", "Persian variant name")
		t.truthy(str(v["special_power"]) != "", "one special power")
		t.truthy(str(v["limitation"]) != "", "one exploitable limitation")

		# Inert variant (commander, mission 5): zero speed/damage/
		# vision by design (03 §6 decision 10); assert inertness
		# instead of the active bands. Caps still apply above all.
		var inert := str(v["special_power"]) == "none_inert"
		if inert:
			t.eq(float(v["speed"]), 0.0, "inert: speed 0")
			t.eq(float(v["damage"]), 0.0, "inert: damage 0")
			t.eq(float(v["vision_range"]), 0.0, "inert: vision 0")

		# General caps (04 §5.2): player health 100, speed 200.
		t.lte(float(v["damage"]), 12.0, "damage per hit <= 12")
		if not inert:
			t.gte(float(v["damage"]), 6.0, "damage per hit >= 6")
		t.gte(float(v["telegraph_time"]), 0.45, "telegraph >= 0.45s")
		t.lte(float(v["telegraph_time"]), 0.8, "telegraph <= 0.8s")
		t.lte(float(v["speed"]), 150.0, "robot speed <= 150 (75% of player)")
		if not inert:
			t.gte(float(v["speed"]), 90.0, "robot speed >= 90")
		t.lte(float(v["bolt_speed"]), 450.0, "bolt speed <= 450")
		t.lte(float(v["vision_range"]), 430.0, "vision range <= 430")
		t.gte(float(v["attack_range_min"]), 60.0, "attack range min >= 60")
		t.lte(float(v["attack_range_max"]), 430.0, "attack range max <= 430")
		t.lte(float(v["max_health"]), 80.0, "robot health <= 80")
		t.gte(float(v["max_health"]), 40.0, "robot health >= 40")
		t.gt(float(v["safe_zone_radius"]), 0.0, "safe zone exists")

		# Effective cooldown after adaptation must stay >= 1.1s.
		var multiplier := float(v.get("adaptation_cooldown_multiplier", 1.0))
		t.gte(float(v["attack_cooldown_min"]) * multiplier, 1.1,
			"effective cooldown >= 1.1s")
		t.lte(float(v["attack_cooldown_max"]) * multiplier, 2.6,
			"effective cooldown max <= 2.6s")
		t.lte(float(v.get("dodge_chance", 0.0)), 0.75,
			"dodge chance <= 0.75")
		t.gte(float(v.get("dodge_cooldown", 1.2)), 0.6,
			"dodge cooldown >= 0.6s")
		t.gte(float(v.get("first_shot_delay", 1.0)), 1.0,
			"first shot delay >= 1.0s")
		t.lte(float(v.get("lose_player_time", 3.0)), 3.0,
			"lose player <= 3s after LOS break")
		t.gte(float(v.get("invulnerability_time", 0.8)), 0.8,
			"post-hit invulnerability >= 0.8s")
		t.gte(float(v.get("respawn_invulnerability_time", 2.0)), 2.0,
			"respawn invulnerability >= 2s")

		# Gunless rooms are gentler (04 §5.2 rule 7).
		if not bool(v.get("player_has_gun", true)):
			t.lte(float(v["speed"]), 128.0, "gunless: speed <= 128")
			t.lte(float(v["damage"]), 8.0, "gunless: damage <= 8")
			t.gte(float(v["telegraph_time"]), 0.6,
				"gunless: telegraph >= 0.6s")

	# Corridor route sanity: every patrol waypoint and leg stays on
	# corridor floor, outside holes and outside the safe zone.
	t.begin("corridor patrol route")
	var data = load(
		"res://scripts/levels/rooms/central_corridor/enemy_variant_data_central_corridor.gd")
	var map_data = load(
		"res://scripts/levels/rooms/central_corridor/ship_map_data_central_corridor.gd")
	var floors: Array = map_data.floor_polygons()
	var holes: Array = map_data.hole_polygons()
	var safe: Vector2 = data.SAFE_POINT_IMAGE * 3.0
	var safe_radius := float(data.VARIANT["safe_zone_radius"])
	var points: Array[Vector2] = []
	for p in data.PATROL_POINTS_IMAGE:
		points.append(p * 3.0)
	t.gte(points.size(), 8, "patrol route has waypoints for three arms")
	for i in points.size():
		var p := points[i]
		t.truthy(_on_floor(p, floors, holes),
			"waypoint %d on corridor floor" % i)
		t.gte(p.distance_to(safe), safe_radius,
			"waypoint %d outside safe zone" % i)
		var q := points[(i + 1) % points.size()]
		var leg_ok := true
		for step in range(1, 20):
			var sample := p.lerp(q, float(step) / 20.0)
			if not _on_floor(sample, floors, holes):
				leg_ok = false
		t.truthy(leg_ok, "patrol leg %d stays on floor" % i)


func _on_floor(point: Vector2, floors: Array, holes: Array) -> bool:
	var inside := false
	for poly in floors:
		if Geometry2D.is_point_in_polygon(point, poly):
			inside = true
	if not inside:
		return false
	for poly in holes:
		if Geometry2D.is_point_in_polygon(point, poly):
			return false
	return true
