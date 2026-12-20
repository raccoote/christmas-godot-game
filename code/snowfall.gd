## Snow in three depths around the camera. Near flakes are bigger, faster and pass by quicker when the
## camera moves. Gusts of wind push them sideways, and they melt away over floors, so it never snows indoors.
extends Node2D

const FRAME_SIZE := Vector2(16.0, 16.0)
const CRYSTAL_FRAME := 3  # the big one; the frames before it are small dots
const MARGIN := 64.0      # how far outside the screen flakes live
const MELT_SPEED := 5.0   # opacity per second

class Flake:
	var position: Vector2
	var layer: FlakeLayer
	var frame: int
	var fall_speed: float
	var phase: float
	var opacity := 0.0

class FlakeLayer:
	var count: int
	var scale: float
	var fall_speed: float
	var parallax: float  # 1 = moves with the ground, more = closer to the camera
	var opacity: float
	var crystal_chance: float

	func _init(flake_count: int, flake_scale: float, speed: float, depth: float, alpha: float, crystals: float) -> void:
		count = flake_count
		scale = flake_scale
		fall_speed = speed
		parallax = depth
		opacity = alpha
		crystal_chance = crystals

@export var flake_sheet: Texture2D
@export var density := 1.0
@export var tint := Color("eef4ff")
@export var wind := 28.0        # steady sideways speed
@export var gust_wind := 85.0   # extra while a gust passes
@export var sway_width := 14.0

var flakes: Array[Flake] = []
var elapsed_time := 0.0
var last_view_position := Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # it keeps snowing during dialogue
	z_index = 1000
	material = preload("res://art/unshaded.tres")  # stays bright at night
	var view := _get_view()
	last_view_position = view.position
	for layer: FlakeLayer in [
		FlakeLayer.new(260, 3.0, 55.0, 1.0, 0.55, 0.0),
		FlakeLayer.new(150, 4.0, 85.0, 1.08, 0.8, 0.25),
		FlakeLayer.new(45, 6.0, 130.0, 1.2, 0.95, 0.6),
	]:
		for i in int(layer.count * density):
			flakes.append(_create_flake(layer, view))

func _create_flake(layer: FlakeLayer, view: Rect2) -> Flake:
	var flake := Flake.new()
	flake.layer = layer
	flake.frame = CRYSTAL_FRAME if randf() < layer.crystal_chance else randi_range(0, CRYSTAL_FRAME - 1)
	flake.fall_speed = layer.fall_speed * randf_range(0.8, 1.25)
	flake.phase = randf_range(0.0, TAU)
	flake.position = view.position + Vector2(randf(), randf()) * view.size
	return flake

func _process(delta: float) -> void:
	elapsed_time += delta
	var view := _get_view()
	var camera_movement := view.position - last_view_position
	last_view_position = view.position
	# Two slow waves that don't line up make the gusts irregular.
	var gust := maxf(sin(elapsed_time * 0.35) * sin(elapsed_time * 0.13 + 1.0), 0.0)
	var wind_speed := wind + gust_wind * gust
	for flake in flakes:
		flake.position.x += wind_speed * flake.layer.parallax * delta
		flake.position.y += flake.fall_speed * delta
		flake.position -= camera_movement * (flake.layer.parallax - 1.0)
		# Leaving on one side brings a flake back on the other.
		var wrapped := view.position + (flake.position - view.position).posmodv(view.size)
		if not wrapped.is_equal_approx(flake.position):
			flake.position = wrapped
			flake.opacity = 0.0
		var in_the_open := Level.current.is_snow(flake.position)
		flake.opacity = move_toward(flake.opacity, flake.layer.opacity if in_the_open else 0.0, MELT_SPEED * delta)
	queue_redraw()

func _draw() -> void:
	for flake in flakes:
		if flake.opacity <= 0.0:
			continue
		var color := tint
		color.a *= flake.opacity
		var size := FRAME_SIZE * flake.layer.scale
		var sway := sin(elapsed_time * 1.3 + flake.phase) * sway_width * flake.layer.parallax
		var corner := (flake.position + Vector2(sway, 0.0) - size * 0.5).round()
		draw_texture_rect_region(flake_sheet, Rect2(corner, size), Rect2(Vector2(flake.frame * FRAME_SIZE.x, 0.0), FRAME_SIZE), color)

func _get_view() -> Rect2:
	var camera := get_viewport().get_camera_2d() as SharedCamera
	return camera.get_view_rect().grow(MARGIN) if camera != null else get_viewport_rect().grow(MARGIN)
