## Which floor tiles are snow. Used by the snowfall and the footprints.
class_name Snow

const TILES: Array[Vector2i] = [
	Vector2i(25, 6),
	Vector2i(25, 7),
	Vector2i(26, 5),
	Vector2i(26, 6),
	Vector2i(26, 7),
]

static func is_snow_cell(floor_map: TileMapLayer, cell: Vector2i) -> bool:
	return floor_map.get_cell_atlas_coords(cell) in TILES
