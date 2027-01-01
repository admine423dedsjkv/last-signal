extends CharacterBody2D
## Last Signal — engine_room patrol robot «کوره» (director msg 1626:
## every room has its own patrol robot, whole team).
##
## This room's OWN explorer variant (docs/team/03 §6-7): heavy engineering unit: heat shield + heat wave, dormant until power.
## Fixed learnable patrol on this room's floor, safe point respected,
## telegraphed attacks only, 8-direction movement, max one attacker
## at a time across the ship. Built unconditionally by the room
## (dual sync: standalone + assembled level_01, exactly once).
## Absolute room separation: only engine_room copies + shared art.

const VariantData := preload("res://scripts/levels/rooms/engine_room/enemy_variant_data_engine_room.gd")
const MapData := preload("res://scripts/levels/rooms/engine_room/ship_map_data_engine_room.gd")
const TEXTURE: Texture2D = preload("res://assets/sprites/enemies/enemy_robot_atlas.png")
const FONT: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")
const CELL := Vector2(112, 104)
const BASE_SCALE := 0.62
const MAP_SCALE := 3.0
## Radar pulses are heard from much farther than they reveal.
const PULSE_HEARING_RANGE := 1050.0
## Preferred fighting distance: pressure, not point-blank.
const KEEP_RANGE := 150.0

enum State { PATROL, SUSPICIOUS, CHASE, RETURN, RETREAT }

var max_health: float = float(VariantData.VARIANT["max_health"])
var health: float = float(VariantData.VARIANT["max_health"])
var speed: float = float(VariantData.VARIANT["speed"])
## Injected by the corridor combat system.
var brain: RefCounted = null
var combat: Node = null

var _state: int = State.PATROL
var _player: Node2D = null
var _pulse_connected: bool = false
var _investigate_point: Vector2 = Vector2.ZERO
var _scan_left: float = 0.0
var _last_seen_pos: Vector2 = Vector2.ZERO
var _lose_left: float = 0.0
var _lock_time: float = 0.0
var _voice_seen_once := false
var _attack_timer: float = 0.0
var _telegraph: float = 0.0
var _telegraph_total: float = float(VariantData.VARIANT["telegraph_time"])
var _flash: float = 0.0
var _time: float = 0.0
var _anim_dir: String = "down"
## 8-way travel sector (director rule 2026-01-01).
var move_sector: String = "down"
var _lean: float = 0.0
var _dead: bool = false
var _rng := RandomNumberGenerator.new()
var _retreat_left: float = 0.0
var _retreated_once: bool = false
var _special_timer: float = 3.0
var _freeze_left: float = 0.0
var _flee_left: float = 0.0
var _speed_factor: float = 1.0
var _shots_seen: int = 0
var _dodge_cooldown_left: float = 0.0
var _dodge_dir: Vector2 = Vector2.ZERO
var _dodge_left: float = 0.0
var _status_shown: bool = false
var _stuck_time: float = 0.0
var _stuck_anchor: Vector2 = Vector2.ZERO
var _dormant: bool = true
var _inert: bool = false

var _sprite: AnimatedSprite2D
var _health_bar: ColorRect
var _state_label: Label

## Test hooks.
var shots_fired: int = 0
var special_activations: int = 0
var pulses_heard: int = 0
var telegraphs_started: int = 0


