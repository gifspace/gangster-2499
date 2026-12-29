extends Node

## AudioManager Autoload — Retro 16-bit SFX & Seamless Looping BGM for 2499.
## Web / Telegram Mobile Autoplay Safe:
## Unlocks audio and starts `bgm_soi` automatically on the first pointer/touch event.

const SFX_DIR := "res://assets/audio/sfx/"
const BGM_DIR := "res://assets/audio/bgm/"
const SFX_POOL_SIZE := 6

var _sfx_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _bgm_player: AudioStreamPlayer = null

var _muted: bool = false
var _audio_unlocked: bool = false
var _desired_bgm: String = "bgm_soi"
var _current_bgm: String = ""


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	_bgm_player.volume_db = -9.0
	add_child(_bgm_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)

	# Restore persisted mute flag from SaveManager safely
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.get("state") is Dictionary:
		_muted = bool((sm.get("state") as Dictionary).get("audio_muted", false))
	_apply_mute_state()


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			_unlock_audio_and_start_bgm()


func _unlock_audio_and_start_bgm() -> void:
	_audio_unlocked = true
	if not _muted and not _desired_bgm.is_empty():
		_start_bgm_internal(_desired_bgm)


func is_muted() -> bool:
	return _muted


func set_muted(muted: bool) -> void:
	_muted = muted
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.get("state") is Dictionary:
		var st: Dictionary = sm.get("state")
		st["audio_muted"] = _muted
		if sm.has_method("save_game"):
			sm.call("save_game")
	_apply_mute_state()


func toggle_muted() -> bool:
	set_muted(not _muted)
	return _muted


func _apply_mute_state() -> void:
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, _muted)
	if _muted:
		if _bgm_player != null and _bgm_player.playing:
			_bgm_player.stop()
			_current_bgm = ""
	elif _audio_unlocked and not _desired_bgm.is_empty():
		_start_bgm_internal(_desired_bgm)


func play_sfx(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if _muted or sfx_name.is_empty() or _sfx_players.is_empty():
		return
	# On headless dummy audio driver skip gracefully; still safe
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _load_sfx(sfx_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_cursor % _sfx_players.size()]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()


func play_sfx_pitched(sfx_name: String, pitch_scale_val: float = 1.0) -> void:
	if _muted or sfx_name.is_empty() or _sfx_players.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _load_sfx(sfx_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_cursor % _sfx_players.size()]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale_val, 0.5, 2.2)
	player.play()


func play_bgm(track_name: String) -> void:
	_desired_bgm = track_name.strip_edges()
	if _desired_bgm.is_empty():
		if _bgm_player != null and _bgm_player.playing:
			_bgm_player.stop()
		_current_bgm = ""
		return
	if _muted or not _audio_unlocked:
		return
	_start_bgm_internal(_desired_bgm)


func _start_bgm_internal(track_name: String) -> void:
	if _bgm_player == null or DisplayServer.get_name() == "headless":
		return
	if _current_bgm == track_name and _bgm_player.playing:
		return
	var stream: AudioStream = _load_bgm(track_name)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_bgm_player.stream = stream
	_bgm_player.play()
	_current_bgm = track_name


func _load_sfx(sfx_name: String) -> AudioStream:
	if _sfx_cache.has(sfx_name):
		return _sfx_cache[sfx_name] as AudioStream
	var path: String = SFX_DIR + sfx_name + ".ogg"
	var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	_sfx_cache[sfx_name] = stream
	return stream


func _load_bgm(track_name: String) -> AudioStream:
	if _bgm_cache.has(track_name):
		return _bgm_cache[track_name] as AudioStream
	var path: String = BGM_DIR + track_name + ".ogg"
	var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	_bgm_cache[track_name] = stream
	return stream
