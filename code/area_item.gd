extends Area2D

@export var item_to_be_given := ""
@export var cooldown_time := 0.3


var players_inside: Array[CharacterBody2D] = []
var cooldowns := {} # player -> time left


func _physics_process(delta: float) -> void:
	for player in players_inside:
		if cooldowns.has(player):
			cooldowns[player] -= delta
			if cooldowns[player] > 0:
				continue
			else:
				cooldowns.erase(player)
		var action := "p%d_action" % player.player_index
		if not Input.is_action_just_pressed(action):
			continue
		var lock_time := 0.1
		var anim_name := ""
		var orientation := 0 # left / right only
		var change_item_immediately := false

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body not in players_inside:
		players_inside.append(body)

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		players_inside.erase(body)
