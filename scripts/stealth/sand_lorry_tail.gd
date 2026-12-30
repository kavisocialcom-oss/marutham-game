class_name SandLorryTail
extends Node

signal tail_hud_updated(distance_m: float, zone_status: String, suspicion_01: float, lost_timer_sec: float, headlight_on: bool)
signal lookout_state_changed(active: bool)
signal mission_succeeded()
signal mission_failed(reason: String)

@export var lorry_node: Node3D
@export var player_bike: Node3D
@export var bike_headlight: Light3D
@export var secret_yard_target: Node3D
@export var min_safe_dist_m: float = 40.0
@export var max_safe_dist_m: float = 80.0
@export var lost_timeout_sec: float = 15.0
@export var has_stealth_muffler: bool = false

var mission_active: bool = false
var headlight_on: bool = true
var suspicion: float = 0.0
var lost_timer: float = 15.0
var lookout_active: bool = false
var _lookout_cycle_timer: float = 6.0

func start_tail_mission() -> void:
	mission_active = true
	suspicion = 0.0
	lost_timer = lost_timeout_sec
	lookout_active = false
	_lookout_cycle_timer = 7.0
	has_stealth_muffler = ProgressionManager.has_stealth_muffler
	_set_headlight(true)

func _unhandled_input(event: InputEvent) -> void:
	if mission_active and event.is_action_pressed("torch_flash"):
		toggle_headlight()

func toggle_headlight() -> void:
	_set_headlight(not headlight_on)

func _set_headlight(enabled: bool) -> void:
	headlight_on = enabled
	if bike_headlight != null:
		bike_headlight.visible = enabled

func _process(delta: float) -> void:
	if not mission_active or lorry_node == null or player_bike == null:
		return
	if secret_yard_target != null and lorry_node.global_position.distance_to(secret_yard_target.global_position) <= 12.0:
		mission_active = false
		QuestManager.complete_quest_by_id("manal_thirudargal")
		mission_succeeded.emit()
		return
	_lookout_cycle_timer -= delta
	if _lookout_cycle_timer <= 0.0:
		lookout_active = not lookout_active
		_lookout_cycle_timer = 3.5 if lookout_active else randf_range(6.0, 10.0)
		lookout_state_changed.emit(lookout_active)
	var dist: float = Vector2(lorry_node.global_position.x - player_bike.global_position.x, lorry_node.global_position.z - player_bike.global_position.z).length()
	var noise_mult: float = TimeManager.get_noise_multiplier() * (0.65 if has_stealth_muffler else 1.0)
	var eff_min: float = min_safe_dist_m * (0.85 if noise_mult < 0.8 else 1.0)
	var zone_status: String = "SAFE"
	if dist < eff_min:
		zone_status = "TOO_CLOSE"
		var closeness: float = clampf((eff_min - dist) / maxf(eff_min, 1.0), 0.2, 1.0)
		suspicion = clampf(suspicion + (0.35 + closeness * 0.55) * (1.45 if headlight_on else 0.85) * noise_mult * delta, 0.0, 1.0)
		lost_timer = lost_timeout_sec
	elif dist > max_safe_dist_m:
		zone_status = "TOO_FAR"
		suspicion = maxf(0.0, suspicion - 0.18 * delta)
		lost_timer -= delta
	else:
		lost_timer = minf(lost_timeout_sec, lost_timer + 2.5 * delta)
		if lookout_active and headlight_on:
			zone_status = "HEADLIGHT_ALERT"
			suspicion = clampf(suspicion + 0.50 * delta, 0.0, 1.0)
		else:
			suspicion = maxf(0.0, suspicion - 0.28 * delta)
	tail_hud_updated.emit(dist, zone_status, suspicion, lost_timer, headlight_on)
	if suspicion >= 1.0:
		mission_active = false
		mission_failed.emit("spotted")
	elif lost_timer <= 0.0:
		mission_active = false
		mission_failed.emit("lost_lorry")
