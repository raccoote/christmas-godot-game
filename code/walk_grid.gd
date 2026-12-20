## Finds walking routes. Tests the level's collisions once, then uses Godot's built-in A* grid.
class_name WalkGrid

const STEP := 24.0  # distance between grid points
const BODY_SIZE := Vector2(66.0, 36.0)  # same as the players
const BODY_OFFSET := Vector2(-3.0, 0.0)

var _grid := AStarGrid2D.new()

func _init(level: Level) -> void:
	var tiles := level.floor_map.get_used_rect()
	var tile_size := Vector2(level.floor_map.tile_set.tile_size)
	var area := level.floor_map.global_transform * Rect2(Vector2(tiles.position) * tile_size, Vector2(tiles.size) * tile_size)
	_grid.region = Rect2i((area.position / STEP).ceil(), (area.size / STEP).floor())
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()

	var body := PhysicsShapeQueryParameters2D.new()
	body.shape = RectangleShape2D.new()
	body.shape.size = BODY_SIZE
	body.collision_mask = Level.SOLID_MASK
	for player in level.get_players():
		body.exclude += [player.get_rid()]
	var space := level.get_world_2d().direct_space_state
	for y in range(_grid.region.position.y, _grid.region.end.y):
		for x in range(_grid.region.position.x, _grid.region.end.x):
			body.transform = Transform2D(0.0, Vector2(x, y) * STEP + BODY_OFFSET)
			if space.intersect_shape(body, 1):
				_grid.set_point_solid(Vector2i(x, y))
	# Nobody walks through the furniture players hide in.
	for spot: HideSpot in level.get_tree().get_nodes_in_group("hide_spots"):
		var rect := spot.get_area()
		var first := Vector2i((rect.position / STEP).ceil())
		var last := Vector2i((rect.end / STEP).floor())
		_grid.fill_solid_region(Rect2i(first, last - first + Vector2i.ONE))
	if not level.get_players().is_empty():
		_block_unreachable(level.get_players()[0].global_position)

## Marks everything that can't be walked to from here as blocked, like the inside of the forest.
func _block_unreachable(from: Vector2) -> void:
	var reachable: Dictionary[Vector2i, bool] = { _nearest_free_id(from): true }
	var to_check: Array[Vector2i] = [_nearest_free_id(from)]
	while not to_check.is_empty():
		var id: Vector2i = to_check.pop_back()
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := id + step
			if _grid.is_in_boundsv(next) and not _grid.is_point_solid(next) and not reachable.has(next):
				reachable[next] = true
				to_check.append(next)
	for y in range(_grid.region.position.y, _grid.region.end.y):
		for x in range(_grid.region.position.x, _grid.region.end.x):
			if not reachable.has(Vector2i(x, y)):
				_grid.set_point_solid(Vector2i(x, y))

## Points to walk through. If the target can't be reached, the route ends as close to it as possible.
func get_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := _grid.get_point_path(_nearest_free_id(from), _to_id(to), true)
	return route.slice(1)  # the first point is where we already are

## True if somebody can walk to within about a step of this point.
func is_reachable(point: Vector2) -> bool:
	return not _grid.is_point_solid(_nearest_free_id(point))

func _to_id(point: Vector2) -> Vector2i:
	var last := _grid.region.end - Vector2i.ONE
	return Vector2i((point / STEP).round()).clamp(_grid.region.position, last)

## A spot between two grid points, like a bed, can round to a blocked one.
func _nearest_free_id(point: Vector2) -> Vector2i:
	var center := _to_id(point)
	var nearest := center
	var nearest_distance := INF
	for y in range(-1, 2):
		for x in range(-1, 2):
			var id := center + Vector2i(x, y)
			var distance := point.distance_squared_to(Vector2(id) * STEP)
			if distance < nearest_distance and _grid.is_in_boundsv(id) and not _grid.is_point_solid(id):
				nearest = id
				nearest_distance = distance
	return nearest
