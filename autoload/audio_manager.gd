extends Node

enum MusicMood {
	SILENT,
	HOME_CALM,
	VILLAGE_BUSTLE,
	MYSTERY_KAADU,
	STEALTH_TENSE,
	COMBAT_PARAI,
	CLIMAX_NADHASWARAM
}

@export_group("Adaptive BGM Stems (.ogg looping)")
@export var stem_flute: AudioStream
@export var stem_udukkay: AudioStream
@export var stem_stealth_mridangam: AudioStream
@export var stem_combat_parai: AudioStream
@export var stem_climax_nadhaswaram: AudioStream

@export_group("Ambience Beds (.ogg looping)")
@export var amb_dawn_birds: AudioStream
@export var amb_noon_cicadas: AudioStream
@export var amb_night_crickets: AudioStream
@export var amb_mazhai_rain: AudioStream

@export_group("SFX Library (id -> AudioStream)")
@export var sfx_library: Dictionary = {}

@export_group("Pool & Mix Tuning")
@export var sfx_2d_pool_size: int = 8
@export var sfx_3d_pool_size: int = 10
@export var default_crossfade_sec: float = 1.6
@export var silent_db: float = -48.0
@export var rain_lowpass_cutoff_hz: float = 2600.0
@export var clear_lowpass_cutoff_hz: float = 20000.0

var current_mood: MusicMood = MusicMood.HOME_CALM

var _stem_players: Dictionary = {}
var _amb_time_player: AudioStreamPlayer
var _amb_rain_player: AudioStreamPlayer
var _sfx_2d_pool: Array[AudioStreamPlayer] = []
var _sfx_3d_pool: Array[AudioStreamPlayer3D] = []
var _sfx_2d_cursor: int = 0
var _sfx_3d_cursor: int = 0

var _bgm_tween: Tween = null
var _duck_tween: Tween = null
var _amb_tween: Tween = null

func _ready() -> void:
	_load_default_audio_assets()
	_build_stem_players()
	_build_ambience_players()
	_build_sfx_pools()
	if get_node_or_null("/root/TimeManager") != null:
		TimeManager.phase_changed.connect(_on_phase_changed)
		TimeManager.weather_changed.connect(_on_weather_changed)
		_refresh_time_ambience(TimeManager.current_phase)
		_refresh_rain_ambience(TimeManager.current_weather)
	set_music_mood(MusicMood.HOME_CALM, 0.8)

func _load_default_audio_assets() -> void:
	if stem_flute == null: stem_flute = _try_load_wav_loop("res://assets/audio/bgm/stem_flute.wav")
	if stem_udukkay == null: stem_udukkay = _try_load_wav_loop("res://assets/audio/bgm/stem_udukkay.wav")
	if stem_stealth_mridangam == null: stem_stealth_mridangam = _try_load_wav_loop("res://assets/audio/bgm/stem_stealth.wav")
	if stem_combat_parai == null: stem_combat_parai = _try_load_wav_loop("res://assets/audio/bgm/stem_parai.wav")
	if stem_climax_nadhaswaram == null: stem_climax_nadhaswaram = _try_load_wav_loop("res://assets/audio/bgm/stem_nadhaswaram.wav")
	if amb_mazhai_rain == null: amb_mazhai_rain = _try_load_wav_loop("res://assets/audio/bgm/amb_mazhai_rain.wav")
	for sfx_id in ["step_dry", "step_mud", "parry_spark", "kombhu_drop", "davara_clink"]:
		if not sfx_library.has(sfx_id):
			var p: String = "res://assets/audio/sfx/%s.wav" % sfx_id
			if ResourceLoader.exists(p):
				sfx_library[sfx_id] = load(p)

