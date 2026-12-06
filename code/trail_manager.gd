extends Node2D

class StampRecord:
	var sprites: Array[Sprite2D] = []
	var position := Vector2.ZERO
	var active := false

@export var trail_texture: Texture2D
@export_range(1.0, 128.0, 1.0) var spawn_distance := 40.0
@export_range(1, 512, 1) var max_stamps := 1400
@export_range(1.0, 12.0, 1.0) var stamp_scale := 6.0

const SNOW_ATLAS_COORDS := [
	Vector2i(25, 6),
	Vector2i(25, 7),
	Vector2i(26, 5),
	Vector2i(26, 6),
	Vector2i(26, 7),
]
const TRAIL_LAYER_Z_INDEXES := [-997, -996, -995]

var floor_map: TileMapLayer
var layer_nodes: Array[Node2D] = []
var stamps: Array[StampRecord] = []
var player_travel: Dictionary = {}
var next_stamp_index := 0

func _process(_delta: float) -> void:
	var view_rect := _get_world_view_rect()
	if view_rect.size == Vector2.ZERO:
		return

	var stamp_size := Vector2(trail_texture.get_size()) / Vector2(3.0, 1.0) * stamp_scale
	for stamp in stamps:
		if not stamp.active:
			continue
		var stamp_rect := Rect2(stamp.position - stamp_size * 0.5, stamp_size)
		if stamp_rect.intersects(view_rect, true):
			continue
		stamp.active = false
		for sprite in stamp.sprites:
			sprite.visible = false

func _ready() -> void:
	floor_map = get_parent().get_node_or_null("FloorTilemap") as TileMapLayer
	for layer_index in range(3):
		var layer := Node2D.new()
		layer.name = ["WhiteLayer", "DarkBlueLayer", "LightBlueLayer"][layer_index]
		layer.z_index = TRAIL_LAYER_Z_INDEXES[layer_index]
		add_child(layer)
		layer_nodes.append(layer)

	if trail_texture == null:
		return
	for stamp_index in range(max_stamps):
		var stamp := StampRecord.new()
		for layer_index in range(layer_nodes.size()):
			var sprite := Sprite2D.new()
			sprite.texture = trail_texture
			sprite.hframes = 3
			sprite.frame = layer_index
			sprite.scale = Vector2.ONE * stamp_scale
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.visible = false
			layer_nodes[layer_index].add_child(sprite)
			stamp.sprites.append(sprite)
		stamps.append(stamp)

func _get_world_view_rect() -> Rect2:
	var viewport := get_viewport()
	if viewport.get_camera_2d() == null:
		return Rect2()
	var screen_rect := viewport.get_visible_rect()
	var inverse_canvas_transform := viewport.get_canvas_transform().affine_inverse()
	var corners := [
		inverse_canvas_transform * screen_rect.position,
		inverse_canvas_transform * Vector2(screen_rect.end.x, screen_rect.position.y),
		inverse_canvas_transform * screen_rect.end,
		inverse_canvas_transform * Vector2(screen_rect.position.x, screen_rect.end.y),
	]
	var view_rect := Rect2(corners[0], Vector2.ZERO)
	for corner in corners.slice(1):
		view_rect = view_rect.expand(corner)
	return view_rect

func update_player_trail(player: Node2D, world_position: Vector2, moving: bool, direction: Vector2) -> void:
	var player_id := player.get_instance_id()
	if not player_travel.has(player_id):
		player_travel[player_id] = {"last_position": world_position, "distance": 0.0}
		return

	var travel: Dictionary = player_travel[player_id]
	var previous_position: Vector2 = travel["last_position"]
	travel["last_position"] = world_position
	var moved_distance := previous_position.distance_to(world_position)
	if not moving or moved_distance <= 0.0:
		return

	travel["distance"] = float(travel["distance"]) + moved_distance
	if float(travel["distance"]) < spawn_distance or not _is_snow_position(world_position):
		return

	_spawn_stamp(world_position - direction.normalized() * spawn_distance)
	travel["distance"] = 0.0

func _is_snow_position(world_position: Vector2) -> bool:
	if floor_map == null:
		return false
	var cell := floor_map.local_to_map(floor_map.to_local(world_position))
	return SNOW_ATLAS_COORDS.has(floor_map.get_cell_atlas_coords(cell))

func _spawn_stamp(world_position: Vector2) -> void:
	if stamps.is_empty():
		return
	var stamp := stamps[next_stamp_index]
	next_stamp_index = (next_stamp_index + 1) % stamps.size()
	stamp.position = world_position.round()
	stamp.active = true
	for sprite in stamp.sprites:
		sprite.global_position = stamp.position
		sprite.modulate = Color.WHITE
		sprite.visible = true
		sprite.get_parent().move_child(sprite, -1)
