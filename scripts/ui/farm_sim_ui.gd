class_name FarmSimUI
extends Control

## Full 5-tab 3D Village Farm Hub:
## 1) Seeds & Upgrades  2) Silo & Market  3) Livestock & Barn  4) Kitchen  5) Farm Controls

signal panel_closed()

@export var santhai_market: SanthaiMarket
@export var livestock: LivestockManager
@export var cooking: CookingStation
@export var tractor: TractorController
@export var player_combat: SilambamCombat
@export var tabs: TabContainer
@export var header_stats_label: Label
@export var close_button: Button

const EXTRA_SELL_PRICES: Dictionary = {
	"muttai": 35, "paal_liter": 65, "fresh_fish": 140,
	"rare_herb": 180, "river_iron_ore": 260
}

var _tab_boxes: Dictionary = {}

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if close_button != null:
		close_button.pressed.connect(close_panel)
	_build_tabs()
	GameState.cash_changed.connect(func(_v: int) -> void: if visible: refresh_all())
	ProgressionManager.inventory_changed.connect(func(_k: String, _v: int) -> void: if visible: refresh_all())

func open_panel(tab_index: int = 0) -> void:
	visible = true
	get_tree().paused = true
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if tabs != null and tab_index >= 0 and tab_index < tabs.get_tab_count():
		tabs.current_tab = tab_index
	refresh_all()

func close_panel() -> void:
	visible = false
	get_tree().paused = false
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	panel_closed.emit()

func _build_tabs() -> void:
	if tabs == null:
		return
	for ch in tabs.get_children():
		ch.queue_free()
	var names := ["Seeds", "Market", "Livestock", "Kitchen", "Controls"]
	for nm in names:
		var scroll := ScrollContainer.new()
		scroll.name = nm
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 8)
		scroll.add_child(box)
		tabs.add_child(scroll)
		_tab_boxes[nm] = box

func refresh_all() -> void:
	var ready_cnt: int = 0
	var total_plots: int = 0
	for n in get_tree().get_nodes_in_group("crop_plots"):
		if n is CropPlot:
			total_plots += 1
			if (n as CropPlot).state == CropPlot.State.READY:
				ready_cnt += 1
	if header_stats_label != null:
		header_stats_label.text = "INR %d  |  Day %d (%s)  |  Plots: %d (%d Ready)  |  Acres: %d/5  |  Respect: %d" % [
			GameState.cash_inr, TimeManager.day, TimeManager.get_weekday_name(),
			total_plots, ready_cnt, ProgressionManager.active_acres, GameState.respect
		]
	_fill_seeds_tab()
	_fill_market_tab()
	_fill_livestock_tab()
	_fill_kitchen_tab()
	_fill_controls_tab()

func _clear_box(box: VBoxContainer) -> void:
	for c in box.get_children():
		c.queue_free()

