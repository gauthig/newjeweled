extends Node

## Manages all local music and sound effects with independent volume controls,
## seamless looping, polyphonic SFX playback, and Android audio-focus / lifecycle suspension.

const MUSIC_PATHS: Dictionary = {
	"classic": "res://assets/audio/music/music_classic.wav",
	"zen": "res://assets/audio/music/music_zen.wav",
	"blitz": "res://assets/audio/music/music_blitz.wav",
}

const SFX_PATHS: Dictionary = {
	"select": "res://assets/audio/sfx/sfx_select.wav",
	"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
	"swap": "res://assets/audio/sfx/sfx_swap.wav",
	"invalid": "res://assets/audio/sfx/sfx_invalid.wav",
	"special_create": "res://assets/audio/sfx/sfx_special_create.wav",
	"flame": "res://assets/audio/sfx/sfx_flame.wav",
	"lightning": "res://assets/audio/sfx/sfx_lightning.wav",
	"rainbow": "res://assets/audio/sfx/sfx_rainbow.wav",
	"nova": "res://assets/audio/sfx/sfx_nova.wav",
	"level_up": "res://assets/audio/sfx/sfx_level_up.wav",
	"game_over": "res://assets/audio/sfx/sfx_game_over.wav",
	"tick": "res://assets/audio/sfx/sfx_tick.wav",
	"reshuffle": "res://assets/audio/sfx/sfx_reshuffle.wav",
}

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _current_track: String = ""
var _paused_by_os: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_players.append(p)

	_preload_audio()
	if SaveManager != null:
		SaveManager.settings_changed.connect(_apply_volumes)
	_apply_volumes()

func _preload_audio() -> void:
	for k in SFX_PATHS.keys():
		if ResourceLoader.exists(SFX_PATHS[k]):
			_sfx_cache[k] = load(SFX_PATHS[k])
	for step in range(1, 9):
		var p := "res://assets/audio/sfx/sfx_match_%d.wav" % step
		if ResourceLoader.exists(p):
			_sfx_cache["match_%d" % step] = load(p)
	for k in MUSIC_PATHS.keys():
		if ResourceLoader.exists(MUSIC_PATHS[k]):
			var stream = load(MUSIC_PATHS[k])
			if stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				# Loop full sample length seamlessly
				var bytes_per_frame := (2 if stream.stereo else 1) * (2 if stream.format == AudioStreamWAV.FORMAT_16_BITS else 1)
				if bytes_per_frame > 0 and stream.data.size() > 0:
					stream.loop_end = stream.data.size() / bytes_per_frame
			_music_cache[k] = stream

func _apply_volumes() -> void:
	var mv := float(SaveManager.get_setting("music_volume", 0.75)) if SaveManager != null else 0.75
	var sv := float(SaveManager.get_setting("sfx_volume", 0.85)) if SaveManager != null else 0.85
	_music_player.volume_db = -80.0 if mv <= 0.01 else linear_to_db(mv * 0.65)
	for p in _sfx_players:
		p.volume_db = -80.0 if sv <= 0.01 else linear_to_db(sv)

func play_music(track_key: String) -> void:
	if track_key == _current_track and _music_player.playing:
		return
	if not _music_cache.has(track_key):
		return
	_current_track = track_key
	_music_player.stream = _music_cache[track_key]
	_apply_volumes()
	if not _paused_by_os:
		_music_player.play()

func play_music_for_mode(mode: int) -> void:
	match mode:
		GemTypes.GameMode.ZEN:
			play_music("zen")
		GemTypes.GameMode.TIMED, GemTypes.GameMode.BLITZ:
			play_music("blitz")
		_:
			play_music("classic")

func play_sfx(key: String, pitch_scale: float = 1.0) -> void:
	if _paused_by_os:
		return
	var sv := float(SaveManager.get_setting("sfx_volume", 0.85)) if SaveManager != null else 0.85
	if sv <= 0.01:
		return
	if not _sfx_cache.has(key):
		return
	var p := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = _sfx_cache[key]
	p.pitch_scale = pitch_scale
	p.volume_db = linear_to_db(sv)
	p.play()

func play_match_cascade(cascade_index: int) -> void:
	var step := clampi(cascade_index, 1, 8)
	var pitch := 1.0 + maxf(0.0, float(cascade_index - 8) * 0.05)
	play_sfx("match_%d" % step, minf(pitch, 1.35))

func _notification(what: int) -> void:
	# Respect Android audio focus & app backgrounding / incoming calls
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_paused_by_os = true
			_music_player.stream_paused = true
			AudioServer.set_bus_mute(0, true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_paused_by_os = false
			AudioServer.set_bus_mute(0, false)
			_music_player.stream_paused = false
			if _current_track != "" and not _music_player.playing:
				_music_player.play()
