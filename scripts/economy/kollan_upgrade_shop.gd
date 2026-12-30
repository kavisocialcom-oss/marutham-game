class_name KollanUpgradeShop
extends Node

signal tool_upgraded(tool_id: String, new_tier: int, tier_label: String)
signal upgrade_failed(reason: String)

const TOOL_LADDER: Dictionary = {
	"manvetti": [
		{"label": "Pazhaya Manvetti", "cost_inr": 0, "ore": 0, "req_flag": "", "power": 1.0},
		{"label": "Reinforced Iron Manvetti", "cost_inr": 1800, "ore": 0, "req_flag": "", "power": 1.35},
		{"label": "River-Ore Manvetti", "cost_inr": 12000, "ore": 5, "req_flag": "kollan_saval_completed", "power": 1.75}
	],
	"aruvaal": [
		{"label": "Pazhaya Aruvaal", "cost_inr": 0, "ore": 0, "req_flag": "", "power": 1.0},
		{"label": "Reinforced Iron Aruvaal", "cost_inr": 1500, "ore": 0, "req_flag": "", "power": 1.35},
		{"label": "River-Ore Aruvaal", "cost_inr": 10500, "ore": 4, "req_flag": "kollan_saval_completed", "power": 1.75}
	],
	"silambam": [
		{"label": "Bamboo Silambam", "cost_inr": 0, "ore": 0, "req_flag": "", "staff_damage": 18.0},
		{"label": "Oil-Cured Iron-Ring Kambu", "cost_inr": 3200, "ore": 2, "req_flag": "", "staff_damage": 26.0},
		{"label": "River-Ore Legendary Silambam", "cost_inr": 18000, "ore": 8, "req_flag": "kollan_saval_completed", "staff_damage": 38.0}
	]
}

var tool_tiers: Dictionary = {"manvetti": 0, "aruvaal": 0, "silambam": 0}

func get_next_upgrade_info(tool_id: String) -> Dictionary:
	if not TOOL_LADDER.has(tool_id):
		return {}
	var current_tier: int = int(tool_tiers.get(tool_id, 0))
	var ladder: Array = TOOL_LADDER[tool_id]
	if current_tier + 1 >= ladder.size():
		return {"maxed": true, "tool_id": tool_id, "tier": current_tier}
	var spec: Dictionary = ladder[current_tier + 1]
	return {
		"maxed": false, "tool_id": tool_id, "next_tier": current_tier + 1,
		"label": str(spec["label"]), "base_cost_inr": int(spec["cost_inr"]),
		"final_cost_inr": get_discounted_cost(int(spec["cost_inr"])),
		"ore_required": int(spec["ore"]), "req_flag": str(spec["req_flag"])
	}

func get_discounted_cost(base_cost_inr: int) -> int:
	var mult: float = 1.0
	if GameState.respect >= 61: mult *= 0.85
	if int(GameState.npc_bonds.get("kollan", 0)) >= 4: mult *= 0.95
	return maxi(0, roundi(float(base_cost_inr) * mult))

func purchase_upgrade(tool_id: String, materials_inventory: Dictionary, player_combat: SilambamCombat = null) -> bool:
	var info: Dictionary = get_next_upgrade_info(tool_id)
	if info.is_empty():
		upgrade_failed.emit("Tool theriyala")
		return false
	if bool(info.get("maxed", false)):
		upgrade_failed.emit("Already max tier!")
		return false
	var req_flag: String = str(info["req_flag"])
	if not req_flag.is_empty() and not GameState.has_flag(req_flag):
		upgrade_failed.emit("First 'Kollan-oda Saval' mudikkanum")
		return false
	var cost: int = int(info["final_cost_inr"])
	if GameState.cash_inr < cost:
		upgrade_failed.emit("INR %d thevai" % cost)
		return false
	var ore_need: int = int(info["ore_required"])
	var ore_have: int = int(materials_inventory.get("river_iron_ore", 0))
	if ore_have < ore_need:
		upgrade_failed.emit("River Iron Ore %d thevai" % ore_need)
		return false
	GameState.add_cash(-cost)
	materials_inventory["river_iron_ore"] = ore_have - ore_need
	var new_tier: int = int(info["next_tier"])
	tool_tiers[tool_id] = new_tier
	if tool_id == "silambam" and player_combat != null:
		player_combat.base_staff_damage = float(TOOL_LADDER["silambam"][new_tier]["staff_damage"])
	GameState.add_bond("kollan", 1)
	tool_upgraded.emit(tool_id, new_tier, str(info["label"]))
	GameState.emit_toast("Upgraded: %s!" % str(info["label"]))
	return true

func get_save_data() -> Dictionary:
	return {"tool_tiers": tool_tiers}

func load_save_data(data: Dictionary, player_combat: SilambamCombat = null) -> void:
	tool_tiers = data.get("tool_tiers", tool_tiers)
	if player_combat != null:
		var s_tier: int = clampi(int(tool_tiers.get("silambam", 0)), 0, TOOL_LADDER["silambam"].size() - 1)
		player_combat.base_staff_damage = float(TOOL_LADDER["silambam"][s_tier]["staff_damage"])
