## Shows dialogue one line at a time and pauses the game meanwhile. Any action button continues.
class_name DialogueBox
extends CanvasLayer

signal continued

const LETTERS_PER_SECOND := 45.0

var typing: Tween

@onready var speaker_label: Label = %Speaker
@onready var text_label: Label = %Text

func _ready() -> void:
	hide()

## Lines look like "Name: text". The name is optional.
func say(lines: PackedStringArray) -> void:
	if visible or lines.is_empty():
		return
	show()
	get_tree().paused = true
	for line in lines:
		_show_line(line)
		await continued
	hide()
	# Let the last button press pass, so it doesn't start the same conversation again.
	await get_tree().physics_frame
	await get_tree().physics_frame
	get_tree().paused = false

func _show_line(line: String) -> void:
	var has_speaker := line.contains(": ")
	speaker_label.text = line.get_slice(": ", 0) if has_speaker else ""
	text_label.text = line.substr(line.find(": ") + 2) if has_speaker else line
	text_label.visible_characters = 0
	typing = create_tween()
	typing.tween_property(text_label, "visible_characters", text_label.text.length(), text_label.text.length() / LETTERS_PER_SECOND)
	Sound.play("talk")

func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed("p1_action") or event.is_action_pressed("p2_action") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if typing.is_running():
			typing.kill()  # the first press finishes the line
			text_label.visible_characters = -1
		else:
			continued.emit()
