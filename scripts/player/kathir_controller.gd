class_name KathirController
extends CharacterBody3D

signal crouch_changed(crouching: bool)
signal active_tool_changed(tool_id: String)

@export_group("Scene References")
@export var camera_pivot: Node3D
@export var spring_arm: SpringArm3D
@export var combat: SilambamCombat
@export var interaction_sensor: InteractionRay
@export var touch_joystick: TouchJoystick
@export var dialogue_runner: DialogueRunner

@export_group("Movement Tuning")
@export var walk_speed: float = 4.6
@export var sprint_speed: float = 7.2
@export var crouch_speed: float = 2.4
@export var jump_velocity: float = 4.8
@export var acceleration: float = 14.0
@export var deceleration: float = 16.0
@export var turn_speed: float = 11.0
@export var sprint_stamina_per_sec: float = 10.5

@export_group("Camera Tuning")
@export var mouse_sensitivity: float = 0.0028
@export var touch_look_sensitivity: float = 0.0055
@export var min_pitch_deg: float = -52.0
@export var max_pitch_deg: float = 24.0
@export var stand_pivot_height: float = 1.55
@export var crouch_pivot_height: float = 1.18
@export var camera_follow_smooth: float = 14.0

@export_group("Stealth Noise Emission")
@export var noise_emit_interval: float = 0.65
@export var crouch_noise_radius: float = 2.2
@export var walk_noise_radius: float = 6.0
@export var sprint_noise_radius: float = 12.5

var is_crouching: bool = false
var is_riding_vehicle: bool = false
var has_heat_food_buff: bool = false
var active_tool_id: String = "manvetti"
var active_seed_crop_data: Dictionary = {}

var _camera_yaw: float = 0.0
var _camera_pitch_rad: float = deg_to_rad(-12.0)
var _look_touch_index: int = -1
var _noise_timer: float = 0.0
var _step_timer: float = 0.0
var _gravity: float = 9.8
var _is_mobile: bool = false

func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_is_mobile = OS.has_feature("mobile")
	if camera_pivot != null:
		camera_pivot.top_level = true
		camera_pivot.global_position = global_position + Vector3(0.0, stand_pivot_height, 0.0)
	_camera_yaw = rotation.y
	if not _is_mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if dialogue_runner != null:
		dialogue_runner.dialogue_started.connect(_on_dialogue_started)
		dialogue_runner.dialogue_ended.connect(_on_dialogue_ended)

func _unhandled_input(event: InputEvent) -> void:
	if not _is_mobile and event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		return
	if _is_dialogue_open() or is_riding_vehicle:
		return
	if not _is_mobile and event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_camera_look(event.relative, mouse_sensitivity)
	elif event is InputEventScreenTouch:
		var half_w: float = get_viewport().get_visible_rect().size.x * 0.5
		if event.pressed and _look_touch_index == -1 and event.position.x > half_w:
			_look_touch_index = event.index
		elif not event.pressed and event.index == _look_touch_index:
			_look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_index:
		_apply_camera_look(event.relative, touch_look_sensitivity)
	if event.is_action_pressed("crouch"):
		set_crouch(not is_crouching)
	if event.is_action_pressed("interact") and interaction_sensor != null:
		interaction_sensor.trigger_interact(active_tool_id, active_seed_crop_data)

func _physics_process(delta: float) -> void:
	_update_camera_pivot(delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	if _is_dialogue_open() or is_riding_vehicle:
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, deceleration * delta)
		move_and_slide()
		return
	if combat != null and combat.state == SilambamCombat.State.DODGE:
		return
	var input_dir: Vector2 = _read_move_input()
	var wants_sprint: bool = _read_sprint_intent(input_dir)
	var move_scale: float = _get_combat_move_scale()
	if wants_sprint and is_crouching:
		set_crouch(false)
	var target_speed: float = walk_speed
	if is_crouching:
		target_speed = crouch_speed
	elif wants_sprint and _consume_sprint_stamina(delta):
		target_speed = sprint_speed
	else:
		wants_sprint = false
	target_speed *= move_scale
	var cam_forward := Vector3(-sin(_camera_yaw), 0.0, -cos(_camera_yaw))
	var cam_right := Vector3(cos(_camera_yaw), 0.0, -sin(_camera_yaw))
	var move_dir: Vector3 = cam_right * input_dir.x + cam_forward * (-input_dir.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	var rate: float = acceleration if move_dir.length() > 0.05 else deceleration
	velocity.x = move_toward(velocity.x, move_dir.x * target_speed, rate * delta)
	velocity.z = move_toward(velocity.z, move_dir.z * target_speed, rate * delta)
	if move_dir.length() > 0.1 and move_scale > 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(-move_dir.x, -move_dir.z), turn_speed * delta)
	# Space = Jump only when calm roam; during combat Space maps to Dodge cleanly
	if Input.is_action_just_pressed("jump") and is_on_floor() and _can_jump():
		velocity.y = jump_velocity
	move_and_slide()
	_update_footsteps_and_noise(delta, wants_sprint)

