## The picture of an item: held by a player, shown on a table, or lying on the floor.
class_name ItemSprite
extends AnimatedSprite2D

const EMPTY := "clear"

var item_name := EMPTY

func show_item(new_item_name: String) -> void:
	item_name = new_item_name
	# Items without art yet are invisible, but keep their name.
	animation = item_name if sprite_frames.has_animation(item_name) else EMPTY
