extends Area2D

@export var item_to_be_given := ""
@export var cooldown_time := 0.3
@onready var fridge_ui: AnimatedSprite2D = $"../../FridgeUi"

@onready var item_bot_right: AnimatedSprite2D = $"../../TableTops/ItemBotRight"

var players_inside: Array[CharacterBody2D] = []
var cooldowns := {} # player -> time left
var craft_result := ""

const RAW_INGREDIENTS := ["milk","caramel","strawberry","matcha","coffeebeans","clear", "ice", "whiskey", "boba"]
const FRIDGE_INGREDIENTS := ["milk", "ice", "boba"]
const RECIPES := {
	"espresso": ["coffeebeans", "coffeemachine"],
	"frothed_milk": ["milk", "oven"],
	"matcha_warm": ["matcha", "oven"],
	"matcha_latte": ["frothed_milk", "matcha_warm"],
	"matcha_caramel": ["matcha_latte", "caramel"],
	"cappuccino": ["espresso", "frothed_milk"],
	"latte": ["espresso", "milk"],
	"americano": ["espresso", "ice"],
	"strawberry_latte": ["iced_latte", "strawberry"],
	"strawberry_matcha": ["matcha_latte", "strawberry_milk"],
	"strawberry_milk": ["milk", "strawberry"],
	"strawberry_smoothie": ["strawberry_milk", "frothed_milk"],
	"frappe": ["coffeebeans", "ice"],
	"iced_latte":["americano","milk"],
	"boba_latte":["iced_latte","boba"],
	"boba_strawberry":["strawberry_milk","boba"],
	"boba_matcha":["matcha_latte","boba"]
	#"irish"
	#"americano_cocktail"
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
		if not Input.is_action_just_pressed(action):
			continue
		var lock_time := 0.1
		var anim_name := ""
		var orientation := 0 # left / right only
		var change_item_immediately := false
		match name:
			"CoffeeMachine":
				lock_time = 4.0
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"Sink":
				lock_time = 0.5
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"Oven":
				lock_time = 4.0
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"CashRegister":
				lock_time = 1.0
				anim_name = "side_%d" % player.character_id
				orientation = -1
			"Fridge":
				lock_time = 0.01
				anim_name = "up_%d" % player.character_id
			"TableBotRight2":
				lock_time = 0.3
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"TableTopRight2":
				lock_time = 0.3
				anim_name = "side_%d" % player.character_id
				orientation = 1
			"TableBotLeft2":
				lock_time = 0.3
				anim_name = "side_%d" % player.character_id
				orientation = -1
			"TableTopLeft2":
				lock_time = 0.3
				anim_name = "side_%d" % player.character_id
				orientation = -1
			"TableBotRight1":
				lock_time = 0.3
				anim_name = "up_%d" % player.character_id
			"TableTopRight1":
				lock_time = 0.3
				anim_name = "down_%d" % player.character_id
			"TableBotLeft1":
				lock_time = 0.3
				anim_name = "up_%d" % player.character_id
			"TableTopLeft1":
				lock_time = 0.3
				anim_name = "down_%d" % player.character_id
		if name.begins_with("Table"):
			var table_item: AnimatedSprite2D = null

			if name.contains("BotRight"):
				table_item = $"../../TableTops/ItemBotRight"
			elif name.contains("BotLeft"):
				table_item = $"../../TableTops/ItemBotLeft"
			elif name.contains("TopRight"):
				table_item = $"../../TableTops/ItemTopRight"
			elif name.contains("TopLeft"):
				table_item = $"../../TableTops/ItemTopLeft"

			if table_item:
				item_to_be_given = table_item.animation

				if player.inventory.size() != 0:
					table_item.animation = player.inventory[-1]
				else:
					table_item.animation = "clear"
		if (player.inventory.size()==1 and player.inventory[-1] == item_to_be_given):
			player.give_item("clear", lock_time, anim_name, orientation, true) 
			continue
		#if (player.inventory.has(item_to_be_given) or player.inventory.size()>4 and item_to_be_given != "clear"):
		#	continue
		if (item_to_be_given == "fridge"):
			fridge_ui.open_fridge(player.player_index)
			player.give_item("", 10000, anim_name)
			continue
		player.inventory.append(item_to_be_given)
		craft_result = _try_craft(player.inventory)
		if craft_result == "" and !is_raw_item(item_to_be_given):
			player.inventory.erase(item_to_be_given)
			continue
		if craft_result == "" and is_raw_item(item_to_be_given):
			craft_result = item_to_be_given
			change_item_immediately = true
		
		player.give_item(craft_result, lock_time, anim_name, orientation, change_item_immediately)
		if (item_to_be_given in FRIDGE_INGREDIENTS):
			fridge_ui.close_fridge()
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
