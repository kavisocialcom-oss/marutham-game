class_name CookingStation
extends Node

signal dish_cooked(dish_id: String, dish_label: String)
signal buff_changed(heat_shield_active: bool, seconds_left: float)

const RECIPES: Dictionary = {
	"koozh": {"label": "Kambu Koozh", "ingredients": {"kambu": 1}, "stamina_restore": 55.0, "health_restore": 10.0, "heat_shield_sec": 180.0, "req_flag": ""},
	"ragi_kali": {"label": "Ragi Kali", "ingredients": {"kambu": 1, "paal_liter": 1}, "stamina_restore": 80.0, "health_restore": 25.0, "heat_shield_sec": 240.0, "req_flag": ""},
	"kari_kuzhambu": {"label": "Naattu Kari Kuzhambu", "ingredients": {"muttai": 2, "thakkali": 1}, "stamina_restore": 100.0, "health_restore": 65.0, "heat_shield_sec": 120.0, "req_flag": ""},
	"paatti_mooligai_saaru": {"label": "Paatti Mooligai Dish", "ingredients": {"rare_herb": 2, "fresh_fish": 1}, "stamina_restore": 160.0, "health_restore": 100.0, "heat_shield_sec": 360.0, "req_flag": "paatti_recipe_unlocked"}
}

@export var player: KathirController
var heat_buff_timer: float = 0.0

func _process(delta: float) -> void:
	if heat_buff_timer > 0.0:
		heat_buff_timer = maxf(0.0, heat_buff_timer - delta)
		if player != null:
			player.has_heat_food_buff = (heat_buff_timer > 0.0)
		if heat_buff_timer <= 0.0:
			buff_changed.emit(false, 0.0)

func can_cook(dish_id: String) -> bool:
	if not RECIPES.has(dish_id):
		return false
	var spec: Dictionary = RECIPES[dish_id]
	var req_flag: String = str(spec["req_flag"])
	if not req_flag.is_empty() and not GameState.has_flag(req_flag):
		return false
	for item_id in spec["ingredients"].keys():
		if ProgressionManager.get_item_count(str(item_id)) < int(spec["ingredients"][item_id]):
			return false
	return true

func cook_and_store(dish_id: String) -> bool:
	if not can_cook(dish_id):
		GameState.emit_toast("Ingredients / recipe missing")
		return false
	var spec: Dictionary = RECIPES[dish_id]
	for item_id in spec["ingredients"].keys():
		ProgressionManager.remove_item(str(item_id), int(spec["ingredients"][item_id]))
	ProgressionManager.add_item("dish_" + dish_id, 1)
	ProgressionManager.add_skill_xp("kattuppaadu", 18)
	dish_cooked.emit(dish_id, str(spec["label"]))
	GameState.emit_toast("Cooked: %s!" % str(spec["label"]))
	return true

func eat_dish(dish_id: String) -> bool:
	var inv_key: String = "dish_" + dish_id
	if ProgressionManager.get_item_count(inv_key) <= 0 or not RECIPES.has(dish_id):
		return false
	ProgressionManager.remove_item(inv_key, 1)
	var spec: Dictionary = RECIPES[dish_id]
	var skill_mult: float = 1.25 if ProgressionManager.get_skill_level("kattuppaadu") >= 6 else 1.0
	if player != null and player.combat != null:
		var c: SilambamCombat = player.combat
		c.stamina = clampf(c.stamina + float(spec["stamina_restore"]) * skill_mult, 0.0, c.max_stamina)
		c.health = clampf(c.health + float(spec["health_restore"]) * skill_mult, 0.0, c.max_health)
		c.stamina_changed.emit(c.stamina, c.max_stamina)
		c.health_changed.emit(c.health, c.max_health)
	heat_buff_timer = maxf(heat_buff_timer, float(spec["heat_shield_sec"]) * skill_mult)
	if player != null:
		player.has_heat_food_buff = true
	buff_changed.emit(true, heat_buff_timer)
	GameState.emit_toast("Ate %s (Heat Shield ON)" % str(spec["label"]))
	return true

func get_save_data() -> Dictionary:
	return {"heat_buff_timer": heat_buff_timer}

func load_save_data(data: Dictionary) -> void:
	heat_buff_timer = float(data.get("heat_buff_timer", 0.0))
	if player != null:
		player.has_heat_food_buff = (heat_buff_timer > 0.0)
