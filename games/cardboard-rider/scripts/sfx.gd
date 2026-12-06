extends Node
## Tiny one-shot sound player with a pool of AudioStreamPlayers.

const SOUNDS := {
	"collect": "res://assets/level/audio/collect.wav",
	"jump": "res://assets/level/audio/jump.wav",
	"land": "res://assets/level/audio/land.wav",
	"hit": "res://assets/level/audio/cardboard_hit.wav",
	"unlock": "res://assets/level/audio/armor_unlock.wav",
}

var _streams := {}


func _ready() -> void:
	for name in SOUNDS:
		var stream: AudioStream = load(SOUNDS[name])
		if stream:
			_streams[name] = stream


func play(sound: String, volume_db := -8.0) -> void:
	if DisplayServer.get_name() == "headless" or not _streams.has(sound):
		return
	var player := AudioStreamPlayer.new()
	player.stream = _streams[sound]
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
