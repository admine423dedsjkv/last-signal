extends Node2D
## Last Signal — combat system (2026-12-13).
##
## Owns everything about fighting enemy robots:
## - The player's laser gun: mouse aim, fire_laser action (left mouse
##   / F), fast glowing bolts with muzzle flash and hit sparks, heat
##   instead of ammo (overheat locks the gun briefly).
## - Player health (100), damage from robot bolts, death -> respawn
##   at the spawn point with full health.
## - The shared CombatBrain every robot learns through; each shot is
##   reported to it (aim point, target, cadence, hit/miss).
## - Spawning enemy robots and the energy-cell drop on a kill.
## - A compact combat HUD (health bar, heat bar, robot adaptation
##   meter) in the game's navy/cyan style, built in code so level_01
##   and the standalone rooms share the exact same overlay.
##
## Level/room launchers create one CombatSystem, call setup(player,
## spawn_point) and spawn_robot(pos) per robot. Tests drive fire_at()
## directly, so no mouse is needed headless.

const BRAIN_SCRIPT: Script = preload("res://scripts/levels/rooms/medical_wing/combat_brain_medical_wing.gd")
const ENEMY_SCRIPT: Script = preload("res://scripts/levels/rooms/medical_wing/enemy_robot_medical_wing.gd")
const FONT: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")

const BOLT_SPEED := 950.0
const ENEMY_BOLT_SPEED := 430.0
const FIRE_INTERVAL := 0.22
const BOLT_DAMAGE := 20.0
const ENEMY_DAMAGE := 12.0
const HEAT_PER_SHOT := 16.0

var brain: RefCounted = BRAIN_SCRIPT.new()
var player_health: float = 100.0
var max_player_health: float = 100.0
var heat: float = 0.0
var overheated: bool = false
var kills: int = 0
## Test hooks.
var shots_fired: int = 0
var shots_hit: int = 0
## Laser alignment hooks (2026-12-14): last player shot origin
## (== gun muzzle), direction and aim point; last enemy shot too.
var last_shot_origin: Vector2 = Vector2.ZERO
var last_shot_dir: Vector2 = Vector2.RIGHT
var last_shot_aim: Vector2 = Vector2.ZERO
var last_enemy_shot_origin: Vector2 = Vector2.ZERO
var last_enemy_shot_dir: Vector2 = Vector2.RIGHT
var last_enemy_shot_target: Vector2 = Vector2.ZERO
var last_impact_pos: Vector2 = Vector2.ZERO

var _player: CharacterBody2D = null
var _spawn_point: Vector2 = Vector2.ZERO
var _fire_timer: float = 0.0
var _bolts: Array[Dictionary] = []
var _enemy_bolts: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _muzzle_flash: float = 0.0
var _muzzle_pos: Vector2 = Vector2.ZERO
var _muzzle_dir: Vector2 = Vector2.RIGHT
var _respawn_timer: float = 0.0
var _time: float = 0.0
var _hud_layer: CanvasLayer
var _health_fill: ColorRect
var _heat_fill: ColorRect
var _adapt_label: Label
var _status_label: Label


func setup(player: CharacterBody2D, spawn_point: Vector2) -> void:
	_player = player
	_spawn_point = spawn_point
	_build_hud()


func now() -> float:
	return _time


func spawn_robot(pos: Vector2) -> CharacterBody2D:
	var robot: CharacterBody2D = ENEMY_SCRIPT.new()
	robot.name = "EnemyRobot"
	robot.brain = brain
	robot.combat = self
	add_child(robot)
	robot.global_position = pos
	return robot


func _physics_process(delta: float) -> void:
	_time += delta
	_fire_timer = maxf(_fire_timer - delta, 0.0)
	_muzzle_flash = maxf(_muzzle_flash - delta * 10.0, 0.0)
	heat = maxf(heat - (34.0 if overheated else 46.0) * delta, 0.0)
	if overheated and heat <= 25.0:
		overheated = false
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0 and _player != null:
			_player.global_position = _spawn_point
			_player.input_frozen = false
			player_health = max_player_health
	if _player != null and not _player.input_frozen \
			and Input.is_action_pressed("fire_laser"):
		fire_at(_player.get_global_mouse_position())
	_step_bolts(delta)
	_step_enemy_bolts(delta)
	_step_drops(delta)
	_update_hud()
	queue_redraw()


