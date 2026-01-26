extends AnimatedSprite2D

var accessible = false
var who_opened = -1
var frame_to_item = {0 : "milk", 1: "ice", 2: "boba"}
var current_frame = 0

@onready var fridge: Area2D = $"../Items/Fridge"


func _process(delta: float) -> void:
	if accessible:
		var move_up := "p%d_up" % who_opened
		var move_down := "p%d_down" % who_opened
		
		if Input.is_action_just_pressed(move_up):
			current_frame -= 1
		elif Input.is_action_just_pressed(move_down):
			current_frame += 1
			
		current_frame = max(min(current_frame, 2), 0)
		frame = current_frame
		fridge.item_to_be_given = frame_to_item[frame]

func open_fridge(who_opened_fridge):
	current_frame = 0
	accessible = true
	visible = true
	who_opened = who_opened_fridge
	
func close_fridge():
	accessible = false
	visible = false
	fridge.item_to_be_given = "fridge"
	who_opened = -1
