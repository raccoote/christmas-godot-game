## In the last house Santa helps. He really does bring a present to the tree. He is just not quiet about it.
class_name SantaHelper
extends Walker

enum State { WAITING, GOING_IN, LAUGHING, GOING_OUT }

const LAUGH_TIME := 2.0

@export var first_visit_after := 35.0
@export var time_between_visits := 50.0
@export var visits := 2
@export var gift_goal: GiftGoal
@export var gift := "gift3"
@export var laugh_loudness := 1500.0
@export var laugh_strength := 0.9

var state := State.WAITING
var time_left := 0.0

@onready var house := Level.current as House
@onready var home := global_position
@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var item: ItemSprite = $Item

func _ready() -> void:
	time_left = first_visit_after

func _physics_process(delta: float) -> void:
	if not house.running:
		return
	visible = state != State.WAITING
	time_left -= delta
	if is_walking():
		follow_route(walk_speed * delta)
		anim.walk(facing)
	elif time_left <= 0.0:
		_choose_next_step()

func _choose_next_step() -> void:
	match state:
		State.WAITING when visits > 0 and not house.is_everything_delivered():
			visits -= 1
			item.show_item(gift)
			thought.text = "Let me help!"
			walk_to(gift_goal.global_position + Vector2(0.0, 60.0))
			state = State.GOING_IN
		State.GOING_IN:
			if not house.is_everything_delivered():
				gift_goal.place_gift(gift)
			item.show_item(ItemSprite.EMPTY)
			thought.text = "HO HO HO!"
			anim.play_pose("laugh")
			Sound.play("ho_ho_ho", global_position)
			house.make_noise(global_position, laugh_loudness, laugh_strength)
			time_left = LAUGH_TIME
			state = State.LAUGHING
		State.LAUGHING:
			thought.text = "Oops..."
			walk_to(home)
			state = State.GOING_OUT
		State.GOING_OUT:
			thought.text = ""
			time_left = time_between_visits
			state = State.WAITING
