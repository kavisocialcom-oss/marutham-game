extends StaticBody3D

@export var station_label: String = "Vaara Santhai / Kollan"
@export var target_panel: Control
@export var default_crop_id: String = "kambu"
@export var is_santhai: bool = true

func get_interact_label() -> String:
	return station_label

func interact(_player: Node3D) -> void:
	if target_panel == null:
		return
	if target_panel is FarmSimUI:
		(target_panel as FarmSimUI).open_panel(0)
		return
	target_panel.visible = true
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_santhai and target_panel is SanthaiKollanUI:
		var qty: int = maxi(1, ProgressionManager.get_item_count(default_crop_id))
		(target_panel as SanthaiKollanUI).open_sell_quote(default_crop_id, qty, 2)
