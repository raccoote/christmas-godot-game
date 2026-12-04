extends Camera2D

@export var first_player_path: NodePath
@export var second_player_path: NodePath
@export_range(0.0, 512.0, 1.0) var viewport_margin := 96.0
@export_range(0.1, 1.0, 0.05) var minimum_zoom := 0.35
@export_range(0.1, 20.0, 0.1) var zoom_smoothing := 5.0

var first_player: Node2D
var second_player: Node2D

func _ready() -> void:
	first_player = get_node_or_null(first_player_path) as Node2D
	second_player = get_node_or_null(second_player_path) as Node2D
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()
	_update_camera(1.0)

func _physics_process(delta: float) -> void:
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	if not is_instance_valid(first_player) and not is_instance_valid(second_player):
		return

	var first_position := first_player.global_position if is_instance_valid(first_player) else second_player.global_position
	var second_position := second_player.global_position if is_instance_valid(second_player) else first_position
	var midpoint := (first_position + second_position) * 0.5
	global_position = midpoint.round()

	var visible_size := get_viewport_rect().size - Vector2.ONE * viewport_margin * 2.0
	visible_size = visible_size.max(Vector2.ONE)
	var player_span := (first_position - second_position).abs() + Vector2.ONE * 128.0
