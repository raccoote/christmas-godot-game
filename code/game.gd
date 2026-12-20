## Switches between scenes and remembers progress and settings.
extends Node

const SAVE_PATH := "user://save.cfg"
const MENU := "res://scenes/ui/main_menu.tscn"
const VILLAGE := "res://scenes/levels/village.tscn"
const FADE_TIME := 0.35
## Houses in the order they unlock.
const LEVELS: Array[String] = ["house_1", "house_2", "house_3", "house_4"]

var stars: Dictionary[String, int] = {}
var seen: Array[String] = []  # parts of the story that were already shown
var last_level := ""

var _save := ConfigFile.new()
var _fade := ColorRect.new()
var _switching := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade.color = Color("1c1a24")
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	_load()

func go_to(scene_path: String) -> void:
	if _switching:
		return
	_switching = true
	get_tree().paused = true
	await _fade_to(1.0)
	get_tree().change_scene_to_file(scene_path)
	await get_tree().scene_changed
	get_tree().paused = false
	_switching = false
	_fade_to(0.0)

func play_level(level_id: String) -> void:
	last_level = level_id
	go_to("res://scenes/levels/%s.tscn" % level_id)

func is_unlocked(level_id: String) -> bool:
	var index := LEVELS.find(level_id)
	return index <= 0 or stars.has(LEVELS[index - 1])

func is_everything_finished() -> bool:
	return LEVELS.all(func(id: String) -> bool: return stars.has(id))

func complete_level(level_id: String, new_stars: int) -> void:
	stars[level_id] = maxi(new_stars, stars.get(level_id, 0))
	save()

func mark_seen(story_part: String) -> void:
	if not seen.has(story_part):
		seen.append(story_part)
		save()

func reset_progress() -> void:
	stars.clear()
	seen.clear()
	last_level = ""
	save()

## The name of the key for an input action, for button prompts.
func get_key_name(action: String) -> String:
	var key := InputMap.action_get_events(action)[0] as InputEventKey
	var code := key.physical_keycode
	return String.chr(code) if code < 128 else OS.get_keycode_string(code)

func set_volume(bus: String, volume: float) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), volume)

func get_volume(bus: String) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))

func save() -> void:
	_save.set_value("progress", "stars", stars)
	_save.set_value("progress", "seen", seen)
	for bus in ["Music", "Sfx"]:
		_save.set_value("volume", bus, get_volume(bus))
	_save.save(SAVE_PATH)

func _load() -> void:
	if _save.load(SAVE_PATH) != OK:
		return
	stars.assign(_save.get_value("progress", "stars", {}))
	seen.assign(_save.get_value("progress", "seen", []))
	for bus in ["Music", "Sfx"]:
		set_volume(bus, _save.get_value("volume", bus, 1.0))

func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, FADE_TIME)
	await tween.finished
