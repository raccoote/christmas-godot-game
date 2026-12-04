extends CharacterBody2D

const FLOOR_ITEM_SCENE: PackedScene = preload("res://scenes/item.tscn")

var speed: float = 300.0
@export var walk_speed: float = 300.0
@export var sprint_speed: float = 600.0
@export var character_id: int = 1  # choose sprite set 1–27
@export var player_index: int = 1  # 1,2,3,4 players
@export_range(0.0, 1000.0, 1.0) var interaction_range: float = 170.0
@export_range(0, 5, 1) var floor_drop_search_radius: int = 2
@onready var item: AnimatedSprite2D = $Item

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
var locked := false
var item_animation := "clear"
var lock_timer := 0.0
var held_item := "clear"
var last_facing_direction := Vector2.DOWN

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
	speed = sprint_speed if Input.is_action_pressed("p%d_sprint" % player_index) else walk_speed
	anim.speed_scale = 1.5 if speed == sprint_speed else 1.0
	var dir := get_player_input()
	if dir != Vector2.ZERO:
		last_facing_direction = dir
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
	if has_item() and _give_item_to_teammate():
		return
	for interaction in get_tree().get_nodes_in_group("item_interactions"):
		if interaction.players_inside.has(self) and interaction.interact(self):
			return
	if has_item():
		_drop_item_on_floor()
	else:
		_pick_up_floor_item()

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

func _get_floor_map() -> TileMapLayer:
	return get_tree().current_scene.get_node_or_null("FloorTilemap") as TileMapLayer

func _get_floor_cell() -> Vector2i:
	var floor_map := _get_floor_map()
	if floor_map == null:
		return Vector2i.ZERO
	return floor_map.local_to_map(floor_map.to_local(global_position))

func _drop_item_on_floor() -> void:
	var floor_map := _get_floor_map()
	if floor_map == null:
		return
	var origin_cell := _get_floor_cell()
	var nearest_cell := origin_cell
	var nearest_forward_cell := origin_cell
	var found_cell := false
	var found_forward_cell := false
	var nearest_distance_squared := INF
	var nearest_forward_distance_squared := INF
	var facing_cell_direction := Vector2i(
		int(sign(last_facing_direction.x)),
		int(sign(last_facing_direction.y))
	)
	for x in range(-floor_drop_search_radius, floor_drop_search_radius + 1):
		for y in range(-floor_drop_search_radius, floor_drop_search_radius + 1):
			var candidate_cell := origin_cell + Vector2i(x, y)
			if _floor_item_at_cell(candidate_cell) != null:
				continue
			if _cell_has_blocking_collider(floor_map, candidate_cell):
				continue
			var candidate_position := floor_map.to_global(floor_map.map_to_local(candidate_cell))
			var distance_squared := global_position.distance_squared_to(candidate_position)
			var facing_alignment := x * facing_cell_direction.x + y * facing_cell_direction.y
			if facing_alignment > 0 and distance_squared < nearest_forward_distance_squared:
				nearest_forward_distance_squared = distance_squared
				nearest_forward_cell = candidate_cell
				found_forward_cell = true
			if distance_squared < nearest_distance_squared:
				nearest_distance_squared = distance_squared
				nearest_cell = candidate_cell
				found_cell = true
	if not found_cell:
		return
	var drop_cell := nearest_forward_cell if found_forward_cell else nearest_cell

	var dropped_item := FLOOR_ITEM_SCENE.instantiate() as AnimatedSprite2D
	dropped_item.animation = held_item if dropped_item.sprite_frames.has_animation(held_item) else "clear"
	dropped_item.add_to_group("floor_items")
	dropped_item.set_meta("floor_cell", drop_cell)
	var item_parent := get_tree().current_scene.find_child("Items", true, false)
	if item_parent == null:
		item_parent = get_tree().current_scene
	item_parent.add_child(dropped_item)
	dropped_item.global_position = floor_map.to_global(floor_map.map_to_local(drop_cell))
	dropped_item.z_index = int(dropped_item.global_position.y)
	clear_inventory()

func _pick_up_floor_item() -> void:
	var dropped_item := _floor_item_at_cell(_get_floor_cell())
	if dropped_item == null:
		return
	var item_name := dropped_item.animation
	dropped_item.queue_free()
	give_item(item_name, 0.0, "", 0, true)

func _floor_item_at_cell(cell: Vector2i) -> AnimatedSprite2D:
	for dropped_item in get_tree().get_nodes_in_group("floor_items"):
		if dropped_item is AnimatedSprite2D and dropped_item.get_meta("floor_cell", Vector2i.ZERO) == cell:
			return dropped_item
	return null

func _cell_has_blocking_collider(floor_map: TileMapLayer, cell: Vector2i) -> bool:
	var tile_size := Vector2(floor_map.tile_set.tile_size)
	var map_transform := floor_map.global_transform
	var cell_size := Vector2(
		tile_size.x * map_transform.x.length(),
		tile_size.y * map_transform.y.length()
	)
	var cell_center := floor_map.to_global(floor_map.map_to_local(cell))
	var cell_shape := RectangleShape2D.new()
	cell_shape.size = cell_size

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = cell_shape
	query.transform = Transform2D(0.0, cell_center)
	query.collision_mask = 0xFFFFFFFF
	for player in get_tree().get_nodes_in_group("players"):
		if player is CollisionObject2D:
			query.exclude.append(player.get_rid())
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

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
