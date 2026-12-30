class_name EndingScreenUI
extends Control

@export var title_label: Label
@export var summary_label: Label
@export var free_roam_button: Button
@export var menu_button: Button
@export var main_menu_scene: String = "res://scenes/main_menu.tscn"

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if free_roam_button != null:
		free_roam_button.pressed.connect(_continue_free_roam)
	if menu_button != null:
		menu_button.pressed.connect(_return_to_menu)

func show_ending(ending_data: Dictionary) -> void:
	visible = true
	get_tree().paused = true
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if title_label != null:
		title_label.text = str(ending_data.get("title", "Marutham"))
	if summary_label != null:
		summary_label.text = "%s\n\nFinal Respect: %d / 100 | Cash: INR %d" % [
			str(ending_data.get("summary", "")),
			GameState.respect,
			GameState.cash_inr
		]
	AudioManager.set_music_mood(AudioManager.MusicMood.CLIMAX_NADHASWARAM, 1.0)

func _continue_free_roam() -> void:
	visible = false
	get_tree().paused = false
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.emit_toast("Marutham-la Thodaruvom (Free Roam)")

func _return_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_scene)
