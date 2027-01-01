## Last Signal — player controller, central_corridor copy (2026-11-30).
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

## Last cardinal facing direction ("down", "up", "left", "right").
## Idle animations use this, so stopping keeps the direction faced.
var facing_direction: String = "down"

## 8-way travel sector ("down", "down_right", ..., "up_left"),
## updated while moving; diagonals are full travel directions.
var move_sector: String = "down"

## True while a puzzle panel / destiny board is open: movement,
## interaction and radar input are ignored (mission controllers set
## this — same contract as the armed player copy).
var input_frozen: bool = false

## Dizziness sway strength (missions 1-2 set this; 0 = off).
var sway_strength: float = 0.0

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

@onready var stack: Node2D = $Stack
@onready var camera: Camera2D = $Camera2D

var _bob_phase: float = 0.0
var _sprite_base_y: float = 0.0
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

const RADAR_PULSE_SCENE: PackedScene = preload("res://scenes/levels/rooms/central_corridor/radar_pulse_central_corridor.tscn")


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_sprite_base_y = stack.position.y
	_prev_position = global_position
	stack.turn = _heading_angle(_facing_vector())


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
	_update_stack_turn(delta)
	if not input_frozen:
		_update_interaction()
		_update_radar(delta)
	_update_battery(delta)
	_update_bob(delta)
	_update_look_ahead(delta)


## Stack heading lives here, separate from movement: the turn lerps
## toward the REQUESTED velocity's heading (the player's intent), so the
## character turns smoothly (including diagonals) instead of snapping
## between four poses, and faces the wall it pushes into. is_moving (from
## the real, post-collision velocity) gates the update, so pushing into a
## wall freezes the turn instead of spinning in place. Facing is the
## dominant cardinal direction, remembered when idle, for logic and tests.
func _update_stack_turn(delta: float) -> void:
	if is_moving:
		move_sector = sector8(velocity)
		facing_direction = _dominant_direction(velocity)
		var target := _heading_angle(velocity)
		stack.turn = lerp_angle(stack.turn, target, minf(turn_rate * delta, 1.0))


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


## Nearest interactable in range right now (mission controllers ask).
func current_interactable() -> Node:
	return _current_interactable


func _get_hud() -> CanvasLayer:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	return _hud


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _update_bob(delta: float) -> void:
	if is_moving:
		_bob_phase += _real_velocity.length() * delta * bob_cycles_per_pixel
		stack.position.y = _sprite_base_y + sin(_bob_phase) * bob_amplitude
	else:
		stack.position.y = _sprite_base_y


func _update_look_ahead(delta: float) -> void:
	var desired := Vector2.ZERO
	if velocity.length() > 20.0:
		desired = velocity.normalized() * look_ahead_distance
	# Dizziness sway (missions 1-2), same as the armed player copy.
	if sway_strength > 0.0:
		var t := Time.get_ticks_msec() / 1000.0
		desired += Vector2(sin(t * 0.9) * 5.0, cos(t * 0.7) * 4.0) * sway_strength
	camera.offset = camera.offset.lerp(desired, look_ahead_speed * delta)


## Pure helper, unit-tested by scripts/tests/test_runner.gd.
static func compute_target_velocity(input_dir: Vector2, p_speed: float) -> Vector2:
	return input_dir * p_speed
