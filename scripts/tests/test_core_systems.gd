extends SceneTree
## Last Signal — core systems suite (2026-12-22, additive).
##
## Unit-level coverage of the parts that the existing test_runner.gd
## exercises only through the live level: GameState, Mission,
## CombatBrain, CombatSystem, RadarPulse, LabPuzzles, MedbayPuzzles,
## the generated map/block data and the per-room script clones.
## Exit code 0 = all passed, 1 = any failure.
##
## Run:
##   godot --path . --script res://scripts/tests/test_core_systems.gd

const T := preload("res://scripts/tests/test_lib.gd")
const MISSION_SCRIPT := preload("res://scripts/systems/mission.gd")
const BRAIN_SCRIPT := preload("res://scripts/systems/combat_brain.gd")
const COMBAT_SCRIPT := preload("res://scripts/systems/combat_system.gd")
const RADAR_SCRIPT := preload("res://scripts/systems/radar_pulse.gd")
const SHIP_MAP := preload("res://scripts/levels/ship_map_data.gd")
const LAB_DATA := preload("res://scripts/levels/lab_block_data.gd")
const CLINIC_DATA := preload("res://scripts/levels/medbay_clinic_data.gd")
const HIDDEN_SCRIPT := preload("res://scripts/interaction/hidden_object.gd")

## Clone families measured to be verbatim copies (comment headers aside).
const PARITY_FAMILIES := {
	"radar_pulse": "scripts/systems/radar_pulse.gd",
	"fx_ring": "scripts/effects/fx_ring.gd",
	"sprite_stack": "scripts/characters/sprite_stack.gd",
	"combat_brain": "scripts/systems/combat_brain.gd",
	"robot_debris": "scripts/effects/robot_debris.gd",
	"destiny_board": "scripts/ui/destiny_board.gd",
	"mission": "scripts/systems/mission.gd",
	"lab_block_data": "scripts/levels/lab_block_data.gd",
	"medbay_clinic_data": "scripts/levels/medbay_clinic_data.gd",
}

const ROOMS_ALL: Array[String] = ["central_corridor", "command_center", "communications",
		"engine_room", "laboratory", "medical_wing", "pilot_cabin"]
## Rooms that carry a clone of each family (measured, not guessed).
const PARITY_CLONED_IN := {
	"radar_pulse": ROOMS_ALL,
	"fx_ring": ROOMS_ALL,
	"sprite_stack": ROOMS_ALL,
	"combat_brain": ["laboratory", "medical_wing"],
	"robot_debris": ["laboratory", "medical_wing"],
	"destiny_board": ["laboratory", "medical_wing"],
	"mission": ["central_corridor", "command_center", "communications",
		"engine_room", "pilot_cabin"],
	"lab_block_data": ["laboratory"],
	"medbay_clinic_data": ["medical_wing"],
}

## Part rectangles are quoted in ORIGINAL map coordinates, so they are
## checked against the source grid (rows x columns), not the new block.
const LAB_SOURCE_GRID := Rect2i(0, 0, 49, 52)
const CLINIC_SOURCE_GRID := Rect2i(0, 0, 53, 41)

var t


func _initialize() -> void:
	t = T.new()
	await run()
	var code: int = t.report("core systems")
	quit(code)


func run() -> void:
	await process_frame
	_suite_game_state()
	_suite_mission()
	_suite_combat_brain()
	_suite_combat_system()
	await _suite_radar_pulse()
	_suite_lab_puzzles()
	_suite_medbay_puzzles()
	_suite_ship_map_data()
	_suite_lab_block_data()
	_suite_medbay_clinic_data()
	_suite_clone_parity()


## --- GameState (autoload) -----------------------------------------
func _suite_game_state() -> void:
	t.begin("game state")
	var gs: Node = root.get_node("GameState")
	t.exists(gs, "GameState accessible")
	gs.reset_all()
	t.eq(int(gs.solved[1]), 0, "puzzle 1 unsolved after reset")
	t.eq(int(gs.solved[2]), 0, "puzzle 2 unsolved after reset")
	t.eq(int(gs.solved[3]), 0, "puzzle 3 unsolved after reset")
	t.eq(gs.solved.size(), 3, "exactly three puzzle slots")
	t.falsy(gs.has_keycard, "reset clears the keycard")
	var emitted: Array[int] = []
	var cb := func(id: int) -> void: emitted.append(id)
	gs.puzzle_solved.connect(cb)
	gs.solve(1)
	t.eq(int(gs.solved[1]), 1, "solve marks the puzzle solved")
	t.eq(emitted.size(), 1, "solve emits puzzle_solved once")
	t.eq(emitted[0], 1, "signal carries the puzzle id")
	gs.solve(1)
	t.eq(emitted.size(), 2, "re-solving still notifies listeners")
	t.eq(int(gs.solved[1]), 1, "re-solving keeps it solved")
	gs.solve(3)
	t.eq(int(gs.solved[3]), 1, "puzzle ids are independent")
	t.eq(int(gs.solved[2]), 0, "untouched puzzle stays unsolved")
	gs.reset_all()
	t.eq(int(gs.solved[1]) + int(gs.solved[3]), 0, "reset clears solved puzzles")
	gs.puzzle_solved.disconnect(cb)
	# The light order the anomaly emitted is the puzzle spec, twice encoded.
	t.eq(gs.light_order, LabPuzzles.LIGHT_ORDER, "GameState.light_order mirrors LabPuzzles")
	t.eq(gs.light_order.size(), 3, "light order has three colours")
	gs.solve(2)
	t.eq(gs.light_order, ["V", "G", "R"], "light order is not mutated by progress")


## --- Mission ------------------------------------------------------
func _suite_mission() -> void:
	t.begin("mission")
	var m: Node = MISSION_SCRIPT.new()
	t.eq(m.current_stage(), 0, "a fresh mission starts at the puzzle stage")
	t.truthy(m.current_text().contains("برق"), "stage 0 text asks for power")
	t.truthy(m.current_text().contains("0/3"), "stage 0 text counts 0/3 puzzles")
	t.eq(MISSION_SCRIPT.TOTAL_PUZZLES, 3, "three puzzles")
	t.eq(MISSION_SCRIPT.TOTAL_TOWERS, 3, "three towers")
	# Order independence: towers count whenever they are activated.
	for i in 3:
		m.on_tower_activated()
	t.eq(m.towers_active, 3, "early tower activations are counted")
	t.eq(m.current_stage(), 0, "early towers do not skip the puzzle stage")
	for i in 3:
		m.on_puzzle_solved()
	t.eq(m.puzzles_solved, 3, "three puzzles counted")
	t.eq(m.current_stage(), 1, "puzzles complete -> tower stage")
	t.truthy(m.current_text().contains("دکل"), "stage 1 text asks for the towers")
	# Recovery path: the next tower event advances past the towers stage.
	m.on_tower_activated()
	t.eq(m.current_stage(), 2, "a tower event after 3 puzzles advances to transmit")
	t.truthy(m.current_text().contains("ارسال"), "stage 2 text asks for the transmission")
	t.truthy(m.try_transmit(), "transmit succeeds once towers are on")
	t.eq(m.current_stage(), 3, "transmit ends the mission")
	t.truthy(m.is_complete, "mission marked complete")
	t.truthy(m.current_text().contains("کامل"), "final text reports completion")
	t.falsy(m.try_transmit(), "transmitting twice is refused")
	# Guard rails: no transmit before the towers are up.
	var m2: Node = MISSION_SCRIPT.new()
	t.falsy(m2.try_transmit(), "transmit refused at stage 0")
	for i in 4:
		m2.on_puzzle_solved()
	t.eq(m2.puzzles_solved, 4, "extra puzzle solves are still counted")
	t.eq(m2.current_stage(), 1, "extra puzzles do not skip the tower stage")
	t.falsy(m2.try_transmit(), "transmit refused at stage 1")
	t.eq(m2.current_text().contains("0/3"), true, "stage 1 counts towers at 0/3")
	# Signals.
	var objectives: Array[String] = []
	var m3: Node = MISSION_SCRIPT.new()
	m3.objective_completed.connect(func(id: String) -> void: objectives.append(id))
	var completions := [0]
	m3.mission_completed.connect(func() -> void: completions[0] += 1)
	for i in 3:
		m3.on_puzzle_solved()
	for i in 3:
		m3.on_tower_activated()
	t.eq(objectives.size(), 2, "one objective completion per stage")
	t.eq(objectives[0], "puzzles", "first objective is puzzles")
	t.eq(objectives[1], "towers", "second objective is towers")
	t.truthy(m3.try_transmit(), "third mission can transmit")
	t.eq(int(completions[0]), 1, "mission_completed emitted once")
	t.falsy(m3.try_transmit(), "second transmit emits nothing")
	t.eq(int(completions[0]), 1, "still exactly one completion signal")
	m.free()
	m2.free()
	m3.free()


