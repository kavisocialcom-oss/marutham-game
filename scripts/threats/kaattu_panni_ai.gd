class_name KaattuPanniAI
extends CharacterBody3D

signal crop_raided(plot: CropPlot)
signal boar_scared_away(boar: Node3D)

enum State { WANDER, GRAZE_CROP, TELEGRAPH_CHARGE, CHARGE, STUNNED, FLEE }

@export_group("References")
@export var player_body: CharacterBody3D
@export var player_combat: SilambamCombat
@export var flash_indicator: MeshInstance3D
@export var flee_target: Node3D
@export var target_plots: Array[CropPlot] = []

@export_group("Tuning")
@export var max_health: float = 55.0
@export var walk_speed: float = 2.4
@export var charge_speed: float = 8.2
@export var flee_speed: float = 7.6
@export var aggro_range: float = 7.5
@export var charge_damage: float = 18.0
@export var graze_duration_sec: float = 4.0

var state: State = State.WANDER
var health: float = 55.0

var _active_plot: CropPlot = null
var _state_timer: float = 0.0
var _charge_dir: Vector3 = Vector3.FORWARD
var _charge_hit_done: bool = false
var _flee_after_stun: bool = false
var _knock_vel: Vector3 = Vector3.ZERO
var _gravity: float = 9.8

func _ready() -> void:
	health = max_health
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	if flash_indicator != null:
		flash_indicator.visible = false
	_pick_next_plot()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	_knock_vel = _knock_vel.move_toward(Vector3.ZERO, 15.0 * delta)
	velocity.x = 0.0
	velocity.z = 0.0
	if state in [State.WANDER, State.GRAZE_CROP] and player_body != null:
		if _flat_dist(global_position, player_body.global_position) <= aggro_range:
			if player_combat != null:
				player_combat.in_combat = true
			_enter_state(State.TELEGRAPH_CHARGE, 0.65)
	match state:
		State.WANDER:
			if _active_plot == null:
				_pick_next_plot()
			elif _move_toward(_active_plot.global_position, walk_speed, delta, 1.3):
				_enter_state(State.GRAZE_CROP, graze_duration_sec)
		State.GRAZE_CROP:
			_state_timer -= delta
			if _state_timer <= 0.0:
				if _active_plot != null:
					_active_plot.damaged_by_boar = true
					_active_plot._refresh_visuals()
					crop_raided.emit(_active_plot)
					_active_plot = null
				_enter_state(State.WANDER, 0.0)
		State.TELEGRAPH_CHARGE:
			if player_body != null:
				_face_point(player_body.global_position, delta, 10.0)
			_state_timer -= delta
			if flash_indicator != null:
				flash_indicator.visible = (_state_timer <= 0.25)
			if _state_timer <= 0.0:
				if flash_indicator != null:
					flash_indicator.visible = false
				if player_body != null:
					var diff: Vector3 = player_body.global_position - global_position
					_charge_dir = Vector3(diff.x, 0.0, diff.z).normalized()
				_charge_hit_done = false
				_enter_state(State.CHARGE, 0.85)
		State.CHARGE:
			_state_timer -= delta
			velocity.x = _charge_dir.x * charge_speed
			velocity.z = _charge_dir.z * charge_speed
			if not _charge_hit_done and player_body != null and player_combat != null:
				if _flat_dist(global_position, player_body.global_position) <= 1.65:
					_charge_hit_done = true
					player_combat.try_receive_hit(self, charge_damage, true, true)
			if _state_timer <= 0.0:
				_enter_state(State.STUNNED, 0.65)
		State.STUNNED:
			_state_timer -= delta
			if _state_timer <= 0.0:
				if _flee_after_stun or health <= max_health * 0.4:
					_flee_after_stun = false
					_enter_state(State.FLEE, 6.0)
				else:
					_enter_state(State.WANDER, 0.0)
		State.FLEE:
			_state_timer -= delta
			var away: Vector3 = flee_target.global_position if flee_target != null else (global_position + (global_position - (player_body.global_position if player_body != null else Vector3.ZERO)).normalized() * 20.0)
			if _move_toward(away, flee_speed, delta, 1.5) or _state_timer <= 0.0:
				if player_combat != null:
					player_combat.in_combat = false
				boar_scared_away.emit(self)
				queue_free()
				return
	velocity.x += _knock_vel.x
	velocity.z += _knock_vel.z
	move_and_slide()

func _pick_next_plot() -> void:
	for plot in target_plots:
		if plot != null and plot.state in [CropPlot.State.GROWING, CropPlot.State.READY] and not plot.damaged_by_boar:
			_active_plot = plot
			return
	_active_plot = null

func take_silambam_hit(damage: float, guard_break: bool, knock_dir: Vector3) -> void:
	var flat_dir := Vector3(knock_dir.x, 0.0, knock_dir.z).normalized()
	_knock_vel = flat_dir * (7.2 if guard_break else 3.8)
	health -= damage
	if guard_break and state in [State.CHARGE, State.TELEGRAPH_CHARGE]:
		_enter_state(State.STUNNED, 1.1)
	if health <= max_health * 0.4:
		_flee_after_stun = true
		_enter_state(State.FLEE, 6.0)

func apply_parry_stun(duration: float) -> void:
	_enter_state(State.STUNNED, duration)

func apply_blind_stun(duration: float) -> void:
	_flee_after_stun = true
	_enter_state(State.STUNNED, duration)

func _move_toward(target: Vector3, speed: float, delta: float, stop_dist: float) -> bool:
	var diff: Vector3 = target - global_position
	var flat := Vector3(diff.x, 0.0, diff.z)
	if flat.length() <= stop_dist:
		return true
	_face_point(target, delta, 6.5)
	var dir: Vector3 = flat.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	return false

func _face_point(target: Vector3, delta: float, turn_spd: float) -> void:
	var diff: Vector3 = target - global_position
	if Vector2(diff.x, diff.z).length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-diff.x, -diff.z), turn_spd * delta)

func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _enter_state(new_state: State, duration: float) -> void:
	if flash_indicator != null and new_state != State.TELEGRAPH_CHARGE:
		flash_indicator.visible = false
	state = new_state
	_state_timer = duration
