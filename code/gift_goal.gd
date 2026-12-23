## The Christmas tree inside a house. Presents brought here count as delivered and stay next to it.
class_name GiftGoal
extends Interactable

const ITEM_SCENE: PackedScene = preload("res://scenes/item.tscn")

## Where the presents go, relative to this node: the first one, then one step further each time.
@export var first_gift := Vector2(-90.0, 30.0)
@export var gift_step := Vector2(60.0, 0.0)
## Maximum number of presents this tree can hold.
@export var capacity := 3

var gift_count := 0

func get_prompt(player: Player) -> String:
	if not ItemSprite.is_gift(player.held_item):
		return ""
	if gift_count >= capacity:
		return "This tree is full!"
	return "Deliver"

func interact(player: Player) -> void:
	if gift_count >= capacity:
		return
	place_gift(player.held_item)
	player.clear_item()

func place_gift(item_name: String) -> void:
	if gift_count >= capacity:
		return
	var gift: ItemSprite = ITEM_SCENE.instantiate()
	gift.position = first_gift + gift_step * gift_count
	add_child(gift)
	gift.show_item(item_name)
	gift.offset.y = -FloorItems.ITEM_BASE_OFFSET / gift.scale.y
	gift_count += 1
	(Level.current as House).deliver_present()
