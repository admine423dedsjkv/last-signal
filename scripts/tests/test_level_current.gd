extends SceneTree
## Last Signal — current-architecture suite (2026-12-22, additive).
##
## Why this suite exists: the legacy tests in test_runner.gd were
## written for the pre-Orion level_01 (consoles, towers, breaker/wire/
## fuse puzzles, hidden caches, SecurityRobot/ScannerRobot patrols).
## That content is not in the level any more — it lives per room now and
## is covered by test_rooms_lab, test_rooms_medbay, test_lab_puzzles,
## test_medbay_missions, test_medbay_clinic, test_orion_rooms and
## test_core_systems. The 46 tests that only describe that removed
## content are retired (scripts/tests/retired/RETIRED.md). The tests
## that still describe the shipped game were REWRITTEN here against the
## current architecture:
##   * shipped level: main.tscn -> level_01.tscn (areas, doors,
##     guide-robot dialogue, medbay/lab blocks, combat robots, hull)
##   * room-based reference: level_01_reassembled.tscn (sprite-stack
##     player, camera limits, merged walls, canonical doors)
##   * standalone room launchers: play_*.tscn (player, HUD, audio,
##     mission, camera bbox, interactables)
##
## Every number asserted here was measured on this build first (the
## positions are the ones the level actually builds, not the ones the
## old map had).
##
## Exit code 0 = all passed, 1 = any failure.
##
## Run:
##   godot --path . --script res://scripts/tests/test_level_current.gd

const T := preload("res://scripts/tests/test_lib.gd")
const MAIN_PATH := "res://scenes/main.tscn"
const LEVEL_PATH := "res://scenes/levels/level_01.tscn"
const REASSEMBLED_PATH := "res://scenes/levels/level_01_reassembled.tscn"
const CORRIDOR_PLAYER := "res://scenes/levels/rooms/central_corridor/player_central_corridor.tscn"
const SPRITE_PLAYER := "res://scenes/characters/player.tscn"
const SPAWN := Vector2(1560, 1050)
const HULL_X := 246.0
const MAP_SCALE := 3.0

## Per room: does the launcher add a HUD / AudioManager, and how many
## interactables the room wires in standalone mode (measured).
const ROOMS := [
	{"key": "central_corridor", "area": "راهروی مرکزی", "hud": false, "inter": 2},
	{"key": "laboratory", "area": "آزمایشگاه تحقیقاتی", "hud": true, "inter": 5},
	{"key": "medical_wing", "area": "بخش پزشکی", "hud": true, "inter": 4},
	{"key": "command_center", "area": "کنترل مرکزی", "hud": false, "inter": 3},
	{"key": "communications", "area": "محوطه‌ی مخابرات", "hud": false, "inter": 3},
	# engine_room: 2 consoles + guide robot body + 3 robot-part pickups.
	{"key": "engine_room", "area": "نیروگاه", "hud": false, "inter": 6},
	{"key": "pilot_cabin", "area": "کابین خلبان", "hud": false, "inter": 2},
]

var t


func _initialize() -> void:
	t = T.new()
	await run()
	quit(t.report("current level architecture"))


func run() -> void:
	await process_frame
	await _suite_player_scene_contract()
	await _suite_shipped_level()
	await _suite_room_reference()
	await _suite_player_stack()
	await _suite_standalone_rooms()


## Physics frames as an awaitable helper: Godot 4 cannot put an indented
## block under a one-line `for ... : await physics_frame`.
func frames(n: int) -> void:
	for i in n:
		await physics_frame


## Frees everything this suite added, so a leaked level cannot answer a
## later query (the old suite needed this because aborted tests leaked).
func _purge() -> void:
	for child in root.get_children():
		child.free()
	await process_frame


