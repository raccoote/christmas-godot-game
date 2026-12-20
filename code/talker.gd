## Somebody to talk to. Write the lines as "Name: text".
class_name Talker
extends Interactable

@export_multiline var lines: PackedStringArray
## Replace the normal lines once every house is finished. Optional.
@export_multiline var lines_after_finish: PackedStringArray

func get_prompt(_player: Player) -> String:
	return "Talk"

func interact(_player: Player) -> void:
	var finished := Game.is_everything_finished() and not lines_after_finish.is_empty()
	Level.current.dialogue.say(lines_after_finish if finished else lines)
