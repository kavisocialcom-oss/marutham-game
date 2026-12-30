class_name PauseNotebookUI
extends Control

signal fast_travel_requested(zone_id: String)

@export var tab_container: TabContainer
@export var map_summary_label: Label
@export var petti_label: Label
@export var thiran_label: Label
@export var nambikkai_label: Label
@export var diary_label: Label
@export var lang_button: Button
@export var save_button: Button
@export var close_button: Button
@export var fps_button: Button
@export var world_bootstrap: WorldBootstrap

var _target_fps_index: int = 1

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if close_button != null: close_button.pressed.connect(func() -> void: set_open(false))
	if save_button != null: save_button.pressed.connect(_on_manual_save)
	if lang_button != null: lang_button.pressed.connect(_on_cycle_lang)
	if fps_button != null: fps_button.pressed.connect(_on_toggle_fps)
	if tab_container != null: tab_container.tab_changed.connect(func(_idx: int) -> void: refresh_all_tabs())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		set_open(not visible)

func set_open(open_flag: bool) -> void:
	visible = open_flag
	get_tree().paused = open_flag
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open_flag else Input.MOUSE_MODE_CAPTURED
	if open_flag:
		refresh_all_tabs()

func trigger_fast_travel(zone_id: String) -> void:
	set_open(false)
	fast_travel_requested.emit(zone_id)
	if world_bootstrap != null:
		world_bootstrap.fast_travel_to(zone_id)

func refresh_all_tabs() -> void:
	if map_summary_label != null:
		map_summary_label.text = (
			"MARUTHAM — Act %d  |  Day %d (%s)\n" % [GameState.current_act, TimeManager.day, TimeManager.get_weekday_name()]
			+ "Zones: Oor Maiyam • Vivasaya Paguthi • Kanmoi • Aaru & Kaadu • Highway\n"
			+ "Active Land: %d / 5 Acres  |  Vaara Santhai: %s" % [ProgressionManager.active_acres, "OPEN" if TimeManager.is_santhai_open() else "Wed/Sun 7AM-6PM"]
		)
	if petti_label != null:
		var p_lines: PackedStringArray = ["Cash: INR %d\n--- Inventory ---" % GameState.cash_inr]
		for k in ProgressionManager.inventory.keys():
			if int(ProgressionManager.inventory[k]) > 0:
				p_lines.append("%s : %d" % [str(k).replace("_", " ").capitalize(), int(ProgressionManager.inventory[k])])
		petti_label.text = "\n".join(p_lines)
	if thiran_label != null:
		var t_lines: PackedStringArray = ["--- Skills (Lv 1–10) ---"]
		for sid in ["vivasayam", "kattuppaadu", "saagasam", "vanigam"]:
			t_lines.append("%s : Lv %d (%d%%)" % [sid.capitalize(), ProgressionManager.get_skill_level(sid), roundi(ProgressionManager.get_skill_progress_ratio(sid) * 100.0)])
		t_lines.append("\nIrrigation: %s" % str(ProgressionManager.IRRIGATION_LADDER[ProgressionManager.irrigation_tier]["label"]))
		t_lines.append("Vehicle: %s%s" % [str(ProgressionManager.VEHICLE_LADDER[ProgressionManager.vehicle_tier]["label"]), " (+Stealth Muffler)" if ProgressionManager.has_stealth_muffler else ""])
		thiran_label.text = "\n".join(t_lines)
	if nambikkai_label != null:
		var tier: String = "Marutham Kaaval" if GameState.respect >= 81 else ("Nambikkai Kooda" if GameState.respect >= 61 else ("Oor Thozhan" if GameState.respect >= 41 else ("Nalla Paiyan" if GameState.respect >= 21 else "Veliyoor Puthu Aalu")))
		var n_lines: PackedStringArray = ["Oor Respect: %d / 100 (%s)\n--- NPC Bonds ---" % [GameState.respect, tier]]
		for npc in ["vellaiyan", "muthu", "meenakshi", "kollan"]:
			n_lines.append("%s : Lv %d / 5" % [npc.capitalize(), int(GameState.npc_bonds.get(npc, 0))])
		nambikkai_label.text = "\n".join(n_lines)
	if diary_label != null:
		var d_lines: PackedStringArray = ["Active Quest: %s | Completed: %d\n--- Diary ---" % [GameState.active_quest_id if not GameState.active_quest_id.is_empty() else "None", GameState.completed_quests.size()]]
		for entry in ProgressionManager.diary_entries:
			d_lines.append("• " + entry)
		diary_label.text = "\n".join(d_lines)
	if lang_button != null:
		lang_button.text = "Lang: " + ("English" if GameState.language == "en" else ("தமிழ்" if GameState.language == "ta_unicode_slot" else "Tanglish"))

func _on_manual_save() -> void:
	if world_bootstrap != null:
		world_bootstrap.save_all()
		GameState.emit_toast("Game Saved!")
	else:
		GameState.save_checkpoint()

func _on_cycle_lang() -> void:
	var order: Array[String] = ["tanglish", "en", "ta_unicode_slot"]
	GameState.set_language(order[(order.find(GameState.language) + 1) % order.size()])
	refresh_all_tabs()

func _on_toggle_fps() -> void:
	_target_fps_index = 1 - _target_fps_index
	Engine.max_fps = 30 if _target_fps_index == 0 else 60
	if fps_button != null:
		fps_button.text = "FPS Cap: %d" % Engine.max_fps
