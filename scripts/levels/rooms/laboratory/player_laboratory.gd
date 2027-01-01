## Last Signal — player controller, laboratory copy (2026-11-30).
## Verbatim copy of scripts/characters/player.gd except the radar
## preload below, which points at this room's own radar_pulse copy.
extends CharacterBody2D
## Last Signal — Player controller (Phase 1 + Phase 2, animation rework 2026-11-12).
##
## Pattern (GodotPrompter player-controller + awesome-gamedev godot-2d-movement):
## top-down CharacterBody2D, MOTION_MODE_FLOATING, accel/friction in
## _physics_process, Input.get_vector over custom move_* actions, move_and_slide().
## Rejected alternative: instant velocity = input * speed (no accel/friction,
## feels stiff) and using built-in ui_* actions (conflicts with UI navigation later).
##
## Phase 6 additions (Energy and Inventory):
## - Battery: max 100, passive drain 0.5/s, radar pulse costs 15 (the cost
##   deferred from Phase 4). Below the cost the pulse is blocked with a HUD
##   message. At 0 the radar is dead but movement is unaffected (no fail
##   state yet — that comes with Phase 9 menus).
## - Inventory: a plain Dictionary {item_id: count}. Consumables apply
##   their effect immediately on pickup AND are counted, because Phase 7
##   puzzles will need non-consumable items too. Rejected alternative:
##   Resource-based items + capacity limits (awesome-gamedev
##   survival-crafting points at godot-resources for that) — overkill for
##   2 consumables; revisit when puzzle items arrive in Phase 7.
##
## Phase 4 additions (Radar Pulse):
## - Q emits an expanding ring (scenes/systems/radar_pulse.tscn). Cooldown
##   5 s, max radius 160 px, expand 320 px/s (reaches max in 0.5 s).
## - Battery cost (Phase 6, implemented): each pulse costs 15 battery and
##   is blocked below that. (This comment previously said the cost was
##   deferred — it was added in Phase 6; fixed 2026-11-12.)
## - Investigation hook for Phase 5: signal pulse_emitted(origin, radius).
##   Enemies connect to it and investigate the origin. The pulse itself
##   does not know about enemies.
##
## Phase 3 additions (interaction):
## - Interaction is distance-based: the nearest node in group "interactable"
##   within INTERACT_RANGE is the current target; E (action "interact")
##   calls its interact(). Rejected alternative: Area2D overlap detection
##   (GodotPrompter component-system InteractableComponent) — more moving
##   parts (layers, overlap edge cases) for 3-5 interactables; distance
##   checks are simpler and fully testable headless. Revisit if the count
##   grows (Phase 8 towers, Phase 5 enemies).
## - HUD is looked up lazily via group "hud" and may be absent (level tests
##   load the level without the Main scene); all HUD calls are null-guarded.
##
## Sprite stacking (2026-11-30, replaces the 2026-11-12 AnimatedSprite2D
## system and its 8 idle/walk animations): the player is a fake-3D stack
## (scripts/characters/sprite_stack.gd, danielwh2/sprite-stacking) carved
## from the astronaut sheet's front/side/back views plus a drawn top view.
## The stack turns smoothly toward the movement heading (see
## _heading_angle) — including diagonals — and keeps its heading when idle.
## Facing is the dominant cardinal direction, remembered when idle, for
## logic and tests. The old walk frames (leg-shifted 16x16 atlas pixels)
## are gone; the walk read is the turn plus the 1 px bob below.
## - Phase 2 additions (GodotPrompter camera-system + animation-system):
## - Movement state is a plain bool (is_moving). Rejected: a full state-machine
##   node for two states (idle/moving) — that comes with enemy AI in Phase 5.
## - Walk bob is code-driven (sin on distance moved), NOT an AnimationPlayer
##   clip: the stack is one rigid figure, and a keyframed clip would need
##   articulated art that does not exist.
## - Camera look-ahead: Camera2D.offset lerped toward the movement direction
##   (adapted from the camera-system manual-follow pattern; the camera stays
##   a child of the player, so no separate follow script is needed).

