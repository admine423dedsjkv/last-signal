extends Node2D
## Last Signal — communications patrol system «پارازیت» (director msg
## 1626: every room has its own patrol robot, whole team).
##
## Owns this room's single patrol robot, its telegraphed attacks,
## player damage/respawn at this room's safe point, jam ring and
## combat sounds. Built unconditionally by the room (dual sync:
## standalone + assembled level_01, exactly once). The compact
## health HUD shows only while the player is in this room, so the
## seven room systems never stack in the assembled level.
## Absolute room separation: only communications copies.

const VariantData := preload("res://scripts/levels/rooms/communications/enemy_variant_data_communications.gd")
const BRAIN_SCRIPT: Script = preload("res://scripts/levels/rooms/communications/patrol_brain_communications.gd")
const ENEMY_SCRIPT: Script = preload("res://scripts/levels/rooms/communications/patrol_robot_communications.gd")
const FONT: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")
const MAP_SCALE := 3.0
const AREA_RECT_WORLD := Rect2(3090, 696, 480, 720)

## Team combat sounds (assets/audio/team/, sound-designer role).
## Missing files are skipped gracefully; the procedural AudioManager
## names remain as fallback.
const TEAM_SOUNDS := {
	"warning": "res://assets/audio/team/robot_warning.wav",
	"laser": "res://assets/audio/team/laser_shot.wav",
	"hurt": "res://assets/audio/team/player_hurt.wav",
	"servo": "res://assets/audio/team/robot_servo.wav",
	"destroyed": "res://assets/audio/team/robot_destroyed.wav",
	"robot_hit": "res://assets/audio/team/robot_hit.wav",
	"alarm": "res://assets/audio/team/alarm.wav",
	"hum": "res://assets/audio/team/shield_heat_hum.wav",
}
const FALLBACK_SOUNDS := {
	"warning": "laser_tick",
	"laser": "laser_tick",
	"hurt": "error",
	"servo": "spark",
	"destroyed": "zap",
	"robot_hit": "spark",
	"alarm": "sting",
	"hum": "spark",
}

var brain: RefCounted = BRAIN_SCRIPT.new()
var robot: CharacterBody2D = null
var player_health: float = 100.0
var max_player_health: float = 100.0
var kills: int = 0

var _player: CharacterBody2D = null
var _bolts: Array[Dictionary] = []
var _invulnerable_left: float = 0.0
var _respawn_timer: float = 0.0
var _time: float = 0.0
var _sound_players: Array[AudioStreamPlayer] = []
var _next_sound_player: int = 0
var _health_fill: ColorRect
var _hud_layer: CanvasLayer
var _jam_pos: Vector2 = Vector2.ZERO
var _jam_left: float = 0.0
var jam_pulses: int = 0
var _status_label: Label

## Test hooks.
var bolts_fired: int = 0
var damage_taken: float = 0.0
var respawns: int = 0
var sounds_played: Array[String] = []


func _ready() -> void:
	_build_sound_pool()
	_build_hud()
	spawn_robot(VariantData.START_POINT_IMAGE * MAP_SCALE)


func spawn_point() -> Vector2:
	return VariantData.SAFE_POINT_IMAGE * MAP_SCALE


func spawn_robot(pos: Vector2) -> CharacterBody2D:
	robot = ENEMY_SCRIPT.new()
	robot.name = "PatrolRobot"
	robot.brain = brain
	robot.combat = self
	add_child(robot)
	robot.global_position = pos
	return robot


func _physics_process(delta: float) -> void:
	_time += delta
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_do_respawn()
	_step_bolts(delta)
	_jam_left = maxf(_jam_left - delta, 0.0)
	if _hud_layer != null:
		_hud_layer.visible = _player != null \
			and AREA_RECT_WORLD.has_point(_player.global_position)
		# Standalone medical/lab also have the legacy armed-combat
		# HUD bottom-left; lift this panel above it there.
		if get_tree().root.find_child("CombatSystem", true, false) != null:
			_hud_layer.offset = Vector2(0, -64)
	_update_hud()
	queue_redraw()


