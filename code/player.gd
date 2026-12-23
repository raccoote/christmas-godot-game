class_name Player
extends CharacterBody2D

const FOOTSTEP_TIME := 0.3
const DIZZY_TIME := 1.3
const CAUGHT_TIME := 2.0   # caught: flicker in place, then level fails after this long
const BIG_GIFT_SPEED := 0.4      # share of the walking speed when carrying a big present alone
const HIDDEN_OPACITY := 0.45
const SAFE_TIME := 4.0           # nobody notices a player who was just caught

# Loudness is how far away a noise can be heard, strength how much it wakes a sleeper right next to it.
const FOOTSTEP_LOUDNESS := 450.0
const FOOTSTEP_STRENGTH := 0.1
const PUT_DOWN_LOUDNESS := 700.0
const PUT_DOWN_STRENGTH := 0.3
const THROW_LOUDNESS := 900.0
const THROW_STRENGTH := 0.5
const BUMP_LOUDNESS := 900.0
const BUMP_STRENGTH := 0.6

@export var walk_speed := 300.0
@export var sprint_speed := 600.0
@export var character_id := 1  # sprite set, 1-27
@export var player_index := 1  # picks the input actions: p1_up, p2_up, ...
@export_range(0.0, 1000.0, 1.0) var interaction_range := 170.0

var held_item: String:
	get: return item.item_name
var facing := Vector2.DOWN
var sprinting := false
var subpixel_remainder := Vector2.ZERO
var time_to_footstep := 0.0
var dizzy_left := 0.0
var safe_left := 0.0
var caught_left := 0.0
var hide_spot: HideSpot  # set by the spot itself
var ride: Roomba
var kiss_target: Player = null
var kiss_left := 0.0

@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var item: ItemSprite = $Item
@onready var prompt: Label = $Prompt

func _ready() -> void:
	anim.character_id = character_id
	anim.play_pose("idle")

func _physics_process(delta: float) -> void:
	safe_left -= delta
	caught_left -= delta
	var blinking := safe_left > 0.0 and fmod(safe_left, 0.3) > 0.15
	if caught_left > 0.0:
		blinking = fmod(caught_left, 0.1) > 0.05
	modulate.a = HIDDEN_OPACITY if is_hidden() or blinking else 1.0
	_show_prompt()
	if caught_left > 0.0:
		_stand_still("caught")
	elif dizzy_left > 0.0:
		_stand_still("dizzy")
	elif kiss_target != null:
		_kiss(delta)
	elif ride != null:
		_stand_still("ride")
		if Input.is_action_just_pressed(_action("action")) or not _is_in_view():
			get_off()
	else:
		_walk(delta)
		if Input.is_action_just_pressed(_action("action")):
			_interact()
		elif Input.is_action_just_pressed(_action("throw")):
			_throw()

func _action(action_name: String) -> String:
	return "p%d_%s" % [player_index, action_name]

func _stand_still(pose: String) -> void:
	velocity = Vector2.ZERO
	sprinting = false
	anim.play_pose(pose)

func is_hidden() -> bool:
	return hide_spot != null

func can_be_noticed() -> bool:
	return not is_hidden() and safe_left <= 0.0

## Moves the player somewhere else, whatever they were doing.
func send_to(new_position: Vector2) -> void:
	get_off()
	velocity = Vector2.ZERO
	subpixel_remainder = Vector2.ZERO
	global_position = new_position
	var camera := get_viewport().get_camera_2d() as SharedCamera
	if camera != null:
		camera.follow_players()

# --- Holding items ---

func has_item() -> bool:
	return held_item != ItemSprite.EMPTY

func hold_item(item_name: String) -> void:
	item.show_item(item_name)

func clear_item() -> void:
	hold_item(ItemSprite.EMPTY)

func drop_everything() -> void:
	if has_item() and Level.current.floor_items.drop(held_item, self):
		clear_item()
		make_put_down_noise()

func make_put_down_noise() -> void:
	Sound.play("put_down", global_position)
	Level.current.make_noise(global_position, PUT_DOWN_LOUDNESS, PUT_DOWN_STRENGTH)

func _throw() -> void:
	if has_item() and held_item != ItemSprite.BIG_GIFT and Level.current.floor_items.throw(held_item, self):
		Sound.play("throw", global_position)
		clear_item()

## The mistletoe takes over: stand still and look at the other player.
func begin_kiss(other: Player, duration: float) -> void:
	kiss_target = other
	kiss_left = duration

func end_kiss() -> void:
	kiss_target = null
	kiss_left = 0.0

func _kiss(delta: float) -> void:
	velocity = Vector2.ZERO
	sprinting = false
	kiss_left -= delta
	var to := kiss_target.global_position - global_position
	if to != Vector2.ZERO:
		anim.look(to.normalized())
	if kiss_left <= 0.0:
		kiss_target = null

# --- Action button: teammate first, then whatever can be used here, then the floor ---

