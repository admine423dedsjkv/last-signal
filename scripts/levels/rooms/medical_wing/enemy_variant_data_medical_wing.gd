extends RefCounted
## Last Signal — medical_wing explorer variant data (director msg 1626:
## every room has its own patrol robot, whole team).
##
## «پرستار» — Damaged medical unit, mission-1 tutorial encounter: close-range shock only, stutter freeze the player slips past. Player has the armed medical copy, but numbers stay gentle.
## Numbers from docs/team/03 §7 inside the 04 §5 difficulty caps;
## scripts/tests/test_enemy_difficulty.gd asserts effective values.
## Balance changes belong here, never hard-coded in robot logic.

const VARIANT := {
	"variant_name_fa": "پرستار",
	"speed": 95.0,
	"max_health": 40.0,
	"damage": 6.0,
	"vision_range": 260.0,
	"attack_range_min": 60.0,
	"attack_range_max": 110.0,
	"telegraph_time": 0.7,
	"attack_cooldown_min": 2.2,
	"attack_cooldown_max": 2.6,
	"bolt_speed": 300.0,
	"special_power": "shock_push",
	"limitation": "broken_turn_stutter",
	"retreat_health_ratio": 0.35,
	"safe_zone_radius": 100.0,
	"adaptation_cooldown_multiplier": 1.0,
	"dodge_chance": 0.0,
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
	Vector2(400, 470),
	Vector2(400, 540),
	Vector2(520, 560),
	Vector2(560, 480),
	Vector2(520, 450),
]

## Safe point (image px, 05 §6): robot never enters
## safe_zone_radius around it and never fires into it; player
## respawns here with full health, progress untouched.
const SAFE_POINT_IMAGE := Vector2(475, 503)

## Where the patrol starts (image px), away from the safe point.
const START_POINT_IMAGE := Vector2(560, 480)
