extends Node
## Last Signal — wiring for command_center (self-contained copy, 2026-11-30).
##
## Standalone-only: the reassembly level owns the single wiring pass
## (O-5) and never uses this file. Behaviour mirrors level_01.gd's
## wiring + handlers verbatim; on this map they connect to nothing
## (room furnished 2027-01-01: interactable consoles exist here now) — the handlers
## are kept as the level's behaviour contract for the full game.

const MapData := preload("res://scripts/levels/rooms/command_center/ship_map_data_command_center.gd")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/fx_ring_command_center.tscn")
const PUZZLE_TOTAL := 3

var _root: Node2D = null
var _player: CharacterBody2D = null
var _mission: Node = null
var _respawn_point: Vector2 = Vector2.ZERO
var _puzzles_solved: int = 0


## Wire `root` (a standalone room's play root). The launcher passes its
## own root; the room's play script owns the player + mission.
func setup(root: Node2D, player: CharacterBody2D, mission: Node, respawn_point: Vector2) -> void:
	_root = root
	_player = player
	_mission = mission
	_respawn_point = respawn_point
	_wire_interactables()
	_root.set("current_area", MapData.AREA_NAME)
	_player.pulse_emitted.connect(_on_pulse_for_minimap)
	call_deferred("_update_objective_hud")
	call_deferred("_setup_minimap")


func puzzles_solved() -> int:
	return _puzzles_solved


## The HUD is a sibling of the level under Main. Resolve it by the
## sibling path first: get_first_node_in_group("hud") can return a
## stale HUD from a just-freed scene (queue_free deletes at end of
## frame, but a deferred call can run while it still lingers in the
## group — measured 2026-11-12: the minimap stayed empty in the test
## suite because setup landed on the previous test's HUD). Falls back
## to the group lookup for level-only tests, where there is no Main.
func _get_hud() -> CanvasLayer:
	var parent: Node = _root.get_parent()
	if parent != null:
		var sibling: Node = parent.get_node_or_null("HUD")
		if sibling is CanvasLayer:
			return sibling
	return _root.get_tree().get_first_node_in_group("hud")


func _update_objective_hud() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(_mission.current_text())


## Show the hint for the mission's current stage (the standing guide:
## which key to press next). Null-safe in level-only tests (no HUD).
func _update_stage_hint() -> void:
	# No mission in this version: the standing hint stays hidden.
	pass


## Feed the minimap this room's outline. Null-safe in level-only tests
## (no HUD there).
func _setup_minimap() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud == null:
		return
	var areas: Array = [{"name": MapData.AREA_NAME, "rect": MapData.AREA_RECT, "tint": Color(0, 0, 0, 0)}]
	var no_walls: Array[Rect2] = []
	hud.setup_minimap(areas, no_walls, _player, [], [], [])
	hud.set_minimap_outline(MapData.floor_polygons(), MapData.hole_polygons())
	hud.set_minimap_area(str(_root.get("current_area")))


func _on_pulse_for_minimap(origin: Vector2, radius: float) -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.mark_minimap_enemies(origin, radius)


func _wire_interactables() -> void:
	# Scope to this room's own subtree: a freed level's nodes linger in
	# the tree for a frame, and a revealed hidden object is in BOTH groups
	# ("hidden" + "interactable") — wiring tree-wide double-connects it.
	for node in _root.get_tree().get_nodes_in_group("interactable"):
		if not _root.is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interacted)
		if node.has_signal("collected"):
			node.collected.connect(_on_item_collected)
	for node in _root.get_tree().get_nodes_in_group("hidden"):
		if not _root.is_ancestor_of(node):
			continue
		if node.has_signal("revealed"):
			node.revealed.connect(_on_interacted)
		if node.has_signal("collected"):
			node.collected.connect(_on_item_collected)
	for puzzle in _root.get_tree().get_nodes_in_group("puzzles"):
		if not _root.is_ancestor_of(puzzle):
			continue
		if puzzle.has_signal("solved"):
			puzzle.solved.connect(_on_puzzle_solved.bind(puzzle))
	for tower in _root.get_tree().get_nodes_in_group("towers"):
		if not _root.is_ancestor_of(tower):
			continue
		if tower.has_signal("activated"):
			tower.activated.connect(_on_tower_activated)