func spawn_enemy_bolt(from_pos: Vector2, target_pos: Vector2) -> void:
	var dir := (target_pos - from_pos).normalized()
	_bolts.append({
		"pos": from_pos,
		"vel": dir * float(VariantData.VARIANT["bolt_speed"]),
		"life": 1.4,
	})
	bolts_fired += 1
	play_combat_sound("laser")


func _step_bolts(delta: float) -> void:
	var alive: Array[Dictionary] = []
	var safe_radius := float(VariantData.VARIANT["safe_zone_radius"])
	for bolt in _bolts:
		var pos: Vector2 = bolt["pos"]
		var next: Vector2 = pos + (bolt["vel"] as Vector2) * delta
		bolt["life"] = float(bolt["life"]) - delta
		# Bolts never enter the spawn safe zone.
		if next.distance_to(spawn_point()) <= safe_radius:
			continue
		if _player != null and _respawn_timer <= 0.0 \
				and _segment_point_dist(pos, next,
					_player.global_position + Vector2(0, -4)) < 15.0:
			damage_player(float(VariantData.VARIANT["damage"]))
			continue
		if _wall_between(pos, next) or float(bolt["life"]) <= 0.0:
			continue
		bolt["pos"] = next
		alive.append(bolt)
	_bolts = alive


func damage_player(amount: float) -> void:
	if _respawn_timer > 0.0 or _invulnerable_left > 0.0:
		return
	# The safe zone is truly safe, even against a bolt already flying.
	if _player != null and _player.global_position.distance_to(spawn_point()) \
			<= float(VariantData.VARIANT["safe_zone_radius"]):
		return
	var _prev_health := player_health
	player_health = maxf(player_health - amount, 0.0)
	if _prev_health > 30.0 and player_health <= 30.0 and player_health > 0.0:
		var _audio: Node = get_tree().get_first_node_in_group("audio")
		if _audio != null and _audio.has_method("play_ai_voice"):
			_audio.play_ai_voice("c08_low_health")
	damage_taken += amount
	_invulnerable_left = float(VariantData.VARIANT["invulnerability_time"])
	play_combat_sound("hurt")
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("flash"):
		hud.flash(Color(0.9, 0.15, 0.1))
	if player_health <= 0.0:
		_respawn_timer = 1.6
		_set_status("پارازیت تو را گرفت… بازگشت به نقطهٔ امن")
		play_combat_sound("alarm")


func _do_respawn() -> void:
	var _audio: Node = get_tree().get_first_node_in_group("audio")
	if _audio != null and _audio.has_method("play_ai_voice"):
		_audio.play_ai_voice("d64_body_safe")
	respawns += 1
	player_health = max_player_health
	_invulnerable_left = float(
		VariantData.VARIANT["respawn_invulnerability_time"])
	_bolts.clear()
	if _player != null:
		_player.global_position = spawn_point()
		_player.velocity = Vector2.ZERO
	# The patrol returns to its route start: a clean, fair reset.
	if robot != null and is_instance_valid(robot):
		robot.global_position = VariantData.START_POINT_IMAGE * MAP_SCALE
		robot.velocity = Vector2.ZERO
		brain.resume_nearest(robot.global_position)
		if robot.has_method("reset_patrol"):
			robot.reset_patrol()
	_set_status("در نقطهٔ امن بیدار شدی؛ پیشرفتت سر جایش است.")


func on_robot_killed(_robot: Node2D) -> void:
	kills += 1
	_set_status("پارازیت از کار افتاد. مخابرات ساکت شد.")
	play_combat_sound("destroyed")


