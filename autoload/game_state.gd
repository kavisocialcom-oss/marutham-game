extends Node

signal cash_changed(new_amount: int)
signal respect_changed(new_respect: int, delta: int)
signal bond_changed(npc_id: String, new_level: int)
signal quest_updated(quest_id: String)
signal language_changed(lang_code: String)
signal toast_requested(message: String)
signal save_requested()

const SAVE_PATH: String = "user://save_mvp.json"
const TEMP_PATH: String = "user://save_mvp.tmp"
const SAVE_VERSION: int = 1

var cash_inr: int = 500
var respect: int = 10
var current_act: int = 1
var language: String = "tanglish" # "tanglish" | "en" | "ta_unicode_slot"

var active_quest_id: String = ""
var completed_quests: Array[String] = []
var flags: Dictionary = {}
var npc_bonds: Dictionary = {
	"vellaiyan": 0,
	"muthu": 0,
	"meenakshi": 0,
	"kollan": 0
}
var saved_crop_plots: Dictionary = {}
var saved_player_pos: Array[float] = [0.0, 0.0, 0.0]

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_requested.emit()

func add_cash(delta: int) -> void:
	cash_inr = max(0, cash_inr + delta)
	cash_changed.emit(cash_inr)

func add_respect(delta: int) -> void:
	if delta == 0:
		return
	respect = clampi(respect + delta, 0, 100)
	respect_changed.emit(respect, delta)
	var sign_txt: String = "+" if delta > 0 else ""
	toast_requested.emit("%s%d Nambikkai" % [sign_txt, delta])

func add_bond(npc_id: String, delta: int) -> void:
	var key: String = npc_id.to_lower()
	var current: int = int(npc_bonds.get(key, 0))
	npc_bonds[key] = clampi(current + delta, 0, 5)
	bond_changed.emit(key, int(npc_bonds[key]))

func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value

func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))

func start_quest(quest_id: String) -> void:
	if quest_id.is_empty() or completed_quests.has(quest_id):
		return
	active_quest_id = quest_id
	quest_updated.emit(active_quest_id)

func complete_quest(quest_id: String) -> void:
	if not completed_quests.has(quest_id):
		completed_quests.append(quest_id)
	if active_quest_id == quest_id:
		active_quest_id = ""
	quest_updated.emit(active_quest_id)

func set_language(lang_code: String) -> void:
	if lang_code in ["tanglish", "en", "ta_unicode_slot"]:
		language = lang_code
		language_changed.emit(language)

func emit_toast(msg: String) -> void:
	toast_requested.emit(msg)

func capture_crop_plots(plots_group_name: String = "crop_plots") -> void:
	saved_crop_plots.clear()
	for node in get_tree().get_nodes_in_group(plots_group_name):
		if node is CropPlot:
			saved_crop_plots[node.plot_id] = {
				"state": int(node.state),
				"crop_id": node.crop_id,
				"days_grown": node.days_grown,
				"regrowth_count": node.regrowth_count,
				"watered_today": node.watered_today,
				"missed_water_days": node.missed_water_days,
				"compost_applied": node.compost_applied,
				"damaged_by_boar": node.damaged_by_boar
			}

func restore_crop_plots(crop_catalog: Dictionary, plots_group_name: String = "crop_plots") -> void:
	for node in get_tree().get_nodes_in_group(plots_group_name):
		if node is CropPlot and saved_crop_plots.has(node.plot_id):
			var d: Dictionary = saved_crop_plots[node.plot_id]
			node.state = int(d.get("state", 0)) as CropPlot.State
			node.crop_id = str(d.get("crop_id", ""))
			node.crop_data = crop_catalog.get(node.crop_id, {})
			node.days_grown = int(d.get("days_grown", 0))
			node.regrowth_count = int(d.get("regrowth_count", 0))
			node.watered_today = bool(d.get("watered_today", false))
			node.missed_water_days = int(d.get("missed_water_days", 0))
			node.compost_applied = bool(d.get("compost_applied", false))
			node.damaged_by_boar = bool(d.get("damaged_by_boar", false))
			node._refresh_visuals()

func save_checkpoint(player_node: Node3D = null) -> bool:
	if player_node != null:
		var p: Vector3 = player_node.global_position
		saved_player_pos = [p.x, p.y, p.z]
	capture_crop_plots()
	var payload: Dictionary = {
		"save_version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"cash_inr": cash_inr,
		"respect": respect,
		"current_act": current_act,
		"language": language,
		"active_quest_id": active_quest_id,
		"completed_quests": completed_quests,
		"flags": flags,
		"npc_bonds": npc_bonds,
		"saved_player_pos": saved_player_pos,
		"saved_crop_plots": saved_crop_plots,
		"time_data": TimeManager.get_save_data()
	}
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("GameState: Failed to open temp save file.")
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var abs_tmp: String = ProjectSettings.globalize_path(TEMP_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if err != OK:
		push_error("GameState: Save rename failed (%d)." % err)
		return false
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_checkpoint(player_node: Node3D = null) -> bool:
	if not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var raw: String = file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		push_error("GameState: Save JSON parse error -> " + parser.get_error_message())
		return false
	var data: Dictionary = parser.data
	cash_inr = int(data.get("cash_inr", 500))
	respect = int(data.get("respect", 10))
	current_act = int(data.get("current_act", 1))
	language = str(data.get("language", "tanglish"))
	active_quest_id = str(data.get("active_quest_id", ""))
	completed_quests.clear()
	for q in data.get("completed_quests", []):
		completed_quests.append(str(q))
	flags = data.get("flags", {})
	npc_bonds = data.get("npc_bonds", npc_bonds)
	saved_crop_plots = data.get("saved_crop_plots", {})
	var pos_arr: Array = data.get("saved_player_pos", [0.0, 0.0, 0.0])
	if pos_arr.size() == 3:
		saved_player_pos = [float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2])]
		if player_node != null:
			player_node.global_position = Vector3(saved_player_pos[0], saved_player_pos[1], saved_player_pos[2])
	if data.has("time_data") and typeof(data["time_data"]) == TYPE_DICTIONARY:
		TimeManager.load_save_data(data["time_data"])
	cash_changed.emit(cash_inr)
	respect_changed.emit(respect, 0)
	quest_updated.emit(active_quest_id)
	language_changed.emit(language)
	return true

func reset_new_game() -> void:
	cash_inr = 500
	respect = 10
	current_act = 1
	active_quest_id = "pazhaya_vaasal"
	completed_quests.clear()
	flags.clear()
	npc_bonds = {"vellaiyan": 0, "muthu": 0, "meenakshi": 0, "kollan": 0}
	saved_crop_plots.clear()
	saved_player_pos = [0.0, 0.0, 0.0]
	delete_save()
	cash_changed.emit(cash_inr)
	respect_changed.emit(respect, 0)
	quest_updated.emit(active_quest_id)

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var sys_path: String = "user://save_systems.json"
	if FileAccess.file_exists(sys_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sys_path))
