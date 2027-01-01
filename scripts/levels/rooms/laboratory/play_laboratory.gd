extends Node2D
## Last Signal — standalone launcher for laboratory (self-contained copy, 2026-11-30).
##
## Play this room as its own game:
##   godot --path . scenes/levels/rooms/laboratory/play_laboratory.tscn
## (add --headless to load and wire it without a window.)
## The room sits at its true global position; the camera is limited to
## the room's floor bbox. The room's own player + mission + wiring are
## added here; the room itself never spawns them.

const PLAYER_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/player_laboratory.tscn")
const MISSION_SCRIPT: Script = preload("res://scripts/levels/rooms/laboratory/lab_puzzles_mission_laboratory.gd")
const GUIDE_ROBOT_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/guide_robot_laboratory.tscn")
const WIRING_SCRIPT: Script = preload("res://scripts/levels/rooms/laboratory/wiring_laboratory.gd")
const AUDIO_SCRIPT: Script = preload("res://scripts/audio/audio_manager.gd")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const COMBAT_SCRIPT: Script = preload("res://scripts/levels/rooms/laboratory/combat_system_laboratory.gd")
const ROOM_SCENE := "res://scenes/levels/rooms/laboratory/laboratory.tscn"

## Area the player is currently in (test hook + HUD naming).
var current_area: String = ""
## Solved-puzzle count, mirrored here by the wiring (same test hook as
## the full level's _puzzles_solved).
var _puzzles_solved: int = 0
var room: Node2D = null
var player: CharacterBody2D = null
var mission: Node = null
var wiring = null


func _ready() -> void:
	room = load(ROOM_SCENE).instantiate()
	room.standalone = true
	add_child(room)
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	add_child(player)
	player.position = room.spawn_world()
	var guide_robot: CharacterBody2D = GUIDE_ROBOT_SCENE.instantiate()
	guide_robot.name = "GuideRobot"
	guide_robot.position = room.spawn_world() + Vector2(-110, -6)
	add_child(guide_robot)
	# Combat (2026-12-13): laser gun + two smart enemy robots.
	var combat: Node2D = COMBAT_SCRIPT.new()
	combat.name = "CombatSystem"
	add_child(combat)
	combat.setup(player, room.spawn_world())
	# Director msg 1626: the room's own patrol robot «تحلیل‌گر» is built
	# by the room itself (dual sync) and is the single attacker here;
	# the legacy two-robot spawn is retired so max-one-attacker holds.
	# This combat system remains for the player's gun/health.
	# The play scene has neither HUD nor AudioManager: add both
	# BEFORE the mission (the mission's panels call group "audio"
	# and group "hud" on open). The AudioManager self-registers
	# group "audio" in its _ready; the HUD scene root is in
	# group "hud".
	var audio: Node = AUDIO_SCRIPT.new()
	audio.name = "AudioManager"
	add_child(audio)
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	hud.name = "HUD"
	add_child(hud)
	mission = MISSION_SCRIPT.new()
	mission.name = "Mission"
	add_child(mission)
	var bbox: Rect2 = room.room_bbox()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = int(bbox.position.x)
	camera.limit_top = int(bbox.position.y)
	camera.limit_right = int(bbox.end.x)
	camera.limit_bottom = int(bbox.end.y)
	wiring = WIRING_SCRIPT.new()
	add_child(wiring)
	wiring.setup(self, player, mission, room.spawn_world())
