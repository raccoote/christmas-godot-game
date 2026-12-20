## A place that stores one item, like a tabletop. Players standing in the area can take it or put one down.
class_name ItemSpot
extends Interactable

@export var item_to_be_given := ItemSprite.EMPTY
@export var display: ItemSprite

func _ready() -> void:
	super()
	display.show_item(item_to_be_given)

## Nothing happens if both or neither have an item.
func get_prompt(player: Player) -> String:
	var spot_has_item := item_to_be_given != ItemSprite.EMPTY
	if spot_has_item == player.has_item():
		return ""
	return "Take" if spot_has_item else "Put down"

func interact(player: Player) -> void:
	var players_item := player.held_item
	player.hold_item(item_to_be_given)
	item_to_be_given = players_item
	display.show_item(item_to_be_given)
	if player.has_item():
		Sound.play("pick_up", global_position)
	else:
		player.make_put_down_noise()
