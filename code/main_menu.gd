extends Control

func _ready() -> void:
	Sound.play_music("menu")
	var has_progress := not Game.seen.is_empty()
	%Continue.visible = has_progress
	%Continue.pressed.connect(Game.go_to.bind(Game.VILLAGE))
	%NewGame.pressed.connect(_start_new_game)
	%Settings.pressed.connect(_open_settings)
	%Back.pressed.connect(_close_settings)
	%Quit.pressed.connect(_quit)
	(%Continue if has_progress else %NewGame).grab_focus()

func _open_settings() -> void:
	%Continue.visible = false
	%NewGame.visible = false
	%Quit.visible = false
	%Settings.visible = false
	%Back.visible = true
	%Panel.visible = true

func _close_settings() -> void:
	%Back.visible = false
	%Panel.visible = false
	var has_progress := not Game.seen.is_empty()
	%Continue.visible = has_progress
	%NewGame.visible = true
	%Settings.visible = true
	%Quit.visible = true

func _start_new_game() -> void:
	Game.reset_progress()
	Game.go_to(Game.VILLAGE)

func _quit() -> void:
	Game.save()
	get_tree().quit()
