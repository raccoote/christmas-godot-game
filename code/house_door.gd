## The front door of a house in the village. Entering it starts that level.
class_name HouseDoor
extends Interactable

@export var level_id := "house_1"
@export var house_name := "House"

@onready var sign_label: Label = $Sign

func _ready() -> void:
	super()
	var stars: int = Game.stars.get(level_id, 0)
	sign_label.text = "%s\n%s" % [house_name, "★".repeat(stars) + "☆".repeat(3 - stars) if _is_open() else "Locked"]
	sign_label.add_theme_font_override("font", load("res://fonts/seguisym.ttf"))

func get_prompt(_player: Player) -> String:
	return "Enter" if _is_open() else "Locked"

func interact(_player: Player) -> void:
	if _is_open():
		Sound.play("door")
		Game.play_level(level_id)
	else:
		Sound.play("locked")

func _is_open() -> bool:
	return Game.is_unlocked(level_id)
