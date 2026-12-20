extends Node2D

@export var flake_sheet: Texture2D
@export var density := 1.0
@export var far_tint := Color("9fb4d6")
@export var near_tint := Color.WHITE

const SNOW_ATLAS_COORDS := [
	Vector2i(25, 6),
	Vector2i(25, 7),
	Vector2i(26, 5),
	Vector2i(26, 6),
	Vector2i(26, 7),
]
const FAR_FLAKE_COUNT := 700
const NEAR_FLAKE_COUNT := 400
const FLAKE_FRAME_SIZE := Vector2(16.0, 16.0)

var snow_tile_rects: Array[Rect2] = []
var flakes: Array[Dictionary] = []
var elapsed_time := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var floor_layer := get_parent().get_node_or_null("FloorTilemap") as TileMapLayer
	if floor_layer == null or flake_sheet == null:
		return

	var half_tile := Vector2(floor_layer.tile_set.tile_size) * 0.5
	for cell in floor_layer.get_used_cells():
		if not SNOW_ATLAS_COORDS.has(floor_layer.get_cell_atlas_coords(cell)):
			continue
		var cell_center := floor_layer.map_to_local(cell)
		var top_left := to_local(floor_layer.to_global(cell_center - half_tile))
		var bottom_right := to_local(floor_layer.to_global(cell_center + half_tile))
		snow_tile_rects.append(Rect2(top_left, bottom_right - top_left))

	if snow_tile_rects.is_empty():
		return
	_add_flakes(FAR_FLAKE_COUNT, 6.0, 11.0, 2.0, far_tint)
	_add_flakes(NEAR_FLAKE_COUNT, 9.0, 16.0, 3.0, near_tint)

func _process(delta: float) -> void:
	elapsed_time += delta
	for flake in flakes:
		var tile_rect: Rect2 = snow_tile_rects[flake["tile_index"]]
		var size: Vector2 = FLAKE_FRAME_SIZE * float(flake["scale"])
		var min_position: Vector2 = tile_rect.position + size * 0.5
		var max_position: Vector2 = tile_rect.end - size * 0.5
		var position: Vector2 = flake["position"]
		position.y += flake["speed"] * delta
		if position.y >= max_position.y:
			position = _respawn_at_snow_tile_top(flake, size)
		position.x = clampf(
			flake["base_x"] + sin(elapsed_time * 1.7 + flake["phase"]) * 3.0,
			min_position.x,
			max_position.x
		)
		flake["position"] = position
	queue_redraw()

func _draw() -> void:
	if flake_sheet == null:
		return
	for flake in flakes:
		var size: Vector2 = FLAKE_FRAME_SIZE * float(flake["scale"])
		var tile_rect: Rect2 = snow_tile_rects[flake["tile_index"]]
		var min_y := tile_rect.position.y + size.y * 0.5
		var max_y := tile_rect.end.y - size.y * 0.5
		var progress := inverse_lerp(min_y, max_y, float(flake["position"].y))
		var fade_in := clampf(progress / 0.15, 0.0, 1.0)
		var fade_out := clampf((1.0 - progress) / 0.15, 0.0, 1.0)
		var tint: Color = flake["tint"]
		tint.a *= minf(fade_in, fade_out)
		var frame_rect := Rect2(Vector2(flake["frame"] * FLAKE_FRAME_SIZE.x, 0), FLAKE_FRAME_SIZE)
		var draw_rect := Rect2(flake["position"] - size * 0.5, size)
		draw_texture_rect_region(flake_sheet, draw_rect, frame_rect, tint)

func _respawn_at_snow_tile_top(flake: Dictionary, size: Vector2) -> Vector2:
	var tile_index := randi_range(0, snow_tile_rects.size() - 1)
	var tile_rect := snow_tile_rects[tile_index]
	var min_position: Vector2 = tile_rect.position + size * 0.5
	var max_position: Vector2 = tile_rect.end - size * 0.5
	var base_x := randf_range(min_position.x, max_position.x)
	flake["tile_index"] = tile_index
	flake["base_x"] = base_x
	flake["phase"] = randf_range(0.0, TAU)
	return Vector2(base_x, min_position.y)

func _add_flakes(count: int, speed_min: float, speed_max: float, flake_scale: float, tint: Color) -> void:
	var flake_size := FLAKE_FRAME_SIZE * flake_scale
	for index in range(int(count * density)):
		var tile_index := randi_range(0, snow_tile_rects.size() - 1)
		var tile_rect := snow_tile_rects[tile_index]
		var min_position := tile_rect.position + flake_size * 0.5
		var max_position := tile_rect.end - flake_size * 0.5
		var base_x := randf_range(min_position.x, max_position.x)
		flakes.append({
			"tile_index": tile_index,
			"position": Vector2(base_x, randf_range(min_position.y, max_position.y)),
			"base_x": base_x,
			"speed": randf_range(speed_min, speed_max),
			"scale": flake_scale,
			"frame": randi_range(0, 3),
			"phase": randf_range(0.0, TAU),
			"tint": tint,
		})
