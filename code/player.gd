extends CharacterBody2D

@export var speed: float = 300.0
@export var character_id: int = 1  # choose sprite set 1–27
@export var player_index: int = 1  # 1,2,3,4 players
@export_range(0.0, 1000.0, 1.0) var interaction_range: float = 120.0
@onready var item: AnimatedSprite2D = $Item

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
var locked := false
var item_animation := "clear"
var lock_timer := 0.0
var held_item := "clear"

func _ready() -> void:
	add_to_group("players")
	clear_inventory()
	
func clear_inventory() -> void:
	held_item = "clear"
	item_animation = "clear"
	item.animation = "clear"
	
func _physics_process(delta: float) -> void:
	if locked:
		lock_timer -= delta
		if lock_timer <= 0.0:
			locked = false
		velocity = Vector2.ZERO
		move_and_slide()
		_snap_to_pixel_grid()
		return
	if item_animation != item.animation:
		item.animation = item_animation
	var dir := get_player_input()
	velocity = dir * speed
	_update_animation(dir)
	move_and_slide()
	_snap_to_pixel_grid()
	_update_depth()
	if Input.is_action_just_pressed("p%d_action" % player_index):
		_handle_interaction()
	
func give_item(
	item_name: String,
	lock_seconds: float = 0.0,
	override_animation: String = "",
	face_dir: int = 0,
	change_item_immediately : bool = false)-> void:
	if item_name == "clear":
		clear_inventory()
	else:
		held_item = item_name
		item_animation = item_name if item.sprite_frames.has_animation(item_name) else "clear"
		if change_item_immediately:
			item.animation = item_animation
	if lock_seconds > 0.0:
		locked = true
		lock_timer = lock_seconds
	if override_animation != "" and anim.sprite_frames.has_animation(override_animation):
		anim.play(override_animation)
	if face_dir != 0:
		anim.flip_h = face_dir < 0

func has_item() -> bool:
	return held_item != "clear"

func _handle_interaction() -> void:
	if _give_item_to_teammate():
		return
	for interaction in get_tree().get_nodes_in_group("item_interactions"):
		if interaction.players_inside.has(self) and interaction.interact(self):
			return

func _give_item_to_teammate() -> bool:
	if not has_item():
		return false
	var nearest_teammate: Node2D
	var nearest_distance := interaction_range
	for candidate in get_tree().get_nodes_in_group("players"):
		if candidate == self or not candidate is Node2D:
			continue
		if not candidate.has_method("has_item") or candidate.call("has_item"):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_teammate = candidate
	if nearest_teammate == null:
		return false
	nearest_teammate.call("give_item", held_item, 0.0, "", 0, true)
	clear_inventory()
	return true

func _update_depth() -> void:
	z_index = int(position.y)
	item.z_index = int(position.y) + 600

func _snap_to_pixel_grid() -> void:
	global_position = global_position.round()
	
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