func _ready() -> void:
	_rng.randomize()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemies")
	add_to_group("engine_room_patrol")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.scale = Vector2.ONE * BASE_SCALE
	_sprite.position = Vector2(0, -12)
	# Grey-blue security tint; the red AI eye stays red (03 §6).
	_sprite.modulate = Color(1.1, 0.82, 0.62)
	_build_sprite_frames()
	_sprite.play("idle_down")
	add_child(_sprite)
	var health_bg := ColorRect.new()
	health_bg.color = Color(0.08, 0.08, 0.12, 0.8)
	health_bg.position = Vector2(-17, -44)
	health_bg.size = Vector2(34, 5)
	add_child(health_bg)
	_health_bar = ColorRect.new()
	_health_bar.color = Color(0.95, 0.3, 0.25)
	_health_bar.position = Vector2(-16, -43)
	_health_bar.size = Vector2(32, 3)
	add_child(_health_bar)
	var name_label := Label.new()
	name_label.text = str(VariantData.VARIANT["variant_name_fa"])
	name_label.add_theme_font_override("font", FONT)
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	name_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08))
	name_label.add_theme_constant_override("outline_size", 4)
	name_label.text_direction = Control.TEXT_DIRECTION_RTL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(-30, -62)
	name_label.size = Vector2(60, 16)
	add_child(name_label)
	_state_label = Label.new()
	_state_label.add_theme_font_override("font", FONT)
	_state_label.add_theme_font_size_override("font_size", 16)
	_state_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08))
	_state_label.add_theme_constant_override("outline_size", 5)
	_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state_label.position = Vector2(-15, -84)
	_state_label.size = Vector2(30, 20)
	add_child(_state_label)


func state_name() -> String:
	match _state:
		State.PATROL:
			return "patrol"
		State.SUSPICIOUS:
			return "suspicious"
		State.CHASE:
			return "chase"
		State.RETURN:
			return "return"
		State.RETREAT:
			return "retreat"
	return "patrol"


func is_attacking() -> bool:
	return _telegraph > 0.0


func telegraph_remaining() -> float:
	return _telegraph


func is_dead() -> bool:
	return _dead


func safe_point() -> Vector2:
	return VariantData.SAFE_POINT_IMAGE * MAP_SCALE


func player_in_safe_zone() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	return _player.global_position.distance_to(safe_point()) \
		<= float(VariantData.VARIANT["safe_zone_radius"])


## Radar hook: the patrol hears the pulse and investigates. Called
## through the player's pulse_emitted signal (connected lazily, the
## player spawns after the room in both standalone and assembled).
func on_radar_pulse(_origin: Vector2, _radius: float) -> void:
	# Hearing the radar pulse from afar is the corridor variant's
	# power, not this room's («کوره»): pulses do not lure it.
	pass



func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	_flash = maxf(_flash - delta * 6.0, 0.0)
	_sprite.modulate = Color(1.1, 0.82, 0.62).lerp(Color(2.2, 0.6, 0.5), _flash)
	_find_player()
	var visible := _can_see_player()
	if _special_tick(delta, visible):
		_telegraph = 0.0
		velocity = Vector2.ZERO
		_update_animation(delta)
		queue_redraw()
		return
	if _dialogue_or_puzzle_open():
		# Fairness rule (04 §5.2.4): never attack while the player is
		# reading dialogue or solving a puzzle.
		_telegraph = 0.0
		velocity = Vector2.ZERO
		_update_animation(delta)
		queue_redraw()
		return
	_update_state(delta, visible)
	var move := _desired_move(delta, visible)
	_move_constrained(move, delta)
	_update_attack(delta, visible)
	_update_animation(delta)
	_update_state_label()
	queue_redraw()


func _find_player() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		_pulse_connected = false
	if _player != null and not _pulse_connected \
			and _player.has_signal("pulse_emitted"):
		if not _player.pulse_emitted.is_connected(on_radar_pulse):
			_player.pulse_emitted.connect(on_radar_pulse)
		_pulse_connected = true


func _dialogue_or_puzzle_open() -> bool:
	for guide in get_tree().get_nodes_in_group("guide_robot"):
		if guide.has_method("is_dialogue_open") and guide.is_dialogue_open():
			return true
	if _player != null and _player.get("input_frozen") == true:
		return true
	return false


