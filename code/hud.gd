## Time, presents and Santa's patience, on top of a house level.
extends CanvasLayer

const LOW_TIME := 30.0
const LOW_COLOR := Color("e0455a")

@onready var house := Level.current as House
@onready var santa: Santa = house.get_node_or_null("Santa")

func _ready() -> void:
	%Title.text = house.title
	house.changed.connect(_show_counts)
	_show_counts()

func _show_counts() -> void:
	%Presents.text = "Presents %d / %d" % [house.presents_delivered, house.presents_needed]
	%Seen.text = "Seen %d×" % house.times_seen
	%Seen.visible = house.times_seen > 0
	if house.is_everything_delivered():
		%Presents.text = "Kiss under mistletoe" if not house.is_kiss_done() else "Back to Santa!"

func _process(_delta: float) -> void:
	%Time.text = format_time(house.time_left)
	%Time.modulate = LOW_COLOR if house.time_left < LOW_TIME else Color.WHITE
	if santa != null:
		%Patience.value = santa.patience

static func format_time(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]
