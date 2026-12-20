## Leaves a trail in the snow behind every player. Stamps are reused, oldest first, and hidden once off screen.
extends Node2D

# One layer per frame of the trail texture, so every stamp's outline stays below every stamp's middle.
const LAYER_Z_INDEXES: Array[int] = [-997, -996, -995]

@export var trail_texture: Texture2D
@export_range(1.0, 128.0, 1.0) var spawn_distance := 40.0
@export_range(1, 2000, 1) var max_stamps := 1400
@export_range(1.0, 12.0, 1.0) var stamp_scale := 6.0

var layers: Array[Node2D] = []
var last_positions: Dictionary[Player, Vector2] = {}
var distances: Dictionary[Player, float] = {}  # walked since the last stamp

@onready var floor_map: TileMapLayer = $"../FloorTilemap"

func _ready() -> void:
	for frame in LAYER_Z_INDEXES.size():
		var layer := Node2D.new()
		layer.z_index = LAYER_Z_INDEXES[frame]
		add_child(layer)
		layers.append(layer)
		for i in max_stamps:
			layer.add_child(_create_stamp(frame))

func _physics_process(_delta: float) -> void:
	for player: Player in get_tree().get_nodes_in_group("players"):
		_follow(player)
	_hide_stamps_off_screen()

func _follow(player: Player) -> void:
	var player_position := player.anim.global_position
	var moved := player_position.distance_to(last_positions.get(player, player_position))
	last_positions[player] = player_position
	if player.velocity == Vector2.ZERO or moved == 0.0:
		return
	distances[player] = distances.get(player, 0.0) + moved
	if distances[player] < spawn_distance or not _is_snow(player_position):
		return
	distances[player] = 0.0
	# The stamp goes behind the player, which can still be indoors when they have just stepped out.
	var stamp_position := player_position - player.velocity.normalized() * spawn_distance
	if _is_snow(stamp_position):
		_stamp(stamp_position.round())

func _is_snow(world_position: Vector2) -> bool:
	return Snow.is_snow_cell(floor_map, floor_map.local_to_map(floor_map.to_local(world_position)))

func _create_stamp(frame: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = trail_texture
	sprite.hframes = LAYER_Z_INDEXES.size()
	sprite.frame = frame
	sprite.scale = Vector2.ONE * stamp_scale
	sprite.visible = false
	return sprite

func _stamp(world_position: Vector2) -> void:
	for layer in layers:
		var sprite: Sprite2D = layer.get_child(0)  # the oldest, because used ones move to the end
		sprite.global_position = world_position
		sprite.visible = true
		layer.move_child(sprite, -1)

func _hide_stamps_off_screen() -> void:
	var camera := get_viewport().get_camera_2d() as SharedCamera
	if camera == null:
		return
	var stamp_size: Vector2 = layers[0].get_child(0).get_rect().size * stamp_scale
	var view := camera.get_view_rect().grow(stamp_size.y * 0.5)
	for i in max_stamps:
		# Stamps have the same index in every layer.
		var sprite: Sprite2D = layers[0].get_child(i)
		if sprite.visible and not view.has_point(sprite.global_position):
			for layer in layers:
				layer.get_child(i).visible = false
