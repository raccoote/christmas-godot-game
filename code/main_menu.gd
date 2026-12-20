extends Control

func _ready() -> void:
	Sound.play_music("menu")
	var has_progress := not Game.seen.is_empty()
	%Continue.visible = has_progress
	%Continue.pressed.connect(Game.go_to.bind(Game.VILLAGE))
	%NewGame.pressed.connect(_start_new_game)
	%Quit.pressed.connect(_quit)
	(%Continue if has_progress else %NewGame).grab_focus()

func _start_new_game() -> void:
	Game.reset_progress()
	Game.go_to(Game.VILLAGE)

func _quit() -> void:
	Game.save()
	get_tree().quit()