## --- CombatBrain (shared adaptive statistics) ---------------------
func _suite_combat_brain() -> void:
	t.begin("combat brain")
	var b: RefCounted = BRAIN_SCRIPT.new()
	t.eq(b.shots_observed, 0, "fresh brain saw nothing")
	t.eq(b.adaptation_level(), 0.0, "fresh adaptation is 0")
	t.eq(b.accuracy(), 0.0, "accuracy without shots is 0")
	t.falsy(b.cadence_predictable(), "nothing to predict yet")
	t.eq(b.predicted_next_shot(), -1.0, "no predicted shot without cadence")
	t.near(b.reaction_delay(), 0.391, 0.002, "fresh reaction delay is slow")
	t.near(b.dodge_chance(), 0.25, 0.001, "fresh dodge chance is low")
	t.near(b.dodge_cooldown(), 1.6, 0.001, "fresh dodge cooldown is slow")
	t.eq(b.counter_range(), 210.0, "un-adapted robots hold their default range")
	t.falsy(b.player_leads_targets(), "nothing learned about leading yet")
	t.eq(BRAIN_SCRIPT.EMA, 0.18, "learning rate constant")
	var brain = b
	# A rhythmic player: same interval, straight aim, standing still.
	var target := Vector2(300, 100)
	for i in 6:
		brain.observe_shot(float(i) * 0.5, target, target, Vector2.ZERO, Vector2.ZERO,
			Vector2.ZERO, false)
	t.eq(brain.shots_observed, 6, "observations counted")
	t.near(brain.cadence_mean, 0.5, 0.001, "cadence learned")
	t.eq(brain.hits_observed, 0, "misses not counted as hits")
	t.near(brain.accuracy(), 0.0, 0.001, "all misses -> 0 accuracy")
	t.truthy(brain.cadence_predictable(), "six regular shots are already predictable")
	# The same brain keeps counting: two more shots land inside the window.
	brain.observe_shot(2.9, target, target, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false)
	brain.observe_shot(3.4, target, target, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false)
	t.near(brain.cadence_mean, 0.5, 0.02, "a healthy extra shot keeps the cadence near 0.5 s")
	t.truthy(brain.cadence_predictable(), "a mildly jittered cadence is still predictable")
	var regular: RefCounted = BRAIN_SCRIPT.new()
	for i in 7:
		regular.observe_shot(float(i) * 0.5, target, target, Vector2.ZERO, Vector2.ZERO,
			Vector2.ZERO, false)
	t.truthy(regular.cadence_predictable(), "seven regular shots become predictable")
	t.near(regular.cadence_mean, 0.5, 0.001, "seven regular shots learn a 0.5 s cadence")
	var few: RefCounted = BRAIN_SCRIPT.new()
	for i in 5:
		few.observe_shot(float(i) * 0.5, target, target, Vector2.ZERO, Vector2.ZERO,
			Vector2.ZERO, false)
	t.falsy(few.cadence_predictable(), "five shots are below the six-shot prediction floor")
	t.near(regular.predicted_next_shot(), 3.5, 0.001, "next shot predicted one cadence ahead")
	t.near(brain.adaptation_level(), 0.32, 0.001, "adaptation grows 1/25 per shot")
	# A wild player: alternating long/short intervals stays unpredictable.
	var wild: RefCounted = BRAIN_SCRIPT.new()
	var gap := 0.1
	for i in 8:
		wild.observe_shot(float(i) * 0.55, Vector2(400, 400), Vector2(100, 100),
			Vector2(50, 0), Vector2(0, 200), Vector2(0, 0), false)
		gap = 1.0 if gap < 0.2 else 0.1
		wild.observe_shot(wild.last_shot_time + gap, Vector2(400, 400), Vector2(100, 100),
			Vector2(50, 0), Vector2(0, 200), Vector2(0, 0), false)
	t.falsy(wild.cadence_predictable(), "irregular cadence stays unpredictable")
	# A rhythm that changes every single shot stays unpredictable too.
	var irregular: RefCounted = BRAIN_SCRIPT.new()
	var clock := 0.0
	for i in 7:
		irregular.observe_shot(clock, target, target, Vector2.ZERO, Vector2.ZERO,
			Vector2.ZERO, false)
		clock += 0.3 if i % 2 == 0 else 0.5
	t.eq(irregular.shots_observed, 7, "irregular shots observed")
	t.falsy(irregular.cadence_predictable(), "an alternating 0.3/0.5 rhythm is unpredictable")
	t.gt(irregular.cadence_mean, 0.3, "the mean still tracks the middle of the rhythm")
	# Out-of-order shots teach nothing.
	var stale: RefCounted = BRAIN_SCRIPT.new()
	stale.observe_shot(5.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false)
	stale.observe_shot(1.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false)
	t.eq(stale.cadence_mean, 0.0, "backwards time does not create a cadence")
	t.eq(stale.shots_observed, 2, "backwards shots are still observed")
	# Hit rate and adaptation clamps.
	var sharp: RefCounted = BRAIN_SCRIPT.new()
	for i in 40:
		sharp.observe_shot(float(i) * 0.3, Vector2(200, 0), Vector2(200, 0), Vector2.ZERO,
			Vector2.ZERO, Vector2.ZERO, true)
	t.eq(sharp.adaptation_level(), 1.0, "adaptation clamps at 1")
	t.near(sharp.accuracy(), 1.0, 0.001, "all hits -> 1.0 accuracy")
	t.near(sharp.reaction_delay(), 0.048, 0.002, "adapted + accurate robot reacts fast")
	t.eq(sharp.dodge_chance(), 1.0, "adapted robot always dodges")
	t.near(sharp.dodge_cooldown(), 0.45, 0.001, "adapted dodge cooldown is short")
	t.gt(brain.reaction_delay(), sharp.reaction_delay(), "adaptation speeds up reactions")
	# Counter range follows the player's preferred range.
	var sniper: RefCounted = BRAIN_SCRIPT.new()
	for i in 30:
		sniper.observe_shot(float(i) * 0.4, Vector2(900, 0), Vector2(900, 0), Vector2.ZERO,
			Vector2.ZERO, Vector2.ZERO, false)
	t.gt(sniper.preferred_range, 600.0, "sniper's preferred range learned")
	t.eq(sniper.counter_range(), 125.0, "robot rushes a sniper (floor 125)")
	sniper.preferred_range = 600.0
	t.eq(sniper.counter_range(), 125.0, "very long range clamps at 125")
	sniper.preferred_range = 60.0
	t.eq(sniper.counter_range(), 255.0, "close-range player clamps at 255")
	sniper.preferred_range = 400.0
	t.near(sniper.counter_range(), 160.0, 0.001, "400 px preference -> 160 px counter range")
	# Aim lead and strafe bias.
	sniper.lead_factor = 0.2
	t.truthy(sniper.player_leads_targets(), "adapted robot spots a leading player")
	sniper.lead_factor = 0.02
	t.falsy(sniper.player_leads_targets(), "tiny lead is not 'leading'")
	sniper.lead_factor = 0.5
	var fresh: RefCounted = BRAIN_SCRIPT.new()
	fresh.lead_factor = 0.5
	t.falsy(fresh.player_leads_targets(), "un-adapted robot cannot use the lead yet")
	var leaded: RefCounted = BRAIN_SCRIPT.new()
	for i in 12:
		leaded.observe_shot(float(i) * 0.5, Vector2(600, 0), Vector2(500, 0),
			Vector2(200, 0), Vector2(0, 0), Vector2(0, 0), false)
	t.gt(leaded.lead_factor, 0.0, "leading the target is learned as a positive factor")
	t.lte(leaded.lead_factor, 1.0, "lead factor clamps at 1.0")
	var trailing: RefCounted = BRAIN_SCRIPT.new()
	for i in 12:
		trailing.observe_shot(float(i) * 0.5, Vector2(300, 0), Vector2(500, 0),
			Vector2(200, 0), Vector2(0, 0), Vector2(0, 0), false)
	t.gte(trailing.lead_factor, -0.5, "trailing aim clamps at -0.5")
	# Strafe bias: the sign is the orbit direction the player prefers.
	var orbiting: RefCounted = BRAIN_SCRIPT.new()
	for i in 12:
		orbiting.observe_shot(float(i) * 0.5, Vector2(300, 0), Vector2(300, 300),
			Vector2.ZERO, Vector2(300, 0), Vector2(200, 0), false)
	t.truthy(orbiting.strafe_bias < 0.0, "strafing right of the target is a negative bias")
	t.near(orbiting.strafe_bias, -0.91, 0.03, "the bias saturates towards -1")
	var orbit_other: RefCounted = BRAIN_SCRIPT.new()
	for i in 12:
		orbit_other.observe_shot(float(i) * 0.5, Vector2(300, 0), Vector2(300, 300),
			Vector2.ZERO, Vector2(300, 0), Vector2(-200, 0), false)
	t.truthy(orbit_other.strafe_bias > 0.0, "strafing the other way is learned with the other sign")
	for i in 25:
		orbiting.observe_shot(6.0 + float(i) * 0.5, Vector2(300, 0), Vector2(300, 300),
			Vector2.ZERO, Vector2(300, 0), Vector2(-200, 0), false)
	t.truthy(orbiting.strafe_bias > 0.0, "reversing the strafe flips the bias sign")
	t.lte(orbiting.strafe_bias, 1.0, "strafe bias stays within -1..1")