func set_crouch(enabled: bool) -> void:
	if is_crouching == enabled:
		return
	is_crouching = enabled
	crouch_changed.emit(is_crouching)

func set_riding_vehicle(riding: bool) -> void:
	is_riding_vehicle = riding
	if combat != null:
		combat.is_riding_vehicle = riding

func set_active_tool(tool_id: String, seed_crop_data: Dictionary = {}) -> void:
	active_tool_id = tool_id
	active_seed_crop_data = seed_crop_data
	active_tool_changed.emit(tool_id)

func _read_move_input() -> Vector2:
	if touch_joystick != null and touch_joystick.move_vector.length() > 0.01:
		return touch_joystick.move_vector
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

func _read_sprint_intent(input_dir: Vector2) -> bool:
	if input_dir.length() < 0.2:
		return false
	if combat != null and combat.state != SilambamCombat.State.IDLE:
		return false
	if touch_joystick != null and touch_joystick.is_sprinting:
		return true
	return Input.is_action_pressed("sprint")

func _consume_sprint_stamina(delta: float) -> bool:
	if combat == null:
		return true
	var heat_mult: float = 1.22 if (TimeManager.current_phase == TimeManager.Phase.UCHCHA_VEYIL and not has_heat_food_buff) else 1.0
	var cost: float = sprint_stamina_per_sec * heat_mult * delta
	if combat.stamina < cost:
		return false
	combat.stamina = clampf(combat.stamina - cost, 0.0, combat.max_stamina)
	combat.stamina_changed.emit(combat.stamina, combat.max_stamina)
	return true

func _get_combat_move_scale() -> float:
	if combat == null:
		return 1.0
	match combat.state:
		SilambamCombat.State.IDLE: return 1.0
		SilambamCombat.State.PARRY_BLOCK: return 0.42
		SilambamCombat.State.LIGHT_WINDUP, SilambamCombat.State.LIGHT_ACTIVE, SilambamCombat.State.RECOVERY: return 0.22
		_: return 0.0

func _can_jump() -> bool:
	if combat == null:
		return true
	return combat.state == SilambamCombat.State.IDLE and not combat.in_combat

func _apply_camera_look(relative: Vector2, sens: float) -> void:
	_camera_yaw -= relative.x * sens
	_camera_pitch_rad = clampf(_camera_pitch_rad - relative.y * sens, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))

func _update_camera_pivot(delta: float) -> void:
	if camera_pivot == null:
		return
	var target_h: float = crouch_pivot_height if is_crouching else stand_pivot_height
	camera_pivot.global_position = camera_pivot.global_position.lerp(global_position + Vector3(0.0, target_h, 0.0), clampf(camera_follow_smooth * delta, 0.0, 1.0))
	camera_pivot.rotation = Vector3(_camera_pitch_rad, _camera_yaw, 0.0)

func _update_footsteps_and_noise(delta: float, is_sprinting: bool) -> void:
	var flat_speed: float = Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or flat_speed < 0.35:
		_step_timer = 0.0
		_noise_timer = 0.0
		return
	var step_interval: float = 0.56 if is_crouching else (0.31 if is_sprinting else 0.44)
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = step_interval
		var am = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_footstep"):
			am.play_footstep(TimeManager.current_weather == TimeManager.Weather.RAIN)
	_noise_timer -= delta
	if _noise_timer <= 0.0:
		_noise_timer = noise_emit_interval
		var radius: float = crouch_noise_radius if is_crouching else (sprint_noise_radius if is_sprinting else walk_noise_radius)
		for enemy in get_tree().get_nodes_in_group("stealth_enemies"):
			if enemy != null and enemy.has_method("hear_noise"):
				enemy.hear_noise(global_position, radius)

func _is_dialogue_open() -> bool:
	return dialogue_runner != null and dialogue_runner.is_active

func _on_dialogue_started(_scene_id: String) -> void:
	if not _is_mobile:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_dialogue_ended(_scene_id: String) -> void:
	if not _is_mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
