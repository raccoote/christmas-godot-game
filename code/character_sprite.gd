## Plays "<pose>_<character_id>", for example "right_4". Shared by players, sleepers, the dog and Santa.
## Poses without their own animation yet (sleep, dizzy, bark) fall back to "idle".
class_name CharacterSprite
extends AnimatedSprite2D

@export var character_id := 1

func walk(direction: Vector2, fast := false) -> void:
	speed_scale = 1.5 if fast and direction != Vector2.ZERO else 1.0
	if absf(direction.x) >= 0.5:
		flip_h = direction.x < 0.0
		play_pose("right")
	elif direction != Vector2.ZERO:
		play_pose("up" if direction.y < 0.0 else "down")
	else:
		play_pose("idle")

## Stands still while looking in a direction.
func look(direction: Vector2) -> void:
	walk(direction)
	stop()

func play_pose(pose: String) -> void:
	var animation_name := "%s_%d" % [pose, character_id]
	play(animation_name if sprite_frames.has_animation(animation_name) else "idle_%d" % character_id)
