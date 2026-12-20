## A light players can switch on and off. Players standing in the dark are harder to see.
class_name Lamp
extends Interactable

@export var on := true
@export var switchable := true
@export var radius := 260.0
@export var color := Color("ffcf8a")

@onready var light: PointLight2D = $Light

func _ready() -> void:
	super()
	add_to_group("lamps")
	light.color = color
	light.texture_scale = radius * 2.0 / light.texture.get_width()
	set_on(on)

func set_on(is_on: bool) -> void:
	on = is_on
	light.visible = on

func lights_up(point: Vector2) -> bool:
	return on and light.global_position.distance_to(point) < radius and Level.current.is_clear(light.global_position, point, Level.WALL_MASK)

func get_prompt(_player: Player) -> String:
	if not switchable:
		return ""
	return "Switch off" if on else "Switch on"

func interact(_player: Player) -> void:
	Sound.play("switch", global_position)
	set_on(not on)
