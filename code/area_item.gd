extends Area2D

@export var item_to_be_given := ""

var players_inside: Array[CharacterBody2D] = []
var item_display: AnimatedSprite2D

func _ready() -> void:
	add_to_group("item_interactions")
	_find_item_display()
	_update_item_display()

func interact(player: Node) -> bool:
	if not player.has_method("has_item"):
		return false
	if item_to_be_given == "clear":
		if not player.call("has_item"):
			return false
		item_to_be_given = str(player.get("held_item"))
		player.call("clear_inventory")
	else:
		if player.call("has_item"):
			return false
		player.call("give_item", item_to_be_given, 0.0, "", 0, true)
		item_to_be_given = "clear"
	_update_item_display()
	return true

func _find_item_display() -> void:
	var closest_distance := INF
	for sibling in get_parent().get_children():
		if sibling is AnimatedSprite2D:
			var distance := global_position.distance_to(sibling.global_position)
			if distance < closest_distance:
				closest_distance = distance
				item_display = sibling

func _update_item_display() -> void:
	if item_display == null:
		return
	var animation := item_to_be_given if item_display.sprite_frames.has_animation(item_to_be_given) else "clear"
	if item_display.sprite_frames.has_animation(animation):
		item_display.animation = animation

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.is_in_group("players") and body not in players_inside:
		players_inside.append(body)

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		players_inside.erase(body)
