extends CharacterBody2D

const FLOOR_ITEM_SCENE: PackedScene = preload("res://scenes/item.tscn")
const DROP_SEARCH_RADIUS := 3
const FLOOR_ITEM_BASE_OFFSET := 30.0

var speed: float = 300.0
@export var walk_speed: float = 300.0
@export var sprint_speed: float = 600.0
@export var character_id: int = 1  # choose sprite set 1–27
@export var player_index: int = 1  # 1,2,3,4 players
@export_range(0.0, 1000.0, 1.0) var interaction_range: float = 170.0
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
		_clamp_to_camera_view()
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
	_clamp_to_camera_view()
	_update_trail(dir)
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
	var origin_cell := floor_map.local_to_map(floor_map.to_local(global_position))
	var drop_cell := origin_cell
	var found_drop_cell := false
	for radius in range(DROP_SEARCH_RADIUS + 1):
		for offset_y in range(-radius, radius + 1):
			for offset_x in range(-radius, radius + 1):
				if radius > 0 and maxi(abs(offset_x), abs(offset_y)) != radius:
					continue
				var candidate_cell := origin_cell + Vector2i(offset_x, offset_y)
				if not _drop_cell_is_available(floor_map, candidate_cell):
					continue
				drop_cell = candidate_cell
				found_drop_cell = true
				break
			if found_drop_cell:
				break
		if found_drop_cell:
			break
	if not found_drop_cell:
		return

	var dropped_item := FLOOR_ITEM_SCENE.instantiate() as AnimatedSprite2D
	dropped_item.animation = held_item if dropped_item.sprite_frames.has_animation(held_item) else "clear"
	dropped_item.add_to_group("floor_items")
	dropped_item.set_meta("floor_cell", drop_cell)
	var item_parent := get_tree().current_scene.find_child("Items", true, false)
	if item_parent == null:
		item_parent = get_tree().current_scene
	item_parent.add_child(dropped_item)
	# Y-sort by the item's base, not its center; the offset keeps it centered on the cell.
	dropped_item.offset.y = -FLOOR_ITEM_BASE_OFFSET / dropped_item.scale.y
	dropped_item.global_position = floor_map.to_global(floor_map.map_to_local(drop_cell)) + Vector2(0.0, FLOOR_ITEM_BASE_OFFSET)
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

func _snap_to_pixel_grid() -> void:
	global_position = global_position.round()

func _update_trail(direction: Vector2) -> void:
	var trail_manager := get_tree().current_scene.get_node_or_null("TrailManager")
	if trail_manager != null:
		trail_manager.update_player_trail(self, anim.global_position, direction != Vector2.ZERO, direction)

func _clamp_to_camera_view() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var half_view := get_viewport_rect().size / camera.zoom * 0.5
	var screen_center := camera.get_screen_center_position()
	var view_rect := Rect2(screen_center - half_view, half_view * 2.0)
	var visual_bounds := _get_visual_bounds(anim)
	var correction := Vector2.ZERO
	if visual_bounds.position.x < view_rect.position.x:
		correction.x = view_rect.position.x - visual_bounds.position.x
	elif visual_bounds.end.x > view_rect.end.x:
		correction.x = view_rect.end.x - visual_bounds.end.x
	if visual_bounds.position.y < view_rect.position.y:
		correction.y = view_rect.position.y - visual_bounds.position.y
	elif visual_bounds.end.y > view_rect.end.y:
		correction.y = view_rect.end.y - visual_bounds.end.y
	global_position += correction
	if not is_zero_approx(correction.x):
		velocity.x = 0.0
	if not is_zero_approx(correction.y):
		velocity.y = 0.0

func _get_visual_bounds(sprite: AnimatedSprite2D) -> Rect2:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var texture_size := texture.get_size()
	var top_left := sprite.offset - texture_size * 0.5 if sprite.centered else sprite.offset
	var transform := sprite.global_transform
	var corners := [
		transform * top_left,
		transform * (top_left + Vector2(texture_size.x, 0.0)),
		transform * (top_left + Vector2(0.0, texture_size.y)),
		transform * (top_left + texture_size),
	]
	var bounds := Rect2(corners[0], Vector2.ZERO)
	for corner in corners.slice(1):
		bounds = bounds.expand(corner)
	return bounds
	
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

func _drop_cell_is_available(floor_map: TileMapLayer, drop_cell: Vector2i) -> bool:
	if floor_map.get_cell_source_id(drop_cell) == -1:
		return false
	if _floor_item_at_cell(drop_cell) != null:
		return false
	return not _drop_cell_has_physics(floor_map, drop_cell)

func _drop_cell_has_physics(floor_map: TileMapLayer, drop_cell: Vector2i) -> bool:
	var cell_global_position := floor_map.to_global(floor_map.map_to_local(drop_cell))
	for node in get_tree().current_scene.find_children("*", "TileMapLayer", true, false):
		var tile_map := node as TileMapLayer
		if tile_map == null:
			continue
		var local_position := tile_map.to_local(cell_global_position)
		var tile_cell := tile_map.local_to_map(local_position)
		var tile_data := tile_map.get_cell_tile_data(tile_cell)
		if tile_data == null:
			continue
		# Sort point below the tile = upper part of a tall object; an item here would be hidden behind it.
		if tile_data.y_sort_origin > tile_map.tile_set.tile_size.y / 2.0:
			return true
		# Furniture players can get under or inside.
		if tile_data.get_custom_data("blocks_items"):
			return true

		for physics_layer in range(tile_map.tile_set.get_physics_layers_count()):
			if tile_data.get_collision_polygons_count(physics_layer) > 0:
				return true
	return false
