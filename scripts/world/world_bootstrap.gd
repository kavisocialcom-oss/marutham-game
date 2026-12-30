class_name WorldBootstrap
extends Node

const SYSTEMS_SAVE_PATH: String = "user://save_systems.json"

@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var player: KathirController
@export var dialogue_runner: DialogueRunner
@export var hotbar: HotbarUI
@export var hud: HudSync
@export var livestock: LivestockManager
@export var cooking: CookingStation
@export var santhai: SanthaiMarket
@export var kollan: KollanUpgradeShop
@export var ending_screen: EndingScreenUI
@export var fast_travel_points: Dictionary = {} # zone_id -> Node3D
@export var kanmoi_water_mesh: MeshInstance3D

var _alerted_enemies: Dictionary = {}

func _ready() -> void:
	if fast_travel_points.is_empty():
		var ft_root := get_node_or_null("FastTravelPoints")
		if ft_root != null:
			for c in ft_root.get_children():
				if c is Node3D:
					fast_travel_points[c.name] = c
	if hotbar != null:
		hotbar.crop_catalog = DataLoader.crops_by_id
		if hotbar.player == null:
			hotbar.player = player
		if hotbar.cooking_station == null:
			hotbar.cooking_station = cooking
	if hud != null:
		var radar := hud.get_node_or_null("MiniMapRoot/RadarOverlay") as MinimapRadar
		if radar != null and radar.player_body == null:
			radar.player_body = player
		if radar != null and radar.quest_target == null:
			radar.quest_target = get_node_or_null("NPCs/Vellaiyan") as Node3D
	if player != null and player.interaction_sensor != null and hud != null:
		player.interaction_sensor.prompt_changed.connect(hud.set_interact_prompt)
	TimeManager.register_environment(sun_light, world_env)
	TimeManager.day_advanced.connect(_on_day_advanced)
	TimeManager.late_sleep_penalty.connect(_on_late_sleep_penalty)
	GameState.save_requested.connect(save_all)
	QuestManager.ending_triggered.connect(_on_ending_triggered)
	QuestManager.act_changed.connect(_update_kanmoi_water_level)
	if dialogue_runner != null:
		dialogue_runner.dialogue_started.connect(func(_s: String) -> void: AudioManager.set_dialogue_duck(true))
		dialogue_runner.dialogue_ended.connect(func(_s: String) -> void: AudioManager.set_dialogue_duck(false))
	if player != null and player.combat != null:
		player.combat.parry_succeeded.connect(_on_parry_hitstop)
		player.combat.chuzhal_veechu_triggered.connect(_on_chuzhal_sfx)
	for enemy in get_tree().get_nodes_in_group("stealth_enemies"):
		if enemy is EnemyRowdyAI:
			(enemy as EnemyRowdyAI).alert_level_changed.connect(_on_enemy_alert_changed)
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if node is CropPlot:
			(node as CropPlot).crop_harvested.connect(_on_crop_harvested)
	if GameState.has_save():
		GameState.load_checkpoint(player)
		GameState.restore_crop_plots(DataLoader.crops_by_id)
		_load_extra_systems()
	elif GameState.active_quest_id.is_empty():
		GameState.start_quest("pazhaya_vaasal")
	_update_kanmoi_water_level(GameState.current_act)

func fast_travel_to(zone_id: String) -> void:
	if player != null and fast_travel_points.has(zone_id):
		var marker := fast_travel_points[zone_id] as Node3D
		if marker != null:
			player.global_position = marker.global_position
			GameState.emit_toast("Traveled to " + zone_id.replace("_", " ").capitalize())

func save_all() -> void:
	GameState.save_checkpoint(player)
	var extra: Dictionary = {
		"progression": ProgressionManager.get_save_data(),
		"livestock": livestock.get_save_data() if livestock != null else {},
		"cooking": cooking.get_save_data() if cooking != null else {},
		"santhai": santhai.get_save_data() if santhai != null else {},
		"kollan": kollan.get_save_data() if kollan != null else {}
	}
	var f := FileAccess.open(SYSTEMS_SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(extra, "\t"))
		f.close()

func _load_extra_systems() -> void:
	if not FileAccess.file_exists(SYSTEMS_SAVE_PATH):
		return
	var f := FileAccess.open(SYSTEMS_SAVE_PATH, FileAccess.READ)
	var raw: String = f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return
	var extra: Dictionary = parser.data
	if extra.has("progression"): ProgressionManager.load_save_data(extra["progression"])
	if livestock != null and extra.has("livestock"): livestock.load_save_data(extra["livestock"])
	if cooking != null and extra.has("cooking"): cooking.load_save_data(extra["cooking"])
	if santhai != null and extra.has("santhai"): santhai.load_save_data(extra["santhai"])
	if kollan != null and extra.has("kollan"): kollan.load_save_data(extra["kollan"], player.combat if player != null else null)

func _on_enemy_alert_changed(enemy: Node3D, level: int) -> void:
	AudioManager.on_guard_alert_changed(level)
	if level == EnemyRowdyAI.AlertLevel.ALERT:
		_alerted_enemies[enemy.get_instance_id()] = true
	else:
		_alerted_enemies.erase(enemy.get_instance_id())
	if player != null and player.combat != null:
		player.combat.in_combat = not _alerted_enemies.is_empty()

func _on_day_advanced(_new_day: int, rained_yesterday: bool) -> void:
	var drip_auto_water: bool = (ProgressionManager.irrigation_tier >= 3)
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if node is CropPlot:
			var cp := node as CropPlot
			cp.advance_day(rained_yesterday or drip_auto_water, cp.damaged_by_boar)
	if livestock != null:
		livestock.advance_day()
	save_all()

func _on_crop_harvested(crop_id: String, quality_stars: int, _sell_value: int) -> void:
	ProgressionManager.add_item(crop_id, 1)
	ProgressionManager.add_skill_xp("vivasayam", 14 + quality_stars * 4)
	GameState.emit_toast("Harvested %s (%d★)!" % [DataLoader.get_crop_name(crop_id), quality_stars])

func _on_late_sleep_penalty(stamina_ratio: float) -> void:
	if player != null and player.combat != null:
		player.combat.stamina = player.combat.max_stamina * stamina_ratio
		player.combat.stamina_changed.emit(player.combat.stamina, player.combat.max_stamina)
		GameState.emit_toast("Late sleep! Stamina %d%%" % roundi(stamina_ratio * 100.0))

func _on_parry_hitstop(_attacker: Node3D) -> void:
	AudioManager.play_parry_clang()
	ProgressionManager.add_skill_xp("saagasam", 15)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(45)
	Engine.time_scale = 0.15
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0

func _on_chuzhal_sfx() -> void:
	AudioManager.play_chuzhal_kombhu()
	ProgressionManager.add_skill_xp("saagasam", 25)

func _update_kanmoi_water_level(act_num: int) -> void:
	if kanmoi_water_mesh == null:
		return
	var mat := kanmoi_water_mesh.get_active_material(0)
	if mat is ShaderMaterial:
		var fill: float = 0.0 if act_num == 1 else (0.18 if act_num == 2 else 0.92)
		(mat as ShaderMaterial).set_shader_parameter("fill_amount", fill)

func _on_ending_triggered(ending_data: Dictionary) -> void:
	if ending_screen != null:
		ending_screen.show_ending(ending_data)
