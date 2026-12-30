class_name DistractionThrower
extends Node3D

@export var kal_scene: PackedScene
@export var player_body: KathirController
@export var throw_speed: float = 14.0
@export var throw_upward_boost: float = 4.2
@export var cooldown_sec: float = 1.8

var _cd: float = 0.0

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("throw_kal") and _cd <= 0.0:
		throw_stone()

func throw_stone() -> void:
	if kal_scene == null or player_body == null or player_body.is_riding_vehicle:
		return
	_cd = cooldown_sec
	var stone := kal_scene.instantiate() as RigidBody3D
	if stone == null:
		return
	get_tree().current_scene.add_child(stone)
	var fwd: Vector3 = -player_body.global_transform.basis.z
	stone.global_position = player_body.global_position + Vector3(0.0, 1.35, 0.0) + fwd * 0.7
	stone.linear_velocity = fwd * throw_speed + Vector3(0.0, throw_upward_boost, 0.0)