func play_combat_sound(sound_name: String) -> void:
	sounds_played.append(sound_name)
	var path: String = TEAM_SOUNDS.get(sound_name, "")
	if path != "" and ResourceLoader.exists(path) \
			and not _sound_players.is_empty():
		var stream: AudioStream = load(path)
		if stream != null:
			var p := _sound_players[_next_sound_player]
			_next_sound_player = (_next_sound_player + 1) % _sound_players.size()
			p.stream = stream
			p.play()
			return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play"):
		audio.play(FALLBACK_SOUNDS.get(sound_name, sound_name))


func _build_sound_pool() -> void:
	for i in 4:
		var p := AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX") >= 0:
			p.bus = "SFX"
		add_child(p)
		_sound_players.append(p)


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


func set_status(text: String) -> void:
	_set_status(text)


## Jamming pulse ring (communications variant; harmless elsewhere).
func trigger_jam(pos: Vector2) -> void:
	_jam_pos = pos
	_jam_left = 1.2
	jam_pulses += 1
	queue_redraw()


func _draw() -> void:
	if _jam_left > 0.0:
		var k := 1.0 - _jam_left / 1.2
		draw_arc(_jam_pos, 30.0 + k * 190.0, 0, TAU, 48,
			Color(0.4, 1.0, 0.6, 0.55 * (1.0 - k)), 3.0)
		draw_arc(_jam_pos, 18.0 + k * 120.0, 0, TAU, 40,
			Color(0.4, 1.0, 0.6, 0.4 * (1.0 - k)), 2.0)
	for bolt in _bolts:
		var pos: Vector2 = bolt["pos"]
		var tail := pos - (bolt["vel"] as Vector2).normalized() * 26.0
		draw_line(tail, pos, Color(1.0, 0.25, 0.15, 0.35), 6.0)
		draw_line(tail, pos, Color(1.0, 0.45, 0.3), 2.6)
		draw_circle(pos, 3.0, Color(1.0, 0.85, 0.7))


## Compact Persian health readout (bottom-left, clear of the main
## HUD). The corridor has no gun, so there is no heat/adaptation UI.
func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	var layer := _hud_layer
	layer.layer = 25
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.07, 0.13, 0.78)
	panel.position = Vector2(12, 292)
	panel.size = Vector2(238, 56)
	layer.add_child(panel)
	var border := ColorRect.new()
	border.color = Color(0.2, 0.85, 1.0, 0.9)
	border.position = Vector2(12, 292)
	border.size = Vector2(238, 2)
	layer.add_child(border)
	var title := Label.new()
	title.text = "سلامتی"
	title.position = Vector2(22, 296)
	title.size = Vector2(70, 18)
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(0.85, 0.97, 1.0))
	title.text_direction = Control.TEXT_DIRECTION_RTL
	layer.add_child(title)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.14, 0.2, 0.95)
	bg.position = Vector2(108, 298)
	bg.size = Vector2(128, 12)
	layer.add_child(bg)
	_health_fill = ColorRect.new()
	_health_fill.color = Color(0.3, 0.95, 0.55)
	_health_fill.position = bg.position
	_health_fill.size = bg.size
	layer.add_child(_health_fill)
	_status_label = Label.new()
	_status_label.text = "پارازیت کنار بانک‌های ماشین است؛ بین موج‌هایش کار کن."
	_status_label.position = Vector2(22, 318)
	_status_label.size = Vector2(222, 18)
	_status_label.add_theme_font_override("font", FONT)
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override(
		"font_color", Color(0.75, 0.9, 1.0))
	_status_label.text_direction = Control.TEXT_DIRECTION_RTL
	layer.add_child(_status_label)


func _set_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text


func _update_hud() -> void:
	if _health_fill == null:
		return
	_health_fill.size.x = 128.0 * clampf(
		player_health / max_player_health, 0.0, 1.0)
	_health_fill.color = Color(0.95, 0.3, 0.25) \
		if player_health <= 30.0 else Color(0.3, 0.95, 0.55)
