extends Area2D

@export var item_to_be_given := ""
@export var cooldown_time := 0.3

var players_inside: Array[CharacterBody2D] = []
var cooldowns := {} # player -> time left
var craft_result := ""

const RAW_INGREDIENTS := ["milk","caramel","strawberry","matcha","coffeebeans","clear"]
const RECIPES := {
	"espresso": ["coffeebeans", "coffeemachine"],
	"frothed_milk": ["milk", "oven"],
	"matcha_warm": ["matcha", "oven"],
	"matcha_latte": ["frothed_milk", "matcha_warm"],
	"matcha_caramel": ["matcha_latte", "caramel"],
	"cappuccino": ["espresso", "frothed_milk"],
	"americano": ["espresso", "milk"],
	#"strawberry_latte": ["milk", "strawberry"],
	#"marocchino": ["espresso", "milk", "caramel"],
	#"mocha": ["espresso", "milk", "caramel"],
	#"irish_coffee": ["espresso", "milk", "caramel"],
	#"fredo_espresso": ["espresso", "ice"],
	#"fredo_cappuccino": ["espresso", "frothed_milk", "ice"],
	#"caramel_fredo_espresso": ["espresso", "caramel", "ice"],
	#"chocolate_milk": ["milk", "caramel"],
}

func _physics_process(delta: float) -> void:
	for player in players_inside:
		if cooldowns.has(player):
			cooldowns[player] -= delta
			if cooldowns[player] > 0:
				continue
			else:
				cooldowns.erase(player)
		var action := "p%d_action" % player.player_index
		if not Input.is_action_pressed(action):
			continue
		var lock_time := 0.1
		var anim_name := ""
		var orientation := 0
		var change_item_immediately := false
		match name:
			"CoffeeMachine":
				lock_time = 3.0
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"Sink":
				lock_time = 0.5
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"Oven":
				lock_time = 2.0
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"CashRegister":
				lock_time = 1.0
				anim_name = "side_%d" % player.character_id
				orientation = -1
		player.inventory.append(item_to_be_given)
		craft_result = _try_craft(player.inventory)
		if craft_result == "" and !is_raw_item(item_to_be_given):
			player.inventory.erase(item_to_be_given)
			continue
		if craft_result == "" and is_raw_item(item_to_be_given):
			craft_result = item_to_be_given
			change_item_immediately = true
		player.give_item(craft_result, lock_time, anim_name, orientation, change_item_immediately)
		cooldowns[player] = cooldown_time

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body not in players_inside:
		players_inside.append(body)

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		players_inside.erase(body)
		

func _try_craft(inventory: Array) -> String:
	var last_crafted: String = ""
	var crafted_this_round: bool = true
	var attempts: int = 0
	while crafted_this_round and attempts < 3:
		crafted_this_round = false
		attempts += 1
		for result in RECIPES.keys():
			var ingredients = RECIPES[result].duplicate()
			for item in inventory:
				if item in ingredients:
					ingredients.erase(item)
			if ingredients.is_empty():
				for used in RECIPES[result]:
					inventory.erase(used)
				inventory.append(result)
				last_crafted = result
				crafted_this_round = true
				break
	return last_crafted

func is_raw_item(item: String) -> bool:
	return RAW_INGREDIENTS.has(item)
