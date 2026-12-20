## Snowflakes that fall inside randomly chosen snow tiles, so it never snows indoors.
extends Node2D

const FRAME_SIZE := Vector2(16.0, 16.0)
const FRAME_COUNT := 4
const FAR_FLAKE_COUNT := 700
const NEAR_FLAKE_COUNT := 400
const SWAY_SPEED := 1.7
const SWAY_WIDTH := 3.0
const FADE := 0.15  # part of the fall spent fading in, and again fading out

class Flake:
	var area: Rect2  # where its center may go
	var position: Vector2
	var base_x: float
	var fall_speed: float
	var size: Vector2
	var frame: int
	var phase: float
	var tint: Color

@export var flake_sheet: Texture2D
@export var density := 1.0
@export var far_tint := Color("9fb4d6")
@export var near_tint := Color.WHITE

var snow_tiles: Array[Rect2] = []
var flakes: Array[Flake] = []
var elapsed_time := 0.0

@onready var floor_map: TileMapLayer = $"../FloorTilemap"

func _ready() -> void:
	var tile_size := Vector2(floor_map.tile_set.tile_size)
	var floor_to_local := global_transform.affine_inverse() * floor_map.global_transform
	for cell in floor_map.get_used_cells():
		if Snow.is_snow_cell(floor_map, cell):
			snow_tiles.append(floor_to_local * Rect2(floor_map.map_to_local(cell) - tile_size * 0.5, tile_size))
	if snow_tiles.is_empty() or flake_sheet == null:
		return
	_add_flakes(FAR_FLAKE_COUNT, 6.0, 11.0, 2.0, far_tint)
	_add_flakes(NEAR_FLAKE_COUNT, 9.0, 16.0, 3.0, near_tint)

func _add_flakes(count: int, min_speed: float, max_speed: float, flake_scale: float, tint: Color) -> void:
	for i in int(count * density):
		var flake := Flake.new()
		flake.size = FRAME_SIZE * flake_scale
		flake.fall_speed = randf_range(min_speed, max_speed)
		flake.frame = randi_range(0, FRAME_COUNT - 1)
		flake.tint = tint
		_move_to_random_tile(flake)
		flake.position.y = randf_range(flake.area.position.y, flake.area.end.y)
		flakes.append(flake)

## Puts the flake at the top of a random snow tile.
func _move_to_random_tile(flake: Flake) -> void:
	var tile: Rect2 = snow_tiles.pick_random()
	flake.area = Rect2(tile.position + flake.size * 0.5, tile.size - flake.size)
	flake.base_x = randf_range(flake.area.position.x, flake.area.end.x)
	flake.phase = randf_range(0.0, TAU)
	flake.position = Vector2(flake.base_x, flake.area.position.y)

func _process(delta: float) -> void:
	elapsed_time += delta
	for flake in flakes:
		flake.position.y += flake.fall_speed * delta
		if flake.position.y >= flake.area.end.y:
			_move_to_random_tile(flake)
		var sway := sin(elapsed_time * SWAY_SPEED + flake.phase) * SWAY_WIDTH
		flake.position.x = clampf(flake.base_x + sway, flake.area.position.x, flake.area.end.x)
	queue_redraw()

func _draw() -> void:
	for flake in flakes:
		var progress := (flake.position.y - flake.area.position.y) / flake.area.size.y
		var tint := flake.tint
		tint.a *= clampf(minf(progress, 1.0 - progress) / FADE, 0.0, 1.0)
		var frame_rect := Rect2(Vector2(flake.frame * FRAME_SIZE.x, 0.0), FRAME_SIZE)
		draw_texture_rect_region(flake_sheet, Rect2(flake.position - flake.size * 0.5, flake.size), frame_rect, tint)