## Fire one laser bolt from the player toward aim_point.
## Returns true when a bolt actually left the gun.
func fire_at(aim_point: Vector2) -> bool:
	if _player == null or _fire_timer > 0.0 or overheated \
			or _respawn_timer > 0.0:
		return false
	# Laser on the line (2026-12-14): pin the player's aim, take
	# the held gun's muzzle as the exact origin, and fire through
	# the aim/crosshair point — origin, bolt and crosshair are
	# collinear by construction.
	if _player.has_method("set_aim_point"):
		_player.set_aim_point(aim_point)
		_player._update_animation(0.0)
	# Face the aim first (shoulder socket depends on facing), then
	# take the muzzle and the exact muzzle->aim direction.
	if _player.has_method("on_laser_fired"):
		var prelim := aim_point - _player.global_position
		_player.on_laser_fired(prelim.normalized()
			if prelim.length() > 4.0 else Vector2.RIGHT)
	var origin: Vector2 = _player.gun_muzzle_global() \
		if _player.has_method("gun_muzzle_global") \
		else _player.global_position + Vector2(0, -10)
	var dir := aim_point - origin
	if dir.length() < 4.0:
		dir = _player.aim_direction() \
			if _player.has_method("aim_direction") else Vector2.RIGHT
	dir = dir.normalized()
	# Aligning the gun rotates the hand socket slightly; iterate
	# muzzle->aim until origin and muzzle coincide (<0.01 px).
	for i in 3:
		if _player.has_method("align_gun"):
			_player.align_gun(dir)
		if _player.has_method("gun_muzzle_global"):
			origin = _player.gun_muzzle_global()
		var d2 := aim_point - origin
		if d2.length() > 4.0:
			dir = d2.normalized()
	last_shot_origin = origin
	last_shot_dir = dir
	last_shot_aim = aim_point
	_muzzle_pos = origin
	_muzzle_dir = dir
	_fire_timer = FIRE_INTERVAL
	heat = minf(heat + HEAT_PER_SHOT, 100.0)
	if heat >= 100.0:
		overheated = true
	_muzzle_flash = 1.0
	shots_fired += 1
	_bolts.append({
		"pos": origin, "vel": dir * BOLT_SPEED,
		"life": 0.85, "aim": aim_point,
		"fired_at": _time,
		"target": _nearest_robot_to_aim(origin, dir),
		"reported": false,
	})
	# Robots in earshot start their dodge reaction.
	for robot in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(robot) \
				and robot.global_position.distance_to(origin) < 560.0:
			robot.on_player_fired(aim_point)
	_play_sound("zap")
	return true


func _nearest_robot_to_aim(origin: Vector2, dir: Vector2) -> Node2D:
	var best: Node2D = null
	var best_score := 1e9
	for robot in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(robot):
			continue
		var rel: Vector2 = robot.global_position - origin
		var along := rel.dot(dir)
		if along < 0.0:
			continue
		var score := absf(rel.cross(dir)) + along * 0.01
		if score < best_score:
			best_score = score
			best = robot
	return best


