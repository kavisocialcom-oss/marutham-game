class_name HudSync
extends Control

@export_group("Player Combat")
@export var player_combat: SilambamCombat

@export_group("Top-Left Vitals & Respect")
@export var health_bar: ProgressBar
@export var stamina_bar: ProgressBar
@export var veeram_bar: ProgressBar
@export var respect_toast_panel: Control
@export var respect_toast_label: Label

@export_group("Top-Right Clock, Weather & Cash")
@export var clock_label: Label
@export var day_phase_label: Label
@export var weather_label: Label
@export var santhai_badge: Control
@export var cash_label: Label
@export var heat_warning_icon: Control

@export_group("Objective & Context Prompt")
@export var objective_label: Label
@export var interact_prompt_label: Label

const WEATHER_TEXT: Dictionary = {
	TimeManager.Weather.CLEAR: "Clear",
	TimeManager.Weather.WINDY: "Windy",
	TimeManager.Weather.RAIN: "Mazhai",
	TimeManager.Weather.FOG: "Pani Fog"
}

var _toast_tween: Tween = null

func _ready() -> void:
	_apply_mobile_safe_area()
	if respect_toast_panel != null:
		respect_toast_panel.modulate.a = 0.0
	if interact_prompt_label != null:
		interact_prompt_label.visible = false
	TimeManager.time_updated.connect(_on_time_updated)
	TimeManager.phase_changed.connect(_on_phase_changed)
	TimeManager.weather_changed.connect(_on_weather_changed)
	GameState.cash_changed.connect(_on_cash_changed)
	GameState.toast_requested.connect(show_toast)
	GameState.quest_updated.connect(_on_quest_updated)
	if player_combat != null:
		player_combat.health_changed.connect(_on_health_changed)
		player_combat.stamina_changed.connect(_on_stamina_changed)
		player_combat.veeram_changed.connect(_on_veeram_changed)
		_on_health_changed(player_combat.health, player_combat.max_health)
		_on_stamina_changed(player_combat.stamina, player_combat.max_stamina)
		_on_veeram_changed(player_combat.veeram, player_combat.max_veeram)
		player_combat.is_night_time = TimeManager.is_night()
	_on_time_updated(TimeManager.day, TimeManager.get_weekday_name(), TimeManager.get_hour(), TimeManager.get_minute(), TimeManager.is_santhai_open())
	_on_phase_changed(TimeManager.current_phase, str(TimeManager.PHASE_LABELS[TimeManager.current_phase]))
	_on_weather_changed(TimeManager.current_weather, TimeManager.current_season)
	_on_cash_changed(GameState.cash_inr)
	_on_quest_updated(GameState.active_quest_id)

func set_interact_prompt(visible_flag: bool, prompt_text: String, _target_kind: String) -> void:
	if interact_prompt_label != null:
		interact_prompt_label.visible = visible_flag
		interact_prompt_label.text = prompt_text

func _on_time_updated(day_num: int, weekday: String, _h: int, _m: int, santhai_open: bool) -> void:
	if clock_label != null:
		clock_label.text = "%s • Day %d  %s" % [weekday, day_num, TimeManager.get_formatted_clock()]
	if santhai_badge != null:
		santhai_badge.visible = santhai_open

func _on_phase_changed(phase: TimeManager.Phase, label_text: String) -> void:
	if day_phase_label != null: day_phase_label.text = label_text
	if heat_warning_icon != null: heat_warning_icon.visible = (phase == TimeManager.Phase.UCHCHA_VEYIL)
	if player_combat != null: player_combat.is_night_time = TimeManager.is_night()

func _on_weather_changed(weather: TimeManager.Weather, _s: TimeManager.Season) -> void:
	if weather_label != null:
		weather_label.text = str(WEATHER_TEXT.get(weather, "Clear"))

func _on_cash_changed(amount: int) -> void:
	if cash_label != null:
		cash_label.text = "INR %d" % amount

func _on_health_changed(cur: float, mx: float) -> void:
	if health_bar != null:
		health_bar.max_value = mx
		health_bar.value = cur

func _on_stamina_changed(cur: float, mx: float) -> void:
	if stamina_bar != null:
		stamina_bar.max_value = mx
		stamina_bar.value = cur

func _on_veeram_changed(cur: float, mx: float) -> void:
	if veeram_bar != null:
		veeram_bar.max_value = mx
		veeram_bar.value = cur
		veeram_bar.visible = (cur > 0.0)

func _on_quest_updated(quest_id: String) -> void:
	if objective_label != null:
		objective_label.text = quest_id.replace("_", " ").capitalize() if not quest_id.is_empty() else ""
		objective_label.visible = not quest_id.is_empty()

func show_toast(message: String) -> void:
	if respect_toast_panel == null or respect_toast_label == null:
		return
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	respect_toast_label.text = message
	_toast_tween = create_tween()
	_toast_tween.tween_property(respect_toast_panel, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(2.5)
	_toast_tween.tween_property(respect_toast_panel, "modulate:a", 0.0, 0.55)

func _apply_mobile_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	offset_left = maxf(0.0, float(safe.position.x))
	offset_top = maxf(0.0, float(safe.position.y))
	offset_right = -maxf(0.0, float(win.x - safe.end.x))
	offset_bottom = -maxf(0.0, float(win.y - safe.end.y))