func _interact() -> void:
	var usable := _find_interactable()
	if usable != null:
		usable.interact(self)
	elif _give_to_teammate():
		return
	elif has_item():
		drop_everything()
	else:
		hold_item(Level.current.floor_items.take_nearest(self))
		if has_item():
			Sound.play("pick_up", global_position)

func _give_to_teammate() -> bool:
	var teammate := _find_teammate(interaction_range)
	if not has_item() or teammate == null or teammate.has_item():
		return false
	teammate.hold_item(held_item)
	clear_item()
	Sound.play("pick_up", global_position)
	return true

## The nearest other player in range with no wall in between, or null.
func _find_teammate(max_distance: float) -> Player:
	var nearest: Player = null
	var nearest_distance := max_distance
	for player in Level.current.get_players():
		var distance := global_position.distance_to(player.global_position)
		if player != self and distance <= nearest_distance and Level.current.is_clear(global_position, player.global_position, Level.WALL_MASK):
			nearest = player
			nearest_distance = distance
	return nearest

func _find_interactable() -> Interactable:
	var nearest: Interactable = null
	var nearest_distance := INF
	for usable: Interactable in get_tree().get_nodes_in_group("interactables"):
		var distance := global_position.distance_to(usable.global_position)
		if distance < nearest_distance and usable.overlaps_body(self) and usable.get_prompt(self) != "":
			nearest = usable
			nearest_distance = distance
	return nearest

func _show_prompt() -> void:
	var usable := _find_interactable()
	prompt.visible = usable != null or ride != null
	if prompt.visible:
		var text := "Get off" if ride != null else usable.get_prompt(self)
		prompt.text = "[%s] %s" % [Game.get_key_name(_action("action")), text]

# --- Riding ---

func get_on(roomba: Roomba) -> void:
	ride = roomba
	roomba.rider = self
	Sound.play("ride", global_position)

func get_off() -> void:
	if ride != null:
		ride.rider = null
		ride.beep_left = ride.beep_time  # time to step away before it notices the player
		ride = null

# --- Movement ---

func _walk(delta: float) -> void:
	var direction := Input.get_vector(_action("left"), _action("right"), _action("up"), _action("down"))
	var carries_big_gift := held_item == ItemSprite.BIG_GIFT
	sprinting = Input.is_action_pressed(_action("sprint")) and direction != Vector2.ZERO and not carries_big_gift
	if direction != Vector2.ZERO:
		facing = direction
	var speed := sprint_speed if sprinting else walk_speed
	if carries_big_gift and not _has_helper():
		speed *= BIG_GIFT_SPEED
	velocity = direction * speed
	anim.walk(direction, sprinting)
	_move()
	if velocity != Vector2.ZERO:
		_make_footstep_noise(delta, sprinting)
	if sprinting:
		_bump_into_players()

## Big presents need a second pair of hands.
func _has_helper() -> bool:
	var teammate := _find_teammate(interaction_range)
	return teammate != null and not teammate.has_item()

func _make_footstep_noise(delta: float, sprint: bool = false) -> void:
	var interval := FOOTSTEP_TIME * 2.0 if not sprint else FOOTSTEP_TIME
	time_to_footstep -= delta
	if time_to_footstep <= 0.0 and velocity != Vector2.ZERO:
		time_to_footstep = interval
		var vol := -12.0 if not sprint else -6.0
		Sound.play("footstep", global_position, vol)
		Level.current.make_noise(global_position, FOOTSTEP_LOUDNESS, FOOTSTEP_STRENGTH)

func _bump_into_players() -> void:
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider() as Player
		# Running side by side is fine.
		if other != null and other.sprinting and facing.dot(other.facing) < 0.5:
			get_dizzy()
			other.get_dizzy()
			Sound.play("bump", global_position)
			Level.current.make_noise(global_position, BUMP_LOUDNESS, BUMP_STRENGTH)
			return

func get_dizzy() -> void:
	dizzy_left = DIZZY_TIME
	drop_everything()

func get_caught() -> void:
	caught_left = CAUGHT_TIME

func _move() -> void:
	# Rounding every frame would change the speed, so carry the lost fraction into the next frame.
	global_position += subpixel_remainder
	move_and_slide()
	_stay_in_view()
	var exact_position := global_position
	global_position = exact_position.round()
	subpixel_remainder = exact_position - global_position

func _stay_in_view() -> void:
	var correction := _get_view_correction()
	if correction != Vector2.ZERO:
		move_and_collide(correction)  # Unlike setting the position, this can't push the player through a wall.

func _is_in_view() -> bool:
	return _get_view_correction() == Vector2.ZERO

## How far the player would have to move to be completely on screen.
func _get_view_correction() -> Vector2:
	var camera := get_viewport().get_camera_2d() as SharedCamera
	if camera == null:
		return Vector2.ZERO
	var view := camera.get_view_rect()
	var size := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame).get_size()
	var bounds := anim.global_transform * Rect2(-size * 0.5, size)
	return bounds.position.clamp(view.position, view.end - bounds.size) - bounds.position
