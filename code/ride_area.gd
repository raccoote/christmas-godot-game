## The part of a Roomba that players use to get on it.
class_name RideArea
extends Interactable

@onready var roomba: Roomba = get_parent()

func get_prompt(player: Player) -> String:
	return "Ride" if roomba.rider == null and player.ride == null else ""

func interact(player: Player) -> void:
	player.get_on(roomba)
