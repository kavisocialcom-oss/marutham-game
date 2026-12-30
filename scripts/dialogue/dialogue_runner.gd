class_name DialogueRunner
extends Node

signal dialogue_started(scene_id: String)
signal line_displayed(speaker: String, mood: String, text: String)
signal choices_displayed(choices: Array)
signal dialogue_ended(scene_id: String)

@export var player_combat: SilambamCombat

var is_active: bool = false
var _current_scene_id: String = ""
var _nodes_by_id: Dictionary = {}
var _node_order: Array[String] = []
var _current_node_id: String = ""
var _current_node: Dictionary = {}

func _ready() -> void:
	GameState.language_changed.connect(_on_language_changed)

func load_dialogue_file(json_path: String) -> bool:
	var doc: Dictionary = DataLoader.load_json_dict(json_path)
	if doc.is_empty():
		return false
	_current_scene_id = str(doc.get("scene_id", ""))
	_nodes_by_id.clear()
	_node_order.clear()
	for entry in doc.get("nodes", []):
		if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
			var nid: String = str(entry["id"])
			_nodes_by_id[nid] = entry
			_node_order.append(nid)
	return true

func start_dialogue(start_node_id: String = "") -> bool:
	var target_id: String = start_node_id
	if target_id.is_empty():
		for nid in _node_order:
			if _check_conditions(_nodes_by_id[nid].get("conditions", {})):
				target_id = nid
				break
	if target_id.is_empty() or not _nodes_by_id.has(target_id):
		return false
	is_active = true
	TimeManager.paused = true
	dialogue_started.emit(_current_scene_id)
	_show_node(target_id, true)
	return true

func select_choice(choice_index: int) -> void:
	if not is_active:
		return
	var choices: Array = _current_node.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return
	var chosen: Dictionary = choices[choice_index]
	_apply_effects(chosen.get("effects", {}))
	_advance_to(str(chosen.get("next", "END")))

func advance_line() -> void:
	if not is_active:
		return
	if not (_current_node.get("choices", []) as Array).is_empty():
		return
	_advance_to(str(_current_node.get("next", "END")))

func _on_language_changed(_lang: String) -> void:
	if is_active and not _current_node_id.is_empty():
		_show_node(_current_node_id, false) # Re-emit text live without re-applying effects

func _show_node(node_id: String, run_effects: bool) -> void:
	_current_node_id = node_id
	_current_node = _nodes_by_id[node_id]
	if run_effects:
		_apply_effects(_current_node.get("effects", {}))
	line_displayed.emit(str(_current_node.get("speaker", "")), str(_current_node.get("mood", "neutral")), _pick_localized_text(_current_node.get("text", {})))
	var formatted: Array = []
	var raw_choices: Array = _current_node.get("choices", [])
	for i in range(raw_choices.size()):
		var c: Dictionary = raw_choices[i]
		if typeof(c) != TYPE_DICTIONARY or not _check_conditions(c.get("conditions", {})):
			continue
		formatted.append({"id": str(c.get("id", str(i))), "label": _pick_localized_text(c.get("label", {})), "index": i})
	choices_displayed.emit(formatted)

func _advance_to(next_id: String) -> void:
	if next_id.is_empty() or next_id == "END" or not _nodes_by_id.has(next_id):
		is_active = false
		TimeManager.paused = false
		_current_node_id = ""
		_current_node = {}
		dialogue_ended.emit(_current_scene_id)
		return
	_show_node(next_id, true)

func _check_conditions(cond: Variant) -> bool:
	if typeof(cond) != TYPE_DICTIONARY or cond.is_empty():
		return true
	if cond.has("act_min") and GameState.current_act < int(cond["act_min"]): return false
	if cond.has("respect_min") and GameState.respect < int(cond["respect_min"]): return false
	if cond.has("respect_max") and GameState.respect > int(cond["respect_max"]): return false
	if cond.has("flag_not_set") and GameState.has_flag(str(cond["flag_not_set"])): return false
	if cond.has("flag_set") and not GameState.has_flag(str(cond["flag_set"])): return false
	return true

func _apply_effects(eff: Variant) -> void:
	if typeof(eff) != TYPE_DICTIONARY or eff.is_empty():
		return
	if eff.has("set_flag"):
		GameState.set_flag(str(eff["set_flag"]), true)
	if eff.has("respect_delta"):
		GameState.add_respect(int(eff["respect_delta"]))
	if eff.has("bond_npc") and eff.has("bond_delta"):
		GameState.add_bond(str(eff["bond_npc"]), int(eff["bond_delta"]))
	if eff.has("cash_delta"):
		GameState.add_cash(int(eff["cash_delta"]))
	if eff.has("add_item_id") and eff.has("add_item_qty"):
		ProgressionManager.add_item(str(eff["add_item_id"]), int(eff["add_item_qty"]))
	if eff.has("start_quest"):
		GameState.start_quest(str(eff["start_quest"]))
	if eff.has("complete_quest"):
		QuestManager.complete_quest_by_id(str(eff["complete_quest"]))
	if eff.has("trigger_ending") and bool(eff["trigger_ending"]):
		QuestManager.ending_triggered.emit(ProgressionManager.evaluate_ending())
	if eff.has("restore_stamina") and player_combat != null:
		player_combat.stamina = clampf(player_combat.stamina + float(eff["restore_stamina"]), 0.0, player_combat.max_stamina)
		player_combat.stamina_changed.emit(player_combat.stamina, player_combat.max_stamina)
	if eff.has("show_toast") and not eff.has("respect_delta"):
		GameState.emit_toast(str(eff["show_toast"]))

func _pick_localized_text(text_dict: Variant) -> String:
	if typeof(text_dict) != TYPE_DICTIONARY:
		return str(text_dict)
	var preferred: String = str(text_dict.get(GameState.language, ""))
	if not preferred.is_empty() and preferred != "paste_unicode_tamil_here":
		return preferred
	var fb: String = str(text_dict.get("tanglish", ""))
	return fb if not fb.is_empty() else str(text_dict.get("en", ""))
