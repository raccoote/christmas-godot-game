## Keeps track of items lying on the floor, at most one per floor cell.
class_name FloorItems
extends Node2D

const ITEM_SCENE: PackedScene = preload("res://scenes/item.tscn")
const PICKUP_RANGE := 100.0
const SEARCH_RADIUS := 3          # in cells
const DROP_FACING_BIAS := 24.0    # prefer cells in front of the player
const ITEM_SPOT_CLEARANCE := 72.0
const ITEM_BASE_OFFSET := 30.0    # from the middle of an item to its base
const THROW_DISTANCE := 420.0
const THROW_SPEED := 900.0
const THROW_HEIGHT := 110.0
const WALL_MARGIN := 50.0         # thrown items stop this far in front of a wall

var items: Dictionary[Vector2i, ItemSprite] = {}

@onready var floor_map: TileMapLayer = $"../FloorTilemap"
@onready var furniture_map: TileMapLayer = $"../FurnitureMap"

func _ready() -> void:
	# Items placed in the editor, apart from the ones that show what is on a table.
	var displays := find_children("*", "ItemSpot").map(func(spot: ItemSpot) -> ItemSprite: return spot.display)
	for item: ItemSprite in find_children("*", "ItemSprite"):
		if item not in displays:
			item.show_item(item.animation)
			_put_in_cell(item, floor_map.local_to_map(floor_map.to_local(item.global_position)))

## Puts the item in the closest free cell the player can reach. Returns false if there is none.
func drop(item_name: String, player: Player) -> bool:
	var aim := player.global_position + player.facing * DROP_FACING_BIAS
	return _place_near(item_name, aim, player.global_position, Level.SOLID_MASK) != null

## Like drop(), but further away. Flies over furniture, not over walls.
func throw(item_name: String, player: Player) -> bool:
	if Level.current.walk_grid == null:
		return false
	var start := player.global_position
	var direction := player.facing.normalized()
	var target := start + direction * THROW_DISTANCE
	var wall := Level.current.cast_ray(start, target, Level.WALL_MASK)
	if wall:
		target = start + direction * maxf(start.distance_to(wall.position) - WALL_MARGIN, 0.0)
	var item := _place_near(item_name, target, target, Level.WALL_MASK)
	if item == null:
		return false
	_fly(item, player.item.global_position, item.global_position)
	return true

## Removes the nearest item in reach and returns its name, or ItemSprite.EMPTY.
func take_nearest(player: Player) -> String:
	var nearest_cell: Vector2i
	var nearest_distance := INF
	for cell in items:
		var item_position := items[cell].global_position
		var distance := player.global_position.distance_to(item_position)
		if items[cell].flying or distance > PICKUP_RANGE or distance >= nearest_distance:
			continue
		if Level.current.is_clear(player.global_position, item_position, Level.WALL_MASK):
			nearest_cell = cell
			nearest_distance = distance
	if nearest_distance == INF:
		return ItemSprite.EMPTY
	var item := items[nearest_cell]
	items.erase(nearest_cell)
	item.queue_free()
	return item.item_name

func _fly(item: ItemSprite, from: Vector2, to: Vector2) -> void:
	item.flying = true
	item.global_position = from
	item.z_index = 1  # above everything it flies over
	var move := func(progress: float) -> void:
		item.global_position = from.lerp(to, progress) + Vector2.UP * sin(progress * PI) * THROW_HEIGHT
	var tween := create_tween()
	tween.tween_method(move, 0.0, 1.0, maxf(from.distance_to(to) / THROW_SPEED, 0.15))
	tween.tween_callback(_land.bind(item))

func _land(item: ItemSprite) -> void:
	item.flying = false
	item.z_index = 0
	Sound.play("land", item.global_position)
	Level.current.make_noise(item.global_position, Player.THROW_LOUDNESS, Player.THROW_STRENGTH)

## Uses the free cell closest to aim that has nothing between it and "from".
func _place_near(item_name: String, aim: Vector2, from: Vector2, blocked_by: int) -> ItemSprite:
	for cell in _cells_near(from, aim):
		if _is_free(cell) and Level.current.is_clear(from, _cell_center(cell), blocked_by) and _is_reachable(cell):
			return _place(item_name, cell)
	return null

func _place(item_name: String, cell: Vector2i) -> ItemSprite:
	var item: ItemSprite = ITEM_SCENE.instantiate()
	add_child(item)
	item.show_item(item_name)
	_put_in_cell(item, cell)
	return item

func _put_in_cell(item: ItemSprite, cell: Vector2i) -> void:
	# Y-sort by the item's base, not its center; the offset keeps it centered on the cell.
	item.offset.y = -ITEM_BASE_OFFSET / item.scale.y
	item.global_position = _cell_center(cell) + Vector2(0.0, ITEM_BASE_OFFSET)
	items[cell] = item

## The cells around "from", closest to "aim" first.
func _cells_near(from: Vector2, aim: Vector2) -> Array[Vector2i]:
	var center := Level.current.get_cell(from)
	var cells: Array[Vector2i] = []
	for y in range(-SEARCH_RADIUS, SEARCH_RADIUS + 1):
		for x in range(-SEARCH_RADIUS, SEARCH_RADIUS + 1):
			cells.append(center + Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return aim.distance_squared_to(_cell_center(a)) < aim.distance_squared_to(_cell_center(b)))
	return cells

func _cell_center(cell: Vector2i) -> Vector2:
	return floor_map.to_global(floor_map.map_to_local(cell))

func _is_reachable(cell: Vector2i) -> bool:
	return Level.current.walk_grid == null or Level.current.walk_grid.is_reachable(_cell_center(cell))

func _is_free(cell: Vector2i) -> bool:
	if items.has(cell) or floor_map.get_cell_source_id(cell) == -1:
		return false
	for spot: ItemSpot in get_tree().get_nodes_in_group("item_spots"):
		if _cell_center(cell).distance_to(spot.display.to_global(spot.display.offset)) < ITEM_SPOT_CLEARANCE:
			return false
	# Both maps share the same grid.
	return not _tile_blocks_items(floor_map, cell) and not _tile_blocks_items(furniture_map, cell)

func _tile_blocks_items(tile_map: TileMapLayer, cell: Vector2i) -> bool:
	var tile := tile_map.get_cell_tile_data(cell)
	if tile == null:
		return false
	return (
		tile.get_custom_data("blocks_items")  # furniture players can get under or inside
		or tile.get_collision_polygons_count(0) > 0
		# Sorted below its own cell = upper part of something tall, which would hide the item.
		or tile.y_sort_origin > tile_map.tile_set.tile_size.y / 2.0
	)