## --- CombatSystem (laser/heat/damage rules) -----------------------
func _suite_combat_system() -> void:
	t.begin("combat system")
	t.eq(COMBAT_SCRIPT.BOLT_SPEED, 950.0, "player bolt speed")
	t.eq(COMBAT_SCRIPT.ENEMY_BOLT_SPEED, 430.0, "enemy bolt speed (player can outrun it)")
	t.eq(COMBAT_SCRIPT.FIRE_INTERVAL, 0.22, "fire interval")
	t.eq(COMBAT_SCRIPT.BOLT_DAMAGE, 20.0, "a bolt deals 20 damage")
	t.eq(COMBAT_SCRIPT.ENEMY_DAMAGE, 12.0, "an enemy bolt deals 12 damage")
	t.eq(COMBAT_SCRIPT.HEAT_PER_SHOT, 16.0, "heat per shot")
	t.truthy(COMBAT_SCRIPT.HEAT_PER_SHOT * 6.0 <= 100.0, "six shots stay under 100 heat")
	t.truthy(COMBAT_SCRIPT.HEAT_PER_SHOT * 7.0 > 100.0, "the seventh shot overheats")
	var cs: Node2D = COMBAT_SCRIPT.new()
	root.add_child(cs)
	cs.setup(null, Vector2(100, 100))
	t.eq(cs.player_health, 100.0, "player starts at full health")
	t.eq(cs.max_player_health, 100.0, "max health is 100")
	t.eq(cs.heat, 0.0, "no heat at rest")
	t.falsy(cs.overheated, "not overheated at rest")
	t.eq(cs.kills, 0, "no kills yet")
	t.eq(cs.shots_fired, 0, "no shots yet")
	t.eq(cs.now(), 0.0, "clock starts at zero")
	t.exists(cs.brain, "owns a shared brain")
	t.eq(cs.brain.shots_observed, 0, "brain starts clean")
	t.exists(cs._health_fill, "health bar built by setup")
	t.exists(cs._status_label, "status label built by setup")
	t.truthy(cs._status_label.text.length() > 0, "status label has Persian copy")
	# Firing is refused without a shooter, when hot, and during cooldown.
	t.falsy(cs.fire_at(Vector2(200, 200)), "no player -> no shot")
	t.eq(cs.shots_fired, 0, "refused shot is not counted")
	cs.overheated = true
	t.falsy(cs.fire_at(Vector2(200, 200)), "overheated -> no shot")
	cs.overheated = false
	cs._fire_timer = 0.5
	t.falsy(cs.fire_at(Vector2(200, 200)), "fire interval respected")
	cs._fire_timer = 0.0
	cs._respawn_timer = 1.0
	t.falsy(cs.fire_at(Vector2(200, 200)), "dead player cannot shoot")
	cs._respawn_timer = 0.0
	# Damage rules.
	cs.damage_player(40.0)
	t.eq(cs.player_health, 60.0, "damage subtracts")
	cs.damage_player(120.0)
	t.eq(cs.player_health, 0.0, "health floors at zero")
	cs.damage_player(30.0)
	t.eq(cs.player_health, 0.0, "already dead -> still zero")
	cs.damage_player(-10.0)
	t.eq(cs.player_health, 10.0, "negative damage heals")
	# Kill bookkeeping + energy-cell drop.
	var robot := Node2D.new()
	robot.global_position = Vector2(500, 300)
	cs.on_robot_killed(robot)
	t.eq(cs.kills, 1, "kill counted")
	t.eq(cs._drops.size(), 1, "energy cell dropped")
	t.truthy(cs._status_label.text.contains("نابود") or cs._status_label.text.contains("انرژی"),
		"kill message shown")
	robot.free()
	# Spawning a robot wires it to the shared brain.
	var spawned: CharacterBody2D = cs.spawn_robot(Vector2(300, 250))
	t.exists(spawned, "spawn_robot returns a robot")
	t.eq(spawned.brain, cs.brain, "spawned robot shares the one brain")
	t.eq(spawned.combat, cs, "spawned robot reports back to combat")
	t.truthy(spawned.health > 0.0, "spawned robot is alive")
	await physics_frame
	t.truthy(root.get_tree().get_nodes_in_group("enemies").has(spawned), "spawned robot joins group enemies")
	spawned.queue_free()
	await process_frame
	cs.queue_free()
	await process_frame


## --- RadarPulse (radius, LOS, one stun per pulse) -----------------
func _suite_radar_pulse() -> void:
	t.begin("radar pulse")
	var pulse := RADAR_SCRIPT.new()
	t.eq(pulse.max_radius, 160.0, "default radar radius")
	t.eq(pulse.expand_speed, 320.0, "default expansion speed")
	t.eq(pulse.current_radius, 0.0, "starts at the origin")
	t.eq(pulse._stunned.size(), 0, "nothing stunned yet")
	t.gt(pulse.max_radius, 0.0, "default radius is usable")
	pulse.free()

	# Expansion and the ceiling, stepped with a known delta so the numbers
	# do not depend on the harness frame rate.
	var world := Node2D.new()
	root.add_child(world)
	var probe := RADAR_SCRIPT.new()
	probe.max_radius = 100.0
	probe.expand_speed = 50.0
	probe.set_process(false)
	world.add_child(probe)
	await process_frame
	# Step it by hand: no frame passes between the calls, so the delta of
	# every step is exactly expand_speed * delta.
	var before := probe.current_radius
	probe._process(0.5)
	t.near(probe.current_radius - before, 25.0, 0.001, "the front advances by expand_speed * delta")
	before = probe.current_radius
	probe._process(0.5)
	t.near(probe.current_radius - before, 25.0, 0.001, "the front keeps advancing")
	before = probe.current_radius
	probe._process(0.5)
	t.near(probe.current_radius - before, 25.0, 0.001, "the front still advances below the ceiling")
	probe._process(1000.0)
	t.eq(probe.current_radius, 100.0, "a huge delta clamps at max_radius")
	t.truthy(probe.is_queued_for_deletion(), "the pulse deletes itself once it reaches max_radius")
	await process_frame

	# Line of sight: a wall blocks the reveal, empty space does not, and
	# an enemy is stunned exactly once per pulse.
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	var wall_shape := CollisionShape2D.new()
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(12.0, 240.0)
	wall_shape.shape = wall_rect
	wall_shape.position = Vector2(40, 0)
	wall.add_child(wall_shape)
	world.add_child(wall)
	var blocked := _make_hidden(Vector2(70, 0))
	var visible_target := _make_hidden(Vector2(0, 70))
	world.add_child(blocked)
	world.add_child(visible_target)
	var enemy := _make_stun_enemy(Vector2(0, 50))
	var far_enemy := _make_stun_enemy(Vector2(400, 400))
	world.add_child(enemy)
	world.add_child(far_enemy)
	await physics_frame
	await physics_frame
	var los_pulse := RADAR_SCRIPT.new()
	los_pulse.max_radius = 120.0
	los_pulse.expand_speed = 240.0
	los_pulse.set_process(false)
	world.add_child(los_pulse)
	for i in 60:
		if los_pulse.is_queued_for_deletion():
			break
		los_pulse._process(1.0 / 60.0)
	t.truthy(los_pulse.current_radius >= 120.0, "the pulse swept past max_radius in under a second")
	t.truthy(visible_target.is_revealed, "hidden object in the open is revealed")
	t.falsy(blocked.is_revealed, "wall blocks the reveal (occlusion)")
	t.eq(enemy.stun_count, 1, "in-range enemy stunned exactly once")
	t.eq(far_enemy.stun_count, 0, "out-of-range enemy is not stunned")
	t.truthy(enemy.is_in_group("enemies"), "the stub enemy joined the enemies group")
	world.queue_free()
	await process_frame