## --- 1. player scene contract --------------------------------------
## Rewrite of test_player_scene_loads: it asserted `Stack` on
## scenes/characters/player.tscn, which is the legacy sprite player the
## shipped level still instances (its own script uses $Sprite). The
## sprite-stack player lives in the room architecture, so both are
## checked for what they really are.
func _suite_player_scene_contract() -> void:
	t.begin("player scene contract")
	await _purge()

	var corridor: PackedScene = load(CORRIDOR_PLAYER)
	t.truthy(corridor != null, "corridor player scene loads")
	var stack_player: CharacterBody2D = corridor.instantiate()
	t.truthy(stack_player is CharacterBody2D, "corridor player is CharacterBody2D")
	t.truthy(stack_player.is_in_group("player"), "corridor player is in group player")
	t.eq(stack_player.motion_mode, CharacterBody2D.MOTION_MODE_FLOATING, "corridor player motion mode floating")
	t.truthy(stack_player.get_node_or_null("Stack") != null, "corridor player has the Stack node")
	t.truthy(stack_player.get_node_or_null("CollisionShape2D") != null, "corridor player has CollisionShape2D")
	t.truthy(stack_player.get_node_or_null("Camera2D") != null, "corridor player has Camera2D")
	t.eq(stack_player.speed, 200.0, "corridor player speed default 200")
	var stack: Node = stack_player.get_node_or_null("Stack")
	t.truthy(stack != null and stack.get_script() != null, "corridor Stack carries sprite_stack.gd")
	stack_player.free()

	var legacy: PackedScene = load(SPRITE_PLAYER)
	t.truthy(legacy != null, "legacy player scene loads")
	var sprite_player: CharacterBody2D = legacy.instantiate()
	t.truthy(sprite_player is CharacterBody2D, "legacy player is CharacterBody2D")
	t.truthy(sprite_player.is_in_group("player"), "legacy player is in group player")
	t.truthy(sprite_player.get_node_or_null("Sprite") != null, "legacy player has its AnimatedSprite2D Sprite")
	t.falsy(sprite_player.get_node_or_null("Stack") != null, "legacy player has no Stack node (old sprite player)")
	t.eq(sprite_player.speed, 200.0, "legacy player speed default 200")
	sprite_player.free()
	await process_frame