func _add_row(box: VBoxContainer, label_txt: String, buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	row.add_child(lbl)
	for bspec in buttons:
		var btn := Button.new()
		btn.text = str(bspec["text"])
		btn.custom_minimum_size = Vector2(96, 40)
		var cb: Callable = bspec["cb"]
		btn.pressed.connect(cb)
		row.add_child(btn)
	box.add_child(row)

func _add_heading(box: VBoxContainer, title: String) -> void:
	var lbl := Label.new()
	lbl.text = "— " + title + " —"
	lbl.add_theme_color_override("font_color", Color("#FFD166"))
	box.add_child(lbl)

func _fill_seeds_tab() -> void:
	var box: VBoxContainer = _tab_boxes.get("Seeds")
	if box == null: return
	_clear_box(box)
	_add_heading(box, "Crop Seeds (8 Original Crops)")
	for cid in DataLoader.crops_by_id.keys():
		var c: Dictionary = DataLoader.crops_by_id[cid]
		var cost: int = int(c.get("seed_cost_inr", 80))
		var yield_v: int = int(c.get("base_yield_inr", 200))
		var days: int = int(c.get("growth_days", 2))
		var have: int = ProgressionManager.get_item_count("seed_" + cid)
		var name_str: String = DataLoader.get_crop_name(cid)
		var txt := "%s (%dd, yield ~₹%d) | Owned: %d" % [name_str, days, yield_v, have]
		_add_row(box, txt, [
			{"text": "Buy 1 (₹%d)" % cost, "cb": func() -> void: _buy_seed(cid, 1)},
			{"text": "Buy 5", "cb": func() -> void: _buy_seed(cid, 5)}
		])
	_add_heading(box, "Supplies & Farm Upgrades")
	_add_row(box, "Organic Uram Compost (Boosts 3★ quality) | Owned: %d" % ProgressionManager.get_item_count("organic_compost"), [
		{"text": "Buy 2 (₹120)", "cb": func() -> void: _buy_compost(2, 120)}
	])
	var next_acre: int = ProgressionManager.active_acres + 1
	if ProgressionManager.ACRE_CLEAR_COSTS.has(next_acre):
		var acost: int = int(ProgressionManager.ACRE_CLEAR_COSTS[next_acre])
		_add_row(box, "Unlock Acre %d (Expands farm fields!)" % next_acre, [
			{"text": "Unlock ₹%d" % acost, "cb": func() -> void: ProgressionManager.clear_next_acre(); refresh_all()}
		])
	if ProgressionManager.irrigation_tier + 1 < ProgressionManager.IRRIGATION_LADDER.size():
		var ispec: Dictionary = ProgressionManager.IRRIGATION_LADDER[ProgressionManager.irrigation_tier + 1]
		_add_row(box, "Irrigation: %s" % str(ispec["label"]), [
			{"text": "Upgrade ₹%d" % int(ispec["cost_inr"]), "cb": func() -> void: ProgressionManager.upgrade_irrigation(); refresh_all()}
		])
	if ProgressionManager.vehicle_tier + 1 < ProgressionManager.VEHICLE_LADDER.size():
		var vspec: Dictionary = ProgressionManager.VEHICLE_LADDER[ProgressionManager.vehicle_tier + 1]
		_add_row(box, "Vehicle: %s" % str(vspec["label"]), [
			{"text": "Upgrade ₹%d" % int(vspec["cost_inr"]), "cb": func() -> void: ProgressionManager.upgrade_vehicle(); refresh_all()}
		])

func _fill_market_tab() -> void:
	var box: VBoxContainer = _tab_boxes.get("Market")
	if box == null: return
	_clear_box(box)
	var is_open: bool = TimeManager.is_santhai_open()
	var ch_txt: String = "Vaara Santhai OPEN (1.12x+!)" if is_open else "Agro Depot Daily Rate (0.90x)"
	_add_heading(box, "Silo Storage — " + ch_txt)
	var any_items: bool = false
	for cid in DataLoader.crops_by_id.keys():
		var qty: int = ProgressionManager.get_item_count(cid)
		if qty <= 0: continue
		any_items = true
		var mult: float = 1.12 if is_open else 0.90
		var unit_p: int = maxi(1, roundi(float(DataLoader.crops_by_id[cid].get("base_yield_inr", 100)) * mult))
		_add_row(box, "%s  ×%d  (~₹%d each)" % [DataLoader.get_crop_name(cid), qty, unit_p], [
			{"text": "Sell 1", "cb": func() -> void: _sell_crop(cid, 1, unit_p)},
			{"text": "Sell All", "cb": func() -> void: _sell_crop(cid, qty, unit_p * qty)}
		])
	for eid in EXTRA_SELL_PRICES.keys():
		var qty: int = ProgressionManager.get_item_count(eid)
		if qty <= 0: continue
		any_items = true
		var unit_p: int = int(EXTRA_SELL_PRICES[eid])
		_add_row(box, "%s  ×%d  (₹%d each)" % [eid.replace("_", " ").capitalize(), qty, unit_p], [
			{"text": "Sell All", "cb": func() -> void: _sell_extra(eid, qty, unit_p * qty)}
		])
	if not any_items:
		var empty := Label.new()
		empty.text = "Storage silo is empty! Harvest ripe crops from your fields or collect eggs/milk."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(empty)

func _fill_livestock_tab() -> void:
	var box: VBoxContainer = _tab_boxes.get("Livestock")
	if box == null: return
	_clear_box(box)
	if livestock == null:
		return
	_add_heading(box, "Barn & Animals")
	for aid in ["naattu_kozhi", "aadu", "pasu_maadu"]:
		var spec: Dictionary = LivestockManager.ANIMAL_SPECS[aid]
		var rec: Dictionary = livestock.herd[aid]
		var cnt: int = int(rec["count"])
		var fed_s: String = "Fed" if bool(rec["fed_today"]) else "Hungry"
		var txt := "%s | Owned: %d (%s) | Feed: ₹%d/day" % [str(spec["label"]), cnt, fed_s, int(spec["feed_per_day"])]
		_add_row(box, txt, [
			{"text": "Buy ₹%d" % int(spec["buy_inr"]), "cb": func() -> void: livestock.buy_animal(aid); refresh_all()},
			{"text": "Sell", "cb": func() -> void: livestock.sell_animal(aid); refresh_all()}
		])
	_add_heading(box, "Daily Barn Work")
	_add_row(box, "Pending Eggs: %d  |  Milk: %dL  |  Raw Manure: %d" % [livestock.pending_eggs, livestock.pending_milk_liters, livestock.raw_saanam_manure], [
		{"text": "Feed All", "cb": func() -> void: livestock.feed_all_animals(); refresh_all()},
		{"text": "Collect", "cb": func() -> void: livestock.collect_daily_products(); refresh_all()}
	])
	_add_row(box, "Compost Bin (4 Manure → 1 Organic Uram overnight) | In bin: %d" % livestock.compost_bin_input, [
		{"text": "Load 4", "cb": func() -> void: livestock.load_compost_bin(4); refresh_all()}
	])

func _fill_kitchen_tab() -> void:
	var box: VBoxContainer = _tab_boxes.get("Kitchen")
	if box == null: return
	_clear_box(box)
	if cooking == null:
		return
	_add_heading(box, "Village Cooking & Buffs")
	for did in CookingStation.RECIPES.keys():
		var spec: Dictionary = CookingStation.RECIPES[did]
		var owned: int = ProgressionManager.get_item_count("dish_" + did)
		var ing_parts: PackedStringArray = []
		for ik in spec["ingredients"].keys():
			ing_parts.append("%dx %s" % [int(spec["ingredients"][ik]), str(ik).replace("_", " ")])
		var txt := "%s (Need: %s) | Owned: %d" % [str(spec["label"]), ", ".join(ing_parts), owned]
		_add_row(box, txt, [
			{"text": "Cook", "cb": func() -> void: cooking.cook_and_store(did); refresh_all()},
			{"text": "Eat", "cb": func() -> void: cooking.eat_dish(did); refresh_all()}
		])

func _fill_controls_tab() -> void:
	var box: VBoxContainer = _tab_boxes.get("Controls")
	if box == null: return
	_clear_box(box)
	_add_heading(box, "Quick Farm Actions")
	_add_row(box, "Water every planted & ploughed plot at once", [
		{"text": "Water All", "cb": _water_all_plots}
	])
	_add_row(box, "Harvest every ripe crop directly into Silo", [
		{"text": "Harvest All", "cb": _harvest_all_plots}
	])
	_add_row(box, "Sleep to 6:00 AM next day (grows watered crops, spawns eggs/milk & saves!)", [
		{"text": "Next Day", "cb": _advance_next_day}
	])
	_add_row(box, "Jump forward +3 hours in the day", [
		{"text": "Wait +3h", "cb": func() -> void: TimeManager.wait_hours(3.0); refresh_all()}
	])
	_add_row(box, "Cycle weather (Test Rain auto-watering & Fog stealth!)", [
		{"text": "Weather", "cb": _cycle_weather}
	])
	if tractor != null:
		_add_row(box, "Marutham Tractor (Auto-farms plots you drive over!)", [
			{"text": "Drive!" if not tractor.is_driven else "Exit", "cb": func() -> void: close_panel(); tractor.toggle_drive()}
		])

func _buy_seed(cid: String, qty: int) -> void:
	if santhai_market != null:
		santhai_market.buy_seed(cid, qty)
	else:
		var cost: int = int(DataLoader.crops_by_id[cid].get("seed_cost_inr", 80)) * qty
		if GameState.cash_inr >= cost:
			GameState.add_cash(-cost)
			ProgressionManager.add_item("seed_" + cid, qty)
	refresh_all()

func _buy_compost(qty: int, cost: int) -> void:
	if GameState.cash_inr < cost:
		GameState.emit_toast("INR %d needed!" % cost)
		return
	GameState.add_cash(-cost)
	ProgressionManager.add_item("organic_compost", qty)
	GameState.emit_toast("+%d Organic Uram!" % qty)
	refresh_all()

func _sell_crop(cid: String, qty: int, total_inr: int) -> void:
	if ProgressionManager.get_item_count(cid) < qty:
		return
	ProgressionManager.remove_item(cid, qty)
	GameState.add_cash(total_inr)
	ProgressionManager.add_skill_xp("vanigam", 10 + qty * 2)
	GameState.add_respect(1)
	if santhai_market != null:
		santhai_market.sale_completed.emit(cid, qty, total_inr, SanthaiMarket.Channel.VAARA_SANTHAI if TimeManager.is_santhai_open() else SanthaiMarket.Channel.AGRO_DEPOT)
	GameState.emit_toast("Sold %dx %s for INR %d!" % [qty, DataLoader.get_crop_name(cid), total_inr])
	refresh_all()

func _sell_extra(item_id: String, qty: int, total_inr: int) -> void:
	if not ProgressionManager.remove_item(item_id, qty):
		return
	GameState.add_cash(total_inr)
	GameState.emit_toast("Sold %dx %s for INR %d!" % [qty, item_id.capitalize(), total_inr])
	refresh_all()

func _water_all_plots() -> void:
	var n: int = 0
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if node is CropPlot and (node as CropPlot).state in [CropPlot.State.PLOUGHED, CropPlot.State.GROWING] and not (node as CropPlot).watered_today:
			(node as CropPlot).interact("water_can")
			n += 1
	GameState.emit_toast("Watered %d plots!" % n)
	refresh_all()

func _harvest_all_plots() -> void:
	var n: int = 0
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if node is CropPlot and (node as CropPlot).state == CropPlot.State.READY:
			(node as CropPlot).interact("aruvaal")
			n += 1
	GameState.emit_toast("Harvested %d ripe crops!" % n)
	refresh_all()

func _advance_next_day() -> void:
	TimeManager.sleep_to_morning(6.0)
	if player_combat != null:
		player_combat.stamina = player_combat.max_stamina
		player_combat.health = player_combat.max_health
		player_combat.stamina_changed.emit(player_combat.stamina, player_combat.max_stamina)
		player_combat.health_changed.emit(player_combat.health, player_combat.max_health)
	GameState.save_requested.emit()
	GameState.emit_toast("Day %d — Morning! Crops grew overnight" % TimeManager.day)
	refresh_all()

func _cycle_weather() -> void:
	var next_w: int = (int(TimeManager.current_weather) + 1) % 4
	TimeManager.current_weather = next_w as TimeManager.Weather
	if TimeManager.current_weather == TimeManager.Weather.RAIN:
		TimeManager.rained_today = true
		_water_all_plots()
	TimeManager.weather_changed.emit(TimeManager.current_weather, TimeManager.current_season)
	TimeManager._update_sun_and_sky()
	refresh_all()
