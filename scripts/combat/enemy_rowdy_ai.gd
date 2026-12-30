class_name EnemyRowdyAI
extends CharacterBody3D

signal alert_level_changed(enemy: Node3D, level: AlertLevel)
signal defeated(enemy: Node3D)

enum State { PATROL, INVESTIGATE, CHASE, WINDUP, RECOVER, GUARDING, STUNNED, DEFEATED }
enum AlertLevel { CALM, SUSPICIOUS, ALERT }

@export_group("References")
@export var player_body: CharacterBody3D
@export var player_combat: SilambamCombat
@export var flash_indicator: MeshInstance3D
@export var patrol_points: Array[Node3D] = []

@export_group("Movement & Health")
@export var max_health: float = 80.0
@export var patrol_speed: float = 2.0
@export var chase_speed: float = 4.2
@export var turn_speed: float = 7.0

@export_group("Stealth Vision")
@export var sight_range: float = 11.0
@export var sight_angle_deg: float = 75.0
@export var suspicion_fill_rate: float = 0.85
@export var suspicion_decay_rate: float = 0.35

@export_group("Combat Tuning")
@export var attack_range: float = 2.1
@export var attack_damage: float = 16.0
@export var is_heavy_enemy: bool = false
@export var windup_sec: float = 0.42
@export var white_flash_lead_sec: float = 0.25
@export var recover_sec: float = 0.65
@export var can_block: bool = true

var state: State = State.PATROL
var alert_level: AlertLevel = AlertLevel.CALM
var health: float = 80.0
var suspicion: float = 0.0
var is_guarding: bool = false

var _patrol_index: int = 0
var _state_timer: float = 0.0
var _investigate_pos: Vector3 = Vector3.ZERO
var _knock_vel: Vector3 = Vector3.ZERO
var _gravity: float = 9.8

func _ready() -> void:
	add_to_group("stealth_enemies")
	health = max_health
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	if flash_indicator != null:
		flash_indicator.visible = false

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	_knock_vel = _knock_vel.move_toward(Vector3.ZERO, 14.0 * delta)
	_update_detection(delta)
	_update_state(delta)
	velocity.x += _knock_vel.x
	velocity.z += _knock_vel.z
	move_and_slide()

func _update_detection(delta: float) -> void:
	if state in [State.STUNNED, State.WINDUP, State.RECOVER] or player_body == null:
		return
	var sees_player: bool = _can_see_player()
	if sees_player:
		var dist: float = global_position.distance_to(player_body.global_position)
		var mult: float = clampf(1.6 - (dist / maxf(sight_range, 1.0)), 0.5, 1.6)
		suspicion = clampf(suspicion + suspicion_fill_rate * mult * delta, 0.0, 1.0)
		_investigate_pos = player_body.global_position
	else:
		suspicion = clampf(suspicion - suspicion_decay_rate * delta, 0.0, 1.0)
	var next_level: AlertLevel = AlertLevel.CALM
	if suspicion >= 0.95:
		next_level = AlertLevel.ALERT
	elif suspicion >= 0.25:
		next_level = AlertLevel.SUSPICIOUS
	if next_level != alert_level:
		alert_level = next_level
		alert_level_changed.emit(self, alert_level)
		if alert_level == AlertLevel.ALERT and state in [State.PATROL, State.INVESTIGATE]:
			_enter_state(State.CHASE, 0.0)
		elif alert_level == AlertLevel.SUSPICIOUS and state == State.PATROL:
			_enter_state(State.INVESTIGATE, 4.5)
		elif alert_level == AlertLevel.CALM and state in [State.CHASE, State.INVESTIGATE] and not sees_player:
			_enter_state(State.PATROL, 0.0)

