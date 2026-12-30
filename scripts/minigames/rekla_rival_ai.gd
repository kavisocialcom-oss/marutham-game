class_name ReklaRivalAI
extends CharacterBody3D

@export var checkpoints: Array[Node3D] = []
@export var total_laps: int = 3
@export var base_speed: float = 16.0

var racing: bool = false
var finished: bool = false
var current_lap: int = 1
var _cp_idx: int = 0
var _gravity: float = 9.8

func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))

func start_racing() -> void:
	racing = true
	finished = false
	current_lap = 1
	_cp_idx = 0

func _physics_process(delta: float) -> void:
	if not is_on_floor(): velocity.y -= _gravity * delta
	else: velocity.y = 0.0
	if not racing or finished or checkpoints.is_empty():
		return
	var target: Vector3 = checkpoints[_cp_idx].global_position
	var diff: Vector3 = target - global_position
	var flat := Vector3(diff.x, 0.0, diff.z)
	if flat.length() <= 5.5:
		_cp_idx += 1
		if _cp_idx >= checkpoints.size():
			_cp_idx = 0
			if current_lap >= total_laps:
				finished = true
				racing = false
				return
			current_lap += 1
		return
	var dir: Vector3 = flat.normalized()
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 4.0 * delta)
	velocity.x = dir.x * base_speed * randf_range(0.94, 1.05)
	velocity.z = dir.z * base_speed * randf_range(0.94, 1.05)
	move_and_slide()