func _make_hidden(at: Vector2) -> Node2D:
	var obj: Node2D = HIDDEN_SCRIPT.new()
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	obj.add_child(spr)
	# The level scene puts hidden caches in the "hidden" group; the
	# script itself only leaves "interactable" until it is revealed.
	obj.add_to_group("hidden")
	obj.global_position = at
	return obj


func _make_stun_enemy(at: Vector2) -> CharacterBody2D:
	var script := GDScript.new()
	script.source_code = "extends CharacterBody2D\nvar stun_count := 0\nfunc stun() -> void:\n\tstun_count += 1\n"
	script.reload()
	var body := CharacterBody2D.new()
	body.set_script(script)
	body.add_to_group("enemies")
	body.global_position = at
	return body


## --- LabPuzzles (puzzle 1 beam, chips, rhythm, locks) --------------
func _suite_lab_puzzles() -> void:
	t.begin("lab puzzles")
	t.eq(LabPuzzles.LIGHT_ORDER, ["V", "G", "R"], "light order V-G-R")
	t.eq(LabPuzzles.SIZE, Vector2i(6, 4), "beam grid is 6x4")
	t.eq(LabPuzzles.SENSOR, Vector2i(4, 0), "sensor sits on the top row")
	t.eq(LabPuzzles.MIRROR_CELLS.size(), 3, "three mirrors")
	t.eq(LabPuzzles.MIRROR_NAMES.size(), 3, "three mirror names")
	t.eq(LabPuzzles.TARGET.size(), 6, "puzzle 2 rhythm has six beats")
	t.eq(LabPuzzles.BEATS.size(), 6, "beat durations given for six taps")
	t.eq(LabPuzzles.AI_LINES.size(), 7, "seven AI event lines")
	t.eq(LabPuzzles.CHIP_LOGS.size(), 4, "three real chips + the fake one")
	t.truthy(LabPuzzles.SENSOR_TEXT.length() > 0, "sensor waiting text present")
	t.truthy(LabPuzzles.VAULT_TEXT.length() > 0, "vault text present")
	t.eq(LabPuzzles.PRESS_S_MAX, 0.25, "short press boundary")
	t.eq(LabPuzzles.PRESS_M_MAX, 0.6, "medium press boundary")
	# The initial arrangement must NOT already be the solution.
	var mirrors := LabPuzzles.MIRRORS_INITIAL.duplicate()
	t.falsy(LabPuzzles.is_solved(mirrors), "initial mirror state is unsolved")
	t.falsy(LabPuzzles.is_near_miss(mirrors), "initial state is not a near miss")
	t.eq(LabPuzzles.trace(mirrors).size(), 0, "the shipped starting mirrors lose the beam immediately")
	# Enumerate all eight states: exactly one solution, exactly one near miss.
	var solved_states := 0
	var near_states := 0
	var seen_orders: Array = []
	for a in ["/", "\\"]:
		for b in ["/", "\\"]:
			for c in ["/", "\\"]:
				var state := {Vector2i(2, 1): a, Vector2i(2, 3): b, Vector2i(4, 3): c}
				var seen: Array[String] = LabPuzzles.trace(state)
				seen_orders.append(str(seen))
				if LabPuzzles.is_solved(state):
					solved_states += 1
					t.eq(state, LabPuzzles.MIRRORS_SOLVED, "the solved state is MIRRORS_SOLVED")
				if LabPuzzles.is_near_miss(state):
					near_states += 1
	t.eq(solved_states, 1, "exactly one of eight mirror states solves puzzle 1")
	t.eq(near_states, 1, "exactly one state is a near miss")
	t.eq(seen_orders.count("[\"V\", \"G\", \"R\"]"), 1, "only the solution passes V-G-R")
	t.truthy(seen_orders.count("[]") > 0, "some states lose the beam entirely")
	t.truthy(LabPuzzles.is_solved(LabPuzzles.MIRRORS_SOLVED), "MIRRORS_SOLVED is solved")
	t.truthy(LabPuzzles.is_near_miss({Vector2i(2, 1): "\\", Vector2i(2, 3): "\\", Vector2i(4, 3): "\\"}),
		"one wrong mirror (C) is the near miss the AI event fires on")
	# Toggling every mirror once turns the initial state into the solution.
	var toggling := LabPuzzles.MIRRORS_INITIAL.duplicate()
	for cell in LabPuzzles.MIRROR_CELLS:
		LabPuzzles.toggle_mirror(toggling, cell)
	t.truthy(LabPuzzles.is_solved(toggling), "toggling A, B, C once solves puzzle 1")
	t.eq(toggling, LabPuzzles.MIRRORS_SOLVED, "toggled state equals the solution")
	LabPuzzles.toggle_mirror(toggling, Vector2i(2, 1))
	t.falsy(LabPuzzles.is_solved(toggling), "toggling one mirror back breaks the solution")
	LabPuzzles.toggle_mirror(toggling, Vector2i(2, 1))
	t.truthy(LabPuzzles.is_solved(toggling), "toggling twice returns to the solution")
	LabPuzzles.toggle_mirror(toggling, Vector2i(9, 9))
	t.truthy(LabPuzzles.is_solved(toggling), "toggling an empty cell is a no-op")
	# trace_path: same walk as trace, but as cells.
	var path: Array[Vector2i] = LabPuzzles.trace_path(LabPuzzles.MIRRORS_SOLVED)
	t.eq(path[0], Vector2i(0, 1), "beam path starts at the emitter")
	t.eq(path[path.size() - 1], LabPuzzles.SENSOR, "solved beam path ends at the sensor")
	t.gt(path.size(), LabPuzzles.trace(LabPuzzles.MIRRORS_SOLVED).size(),
		"path includes the traversed cells, not just the filters")
	var dead_path: Array[Vector2i] = LabPuzzles.trace_path(LabPuzzles.MIRRORS_INITIAL)
	t.truthy(dead_path.size() > 1, "a dying beam still reports how far it got")
	# Chip puzzle.
	var slots: Array = []
	t.eq(LabPuzzles.chip_try(slots, "X").reason, "glitch", "the gray chip is rejected")
	t.eq(slots.size(), 0, "rejected chip is not placed")
	t.eq(LabPuzzles.chip_try(slots, "V").reason, "ok", "first real chip accepted")
	t.eq(LabPuzzles.chip_try(slots, "G").reason, "ok", "second real chip accepted")
	t.eq(slots.size(), 2, "two chips placed")
	var third := LabPuzzles.chip_try(slots, "R")
	t.truthy(third.solved, "V-G-R completes the tracker")
	t.eq(third.reason, "solved", "third chip reports solved")
	t.eq(slots, ["V", "G", "R"], "chip order retained")
	var wrong_slots: Array = []
	LabPuzzles.chip_try(wrong_slots, "G")
	LabPuzzles.chip_try(wrong_slots, "V")
	var wrong := LabPuzzles.chip_try(wrong_slots, "R")
	t.eq(wrong.reason, "wrong", "a wrong order is refused")
	t.falsy(wrong.solved, "wrong order does not solve")
	t.eq(wrong_slots.size(), 0, "wrong order clears the slots")
	var full_slots: Array = ["V", "G", "R"]
	t.eq(LabPuzzles.chip_try(full_slots, "V").reason, "full", "a full tracker refuses more chips")
	t.falsy(LabPuzzles.chip_try(full_slots, "V").ok, "refused chip is not ok")
	# Press boundaries: the longer class owns the boundary value.
	t.eq(LabPuzzles.classify_press(0.0), "S", "instant tap is S")
	t.eq(LabPuzzles.classify_press(0.249), "S", "just below the S boundary is S")
	t.eq(LabPuzzles.classify_press(0.25), "M", "the S boundary value is M")
	t.eq(LabPuzzles.classify_press(0.599), "M", "just below the M boundary is M")
	t.eq(LabPuzzles.classify_press(0.6), "L", "the M boundary value is L")
	t.eq(LabPuzzles.classify_press(5.0), "L", "a hold is L")
	t.eq(LabPuzzles.classify_press(-1.0), "S", "a negative press is treated as S")
	t.falsy(LabPuzzles.rhythm_matches(["S", "S", "L"]), "a short pattern is not the rhythm")
	t.truthy(LabPuzzles.rhythm_matches(LabPuzzles.TARGET), "the target rhythm matches")
	t.falsy(LabPuzzles.rhythm_matches([]), "an empty tap list does not match")
	# The two spec constants must agree: BEATS classified == TARGET.
	var classified: Array[String] = []
	for beat in LabPuzzles.BEATS:
		classified.append(LabPuzzles.classify_press(float(beat)))
	t.eq(classified, LabPuzzles.TARGET, "BEATS classify into exactly TARGET")
	# Chain locks.
	t.eq(LabPuzzles.lock_message(1, {1: false, 2: false, 3: false}), "", "puzzle 1 is never locked")
	t.truthy(LabPuzzles.lock_message(2, {1: false, 2: false, 3: false}).contains("قفل"),
		"the tracker is locked until the light signal is restored")
	t.eq(LabPuzzles.lock_message(2, {1: true, 2: false, 3: false}), "", "tracker unlocks after puzzle 1")
	t.truthy(LabPuzzles.lock_message(3, {1: true, 2: false, 3: false}).contains("قفل"),
		"the touchpad is locked until the rhythm is complete")
	t.eq(LabPuzzles.lock_message(3, {1: true, 2: true, 3: false}), "", "touchpad unlocks after puzzle 2")
	t.eq(LabPuzzles.lock_message(2, {1: true, 2: true, 3: true}), "", "no lock once everything is solved")
	# Colour mapping.
	t.neq(LabPuzzles.colour_of("V"), LabPuzzles.colour_of("?"), "V has its own colour")
	t.truthy(LabPuzzles.colour_of("X") != LabPuzzles.colour_of("V"), "the fake chip has a distinct colour")
	t.eq(LabPuzzles.colour_name("V"), "بنفش", "V is violet")
	t.eq(LabPuzzles.colour_name("G"), "سبز", "G is green")
	t.eq(LabPuzzles.colour_name("R"), "قرمز", "R is red")
	t.eq(LabPuzzles.colour_name("X"), "خاکستری", "the fake chip is gray")
	t.eq(LabPuzzles.colour_name("?"), "—", "unknown letter has no name")
	t.eq(LabPuzzles.colour_of("?"), LabPuzzles.PALETTE["cold_white"],
		"unknown letter falls back to the cold-white palette colour")
	for letter in LabPuzzles.CHIP_LOGS.keys():
		t.truthy(LabPuzzles.CHIP_LOGS[letter].has("title"), "chip log %s has a title" % letter)
		t.truthy(LabPuzzles.CHIP_LOGS[letter].has("beats"), "chip log %s shows its beats" % letter)
	t.truthy(str(LabPuzzles.CHIP_LOGS["X"].text).contains("عادی"), "the fake log claims everything is normal")


