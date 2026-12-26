## A button that displays and rebinds one InputMap action.
class_name RebindButton
extends Button

@export var action := ""

var _listening := false

func _ready() -> void:
	add_to_group("rebind_buttons")
	_update_label()
	pressed.connect(_start_rebind)

func _start_rebind() -> void:
	_listening = true
	text = "Press a key..."
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if not _listening:
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_listening = false
		set_process_input(false)
		_update_label()
		return
	# Find any other rebind button already using this key and swap.
	var new_key := event
	for btn in get_tree().get_nodes_in_group("rebind_buttons"):
		if btn == self or not (btn is RebindButton):
			continue
		var other := btn as RebindButton
		var other_events := InputMap.action_get_events(other.action)
		if other_events.is_empty():
			continue
		var same_key: bool = (other_events[0].physical_keycode != 0 and other_events[0].physical_keycode == new_key.physical_keycode) or (other_events[0].keycode != 0 and other_events[0].keycode == new_key.keycode)
		if not same_key:
			continue
		# Swap: give this button's old binding to the other.
		var my_events := InputMap.action_get_events(action)
		InputMap.action_erase_events(other.action)
		if not my_events.is_empty():
			InputMap.action_add_event(other.action, my_events[0])
		other._update_label()
		break
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, new_key)
	_listening = false
	set_process_input(false)
	_update_label()

func _update_label() -> void:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		text = "None"
		return
	text = events[0].as_text().split(" - ")[0]
