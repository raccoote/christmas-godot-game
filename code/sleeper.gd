## Sleeps until the noise around him fills his meter. Then he checks where it came from, searches a bit
## and goes back to bed. Chases any player he sees while he is up.
class_name Sleeper
extends Walker

signal spotted

enum State { SLEEPING, WAKING, INVESTIGATING, SEARCHING, CHASING, RETURNING }
enum Type { NORMAL, HEAVY, LIGHT, INSOMNIAC }

const SENSITIVITY := { Type.NORMAL: 1.0, Type.HEAVY: 0.5, Type.LIGHT: 1.7, Type.INSOMNIAC: 1.0 }
const THOUGHTS := {
	State.SLEEPING: "Zzz",
	State.WAKING: "!",
	State.INVESTIGATING: "?",
	State.SEARCHING: "?",
	State.CHASING: "!",
	State.RETURNING: "...",
}
const TURN_TIME := 0.5  # how long he looks in each direction while searching
const QUIETEST_NOISE := 0.03  # awake, he ignores anything below this

@export var type := Type.NORMAL
@export var chase_speed := 260.0
@export var catch_distance := 70.0
@export var wake_time := 1.0
@export var calm_down_per_second := 0.08
@export var search_stops := 3
@export var search_radius := 250.0
## An insomniac gets up by himself after a random time between these.
@export var insomnia_time := Vector2(20.0, 40.0)

var state := State.SLEEPING
var wakefulness := 0.0  # 1 = awake
var noise_position := Vector2.ZERO
var wait_time := 0.0
var stops_left := 0
var time_to_insomnia := INF
var caught := false

@onready var bed_position := global_position
@onready var anim: CharacterSprite = $AnimatedSprite2D
@onready var meter: ProgressBar = $Meter
@onready var vision: VisionCone = $VisionCone

func _ready() -> void:
	vision.visible = false
	add_to_group("noise_listeners")
	add_to_group("sleepers")
	_fall_asleep()

## Called on the "noise_listeners" group by Level.make_noise().
func hear_noise(noise_origin: Vector2, loudness: float, strength: float) -> void:
	var closeness := 1.0 - global_position.distance_to(noise_origin) / loudness
	var heard: float = strength * closeness * SENSITIVITY[type]
	if closeness <= 0.0 or state == State.CHASING:
		return
	if state == State.SLEEPING:
		noise_position = noise_origin
		wakefulness += heard
		if wakefulness >= 1.0:
			_wake_up()
	elif heard >= QUIETEST_NOISE:
		noise_position = noise_origin
		if state != State.WAKING:
			_investigate()

func _physics_process(delta: float) -> void:
	meter.visible = state == State.SLEEPING and wakefulness > 0.0
	meter.value = wakefulness
	#vision.visible = state not in [State.SLEEPING, State.WAKING]
	if caught:
		return
	if state == State.SLEEPING:
		_sleep(delta)
		return
	var player: Player = null
	if state != State.WAKING and state != State.RETURNING:
		player = vision.find_player(facing)
		vision.look(facing, player != null)
	if player != null:
		_chase(player)
	if wait_time > 0.0:
		_wait(delta)
	elif is_walking():
		var chasing := state == State.CHASING
		follow_route((chase_speed if chasing else walk_speed) * delta, not chasing)
		anim.walk(facing, chasing)
	elif player == null:
		_choose_next_step()

func _sleep(delta: float) -> void:
	wakefulness = maxf(wakefulness - calm_down_per_second * delta, 0.0)
	time_to_insomnia -= delta
	if time_to_insomnia <= 0.0 and Level.current.walk_grid != null:
		noise_position = global_position + Vector2.from_angle(randf_range(0.0, TAU)) * 700.0
		_wake_up()

func _wake_up() -> void:
	wakefulness = 1.0
	wait_time = wake_time
	Sound.play("wake_up", global_position)
	_set_state(State.WAKING)

func _fall_asleep() -> void:
	wakefulness = 0.0
	facing = Vector2.DOWN
	if type == Type.INSOMNIAC:
		time_to_insomnia = randf_range(insomnia_time.x, insomnia_time.y)
	_set_state(State.SLEEPING)
	anim.play_pose("side")

## Runs when he has nothing left to wait for and nowhere left to walk.
func _choose_next_step() -> void:
	match state:
		State.WAKING:
			_investigate()
		State.INVESTIGATING, State.CHASING:
			_switch_off_nearby_device()
			stops_left = search_stops
			wait_time = TURN_TIME * 4.0
			_set_state(State.SEARCHING)
		State.SEARCHING when stops_left > 0:
			stops_left -= 1
			wait_time = TURN_TIME * 4.0
			var direction := Vector2.from_angle(randf_range(0.0, TAU))
			walk_to(noise_position + direction * randf_range(0.4, 1.0) * search_radius)
		State.SEARCHING:
			go_back_to_bed()
		State.RETURNING:
			_fall_asleep()

func _investigate() -> void:
	wait_time = 0.0
	walk_to(noise_position)
	_set_state(State.INVESTIGATING)

func go_back_to_bed() -> void:
	if state == State.SLEEPING:
		return
	wait_time = 0.0
	walk_to(bed_position)
	route.append(bed_position)
	_set_state(State.RETURNING)

## Stays in place and shows a thought bubble while the level fails.
func stay_and_say(message: String) -> void:
	route.clear()
	caught = true
	thought.text = message

func _switch_off_nearby_device() -> void:
	for device: Device in get_tree().get_nodes_in_group("devices"):
		if device.on and global_position.distance_to(device.global_position) < 200.0:
			device.set_on(false)

func _chase(player: Player) -> void:
	if state != State.CHASING:
		Sound.play("spotted", global_position)
		_set_state(State.CHASING)
	wait_time = 0.0
	facing = global_position.direction_to(player.global_position)
	noise_position = player.global_position  # where to search if he loses them
	if global_position.distance_to(player.global_position) > catch_distance:
		walk_to(player.global_position)
		return
	route.clear()
	if Level.current is House:
		(Level.current as House).catch_player(player, self)

func _wait(delta: float) -> void:
	wait_time -= delta
	if state == State.SEARCHING:
		# Turn a quarter every TURN_TIME.
		facing = Vector2.DOWN.rotated(ceilf(wait_time / TURN_TIME) * PI / 2.0)
		anim.look(facing)

func _set_state(new_state: State) -> void:
	state = new_state
	thought.text = THOUGHTS[state]
	if thought.text == "!":
		spotted.emit()