## --- MedbayPuzzles (mission 1 mix, mission 2 valves) --------------
func _suite_medbay_puzzles() -> void:
	t.begin("medbay puzzles")
	t.eq(MedbayPuzzles.COMPOUNDS.size(), 3, "three compounds in the prescription")
	t.eq(MedbayPuzzles.COMPOUNDS[0].id, "analgesic", "first compound is the analgesic")
	t.eq(MedbayPuzzles.COMPOUNDS[1].id, "antiinflam", "second compound is the anti-inflammatory")
	t.eq(MedbayPuzzles.COMPOUNDS[2].id, "neurostab", "third compound is the neuro stabiliser")
	t.eq(MedbayPuzzles.DOSE_MIN, 0, "dose dial floor")
	t.eq(MedbayPuzzles.DOSE_MAX, 500, "dose dial ceiling")
	t.eq(MedbayPuzzles.DOSE_STEP, 50, "dose dial step")
	t.eq((MedbayPuzzles.DOSE_MAX - MedbayPuzzles.DOSE_MIN) / MedbayPuzzles.DOSE_STEP, 10, "eleven dial positions")
	t.eq(MedbayPuzzles.CLUES.size(), 3, "three in-room clues")
	for key in MedbayPuzzles.CLUES.keys():
		t.truthy(MedbayPuzzles.CLUES[key].has("compound"), "clue %s names a compound" % key)
	# The clues must be recoverable: every dose appears in exactly one clue.
	var clue_doses: Array[int] = []
	for key in MedbayPuzzles.CLUES.keys():
		var want_id: String = str(MedbayPuzzles.CLUES[key].compound)
		for compound in MedbayPuzzles.COMPOUNDS:
			if str(compound.id) == want_id:
				clue_doses.append(int(compound.dose))
	t.eq(clue_doses.size(), 3, "every clue maps onto a prescription compound")
	t.eq(clue_doses, [250, 150, 50], "clues point at the three smudged doses")
	var right: Array = []
	for compound in MedbayPuzzles.COMPOUNDS:
		right.append({"compound": str(compound.id), "dose": int(compound.dose)})
	t.truthy(MedbayPuzzles.check_mix(right), "the exact mix is accepted")
	t.falsy(MedbayPuzzles.check_mix([]), "empty mix refused")
	t.falsy(MedbayPuzzles.check_mix([right[0], right[1]]), "two slots refused (needs three)")
	var four: Array = [right[0], right[1], right[2], {"compound": "analgesic", "dose": 250}]
	t.falsy(MedbayPuzzles.check_mix(four), "four slots refused")
	var wrong_dose: Array = [right[0].duplicate(), right[1].duplicate(), right[2].duplicate()]
	wrong_dose[1]["dose"] = 200
	t.falsy(MedbayPuzzles.check_mix(wrong_dose), "right compounds with a wrong dose refused")
	var wrong_order: Array = [right[1].duplicate(), right[0].duplicate(), right[2].duplicate()]
	t.falsy(MedbayPuzzles.check_mix(wrong_order), "right compounds in the wrong order refused")
	var bad_compound: Array = [right[0].duplicate(), right[1].duplicate(), right[2].duplicate()]
	bad_compound[0]["compound"] = "melatonin"
	t.falsy(MedbayPuzzles.check_mix(bad_compound), "an unknown compound refused even with the right dose")
	bad_compound[0]["compound"] = right[0]["compound"]
	bad_compound[0]["dose"] = 300
	t.falsy(MedbayPuzzles.check_mix(bad_compound), "a wrong dose in slot 1 refused")
	# Hints name the first wrong slot without revealing the answer.
	t.eq(MedbayPuzzles.mix_hint(right), "", "no hint when the mix is right")
	t.truthy(MedbayPuzzles.mix_hint(wrong_order).contains("جای ترکیب 1"), "wrong order blames slot 1")
	t.truthy(MedbayPuzzles.mix_hint(wrong_dose).contains("دوز ترکیب 2"), "wrong dose blames slot 2")
	t.truthy(MedbayPuzzles.mix_hint([right[0]]).contains("کامل نیست"), "incomplete mix is reported")
	t.falsy(MedbayPuzzles.mix_hint(wrong_order).contains("250"), "the hint never leaks the dose")
	# Valves.
	t.eq(MedbayPuzzles.VALVES.size(), 3, "three pressure valves")
	t.gt(MedbayPuzzles.VALVES["rear"].pressure, 0.0, "every valve has a pressure reading")
	t.eq(MedbayPuzzles.VALVES["rear"].room, "عقبی", "rear valve sits in the rear bay")
	t.eq(MedbayPuzzles.VALVES["storage"].room, "انبار", "storage valve sits in storage")
	t.eq(MedbayPuzzles.VALVES["cryo"].room, "انجمادی", "cryo valve sits in the cryo bay")
	t.eq(MedbayPuzzles.valve_order(), ["rear", "storage", "cryo"], "correct order is ascending pressure")
	t.truthy(MedbayPuzzles.VALVES["rear"].pressure < MedbayPuzzles.VALVES["storage"].pressure,
		"rear < storage pressure")
	t.truthy(MedbayPuzzles.VALVES["storage"].pressure < MedbayPuzzles.VALVES["cryo"].pressure,
		"storage < cryo pressure")
	var open_rear := MedbayPuzzles.valve_try_open([], "rear")
	t.truthy(open_rear.ok, "opening the lowest-pressure valve first is correct")
	t.eq(open_rear.reason, "ok", "reason ok")
	var open_storage := MedbayPuzzles.valve_try_open(["rear"], "storage")
	t.truthy(open_storage.ok, "the second valve in order is accepted")
	var skipped := MedbayPuzzles.valve_try_open(["rear"], "cryo")
	t.falsy(skipped.ok, "skipping a valve is refused")
	t.eq(skipped.reason, "wrong_order", "skipping reports wrong_order")
	t.eq(skipped.expected, "storage", "the panel is told which valve is next")
	var again := MedbayPuzzles.valve_try_open(["rear"], "rear")
	t.falsy(again.ok, "an already-open valve is refused")
	t.eq(again.reason, "already", "already-open valve reports 'already'")
	var ghost := MedbayPuzzles.valve_try_open([], "ghost")
	t.falsy(ghost.ok, "an unknown valve id is refused")
	t.eq(ghost.expected, "rear", "unknown id still reports the next expected valve")
	var all_open := MedbayPuzzles.valve_try_open(["rear", "storage", "cryo"], "cryo")
	t.falsy(all_open.ok, "nothing left to open once all three are open")
	t.eq(all_open.reason, "already", "all-open reports 'already'")
	# Blur (dizziness) rules.
	t.eq(MedbayPuzzles.BLUR_FAILURE_STEP, 0.15, "each failed mix blurs 0.15 more")
	t.eq(MedbayPuzzles.BLUR_WAKE, 0.7, "the player wakes up severely dizzy")
	t.eq(MedbayPuzzles.BLUR_CLEAR, 0.0, "the medicine clears the blur")
	t.near(MedbayPuzzles.blur_after_failure(MedbayPuzzles.BLUR_WAKE), 0.85, 0.0001,
		"one failure takes the wake-up blur to 0.85")
	t.eq(MedbayPuzzles.blur_after_failure(0.9), 1.0, "blur clamps at 1.0")
	t.eq(MedbayPuzzles.blur_after_failure(1.0), 1.0, "blur stays clamped")
	t.near(MedbayPuzzles.blur_after_failure(0.0), 0.15, 0.0001, "blur from a clear state")
	t.gt(MedbayPuzzles.blur_after_failure(0.3), MedbayPuzzles.blur_after_failure(0.2),
		"more failures mean more blur (monotonic)")


