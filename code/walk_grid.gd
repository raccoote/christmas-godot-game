## Finds walking routes. Tests the level's collisions once, then uses Godot's built-in A* grid.
class_name WalkGrid

const STEP := 24.0  # distance between grid points

var _grid := AStarGrid2D.new()

func _init(space: PhysicsDirectSpaceState2D, area: Rect2, body_shape: Shape2D, body_offset: Vector2, ignored: Array[RID]) -> void:
	_grid.region = Rect2i((area.position / STEP).ceil(), (area.size / STEP).floor())
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()

	var body := PhysicsShapeQueryParameters2D.new()
	body.shape = body_shape
	body.collision_mask = Player.SOLID_MASK
	body.exclude = ignored
	for y in range(_grid.region.position.y, _grid.region.end.y):
		for x in range(_grid.region.position.x, _grid.region.end.x):
			var point := Vector2(x, y) * STEP
			body.transform = Transform2D(0.0, point + body_offset)
			if space.intersect_shape(body, 1) or Player.is_hiding_place(space, point):
				_grid.set_point_solid(Vector2i(x, y))

## Points to walk through. If the target can't be reached, the route ends as close to it as possible.
func get_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := _grid.get_point_path(_nearest_free_id(from), _to_id(to), true)
	return route.slice(1)  # the first point is where we already are

func _to_id(point: Vector2) -> Vector2i:
	var last := _grid.region.end - Vector2i.ONE
	return Vector2i((point / STEP).round()).clamp(_grid.region.position, last)

## A spot between two grid points, like the bed, can round to a blocked one.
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
