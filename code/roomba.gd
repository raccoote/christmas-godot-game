## A robot vacuum on a fixed round. Beeps loudly when it bumps into a player, but can also be ridden.
class_name Roomba
extends Patroller

const RIDER_OFFSET := Vector2(0.0, 1.0)  # keeps the rider in front of it

@export var bump_distance := 62.0
@export var beep_loudness := 800.0
@export var beep_strength := 0.45
@export var beep_time := 1.2

var rider: Player
var beep_left := 0.0

@onready var body: AnimatedSprite2D = $Body
@onready var ride_area: RideArea = $RideArea

func _physics_process(delta: float) -> void:
	beep_left -= delta
	body.play("roomba_beep" if beep_left > 0.0 else "roomba_clean")
	thought.text = "BEEP!" if beep_left > 0.0 else ""
	if beep_left > 0.0:
		return
	patrol(delta)
	if rider != null:
		rider.global_position = (global_position + RIDER_OFFSET).round()
		return
	for player in Level.current.get_players():
		if global_position.distance_to(player.global_position) < bump_distance and player.can_be_noticed():
			_beep()

func _beep() -> void:
	beep_left = beep_time
	Sound.play("roomba_beep", global_position)
	Level.current.make_noise(global_position, beep_loudness, beep_strength)
