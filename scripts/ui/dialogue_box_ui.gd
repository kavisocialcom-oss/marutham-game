class_name DialogueBoxUI
extends Control

@export var runner: DialogueRunner
@export var speaker_label: Label
@export var mood_label: Label
@export var body_text: Label
@export var choices_container: VBoxContainer
@export var lang_button: Button
@export var continue_hint: Label

const LANG_ORDER: Array[String] = ["tanglish", "en", "ta_unicode_slot"]
const LANG_NAMES: Dictionary = {"tanglish": "Tanglish", "en": "English", "ta_unicode_slot": "தமிழ்"}

var _has_choices: bool = false

func _ready() -> void:
	visible = false
	if lang_button != null:
		lang_button.pressed.connect(_cycle_language)
		_refresh_lang_button()
	if runner != null:
		runner.dialogue_started.connect(func(_s: String) -> void: visible = true)
		runner.line_displayed.connect(_on_line)
		runner.choices_displayed.connect(_on_choices)
		runner.dialogue_ended.connect(func(_s: String) -> void: visible = false)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _has_choices or runner == null:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		runner.advance_line()

func _on_line(speaker: String, mood: String, text: String) -> void:
	if speaker_label != null: speaker_label.text = speaker
	if mood_label != null: mood_label.text = "(%s)" % mood.replace("_", " ") if not mood.is_empty() else ""
	if body_text != null: body_text.text = text

func _on_choices(choices: Array) -> void:
	if choices_container == null:
		return
	for child in choices_container.get_children():
		child.queue_free()
	_has_choices = not choices.is_empty()
	if continue_hint != null:
		continue_hint.visible = not _has_choices
	for c in choices:
		var btn := Button.new()
		btn.text = str(c.get("label", "..."))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = int(c.get("index", 0))
		btn.pressed.connect(func() -> void: runner.select_choice(idx))
		choices_container.add_child(btn)

func _cycle_language() -> void:
	var idx: int = LANG_ORDER.find(GameState.language)
	GameState.set_language(LANG_ORDER[(idx + 1) % LANG_ORDER.size()])
	_refresh_lang_button()

func _refresh_lang_button() -> void:
	if lang_button != null:
		lang_button.text = str(LANG_NAMES.get(GameState.language, "Tanglish"))