## --- 2. shipped level ----------------------------------------------
## Rewrite of test_interactables_present / test_hud_prompt /
## test_areas_reachable_by_walking / test_area_medical_entry /
## test_environment_props_exist / test_medical_floor_uses_medical_atlas
## / test_medical_props_exist.
func _suite_shipped_level() -> void:
	t.begin("shipped level (main.tscn -> level_01_reassembled.tscn)")
	await _purge()

	var main: Node = load(MAIN_PATH).instantiate()
	root.add_child(main)
	await frames(2)
	var level: Node2D = main.get_node_or_null("Level01")
	t.truthy(level != null, "main.tscn carries the Level01 node")
	t.eq(level.get_script().resource_path, "res://scripts/levels/level_01_reassembled.gd", "Level01 runs the reassembled room level")
	t.truthy(level.get_node_or_null("Player") != null, "level has the Player")
	t.truthy(main.get_node_or_null("HUD") != null, "main.tscn carries the HUD")
	t.truthy(main.get_node_or_null("WinScreen") != null, "main.tscn carries the WinScreen")
	t.truthy(main.get_node_or_null("PauseMenu") != null, "main.tscn carries the PauseMenu")

	# Contents the Orion level builds (measured node names).
	for node_name in ["ShipMap", "ShipWalls", "MedbayFloor", "LabBlock", "GuideRobot", "CorridorCombatSystem", "MedbayMissions", "LabPuzzles", "Mission", "TransmitConsole"]:
		t.truthy(level.get_node_or_null(node_name) != null, "level builds " + node_name)

	var doors := 0
	for child in level.get_children():
		if str(child.name).begins_with("AutoDoor"):
			doors += 1
			t.eq(child.get("is_open"), false, "door starts closed: " + str(child.name))
			t.truthy(child is StaticBody2D, "door is a StaticBody2D: " + str(child.name))
	t.eq(doors, 8, "level places its eight automatic doors")

	var walls: Node = level.get_node_or_null("ShipWalls")
	var wall_polys := 0
	if walls != null:
		for child in walls.get_children():
			if child is CollisionShape2D:
				wall_polys += 1
	t.truthy(wall_polys >= 300, "ShipWalls holds the merged room wall segments")

	# Medbay clinic block: floor, walls and medical props (the props carry
	# the assets/sprites/medbay textures — the real check the retired
	# MedBedStandard-by-name tests were reaching for).
	var clinic: Node = level
	var floor: Node = clinic.get_node_or_null("MedbayFloor") if clinic != null else null
	t.truthy(floor != null, "clinic carries the baked MedbayFloor")
	t.truthy(floor != null and floor.get_child_count() >= 400, "clinic floor is baked (>= 400 cells)")
	var clinic_walls: Node = clinic.get_node_or_null("MedbayClinicWalls") if clinic != null else null
	var clinic_shapes := 0
	if clinic_walls != null:
		for child in clinic_walls.get_children():
			if child is CollisionShape2D:
				clinic_shapes += 1
	t.truthy(clinic_shapes >= 1, "clinic walls carry collision shapes")
	var props: Node = clinic.get_node_or_null("MedbayProps") if clinic != null else null
	t.truthy(props != null and props.get_child_count() >= 20, "clinic props layer holds its decor props")
	var med_textures := 0
	for child in clinic.get_children():
		if child is StaticBody2D:
			for sub in child.get_children():
				if sub is Sprite2D and (sub as Sprite2D).texture != null:
					if (sub as Sprite2D).texture.resource_path.contains("assets/sprites/medbay/"):
						med_textures += 1
	t.truthy(med_textures >= 1, "clinic props use the medbay prop textures")
	var lab: Node = level.get_node_or_null("LabBlock")
	t.truthy(lab != null and lab.get_child_count() >= 1, "level builds the lab block")

	# The level's robots are the combat robots (group enemies), not the
	# retired security/scanner FSM ones.
	var enemies: Array = []
	for node in get_nodes_in_group("enemies"):
		if level.is_ancestor_of(node):
			enemies.append(node)
	t.eq(enemies.size(), 1, "level spawns the corridor patrol robot")
	for enemy in enemies:
		var script: Script = enemy.get_script()
		t.truthy(script != null and script.resource_path.ends_with("enemy_robot_central_corridor.gd"), "patrol runs its corridor copy: " + str(enemy.name))

	# Guide robot dialogue (the one interactable the level still has).
	var robot: Node2D = level.get_node_or_null("GuideRobot")
	t.truthy(robot != null, "guide robot is placed")
	t.truthy(robot.is_in_group("interactable"), "guide robot is interactable")
	t.truthy(robot.is_in_group("guide_robot"), "guide robot is in group guide_robot")
	t.truthy(str(robot.get("interact_label")).contains("ربات راهنما"), "guide robot prompts its label: " + str(robot.get("interact_label")))

	var player: CharacterBody2D = level.get_node("Player")
	var hud: CanvasLayer = main.get_node("HUD")
	var prompt: Label = hud.get_node("PromptLabel")
	player.global_position = robot.global_position + Vector2(0, 26)
	player.velocity = Vector2.ZERO
	await frames(5)
	t.eq(player.get("_current_interactable"), robot, "standing next to the robot makes it the nearest interactable")
	t.truthy(prompt.visible, "HUD prompt is visible next to the guide robot")
	t.truthy(prompt.text.contains("ربات راهنما"), "HUD prompt names the guide robot")
	player.global_position = Vector2(270, 1050)
	await frames(5)
	t.falsy(prompt.visible, "HUD prompt hides away from every interactable")

	# Area tracking (rewrite of the walking-route tests): teleport the
	# player to each AREA's centre and the level must name that area.
	for area in level.AREAS:
		var rect: Rect2 = area["rect"]
		player.global_position = (rect.position + rect.size * 0.5) * MAP_SCALE
		await frames(2)
		t.eq(level.current_area, str(area["name"]), "area tracking names " + str(area["name"]))

	# Hull collision (the old west-hull stand, in this build).
	player.global_position = Vector2(270, 1050)
	player.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press("move_left")
	await frames(60)
	Input.action_release("move_left")
	t.truthy(absf(player.global_position.x - HULL_X) < 4.0, "pushing west stops the player on the hull (x=%s)" % player.global_position.x)
	t.falsy(player.is_moving, "pushing into the hull stops movement")
	t.eq(player.facing_direction, "left", "facing is left at the hull")

	main.free()
	await process_frame