func _try_load_wav_loop(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st = load(path)
	if st is AudioStreamWAV:
		(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(st as AudioStreamWAV).loop_begin = 0
		(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate)
	return st

func _build_stem_players() -> void:
	var specs: Dictionary = {
		"flute": stem_flute,
		"udukkay": stem_udukkay,
		"stealth": stem_stealth_mridangam,
		"parai": stem_combat_parai,
		"nadhaswaram": stem_climax_nadhaswaram
	}
	var bus_name: String = _safe_bus("BGM")
	for key in specs.keys():
		var p := AudioStreamPlayer.new()
		p.bus = bus_name
		p.volume_db = silent_db
		p.stream = specs[key]
		add_child(p)
		_stem_players[key] = p
		if p.stream != null:
			p.play()

func _build_ambience_players() -> void:
	var bus_name: String = _safe_bus("Ambience")
	_amb_time_player = AudioStreamPlayer.new()
	_amb_time_player.bus = bus_name
	_amb_time_player.volume_db = -14.0
	add_child(_amb_time_player)

	_amb_rain_player = AudioStreamPlayer.new()
	_amb_rain_player.bus = bus_name
	_amb_rain_player.volume_db = silent_db
	_amb_rain_player.stream = amb_mazhai_rain
	add_child(_amb_rain_player)
	if _amb_rain_player.stream != null:
		_amb_rain_player.play()

func _build_sfx_pools() -> void:
	var bus_name: String = _safe_bus("SFX")
	for _i in range(sfx_2d_pool_size):
		var p2 := AudioStreamPlayer.new()
		p2.bus = bus_name
		add_child(p2)
		_sfx_2d_pool.append(p2)
	for _i in range(sfx_3d_pool_size):
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = bus_name
		p3.max_distance = 36.0
		p3.unit_size = 6.0
		add_child(p3)
		_sfx_3d_pool.append(p3)

func set_music_mood(mood: MusicMood, fade_sec: float = -1.0) -> void:
	current_mood = mood
	var duration: float = default_crossfade_sec if fade_sec < 0.0 else maxf(0.05, fade_sec)
	var targets: Dictionary = {
		"flute": silent_db, "udukkay": silent_db, "stealth": silent_db,
		"parai": silent_db, "nadhaswaram": silent_db
	}
	match mood:
		MusicMood.HOME_CALM:
			targets["flute"] = -6.0
		MusicMood.VILLAGE_BUSTLE:
			targets["flute"] = -10.0
			targets["udukkay"] = -5.5
		MusicMood.MYSTERY_KAADU:
			targets["flute"] = -18.0
			targets["stealth"] = -14.0
		MusicMood.STEALTH_TENSE:
			targets["stealth"] = -4.5
		MusicMood.COMBAT_PARAI:
			targets["stealth"] = -12.0
			targets["parai"] = -2.5
		MusicMood.CLIMAX_NADHASWARAM:
			targets["parai"] = -6.0
			targets["nadhaswaram"] = -2.0
		MusicMood.SILENT:
			pass
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween().set_parallel(true)
	for key in _stem_players.keys():
		var player := _stem_players[key] as AudioStreamPlayer
		if player != null:
			_bgm_tween.tween_property(player, "volume_db", float(targets[key]), duration)

func on_guard_alert_changed(level: int) -> void:
	if level == EnemyRowdyAI.AlertLevel.ALERT:
		set_music_mood(MusicMood.COMBAT_PARAI, 0.45)
	elif level == EnemyRowdyAI.AlertLevel.SUSPICIOUS:
		set_music_mood(MusicMood.STEALTH_TENSE, 0.7)
	else:
		set_music_mood(MusicMood.MYSTERY_KAADU if TimeManager.is_night() else MusicMood.HOME_CALM, 1.8)

func set_dialogue_duck(active: bool) -> void:
	var bgm_idx: int = AudioServer.get_bus_index("BGM")
	var amb_idx: int = AudioServer.get_bus_index("Ambience")
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	var target_bgm: float = -9.0 if active else 0.0
	var target_amb: float = -4.0 if active else 0.0
	var start_bgm: float = AudioServer.get_bus_volume_db(bgm_idx) if bgm_idx >= 0 else 0.0
	var start_amb: float = AudioServer.get_bus_volume_db(amb_idx) if amb_idx >= 0 else 0.0
	_duck_tween = create_tween().set_parallel(true)
	if bgm_idx >= 0:
		_duck_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(bgm_idx, v), start_bgm, target_bgm, 0.35)
	if amb_idx >= 0:
		_duck_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(amb_idx, v), start_amb, target_amb, 0.35)

func play_sfx_2d(sfx_id: String, volume_db: float = 0.0, pitch_jitter: float = 0.05) -> void:
	var stream: AudioStream = sfx_library.get(sfx_id, null)
	if stream == null or _sfx_2d_pool.is_empty():
		return
	var p := _sfx_2d_pool[_sfx_2d_cursor]
	_sfx_2d_cursor = (_sfx_2d_cursor + 1) % _sfx_2d_pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()

func play_sfx_3d(sfx_id: String, world_pos: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStream = sfx_library.get(sfx_id, null)
	if stream == null or _sfx_3d_pool.is_empty():
		return
	var p := _sfx_3d_pool[_sfx_3d_cursor]
	_sfx_3d_cursor = (_sfx_3d_cursor + 1) % _sfx_3d_pool.size()
	p.global_position = world_pos
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()

func play_footstep(is_wet_mud: bool) -> void:
	play_sfx_2d("step_mud" if is_wet_mud else "step_dry", -11.0, 0.10)

func play_parry_clang() -> void:
	play_sfx_2d("parry_spark", 1.5, 0.04)

func play_chuzhal_kombhu() -> void:
	play_sfx_2d("kombhu_drop", 2.0, 0.02)

func _on_phase_changed(phase: TimeManager.Phase, _label: String) -> void:
	_refresh_time_ambience(phase)

func _on_weather_changed(weather: TimeManager.Weather, _season: TimeManager.Season) -> void:
	_refresh_rain_ambience(weather)

func _refresh_time_ambience(phase: TimeManager.Phase) -> void:
	var target_stream: AudioStream = amb_dawn_birds
	match phase:
		TimeManager.Phase.KAALAI, TimeManager.Phase.MUN_PAGAL, TimeManager.Phase.MAALAI:
			target_stream = amb_dawn_birds
		TimeManager.Phase.UCHCHA_VEYIL:
			target_stream = amb_noon_cicadas
		TimeManager.Phase.IRAVU, TimeManager.Phase.NADUKOODU_IRAVU:
			target_stream = amb_night_crickets
	if target_stream != null and _amb_time_player.stream != target_stream:
		_amb_time_player.stream = target_stream
		_amb_time_player.play()

func _refresh_rain_ambience(weather: TimeManager.Weather) -> void:
	var raining: bool = (weather == TimeManager.Weather.RAIN)
	var target_db: float = -7.0 if raining else silent_db
	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_rain_player, "volume_db", target_db, 2.0)
	var amb_idx: int = AudioServer.get_bus_index("Ambience")
	if amb_idx >= 0:
		for i in range(AudioServer.get_bus_effect_count(amb_idx)):
			var eff := AudioServer.get_bus_effect(amb_idx, i)
			if eff is AudioEffectLowPassFilter:
				(eff as AudioEffectLowPassFilter).cutoff_hz = rain_lowpass_cutoff_hz if raining else clear_lowpass_cutoff_hz

func _safe_bus(bus_name: String) -> String:
	return bus_name if AudioServer.get_bus_index(bus_name) >= 0 else "Master"
