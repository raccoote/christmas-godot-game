## A place that stores one item, like a tabletop. Players standing in the area can take it or put one down.
class_name ItemSpot
extends Area2D

@export var item_to_be_given := ItemSprite.EMPTY
@export var display: ItemSprite

func _ready() -> void:
	display.show_item(item_to_be_given)

## Moves the item between the player and this spot. Fails if both or neither have one.
func interact(player: Player) -> bool:
	var spot_has_item := item_to_be_given != ItemSprite.EMPTY
	if spot_has_item == player.has_item():
		return false
	var players_item := player.held_item
	player.hold_item(item_to_be_given)
	item_to_be_given = players_item
	display.show_item(item_to_be_given)
	return true
