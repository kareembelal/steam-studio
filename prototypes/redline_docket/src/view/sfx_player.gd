class_name SfxPlayer
extends Node
## Lightweight pooled procedural WAV SFX player for REDLINE DOCKET mechanical foley.

const SFX_PATHS: Dictionary = {
	"clack": "res://assets/audio/sfx_telex_clack.wav",
	"pin": "res://assets/audio/sfx_pin_click.wav",
	"paper": "res://assets/audio/sfx_paper_rustle.wav",
	"stamp": "res://assets/audio/sfx_stamp_thud.wav",
	"buzzer": "res://assets/audio/sfx_buzzer.wav",
	"chime": "res://assets/audio/sfx_chime.wav",
}
const POOL_SIZE: int = 4

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _volume_linear: float = 0.85


func _ready() -> void:
	for key: Variant in SFX_PATHS.keys():
		var k: String = str(key)
		var path: String = str(SFX_PATHS[k])
		if ResourceLoader.exists(path):
			var res: Resource = ResourceLoader.load(path)
			if res is AudioStream:
				_streams[k] = res
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxChannel%d" % i
		add_child(player)
		_players.append(player)


func set_volume(vol: float) -> void:
	_volume_linear = clampf(vol, 0.0, 1.0)


func play_sfx(sfx_key: String, pitch_jitter: float = 0.0) -> void:
	if _volume_linear <= 0.001 or _players.is_empty():
		return
	if not _streams.has(sfx_key):
		return
	var player: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	player.stream = _streams[sfx_key] as AudioStream
	player.volume_db = linear_to_db(_volume_linear)
	player.pitch_scale = 1.0 + pitch_jitter
	player.play()
