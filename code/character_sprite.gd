## Walking and idle animations, shared by the players and the NPC.
class_name CharacterSprite
extends AnimatedSprite2D

@export var character_id := 1  # sprite set, 1-27

func walk(direction: Vector2, fast := false) -> void:
	speed_scale = 1.5 if fast and direction != Vector2.ZERO else 1.0
	play(_pose(direction))

## Stands still while looking in a direction.
func look(direction: Vector2) -> void:
	walk(direction)
	stop()

func _pose(direction: Vector2) -> String:
	var pose := "idle"
	if absf(direction.x) >= 0.5:
		pose = "right"
		flip_h = direction.x < 0.0
	elif direction != Vector2.ZERO:
		pose = "up" if direction.y < 0.0 else "down"
	return "%s_%d" % [pose, character_id]
