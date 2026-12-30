class_name LorryPathMover
extends PathFollow3D

@export var drive_speed_mps: float = 11.5
var driving: bool = false

func start_driving() -> void:
	progress = 0.0
	driving = true

func _process(delta: float) -> void:
	if driving:
		progress += drive_speed_mps * delta
