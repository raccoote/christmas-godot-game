## A machine that makes noise while it is on, like a TV or a washing machine. It slowly wakes up people
## nearby, who then come and switch it off. Good for luring someone out of their bedroom.
class_name Device
extends Lamp

const NOISE_INTERVAL := 0.5

## Plays the animations "<name>_on" and "<name>_off" and the sound "<name>".
@export var device_name := "tv"
@export var loudness := 750.0
@export var strength := 0.12

var time_to_noise := 0.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	super()
	add_to_group("devices")

func set_on(is_on: bool) -> void:
	super(is_on)
	$AnimatedSprite2D.play(device_name + ("_on" if on else "_off"))

func _physics_process(delta: float) -> void:
	time_to_noise -= delta
	if on and time_to_noise <= 0.0:
		time_to_noise = NOISE_INTERVAL
		Sound.play(device_name, global_position)
		Level.current.make_noise(global_position, loudness, strength)
