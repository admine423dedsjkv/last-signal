extends RefCounted
## Last Signal — communications explorer variant data (director msg 1626:
## every room has its own patrol robot, whole team).
##
## «پارازیت» — Comms unit, gunless room: jamming pulse every 6s with long work window, slows far from machine banks. Safe point at the open west entry.
## Numbers from docs/team/03 §7 inside the 04 §5 difficulty caps;
## scripts/tests/test_enemy_difficulty.gd asserts effective values.
## Balance changes belong here, never hard-coded in robot logic.

const VARIANT := {
	"variant_name_fa": "پارازیت",
	"speed": 110.0,
	"max_health": 50.0,
	"damage": 8.0,
	"vision_range": 360.0,
	"attack_range_min": 90.0,
	"attack_range_max": 380.0,
	"telegraph_time": 0.65,
	"attack_cooldown_min": 2.0,
	"attack_cooldown_max": 2.6,
	"bolt_speed": 350.0,
	"special_power": "jamming_pulse",
	"limitation": "machine_bank_tether",
	"retreat_health_ratio": 0.35,
	"safe_zone_radius": 100.0,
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
	Vector2(1120, 285),
	Vector2(1150, 360),
	Vector2(1120, 435),
	Vector2(1085, 360),
]

## Safe point (image px, 05 §6): robot never enters
## safe_zone_radius around it and never fires into it; player
## respawns here with full health, progress untouched.
const SAFE_POINT_IMAGE := Vector2(1045, 352)

## Where the patrol starts (image px), away from the safe point.
const START_POINT_IMAGE := Vector2(1150, 360)