@export var speed: float = 200.0
@export var acceleration: float = 1500.0
@export var friction: float = 1200.0
@export var stop_speed: float = 8.0
@export var bob_amplitude: float = 1.0
@export var bob_cycles_per_pixel: float = 0.35
@export var look_ahead_distance: float = 24.0
@export var look_ahead_speed: float = 4.0
@export var radar_cooldown: float = 5.0
@export var radar_max_radius: float = 160.0
@export var radar_expand_speed: float = 320.0
@export var max_battery: float = 100.0
@export var passive_drain: float = 0.5
@export var radar_cost: float = 15.0
## Stack turn rate (radians/second). The stack lerps toward the movement
## heading at this rate, so the character turns smoothly instead of
## snapping between four poses; 14 rad/s converges in ~0.3 s.
@export var turn_rate: float = 14.0

## Emitted when a pulse goes out — the investigation hook for Phase 5 enemies.
signal pulse_emitted(origin: Vector2, max_radius: float)

## True while the body is actually moving (after collision resolution).
var is_moving: bool = false
## NEW GAME, lab puzzles: true while a first-person puzzle panel is
## open — movement, E-interact and radar are ignored (the panel owns
## the keyboard). Set by LabPuzzlesMissionLaboratory; ported verbatim
## from scripts/characters/player.gd (lines 89-93, 145, 159-161).
var input_frozen: bool = false
## NEW GAME, lab puzzles: dizziness 0..1. Drives the slow camera sway
## in _update_look_ahead. 0 by default (off); the lab mission leaves
## it at 0 (no dizziness in the lab) but the member must exist for
## the mission's panel flow. Ported from player.gd.
var sway_strength: float = 0.0

## Last cardinal facing direction ("down", "up", "left", "right").
## Idle animations use this, so stopping keeps the direction faced.
var facing_direction: String = "down"

## Pulses emitted so far (test hook).
var pulses_emitted: int = 0

## Current battery charge (0..max_battery).
var battery: float = 100.0

## Inventory: {item_id: count}.
var inventory: Dictionary = {}

const ITEM_DISPLAY := {"energy_cell": "سلول انرژی", "battery": "باتری", "fuse": "فیوز"}

## Nearest interactable in range right now (null when none).
var _current_interactable: Node = null

const INTERACT_RANGE: float = 40.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D

var _bob_phase: float = 0.0
var _sprite_base_y: float = 0.0
var _time: float = 0.0
var _recoil: Vector2 = Vector2.ZERO
var _hit_flash: float = 0.0
var _aim_facing_timer: float = 0.0
const ATLAS: Texture2D = preload(
	"res://assets/sprites/characters/player_astronaut_atlas.png")
const CELL := Vector2(56, 112)
## Position on the previous physics frame, for the real (post-collision)
## velocity. Godot's move_and_slide does NOT zero `velocity` when the
## body slides along a wall (measured 2026-11-12: velocity stayed
## (-200, 0) while the player was pressed against the west wall), so
## is_moving and the walk bob must use actual displacement, not the
## requested velocity — otherwise the walk animation plays while the
## player is stuck against a wall.
var _prev_position: Vector2 = Vector2.ZERO
var _real_velocity: Vector2 = Vector2.ZERO
var _hud: CanvasLayer = null
var _pulse_cooldown_remaining: float = 0.0
var _last_radar_status: String = ""
var _low_battery_warned: bool = false

const RADAR_PULSE_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/radar_pulse_laboratory.tscn")


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_overlay = ArmOverlay.new()
	_overlay.host = self
	_overlay.z_index = 1
	add_child(_overlay)
	_sprite_base_y = sprite.position.y
	_prev_position = global_position
	_build_sprite_frames()
	sprite.play("idle_down")