func _update_state(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	match state:
		State.PATROL:
			if patrol_points.is_empty():
				return
			if _move_toward_point(patrol_points[_patrol_index].global_position, patrol_speed, delta, 0.6):
				_patrol_index = (_patrol_index + 1) % patrol_points.size()
		State.INVESTIGATE:
			_state_timer -= delta
			if _move_toward_point(_investigate_pos, patrol_speed * 1.15, delta, 1.0) and _state_timer <= 0.0:
				_enter_state(State.PATROL, 0.0)
		State.CHASE:
			if player_body == null:
				_enter_state(State.PATROL, 0.0)
				return
			_face_point(player_body.global_position, delta)
			if _flat_distance(global_position, player_body.global_position) > attack_range:
				_move_toward_point(player_body.global_position, chase_speed, delta, attack_range * 0.85)
			elif can_block and is_heavy_enemy and randf() < 0.28:
				is_guarding = true
				_enter_state(State.GUARDING, 1.2)
			else:
				_enter_state(State.WINDUP, windup_sec)
		State.GUARDING:
			if player_body != null:
				_face_point(player_body.global_position, delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				is_guarding = false
				_enter_state(State.WINDUP, windup_sec)
		State.WINDUP:
			if player_body != null:
				_face_point(player_body.global_position, delta)
			_state_timer -= delta
			if flash_indicator != null:
				flash_indicator.visible = (_state_timer <= white_flash_lead_sec and _state_timer > 0.0)
			if _state_timer <= 0.0:
				if flash_indicator != null:
					flash_indicator.visible = false
				_deliver_strike()
				_enter_state(State.RECOVER, recover_sec)
		State.RECOVER, State.STUNNED:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_state(State.CHASE if alert_level == AlertLevel.ALERT else State.PATROL, 0.0)

func _deliver_strike() -> void:
	if player_body != null and player_combat != null:
		if _flat_distance(global_position, player_body.global_position) <= attack_range * 1.25:
			player_combat.try_receive_hit(self, attack_damage, is_heavy_enemy, true)

func _can_see_player() -> bool:
	if player_body == null:
		return false
	var eff_range: float = sight_range
	var tm = get_node_or_null("/root/TimeManager")
	if tm != null and tm.has_method("get_visibility_multiplier"):
		eff_range *= float(tm.get_visibility_multiplier())
	if "is_crouching" in player_body and player_body.is_crouching:
		eff_range *= 0.65
	var to_p: Vector3 = player_body.global_position - global_position
	var flat_to := Vector3(to_p.x, 0.0, to_p.z)
	if flat_to.length() > eff_range or flat_to.length() < 0.01:
		return false
	var fwd: Vector3 = -global_transform.basis.z
	var flat_fwd := Vector3(fwd.x, 0.0, fwd.z).normalized()
	if flat_fwd.dot(flat_to.normalized()) < cos(deg_to_rad(sight_angle_deg * 0.5)):
		return false
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 1.4, 0.0),
		player_body.global_position + Vector3(0.0, 1.1, 0.0),
		1
	)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func hear_noise(origin: Vector3, noise_radius: float) -> void:
	if state in [State.DEFEATED, State.STUNNED, State.WINDUP]:
		return
	var eff_radius: float = noise_radius
	var tm = get_node_or_null("/root/TimeManager")
	if tm != null and tm.has_method("get_noise_multiplier"):
		eff_radius *= float(tm.get_noise_multiplier())
	if global_position.distance_to(origin) <= eff_radius:
		_investigate_pos = origin
		suspicion = maxf(suspicion, 0.55)
		alert_level = AlertLevel.SUSPICIOUS
		alert_level_changed.emit(self, alert_level)
		if state == State.PATROL:
			_enter_state(State.INVESTIGATE, 5.0)

func take_silambam_hit(damage: float, guard_break: bool, knock_dir: Vector3) -> void:
	if state == State.DEFEATED:
		return
	var dir_flat := Vector3(knock_dir.x, 0.0, knock_dir.z).normalized()
	if is_guarding and not guard_break:
		_knock_vel = dir_flat * 2.2
		return
	if guard_break and is_guarding:
		is_guarding = false
		_knock_vel = dir_flat * 6.5
		_enter_state(State.STUNNED, 1.0)
	else:
		_knock_vel = dir_flat * (6.0 if guard_break else 3.2)
	health -= damage
	suspicion = 1.0
	if alert_level != AlertLevel.ALERT:
		alert_level = AlertLevel.ALERT
		alert_level_changed.emit(self, alert_level)
	if health <= 0.0:
		_knockout()
	elif state != State.STUNNED:
		_enter_state(State.STUNNED, 0.28)

func apply_parry_stun(duration: float) -> void:
	if state == State.DEFEATED:
		return
	is_guarding = false
	_enter_state(State.STUNNED, duration)

func apply_blind_stun(duration: float) -> void:
	if state == State.DEFEATED:
		return
	is_guarding = false
	_enter_state(State.STUNNED, duration)

func _knockout() -> void:
	state = State.DEFEATED
	is_guarding = false
	alert_level = AlertLevel.CALM
	alert_level_changed.emit(self, alert_level)
	if flash_indicator != null:
		flash_indicator.visible = false
	set_collision_layer_value(3, false)
	rotation_degrees.x = -85.0
	defeated.emit(self)

func _move_toward_point(target: Vector3, speed: float, delta: float, stop_dist: float) -> bool:
	var diff: Vector3 = target - global_position
	var flat := Vector3(diff.x, 0.0, diff.z)
	if flat.length() <= stop_dist:
		return true
	var dir: Vector3 = flat.normalized()
	_face_point(target, delta)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	return false

func _face_point(target: Vector3, delta: float) -> void:
	var diff: Vector3 = target - global_position
	if Vector2(diff.x, diff.z).length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-diff.x, -diff.z), turn_speed * delta)

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _enter_state(new_state: State, duration: float) -> void:
	if flash_indicator != null and new_state != State.WINDUP:
		flash_indicator.visible = false
	state = new_state
	_state_timer = duration
