## The visible patch of floor a character can see. Walls cut it off, darkness makes players harder to spot.
class_name VisionCone
extends Polygon2D

const RAY_COUNT := 18
const DARK_SIGHT := 0.5  # share of the range that works on players standing in the dark

@export var sight_range := 480.0
@export_range(10.0, 180.0) var angle := 100.0  # in degrees
@export var feel_range := 100.0  # notices players this close, even behind them
@export var calm_color := Color(1.0, 0.95, 0.6, 0.16)
@export var alert_color := Color(0.9, 0.2, 0.25, 0.28)

func _ready() -> void:
	z_index = -900  # on the floor, below walls and furniture
	z_as_relative = false

func look(facing: Vector2, alert: bool) -> void:
	color = alert_color if alert else calm_color
	var points := PackedVector2Array([Vector2.ZERO])
	for i in RAY_COUNT + 1:
		var direction := facing.normalized().rotated(deg_to_rad(angle) * (float(i) / RAY_COUNT - 0.5))
		points.append(direction * _get_view_length(direction))
	polygon = points

## How far this direction can be seen: up to a wall, and only a part of the way if it is dark there.
func _get_view_length(direction: Vector2) -> float:
	var length := sight_range
	var wall := Level.current.cast_ray(global_position, global_position + direction * sight_range, Level.WALL_MASK)
	if wall:
		length = global_position.distance_to(wall.position)
	for step: float in [1.0, 0.75]:
		if sight_range * step <= length and Level.current.is_lit(global_position + direction * sight_range * step):
			return sight_range * step
	return minf(length, sight_range * DARK_SIGHT)

## The nearest player in view, or null.
func find_player(facing: Vector2) -> Player:
	var nearest: Player = null
	var nearest_distance := INF
	for player in Level.current.get_players():
		var distance := global_position.distance_to(player.global_position)
		if distance < nearest_distance and can_see(player, facing):
			nearest = player
			nearest_distance = distance
	return nearest

func can_see(player: Player, facing: Vector2) -> bool:
	if not player.can_be_noticed():
		return false
	var offset := player.global_position - global_position
	var distance := offset.length()
	var view_distance := sight_range if Level.current.is_lit(player.global_position) else sight_range * DARK_SIGHT
	var in_view := distance < view_distance and absf(facing.angle_to(offset)) < deg_to_rad(angle) * 0.5
	return (in_view or distance < feel_range) and Level.current.is_clear(global_position, player.global_position, Level.WALL_MASK)
