## Esc opens and closes it. Doesn't open over dialogue or other menus, which pause the game themselves.
class_name PauseMenu
extends CanvasLayer

@onready var resume_button: Button = %Resume
@onready var village_button: Button = %Village

func _ready() -> void:
	hide()
	resume_button.pressed.connect(_set_open.bind(false))
	%Restart.pressed.connect(func() -> void: Game.go_to(Level.current.scene_file_path))
	village_button.pressed.connect(Game.go_to.bind(Game.VILLAGE))
	%Menu.pressed.connect(Game.go_to.bind(Game.MENU))
	village_button.visible = not Level.current is Village
	%Restart.visible = not Level.current is Village

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (visible or not get_tree().paused):
		get_viewport().set_input_as_handled()
		_set_open(not visible)

func _set_open(open: bool) -> void:
	visible = open
	get_tree().paused = open
	Sound.play("menu_open" if open else "menu_close")
	if open:
		resume_button.grab_focus()
	else:
		Game.save()  # the volume may have changed