## --- Multi-direction movement + arm swing + held gun (2026-12-14) ---
## Movement is 8-way (Input.get_vector is already normalized, so
## diagonals are not faster); the sheet has front/back/side rows, so
## facing picks a cardinal sector WITH HYSTERESIS: the current
## facing is kept until the heading leaves its 90-degree sector by
## more than HYSTERESIS_RAD, which kills flicker at the 45-degree
## boundaries. Diagonal travel also leans the sprite a few degrees
## toward the diagonal so 8 directions read distinctly.
## Arms are baked into the sheet and barely move, so a procedural
## overlay arm pair is drawn over them: the free arm swings fore-aft
## opposite the stride while walking and settles at idle; the gun
## arm raises and tracks the aim point, holding a drawn laser gun
## whose muzzle is the exact laser origin (CombatSystem fires from
## gun_muzzle_global() through the aim point). Facing up puts the
## overlay behind the body; every other facing draws it in front.
const HYSTERESIS_RAD := 0.14
const GUN_LENGTH := 17.0
const ARM_REACH := 12.0

## 8-way travel sector ("down", "down_right", ..., "up_left").
var move_sector: String = "down"
var _aim_dir: Vector2 = Vector2.RIGHT
var _aim_override: Vector2 = Vector2.ZERO
var aim_point_current: Vector2 = Vector2.ZERO
var _has_aim_override: bool = false
var _arm_phase: float = 0.0
var _swing_amp: float = 0.0
var _lean: float = 0.0
var _overlay: Node2D = null


class ArmOverlay:
	extends Node2D
	var host: Node2D = null
	func _draw() -> void:
		if host != null:
			host._draw_arms(self)


## Test/screenshot hook: pin the aim point instead of the mouse.
func set_aim_point(p: Vector2) -> void:
	_aim_override = p
	_has_aim_override = true


func clear_aim_point() -> void:
	_has_aim_override = false


func aim_direction() -> Vector2:
	return _aim_dir


## Rotate the held gun exactly onto a fired direction (no facing
## change, so the shoulder socket and muzzle stay put).
func align_gun(dir: Vector2) -> void:
	_aim_dir = dir.normalized()
	if _overlay != null:
		_overlay.queue_redraw()


func arm_swing_phase() -> float:
	return _arm_phase


func _shoulder(side: float) -> Vector2:
	# Shoulder socket per facing (sprite centre (0,-14), scale 0.5,
	# cell 56x112 -> shoulders ~11 px out, 23 px above origin).
	match facing_direction:
		"right":
			return Vector2(3.0 * side, -23.0)
		"left":
			return Vector2(-3.0 * side, -23.0)
	return Vector2(10.0 * side, -23.0)


func _gun_hand_local() -> Vector2:
	var bob := sin(_arm_phase * 2.0) * 1.1 * _swing_amp
	return _shoulder(1.0) + _aim_dir * ARM_REACH + Vector2(0, bob)


func gun_hand_global() -> Vector2:
	return global_position + _gun_hand_local()


## Exact laser origin: tip of the held gun's barrel.
func gun_muzzle_global() -> Vector2:
	return gun_hand_global() + _aim_dir * GUN_LENGTH


func _free_hand_local() -> Vector2:
	var s := sin(_arm_phase) * _swing_amp
	var shoulder := _shoulder(-1.0)
	if facing_direction == "left" or facing_direction == "right":
		# Side view: fore-aft swing along x, hand rises at extremes.
		var fwd := 1.0 if facing_direction == "right" else -1.0
		return shoulder + Vector2(s * 7.5 * fwd, 13.0 - absf(s) * 2.5)
	# Front/back: swing reads as x sway + vertical pump.
	return shoulder + Vector2(s * 4.5, 13.0 + cos(_arm_phase) * 2.2 * _swing_amp)


