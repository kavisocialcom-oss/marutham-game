extends Button

@export var action_name: String = "interact"

func _ready() -> void:
	button_down.connect(_on_down)
	button_up.connect(_on_up)

func _on_down() -> void:
	if not action_name.is_empty():
		Input.action_press(action_name)

func _on_up() -> void:
	if not action_name.is_empty():
		Input.action_release(action_name)
