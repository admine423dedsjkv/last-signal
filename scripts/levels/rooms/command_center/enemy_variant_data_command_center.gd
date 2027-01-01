extends RefCounted
## Last Signal — command_center explorer variant data (director msg 1626:
## every room has its own patrol robot, whole team).
##
## «فرمانده» — Bridge guardian, inert in mission 5 (03 §6 decision 10, writer C-24 silence): silent body near the transmit console, never patrols/chases/attacks. Zero speed/damage/vision are deliberate; difficulty test asserts inertness instead of the active bands.
## Numbers from docs/team/03 §7 inside the 04 §5 difficulty caps;
## scripts/tests/test_enemy_difficulty.gd asserts effective values.
## Balance changes belong here, never hard-coded in robot logic.

const VARIANT := {
	"variant_name_fa": "فرمانده",
	"speed": 0.0,
	"max_health": 60.0,
	"damage": 0.0,
	"vision_range": 0.0,
	"attack_range_min": 60.0,
	"attack_range_max": 430.0,
	"telegraph_time": 0.8,
	"attack_cooldown_min": 2.6,
	"attack_cooldown_max": 2.6,
	"bolt_speed": 300.0,
	"special_power": "none_inert",
	"limitation": "fully_inert",
	"retreat_health_ratio": 0.0,
	"safe_zone_radius": 140.0,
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
	Vector2(880, 285),
]

## Safe point (image px, 05 §6): robot never enters
## safe_zone_radius around it and never fires into it; player
## respawns here with full health, progress untouched.
const SAFE_POINT_IMAGE := Vector2(820, 230)

## Where the patrol starts (image px), away from the safe point.
const START_POINT_IMAGE := Vector2(880, 285)
