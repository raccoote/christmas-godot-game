## Base of every place the players can walk around in. Other nodes reach shared things through Level.current.
class_name Level
extends Node2D

const SOLID_MASK := 1  # everything that blocks movement
const WALL_MASK := 2   # walls only, no furniture or trees

# Loaded by path: preloading them here would be circular, because their scripts use Level.
const DIALOGUE_BOX := "res://scenes/ui/dialogue_box.tscn"
const PAUSE_MENU := "res://scenes/ui/pause_menu.tscn"

static var current: Level

@export var title := ""
@export var music := "house"
## Colour of the unlit parts. White means daylight.
@export var darkness := Color(0.6, 0.62, 0.82)
## Shown as dialogue when the level starts. Write "Name: text".
@export_multiline var intro: PackedStringArray

var walk_grid: WalkGrid
var snow_cells: Dictionary[Vector2i, bool] = {}
var dialogue: DialogueBox

@onready var floor_map: TileMapLayer = $FloorTilemap
@onready var furniture_map: TileMapLayer = $FurnitureMap
@onready var floor_items: FloorItems = $Items

func _enter_tree() -> void:
	current = self

func _ready() -> void:
	for cell in floor_map.get_used_cells():
		if Snow.is_snow_cell(floor_map, cell):
			snow_cells[cell] = true
	var night := CanvasModulate.new()
	night.color = darkness
	add_child(night)
	dialogue = _add_ui(DIALOGUE_BOX)
	_add_ui(PAUSE_MENU)
	Sound.play_music(music)
	_start()

func _start() -> void:
	# The level's collisions exist from the second physics frame on.
	await get_tree().physics_frame
	await get_tree().physics_frame
	walk_grid = WalkGrid.new(self)
	if not intro.is_empty():
		await dialogue.say(intro)
	_begin()

func _add_ui(scene_path: String) -> Node:
	var ui := (load(scene_path) as PackedScene).instantiate()
	add_child(ui)
	return ui

## Override: runs once after the intro.
func _begin() -> void:
	pass

func get_players() -> Array[Player]:
	var players: Array[Player] = []
	players.assign(get_tree().get_nodes_in_group("players"))
	return players

## Loudness is how far away it can be heard, strength is how much it wakes a sleeper right next to it (1 = fully).
func make_noise(noise_position: Vector2, loudness: float, strength: float) -> void:
	get_tree().call_group("noise_listeners", "hear_noise", noise_position, loudness, strength)
	add_child(NoiseRing.create(noise_position, loudness, strength))

## True if nothing on the given collision layers is between two points. Players don't count.
func is_clear(from: Vector2, to: Vector2, mask: int) -> bool:
	return cast_ray(from, to, mask).is_empty()

func cast_ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	var ignored: Array[RID] = []
	for player in get_players():
		ignored.append(player.get_rid())
	var query := PhysicsRayQueryParameters2D.create(from, to, mask, ignored)
	return get_world_2d().direct_space_state.intersect_ray(query)

func is_lit(point: Vector2) -> bool:
	for lamp: Lamp in get_tree().get_nodes_in_group("lamps"):
		if lamp.lights_up(point):
			return true
	return false

func get_cell(point: Vector2) -> Vector2i:
	return floor_map.local_to_map(floor_map.to_local(point))

func is_snow(point: Vector2) -> bool:
	return snow_cells.has(get_cell(point))
