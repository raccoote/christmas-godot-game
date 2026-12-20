class_name Player
extends CharacterBody2D

const SOLID_MASK := 1  # everything that blocks movement
const WALL_MASK := 2   # walls only, no furniture or trees
const HIDE_MASK := 4   # hide spot areas
const FOOTSTEP_TIME := 0.3

@export var walk_speed := 300.0
@export var sprint_speed := 600.0
@export var character_id := 1  # sprite set, 1-27
@export var player_index := 1  # picks the input actions: p1_up, p2_up, ...
@export_range(0.0, 1000.0, 1.0) var interaction_range := 170.0
@export var sprint_noise := 900.0  # how far away it can be heard
@export var put_down_noise := 700.0

var held_item: String:
	get: return item.item_name
var facing := Vector2.DOWN
var subpixel_remainder := Vector2.ZERO
var time_to_footstep := 0.0

@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var item: ItemSprite = $Item
@onready var floor_items: FloorItems = get_tree().get_first_node_in_group("floor_items")

func _ready() -> void:
	anim.character_id = character_id

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector(_action("left"), _action("right"), _action("up"), _action("down"))
	var sprinting := Input.is_action_pressed(_action("sprint"))
	if direction != Vector2.ZERO:
		facing = direction
	velocity = direction * (sprint_speed if sprinting else walk_speed)
	anim.walk(direction, sprinting)
	_move()
	if sprinting:
		_make_footstep_noise(delta)
	if Input.is_action_just_pressed(_action("action")):
		_interact()

func _action(action_name: String) -> String:
	return "p%d_%s" % [player_index, action_name]

# --- Holding items ---

func has_item() -> bool:
	return held_item != ItemSprite.EMPTY

func hold_item(item_name: String) -> void:
	item.show_item(item_name)

func clear_item() -> void:
	hold_item(ItemSprite.EMPTY)

## True if nothing on the given collision layers is in the way. Players don't count.
func can_reach(target: Vector2, mask: int) -> bool:
	var ignored: Array[RID] = []
	for player: Player in get_tree().get_nodes_in_group("players"):
		ignored.append(player.get_rid())
	var query := PhysicsRayQueryParameters2D.create(global_position, target, mask, ignored)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

# --- Noise and hiding ---

func _make_noise(loudness: float) -> void:
	get_tree().call_group("noise_listeners", "hear_noise", global_position, loudness)

func _make_footstep_noise(delta: float) -> void:
	time_to_footstep -= delta
	if time_to_footstep <= 0.0 and velocity != Vector2.ZERO:
		time_to_footstep = FOOTSTEP_TIME
		_make_noise(sprint_noise)

## True while the player's feet are inside a hide spot.
func is_hidden() -> bool:
	return is_hiding_place(get_world_2d().direct_space_state, global_position)

static func is_hiding_place(space: PhysicsDirectSpaceState2D, point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = HIDE_MASK
	query.collide_with_areas = true
	return not space.intersect_point(query, 1).is_empty()

# --- Action button: teammate first, then tables and presents, then the floor ---

func _interact() -> void:
	if _give_to_teammate() or _use_item_spot():
		return
	if has_item():
		if floor_items.drop(held_item, self):
			clear_item()
			_make_noise(put_down_noise)
	else:
		hold_item(floor_items.take_nearest(self))

func _give_to_teammate() -> bool:
	if not has_item():
		return false
	for teammate: Player in _nearest_first("players"):
		if teammate == self or teammate.has_item():
			continue
		if global_position.distance_to(teammate.global_position) > interaction_range:
			return false
		if can_reach(teammate.global_position, WALL_MASK):
			teammate.hold_item(held_item)
			clear_item()
			return true
	return false

func _use_item_spot() -> bool:
	for spot: ItemSpot in _nearest_first("item_spots"):
		if spot.overlaps_body(self) and spot.interact(self):
			if not has_item():
				_make_noise(put_down_noise)
			return true
	return false

func _nearest_first(group: String) -> Array[Node]:
	var nodes := get_tree().get_nodes_in_group(group)
	nodes.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	return nodes

# --- Movement ---

func _move() -> void:
	# Rounding every frame would change the speed, so carry the lost fraction into the next frame.
	global_position += subpixel_remainder
	move_and_slide()
	_stay_in_view()
	var exact_position := global_position
	global_position = exact_position.round()
	subpixel_remainder = exact_position - global_position

func _stay_in_view() -> void:
	var camera := get_viewport().get_camera_2d() as SharedCamera
	if camera == null:
		return
	var view := camera.get_view_rect()
	var size := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame).get_size()
	var bounds := anim.global_transform * Rect2(-size * 0.5, size)
	var correction := bounds.position.clamp(view.position, view.end - bounds.size) - bounds.position
	if correction != Vector2.ZERO:
		move_and_collide(correction)  # Unlike setting the position, this can't push the player through a wall.
