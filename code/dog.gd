## Patrols the house. Barks at any player it sees, which wakes up everyone. Strange noises distract it.
class_name Dog
extends Patroller

const BARK_LOUDNESS := 20000.0
const BARK_STRENGTH := 4.0
const QUIETEST_NOISE := 0.15  # it ignores anything below this

@export var bark_time := 1.6
@export var bark_pause := 5.0  # it doesn't bark again this soon
@export var sniff_time := 2.5

var bark_left := 0.0
var pause_left := 0.0
var sniff_left := 0.0
var distracted := false

@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var vision: VisionCone = $VisionCone

func _ready() -> void:
	vision.visible = false
	add_to_group("noise_listeners")

func hear_noise(noise_origin: Vector2, loudness: float, strength: float) -> void:
	var heard := strength * (1.0 - global_position.distance_to(noise_origin) / loudness)
	if heard >= QUIETEST_NOISE and bark_left <= 0.0 and strength < BARK_STRENGTH:
		walk_to(noise_origin)
		distracted = true

func _physics_process(delta: float) -> void:
	pause_left -= delta
	var player := vision.find_player(facing)
	vision.look(facing, player != null)
	if bark_left > 0.0:
		bark_left -= delta
		anim.play_pose("bark")
		thought.text = "WOOF!"
	elif player != null and pause_left <= 0.0:
		_bark_at(player)
	elif sniff_left > 0.0:
		sniff_left -= delta
		anim.look(facing)
		thought.text = "?"
	else:
		_walk(delta)

func _walk(delta: float) -> void:
	thought.text = "?" if distracted else ""
	if distracted and not is_walking():
		distracted = false
		sniff_left = sniff_time
		return
	patrol(delta)
	anim.walk(facing)

func _bark_at(player: Player) -> void:
	facing = global_position.direction_to(player.global_position)
	bark_left = bark_time
	pause_left = bark_time + bark_pause
	Sound.play("bark", global_position)
	# The noise comes from the player, so that is where the sleepers will look.
	Level.current.make_noise(player.global_position, BARK_LOUDNESS, BARK_STRENGTH)