func _can_see_player() -> bool:
	if _inert or _dormant:
		return false
	if _player == null or player_in_safe_zone():
		return false
	if not _is_floor_point(_player.global_position):
		return false
	var dist := global_position.distance_to(_player.global_position)
	if dist > float(VariantData.VARIANT["vision_range"]):
		return false
	return _has_line_of_sight(_player.global_position + Vector2(0, -4))


func _has_line_of_sight(target: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, -4), target, 1)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return true
	# A hit at the player's own body still counts as seeing them.
	return (hit["position"] as Vector2).distance_to(target) <= 22.0


func _update_state(delta: float, visible: bool) -> void:
	if _state == State.RETREAT:
		_lock_time = 0.0
		return
	if visible:
		if _state != State.CHASE:
			_state = State.CHASE
			_lock_time = 0.0
			_play_sound("warning")
			_ai_voice("c02_stop" if _voice_seen_once else "c01_carrier_seen")
			_voice_seen_once = true
		_last_seen_pos = _player.global_position
		_lose_left = float(VariantData.VARIANT["lose_player_time"])
		_lock_time += delta
		return
	_lock_time = 0.0
	if _state == State.CHASE:
		_lose_left -= delta
		if _lose_left <= 0.0:
			_state = State.RETURN
			_ai_voice("c03_lost_sight")
			if brain != null:
				brain.resume_nearest(global_position)
	elif _state == State.RETURN:
		_state = State.PATROL


func _desired_move(delta: float, visible: bool) -> Vector2:
	if _dodge_left > 0.0:
		return _dodge_dir * speed * 1.15
	if _flee_left > 0.0 and _player != null:
		var away := global_position - _player.global_position
		if away.length() > 1.0:
			return away.normalized() * speed
	if _state == State.RETREAT:
		var home := VariantData.START_POINT_IMAGE * MAP_SCALE
		var to_home := home - global_position
		if to_home.length() <= 18.0:
			return Vector2.ZERO
		return to_home.normalized() * speed
	match _state:
		State.CHASE:
			var target := _player.global_position if visible else _last_seen_pos
			var to_target := target - global_position
			var dist := to_target.length()
			if dist > KEEP_RANGE:
				return to_target.normalized() * speed
			if dist < KEEP_RANGE - 45.0 and dist > 1.0:
				return -to_target.normalized() * speed * 0.55
			return Vector2.ZERO
		State.SUSPICIOUS:
			if _scan_left > 0.0:
				_scan_left -= delta
				if _scan_left <= 0.0:
					_state = State.RETURN
					if brain != null:
						brain.resume_nearest(global_position)
				return Vector2.ZERO
			var to_point := _investigate_point - global_position
			if to_point.length() <= 22.0:
				_scan_left = 1.2
				return Vector2.ZERO
			return to_point.normalized() * speed
		_:
			if brain == null:
				return Vector2.ZERO
			var goal: Vector2 = brain.patrol_goal(global_position, delta)
			var to_goal := goal - global_position
			if to_goal.length() <= 4.0:
				return Vector2.ZERO
			return to_goal.normalized() * speed


## Movement is clamped to the corridor floor: the patrol can never
## cross a door span into another room, enter a solid island, or
## step into the spawn safe zone.
func _move_constrained(move: Vector2, delta: float) -> void:
	move = move * _speed_factor
	var before := global_position
	var candidates := [
		before + move * delta,
		before + Vector2(move.x, 0) * delta,
		before + Vector2(0, move.y) * delta,
	]
	var chosen := before
	for candidate in candidates:
		if _position_allowed(candidate, before):
			chosen = candidate
			break
	velocity = (chosen - before) / delta if delta > 0.0 else Vector2.ZERO
	move_and_slide()
	# Physics sliding must not push the robot off its floor either.
	if not _position_allowed(global_position, before):
		global_position = before
		velocity = Vector2.ZERO


