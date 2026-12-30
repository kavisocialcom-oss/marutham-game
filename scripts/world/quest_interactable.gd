class_name QuestInteractable
extends StaticBody3D

signal triggered(action_id: String, actor: Node3D)

@export var action_id: String = ""
@export var prompt_label: String = "Inspect"
@export var required_quest_id: String = ""
@export var hide_after_use: bool = false
@export var glow_mesh: MeshInstance3D

var used: bool = false
var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	if glow_mesh != null:
		var is_active: bool = (not used) and (required_quest_id.is_empty() or GameState.active_quest_id == required_quest_id)
		glow_mesh.visible = is_active
		if is_active:
			glow_mesh.rotation.y += delta * 1.8
			glow_mesh.position.y = 1.15 + sin(_t * 3.0) * 0.16

func get_interact_label() -> String:
	return prompt_label

func interact(player: Node3D) -> void:
	if used and hide_after_use:
		return
	triggered.emit(action_id, player)
	if hide_after_use:
		used = true
		if glow_mesh != null:
			glow_mesh.visible = false
