class_name Boundary
extends Area2D

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	var node: Node = area
	while node != null:
		if node is Sleeper:
			node.go_back_to_bed()
			return
		node = node.get_parent()
