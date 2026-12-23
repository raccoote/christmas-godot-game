## Santa waits outside on his motorcycle. Without a cookie or milk now and then he gets impatient and
## honks, which wakes the whole house. Once every present is delivered, he drives everyone home.
class_name Santa
extends Interactable

const HONK_LOUDNESS := 20000.0
const HONK_STRENGTH := 4.0
const PATIENCE_AFTER_HONK := 0.4
const HONK_POSE_TIME := 1.5

@export var patience_time := 80.0  # seconds from full to honking

var patience := 1.0
var honk_time := 0.0

@onready var house := Level.current as House
@onready var mistletoe := house.get_node_or_null("Mistletoe")
@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var motorcycle: AnimatedSprite2D = $Motorcycle
@onready var thought: Label = $Thought

func get_prompt(player: Player) -> String:
	if player.held_item in ItemSprite.TREATS:
		return "Feed Santa"
	if not house.is_everything_delivered():
		return ""
	return "Drive home" if _is_everyone_here() else "Wait for your buddy"

func interact(player: Player) -> void:
	if player.held_item in ItemSprite.TREATS:
		player.clear_item()
		patience = 1.0
		Sound.play("santa_eat", global_position)
	elif mistletoe != null and not mistletoe.kissed:
		var lines := PackedStringArray()
		lines.append("Santa: Wait, you forgot to kiss under the mistletoe! Go, its for good luck!")
		Level.current.dialogue.say(lines)
		return
	elif _is_everyone_here():
		house.leave()

func _physics_process(delta: float) -> void:
	if not house.running:
		return
	honk_time -= delta
	patience -= delta / patience_time
	if patience <= 0.0:
		_honk()
	var honking := honk_time > 0.0
	anim.play_pose("honk" if honking else "idle")
	motorcycle.play("motorcycle_honk" if honking else "motorcycle_idle")
	if honking:
		thought.text = "HOOONK!"
	elif house.is_everything_delivered():
		thought.text = "Hop on!"
	else:
		thought.text = "I want a cookie..." if patience < 0.35 else ""

func _honk() -> void:
	patience = PATIENCE_AFTER_HONK
	honk_time = HONK_POSE_TIME
	Sound.play("honk")
	house.make_noise(global_position, HONK_LOUDNESS, HONK_STRENGTH)

func _is_everyone_here() -> bool:
	return house.get_players().all(func(player: Player) -> bool: return overlaps_body(player))
