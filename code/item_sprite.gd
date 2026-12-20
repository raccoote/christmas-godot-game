## The picture of an item: held by a player, shown on a table, or lying on the floor.
class_name ItemSprite
extends AnimatedSprite2D

const EMPTY := "clear"
const BIG_GIFT := "big_gift"  # takes two to carry quickly
const TREATS: Array[String] = ["cookie", "milk", "hot_chocolate"]  # what Santa eats

var item_name := EMPTY
var flying := false  # thrown and not landed yet

static func is_gift(any_item_name: String) -> bool:
	return any_item_name.contains("gift")

func show_item(new_item_name: String) -> void:
	item_name = new_item_name
	# Items without art yet are invisible, but keep their name.
	animation = item_name if sprite_frames.has_animation(item_name) else EMPTY
