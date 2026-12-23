## Plays sounds and music by name. Put files in res://audio/sfx and res://audio/music; names without a file
## are silent, so the game can be wired up before the audio exists. See audio/README.md for every name.
extends Node

const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const HEARING_DISTANCE := 1600.0

var _streams: Dictionary[String, AudioStream] = {}
var _current_music := ""

@onready var _music_player := AudioStreamPlayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player.bus = "Music"
	_music_player.finished.connect(_music_player.play)  # loop, whatever the import settings say
	add_child(_music_player)

## Pass a position to make the sound come from a place in the level.
func play(sound_name: String, at := Vector2.INF, volume_db: float = 0.0) -> void:
	var stream := _get_stream("sfx", sound_name)
	if stream == null:
		return
	var player: Node
	if at == Vector2.INF:
		player = AudioStreamPlayer.new()
	else:
		player = AudioStreamPlayer2D.new()
		player.position = at
		player.max_distance = HEARING_DISTANCE
	player.stream = stream
	player.bus = "Sfx"
	player.volume_db = volume_db
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()

func play_music(music_name: String) -> void:
	if music_name == _current_music:
		return
	_current_music = music_name
	_music_player.stop()
	_music_player.stream = _get_stream("music", music_name)
	if _music_player.stream != null:
		_music_player.play()

func _get_stream(folder: String, file_name: String) -> AudioStream:
	var key := folder + "/" + file_name
	if not _streams.has(key):
		_streams[key] = null
		for extension in EXTENSIONS:
			var path := "res://audio/%s.%s" % [key, extension]
			if ResourceLoader.exists(path):
				_streams[key] = load(path)
				break
	return _streams[key]