func _draw_arms(cv: Node2D) -> void:
	var suit := Color(0.20, 0.29, 0.45)
	var suit_dark := Color(0.10, 0.15, 0.27)
	var glove := Color(0.78, 0.62, 0.42)
	# Free (left) arm: two segments with an elbow, swinging.
	var ls := _shoulder(-1.0)
	var lh := _free_hand_local()
	var le := (ls + lh) * 0.5 + Vector2(signf(ls.x) * 2.5, 1.5)
	cv.draw_line(ls, le, suit_dark, 4.6)
	cv.draw_line(ls, le, suit, 3.2)
	cv.draw_line(le, lh, suit_dark, 4.0)
	cv.draw_line(le, lh, suit, 2.7)
	cv.draw_circle(lh, 2.3, glove)
	# Gun (right) arm: raised toward the aim, hand on the grip.
	var rs := _shoulder(1.0)
	var rh := _gun_hand_local()
	var re := (rs + rh) * 0.5 + Vector2(0, 3.0)
	cv.draw_line(rs, re, suit_dark, 4.6)
	cv.draw_line(rs, re, suit, 3.2)
	cv.draw_line(re, rh, suit_dark, 4.0)
	cv.draw_line(re, rh, suit, 2.7)
	_draw_gun(cv, rh, _aim_dir, glove)


