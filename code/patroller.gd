## A walker that visits its waypoints in order, forever.
class_name Patroller
extends Walker

@export var waypoints: Array[Marker2D] = []

var next_waypoint := 0

func patrol(delta: float) -> void:
	if Level.current.walk_grid == null or waypoints.is_empty():
		return
	if not is_walking():
		walk_to(waypoints[next_waypoint].global_position)
		next_waypoint = (next_waypoint + 1) % waypoints.size()
	follow_route(walk_speed * delta)
