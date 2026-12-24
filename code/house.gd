## A level with a job: put every present under the tree and get back to the sleigh before time runs out.
class_name House
extends Level

signal changed  # presents, catches or patience: the HUD redraws

const HUD := "res://scenes/ui/hud.tscn"
const RESULTS := "res://scenes/ui/results.tscn"

@export var level_id := ""
@export var presents_needed := 4
@export var time_limit := 240.0
## Finish with at least this many seconds left for the time star.
@export var star_time_left := 90.0
@export_multiline var outro: PackedStringArray

var time_left := 0.0
var presents_delivered := 0
var times_caught := 0
var times_seen := 0
var running := false
var failing := false
var failure_reason := ""
var start_positions: Dictionary[Player, Vector2] = {}

@onready var mistletoe := get_node_or_null("Mistletoe")

func _ready() -> void:
	time_left = time_limit
	_add_ui(HUD)
	super()
	for player in get_players():
		start_positions[player] = player.global_position
	for sleeper in get_tree().get_nodes_in_group("sleepers"):
		sleeper.spotted.connect(func(): times_seen += 1; changed.emit())

func _begin() -> void:
	running = true

func _physics_process(delta: float) -> void:
	if not running:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left == 0.0:
		_finish(false)

func is_everything_delivered() -> bool:
	return presents_delivered >= presents_needed

func deliver_present() -> void:
	presents_delivered += 1
	Sound.play("deliver")
	if is_everything_delivered():
		Sound.play("all_delivered")
	changed.emit()

## Called by the sleigh once everyone is on board.
func leave() -> void:
	if running and is_everything_delivered() and _mistletoe_ok():
		_finish(true)

## The mistletoe kiss must be shared before the level can end.
func _mistletoe_ok() -> bool:
	return mistletoe == null or mistletoe.kissed

## True once the mistletoe kiss has been shared (or there is no mistletoe).
func is_kiss_done() -> bool:
	return mistletoe == null or mistletoe.kissed

## Getting caught: players flicker and freeze in place, then the level fails after 2 seconds.
## The catching sleeper stays put and says "Santa?" while the others return to bed.
func catch_player(player: Player, catcher: Sleeper) -> void:
	if not running or failing:
		return
	failing = true
	failure_reason = "caught"
	times_caught += 1
	Sound.play("caught")
	player.drop_everything()
	for each in get_players():
		each.safe_left = Player.SAFE_TIME
		each.get_caught()
	for each in get_tree().get_nodes_in_group("sleepers"):
		var sleeper := each as Sleeper
		if sleeper == catcher:
			sleeper.stay_and_say("Santa?")
		else:
			sleeper.go_back_to_bed()
	changed.emit()
	await get_tree().create_timer(2.0).timeout
	if running:
		_finish(false)

func count_stars() -> int:
	return 1 + int(times_caught == 0) + int(time_left >= star_time_left)

func _finish(won: bool) -> void:
	running = false
	if won:
		if not outro.is_empty():
			await dialogue.say(outro)
		Game.complete_level(level_id, count_stars())
	Sound.play("level_won" if won else "level_lost")
	var results: Results = _add_ui(RESULTS)
	results.show_result(self, won)
