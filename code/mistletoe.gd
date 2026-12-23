## Hanging above: once every gift is delivered, both players must kiss under it
## before Santa will drive everyone home.
class_name Mistletoe
extends Interactable

const KISS_TIME := 1.5

## Whether the kiss for this level has already been shared.
var kissed := false

## Players currently standing in the area under the mistletoe.
var players_in: Array[Player] = []

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("interactables")
	monitoring = true
	monitorable = true

func _physics_process(_delta: float) -> void:
	players_in.clear()
	for body in get_overlapping_bodies():
		if body is Player:
			players_in.append(body)

func get_prompt(player: Player) -> String:
	var house := Level.current as House
	if not kissed and players_in.size() == 2 and house != null and house.is_everything_delivered():
		return "Kiss"
	return ""

func interact(player: Player) -> void:
	if kissed or players_in.size() != 2:
		return
	var house := Level.current as House
	if house == null or not house.is_everything_delivered():
		return
	var other: Player = null
	for p in players_in:
		if p != player:
			other = p
			break
	if other == null:
		return
	_await_kiss(player, other)

## Takes over both players, makes them look at each other, shows a heart,
## then marks the mistletoe as kissed so Santa lets them finish.
func _await_kiss(a: Player, b: Player) -> void:
	a.begin_kiss(b, KISS_TIME)
	b.begin_kiss(a, KISS_TIME)
	Sound.play("kiss")
	var heart := _make_heart()
	add_child(heart)
	var mid := (a.global_position + b.global_position) / 2
	heart.global_position = mid + Vector2(0.0, -40.0)
	await get_tree().create_timer(KISS_TIME).timeout
	if a.kiss_target == b:
		a.end_kiss()
	if b.kiss_target == a:
		b.end_kiss()
	kissed = true
	var house := Level.current as House
	if house != null:
		house.changed.emit()
	heart.queue_free()

## Draws a small red pixel heart as an ImageTexture.
func _make_heart() -> Sprite2D:
	var size := 32
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var red := Color(1, 0.1, 0.2, 1)
	var transparent := Color(0, 0, 0, 0)
	var cx := size * 0.5
	var cy := size * 0.5
	var scale := size * 0.34
	for x in range(size):
		for y in range(size):
			var fx := (x - cx) / scale
			var fy := (y - cy) / scale
			var heart_value := pow(fx * fx + fy * fy - 1.0, 3.0) - fx * fx * pow(fy, 3.0)
			image.set_pixel(x, size - 1 - y, red if heart_value <= 0.0 else transparent)
	var texture := ImageTexture.create_from_image(image)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2(2.0, 2.0)
	sprite.z_index = 900
	return sprite
