class_name NpcRoutineController
extends Node

@export var npc_nodes: Dictionary = {} # npc_id -> Node3D
@export var location_markers: Dictionary = {} # location_key -> Node3D

func _ready() -> void:
	if npc_nodes.is_empty():
		for n in get_tree().get_nodes_in_group("village_npcs"):
			if n is NpcInteractable:
				npc_nodes[(n as NpcInteractable).npc_id] = n
	if location_markers.is_empty():
		var lm_root := get_parent().get_node_or_null("LocationMarkers")
		if lm_root == null and get_parent().get_parent() != null:
			lm_root = get_parent().get_parent().get_node_or_null("LocationMarkers")
		if lm_root != null:
			for c in lm_root.get_children():
				if c is Node3D:
					location_markers[c.name] = c
	TimeManager.phase_changed.connect(func(_p: TimeManager.Phase, _l: String) -> void: refresh_all())
	TimeManager.weather_changed.connect(func(_w: TimeManager.Weather, _s: TimeManager.Season) -> void: refresh_all())
	refresh_all()

func refresh_all() -> void:
	var slot_key: String = _pick_schedule_key()
	for npc_id in npc_nodes.keys():
		var npc_node := npc_nodes[npc_id] as Node3D
		if npc_node == null or not DataLoader.npc_routines.has(npc_id):
			continue
		var sched: Dictionary = DataLoader.npc_routines[npc_id]
		var loc_key: String = str(sched.get(slot_key, sched.get("pagal", "")))
		if location_markers.has(loc_key) and location_markers[loc_key] is Node3D:
			npc_node.global_position = (location_markers[loc_key] as Node3D).global_position

func _pick_schedule_key() -> String:
	if GameState.has_flag("thiruvizha_active"):
		return "festival"
	if TimeManager.current_weather == TimeManager.Weather.RAIN:
		return "rain_shift"
	match TimeManager.current_phase:
		TimeManager.Phase.KAALAI: return "kaalai"
		TimeManager.Phase.MAALAI: return "maalai"
		TimeManager.Phase.IRAVU, TimeManager.Phase.NADUKOODU_IRAVU: return "iravu"
		_: return "pagal"
