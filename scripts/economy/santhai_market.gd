class_name SanthaiMarket
extends Node

signal quote_ready(crop_id: String, total_inr: int, unit_inr: int, oversupply_mult: float, spike_mult: float)
signal bargain_resolved(success: bool, bonus_mult: float, final_total_inr: int)
signal sale_completed(crop_id: String, quantity: int, earned_inr: int, channel: Channel)

enum Channel { VAARA_SANTHAI, AGRO_DEPOT, OOR_ORDER }

@export var base_santhai_mult: float = 1.12
@export var agro_depot_mult: float = 0.90
@export var oor_order_mult: float = 1.28
@export var base_stall_fee_inr: int = 25
@export var max_santhai_qty_per_crop: int = 12

var crop_sell_streak: Dictionary = {}
var sold_this_market_day: Dictionary = {}
var stall_fee_paid_today: bool = false

var _bargain_active: bool = false
var _bargain_base_total: int = 0
var _sweet_spot_center: float = 0.55
var _sweet_spot_half_width: float = 0.10

func _ready() -> void:
	TimeManager.day_advanced.connect(_on_day_advanced)

func get_sell_quote(crop_data: Dictionary, quality_stars: int, quantity: int, channel: Channel, vanigam_level: int = 1) -> Dictionary:
	var crop_id: String = str(crop_data.get("id", "unknown"))
	var base_yield: float = float(crop_data.get("base_yield_inr", 100))
	var star_mult: float = 1.50 if quality_stars == 3 else (1.25 if quality_stars == 2 else 1.0)
	var channel_mult: float = agro_depot_mult
	var oversupply_mult: float = 1.0
	var spike_mult: float = 1.0
	match channel:
		Channel.VAARA_SANTHAI:
			channel_mult = base_santhai_mult
			oversupply_mult = get_oversupply_multiplier(crop_id)
			if GameState.has_flag("thiruvizha_upcoming"):
				spike_mult = float(crop_data.get("thiruvizha_spike_mult", 1.0))
		Channel.OOR_ORDER:
			channel_mult = oor_order_mult
			if GameState.has_flag("thiruvizha_upcoming"):
				spike_mult = maxf(1.0, float(crop_data.get("thiruvizha_spike_mult", 1.0)))
		Channel.AGRO_DEPOT:
			channel_mult = agro_depot_mult
	var vanigam_mult: float = 1.0 + clampf(float(vanigam_level - 1) * 0.02, 0.0, 0.20)
	var respect_mult: float = 1.05 if GameState.respect >= 61 else (1.02 if GameState.respect >= 41 else 1.0)
	var unit_price: int = maxi(1, roundi(base_yield * star_mult * channel_mult * oversupply_mult * spike_mult * vanigam_mult * respect_mult))
	var total: int = unit_price * maxi(1, quantity)
	quote_ready.emit(crop_id, total, unit_price, oversupply_mult, spike_mult)
	return {"crop_id": crop_id, "unit_inr": unit_price, "total_inr": total, "oversupply_mult": oversupply_mult, "spike_mult": spike_mult}

func get_oversupply_multiplier(crop_id: String) -> float:
	var streak: int = int(crop_sell_streak.get(crop_id, 0))
	if streak >= 4: return 0.75
	if streak == 3: return 0.85
	return 1.0

func get_stall_fee() -> int:
	if GameState.respect >= 61: return roundi(float(base_stall_fee_inr) * 0.85)
	if GameState.respect >= 21: return roundi(float(base_stall_fee_inr) * 0.95)
	return base_stall_fee_inr

func start_bargain(base_total_inr: int, vanigam_level: int = 1) -> Dictionary:
	_bargain_active = true
	_bargain_base_total = maxi(1, base_total_inr)
	_sweet_spot_center = randf_range(0.35, 0.78)
	_sweet_spot_half_width = clampf(0.08 + float(vanigam_level) * 0.011, 0.08, 0.19)
	return {"center": _sweet_spot_center, "half_width": _sweet_spot_half_width}

