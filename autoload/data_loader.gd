extends Node

const CROPS_PATH: String = "res://data/crops.json"
const QUESTS_PATH: String = "res://data/quests_mvp.json"
const ROUTINES_PATH: String = "res://data/npc_routines.json"

var crops_by_id: Dictionary = {}
var quests_data: Dictionary = {}
var npc_routines: Dictionary = {}

func _ready() -> void:
	reload_all()

func reload_all() -> void:
	crops_by_id.clear()
	var crops_doc: Dictionary = load_json_dict(CROPS_PATH)
	for entry in crops_doc.get("crops", []):
		if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
			crops_by_id[str(entry["id"])] = entry
	quests_data = load_json_dict(QUESTS_PATH)
	var routines_doc: Dictionary = load_json_dict(ROUTINES_PATH)
	npc_routines = routines_doc.get("npcs", {})

func load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("DataLoader: Missing file -> " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var raw: String = f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		push_error("DataLoader: Parse error in %s -> %s" % [path, parser.get_error_message()])
		return {}
	return parser.data

func get_crop_name(crop_id: String) -> String:
	var c: Dictionary = crops_by_id.get(crop_id, {})
	if c.is_empty():
		return crop_id.capitalize()
	var names: Dictionary = c.get("name", {})
	var chosen: String = str(names.get(GameState.language, ""))
	if chosen.is_empty() or chosen == "paste_unicode_tamil_here":
		chosen = str(names.get("tanglish", crop_id.capitalize()))
	return chosen
