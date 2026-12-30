class_name DistractionKal
extends RigidBody3D

@export var noise_radius_m: float = 15.0
var _impacted: bool = false

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_impact)

func _on_impact(_body: Node) -> void:
	if _impacted:
		return
	_impacted = true
	for enemy in get_tree().get_nodes_in_group("stealth_enemies"):
		if enemy != null and enemy.has_method("hear_noise"):
			enemy.hear_noise(global_position, noise_radius_m)
	await get_tree().create_timer(2.0).timeout
	queue_free()
