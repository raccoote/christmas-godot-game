## Leaves a path in the snow behind every player, which slowly fills up again, and kicks up a bit of
## snow while they walk. Stamps are reused, oldest first.
extends Node2D

# One layer per frame of the trail texture, so every stamp's outline stays below every stamp's middle.
const LAYER_Z_INDEXES: Array[int] = [-997, -996, -995]
const PUFF_AMOUNT := 10
const PUFF_COLOR := Color("e6edf5")

@export var trail_texture: Texture2D
@export_range(1.0, 128.0, 1.0) var spawn_distance := 40.0
@export_range(1, 2000, 1) var max_stamps := 1000
@export_range(1.0, 12.0, 1.0) var stamp_scale := 6.0
## Seconds until new snow starts to cover a stamp, and how long that takes.
@export var stay_time := 45.0
@export var fill_time := 15.0

var layers: Array[Node2D] = []
var stamp_tweens: Dictionary[int, Tween] = {}
var next_stamp := 0
var last_positions: Dictionary[Player, Vector2] = {}
var distances: Dictionary[Player, float] = {}  # walked since the last stamp
var puffs: Dictionary[Player, CPUParticles2D] = {}

func _ready() -> void:
	for frame in LAYER_Z_INDEXES.size():
		var layer := Node2D.new()
		layer.z_index = LAYER_Z_INDEXES[frame]
		add_child(layer)
		layers.append(layer)
		for i in max_stamps:
			layer.add_child(_create_stamp(frame))

func _physics_process(_delta: float) -> void:
	for player in Level.current.get_players():
		_follow(player)

func _follow(player: Player) -> void:
	var player_position := player.anim.global_position
	var moved := player_position.distance_to(last_positions.get(player, player_position))
	last_positions[player] = player_position
	var in_snow := player.velocity != Vector2.ZERO and moved > 0.0 and Level.current.is_snow(player_position)
	_kick_up_snow(player, in_snow)
	if player.velocity == Vector2.ZERO:
		return
	distances[player] = distances.get(player, 0.0) + moved
	if distances[player] < spawn_distance or not in_snow:
		return
	distances[player] = 0.0
	# The stamp goes behind the player, which can still be indoors when they have just stepped out.
	var stamp_position := player_position - player.velocity.normalized() * spawn_distance
	if Level.current.is_snow(stamp_position):
		_stamp(stamp_position.round())

func _kick_up_snow(player: Player, in_snow: bool) -> void:
	if not puffs.has(player):
		puffs[player] = _create_puff()
		add_child(puffs[player])
	var puff := puffs[player]
	puff.emitting = in_snow
	puff.global_position = player.global_position + Vector2(0.0, 14.0)
	puff.direction = -player.velocity.normalized() + Vector2.UP * 0.6
	puff.scale_amount_max = stamp_scale * (2.0 if player.sprinting else 1.0)
	puff.initial_velocity_max = 190.0 if player.sprinting else 90.0

func _create_puff() -> CPUParticles2D:
	var puff := CPUParticles2D.new()
	puff.amount = PUFF_AMOUNT
	puff.lifetime = 0.45
	puff.local_coords = false
	puff.spread = 35.0
	puff.gravity = Vector2(0.0, 420.0)
	puff.initial_velocity_min = 50.0
	puff.scale_amount_min = stamp_scale
	puff.scale_amount_curve = Curve.new()
	puff.scale_amount_curve.add_point(Vector2(0.0, 1.0))
	puff.scale_amount_curve.add_point(Vector2(1.0, 0.3))
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	puff.emission_rect_extents = Vector2(18.0, 4.0)
	puff.color = PUFF_COLOR
	return puff

func _create_stamp(frame: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = trail_texture
	sprite.hframes = LAYER_Z_INDEXES.size()
	sprite.frame = frame
	sprite.visible = false
	return sprite

func _stamp(world_position: Vector2) -> void:
	if stamp_tweens.has(next_stamp):
		stamp_tweens[next_stamp].kill()
	var tween := create_tween().set_parallel()
	stamp_tweens[next_stamp] = tween
	for layer in layers:
		var sprite: Sprite2D = layer.get_child(next_stamp)
		sprite.global_position = world_position
		sprite.scale = Vector2.ONE * stamp_scale
		sprite.visible = true
		layer.move_child(sprite, next_stamp)
		tween.tween_property(sprite, "scale", Vector2.ZERO, fill_time).set_delay(stay_time)
	next_stamp = (next_stamp + 1) % max_stamps