func _position_allowed(pos: Vector2, from_pos: Vector2) -> bool:
	if not _is_floor_point(pos):
		return false
	var safe_radius := float(VariantData.VARIANT["safe_zone_radius"])
	# Never enter the safe zone; if somehow inside, walking out is fine.
	if pos.distance_to(safe_point()) < safe_radius \
			and from_pos.distance_to(safe_point()) >= safe_radius:
		return false
	return true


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


func _update_attack(delta: float, visible: bool) -> void:
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	if _inert or _dormant or _state == State.RETREAT:
		_telegraph = 0.0
		return
	if _telegraph > 0.0:
		if not visible:
			# Breaking line of sight cancels the shot — fair warning
			# means a real chance to escape it.
			_telegraph = 0.0
			return
		_telegraph -= delta
		if _telegraph <= 0.0 and combat != null:
			shots_fired += 1
			# Heat wave up close, bolt at range (special power).
			if _player != null and global_position.distance_to(
					_player.global_position) <= 180.0 and combat != null:
				special_activations += 1
				_play_sound("hum")
				combat.damage_player(float(VariantData.VARIANT["damage"]))
				var push := (_player.global_position - global_position)
				if push.length() > 1.0:
					_player.velocity = push.normalized() * 220.0
			elif combat != null:
				combat.spawn_enemy_bolt(
					global_position + Vector2(0, -18),
					_player.global_position + Vector2(0, -4))

			_attack_timer = _rng.randf_range(
				float(VariantData.VARIANT["attack_cooldown_min"]),
				float(VariantData.VARIANT["attack_cooldown_max"]))
		return
	if _state != State.CHASE or not visible or _attack_timer > 0.0:
		return
	if _lock_time < float(VariantData.VARIANT["first_shot_delay"]):
		return
	var dist := global_position.distance_to(_player.global_position)
	if dist < float(VariantData.VARIANT["attack_range_min"]) \
			or dist > float(VariantData.VARIANT["attack_range_max"]):
		return
	# Max ONE simultaneous attacker ship-wide (04 §5.2): if another
	# room's robot is already telegraphing, this one holds fire.
	for other in get_tree().get_nodes_in_group("enemies"):
		if other != self and is_instance_valid(other) \
				and other.has_method("is_attacking") and other.is_attacking():
			return
	_telegraph_total = float(VariantData.VARIANT["telegraph_time"])
	_telegraph = _telegraph_total
	telegraphs_started += 1
	_play_sound("warning")


func _draw() -> void:
	# Shoulder patrol light: amber while patrolling, red on lock.
	var light := Color(1.0, 0.72, 0.25)
	if _state == State.CHASE:
		light = Color(1.0, 0.2, 0.15)
	elif _state == State.SUSPICIOUS:
		light = Color(1.0, 0.9, 0.3)
	var pulse := 0.65 + 0.35 * sin(_time * 5.0)
	draw_circle(Vector2(16, -34), 7.0, Color(light, 0.18 * pulse))
	draw_circle(Vector2(16, -34), 3.2, Color(light, pulse))
	if _telegraph > 0.0 and _player != null:
		var target := to_local(_player.global_position + Vector2(0, -4))
		var from := Vector2(0, -18)
		var k := 1.0 - _telegraph / _telegraph_total
		var alpha := 0.35 + 0.55 * k
		var segs := 14
		for i in segs:
			if i % 2 == 0:
				var a := from.lerp(target, float(i) / segs)
				var b := from.lerp(target, float(i + 1) / segs)
				draw_line(a, b, Color(1, 0.2, 0.15, alpha), 1.6 + k * 1.6)
		draw_arc(target, lerpf(16.0, 7.0, k), 0, TAU, 24,
			Color(1, 0.25, 0.18, alpha), 2.0)


func _update_state_label() -> void:
	match _state:
		State.CHASE:
			_state_label.text = "!"
			_state_label.add_theme_color_override(
				"font_color", Color(1.0, 0.3, 0.22))
		State.SUSPICIOUS:
			_state_label.text = "؟"
			_state_label.add_theme_color_override(
				"font_color", Color(1.0, 0.85, 0.3))
		_:
			_state_label.text = ""


