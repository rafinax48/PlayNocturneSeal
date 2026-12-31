extends Node

const SFX_PATHS := {
	&"hit": "res://assets/audio/sfx/hit.wav",
	&"crit": "res://assets/audio/sfx/crit.wav",
	&"xp": "res://assets/audio/sfx/xp.wav",
	&"dash": "res://assets/audio/sfx/dash.wav",
	&"level_up": "res://assets/audio/sfx/level_up.wav",
	&"stage_clear": "res://assets/audio/sfx/stage_clear.wav",
	&"coin": "res://assets/audio/sfx/coin.wav",
	&"potion": "res://assets/audio/sfx/potion.wav",
}

const SFX_VOLUMES_DB := {
	&"hit": -6.0,
	&"crit": -3.0,
	&"xp": -7.0,
	&"dash": -4.0,
	&"level_up": -1.0,
	&"stage_clear": 0.0,
	&"coin": -2.0,
	&"potion": -2.0,
}

signal mute_changed(muted: bool)

var is_muted: bool = false
var _bus_volumes: Dictionary = {
	&"Master": 0.85,
	&"Music": 0.75,
	&"SFX": 0.90,
}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _inactive_music: AudioStreamPlayer
var _current_music_path: String = ""
var _fade_tween: Tween

var _sfx_players: Dictionary = {}
var _bgm_cache: Dictionary = {}

var _hit_cd: float = 0.0
var _xp_cd: float = 0.0
var _was_dash_ready: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_music_a = AudioStreamPlayer.new()
	_music_a.bus = &"Music"
	_music_a.volume_db = 0.0
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.bus = &"Music"
	_music_b.volume_db = -40.0
	add_child(_music_b)

	_active_music = _music_a
	_inactive_music = _music_b

	for key in SFX_PATHS.keys():
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		p.max_polyphony = 6
		p.volume_db = float(SFX_VOLUMES_DB.get(key, 0.0))
		p.stream = load(str(SFX_PATHS[key])) as AudioStream
		add_child(p)
		_sfx_players[key] = p

	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.xp_collected.connect(_on_xp_collected)
	EventBus.player_leveled_up.connect(_on_player_leveled_up)
	EventBus.player_dash_changed.connect(_on_player_dash_changed)


func _process(delta: float) -> void:
	if _hit_cd > 0.0:
		_hit_cd = maxf(0.0, _hit_cd - delta)
	if _xp_cd > 0.0:
		_xp_cd = maxf(0.0, _xp_cd - delta)


func play_music(path: String, fade_secs: float = 0.75) -> void:
	if path.is_empty():
		return
	if path == _current_music_path and _active_music.playing:
		return

	var stream := _get_looping_bgm(path)
	if stream == null:
		return

	_current_music_path = path
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	var incoming := _inactive_music
	var outgoing := _active_music
	incoming.stream = stream
	incoming.volume_db = -32.0
	incoming.play()

	if outgoing.playing:
		_fade_tween = create_tween().set_parallel(true)
		_fade_tween.tween_property(incoming, "volume_db", 0.0, fade_secs)
		_fade_tween.tween_property(outgoing, "volume_db", -40.0, fade_secs)
		_fade_tween.chain().tween_callback(outgoing.stop)
	else:
		_fade_tween = create_tween()
		_fade_tween.tween_property(incoming, "volume_db", 0.0, fade_secs * 0.6)

	_active_music = incoming
	_inactive_music = outgoing


func play_sfx(sfx_id: StringName, pitch_jitter: float = 0.06) -> void:
	if not _sfx_players.has(sfx_id):
		return
	var p := _sfx_players[sfx_id] as AudioStreamPlayer
	if p == null or p.stream == null:
		return
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()


func toggle_mute() -> bool:
	return set_muted(not is_muted)


func set_muted(muted: bool) -> bool:
	is_muted = muted
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx != -1:
		AudioServer.set_bus_mute(master_idx, is_muted)
	mute_changed.emit(is_muted)
	return is_muted


func get_bus_volume_linear(bus_name: StringName) -> float:
	if _bus_volumes.has(bus_name):
		return float(_bus_volumes[bus_name])
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return 1.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)


func set_bus_volume_linear(bus_name: StringName, linear_val: float) -> void:
	var v := clampf(linear_val, 0.0, 1.0)
	_bus_volumes[bus_name] = v
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, v)))
		AudioServer.set_bus_mute(idx, (is_muted and bus_name == &"Master") or v <= 0.001)


func reset_audio_defaults() -> void:
	set_muted(false)
	set_bus_volume_linear(&"Master", 0.85)
	set_bus_volume_linear(&"Music", 0.75)
	set_bus_volume_linear(&"SFX", 0.90)


func _get_looping_bgm(path: String) -> AudioStream:
	if _bgm_cache.has(path):
		return _bgm_cache[path] as AudioStream

	var raw := load(path) as AudioStream
	if raw == null:
		return null

	if raw is AudioStreamWAV:
		var wav := (raw as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var bytes_per_sample := (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
		if bytes_per_sample > 0 and wav.data.size() > 0:
			wav.loop_end = wav.data.size() / bytes_per_sample
		_bgm_cache[path] = wav
		return wav

	_bgm_cache[path] = raw
	return raw


func _on_damage_dealt(_pos: Vector2, _amount: float, is_crit: bool, is_player_hit: bool) -> void:
	if _hit_cd > 0.0:
		return
	_hit_cd = 0.055
	if is_player_hit:
		play_sfx(&"hit", 0.04)
	elif is_crit:
		play_sfx(&"crit", 0.08)
	else:
		play_sfx(&"hit", 0.1)


func _on_xp_collected(_amount: int) -> void:
	if _xp_cd > 0.0:
		return
	_xp_cd = 0.045
	play_sfx(&"xp", 0.08)


func _on_player_leveled_up(_new_level: int) -> void:
	play_sfx(&"level_up", 0.0)


func _on_player_dash_changed(cooldown_ratio: float) -> void:
	if cooldown_ratio < 0.05 and _was_dash_ready:
		_was_dash_ready = false
		play_sfx(&"dash", 0.06)
	elif cooldown_ratio >= 0.99:
		_was_dash_ready = true
