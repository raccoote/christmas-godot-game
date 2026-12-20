## Hides one player whose feet are inside the rectangle. Anyone else who squeezes in stays visible.
class_name HideSpot
extends Area2D

var occupant: Player

@onready var shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("hide_spots")

func get_area() -> Rect2:
	var size: Vector2 = (shape.shape as RectangleShape2D).size
	return Rect2(shape.global_position - size * 0.5, size)

func _physics_process(_delta: float) -> void:
	var area := get_area()
	if occupant != null and not area.has_point(occupant.global_position):
		occupant.hide_spot = null
		occupant = null
	if occupant != null:
		return
	for player in Level.current.get_players():
		if player.hide_spot == null and area.has_point(player.global_position):
			occupant = player
			player.hide_spot = self
			Sound.play("hide", global_position)
			return
