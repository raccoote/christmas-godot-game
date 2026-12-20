## Something players use with their action button while standing in its area.
class_name Interactable
extends Area2D

func _ready() -> void:
	add_to_group("interactables")

## Override: what the action button does for this player right now. Empty = nothing.
func get_prompt(_player: Player) -> String:
	return ""

## Override: only called while the prompt isn't empty.
func interact(_player: Player) -> void:
	pass
