extends RefCounted
## Last Signal — central_corridor explorer variant data (combat sprint).
##
## «گشت‌زن» is the corridor's own explorer unit. The player has no gun
## in this room, so every number sits in the gunless-room band from
## docs/team/04-coder.md §5.2 rule 7 (speed <= 128, damage <= 8,
## telegraph >= 0.6 s), well inside the general difficulty caps.
## Balance changes belong here, never hard-coded in the robot logic;
## scripts/tests/test_enemy_difficulty.gd asserts the caps on these
## effective values.

const VARIANT := {
	"variant_name_fa": "گشت‌زن",
	"speed": 110.0,
	"max_health": 60.0,
	"damage": 8.0,
	"vision_range": 360.0,
	"attack_range_min": 70.0,
	"attack_range_max": 340.0,
	"telegraph_time": 0.7,
	"attack_cooldown_min": 1.8,
	"attack_cooldown_max": 2.4,
	"bolt_speed": 360.0,
	"special_power": "hears_radar_pulse",
	"limitation": "fixed_patrol_route_cannot_pass_doors",
	"retreat_health_ratio": 0.0,
	"safe_zone_radius": 90.0,
	# Effective-value multipliers: this variant has no adaptive brain
	# speeding it up, so the table values ARE the effective values.
	"adaptation_cooldown_multiplier": 1.0,
	"dodge_chance": 0.0,
	"dodge_cooldown": 1.2,
	"player_has_gun": false,
	"first_shot_delay": 1.2,
	"lose_player_time": 2.5,
	"invulnerability_time": 0.8,
	"respawn_invulnerability_time": 2.0,
}

## Fixed, predictable patrol route in image px (world = image x 3):
## west arm -> centre lane (south of the spawn safe zone) -> east
## arm -> far east -> back -> north lobe -> centre -> south lobe ->
## centre -> west arm. Every waypoint and leg stays on corridor
## floor, outside the solid islands, and never crosses a door span:
## the route is the limitation the player learns and exploits.
const PATROL_POINTS_IMAGE: Array[Vector2] = [
	Vector2(360, 382),
	Vector2(520, 382),
	Vector2(664, 382),
	Vector2(800, 360),
	Vector2(950, 360),
	Vector2(800, 360),
	Vector2(664, 360),
	Vector2(664, 212),
	Vector2(664, 360),
	Vector2(652, 382),
	Vector2(652, 522),
	Vector2(652, 382),
	Vector2(520, 382),
]

## Spawn safe point (image px): the canonical corridor spawn. The
## patrol robot never enters safe_zone_radius around it and never
## fires into it, so respawning here is always a breather.
const SAFE_POINT_IMAGE := Vector2(520, 350)

## Where the patrol starts (image px): east arm, away from spawn.
const START_POINT_IMAGE := Vector2(800, 360)
