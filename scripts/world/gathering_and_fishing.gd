class_name GatheringSpot
extends StaticBody3D

enum SpotType { FISHING, HERB, RIVER_ORE }

@export var spot_type: SpotType = SpotType.HERB
@export var respawn_days: int = 1
var _available: bool = true
var _days_left: int = 0

func _ready() -> void:
	TimeManager.day_advanced.connect(_on_day)

func get_interact_label() -> String:
	if not _available:
		return "Empty (Wait)"
	match spot_type:
		SpotType.FISHING: return "Meen Pidi (Fish)"
		SpotType.HERB: return "Mooligai Edu"
		SpotType.RIVER_ORE: return "Iron Ore Edu"
	return "Gather"

func interact(_player: Node3D) -> void:
	if not _available:
		GameState.emit_toast("Naalaikku thirumba varum")
		return
	match spot_type:
		SpotType.FISHING:
			var chance: float = 0.78 if TimeManager.current_weather == TimeManager.Weather.RAIN else 0.58
			if randf() <= chance:
				ProgressionManager.add_item("fresh_fish", 1)
				ProgressionManager.add_skill_xp("kattuppaadu", 15)
				GameState.emit_toast("+1 Fresh Meen!")
			else:
				GameState.emit_toast("Meen thappiruchu — try again!")
			return
		SpotType.HERB:
			ProgressionManager.add_item("rare_herb", 1)
			ProgressionManager.add_skill_xp("kattuppaadu", 12)
			GameState.emit_toast("+1 Rare Mooligai!")
		SpotType.RIVER_ORE:
			ProgressionManager.add_item("river_iron_ore", 1)
			ProgressionManager.add_skill_xp("kattuppaadu", 16)
			GameState.emit_toast("+1 River Iron Ore!")
	_available = false
	_days_left = respawn_days

func _on_day(_d: int, _r: bool) -> void:
	if not _available:
		_days_left -= 1
		if _days_left <= 0:
			_available = true