func _draw_gun(cv: Node2D, hand: Vector2, dir: Vector2, glove: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	var metal := Color(0.16, 0.19, 0.26)
	var metal_hi := Color(0.34, 0.42, 0.55)
	var cyan := Color(0.25, 0.92, 1.0)
	# Grip under the hand, receiver, barrel to the muzzle tip.
	cv.draw_colored_polygon(PackedVector2Array([
		hand - dir * 1.5 - side * 1.6, hand + dir * 2.5 - side * 1.6,
		hand + dir * 1.0 + side * 4.6, hand - dir * 3.0 + side * 4.6]), metal)
	cv.draw_colored_polygon(PackedVector2Array([
		hand - dir * 4.0 - side * 2.6, hand + dir * 9.0 - side * 2.6,
		hand + dir * 9.0 + side * 2.6, hand - dir * 4.0 + side * 2.6]), metal)
	cv.draw_colored_polygon(PackedVector2Array([
		hand - dir * 4.0 - side * 2.6, hand + dir * 9.0 - side * 2.6,
		hand + dir * 9.0 - side * 1.2, hand - dir * 4.0 - side * 1.2]), metal_hi)
	cv.draw_line(hand + dir * 8.0, hand + dir * GUN_LENGTH, metal, 3.4)
	cv.draw_line(hand + dir * 8.0, hand + dir * GUN_LENGTH, metal_hi, 1.4)
	# Cyan energy cell + muzzle ring, matching the visor palette.
	cv.draw_circle(hand + dir * 4.5, 1.7, cyan)
	cv.draw_circle(hand + dir * (GUN_LENGTH - 1.5), 1.5, cyan)
	# Glove fingers wrapped over the grip: the gun is HELD, not floating.
	cv.draw_circle(hand + side * 1.2, 2.4, glove)
	cv.draw_circle(hand - dir * 1.8 + side * 0.6, 1.8, glove)


## 8-way sector name for a heading vector. Pure, unit-tested.
static func sector8(v: Vector2) -> String:
	if v.length() < 0.001:
		return "down"
	var names := ["right", "down_right", "down", "down_left",
		"left", "up_left", "up", "up_right"]
	var idx := int(round(v.angle() / (PI / 4.0))) % 8
	if idx < 0:
		idx += 8
	return names[idx]


## Cardinal facing with hysteresis: keep `current` while the heading
## stays inside its sector widened by HYSTERESIS_RAD on both sides.
static func facing_with_hysteresis(current: String, v: Vector2) -> String:
	if v.length() < 0.001:
		return current
	var centres := {"right": 0.0, "down": PI / 2.0,
		"left": PI, "up": -PI / 2.0}
	if centres.has(current):
		var diff := absf(angle_difference(v.angle(), centres[current]))
		if diff <= PI / 4.0 + HYSTERESIS_RAD:
			return current
	return _dominant_direction(v)


func _physics_process(delta: float) -> void:
	var input_dir: Vector2 = Vector2.ZERO if input_frozen else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target: Vector2 = compute_target_velocity(input_dir, speed)
	if input_dir != Vector2.ZERO:
		velocity = velocity.move_toward(target, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		if velocity.length() < stop_speed:
			velocity = Vector2.ZERO
	move_and_slide()
	if delta > 0.0:
		_real_velocity = (global_position - _prev_position) / delta
	_prev_position = global_position
	is_moving = _real_velocity.length() > 10.0
	_update_animation(delta)
	if not input_frozen:
		_update_interaction()
		_update_radar(delta)
	_update_battery(delta)
	_update_look_ahead(delta)



## Directional walk animation from the user's own astronaut sheet
## (2026-12-13, sliced 1:1 into player_astronaut_atlas.png: row 0
## front walk 12f, row 1 back walk 12f, row 2 side walk 6+6f).
## Cycle speed scales with real velocity so feet do not slide;
## idle keeps the facing frame with a breathing scale/bob; laser
## recoil kicks the sprite opposite the aim and turns the facing
## toward the aim while firing.
func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add_anim(frames, "walk_down", 0, 0, 12, 14.0)
	_add_anim(frames, "walk_up", 1, 0, 12, 14.0)
	_add_anim(frames, "walk_right", 2, 0, 6, 7.0)
	_add_anim(frames, "walk_left", 2, 6, 6, 7.0)
	_add_anim(frames, "idle_down", 0, 0, 1, 1.0)
	_add_anim(frames, "idle_up", 1, 0, 1, 1.0)
	_add_anim(frames, "idle_right", 2, 0, 1, 1.0)
	_add_anim(frames, "idle_left", 2, 6, 1, 1.0)
	sprite.sprite_frames = frames


func _add_anim(frames: SpriteFrames, name: String, row: int,
		col0: int, count: int, fps: float) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name, fps)
	frames.set_animation_loop(name, count > 1)
	for i in count:
		var tex := AtlasTexture.new()
		tex.atlas = ATLAS
		tex.region = Rect2((col0 + i) * CELL.x, row * CELL.y, CELL.x, CELL.y)
		frames.add_frame(name, tex)


func _update_animation(delta: float) -> void:
	_time += delta
	_aim_facing_timer = maxf(_aim_facing_timer - delta, 0.0)
	_hit_flash = maxf(_hit_flash - delta * 5.0, 0.0)
	_recoil = _recoil.move_toward(Vector2.ZERO, 260.0 * delta)
	if is_moving:
		move_sector = sector8(_real_velocity)
		if _aim_facing_timer <= 0.0:
			facing_direction = facing_with_hysteresis(
				facing_direction, _real_velocity)
	# Arm swing phase advances with ground speed; amplitude eases
	# in while walking and settles to rest at idle.
	if is_moving:
		_arm_phase += _real_velocity.length() * delta * 0.055
	_swing_amp = move_toward(_swing_amp, 1.0 if is_moving else 0.0,
		delta * 5.0)
	# Diagonal lean: tilt toward the diagonal travel direction.
	var target_lean := 0.0
	if is_moving and "_" in move_sector:
		target_lean = signf(_real_velocity.x) * 0.07
	_lean = lerpf(_lean, target_lean, minf(delta * 10.0, 1.0))
	sprite.rotation = _lean
	# Aim tracking: gun arm follows the mouse (or pinned aim point);
	# while frozen (puzzle panel) the gun lowers to the facing side.
	if input_frozen:
		_aim_dir = _aim_dir.slerp(_facing_vector(), minf(delta * 6.0, 1.0)).normalized()
	else:
		var aim_point := _aim_override if _has_aim_override \
			else get_global_mouse_position()
		aim_point_current = aim_point
		var to_aim := aim_point - gun_hand_global()
		if to_aim.length() > 6.0:
			_aim_dir = to_aim.normalized()
	if _overlay != null:
		# Behind the body when facing up/back, in front otherwise.
		_overlay.z_index = -1 if facing_direction == "up" else 1
		_overlay.queue_redraw()
	var anim := ("walk_" if is_moving else "idle_") + facing_direction
	if sprite.animation != anim:
		sprite.play(anim)
	# Side sheet faces right; mirror it for leftward movement.
	sprite.flip_h = facing_direction == "left"
	if is_moving:
		# Match stride rate to ground speed: no foot sliding.
		sprite.speed_scale = clampf(_real_velocity.length() / speed, 0.55, 1.35)
		_bob_phase += _real_velocity.length() * delta * bob_cycles_per_pixel
		sprite.position = Vector2(_recoil.x,
			_sprite_base_y + sin(_bob_phase) * bob_amplitude + _recoil.y)
		sprite.scale = Vector2.ONE * 0.5
	else:
		sprite.speed_scale = 1.0
		var breath := sin(_time * 2.2)
		sprite.position = Vector2(_recoil.x,
			_sprite_base_y + breath * 0.6 + _recoil.y)
		sprite.scale = Vector2(0.5 * (1.0 - breath * 0.008),
			0.5 * (1.0 + breath * 0.014))
	sprite.modulate = Color(1, 1, 1).lerp(Color(2.0, 0.55, 0.45), _hit_flash)


## CombatSystem hook: recoil + face the aim while firing.
func on_laser_fired(dir: Vector2) -> void:
	_recoil = -dir.normalized() * 3.2
	_aim_facing_timer = 0.28
	_aim_dir = dir.normalized()
	facing_direction = facing_with_hysteresis(facing_direction, dir)
	if _overlay != null:
		_overlay.queue_redraw()


## CombatSystem hook: hit flash/flinch.
func on_hit() -> void:
	_hit_flash = 1.0


## Test hook.
func current_animation() -> String:
	return sprite.animation



## The stack sheet's front points down (+y), so the heading for a
## velocity v is atan2(v.y, v.x) - PI/2. Down is turn 0 (the sheet's
## native orientation), right -PI/2, up -PI, left +PI/2. Pure helper,
## unit-tested by scripts/tests/test_runner.gd.
static func _heading_angle(v: Vector2) -> float:
	return atan2(v.y, v.x) - PI / 2.0


## Cardinal facing direction as a unit vector (for the stack's initial turn).
func _facing_vector() -> Vector2:
	match facing_direction:
		"up":
			return Vector2(0, -1)
		"left":
			return Vector2(-1, 0)
		"right":
			return Vector2(1, 0)
	return Vector2(0, 1)


## Dominant axis wins, so diagonals get a consistent cardinal animation.
## Ties (|x| == |y|) prefer the horizontal axis.
static func _dominant_direction(v: Vector2) -> String:
	if absf(v.x) >= absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


func _update_battery(delta: float) -> void:
	# Soft-lock fix (2026-11-24): the passive drain never takes the battery
	# below one radar pulse (radar_cost), and below that reserve the battery
	# slowly trickle-recharges back up to it. Without this, a player who
	# ran the battery down before finding the hidden fuse (which only the
	# radar reveals) could never finish the mission.
	if battery < radar_cost:
		battery = minf(battery + passive_drain * delta, radar_cost)
	else:
		battery = maxf(battery - passive_drain * delta, radar_cost)
	if battery <= 25.0 and not _low_battery_warned:
		_low_battery_warned = true
		var hud := _get_hud()
		if hud != null:
			hud.show_message("باتری کم است!")
	elif battery > 30.0:
		_low_battery_warned = false
	var hud2 := _get_hud()
	if hud2 != null:
		hud2.set_battery(battery, max_battery)


func add_item(item_id: String, amount: int, battery_restore: float) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	get_node("/root/Inventory").add(item_id, amount)
	if battery_restore > 0.0:
		battery = minf(max_battery, battery + battery_restore)
	_update_inventory_hud()


func remove_item(item_id: String, amount: int) -> void:
	var count: int = int(inventory.get(item_id, 0)) - amount
	if count <= 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = count
	get_node("/root/Inventory").remove(item_id, amount)
	_update_inventory_hud()


func _update_inventory_hud() -> void:
	var hud := _get_hud()
	if hud == null:
		return
	if inventory.is_empty():
		hud.set_inventory_text("وسایل: —")
		return
	var parts: Array[String] = []
	for item_id in inventory.keys():
		var label: String = ITEM_DISPLAY.get(item_id, item_id)
		parts.append("%s ×%d" % [label, int(inventory[item_id])])
	hud.set_inventory_text("وسایل: " + ", ".join(parts))


func _update_radar(delta: float) -> void:
	if _pulse_cooldown_remaining > 0.0:
		_pulse_cooldown_remaining = maxf(_pulse_cooldown_remaining - delta, 0.0)
	if Input.is_action_just_pressed("radar_pulse"):
		_emit_radar_pulse()
	var hud := _get_hud()
	if hud != null:
		var status := "رادار [Q] آماده است" if _pulse_cooldown_remaining <= 0.0 else "شارژ رادار… %d ثانیه" % ceili(_pulse_cooldown_remaining)
		if status != _last_radar_status:
			_last_radar_status = status
			hud.set_radar_status(status)


func _emit_radar_pulse() -> void:
	if _pulse_cooldown_remaining > 0.0:
		return
	if battery < radar_cost:
		var hud := _get_hud()
		if hud != null:
			hud.show_message("باتری برای رادار کم است.")
		return
	battery -= radar_cost
	_pulse_cooldown_remaining = radar_cooldown
	var pulse: Node2D = RADAR_PULSE_SCENE.instantiate()
	pulse.max_radius = radar_max_radius
	pulse.expand_speed = radar_expand_speed
	get_parent().add_child(pulse)
	pulse.global_position = global_position
	pulses_emitted += 1
	pulse_emitted.emit(global_position, radar_max_radius)
	_play_sound("pulse")


## Current E-interact target (null when none). Read by the lab
## mission so its S prompt never overwrites the player's E prompt.
## Ported verbatim from scripts/characters/player.gd (line 296).
func current_interactable() -> Node:
	return _current_interactable


func _update_interaction() -> void:
	var nearest: Node = _find_nearest_interactable()
	if nearest != _current_interactable:
		if _current_interactable != null and _current_interactable.has_method("set_highlighted"):
			_current_interactable.set_highlighted(false)
		_current_interactable = nearest
		if nearest != null and nearest.has_method("set_highlighted"):
			nearest.set_highlighted(true)
	var hud := _get_hud()
	if nearest != null:
		if hud != null:
			hud.show_prompt("E — " + str(nearest.get("interact_label")))
		if Input.is_action_just_pressed("interact") and nearest.has_method("interact"):
			nearest.interact()
	elif hud != null:
		hud.hide_prompt()


func _find_nearest_interactable() -> Node:
	var best: Node = null
	var best_dist := INTERACT_RANGE
	for node in get_tree().get_nodes_in_group("interactable"):
		var d := global_position.distance_to((node as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best = node
	return best


func _get_hud() -> CanvasLayer:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	return _hud


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)




func _update_look_ahead(delta: float) -> void:
	var desired := Vector2.ZERO
	if velocity.length() > 20.0:
		desired = velocity.normalized() * look_ahead_distance
	# Dizziness sway (missions 1-2): a slow drift on top of the
	# look-ahead, scaled by sway_strength (0 = off, as before).
	if sway_strength > 0.0:
		var t := Time.get_ticks_msec() / 1000.0
		desired += Vector2(sin(t * 0.9) * 5.0, cos(t * 0.7) * 4.0) * sway_strength
	camera.offset = camera.offset.lerp(desired, look_ahead_speed * delta)


## Pure helper, unit-tested by scripts/tests/test_runner.gd.
static func compute_target_velocity(input_dir: Vector2, p_speed: float) -> Vector2:
	return input_dir * p_speed
