class_name SanthaiKollanUI
extends Control

@export var santhai_market: SanthaiMarket
@export var kollan_shop: KollanUpgradeShop
@export var player_combat: SilambamCombat
@export var status_label: Label
@export var bargain_slider: HSlider

var _cursor_dir: float = 1.0
var _sliding: bool = false
var _pending_crop_id: String = "kambu"
var _pending_qty: int = 1
var _pending_base_total: int = 0

func _process(delta: float) -> void:
	if _sliding and bargain_slider != null:
		bargain_slider.value += _cursor_dir * 0.95 * delta
		if bargain_slider.value >= 1.0:
			bargain_slider.value = 1.0
			_cursor_dir = -1.0
		elif bargain_slider.value <= 0.0:
			bargain_slider.value = 0.0
			_cursor_dir = 1.0

func open_sell_quote(crop_id: String, qty: int, stars: int = 2) -> void:
	if santhai_market == null or not DataLoader.crops_by_id.has(crop_id):
		return
	_pending_crop_id = crop_id
	_pending_qty = maxi(1, qty)
	var q: Dictionary = santhai_market.get_sell_quote(
		DataLoader.crops_by_id[crop_id], stars, _pending_qty,
		SanthaiMarket.Channel.VAARA_SANTHAI, ProgressionManager.get_skill_level("vanigam")
	)
	_pending_base_total = int(q["total_inr"])
	if status_label != null:
		status_label.text = "%dx %s -> Quote: INR %d" % [_pending_qty, crop_id.capitalize(), _pending_base_total]

func start_bargain_bar() -> void:
	if santhai_market == null or _pending_base_total <= 0:
		return
	var zone: Dictionary = santhai_market.start_bargain(_pending_base_total, ProgressionManager.get_skill_level("vanigam"))
	_sliding = true
	if status_label != null:
		status_label.text = "Stop slider near %d%%!" % roundi(float(zone["center"]) * 100.0)

func lock_bargain_and_sell() -> void:
	if santhai_market == null:
		return
	_sliding = false
	var pos: float = bargain_slider.value if bargain_slider != null else 0.5
	var res: Dictionary = santhai_market.resolve_bargain_cursor(pos)
	santhai_market.confirm_sale(_pending_crop_id, _pending_qty, int(res["final_total_inr"]), SanthaiMarket.Channel.VAARA_SANTHAI)
	if status_label != null:
		status_label.text = "Sold for INR %d!" % int(res["final_total_inr"])

func upgrade_tool(tool_id: String) -> void:
	if kollan_shop != null:
		kollan_shop.purchase_upgrade(tool_id, ProgressionManager.inventory, player_combat)

func close_panel() -> void:
	visible = false
	_sliding = false
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
