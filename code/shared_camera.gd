## Follows the middle of all players.
class_name SharedCamera
extends Camera2D

# Player positions are at the feet; aim at the middle of the sprite so the view is even above and below.
const SPRITE_CENTER_OFFSET := Vector2(0.0, -30.0)

func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()
	_follow_players()

func _physics_process(_delta: float) -> void:
	_follow_players()

func get_view_rect() -> Rect2:
	var size := get_viewport_rect().size / zoom
	return Rect2(get_screen_center_position() - size * 0.5, size)

func _follow_players() -> void:
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return
	var area := Rect2(players[0].global_position, Vector2.ZERO)
	for player: Player in players:
		area = area.expand(player.global_position)
	global_position = (area.get_center() + SPRITE_CENTER_OFFSET).round()
