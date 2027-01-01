extends RefCounted
## Last Signal — central_corridor patrol brain (combat sprint).
##
## The «گشت‌زن» brain is deliberately NOT adaptive: it walks a fixed
## route through the three corridor arms, pauses and scans at each
## waypoint, investigates a heard radar pulse, and gives up the chase
## quickly once line of sight breaks. Predictability is the variant's
## limitation (docs/team/03 §6, 04 §5): the player learns the route
## and slips past. This file is the corridor's own copy — no other
## room's brain is referenced (absolute room separation).

const VariantData := preload("res://scripts/levels/rooms/central_corridor/enemy_variant_data_central_corridor.gd")
const MAP_SCALE := 3.0

## Seconds paused (scanning) at each patrol waypoint.
const WAYPOINT_PAUSE := 1.4
## Close enough to a waypoint to count as arrived (world px).
const ARRIVE_RADIUS := 18.0

var _points: Array[Vector2] = []
var _index: int = 0
var _pause_left: float = 0.0


func _init() -> void:
	for p in VariantData.PATROL_POINTS_IMAGE:
		_points.append(p * MAP_SCALE)


func patrol_points() -> Array[Vector2]:
	return _points.duplicate()


func current_target() -> Vector2:
	return _points[_index]


func waypoint_index() -> int:
	return _index


func is_paused() -> bool:
	return _pause_left > 0.0


## Advance the patrol. Returns the world-space point to walk toward,
## or the robot's own position while scanning at a waypoint.
func patrol_goal(robot_pos: Vector2, delta: float) -> Vector2:
	if _pause_left > 0.0:
		_pause_left = maxf(_pause_left - delta, 0.0)
		return robot_pos
	if robot_pos.distance_to(_points[_index]) <= ARRIVE_RADIUS:
		_index = (_index + 1) % _points.size()
		_pause_left = WAYPOINT_PAUSE
		return robot_pos
	return _points[_index]


## Resume the route from the waypoint nearest to the robot (used
## after a chase or an investigation ends).
func resume_nearest(robot_pos: Vector2) -> void:
	var best := 0
	var best_dist := INF
	for i in _points.size():
		var d := robot_pos.distance_squared_to(_points[i])
		if d < best_dist:
			best_dist = d
			best = i
	_index = best
	_pause_left = 0.0


## Nearest patrol waypoint to an arbitrary point — the investigation
## target when a radar pulse is heard from outside the corridor
## floor (the robot never leaves its room to chase a sound).
func nearest_point(to: Vector2) -> Vector2:
	var best := _points[0]
	var best_dist := INF
	for p in _points:
		var d := to.distance_squared_to(p)
		if d < best_dist:
			best_dist = d
			best = p
	return best
