class_name SilambamCombat
extends Node

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal veeram_changed(current: float, maximum: float)
signal state_changed(new_state: State)
signal parry_succeeded(attacker: Node3D)
signal chuzhal_veechu_triggered()
signal hit_feedback(hit_pos: Vector3, heavy: bool, parried: bool)

enum State {
	IDLE, LIGHT_WINDUP, LIGHT_ACTIVE, CHARGE_THRUST, THRUST_ACTIVE,
	PARRY_WINDOW, PARRY_BLOCK, DODGE, CHUZHAL, RECOVERY, STUNNED
}

@export_group("References")
@export var body: CharacterBody3D
@export var staff_hitbox: Area3D
@export var chuzhal_hitbox: Area3D
@export var torch_cone: Area3D

@export_group("Stats")
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var max_veeram: float = 100.0
@export var stamina_regen_per_sec: float = 22.0
@export var base_staff_damage: float = 18.0
@export var parry_window_sec: float = 0.22
@export var thrust_hold_threshold: float = 0.35
@export var combo_reset_sec: float = 0.85
@export var dodge_speed: float = 9.5
@export var torch_cooldown_sec: float = 5.0
@export var is_night_time: bool = false

var state: State = State.IDLE
var in_combat: bool = false
var is_riding_vehicle: bool = false
var health: float = 100.0
var stamina: float = 100.0
var veeram: float = 0.0

var combo_step: int = 0
var combo_buffered: bool = false
var combo_reset_timer: float = 0.0
var state_timer: float = 0.0
var attack_hold_timer: float = 0.0
var tracking_attack_hold: bool = false
var torch_cooldown_timer: float = 0.0
var invulnerable: bool = false

var dodge_direction: Vector3 = Vector3.ZERO
var already_hit_ids: Dictionary = {}

func _ready() -> void:
	health = max_health
	stamina = max_stamina
	_set_hitbox_active(staff_hitbox, false)
	_set_hitbox_active(chuzhal_hitbox, false)
	if staff_hitbox != null:
		staff_hitbox.body_entered.connect(_on_staff_hit_body)
	if chuzhal_hitbox != null:
		chuzhal_hitbox.body_entered.connect(_on_chuzhal_hit_body)

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	if not is_riding_vehicle:
		_handle_inputs(delta)
	_process_state(delta)

func _update_timers(delta: float) -> void:
	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0 and state == State.IDLE:
			combo_step = 0
	if torch_cooldown_timer > 0.0:
		torch_cooldown_timer -= delta
	if state == State.IDLE and stamina < max_stamina:
		stamina = clampf(stamina + stamina_regen_per_sec * delta, 0.0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)

func _handle_inputs(delta: float) -> void:
	if state == State.STUNNED:
		return
	if Input.is_action_just_pressed("chuzhal") and veeram >= max_veeram:
		if state in [State.IDLE, State.RECOVERY, State.PARRY_BLOCK]:
			_start_chuzhal()
			return
	if Input.is_action_just_pressed("torch_flash") and is_night_time:
		if torch_cooldown_timer <= 0.0 and _spend_stamina(15.0):
			_trigger_torch_flash()
			return
	# Dodge runs cleanly when in_combat or holding Alt (avoid fighting jump Space in calm roam)
	var dodge_requested: bool = Input.is_action_just_pressed("dodge") and (in_combat or Input.is_key_pressed(KEY_ALT))
	if dodge_requested and state in [State.IDLE, State.RECOVERY, State.PARRY_BLOCK]:
		if _spend_stamina(18.0):
			_start_dodge()
			return
	if Input.is_action_just_pressed("parry") and state in [State.IDLE, State.RECOVERY]:
		if _spend_stamina(6.0):
			_enter_state(State.PARRY_WINDOW, parry_window_sec)
			return
	if state == State.PARRY_BLOCK and not Input.is_action_pressed("parry"):
		_enter_state(State.IDLE, 0.0)
	if Input.is_action_just_pressed("attack"):
		if state == State.IDLE:
			tracking_attack_hold = true
			attack_hold_timer = 0.0
		elif state in [State.LIGHT_ACTIVE, State.RECOVERY]:
			combo_buffered = true
	if tracking_attack_hold:
		if Input.is_action_pressed("attack"):
			attack_hold_timer += delta
			if attack_hold_timer >= thrust_hold_threshold:
				tracking_attack_hold = false
				if _spend_stamina(22.0):
					_enter_state(State.CHARGE_THRUST, 0.14)
		else:
			tracking_attack_hold = false
			_start_light_attack()

func _process_state(delta: float) -> void:
	if state == State.DODGE and body != null:
		body.velocity.x = dodge_direction.x * dodge_speed
		body.velocity.z = dodge_direction.z * dodge_speed
		body.move_and_slide()
	if state_timer > 0.0:
		state_timer -= delta
		if state_timer <= 0.0:
			_on_state_timer_expired()

