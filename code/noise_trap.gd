## Makes a noise when a player steps on it: creaky floorboards, squeaky toys, LEGO bricks.
class_name NoiseTrap
extends Area2D

const COOLDOWN := 0.8

@export var sound_name := "creak"
@export var loudness := 800.0
@export var strength := 0.3

var cooldown_left := 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	cooldown_left -= delta

func _on_body_entered(body: Node2D) -> void:
	if cooldown_left > 0.0 or not body is Player:
		return
	cooldown_left = COOLDOWN
	Sound.play(sound_name, global_position)
	Level.current.make_noise(global_position, loudness, strength)