## --- 3. room-based reference level ---------------------------------
func _suite_room_reference() -> void:
	t.begin("room reference (level_01_reassembled.tscn)")
	await _purge()

	var level: Node2D = load(REASSEMBLED_PATH).instantiate()
	root.add_child(level)
	await frames(2)
	var player: CharacterBody2D = level.get_node_or_null("Player")
	t.truthy(player != null, "reassembled level carries the Player")
	t.truthy(player != null and player.is_in_group("player"), "reassembled player is in group player")
	t.truthy(player != null and player.get_node_or_null("Stack") != null, "reassembled player has the Stack node")
	var stack: Node2D = player.get_node_or_null("Stack") if player != null else null
	t.truthy(stack != null and stack.get_script() != null, "reassembled Stack carries a script")
	await frames(2)

	var sheet: Texture2D = stack.get("sheet")
	t.truthy(sheet != null, "Stack has its slice sheet")
	t.truthy(sheet != null and sheet.resource_path.ends_with("voidsuit_stack.png"), "Stack sheet is the voidsuit stack")
	t.eq(stack.get("slices"), 32, "Stack has 32 slices")
	t.truthy(sheet != null and sheet.get_width() % int(stack.get("slices")) == 0, "sheet width divides evenly by slices")
	t.near(float(stack.get("squash")), 0.75, 0.001, "Stack squash is 0.75")
	t.eq(player.global_position, SPAWN, "reassembled spawns the player at the corridor spawn")

	var cam: Camera2D = player.get_node("Camera2D")
	t.eq(cam.limit_left, 0, "camera limit left")
	t.eq(cam.limit_top, 0, "camera limit top")
	t.eq(cam.limit_right, 3840, "camera limit right")
	t.eq(cam.limit_bottom, 2160, "camera limit bottom")

	var walls: Node = level.get_node_or_null("ShipWalls")
	var wall_shapes := 0
	if walls != null:
		for child in walls.get_children():
			if child is CollisionShape2D:
				wall_shapes += 1
	t.truthy(wall_shapes >= 300, "reassembled merges the room hulls into one wall body (%d shapes)" % wall_shapes)
	t.truthy(level.get_node_or_null("Mission") != null, "reassembled carries the Mission node")
	var doors := 0
	for child in level.get_children():
		if str(child.name).begins_with("AutoDoor"):
			doors += 1
	t.eq(doors, 8, "reassembled keeps the eight canonical doors")

	level.free()
	await process_frame


## --- 4. sprite-stack player behaviour ------------------------------
## Rewrite of test_player_walk_down / _up / _left / _right,
## test_player_idle_preserves_facing, test_player_diagonal_turns_
## diagonally, test_player_animation_stops_at_wall, test_player_stack_
## complete and test_walk_bob_and_camera_lookahead: the same behaviours,
## now measured on the level the room architecture actually builds.
func _suite_player_stack() -> void:
	t.begin("sprite-stack player (room architecture)")
	await _purge()

	var level: Node2D = load(REASSEMBLED_PATH).instantiate()
	root.add_child(level)
	await frames(2)
	var player: CharacterBody2D = level.get_node("Player")
	var stack: Node2D = player.get_node("Stack")
	var cam: Camera2D = player.get_node("Camera2D")

	# Facing + stack heading per direction. The stack sheet's front points
	# down (+y), so the headings are: right -PI/2, up -PI, left +PI/2,
	# down 0 — the stack lerps toward the movement heading.
	for row in [["move_right", "right", -PI / 2.0], ["move_up", "up", -PI], ["move_left", "left", PI / 2.0], ["move_down", "down", 0.0]]:
		var action := str(row[0])
		var facing := str(row[1])
		var heading: float = float(row[2])
		player.global_position = SPAWN
		player.velocity = Vector2.ZERO
		await frames(2)
		Input.action_press(action)
		await frames(20)
		Input.action_release(action)
		t.truthy(absf(wrapf(float(stack.get("turn")) - heading, -PI, PI)) < 0.2, "%s turns the stack to face %s (turn=%s)" % [action, facing, stack.get("turn")])
		t.eq(player.facing_direction, facing, "facing is " + facing)
		t.truthy(player.global_position.distance_to(SPAWN) > 20.0, "%s actually moves the player" % action)

	# Idle keeps the last facing and stack heading.
	player.global_position = SPAWN
	player.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press("move_up")
	await frames(20)
	Input.action_release("move_up")
	await frames(40)
	t.eq(player.facing_direction, "up", "facing stays up after stopping")
	t.truthy(absf(wrapf(float(stack.get("turn")) - (-PI), -PI, PI)) < 0.2, "stack keeps its up heading when idle (turn=%s)" % stack.get("turn"))

	# Diagonal movement turns the stack diagonally (not to a cardinal pose).
	player.global_position = SPAWN
	player.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press("move_right")
	Input.action_press("move_up")
	await frames(20)
	t.truthy(absf(wrapf(float(stack.get("turn")) - (-3.0 * PI / 4.0), -PI, PI)) < 0.2, "diagonal movement turns the stack diagonally (turn=%s)" % stack.get("turn"))
	t.eq(player.facing_direction, "right", "diagonal facing is the dominant axis (right on a tie)")
	t.truthy(player.velocity.length() <= 201.0, "diagonal speed still capped")
	Input.action_release("move_right")
	Input.action_release("move_up")

	# Pushing into the west hull: stops on the hull and keeps its heading.
	player.global_position = Vector2(270, 1050)
	player.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press("move_left")
	await frames(60)
	Input.action_release("move_left")
	t.truthy(absf(player.global_position.x - HULL_X) < 4.0, "pushing west stops on the hull (x=%s)" % player.global_position.x)
	t.falsy(player.is_moving, "pushing into a wall stops movement")
	t.truthy(absf(wrapf(float(stack.get("turn")) - (PI / 2.0), -PI, PI)) < 0.2, "stack keeps its left heading at the wall (turn=%s)" % stack.get("turn"))
	t.eq(player.facing_direction, "left", "facing is left after pushing the west hull")

	# Walk bob (code-driven) + camera look-ahead.
	player.global_position = SPAWN
	player.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press("move_right")
	var bob_values := {}
	for i in 20:
		await physics_frame
		bob_values[int(round(stack.position.y * 100.0))] = true
	t.truthy(bob_values.size() >= 3, "walk bob changes the stack offset while moving")
	await frames(10)
	t.truthy(cam.offset.x > 5.0, "camera look-ahead offsets right (x=%s)" % cam.offset.x)
	Input.action_release("move_right")
	await frames(60)
	t.truthy(cam.offset.length() < 5.0, "camera look-ahead returns to centre when idle")
	t.near(stack.position.y, -1.0, 0.01, "walk bob returns the stack to its base offset when idle")

	level.free()
	await process_frame


