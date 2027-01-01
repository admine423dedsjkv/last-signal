extends RefCounted
## Last Signal — pilot_cabin explorer variant data (director msg 1626:
## every room has its own patrol robot, whole team).
##
## «سایه» — Small fast service unit, gunless room: dash burst closing in, flees radar pulse, retreats at half health. Safe point at the east door (279,345).
## Numbers from docs/team/03 §7 inside the 04 §5 difficulty caps;
## scripts/tests/test_enemy_difficulty.gd asserts effective values.
## Balance changes belong here, never hard-coded in robot logic.

const VARIANT := {
	"variant_name_fa": "سایه",
	"speed": 128.0,
	"max_health": 40.0,
	"damage": 6.0,
	"vision_range": 280.0,
	"attack_range_min": 70.0,
	"attack_range_max": 260.0,
	"telegraph_time": 0.6,
	"attack_cooldown_min": 1.8,
	"attack_cooldown_max": 2.4,
	"bolt_speed": 340.0,
	"special_power": "tight_space_dash",
	"limitation": "light_sound_sensitive",
	"retreat_health_ratio": 0.5,
	"safe_zone_radius": 90.0,
	"adaptation_cooldown_multiplier": 1.0,
	"dodge_chance": 0.0,
	"dodge_cooldown": 0.7,
	"player_has_gun": false,
	"first_shot_delay": 1.2,
	"lose_player_time": 2.5,
	"invulnerability_time": 0.8,
	"respawn_invulnerability_time": 2.0,
}

## Fixed, learnable patrol route in image px (world = image x 3).
## Every waypoint and leg verified on this room's floor, outside
## holes and outside the safe zone (test_room_patrols re-checks).
const PATROL_POINTS_IMAGE: Array[Vector2] = [
	Vector2(120, 300),
	Vector2(120, 390),
	Vector2(190, 410),
	Vector2(210, 320),
]

## Safe point (image px, 05 §6): robot never enters
## safe_zone_radius around it and never fires into it; player
## respawns here with full health, progress untouched.
const SAFE_POINT_IMAGE := Vector2(265, 345)

## Where the patrol starts (image px), away from the safe point.
const START_POINT_IMAGE := Vector2(120, 300)
