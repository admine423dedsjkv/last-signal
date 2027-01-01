extends RefCounted
## Last Signal — engine_room explorer variant data (director msg 1626:
## every room has its own patrol robot, whole team).
##
## «کوره» — Heavy engineering unit: dormant until power/guide activation, heat shield front, heat wave close, bolt at range. Engine player copy is unarmed, so gunless band (damage 8).
## Numbers from docs/team/03 §7 inside the 04 §5 difficulty caps;
## scripts/tests/test_enemy_difficulty.gd asserts effective values.
## Balance changes belong here, never hard-coded in robot logic.

const VARIANT := {
	"variant_name_fa": "کوره",
	"speed": 92.0,
	"max_health": 80.0,
	"damage": 8.0,
	"vision_range": 300.0,
	"attack_range_min": 70.0,
	"attack_range_max": 300.0,
	"telegraph_time": 0.65,
	"attack_cooldown_min": 2.0,
	"attack_cooldown_max": 2.6,
	"bolt_speed": 360.0,
	"special_power": "heat_shield_wave",
	"limitation": "power_dependent_slow",
	"retreat_health_ratio": 0.25,
	"safe_zone_radius": 110.0,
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
	Vector2(829, 515),
	Vector2(885, 515),
	Vector2(885, 545),
	Vector2(829, 545),
]

## Safe point (image px, 05 §6): robot never enters
## safe_zone_radius around it and never fires into it; player
## respawns here with full health, progress untouched.
const SAFE_POINT_IMAGE := Vector2(772, 456)

## Where the patrol starts (image px), away from the safe point.
const START_POINT_IMAGE := Vector2(829, 515)
