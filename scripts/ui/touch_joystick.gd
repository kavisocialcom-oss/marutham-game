class_name TouchJoystick
extends Control

@export var base_ring: Control
@export var knob: Control
@export var max_radius: float = 82.0
@export var deadzone: float = 0.14
@export var sprint_threshold: float = 0.85

var move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO

func _ready() -> void:
	if base_ring != null: base_ring.visible = false
	if knob != null: knob.visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and event.position.x <= get_viewport_rect().size.x * 0.5:
			_touch_index = event.index
			_origin = event.position
			_show_ring(true, _origin)
			_update_vector(event.position)
		elif not event.pressed and event.index == _touch_index:
			_reset()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_vector(event.position)

func _update_vector(pos: Vector2) -> void:
	var clamped: Vector2 = (pos - _origin).limit_length(max_radius)
	var norm: Vector2 = clamped / max_radius
	if norm.length() < deadzone:
		move_vector = Vector2.ZERO
		is_sprinting = false
	else:
		move_vector = norm
		is_sprinting = (norm.length() >= sprint_threshold)
	if knob != null:
		knob.global_position = _origin + clamped - (knob.size * 0.5)

func _show_ring(show_flag: bool, pos: Vector2) -> void:
	if base_ring != null:
		base_ring.visible = show_flag
		base_ring.global_position = pos - (base_ring.size * 0.5)
	if knob != null:
		knob.visible = show_flag
		knob.global_position = pos - (knob.size * 0.5)

func _reset() -> void:
	_touch_index = -1
	move_vector = Vector2.ZERO
	is_sprinting = false
	_show_ring(false, Vector2.ZERO)