## --- ship_map_data (generated floor geometry) ---------------------
func _suite_ship_map_data() -> void:
	t.begin("ship map data")
	t.eq(SHIP_MAP.MAP_SCALE, 3.0, "the world is three times the traced image")
	t.eq(SHIP_MAP.FLOOR_POLYGONS.size(), 5, "five traced outlines")
	t.eq(SHIP_MAP.FLOOR_IS_HOLE.size(), SHIP_MAP.FLOOR_POLYGONS.size(),
		"every outline is flagged solid or hole")
	var holes := 0
	for flag in SHIP_MAP.FLOOR_IS_HOLE:
		if bool(flag):
			holes += 1
	t.eq(holes, 4, "four solid islands inside the floor")
	var solids: Array[PackedVector2Array] = SHIP_MAP.polygons(false)
	var island_polys: Array[PackedVector2Array] = SHIP_MAP.polygons(true)
	t.eq(solids.size(), 1, "one walkable outline")
	t.eq(island_polys.size(), 4, "four wall islands")
	var world := Vector2(1280, 720) * SHIP_MAP.MAP_SCALE
	for poly in solids + island_polys:
		t.gte(poly.size(), 3, "a polygon needs three points")
		for p in poly:
			t.gte(p.x, 0.0, "polygon x is inside the world")
			t.gte(p.y, 0.0, "polygon y is inside the world")
			t.lte(p.x, world.x, "polygon x stays left of the world edge")
			t.lte(p.y, world.y, "polygon y stays above the world edge")
	t.gt(solids[0].size(), 100, "the walkable outline is traced in detail")
	var flat_even := true
	for flat in SHIP_MAP.FLOOR_POLYGONS:
		if int((flat as Array).size()) % 2 != 0:
			flat_even = false
	t.truthy(flat_even, "every flat outline has x/y pairs")
	var outline_box := Rect2(solids[0][0], Vector2.ZERO)
	for p in solids[0]:
		outline_box = outline_box.expand(p)
	var outside := 0
	for poly in island_polys:
		for p in poly:
			if not Box2D_has_point(outline_box, p):
				outside += 1
	t.eq(outside, 0, "wall islands sit inside the walkable outline")
	t.truthy(Box2D_has_point(outline_box, solids[0][0]),
		"the first outline point sits inside its own bounding box")


