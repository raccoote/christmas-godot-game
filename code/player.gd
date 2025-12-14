extends CharacterBody2D

@export var speed: float = 300.0
@export var character_id: int = 1  # choose sprite set 1–27
@export var player_index: int = 1  # 1,2,3,4 players
@onready var item: AnimatedSprite2D = $Item

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
var locked := false
var item_animation := "clear"
var lock_timer := 0.0
var inventory: Array[String] = []

func _ready() -> void:
	clear_inventory()
	
func clear_inventory() -> void:
	inventory.clear()
	item.animation = "clear"
	
func _physics_process(delta: float) -> void:
	if locked:
		lock_timer -= delta
		if lock_timer <= 0.0:
			locked = false
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if item_animation != item.animation:
		item.animation = item_animation
	var dir := get_player_input()
	velocity = dir * speed
	_update_animation(dir)
	move_and_slide()
	_update_depth()
	
func give_item(
	item_name: String,
	lock_seconds: float = 0.0,
	override_animation: String = "",
	face_dir: int = 0,
	change_item_immediately : bool = false)-> void:
		if item_name == "clear" :
			clear_inventory()
		if item.sprite_frames.has_animation(item_name):
			item_animation = item_name
			if change_item_immediately:
				item.animation = item_name
		if lock_seconds > 0.0:
			locked = true
			lock_timer = lock_seconds
		if override_animation != "" and anim.sprite_frames.has_animation(override_animation):
			anim.play(override_animation)
		if face_dir != 0:
			anim.flip_h = face_dir < 0

func _update_depth() -> void:
	z_index = int(position.y)
	item.z_index = int(position.y) + 600
	
func get_player_input() -> Vector2:
	var prefix := "p" + str(player_index) + "_"

	var dir := Vector2.ZERO
	dir.x = Input.get_action_strength(prefix + "right") - Input.get_action_strength(prefix + "left")
	dir.y = Input.get_action_strength(prefix + "down") - Input.get_action_strength(prefix + "up")
	return dir.normalized()

func _update_animation(dir: Vector2) -> void:
	var base := str(character_id)

	if dir == Vector2.ZERO:
		anim.play("idle_" + base)
		return

	if abs(dir.x) < 0.5:
		if dir.y < 0:
			anim.play("up_" + base)
		elif dir.y > 0:
			anim.play("down_" + base)
	else:
		anim.play("right_" + base)
		anim.flip_h = dir.x < 0
