class_name InteractionRay
extends Node3D

signal prompt_changed(visible_flag: bool, prompt_text: String, target_kind: String)

@export var interact_area: Area3D
@export var player_body: CharacterBody3D

var current_target: Node = null

func _physics_process(_delta: float) -> void:
	var best: Node = _find_best_target()
	if best != current_target:
		current_target = best
		_emit_prompt_for(current_target)

func trigger_interact(active_tool_id: String, seed_crop_data: Dictionary = {}) -> bool:
	if current_target == null:
		return false
	if current_target is CropPlot:
		return (current_target as CropPlot).interact(active_tool_id, seed_crop_data)
	if current_target.has_method("interact"):
		current_target.call("interact", player_body)
		return true
	return false

func _find_best_target() -> Node:
	if interact_area == null or player_body == null:
		return null
	var fwd: Vector3 = -player_body.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best_node: Node = null
	var best_score: float = INF
	for body in interact_area.get_overlapping_bodies():
		var c: Node = _resolve_interactable(body)
		if c != null:
			var s: float = _score_candidate(c, fwd)
			if s < best_score:
				best_score = s
				best_node = c
	for area in interact_area.get_overlapping_areas():
		var c: Node = _resolve_interactable(area)
		if c != null:
			var s: float = _score_candidate(c, fwd)
			if s < best_score:
				best_score = s
				best_node = c
	return best_node

func _resolve_interactable(node: Node) -> Node:
	if node == player_body:
		return null
	if node is CropPlot or node.has_method("interact"):
		return node
	var parent: Node = node.get_parent()
	if parent != null and (parent is CropPlot or parent.has_method("interact")):
		return parent
	return null

func _score_candidate(candidate: Node, fwd: Vector3) -> float:
	if not (candidate is Node3D):
		return 999.0
	var diff: Vector3 = (candidate as Node3D).global_position - player_body.global_position
	diff.y = 0.0
	var dist: float = diff.length()
	var penalty: float = (1.0 - fwd.dot(diff.normalized())) * 1.4 if dist > 0.05 else 0.0
	return dist + penalty

func _emit_prompt_for(target: Node) -> void:
	if target == null:
		prompt_changed.emit(false, "", "none")
		return
	if target is CropPlot:
		var cp := target as CropPlot
		var lbl: String = "Plot"
		match cp.state:
			CropPlot.State.EMPTY: lbl = "[E] Uzhavu (Plough)"
			CropPlot.State.PLOUGHED: lbl = "[E] Vidhai / Water"
			CropPlot.State.GROWING: lbl = "[E] Water / Compost"
			CropPlot.State.READY: lbl = "[E] Aruvadai (Harvest)"
		prompt_changed.emit(true, lbl, "crop")
		return
	if target.has_method("get_interact_label"):
		prompt_changed.emit(true, "[E] " + str(target.call("get_interact_label")), "npc_or_world")
	else:
		prompt_changed.emit(true, "[E] Interact", "npc_or_world")