func resolve_bargain_cursor(cursor_pos_01: float) -> Dictionary:
	if not _bargain_active:
		return {"success": false, "bonus_mult": 1.0, "final_total_inr": _bargain_base_total}
	_bargain_active = false
	var dist: float = absf(clampf(cursor_pos_01, 0.0, 1.0) - _sweet_spot_center)
	var success: bool = (dist <= _sweet_spot_half_width)
	var bonus_mult: float = lerpf(1.05, 1.15, 1.0 - (dist / maxf(_sweet_spot_half_width, 0.01))) if success else 0.97
	var final_total: int = maxi(1, roundi(float(_bargain_base_total) * bonus_mult))
	bargain_resolved.emit(success, bonus_mult, final_total)
	return {"success": success, "bonus_mult": bonus_mult, "final_total_inr": final_total}

func buy_seed(crop_id: String, qty: int = 1) -> bool:
	var spec: Dictionary = DataLoader.crops_by_id.get(crop_id, {})
	if spec.is_empty():
		return false
	var unit_cost: int = int(spec.get("seed_cost_inr", 80))
	var vanigam_lv: int = ProgressionManager.get_skill_level("vanigam")
	if vanigam_lv >= 6:
		unit_cost = roundi(float(unit_cost) * 0.90)
	var total_cost: int = unit_cost * maxi(1, qty)
	if GameState.cash_inr < total_cost:
		GameState.emit_toast("Seeds-kku INR %d thevai" % total_cost)
		return false
	GameState.add_cash(-total_cost)
	ProgressionManager.add_item("seed_" + crop_id, qty)
	GameState.emit_toast("Bought %dx %s seed" % [qty, crop_id.capitalize()])
	return true

func confirm_sale(crop_id: String, quantity: int, final_total_inr: int, channel: Channel, respect_bonus_on_order: int = 3) -> bool:
	if ProgressionManager.get_item_count(crop_id) < quantity:
		GameState.emit_toast("Stock illa (%s)" % crop_id)
		return false
	if channel == Channel.VAARA_SANTHAI:
		if not TimeManager.is_santhai_open():
			GameState.emit_toast("Santhai ippo moodirukku (Wed/Sun)")
			return false
		var prev_qty: int = int(sold_this_market_day.get(crop_id, 0))
		if prev_qty + quantity > max_santhai_qty_per_crop:
			GameState.emit_toast("Stall stock limit mudinjiruchu")
			return false
		if not stall_fee_paid_today:
			var fee: int = get_stall_fee()
			if GameState.cash_inr < fee:
				GameState.emit_toast("Stall fee INR %d thevai" % fee)
				return false
			GameState.add_cash(-fee)
			stall_fee_paid_today = true
		sold_this_market_day[crop_id] = prev_qty + quantity
	ProgressionManager.remove_item(crop_id, quantity)
	GameState.add_cash(final_total_inr)
	ProgressionManager.add_skill_xp("vanigam", 10 + quantity * 2)
	if channel == Channel.OOR_ORDER:
		GameState.add_respect(respect_bonus_on_order)
	elif channel == Channel.VAARA_SANTHAI:
		GameState.emit_toast("+INR %d Santhai!" % final_total_inr)
	sale_completed.emit(crop_id, quantity, final_total_inr, channel)
	return true

func _on_day_advanced(_new_day: int, _rained: bool) -> void:
	if not sold_this_market_day.is_empty():
		var all_ids: Dictionary = {}
		for k in crop_sell_streak.keys(): all_ids[k] = true
		for k in sold_this_market_day.keys(): all_ids[k] = true
		for cid in all_ids.keys():
			if sold_this_market_day.has(cid):
				crop_sell_streak[cid] = int(crop_sell_streak.get(cid, 0)) + 1
			else:
				crop_sell_streak[cid] = maxi(0, int(crop_sell_streak.get(cid, 0)) - 1)
	sold_this_market_day.clear()
	stall_fee_paid_today = false

func get_save_data() -> Dictionary:
	return {"crop_sell_streak": crop_sell_streak}

func load_save_data(data: Dictionary) -> void:
	crop_sell_streak = data.get("crop_sell_streak", {})