func take_damage(amount: float, _from_pos: Vector2) -> void:
	if _dead:
		return
	wake()
	# Heat shield: frontal hits are mostly absorbed; hit the back.
	var facing := velocity.normalized() if velocity.length() > 1.0 \
		else Vector2.DOWN
	var from_dir := (_from_pos - global_position).normalized()
	if facing.dot(from_dir) > 0.3:
		amount *= 0.35
	health -= amount
	_ai_voice("c04_robot_damaged")
	_flash = 1.0
	_play_sound("robot_hit")
	_health_bar.size.x = 32.0 * clampf(health / max_health, 0.0, 1.0)
	if health <= 0.0:
		_dead = true
		_ai_voice("c06_unit_lost")
		if combat != null:
			combat.on_robot_killed(self)
		_play_sound("zap")
		queue_free()


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add_anim(frames, "idle_down", 0, [0, 1], 2.2)
	_add_anim(frames, "idle_left", 0, [2], 1.0)
	_add_anim(frames, "idle_right", 0, [3], 1.0)
	_add_anim(frames, "idle_up", 0, [4, 5], 2.2)
	_add_anim(frames, "walk_down", 1, [0, 1], 7.0)
	_add_anim(frames, "walk_right", 1, [2, 3], 7.0)
	_add_anim(frames, "walk_up", 1, [4, 5], 7.0)
	_add_anim(frames, "walk_left", 1, [6, 7], 7.0)
	_add_anim(frames, "attack_down", 2, [0, 1, 2], 9.0)
	_add_anim(frames, "attack_side", 2, [3, 4], 9.0)
	_add_anim(frames, "attack_up", 2, [5, 6], 9.0)
	_sprite.sprite_frames = frames


func _add_anim(frames: SpriteFrames, anim_name: String, row: int,
		cols: Array, fps: float) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, not anim_name.begins_with("attack"))
	for c in cols:
		var tex := AtlasTexture.new()
		tex.atlas = TEXTURE
		tex.region = Rect2(c * CELL.x, row * CELL.y, CELL.x, CELL.y)
		frames.add_frame(anim_name, tex)


func _update_animation(_delta: float) -> void:
	var moving := velocity.length() > 18.0
	if moving:
		move_sector = sector8(velocity)
	var target_lean := signf(velocity.x) * 0.07 \
		if moving and "_" in move_sector else 0.0
	_lean = lerpf(_lean, target_lean, minf(_delta * 10.0, 1.0))
	_sprite.rotation = _lean
	if moving:
		if absf(velocity.x) >= absf(velocity.y):
			_anim_dir = "right" if velocity.x > 0.0 else "left"
		else:
			_anim_dir = "down" if velocity.y > 0.0 else "up"
	elif _state == State.CHASE and _player != null:
		var d := _player.global_position - global_position
		if absf(d.x) >= absf(d.y):
			_anim_dir = "right" if d.x > 0.0 else "left"
		else:
			_anim_dir = "down" if d.y > 0.0 else "up"
	var anim: String
	if _telegraph > 0.0:
		anim = "attack_down" if _anim_dir == "down" else \
			("attack_up" if _anim_dir == "up" else "attack_side")
	else:
		anim = ("walk_" if moving else "idle_") + _anim_dir
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)
	_sprite.flip_h = _anim_dir == "left" and anim == "attack_side"
	_sprite.position.y = -12.0 + (sin(_time * 11.0) * 1.1 if moving
		else sin(_time * 2.0) * 0.7)


func current_animation() -> String:
	return _sprite.animation