func _on_puzzle_solved(puzzle: Node) -> void:
	_puzzles_solved += 1
	_mission.on_puzzle_solved()
	var tower_name: String = str(puzzle.get("powers_tower"))
	var tower: StaticBody2D = _root.get_node_or_null(tower_name)
	if tower != null:
		tower.power_restored = true
	_play_sound("chime")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_puzzles_solved(_puzzles_solved, PUZZLE_TOTAL)
		hud.set_objective(_mission.current_text())
		var display: String = tower.tower_name if tower != null else tower_name
		hud.show_message("پازل حل شد! برق %s وصل شد." % display)
	_update_stage_hint()


func _on_tower_activated(tower: Node) -> void:
	_mission.on_tower_activated()
	_play_sound("tower")
	_spawn_ring(tower.global_position, Color(0.3, 0.9, 1.0), 48.0)
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(_mission.current_text())
		hud.show_message("%s روشن شد! (%d/3 دکل)" % [tower.tower_name, _mission.towers_active])
	_update_stage_hint()


func _on_interacted(node: Node) -> void:
	if node.has_meta("fullscreen_puzzle_station"):
		return  # the puzzle controller opens its fullscreen panel
	if node.get("is_transmit_console") == true:
		_on_transmit_console()
		return
	var hud: CanvasLayer = _get_hud()
	if hud != null and node.get("message") != null:
		hud.show_message(str(node.get("message")))


## Item chain gate (Telegram 1694), standalone twin of the level:
## the console opens the fullscreen alignment puzzle (training mode
## here, so signal_key is assumed); solving it transmits.
func _on_transmit_console() -> void:
	var puzzle: Node = _root.find_child("PuzzleCommandCenter", true, false)
	if puzzle != null:
		if puzzle.has_signal("transmit_ready") and not puzzle.transmit_ready.is_connected(_on_transmit_ready):
			puzzle.transmit_ready.connect(_on_transmit_ready)
		puzzle.call("open_puzzle")
		return
	_on_transmit_ready()


func _on_transmit_ready() -> void:
	var hud: CanvasLayer = _get_hud()
	_mission.is_complete = true
	if true:
		var _voice: Node = _root.get_tree().get_first_node_in_group("audio")
		if _voice != null and _voice.has_method("play_ai_voice"):
			_voice.play_ai_voice("final_warning", true)
		_play_sound("fanfare")
		var console: Node2D = _root.find_child("TransmitConsole", true, false)
		if console != null:
			_spawn_ring(console.global_position, Color(0.3, 1.0, 0.4), 64.0)
		if hud != null:
			hud.flash(Color(0.3, 1.0, 0.4))
			hud.set_objective(_mission.current_text())
			hud.clear_hint()
			hud.show_message("مأموریت کامل شد — سیگنال اضطراری فرستاده شد!")
		# Phase 10: the win screen pauses the game and offers Play Again
		# / Main Menu. Null-safe in level-only tests (no win screen there).
		var win: CanvasLayer = _root.get_tree().get_first_node_in_group("win")
		if win != null:
			win.show_win()
	elif hud != null:
		hud.show_message("فرستنده آماده نیست.")


# Phase 9 helpers: sound + one-shot ring effect. Both are null-safe in
# level-only tests, where there is no AudioManager.
func _play_sound(sound_name: String) -> void:
	var audio: Node = _root.get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _spawn_ring(pos: Vector2, color: Color, radius: float) -> void:
	var ring: Node2D = FX_RING_SCENE.instantiate()
	ring.position = pos
	ring.ring_color = color
	ring.max_radius = radius
	_root.add_child(ring)


func _on_item_collected(pickup: Node) -> void:
	_player.add_item(pickup.item_id, pickup.amount, pickup.battery_restore)
	_play_sound("blip")
	_spawn_ring(pickup.global_position, Color(1.0, 0.85, 0.3), 24.0)
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		if pickup.battery_restore > 0.0:
			hud.show_message("%s برداشته شد (+%d باتری)." % [pickup.display_name, int(pickup.battery_restore)])
		else:
			hud.show_message("%s برداشته شد." % pickup.display_name)


func _on_player_caught() -> void:
	_player.global_position = _respawn_point
	_player.velocity = Vector2.ZERO
	_play_sound("sting")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.flash(Color(1.0, 0.2, 0.2))
		hud.show_message("ربات امنیتی تو را گرفت! به ورودی برگشتی.")