func _step_bolts(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for bolt in _bolts:
		var pos: Vector2 = bolt["pos"]
		var vel: Vector2 = bolt["vel"]
		var next := pos + vel * delta
		bolt["life"] = float(bolt["life"]) - delta
		var hit_robot: Node2D = null
		for robot in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(robot) \
					and _segment_point_dist(pos, next,
						robot.global_position + Vector2(0, -4)) < 17.0:
				hit_robot = robot
				break
		if hit_robot != null:
			_report_shot(bolt, true)
			shots_hit += 1
			last_impact_pos = _closest_on_segment(pos, next,
				hit_robot.global_position + Vector2(0, -4))
			_sparks(last_impact_pos, Color(0.4, 0.95, 1.0))
			hit_robot.take_damage(BOLT_DAMAGE, _player.global_position)
			continue
		var wall_hit := _wall_hit_point(pos, next)
		if wall_hit != Vector2.INF or float(bolt["life"]) <= 0.0:
			_report_shot(bolt, false)
			last_impact_pos = wall_hit if wall_hit != Vector2.INF else next
			_sparks(last_impact_pos, Color(0.4, 0.95, 1.0))
			continue
		bolt["pos"] = next
		alive.append(bolt)
	_bolts = alive


func _report_shot(bolt: Dictionary, hit: bool) -> void:
	if bool(bolt["reported"]):
		return
	bolt["reported"] = true
	var target: Variant = bolt["target"]
	var target_pos := Vector2.ZERO
	var target_vel := Vector2.ZERO
	if target != null and is_instance_valid(target):
		target_pos = target.global_position
		target_vel = target.velocity
	else:
		target_pos = bolt["aim"]
	brain.observe_shot(float(bolt["fired_at"]), bolt["aim"],
		target_pos, target_vel, _player.global_position,
		_player.velocity, hit)


static func _closest_on_segment(a: Vector2, b: Vector2,
		p: Vector2) -> Vector2:
	var ab := b - a
	if ab.length_squared() <= 0.0:
		return a
	return a + ab * clampf((p - a).dot(ab) / ab.length_squared(),
		0.0, 1.0)


func _wall_hit_point(a: Vector2, b: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(a, b, 1)
	var hit := space.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else Vector2.INF


func spawn_enemy_bolt(from_pos: Vector2, target_pos: Vector2) -> void:
	# from_pos is the robot's cannon muzzle; the bolt runs exactly
	# along the telegraph line to target_pos.
	var dir := (target_pos - from_pos).normalized()
	last_enemy_shot_origin = from_pos
	last_enemy_shot_dir = dir
	last_enemy_shot_target = target_pos
	_enemy_bolts.append({
		"pos": from_pos, "vel": dir * ENEMY_BOLT_SPEED, "life": 1.6})
	_play_sound("laser_tick")


func _step_enemy_bolts(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for bolt in _enemy_bolts:
		var pos: Vector2 = bolt["pos"]
		var next := pos + (bolt["vel"] as Vector2) * delta
		bolt["life"] = float(bolt["life"]) - delta
		if _player != null and _respawn_timer <= 0.0 \
				and _segment_point_dist(pos, next,
					_player.global_position + Vector2(0, -4)) < 15.0:
			damage_player(ENEMY_DAMAGE)
			_sparks(_player.global_position, Color(1.0, 0.35, 0.25))
			continue
		if _wall_between(pos, next) or float(bolt["life"]) <= 0.0:
			continue
		bolt["pos"] = next
		alive.append(bolt)
	_enemy_bolts = alive


func damage_player(amount: float) -> void:
	if _respawn_timer > 0.0:
		return
	var _prev_health := player_health
	player_health = maxf(player_health - amount, 0.0)
	if _prev_health > 30.0 and player_health <= 30.0 and player_health > 0.0:
		var _audio: Node = get_tree().get_first_node_in_group("audio")
		if _audio != null and _audio.has_method("play_ai_voice"):
			_audio.play_ai_voice("c08_low_health")
	if _player != null and _player.has_method("on_hit"):
		_player.on_hit()
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("flash"):
		hud.flash(Color(0.9, 0.15, 0.1))
	_play_sound("error")
	if player_health <= 0.0 and _player != null:
		_respawn_timer = 1.6
		_player.input_frozen = true
		_status_label.text = "سیستم‌های حیاتی از کار افتاد… بازگشت به نقطه شروع"
		_play_sound("sting")


func on_robot_killed(robot: Node2D) -> void:
	kills += 1
	# Energy cell drop: walk over it for battery + a little health.
	_drops.append({"pos": robot.global_position, "age": 0.0})
	_status_label.text = "ربات نابود شد! سلول انرژی افتاد."
	_play_sound("spark")


func _step_drops(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for drop in _drops:
		drop["age"] = float(drop["age"]) + delta
		if _player != null \
				and _player.global_position.distance_to(drop["pos"]) < 30.0:
			_player.add_item("energy_cell", 1, 35.0)
			player_health = minf(max_player_health, player_health + 18.0)
			_status_label.text = "سلول انرژی برداشته شد (+باتری، +سلامتی)"
			_play_sound("chime")
			continue
		if float(drop["age"]) < 30.0:
			alive.append(drop)
	_drops = alive


func _wall_between(a: Vector2, b: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(a, b, 1)
	return not space.intersect_ray(query).is_empty()


static func _segment_point_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0:
		t = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _sparks(at: Vector2, color: Color) -> void:
	var sparks := CPUParticles2D.new()
	sparks.amount = 14
	sparks.lifetime = 0.35
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.spread = 180.0
	sparks.initial_velocity_min = 60.0
	sparks.initial_velocity_max = 220.0
	sparks.gravity = Vector2(0, 300)
	sparks.scale_amount_min = 1.2
	sparks.scale_amount_max = 2.4
	sparks.color = color
	add_child(sparks)
	sparks.global_position = at
	sparks.emitting = true
	var timer := get_tree().create_timer(0.6)
	timer.timeout.connect(sparks.queue_free)


func _draw() -> void:
	# Crosshair at the aim point the laser line passes through.
	if _player != null and not _player.input_frozen:
		var mp := to_local(_player.aim_point_current)
		var cc := Color(0.45, 0.95, 1.0, 0.85)
		draw_arc(mp, 7.0, 0, TAU, 24, cc, 1.4)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(mp + d * 4.0, mp + d * 10.0, cc, 1.4)
		draw_circle(mp, 1.3, cc)
	# Player bolts: cyan core with a soft glow underlay.
	for bolt in _bolts:
		var pos: Vector2 = bolt["pos"]
		var tail := pos - (bolt["vel"] as Vector2).normalized() * 34.0
		draw_line(tail, pos, Color(0.15, 0.7, 1.0, 0.35), 7.0)
		draw_line(tail, pos, Color(0.55, 0.97, 1.0), 3.0)
		draw_circle(pos, 3.4, Color(0.9, 1.0, 1.0))
	for bolt in _enemy_bolts:
		var pos: Vector2 = bolt["pos"]
		var tail := pos - (bolt["vel"] as Vector2).normalized() * 26.0
		draw_line(tail, pos, Color(1.0, 0.25, 0.15, 0.35), 6.0)
		draw_line(tail, pos, Color(1.0, 0.45, 0.3), 2.6)
		draw_circle(pos, 3.0, Color(1.0, 0.85, 0.7))
	# Muzzle flash at the gun.
	if _muzzle_flash > 0.0 and _player != null:
		var at := to_local(_muzzle_pos)
		var side := Vector2(-_muzzle_dir.y, _muzzle_dir.x)
		var tip := at + _muzzle_dir * 13.0 * _muzzle_flash
		draw_colored_polygon(PackedVector2Array([
			at + side * 4.5 * _muzzle_flash, tip,
			at - side * 4.5 * _muzzle_flash]),
			Color(0.6, 0.95, 1.0, 0.75))
		draw_circle(at, 6.0 * _muzzle_flash, Color(1, 1, 1, 0.9))
	# Energy cell drops: pulsing green diamond.
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 180.0)
	for drop in _drops:
		var at: Vector2 = drop["pos"]
		var r := 9.0 * pulse
		draw_colored_polygon(PackedVector2Array([
			at + Vector2(0, -r), at + Vector2(r * 0.7, 0),
			at + Vector2(0, r), at + Vector2(-r * 0.7, 0)]),
			Color(0.3, 1.0, 0.55, 0.9))
		draw_circle(at, 3.0, Color(0.9, 1.0, 0.9))


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 25
	add_child(_hud_layer)
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.07, 0.13, 0.78)
	panel.position = Vector2(12, 252)
	panel.size = Vector2(238, 96)
	_hud_layer.add_child(panel)
	var border := ColorRect.new()
	border.color = Color(0.2, 0.85, 1.0, 0.9)
	border.position = Vector2(12, 252)
	border.size = Vector2(238, 2)
	_hud_layer.add_child(border)
	_health_fill = _hud_bar(Vector2(22, 274), Color(0.3, 0.95, 0.55))
	_heat_fill = _hud_bar(Vector2(22, 300), Color(1.0, 0.62, 0.2))
	_hud_text("سلامتی", Vector2(22, 256), 13, Color(0.85, 0.97, 1.0))
	_hud_text("گرمای لیزر", Vector2(22, 282), 13, Color(0.85, 0.97, 1.0))
	_adapt_label = _hud_text("", Vector2(22, 310), 13,
		Color(1.0, 0.8, 0.45))
	_status_label = _hud_text("تفنگ لیزری: نشانه با موس، شلیک با کلیک چپ یا F",
		Vector2(22, 328), 12, Color(0.75, 0.9, 1.0))


func _hud_bar(at: Vector2, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.14, 0.2, 0.95)
	bg.position = at + Vector2(86, 2)
	bg.size = Vector2(128, 12)
	_hud_layer.add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = bg.position
	fill.size = bg.size
	_hud_layer.add_child(fill)
	return fill


func _hud_text(text: String, at: Vector2, size: int,
		color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.size = Vector2(222, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hud_layer.add_child(label)
	return label


func _update_hud() -> void:
	# Top-right health panel on the shared HUD (director 2027-01-01).
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("set_health"):
		hud.set_health(player_health, max_player_health)
	if _health_fill == null:
		return
	_health_fill.size.x = 128.0 * clampf(
		player_health / max_player_health, 0.0, 1.0)
	_health_fill.color = Color(0.95, 0.3, 0.25) \
		if player_health <= 30.0 else Color(0.3, 0.95, 0.55)
	_heat_fill.size.x = 128.0 * clampf(heat / 100.0, 0.0, 1.0)
	_heat_fill.color = Color(1.0, 0.2, 0.15) if overheated \
		else Color(1.0, 0.62, 0.2)
	var pct := int(round(brain.adaptation_level() * 100.0))
	_adapt_label.text = "سازگاری ربات‌ها با سبک جنگیدنت: %d٪" % pct


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play"):
		audio.play(sound_name)
