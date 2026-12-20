## Changes the volume of one audio bus: "Music" or "Sfx".
class_name VolumeSlider
extends HSlider

@export var bus := "Music"

func _ready() -> void:
	max_value = 1.0
	step = 0.05
	value = Game.get_volume(bus)
	value_changed.connect(func(new_value: float) -> void: Game.set_volume(bus, new_value))
