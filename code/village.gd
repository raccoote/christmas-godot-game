## The map between the houses. Replaces a level select screen.
class_name Village
extends Level

const DOOR_STEP := Vector2(0.0, 110.0)
const PLAYER_GAP := Vector2(55.0, 0.0)

## Shown once, when coming back after finishing the last house.
@export_multiline var finale: PackedStringArray

func _ready() -> void:
	_place_players_at_last_house()
	if Game.seen.has("intro"):
		intro = []
	super()

func _begin() -> void:
	Game.mark_seen("intro")
	if Game.is_everything_finished() and not Game.seen.has("finale"):
		Game.mark_seen("finale")
		Sound.play_music("finale")
		dialogue.say(finale)

## Coming out of a house puts both players in front of its door.
func _place_players_at_last_house() -> void:
	for door: HouseDoor in find_children("*", "HouseDoor", true, false):
		if door.level_id == Game.last_level:
			var players := get_players()
			players[0].send_to(door.global_position + DOOR_STEP - PLAYER_GAP)
			players[1].send_to(door.global_position + DOOR_STEP + PLAYER_GAP)
