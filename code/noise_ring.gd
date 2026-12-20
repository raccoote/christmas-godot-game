## A quick expanding ring that shows where a noise was and how strong it was.
class_name NoiseRing
extends Node2D

const DURATION := 0.5
const COLOR := Color("e8e0c8")

var radius := 0.0
var strength := 0.0
var age := 0.0

static func create(at: Vector2, loudness: float, noise_strength: float) -> NoiseRing:
	var ring := NoiseRing.new()
	ring.position = at
	ring.radius = clampf(loudness * 0.2, 60.0, 260.0)
	ring.strength = noise_strength
	ring.z_index = 950
	return ring

func _process(delta: float) -> void:
	age += delta / DURATION
	if age >= 1.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var color := COLOR
	color.a = (1.0 - age) * clampf(strength * 1.5, 0.15, 0.7)
	draw_arc(Vector2.ZERO, radius * sqrt(age), 0.0, TAU, 24, color, 6.0)
