## The screen after a house: stars and where to go next.
class_name Results
extends CanvasLayer

func _ready() -> void:
	%Retry.pressed.connect(func() -> void: Game.go_to(Level.current.scene_file_path))
	%Village.pressed.connect(Game.go_to.bind(Game.VILLAGE))
	var star_font := load("res://fonts/seguisym.ttf")
	%Stars.add_theme_font_override("font", star_font)
	%Details.add_theme_font_override("font", star_font)

func show_result(house: House, won: bool) -> void:
	get_tree().paused = true
	%Title.text = "Delivered!" if won else ("Oh no! You got caught!" if house.failure_reason == "caught" else "The sun came up...")
	%Stars.visible = won
	if won:
		var stars := house.count_stars()
		%Stars.text = "★".repeat(stars) + "☆".repeat(3 - stars)
		%Details.text = "%s Everything delivered\n%s Never caught\n%s %d seconds or more left" % [
			_mark(true),
			_mark(house.times_caught == 0),
			_mark(house.time_left >= house.star_time_left),
			roundi(house.star_time_left),
		]
	else:
		%Details.text = "%d of %d presents made it under the tree." % [house.presents_delivered, house.presents_needed]
	(%Village if won else %Retry).grab_focus()

func _mark(earned: bool) -> String:
	return "★" if earned else "☆"
