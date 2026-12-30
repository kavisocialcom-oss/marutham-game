class_name HotbarUI
extends Control

signal slot_selected(slot_index: int, tool_id: String)

@export var player: KathirController
@export var cooking_station: CookingStation
@export var slot_buttons: Array[Button] = []
@export var fade_idle_sec: float = 4.0

const DEFAULT_SLOTS: Array[Dictionary] = [
	{"tool_id": "manvetti", "label": "1. Manvetti"},
	{"tool_id": "aruvaal", "label": "2. Aruvaal"},
	{"tool_id": "water_can", "label": "3. Water"},
	{"tool_id": "seed_bag", "label": "4. Seed"},
	{"tool_id": "silambam", "label": "5. Silambam"},
	{"tool_id": "dish_koozh", "label": "6. Koozh"}
]

var active_index: int = 0
var seed_cycle_ids: Array[String] = ["kambu", "cholam", "malli", "nilakkadalai", "thakkali", "vaazhai", "nel", "karumbu"]
var current_seed_idx: int = 0
var crop_catalog: Dictionary = {}
var _idle_timer: float = 0.0

func _ready() -> void:
	for i in range(slot_buttons.size()):
		if i < DEFAULT_SLOTS.size() and slot_buttons[i] != null:
			slot_buttons[i].text = str(DEFAULT_SLOTS[i]["label"])
			var idx: int = i
			slot_buttons[i].pressed.connect(func() -> void: select_slot(idx))
	select_slot(0)

func _process(delta: float) -> void:
	_idle_timer += delta
	modulate.a = move_toward(modulate.a, 0.55 if _idle_timer >= fade_idle_sec else 1.0, 2.5 * delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: select_slot(0)
			KEY_2: select_slot(1)
			KEY_3: select_slot(2)
			KEY_4: select_slot(3)
			KEY_5: select_slot(4)
			KEY_6: select_slot(5)
			KEY_Q:
				if player != null and player.combat != null and not player.combat.in_combat and player.combat.veeram < player.combat.max_veeram:
					cycle_seed()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select_slot((active_index + DEFAULT_SLOTS.size() - 1) % DEFAULT_SLOTS.size())
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select_slot((active_index + 1) % DEFAULT_SLOTS.size())

func select_slot(index: int) -> void:
	if index < 0 or index >= DEFAULT_SLOTS.size():
		return
	active_index = index
	_idle_timer = 0.0
	var tool_id: String = str(DEFAULT_SLOTS[index]["tool_id"])
	if tool_id == "dish_koozh" and cooking_station != null and ProgressionManager.get_item_count("dish_koozh") > 0:
		cooking_station.eat_dish("koozh")
	if player != null:
		player.set_active_tool(tool_id, crop_catalog.get(seed_cycle_ids[current_seed_idx], {}) if tool_id == "seed_bag" else {})
	for i in range(slot_buttons.size()):
		if slot_buttons[i] != null:
			slot_buttons[i].modulate = Color("#FFD166") if i == active_index else Color("#F5EFE0")
	slot_selected.emit(active_index, tool_id)

func cycle_seed() -> void:
	current_seed_idx = (current_seed_idx + 1) % seed_cycle_ids.size()
	var sid: String = seed_cycle_ids[current_seed_idx]
	if slot_buttons.size() > 3 and slot_buttons[3] != null:
		slot_buttons[3].text = "4. %s" % sid.capitalize()
	if active_index == 3 and player != null:
		player.set_active_tool("seed_bag", crop_catalog.get(sid, {}))
	GameState.emit_toast("Seed: %s" % sid.capitalize())
