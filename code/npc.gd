## Sleeps until he hears a noise, checks where it came from, searches around a bit and goes back to bed.
## Follows any player he can see while he is up.
class_name Npc
extends Node2D

enum State { SLEEPING, WAKING, INVESTIGATING, SEARCHING, CHASING, RETURNING }

const THOUGHTS := {
	State.SLEEPING: "Zzz",
	State.WAKING: "!",
	State.INVESTIGATING: "?",
	State.SEARCHING: "?",
	State.CHASING: "!",
	State.RETURNING: "...",
}
const BODY_OFFSET := Vector2(-3.0, 0.0)  # same as the players
const TURN_TIME := 0.5  # how long he looks in each direction while searching

@export var body_shape: Shape2D  # what has to fit through gaps
@export var walk_speed := 180.0
@export var chase_speed := 260.0
@export var wake_time := 1.0
@export var sight_range := 500.0
@export var feel_range := 110.0  # notices players this close, even behind him
@export var search_stops := 3
@export var search_radius := 250.0
@export var chase_distance := 80.0  # stops this far from a player

var state := State.SLEEPING
var facing := Vector2.DOWN
var noise_position := Vector2.ZERO
var route: PackedVector2Array = []
var wait_time := 0.0
var stops_left := 0
var walk_grid: WalkGrid

@onready var bed_position := global_position
@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var thought: Label = $Thought
@onready var floor_map: TileMapLayer = $"../FloorTilemap"

func _ready() -> void:
	_set_state(State.SLEEPING)
	anim.walk(Vector2.ZERO)
	set_physics_process(false)
	await get_tree().physics_frame  # the level's collisions exist from the second physics frame on
	await get_tree().physics_frame
	_create_walk_grid()
	set_physics_process(true)

func _create_walk_grid() -> void:
	var tiles := floor_map.get_used_rect()
	var tile_size := Vector2(floor_map.tile_set.tile_size)
	var area := floor_map.global_transform * Rect2(Vector2(tiles.position) * tile_size, Vector2(tiles.size) * tile_size)
	var players: Array[RID] = []
	for player: Player in get_tree().get_nodes_in_group("players"):
		players.append(player.get_rid())
	walk_grid = WalkGrid.new(get_world_2d().direct_space_state, area, body_shape, BODY_OFFSET, players)

## Called on the "noise_listeners" group whenever something makes a sound.
func hear_noise(noise_origin: Vector2, loudness: float) -> void:
	if state == State.CHASING or walk_grid == null or global_position.distance_to(noise_origin) > loudness:
		return
	noise_position = noise_origin
	if state == State.SLEEPING:
		wait_time = wake_time
		_set_state(State.WAKING)
	elif state != State.WAKING:
		_investigate()

func _physics_process(delta: float) -> void:
	if state == State.SLEEPING:
		return
	var player: Player = null if state == State.WAKING else _find_visible_player()
	if player != null:
		_chase(player)
	if wait_time > 0.0:
		_wait(delta)
	elif not route.is_empty():
		_follow_route(delta)
	elif player != null:
		anim.look(facing)
	else:
		_choose_next_step()

## Runs when he has nothing left to wait for and nowhere left to walk.
func _choose_next_step() -> void:
	match state:
		State.WAKING:
			_investigate()
		State.INVESTIGATING, State.CHASING:
			stops_left = search_stops
			_set_state(State.SEARCHING)
			wait_time = TURN_TIME * 4.0
		State.SEARCHING when stops_left > 0:
			stops_left -= 1
			wait_time = TURN_TIME * 4.0
			var direction := Vector2.from_angle(randf_range(0.0, TAU))
			route = walk_grid.get_route(global_position, noise_position + direction * randf_range(0.4, 1.0) * search_radius)
		State.SEARCHING:
			route = walk_grid.get_route(global_position, bed_position)
			route.append(bed_position)
			_set_state(State.RETURNING)
		State.RETURNING:
			facing = Vector2.DOWN
			anim.walk(Vector2.ZERO)
			_set_state(State.SLEEPING)

func _investigate() -> void:
	wait_time = 0.0
	route = walk_grid.get_route(global_position, noise_position)
	_set_state(State.INVESTIGATING)

func _chase(player: Player) -> void:
	wait_time = 0.0
	facing = global_position.direction_to(player.global_position)
	noise_position = player.global_position  # where to search if he loses them
	if global_position.distance_to(player.global_position) > chase_distance:
		route = walk_grid.get_route(global_position, player.global_position)
	else:
		route.clear()
	_set_state(State.CHASING)

func _wait(delta: float) -> void:
	wait_time -= delta
	if state == State.SEARCHING:
		# Turn a quarter every TURN_TIME.
		facing = Vector2.DOWN.rotated(ceilf(wait_time / TURN_TIME) * PI / 2.0)
		anim.look(facing)

func _follow_route(delta: float) -> void:
	var chasing := state == State.CHASING
	var distance_left := (chase_speed if chasing else walk_speed) * delta
	if not chasing and global_position != route[0]:
		facing = global_position.direction_to(route[0])
	while not route.is_empty():
		var distance_to_point := global_position.distance_to(route[0])
		if distance_to_point > distance_left:
			global_position = global_position.move_toward(route[0], distance_left)
			break
		global_position = route[0]
		distance_left -= distance_to_point
		route.remove_at(0)
	anim.walk(facing, chasing)

func _find_visible_player() -> Player:
	var nearest: Player = null
	var nearest_distance := sight_range
	for player: Player in get_tree().get_nodes_in_group("players"):
		var distance := global_position.distance_to(player.global_position)
		if distance > nearest_distance or player.is_hidden():
			continue
		var in_view := facing.dot(global_position.direction_to(player.global_position)) > 0.3
		if (in_view or distance < feel_range) and player.can_reach(global_position, Player.WALL_MASK):
			nearest = player
			nearest_distance = distance
	return nearest

func _set_state(new_state: State) -> void:
	state = new_state
	thought.text = THOUGHTS[state]