## --- lab_block_data (the ORION lab block layout) ------------------
func _suite_lab_block_data() -> void:
	t.begin("lab block data")
	t.eq(LAB_DATA.CELL, 32, "cell size in pixels")
	t.eq(LAB_DATA.BLOCK_BOUNDS, Rect2i(0, 0, 53, 28), "block bounds 53x28 cells")
	t.eq(LAB_DATA.BLOCK_LOCAL_SIZE, Vector2(LAB_DATA.BLOCK_BOUNDS.size) * float(LAB_DATA.CELL),
		"block local size derived from bounds and cell size")
	t.eq(LAB_DATA.LAB_SCALE, 0.45, "lab block is drawn at 45% in the world")
	t.eq(LAB_DATA.LAB_ORIGIN, Vector2(1080, 390), "lab block world origin")
	t.eq(LAB_DATA.LAB_PARTS.size(), 17, "seventeen placed parts")
	for letter in LAB_DATA.LAB_PARTS:
		t.truthy(LAB_DATA.PART_NAMES.has(letter), "part %s has a Persian name" % letter)
		t.truthy(LAB_DATA.PART_AREAS.has(letter), "part %s maps to a station area" % letter)
		t.truthy(LAB_DATA.PART_BBOX.has(letter), "part %s has a bounding box" % letter)
		t.truthy(LAB_DATA.PART_TRANSFORMS.has(letter), "part %s has a transform" % letter)
		t.truthy(LAB_DATA.PART_BBOX[letter].size.x > 0 and LAB_DATA.PART_BBOX[letter].size.y > 0,
			"part %s bounding box is non-empty" % letter)
		t.truthy(LAB_SOURCE_GRID.encloses(LAB_DATA.PART_BBOX[letter]),
			"part %s bounding box stays inside the source grid" % letter)
		t.eq((LAB_DATA.PART_TRANSFORMS[letter] as Array).size(), 4,
			"part %s transform is [mirror, rotation, dx, dy]" % letter)
		t.truthy(LAB_DATA.PART_AREAS[letter].begins_with("/area/"), "part %s area path" % letter)
	t.eq(LAB_DATA.MAP.size(), 52, "map is 52 rows")
	t.eq(LAB_DATA.MAP[0].length(), 49, "source map is 49 columns wide")
	var widths_ok := true
	for row in LAB_DATA.MAP:
		if (str(row)).length() != 49:
			widths_ok = false
	t.truthy(widths_ok, "every map row is 49 cells wide")
	var placed := {}
	for row in LAB_DATA.MAP:
		for letter in str(row):
			if LAB_DATA.LAB_PARTS.has(letter):
				placed[letter] = true
	t.eq(placed.size(), 17, "all seventeen parts appear in the map")
	var cells_ok := true
	var transform_ok := true
	var sampled := 0
	for letter in LAB_DATA.LAB_PARTS:
		var cells: Array = LAB_DATA.part_cells(letter)
		t.gt(cells.size(), 0, "part %s has cells" % letter)
		for i in range(0, cells.size(), maxi(1, int(cells.size() / 6.0))):
			var cell: Vector2i = cells[i]
			if not LAB_DATA.BLOCK_BOUNDS.has_point(cell):
				cells_ok = false
			sampled += 1
		if cells_ok and transform_ok:
			var last: Vector2i = cells[cells.size() - 1]
			var mid: Vector2i = cells[cells.size() / 2]
			for c in [cells[0], mid, last]:
				var back: Vector2 = LAB_DATA.transform_point(letter, Vector2(c) * LAB_DATA.CELL + Vector2(16, 16))
				var want: Vector2 = Vector2(c) * LAB_DATA.CELL + Vector2(16, 16)
				if back.distance_to(want) > 0.05:
					transform_ok = false
	t.truthy(cells_ok, "every part cell lands inside the block bounds")
	# Moving a part must keep its own floor art: cell_source has to invert
	# the part transform for every cell of every part.
	var source_ok := true
	var source_checked := 0
	for letter in LAB_DATA.LAB_PARTS:
		for c in LAB_DATA.part_cells(letter):
			var src: Vector2i = LAB_DATA.cell_source(c)
			if LAB_DATA.transform_cell(letter, src.x, src.y) != c:
				source_ok = false
			source_checked += 1
	t.truthy(source_ok, "cell_source inverts the part transform for every cell")
	t.gt(source_checked, 500, "the round-trip check covers the whole block")
	var b_origin: Vector2i = LAB_DATA.PART_BBOX["B"].position
	var b_moved: Vector2i = LAB_DATA.transform_cell("B", b_origin.x, b_origin.y)
	t.truthy(LAB_DATA.BLOCK_BOUNDS.has_point(b_moved), "a part's top-left cell lands inside the new block")
	t.neq(b_moved, b_origin, "part B is genuinely moved by its transform")
	t.neq(LAB_DATA.cell_source(b_moved), b_moved, "cell_source maps the moved cell back to the source grid")
	t.eq(LAB_DATA.to_world(Vector2.ZERO), LAB_DATA.LAB_ORIGIN, "block origin maps to the world origin")
	t.near(LAB_DATA.to_world(LAB_DATA.BLOCK_LOCAL_SIZE).x,
		LAB_DATA.LAB_ORIGIN.x + LAB_DATA.BLOCK_LOCAL_SIZE.x * LAB_DATA.LAB_SCALE, 0.01,
		"block far corner maps into the world")
	t.near(LAB_DATA.to_world(LAB_DATA.BLOCK_LOCAL_SIZE).y,
		LAB_DATA.LAB_ORIGIN.y + LAB_DATA.BLOCK_LOCAL_SIZE.y * LAB_DATA.LAB_SCALE, 0.01,
		"block far corner maps into the world (y)")
	var rect: Rect2 = LAB_DATA.to_world_rect(Rect2(0, 0, LAB_DATA.CELL, LAB_DATA.CELL))
	t.eq(rect.position, LAB_DATA.LAB_ORIGIN, "a local rect keeps its origin mapping")
	t.near(rect.size.x, LAB_DATA.CELL * LAB_DATA.LAB_SCALE, 0.01, "rect size scales with the block")
	t.eq(LAB_DATA.lab_props().size(), 701, "props placed inside the laboratory")
	for row in LAB_DATA.lab_props():
		t.truthy(LAB_DATA.LAB_PARTS.has(LAB_DATA.prop_part(row)), "every prop belongs to a placed part")
		t.truthy(LAB_DATA.PROP_TEXTURES.has(str(row[0])), "prop %s has a texture registered" % row[0])
		t.truthy(FileAccess.file_exists(str(LAB_DATA.PROP_TEXTURES[str(row[0])])),
			"prop texture %s exists" % row[0])
	t.eq(LAB_DATA.part_props("E").size(), 74, "the optics part owns its props")
	t.gt(LAB_DATA.perimeter_wall_rects().size(), 0, "perimeter walls generated")
	var walls_ok := true
	for r in LAB_DATA.perimeter_wall_rects():
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			walls_ok = false
		if r.position.x < -float(LAB_DATA.CELL) - 0.01 or r.position.y < -float(LAB_DATA.CELL) - 0.01:
			walls_ok = false
		if r.position.x + r.size.x > LAB_DATA.BLOCK_LOCAL_SIZE.x + float(LAB_DATA.CELL) + 0.01:
			walls_ok = false
		if r.position.y + r.size.y > LAB_DATA.BLOCK_LOCAL_SIZE.y + float(LAB_DATA.CELL) + 0.01:
			walls_ok = false
	t.truthy(walls_ok, "wall rects are positive and overhang the block by at most one cell")
	t.gte(LAB_DATA.WALL_SHEET_ROWS.size(), 24, "wall sheet rows generated")
	var wall_cells: Array = LAB_DATA.perimeter_wall_cells()
	t.gt(wall_cells.size(), 0, "perimeter wall cells generated")
	var rows_ok := true
	for i in range(0, wall_cells.size(), maxi(1, int(wall_cells.size() / 10.0))):
		var cell: Vector2i = wall_cells[i]
		if LAB_DATA.wall_sheet_row(cell.x, cell.y) < 0:
			rows_ok = false
	t.truthy(rows_ok, "wall_sheet_row resolves for every sampled perimeter cell")


