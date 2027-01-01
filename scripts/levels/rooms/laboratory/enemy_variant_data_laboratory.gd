extends RefCounted
## Last Signal — laboratory explorer variant data (director msg 1626:
## every room has its own patrol robot, whole team).
##
## «تحلیل‌گر» — Adaptive analyst: capped dodge (0.6, 0.7s cooldown) and cooldown adaptation x0.75 after 3 shots (effective min 1.125s, inside caps). Safe point is outside door 2 in the corridor (05 §6).
## Numbers from docs/team/03 §7 inside the 04 §5 difficulty caps;
## scripts/tests/test_enemy_difficulty.gd asserts effective values.
## Balance changes belong here, never hard-coded in robot logic.

const VARIANT := {
	"variant_name_fa": "تحلیل‌گر",
	"speed": 128.0,
	"max_health": 60.0,
	"damage": 12.0,
	"vision_range": 430.0,
	"attack_range_min": 60.0,
	"attack_range_max": 430.0,
	"telegraph_time": 0.45,
	"attack_cooldown_min": 1.5,
	"attack_cooldown_max": 2.3,
	"bolt_speed": 430.0,
	"special_power": "adaptive_brain",
	"limitation": "rhythm_changeable",
	"retreat_health_ratio": 0.3,
	"safe_zone_radius": 100.0,
	"adaptation_cooldown_multiplier": 0.75,
	"dodge_chance": 0.6,
	"dodge_cooldown": 0.7,
	"player_has_gun": true,
	"first_shot_delay": 1.2,
	"lose_player_time": 2.5,
	"invulnerability_time": 0.8,
	"respawn_invulnerability_time": 2.0,
}

## Fixed, learnable patrol route in image px (world = image x 3).
## Every waypoint and leg verified on this room's floor, outside
## holes and outside the safe zone (test_room_patrols re-checks).
const PATROL_POINTS_IMAGE: Array[Vector2] = [
	Vector2(420, 180),
	Vector2(500, 165),
	Vector2(575, 190),
	Vector2(560, 240),
	Vector2(470, 240),
]

## Safe point (image px, 05 §6): robot never enters
## safe_zone_radius around it and never fires into it; player
## respawns here with full health, progress untouched.
const SAFE_POINT_IMAGE := Vector2(417, 285)

## Where the patrol starts (image px), away from the safe point.
const START_POINT_IMAGE := Vector2(575, 190)
