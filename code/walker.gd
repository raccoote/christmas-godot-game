## Anything that walks around by itself: sleepers, the dog, the robot vacuum and Santa.
class_name Walker
extends Node2D

@export var walk_speed := 180.0

var facing := Vector2.DOWN
var route: PackedVector2Array = []

@onready var thought: Label = $Thought

func walk_to(target: Vector2) -> void:
	route = Level.current.walk_grid.get_route(global_position, target)

func is_walking() -> bool:
	return not route.is_empty()

func follow_route(distance: float, turn := true) -> void:
	if turn and is_walking() and global_position != route[0]:
		facing = global_position.direction_to(route[0])
	while is_walking():
		var distance_to_point := global_position.distance_to(route[0])
		if distance_to_point > distance:
			global_position = global_position.move_toward(route[0], distance)
			return
		global_position = route[0]
		distance -= distance_to_point
		route.remove_at(0)