## --- medbay_clinic_data (the clinic block layout) -----------------
func _suite_medbay_clinic_data() -> void:
	t.begin("medbay clinic data")
	t.eq(CLINIC_DATA.CELL, 32, "cell size in pixels")
	t.eq(CLINIC_DATA.BLOCK_BOUNDS, Rect2i(0, 0, 38, 27), "clinic bounds 38x27 cells")
	t.eq(CLINIC_DATA.BLOCK_LOCAL_SIZE, Vector2(CLINIC_DATA.BLOCK_BOUNDS.size) * float(CLINIC_DATA.CELL),
		"clinic local size derived from bounds and cell size")
	t.eq(CLINIC_DATA.MEDBAY_SCALE, 0.6, "clinic block is drawn at 60% in the world")
	t.eq(CLINIC_DATA.MEDBAY_ORIGIN, Vector2(1052.4, 1248), "clinic world origin")
	t.eq(CLINIC_DATA.CLINIC_PARTS.size(), 12, "twelve placed parts")
	for letter in CLINIC_DATA.CLINIC_PARTS:
		t.truthy(CLINIC_DATA.PART_NAMES.has(letter), "part %s has a Persian name" % letter)
		t.truthy(CLINIC_DATA.PART_BBOX.has(letter), "part %s has a bounding box" % letter)
		t.truthy(CLINIC_DATA.PART_TRANSFORMS.has(letter), "part %s has a transform" % letter)
		t.truthy(CLINIC_SOURCE_GRID.encloses(CLINIC_DATA.PART_BBOX[letter]),
			"part %s bounding box stays inside the clinic source grid" % letter)
		t.eq((CLINIC_DATA.PART_TRANSFORMS[letter] as Array).size(), 4,
			"part %s transform is [mirror, rotation, dx, dy]" % letter)
	for letter in CLINIC_DATA.PART_NUMBERS.keys():
		t.truthy(CLINIC_DATA.CLINIC_PARTS.has(letter), "numbered part %s exists" % letter)
		t.gt(int(CLINIC_DATA.PART_NUMBERS[letter]), 0, "numbered part %s has a positive number" % letter)
	t.eq(CLINIC_DATA.MAP.size(), 41, "source map is 41 rows")
	var widths_ok := true
	for row in CLINIC_DATA.MAP:
		if (str(row)).length() != 53:
			widths_ok = false
	t.truthy(widths_ok, "every source map row is 53 cells wide")
	var cells_ok := true
	for letter in CLINIC_DATA.CLINIC_PARTS:
		var cells: Array = CLINIC_DATA.part_cells(letter)
		t.gt(cells.size(), 0, "part %s has cells" % letter)
		for cell in cells:
			if not CLINIC_DATA.BLOCK_BOUNDS.has_point(cell):
				cells_ok = false
	t.truthy(cells_ok, "every clinic part cell lands inside the clinic bounds")
	t.eq(CLINIC_DATA.to_world(Vector2.ZERO), CLINIC_DATA.MEDBAY_ORIGIN, "clinic origin maps to the world origin")
	t.near(CLINIC_DATA.to_world(CLINIC_DATA.BLOCK_LOCAL_SIZE).x,
		CLINIC_DATA.MEDBAY_ORIGIN.x + CLINIC_DATA.BLOCK_LOCAL_SIZE.x * CLINIC_DATA.MEDBAY_SCALE, 0.01,
		"clinic far corner maps into the world")
	t.eq(CLINIC_DATA.clinic_props().size(), 111, "props placed inside the clinic")
	for row in CLINIC_DATA.clinic_props():
		t.truthy(CLINIC_DATA.CLINIC_PARTS.has(CLINIC_DATA.prop_part(row)), "every clinic prop belongs to a placed part")
		t.truthy(FileAccess.file_exists(str(CLINIC_DATA.PROP_TEXTURES[str(row[0])])),
			"clinic prop texture %s exists" % row[0])
	t.gt(CLINIC_DATA.perimeter_wall_rects().size(), 0, "clinic perimeter walls generated")
	var clinic_walls_ok := true
	for r in CLINIC_DATA.perimeter_wall_rects():
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			clinic_walls_ok = false
		if r.position.x < -float(CLINIC_DATA.CELL) - 0.01 or r.position.y < -float(CLINIC_DATA.CELL) - 0.01:
			clinic_walls_ok = false
		if r.position.x + r.size.x > CLINIC_DATA.BLOCK_LOCAL_SIZE.x + float(CLINIC_DATA.CELL) + 0.01:
			clinic_walls_ok = false
		if r.position.y + r.size.y > CLINIC_DATA.BLOCK_LOCAL_SIZE.y + float(CLINIC_DATA.CELL) + 0.01:
			clinic_walls_ok = false
	t.truthy(clinic_walls_ok, "clinic wall rects are positive and stay near the block")


## --- clone parity (the per-room copies must stay in sync) ---------
func _suite_clone_parity() -> void:
	t.begin("clone parity")
	var checked := 0
	for family in PARITY_FAMILIES.keys():
		var canonical := "res://" + str(PARITY_FAMILIES[family])
		var clone_name: String = canonical.get_file()
		for room: String in PARITY_CLONED_IN[family]:
			var clone := "res://scripts/levels/rooms/%s/%s_%s" % [room, clone_name.get_basename(), room]
			var clone_path := clone + ".gd"
			t.truthy(FileAccess.file_exists(clone_path), "clone exists: %s" % clone_path.replace("res://", ""))
			if not FileAccess.file_exists(clone_path):
				continue
			checked += 1
			t.eq(_without_comments(FileAccess.get_file_as_string(clone_path)),
				_without_comments(FileAccess.get_file_as_string(canonical)),
				"%s: %s matches the canonical script" % [room, family])
	t.eq(checked, 34, "all 34 clone pairs compared")
	# Behavioural parity of the generated data files (text equality alone
	# would not catch a clone whose dictionaries are re-ordered).
	var lab_canonical := load("res://scripts/levels/lab_block_data.gd")
	var lab_clone := load("res://scripts/levels/rooms/laboratory/lab_block_data_laboratory.gd")
	for letter in LAB_DATA.LAB_PARTS:
		t.eq(str(lab_clone.part_cells(letter)), str(lab_canonical.part_cells(letter)),
			"laboratory clone returns the same cells for part %s" % letter)
	t.eq(lab_clone.to_world(Vector2(64, 64)), lab_canonical.to_world(Vector2(64, 64)),
		"laboratory clone maps points to the same world position")
	t.eq(str(lab_clone.perimeter_wall_rects()), str(lab_canonical.perimeter_wall_rects()),
		"laboratory clone generates the same perimeter walls")
	var clinic_canonical := load("res://scripts/levels/medbay_clinic_data.gd")
	var clinic_clone := load("res://scripts/levels/rooms/medical_wing/medbay_clinic_data_medical_wing.gd")
	for letter in CLINIC_DATA.CLINIC_PARTS:
		t.eq(str(clinic_clone.part_cells(letter)), str(clinic_canonical.part_cells(letter)),
			"medical_wing clone returns the same cells for part %s" % letter)
	t.eq(clinic_clone.to_world(Vector2(64, 64)), clinic_canonical.to_world(Vector2(64, 64)),
		"medical_wing clone maps points to the same world position")
	# Systems clones must behave identically too, not just read alike.
	var brain_clone := load("res://scripts/levels/rooms/laboratory/combat_brain_laboratory.gd")
	var cloned_brain: RefCounted = brain_clone.new()
	var reference: RefCounted = BRAIN_SCRIPT.new()
	for i in 8:
		var args := [float(i) * 0.5, Vector2(300, 100), Vector2(300, 100), Vector2.ZERO,
			Vector2.ZERO, Vector2.ZERO, i % 2 == 0]
		cloned_brain.callv("observe_shot", args)
		reference.callv("observe_shot", args)
	t.near(cloned_brain.cadence_mean, reference.cadence_mean, 0.0001, "lab clone learns the same cadence")
	t.near(cloned_brain.adaptation_level(), reference.adaptation_level(), 0.0001, "lab clone adapts identically")
	t.eq(cloned_brain.predicted_next_shot(), reference.predicted_next_shot(), "lab clone predicts the same shot time")
	var mission_clone := load("res://scripts/levels/rooms/communications/mission_communications.gd")
	var cloned_mission: Node = mission_clone.new()
	var reference_mission: Node = MISSION_SCRIPT.new()
	for i in 3:
		cloned_mission.on_puzzle_solved()
		reference_mission.on_puzzle_solved()
	for i in 3:
		cloned_mission.on_tower_activated()
		reference_mission.on_tower_activated()
	t.eq(cloned_mission.current_stage(), reference_mission.current_stage(), "room mission reaches the same stage")
	t.eq(cloned_mission.current_text(), reference_mission.current_text(), "room mission shows the same objective text")
	t.eq(cloned_mission.try_transmit(), reference_mission.try_transmit(), "room mission transmits in step")
	t.eq(cloned_mission.is_complete, reference_mission.is_complete, "room mission completes together")
	cloned_mission.free()
	reference_mission.free()


## Rect2.has_point refuses very small rects in some builds, so test
## containment explicitly instead.
func Box2D_has_point(r: Rect2, p: Vector2) -> bool:
	return p.x >= r.position.x and p.y >= r.position.y \
		and p.x <= r.position.x + r.size.x and p.y <= r.position.y + r.size.y


## Compares two scripts ignoring comments and blank lines, so the
## per-room header comment does not count as a difference.
func _without_comments(text: String) -> String:
	var out: Array[String] = []
	for line in text.split("\n"):
		var stripped := line.strip_edges()
		if stripped == "" or stripped.begins_with("#"):
			continue
		out.append(stripped)
	return "\n".join(out)
