extends Node

signal time_updated(day: int, weekday_name: String, hour: int, minute: int, is_santhai: bool)
signal phase_changed(new_phase: Phase, phase_label: String)
signal weather_changed(new_weather: Weather, season: Season)
signal day_advanced(new_day: int, rained_yesterday: bool)
signal late_sleep_penalty(stamina_ratio: float)

enum Phase { KAALAI, MUN_PAGAL, UCHCHA_VEYIL, MAALAI, IRAVU, NADUKOODU_IRAVU }
enum Season { KODAI, MAZHAI, PANIKKAALAM }
enum Weather { CLEAR, WINDY, RAIN, FOG }

const WEEKDAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const PHASE_LABELS: Dictionary = {
	Phase.KAALAI: "Kaalai",
	Phase.MUN_PAGAL: "Mun-Pagal",
	Phase.UCHCHA_VEYIL: "Uchcha Veyil",
	Phase.MAALAI: "Maalai",
	Phase.IRAVU: "Iravu",
	Phase.NADUKOODU_IRAVU: "Nadukoodu Iravu"
}

@export var in_game_minutes_per_real_sec: float = 0.8
@export var days_per_season: int = 10
@export var paused: bool = false

var day: int = 1
var weekday_index: int = 3 # Start Wed for easy Santhai testing
var total_minutes: float = 6.0 * 60.0 # 06:00 AM Kaalai
var current_phase: Phase = Phase.KAALAI
var current_season: Season = Season.KODAI
var current_weather: Weather = Weather.CLEAR
var rained_today: bool = false

var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _last_emitted_minute: int = -1

func _ready() -> void:
	current_phase = _compute_phase(get_hour_float())
	_emit_full_snapshot()

func _process(delta: float) -> void:
	if paused:
		return
	total_minutes += in_game_minutes_per_real_sec * delta
	if total_minutes >= 1440.0:
		total_minutes -= 1440.0
		_advance_to_next_day()
	var cur_min: int = get_minute()
	if cur_min != _last_emitted_minute:
		_last_emitted_minute = cur_min
		time_updated.emit(day, get_weekday_name(), get_hour(), cur_min, is_santhai_open())
	var next_phase: Phase = _compute_phase(get_hour_float())
	if next_phase != current_phase:
		current_phase = next_phase
		phase_changed.emit(current_phase, str(PHASE_LABELS[current_phase]))
	_update_sun_and_sky()

