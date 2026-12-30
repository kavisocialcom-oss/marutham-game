class_name LivestockManager
extends Node

signal animal_bought(animal_type: String, count: int)
signal daily_output_collected(summary: Dictionary)
signal compost_ready(bags_added: int)

const ANIMAL_SPECS: Dictionary = {
	"naattu_kozhi": {"label": "Naattu Kozhi", "buy_inr": 350, "feed_per_day": 20, "output_qty": 2, "manure_units": 1, "resale_inr": 250},
	"aadu": {"label": "Aadu (Goat)", "buy_inr": 2500, "feed_per_day": 50, "output_qty": 0, "manure_units": 3, "resale_inr": 5000},
	"pasu_maadu": {"label": "Pasu Maadu (Cow)", "buy_inr": 8000, "feed_per_day": 120, "output_qty": 4, "manure_units": 6, "resale_inr": 6500}
}

var herd: Dictionary = {
	"naattu_kozhi": {"count": 0, "fed_today": false, "bond": 0, "unfed_streak": 0},
	"aadu": {"count": 0, "fed_today": false, "bond": 0, "unfed_streak": 0},
	"pasu_maadu": {"count": 0, "fed_today": false, "bond": 0, "unfed_streak": 0}
}

var pending_eggs: int = 0
var pending_milk_liters: int = 0
var raw_saanam_manure: int = 0
var compost_bin_input: int = 0
var compost_days_left: int = 0
const MANURE_PER_COMPOST_BAG: int = 4

func buy_animal(animal_type: String) -> bool:
	if not ANIMAL_SPECS.has(animal_type):
		return false
	var spec: Dictionary = ANIMAL_SPECS[animal_type]
	var price: int = int(spec["buy_inr"])
	if GameState.cash_inr < price:
		GameState.emit_toast("INR %d thevai (%s)" % [price, str(spec["label"])])
		return false
	GameState.add_cash(-price)
	herd[animal_type]["count"] = int(herd[animal_type]["count"]) + 1
	animal_bought.emit(animal_type, int(herd[animal_type]["count"]))
	GameState.emit_toast("Bought %s!" % str(spec["label"]))
	return true

func sell_animal(animal_type: String) -> bool:
	if not ANIMAL_SPECS.has(animal_type) or int(herd[animal_type]["count"]) <= 0:
		return false
	herd[animal_type]["count"] = int(herd[animal_type]["count"]) - 1
	var resale: int = int(ANIMAL_SPECS[animal_type]["resale_inr"])
	GameState.add_cash(resale)
	GameState.emit_toast("Sold for INR %d" % resale)
	return true

func feed_all_animals(grazed_free_discount: bool = false) -> bool:
	var total_cost: int = 0
	for k in herd.keys():
		var count: int = int(herd[k]["count"])
		if count > 0 and not bool(herd[k]["fed_today"]):
			var unit_feed: int = int(ANIMAL_SPECS[k]["feed_per_day"])
			if grazed_free_discount and k == "aadu":
				unit_feed = roundi(float(unit_feed) * 0.5)
			total_cost += unit_feed * count
	if total_cost == 0:
		GameState.emit_toast("Already fed today!")
		return false
	if GameState.cash_inr < total_cost:
		GameState.emit_toast("Feed-kku INR %d thevai" % total_cost)
		return false
	GameState.add_cash(-total_cost)
	for k in herd.keys():
		if int(herd[k]["count"]) > 0 and not bool(herd[k]["fed_today"]):
			herd[k]["fed_today"] = true
			herd[k]["bond"] = mini(5, int(herd[k]["bond"]) + 1)
			herd[k]["unfed_streak"] = 0
	GameState.emit_toast("Animals fed (-INR %d)" % total_cost)
	return true

func load_compost_bin(manure_units: int = 4) -> bool:
	if raw_saanam_manure < manure_units:
		GameState.emit_toast("Saanam %d units thevai" % manure_units)
		return false
	raw_saanam_manure -= manure_units
	compost_bin_input += manure_units
	if compost_days_left <= 0:
		compost_days_left = 1
	GameState.emit_toast("Compost ready tomorrow!")
	return true

func collect_daily_products() -> Dictionary:
	var summary: Dictionary = {"muttai": pending_eggs, "paal_liter": pending_milk_liters, "saanam": raw_saanam_manure}
	if pending_eggs > 0:
		ProgressionManager.add_item("muttai", pending_eggs)
		pending_eggs = 0
	if pending_milk_liters > 0:
		ProgressionManager.add_item("paal_liter", pending_milk_liters)
		pending_milk_liters = 0
	if summary["muttai"] > 0 or summary["paal_liter"] > 0:
		ProgressionManager.add_skill_xp("vivasayam", 12)
		GameState.emit_toast("Collected %d eggs, %dL milk" % [summary["muttai"], summary["paal_liter"]])
	daily_output_collected.emit(summary)
	return summary

func advance_day() -> void:
	var respect_penalty: int = 0
	for k in herd.keys():
		var rec: Dictionary = herd[k]
		var count: int = int(rec["count"])
		if count <= 0:
			continue
		var spec: Dictionary = ANIMAL_SPECS[k]
		if bool(rec["fed_today"]):
			raw_saanam_manure += int(spec["manure_units"]) * count
			if k == "naattu_kozhi":
				pending_eggs += int(spec["output_qty"]) * count
			elif k == "pasu_maadu":
				pending_milk_liters += int(spec["output_qty"]) * count
		else:
			rec["unfed_streak"] = int(rec["unfed_streak"]) + 1
			if int(rec["unfed_streak"]) >= 2:
				respect_penalty += 2
		rec["fed_today"] = false
		herd[k] = rec
	if respect_penalty > 0:
		GameState.add_respect(-mini(6, respect_penalty))
	if compost_bin_input >= MANURE_PER_COMPOST_BAG and compost_days_left > 0:
		compost_days_left -= 1
		if compost_days_left <= 0:
			var bags: int = compost_bin_input / MANURE_PER_COMPOST_BAG
			compost_bin_input = compost_bin_input % MANURE_PER_COMPOST_BAG
			ProgressionManager.add_item("organic_compost", bags)
			compost_ready.emit(bags)
			GameState.emit_toast("+%d Organic Uram ready!" % bags)

func get_save_data() -> Dictionary:
	return {
		"herd": herd, "pending_eggs": pending_eggs, "pending_milk_liters": pending_milk_liters,
		"raw_saanam_manure": raw_saanam_manure, "compost_bin_input": compost_bin_input, "compost_days_left": compost_days_left
	}

func load_save_data(data: Dictionary) -> void:
	herd = data.get("herd", herd)
	pending_eggs = int(data.get("pending_eggs", 0))
	pending_milk_liters = int(data.get("pending_milk_liters", 0))
	raw_saanam_manure = int(data.get("raw_saanam_manure", 0))
	compost_bin_input = int(data.get("compost_bin_input", 0))
	compost_days_left = int(data.get("compost_days_left", 0))
