## Reproductor central de musica y efectos con volumenes independientes.
extends Node

const SFX_FILES := {
	"click": "click.wav",
	"hover": "hover.wav",
	"stretch": "stretch.wav",
	"launch": "launch.wav",
	"hit_wood": "hit_wood.wav",
	"hit_stone": "hit_stone.wav",
	"hit_glass": "hit_glass.wav",
	"break_wood": "break_wood.wav",
	"break_stone": "break_stone.wav",
	"break_glass": "break_glass.wav",
	"enemy_hit": "enemy_hit.wav",
	"enemy_die": "enemy_die.wav",
	"dash": "dash.wav",
	"split": "split.wav",
	"combo": "combo.wav",
	"win": "win.wav",
	"lose": "lose.wav",
	"thud": "thud.wav",
}

var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx := 0


func _ready() -> void:
	for key in SFX_FILES:
		_streams[key] = load("res://assets/audio/" + SFX_FILES[key])
	_music = AudioStreamPlayer.new()
	var ms := load("res://assets/audio/music.wav") as AudioStreamWAV
	if ms:
		ms.loop_mode = AudioStreamWAV.LOOP_FORWARD
		ms.loop_begin = 0
		ms.loop_end = ms.data.size() / 2  # mono 16-bit
	_music.stream = ms
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_pool.append(p)
	apply_volumes()
	play_music()


func play_music() -> void:
	if _music and not _music.playing:
		_music.play()


func stop_music() -> void:
	if _music:
		_music.stop()


func play(sfx_name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _streams.has(sfx_name):
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[sfx_name]
	p.volume_db = linear_to_db(clampf(SaveManager.sfx_volume, 0.001, 1.0)) + vol_db
	p.pitch_scale = pitch
	p.play()


func apply_volumes() -> void:
	if _music:
		_music.volume_db = linear_to_db(clampf(SaveManager.music_volume, 0.001, 1.0))


func set_music_volume(v: float) -> void:
	SaveManager.music_volume = v
	apply_volumes()
	SaveManager.save_game()


func set_sfx_volume(v: float) -> void:
	SaveManager.sfx_volume = v
	SaveManager.save_game()