func register_environment(sun: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	_sun_light = sun
	_world_env = world_env
	_update_sun_and_sky()

func is_santhai_day() -> bool:
	return weekday_index == 0 or weekday_index == 3

func is_santhai_open() -> bool:
	var h: float = get_hour_float()
	return is_santhai_day() and h >= 7.0 and h <= 18.0

func is_night() -> bool:
	return current_phase in [Phase.IRAVU, Phase.NADUKOODU_IRAVU]

func get_hour() -> int:
	return int(floor(total_minutes / 60.0)) % 24

func get_minute() -> int:
	return int(floor(fmod(total_minutes, 60.0)))

func get_hour_float() -> float:
	return total_minutes / 60.0

func get_weekday_name() -> String:
	return WEEKDAYS[weekday_index % 7]

func get_formatted_clock() -> String:
	var h24: int = get_hour()
	var suffix: String = "AM" if h24 < 12 else "PM"
	var h12: int = h24 % 12
	if h12 == 0:
		h12 = 12
	return "%02d:%02d %s" % [h12, get_minute(), suffix]

func get_noise_multiplier() -> float:
	if current_weather == Weather.RAIN:
		return 0.65
	if current_weather == Weather.WINDY:
		return 0.85
	return 1.0

func get_visibility_multiplier() -> float:
	if current_weather == Weather.FOG:
		return 0.72
	if current_weather == Weather.RAIN:
		return 0.82
	return 1.0

func wait_hours(hours: float) -> void:
	total_minutes += hours * 60.0
	while total_minutes >= 1440.0:
		total_minutes -= 1440.0
		_advance_to_next_day()
	current_phase = _compute_phase(get_hour_float())
	_emit_full_snapshot()

func sleep_to_morning(wake_hour: float = 6.0) -> void:
	var cur_h: float = get_hour_float()
	var hit_late_penalty: bool = (cur_h >= 2.0 and cur_h < 5.0)
	if cur_h >= 5.0:
		_advance_to_next_day()
	total_minutes = wake_hour * 60.0
	current_phase = _compute_phase(wake_hour)
	_emit_full_snapshot()
	if hit_late_penalty:
		late_sleep_penalty.emit(0.70)

func _advance_to_next_day() -> void:
	var did_rain: bool = rained_today or current_weather == Weather.RAIN
	day += 1
	weekday_index = (weekday_index + 1) % 7
	rained_today = false
	_update_season()
	_roll_weather()
	if current_weather == Weather.RAIN:
		rained_today = true
	day_advanced.emit(day, did_rain)

func _update_season() -> void:
	var season_idx: int = int(floor(float(day - 1) / float(max(1, days_per_season)))) % 3
	current_season = season_idx as Season

func _roll_weather() -> void:
	var roll: float = randf()
	match current_season:
		Season.KODAI:
			current_weather = Weather.WINDY if roll < 0.25 else Weather.CLEAR
		Season.MAZHAI:
			if roll < 0.55:
				current_weather = Weather.RAIN
			elif roll < 0.80:
				current_weather = Weather.WINDY
			else:
				current_weather = Weather.CLEAR
		Season.PANIKKAALAM:
			if roll < 0.45:
				current_weather = Weather.FOG
			elif roll < 0.60:
				current_weather = Weather.RAIN
			else:
				current_weather = Weather.CLEAR
	weather_changed.emit(current_weather, current_season)

func _compute_phase(h: float) -> Phase:
	if h >= 5.0 and h < 8.0:
		return Phase.KAALAI
	elif h >= 8.0 and h < 12.0:
		return Phase.MUN_PAGAL
	elif h >= 12.0 and h < 15.5:
		return Phase.UCHCHA_VEYIL
	elif h >= 15.5 and h < 18.5:
		return Phase.MAALAI
	elif h >= 18.5 and h < 22.5:
		return Phase.IRAVU
	return Phase.NADUKOODU_IRAVU

func _update_sun_and_sky() -> void:
	if _sun_light == null:
		return
	var h: float = get_hour_float()
	if h >= 5.5 and h <= 18.5:
		var t: float = clampf((h - 5.5) / 13.0, 0.0, 1.0)
		_sun_light.rotation_degrees = Vector3(lerpf(-10.0, -170.0, t), -30.0, 0.0)
		var sun_color: Color
		if t < 0.25:
			sun_color = Color("#FFAE6B").lerp(Color("#FFF5DE"), t / 0.25)
		elif t < 0.75:
			sun_color = Color("#FFF5DE")
		else:
			sun_color = Color("#FFF5DE").lerp(Color("#E67B35"), (t - 0.75) / 0.25)
		_sun_light.light_color = sun_color
		_sun_light.light_energy = (sin(t * PI) * 1.35 + 0.25) * (0.55 if current_weather == Weather.RAIN else 1.0)
	else:
		_sun_light.rotation_degrees = Vector3(-50.0, 150.0, 0.0)
		_sun_light.light_color = Color("#6E85B7")
		_sun_light.light_energy = 0.28
	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.fog_enabled = current_weather in [Weather.FOG, Weather.RAIN]
		if current_weather == Weather.FOG:
			env.fog_density = 0.018
		elif current_weather == Weather.RAIN:
			env.fog_density = 0.011

func _emit_full_snapshot() -> void:
	_last_emitted_minute = get_minute()
	time_updated.emit(day, get_weekday_name(), get_hour(), get_minute(), is_santhai_open())
	phase_changed.emit(current_phase, str(PHASE_LABELS[current_phase]))
	weather_changed.emit(current_weather, current_season)
	_update_sun_and_sky()

func get_save_data() -> Dictionary:
	return {
		"day": day,
		"weekday_index": weekday_index,
		"total_minutes": total_minutes,
		"current_season": int(current_season),
		"current_weather": int(current_weather),
		"rained_today": rained_today
	}

func load_save_data(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	weekday_index = int(data.get("weekday_index", 3))
	total_minutes = float(data.get("total_minutes", 360.0))
	current_season = int(data.get("current_season", 0)) as Season
	current_weather = int(data.get("current_weather", 0)) as Weather
	rained_today = bool(data.get("rained_today", false))
	current_phase = _compute_phase(get_hour_float())
	_emit_full_snapshot()
