extends Node

signal inventory_changed(item_id: String, new_count: int)
signal skill_leveled_up(skill_id: String, new_level: int)
signal land_unlocked(acres_active: int)
signal upgrade_purchased(category: String, new_tier: int, label: String)

const MAX_SKILL_LEVEL: int = 10
const XP_PER_LEVEL_BASE: int = 100

var skill_xp: Dictionary = {
	"vivasayam": 0,
	"kattuppaadu": 0,
	"saagasam": 0,
	"vanigam": 0
}

var irrigation_tier: int = 0
var vehicle_tier: int = 0
var has_stealth_muffler: bool = false
var active_acres: int = 1

const IRRIGATION_LADDER: Array = [
	{"label": "Kinaru Bucket", "cost_inr": 0},
	{"label": "Diesel Motor Pump", "cost_inr": 4500},
	{"label": "Electric Borewell", "cost_inr": 14000},
	{"label": "Automated Drip Irrigation", "cost_inr": 40000}
]

const VEHICLE_LADDER: Array = [
	{"label": "Old Cycle", "cost_inr": 0},
	{"label": "Tuned Cruiser Bike", "cost_inr": 16000},
	{"label": "Marutham Tractor + Trailer", "cost_inr": 65000}
]

const ACRE_CLEAR_COSTS: Dictionary = {
	2: 1500, 3: 4000, 4: 9000, 5: 15000
}

var inventory: Dictionary = {
	"seed_kambu": 4,
	"seed_malli": 2,
	"organic_compost": 2,
	"dish_koozh": 1,
	"river_iron_ore": 0,
	"rare_herb": 0,
	"fresh_fish": 0
}

var diary_entries: Array[String] = [
	"Paattan's brass key clutched from the morning town bus."
]

func add_item(item_id: String, qty: int) -> void:
	if qty <= 0:
		return
	var next_val: int = int(inventory.get(item_id, 0)) + qty
	inventory[item_id] = next_val
	inventory_changed.emit(item_id, next_val)

func remove_item(item_id: String, qty: int) -> bool:
	var have: int = get_item_count(item_id)
	if have < qty:
		return false
	inventory[item_id] = have - qty
	inventory_changed.emit(item_id, int(inventory[item_id]))
	return true

func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

func add_skill_xp(skill_id: String, amount: int) -> void:
	if not skill_xp.has(skill_id) or amount <= 0:
		return
	var old_lv: int = get_skill_level(skill_id)
	skill_xp[skill_id] = int(skill_xp[skill_id]) + amount
	var new_lv: int = get_skill_level(skill_id)
	if new_lv > old_lv:
		skill_leveled_up.emit(skill_id, new_lv)
		GameState.emit_toast("%s Lv %d!" % [skill_id.capitalize(), new_lv])

func get_skill_level(skill_id: String) -> int:
	var xp: int = int(skill_xp.get(skill_id, 0))
	return clampi(1 + int(floor(float(xp) / float(XP_PER_LEVEL_BASE))), 1, MAX_SKILL_LEVEL)

func get_skill_progress_ratio(skill_id: String) -> float:
	if get_skill_level(skill_id) >= MAX_SKILL_LEVEL:
		return 1.0
	return float(int(skill_xp.get(skill_id, 0)) % XP_PER_LEVEL_BASE) / float(XP_PER_LEVEL_BASE)

func upgrade_irrigation() -> bool:
	if irrigation_tier + 1 >= IRRIGATION_LADDER.size():
		return false
	var spec: Dictionary = IRRIGATION_LADDER[irrigation_tier + 1]
	var cost: int = int(spec["cost_inr"])
	if GameState.cash_inr < cost:
		GameState.emit_toast("INR %d thevai (%s)" % [cost, str(spec["label"])])
		return false
	GameState.add_cash(-cost)
	irrigation_tier += 1
	upgrade_purchased.emit("irrigation", irrigation_tier, str(spec["label"]))
	GameState.emit_toast("Installed: %s!" % str(spec["label"]))
	return true

