## Keeps track of items lying on the floor, at most one per floor cell.
class_name FloorItems
extends Node2D

const ITEM_SCENE: PackedScene = preload("res://scenes/item.tscn")
const PICKUP_RANGE := 100.0
const DROP_SEARCH_RADIUS := 3     # in cells
const DROP_FACING_BIAS := 24.0    # prefer cells in front of the player
const ITEM_SPOT_CLEARANCE := 72.0
const ITEM_BASE_OFFSET := 30.0    # from the middle of an item to its base

var items: Dictionary[Vector2i, ItemSprite] = {}

@onready var floor_map: TileMapLayer = $"../FloorTilemap"
@onready var furniture_map: TileMapLayer = $"../FurnitureMap"

## Puts the item in the closest free cell the player can reach. Returns false if there is none.
func drop(item_name: String, player: Player) -> bool:
	for cell in _cells_near(player):
		if _is_free(cell) and player.can_reach(_cell_center(cell), Player.SOLID_MASK):
			_place(item_name, cell)
			return true
	return false

## Removes the nearest item in reach and returns its name, or ItemSprite.EMPTY.
func take_nearest(player: Player) -> String:
	var nearest_cell: Vector2i
	var nearest_distance := INF
	for cell in items:
		var item_position := items[cell].global_position
		var distance := player.global_position.distance_to(item_position)
		if distance <= PICKUP_RANGE and distance < nearest_distance and player.can_reach(item_position, Player.WALL_MASK):
			nearest_cell = cell
			nearest_distance = distance
	if nearest_distance == INF:
		return ItemSprite.EMPTY
	var item := items[nearest_cell]
	items.erase(nearest_cell)
	item.queue_free()
	return item.item_name

func _place(item_name: String, cell: Vector2i) -> void:
	var item: ItemSprite = ITEM_SCENE.instantiate()
	add_child(item)
	item.show_item(item_name)
	# Y-sort by the item's base, not its center; the offset keeps it centered on the cell.
	item.offset.y = -ITEM_BASE_OFFSET / item.scale.y
	item.global_position = _cell_center(cell) + Vector2(0.0, ITEM_BASE_OFFSET)
	items[cell] = item

func _cells_near(player: Player) -> Array[Vector2i]:
	var player_cell := floor_map.local_to_map(floor_map.to_local(player.global_position))
	var aim := player.global_position + player.facing * DROP_FACING_BIAS
	var cells: Array[Vector2i] = []
	for y in range(-DROP_SEARCH_RADIUS, DROP_SEARCH_RADIUS + 1):
		for x in range(-DROP_SEARCH_RADIUS, DROP_SEARCH_RADIUS + 1):
			cells.append(player_cell + Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return aim.distance_squared_to(_cell_center(a)) < aim.distance_squared_to(_cell_center(b)))
	return cells

func _cell_center(cell: Vector2i) -> Vector2:
	return floor_map.to_global(floor_map.map_to_local(cell))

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