func _on_state_timer_expired() -> void:
	match state:
		State.LIGHT_WINDUP:
			already_hit_ids.clear()
			_set_hitbox_active(staff_hitbox, true)
			_enter_state(State.LIGHT_ACTIVE, 0.18)
		State.LIGHT_ACTIVE:
			_set_hitbox_active(staff_hitbox, false)
			combo_reset_timer = combo_reset_sec
			if combo_buffered and combo_step < 3:
				combo_buffered = false
				_start_light_attack()
			else:
				combo_buffered = false
				_enter_state(State.RECOVERY, 0.22)
		State.CHARGE_THRUST:
			already_hit_ids.clear()
			_set_hitbox_active(staff_hitbox, true)
			_enter_state(State.THRUST_ACTIVE, 0.24)
		State.THRUST_ACTIVE:
			_set_hitbox_active(staff_hitbox, false)
			_enter_state(State.RECOVERY, 0.34)
		State.PARRY_WINDOW:
			_enter_state(State.PARRY_BLOCK if Input.is_action_pressed("parry") else State.IDLE, 0.0)
		State.DODGE:
			invulnerable = false
			_enter_state(State.IDLE, 0.0)
		State.CHUZHAL:
			_set_hitbox_active(chuzhal_hitbox, false)
			_enter_state(State.RECOVERY, 0.28)
		State.RECOVERY, State.STUNNED:
			_enter_state(State.IDLE, 0.0)

func _start_light_attack() -> void:
	var costs: Array[float] = [8.0, 10.0, 12.0]
	var next_idx: int = combo_step % 3
	if not _spend_stamina(costs[next_idx]):
		return
	combo_step = next_idx + 1
	_enter_state(State.LIGHT_WINDUP, 0.10)

func _start_dodge() -> void:
	invulnerable = true
	if body != null:
		var v := Vector3(body.velocity.x, 0.0, body.velocity.z)
		dodge_direction = v.normalized() if v.length() > 0.2 else -body.global_transform.basis.z
	_enter_state(State.DODGE, 0.28)

func _start_chuzhal() -> void:
	veeram = 0.0
	veeram_changed.emit(veeram, max_veeram)
	already_hit_ids.clear()
	_set_hitbox_active(chuzhal_hitbox, true)
	chuzhal_veechu_triggered.emit()
	_enter_state(State.CHUZHAL, 0.45)

func _trigger_torch_flash() -> void:
	torch_cooldown_timer = torch_cooldown_sec
	if torch_cone == null:
		return
	for target in torch_cone.get_overlapping_bodies():
		if target != body and target.has_method("apply_blind_stun"):
			target.apply_blind_stun(1.8)

func try_receive_hit(attacker: Node3D, damage: float, is_heavy: bool, parryable: bool) -> void:
	if invulnerable:
		return
	if state == State.PARRY_WINDOW and parryable:
		stamina = clampf(stamina + 6.0, 0.0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)
		_add_veeram(25.0)
		if attacker != null and attacker.has_method("apply_parry_stun"):
			attacker.apply_parry_stun(1.4)
		parry_succeeded.emit(attacker)
		hit_feedback.emit(body.global_position if body != null else Vector3.ZERO, is_heavy, true)
		_enter_state(State.IDLE, 0.0)
		return
	if state == State.PARRY_BLOCK:
		var block_cost: float = 20.0 if is_heavy else 14.0
		if _spend_stamina(block_cost):
			_apply_health_damage(damage * (0.45 if is_heavy else 0.30))
			_add_veeram(6.0)
			return
		_apply_health_damage(damage * 0.85)
		_enter_state(State.STUNNED, 0.55)
		return
	_apply_health_damage(damage)
	hit_feedback.emit(body.global_position if body != null else Vector3.ZERO, is_heavy, false)
	_enter_state(State.STUNNED, 0.35 if is_heavy else 0.20)

func _on_staff_hit_body(target: Node3D) -> void:
	if target == body or already_hit_ids.has(target.get_instance_id()):
		return
	already_hit_ids[target.get_instance_id()] = true
	if target.has_method("take_silambam_hit"):
		var is_thrust: bool = (state == State.THRUST_ACTIVE)
		var dmg: float = base_staff_damage * (1.45 if is_thrust else (1.0 + 0.15 * float(combo_step - 1)))
		var dir: Vector3 = (target.global_position - body.global_position).normalized() if body != null else Vector3.FORWARD
		target.take_silambam_hit(dmg, is_thrust, dir)
		_add_veeram(12.0 if is_thrust else 6.0)
		hit_feedback.emit(target.global_position, is_thrust, false)

func _on_chuzhal_hit_body(target: Node3D) -> void:
	if target == body or already_hit_ids.has(target.get_instance_id()):
		return
	already_hit_ids[target.get_instance_id()] = true
	if target.has_method("take_silambam_hit"):
		var dir: Vector3 = (target.global_position - body.global_position).normalized() if body != null else Vector3.FORWARD
		target.take_silambam_hit(base_staff_damage * 1.85, true, dir)
		hit_feedback.emit(target.global_position, true, false)

func _apply_health_damage(amount: float) -> void:
	health = clampf(health - amount, 0.0, max_health)
	health_changed.emit(health, max_health)

func _add_veeram(amount: float) -> void:
	veeram = clampf(veeram + amount, 0.0, max_veeram)
	veeram_changed.emit(veeram, max_veeram)

func _spend_stamina(cost: float) -> bool:
	if stamina < cost:
		return false
	stamina = clampf(stamina - cost, 0.0, max_stamina)
	stamina_changed.emit(stamina, max_stamina)
	return true

func _enter_state(new_state: State, duration: float) -> void:
	state = new_state
	state_timer = duration
	state_changed.emit(new_state)

func _set_hitbox_active(area: Area3D, active: bool) -> void:
	if area != null:
		area.monitoring = active
		area.set_deferred("monitorable", active)