## Per-variant special power / limitation tick. Returns true when
## the robot is frozen this frame (stutter, dormant, inert).
func _special_tick(delta: float, _visible: bool) -> bool:
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	_speed_factor = 1.0
	# Retreat at the variant's health threshold (once): back off to
	# the patrol start, AI voice C-05, no attacks while retreating.
	var ratio := float(VariantData.VARIANT["retreat_health_ratio"])
	if ratio > 0.0 and not _retreated_once and health > 0.0 \
			and health / max_health <= ratio:
		_retreated_once = true
		_state = State.RETREAT
		_retreat_left = 4.0
		_telegraph = 0.0
		_ai_voice("c05_retreat")
		if combat != null and combat.has_method("set_status"):
			combat.set_status("واحد عقب می‌نشیند. این پیروزی نیست؛ فقط تأخیر است.")
	if _state == State.RETREAT:
		_retreat_left -= delta
		if _retreat_left <= 0.0:
			_state = State.PATROL
			if brain != null:
				brain.resume_nearest(global_position)

	# Dormant until power returns (limitation/power): wakes when the
	# guide robot is activated or any tower regains power.
	if _dormant:
		_sprite.modulate = Color(0.4, 0.42, 0.48)
		_special_timer -= delta
		if _special_timer <= 0.0:
			_special_timer = 0.5
			for guide in get_tree().get_nodes_in_group("guide_robot"):
				if guide.has_method("is_activated") and guide.is_activated():
					wake()
			for tower in get_tree().get_nodes_in_group("towers"):
				if tower.get("power_restored") == true:
					wake()
		return _dormant
	# Heat-shield hum while awake and the player is in the room.
	_special_timer -= delta
	if _special_timer <= 0.0:
		_special_timer = 4.0
		if _player != null and _is_floor_point(_player.global_position):
			_play_sound("hum")
	return false


func is_dormant() -> bool:
	return _dormant


func is_inert() -> bool:
	return _inert


func wake() -> void:
	if _dormant:
		_dormant = false
		special_activations += 1
		_play_sound("warning")
		if combat != null and combat.has_method("set_status"):
			_ai_voice("c14_furnace_heat")
			combat.set_status("کوره بیدار شد. برق را خودت برگرداندی، حامل.")


## Player fired (legacy armed combat calls this on every enemy):
## the analyst dodges (capped chance/cooldown); others just count.
func on_player_fired(_aim_point: Vector2) -> void:
	_shots_seen += 1
	var chance := float(VariantData.VARIANT.get("dodge_chance", 0.0))
	if chance <= 0.0 or _dodge_cooldown_left > 0.0 or _dead:
		return
	if _rng.randf() > chance:
		return
	_dodge_cooldown_left = float(VariantData.VARIANT.get("dodge_cooldown", 0.7))
	_dodge_left = 0.25
	var side := Vector2.RIGHT
	if _player != null:
		var to_player := (_player.global_position - global_position).normalized()
		side = Vector2(-to_player.y, to_player.x)
		if _rng.randf() < 0.5:
			side = -side
	_dodge_dir = side
	special_activations += 1


func reset_patrol() -> void:
	_state = State.PATROL
	_telegraph = 0.0
	_retreat_left = 0.0
	_flee_left = 0.0
	_freeze_left = 0.0
	velocity = Vector2.ZERO



func _play_sound(sound_name: String) -> void:
	if combat != null and combat.has_method("play_combat_sound"):
		combat.play_combat_sound(sound_name)

## 8-way travel sector name for a heading vector (director rule
## 2026-01-01: every character moves in 8 directions). Pure helper.
static func sector8(v: Vector2) -> String:
	if v.length() < 0.001:
		return "down"
	var names := ["right", "down_right", "down", "down_left",
		"left", "up_left", "up", "up_right"]
	var idx := int(round(v.angle() / (PI / 4.0))) % 8
	if idx < 0:
		idx += 8
	return names[idx]

## AI robotic voice line via AudioManager (AI bus, cooldown there).
func _ai_voice(line: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play_ai_voice"):
		audio.play_ai_voice(line)
