class_name ReklaRaceController
extends CharacterBody3D

signal race_hud_updated(lap: int, total_laps: int, speed_kmh: float, beat_phase: float, heat_01: float, drafting: bool)
signal dirty_ram_warning(count: int)
signal race_finished(clean_win: bool, total_time_sec: float, respect_reward: int)

@export var checkpoints: Array[Node3D] = []
@export var rival_carts: Array[Node3D] = []
@export var total_laps: int = 3
@export var bull_bond_level: int = 1
@export var wheel_oiled_by_muthu: bool = false
@export var base_max_speed: float = 17.5
@export var base_accel: float = 5.5
@export var turn_rate: float = 1.65

var race_active: bool = false
var current_lap: int = 1
var current_speed: float = 4.0
var vegam_boost: float = 0.0
var bull_heat: float = 0.0
var beat_phase: float = 0.0
var is_drafting: bool = false
var dirty_ram_count: int = 0
var elapsed_time_sec: float = 0.0

var _cp_index: int = 0
var _overheat_timer: float = 0.0
var _ram_cooldown: float = 0.0
var _in_water_ditch: bool = false
var _gravity: float = 9.8

func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))

func start_race() -> void:
	race_active = true
	current_lap = 1
	_cp_index = 0
	elapsed_time_sec = 0.0
	dirty_ram_count = 0
	bull_heat = 0.0
	vegam_boost = 0.0
	current_speed = 3.0

func set_in_water_ditch(inside: bool) -> void:
	_in_water_ditch = inside

func _physics_process(delta: float) -> void:
	if not is_on_floor(): velocity.y -= _gravity * delta
	else: velocity.y = 0.0
	if not race_active:
		move_and_slide()
		return
	elapsed_time_sec += delta
	_ram_cooldown = maxf(0.0, _ram_cooldown - delta)
	var beats_per_sec: float = lerpf(1.25, 2.25, clampf(current_speed / base_max_speed, 0.0, 1.0))
	beat_phase = fmod(beat_phase + beats_per_sec * delta, 1.0)
	var steer: float = Input.get_axis("move_right", "move_left")
	var steady_rein: bool = Input.is_action_pressed("move_down")
	if Input.is_action_just_pressed("dodge"):
		tap_rhythm_call()
	var prep_mult: float = 1.0 + clampf(float(bull_bond_level) * 0.02, 0.0, 0.10) + (0.05 if wheel_oiled_by_muthu else 0.0)
	var grip_mult: float = 0.78 if TimeManager.current_weather == TimeManager.Weather.RAIN else 1.0
	var ditch_drag: float = 0.78 if _in_water_ditch else 1.0
	is_drafting = _check_slipstream()
	if _overheat_timer > 0.0:
		_overheat_timer -= delta
		bull_heat = maxf(0.0, bull_heat - 0.35 * delta)
	else:
		bull_heat = maxf(0.0, bull_heat - (0.24 if steady_rein else 0.10) * delta)
	vegam_boost = maxf(0.0, vegam_boost - 0.18 * delta)
	var target_max: float = base_max_speed * prep_mult * ditch_drag * (1.10 if is_drafting else 1.0) + vegam_boost * 4.2
	if _overheat_timer > 0.0: target_max *= 0.62
	elif steady_rein: target_max *= 0.76
	current_speed = move_toward(current_speed, target_max, base_accel * prep_mult * (1.2 if is_drafting else 1.0) * delta)
	var swerve: float = sin(elapsed_time_sec * 11.0) * 0.45 if _overheat_timer > 0.0 else 0.0
	rotation.y += (steer * turn_rate * (1.2 if steady_rein else 1.0) * grip_mult + swerve) * delta
	var forward: Vector3 = -global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	move_and_slide()
	_check_rival_ram()
	_check_checkpoint_progress()
	race_hud_updated.emit(current_lap, total_laps, current_speed * 3.6, beat_phase, bull_heat, is_drafting)

func tap_rhythm_call() -> void:
	if _overheat_timer > 0.0:
		return
	var dist_to_peak: float = minf(beat_phase, 1.0 - beat_phase)
	if dist_to_peak <= 0.14:
		vegam_boost = clampf(vegam_boost + 0.34, 0.0, 1.0)
		bull_heat = clampf(bull_heat + 0.06, 0.0, 1.0)
	else:
		bull_heat = clampf(bull_heat + 0.24, 0.0, 1.0)
		vegam_boost = maxf(0.0, vegam_boost - 0.10)
	if bull_heat >= 1.0:
		_overheat_timer = 1.6
		GameState.emit_toast("Maadu heat aayiduchu! Steady rein pidi")

func _check_slipstream() -> bool:
	var fwd: Vector3 = -global_transform.basis.z
	for rival in rival_carts:
		if rival != null:
			var diff: Vector3 = rival.global_position - global_position
			var dist: float = diff.length()
			if dist >= 4.0 and dist <= 14.0 and fwd.dot(diff.normalized()) >= 0.88:
				return true
	return false

func _check_rival_ram() -> void:
	if _ram_cooldown > 0.0:
		return
	for rival in rival_carts:
		if rival != null and global_position.distance_to(rival.global_position) < 2.2:
			_ram_cooldown = 1.2
			dirty_ram_count += 1
			dirty_ram_warning.emit(dirty_ram_count)
			GameState.emit_toast("Fair-play warning! Side-ram vendam")
			return

func _check_checkpoint_progress() -> void:
	if checkpoints.is_empty():
		return
	var cp: Node3D = checkpoints[_cp_index]
	if cp != null and global_position.distance_to(cp.global_position) <= 6.5:
		_cp_index += 1
		if _cp_index >= checkpoints.size():
			_cp_index = 0
			if current_lap >= total_laps:
				_finish_race()
			else:
				current_lap += 1

func _finish_race() -> void:
	race_active = false
	var any_rival_done: bool = false
	for r in rival_carts:
		if r is ReklaRivalAI and (r as ReklaRivalAI).finished:
			any_rival_done = true
	var won: bool = not any_rival_done
	var clean_win: bool = (won and dirty_ram_count == 0)
	var respect_gain: int = (10 if clean_win else 6) if won else 2
	GameState.add_respect(respect_gain)
	if won:
		QuestManager.complete_quest_by_id("rekla_champion")
	race_finished.emit(clean_win, elapsed_time_sec, respect_gain)
