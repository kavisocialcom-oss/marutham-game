class_name MainMenuUI
extends Control

@export var continue_button: Button
@export var new_game_button: Button
@export var lang_button: Button
@export var quit_button: Button
@export var world_scene_path: String = "res://scenes/world/marutham_mvp.tscn"

func _ready() -> void:
	if continue_button != null:
		continue_button.visible = GameState.has_save()
		continue_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(world_scene_path))
	if new_game_button != null:
		new_game_button.pressed.connect(_on_new_game)
	if lang_button != null:
		lang_button.pressed.connect(_cycle_lang)
		_refresh_lang()
	if quit_button != null:
		quit_button.pressed.connect(func() -> void: get_tree().quit())

func _on_new_game() -> void:
	GameState.reset_new_game()
	ProgressionManager.reset_new_game()
	TimeManager.load_save_data({"day": 1, "weekday_index": 3, "total_minutes": 360.0, "current_season": 0, "current_weather": 0, "rained_today": false})
	get_tree().change_scene_to_file(world_scene_path)

func _cycle_lang() -> void:
	var order: Array[String] = ["tanglish", "en", "ta_unicode_slot"]
	GameState.set_language(order[(order.find(GameState.language) + 1) % order.size()])
	_refresh_lang()

func _refresh_lang() -> void:
	if lang_button != null:
		lang_button.text = "Language: " + ("English" if GameState.language == "en" else ("தமிழ்" if GameState.language == "ta_unicode_slot" else "Tanglish"))
