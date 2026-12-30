extends Node

signal quest_completed_reward(quest_id: String, title: String)
signal act_changed(new_act: int)
signal ending_triggered(ending_data: Dictionary)

func find_quest(quest_id: String) -> Dictionary:
	for q in DataLoader.quests_data.get("main_missions", []):
		if str(q.get("id", "")) == quest_id:
			return q
	for q in DataLoader.quests_data.get("side_quests", []):
		if str(q.get("id", "")) == quest_id:
			return q
	return {}

func complete_quest_by_id(quest_id: String) -> void:
	if GameState.completed_quests.has(quest_id):
		return
	var spec: Dictionary = find_quest(quest_id)
	if spec.is_empty():
		GameState.complete_quest(quest_id)
		return
	GameState.complete_quest(quest_id)
	if spec.has("sets_flag"):
		GameState.set_flag(str(spec["sets_flag"]), true)
	if spec.has("cash_inr"):
		GameState.add_cash(int(spec["cash_inr"]))
	if spec.has("respect_reward"):
		GameState.add_respect(int(spec["respect_reward"]))
	if spec.has("perk"):
		GameState.set_flag("perk_" + str(spec["perk"]), true)
	var title: String = str(spec.get("title", quest_id))
	ProgressionManager.add_diary_entry("Completed: " + title)
	quest_completed_reward.emit(quest_id, title)
	var next_id: String = str(spec.get("next_quest", ""))
	if next_id == "POST_GAME":
		GameState.set_flag("main_story_complete", true)
		ending_triggered.emit(ProgressionManager.evaluate_ending())
	elif not next_id.is_empty():
		var next_spec: Dictionary = find_quest(next_id)
		if next_spec.has("act"):
			var target_act: int = int(next_spec["act"])
			if target_act > GameState.current_act:
				GameState.current_act = target_act
				act_changed.emit(target_act)
		GameState.start_quest(next_id)
	GameState.save_requested.emit()