func upgrade_vehicle() -> bool:
	if vehicle_tier + 1 >= VEHICLE_LADDER.size():
		return false
	var spec: Dictionary = VEHICLE_LADDER[vehicle_tier + 1]
	var cost: int = int(spec["cost_inr"])
	if GameState.cash_inr < cost:
		GameState.emit_toast("INR %d thevai (%s)" % [cost, str(spec["label"])])
		return false
	GameState.add_cash(-cost)
	vehicle_tier += 1
	upgrade_purchased.emit("vehicle", vehicle_tier, str(spec["label"]))
	GameState.emit_toast("Unlocked: %s!" % str(spec["label"]))
	return true

func unlock_stealth_muffler(cost_inr: int = 2400) -> bool:
	if has_stealth_muffler or vehicle_tier < 1:
		return false
	if GameState.cash_inr < cost_inr:
		GameState.emit_toast("INR %d thevai (Stealth Muffler)" % cost_inr)
		return false
	GameState.add_cash(-cost_inr)
	has_stealth_muffler = true
	GameState.add_bond("muthu", 1)
	GameState.emit_toast("Muthu fitted Stealth Muffler!")
	return true

func clear_next_acre() -> bool:
	var target: int = active_acres + 1
	if not ACRE_CLEAR_COSTS.has(target):
		return false
	var cost: int = int(ACRE_CLEAR_COSTS[target])
	if GameState.cash_inr < cost:
		GameState.emit_toast("Acre %d clear panna INR %d thevai" % [target, cost])
		return false
	GameState.add_cash(-cost)
	active_acres = target
	land_unlocked.emit(active_acres)
	GameState.emit_toast("Acre %d unlocked!" % active_acres)
	return true

func add_diary_entry(text_line: String) -> void:
	if not diary_entries.has(text_line):
		diary_entries.append(text_line)

func evaluate_ending() -> Dictionary:
	if GameState.has_flag("accepted_singaram_buyout"):
		return {
			"id": "vithapona_mannu",
			"title": "Vithapona Mannu",
			"tier": "secret_bad",
			"summary": "Land sold to corporate buyers; Kathir rides the town bus away as his brass key slips to the floor."
		}
	var has_all_proof: bool = (
		GameState.has_flag("madai_map_found")
		and GameState.has_flag("agreement_papers_stolen")
		and GameState.has_flag("found_sand_yard")
	)
	if GameState.respect >= 81 and has_all_proof:
		return {
			"id": "pon_vilaiyum_marutham",
			"title": "Pon Vilaiyum Marutham",
			"tier": "true_best",
			"summary": "Full emerald revival, Parivattam village honor, renovated school, and Singaram arrested."
		}
	elif GameState.respect >= 45:
		return {
			"id": "pudhu_vidiyal",
			"title": "Pudhu Vidiyal",
			"tier": "good_standard",
			"summary": "Kanmoi fills halfway; families return on the morning bus as investigation continues."
		}
	return {
		"id": "verum_thanni_puthu_kaalam",
		"title": "Verum Thanni, Puthu Kaalam",
		"tier": "bittersweet",
		"summary": "Water saves the soil despite festival damage; village begins humbly rebuilding trust."
	}

func reset_new_game() -> void:
	skill_xp = {"vivasayam": 0, "kattuppaadu": 0, "saagasam": 0, "vanigam": 0}
	irrigation_tier = 0
	vehicle_tier = 0
	has_stealth_muffler = false
	active_acres = 1
	inventory = {
		"seed_kambu": 4, "seed_malli": 2, "organic_compost": 2,
		"dish_koozh": 1, "river_iron_ore": 0, "rare_herb": 0, "fresh_fish": 0
	}
	diary_entries = ["Paattan's brass key clutched from the morning town bus."]

func get_save_data() -> Dictionary:
	return {
		"skill_xp": skill_xp,
		"irrigation_tier": irrigation_tier,
		"vehicle_tier": vehicle_tier,
		"has_stealth_muffler": has_stealth_muffler,
		"active_acres": active_acres,
		"inventory": inventory,
		"diary_entries": diary_entries
	}

func load_save_data(data: Dictionary) -> void:
	skill_xp = data.get("skill_xp", skill_xp)
	irrigation_tier = int(data.get("irrigation_tier", 0))
	vehicle_tier = int(data.get("vehicle_tier", 0))
	has_stealth_muffler = bool(data.get("has_stealth_muffler", false))
	active_acres = int(data.get("active_acres", 1))
	inventory = data.get("inventory", inventory)
	diary_entries.clear()
	for entry in data.get("diary_entries", []):
		diary_entries.append(str(entry))