## --- 5. standalone room launchers ----------------------------------
func _suite_standalone_rooms() -> void:
	t.begin("standalone room launchers (play_*.tscn)")
	for row in ROOMS:
		await _purge()
		var key := str(row["key"])
		var path := "res://scenes/levels/rooms/%s/play_%s.tscn" % [key, key]
		var play: Node = load(path).instantiate()
		root.add_child(play)
		await frames(2)
		var player: Node = play.get_node_or_null("Player")
		t.truthy(player != null, "%s: launcher adds the room player" % key)
		t.truthy(player != null and player.is_in_group("player"), "%s: room player is in group player" % key)
		var room: Node2D = play.get("room")
		t.truthy(room != null, "%s: launcher instances its room" % key)
		t.eq(str(room.get("AREA_NAME")) if room != null else "", str(row["area"]), "%s: room reports its area name" % key)
		var bbox: Rect2 = room.room_bbox() if room != null else Rect2()
		var cam: Camera2D = player.get_node_or_null("Camera2D") if player != null else null
		t.truthy(cam != null, "%s: room player has a camera" % key)
		if cam != null:
			t.eq(cam.limit_left, int(bbox.position.x), "%s: camera limit left is the room bbox" % key)
			t.eq(cam.limit_top, int(bbox.position.y), "%s: camera limit top is the room bbox" % key)
			t.eq(cam.limit_right, int(bbox.end.x), "%s: camera limit right is the room bbox" % key)
			t.eq(cam.limit_bottom, int(bbox.end.y), "%s: camera limit bottom is the room bbox" % key)
		var hud: Node = play.get_node_or_null("HUD")
		var audio: Node = play.get_node_or_null("AudioManager")
		var mission: Node = play.get_node_or_null("Mission")
		t.truthy(mission != null, "%s: launcher adds the room mission" % key)
		if bool(row["hud"]):
			t.truthy(hud != null, "%s: launcher adds the HUD" % key)
			t.truthy(audio != null, "%s: launcher adds the AudioManager" % key)
		else:
			t.falsy(hud != null, "%s: launcher adds no HUD (bare play scene)" % key)
			t.falsy(audio != null, "%s: launcher adds no AudioManager (bare play scene)" % key)
		var interactables := 0
		for node in get_nodes_in_group("interactable"):
			if play.is_ancestor_of(node):
				interactables += 1
		t.eq(interactables, int(row["inter"]), "%s: room wires its own interactables" % key)
