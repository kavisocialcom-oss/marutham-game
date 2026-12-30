class_name LiveMissionDirector
extends Node3D

## Turns Marutham's 12 main missions and key side quests into a live, guided,
## interactive experience with 3D quest beacons, NPC '!' markers, distinctive
## NPC appearances, real-time objective distances, and a 3-step dam breach finale.

@export var world_bootstrap: WorldBootstrap
@export var player: KathirController
@export var hud: HudSync
@export var dialogue_runner: DialogueRunner
@export var kanmoi_water_mesh: MeshInstance3D
@export var santhai_market: SanthaiMarket
@export var cooking_station: CookingStation

var _beacon: Node3D = null
var _beacon_diamond: MeshInstance3D = null
var _beacon_pillar: MeshInstance3D = null
var _mission_props: Dictionary = {}
var _npc_markers: Dictionary = {}
var _dam_seals_broken: Dictionary = {}
var _t: float = 0.0
var _last_hud_update: float = 0.0
var _lorry_started: bool = false
var _defeated_rowdies: int = 0
var _boar_defeated: bool = false

const MISSION_INFO: Dictionary = {
	"pazhaya_vaasal": {"label": "1. Pazhaya Vaasal — Greet Muthu at the farm gate", "target_key": "npc_muthu"},
	"tea_kadai_ragasiyam": {"label": "2. Tea Kadai Ragasiyam — Talk to Vellaiyan at Tea Kadai", "target_key": "npc_vellaiyan"},
	"muthal_aruvadai": {"label": "3. Muthal Aruvadai — Harvest a crop & visit Vaara Santhai", "target_key": "santhai_stall"},
	"pettiyin_ragasiyam": {"label": "4. Pettiyin Ragasiyam — Open Paattan's Iron Chest (Porch)", "target_key": "irumbu_petti"},
	"rathiri_kaaval": {"label": "5. Rathiri Kaaval — Check the farm pump / scare wild boar", "target_key": "farm_pump"},
	"manal_thirudargal": {"label": "6. Manal Thirudargal — Track the Sand Lorry East Road", "target_key": "lorry_start"},
	"zamindar_bungalow_marmam": {"label": "7. Zamindar Marmam — Inspect Kalvettu Stone (East Forest)", "target_key": "kalvettu_stone"},
	"neruppu_vaithavan": {"label": "8. Neruppu Vaithavan — Stop Singaram's Guard near dam road", "target_key": "rowdy_guard"},
	"madai_thirappu": {"label": "9. Madai Thirappu — Seize Corporate Papers at Check-Dam", "target_key": "agreement_papers"},
	"panchayat_theerppu": {"label": "10. Panchayat Theerppu — Expose Singaram at Panchayat", "target_key": "npc_meenakshi"},
	"thiruvizha_kalavaram": {"label": "11. Thiruvizha Kalavaram — Defeat Check-Dam ambush!", "target_key": "npc_singaram"},
	"pachai_marutham": {"label": "12. Pachai Marutham — Break all 3 Check-Dam seals!", "target_key": "dam_seal_center"}
}

func _ready() -> void:
	_style_named_npcs()
	_build_quest_beacon()
	_build_mission_props()
	_seed_starter_demo_crops()
	_connect_world_signals()
	_refresh_quest_target(GameState.active_quest_id)
	# Welcome toast so player immediately knows what to do
	call_deferred("_show_welcome_tip")

func _show_welcome_tip() -> void:
	GameState.emit_toast("Welcome to Marutham! Follow the golden beacon → Muthu")

func _process(delta: float) -> void:
	_t += delta
	# Animate golden quest beacon
	if _beacon != null and _beacon.visible:
		if _beacon_diamond != null:
			_beacon_diamond.rotation.y += delta * 2.2
			_beacon_diamond.position.y = 3.2 + sin(_t * 3.5) * 0.35
		if _beacon_pillar != null and _beacon_pillar.material_override is StandardMaterial3D:
			var a: float = 0.16 + sin(_t * 4.0) * 0.06
			(_beacon_pillar.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.82, 0.32, a)
	# Bob NPC '!' markers
	for key in _npc_markers.keys():
		var m: Label3D = _npc_markers[key]
		if m != null and m.visible:
			m.position.y = 2.55 + sin(_t * 4.5) * 0.12
	# Update live distance objective text every 0.25s
	_last_hud_update += delta
	if _last_hud_update >= 0.25:
		_last_hud_update = 0.0
		_update_live_objective_hud()

func _style_named_npcs() -> void:
	var styles: Dictionary = {
		"Vellaiyan": ["#F5EFE0", "#E69F3D", "Vellaiyan\n(Tea Master)"],
		"Muthu": ["#2C6E91", "#FFD166", "Muthu\n(Mechanic)"],
		"Meenakshi": ["#B8292F", "#F29F05", "Meenakshi\n(Teacher)"],
		"Kollan": ["#4A433E", "#FF6E24", "Kollan\n(Blacksmith)"],
		"Singaram": ["#FFFFFF", "#C89D54", "Singaram\n(Politician)"]
	}
	for n in get_tree().get_nodes_in_group("village_npcs"):
		if not (n is Node3D):
			continue
		var n3 := n as Node3D
		if not styles.has(n3.name):
			continue
		var s: Array = styles[n3.name]
		var body := n3.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if body != null:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(s[0])
			mat.roughness = 0.8
			body.set_surface_override_material(0, mat)
		# Head
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.24
		hm.height = 0.48
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color("#7A4E33")
		hm.material = hmat
		head.mesh = hm
		head.position = Vector3(0, 1.72, 0)
		n3.add_child(head)
		# Shoulder accent / thundu
		var sash := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.56, 0.16, 0.34)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(s[1])
		sm.material = smat
		sash.mesh = sm
		sash.position = Vector3(0, 1.32, 0)
		n3.add_child(sash)
		# Floating Name Label
		var name_lbl := Label3D.new()
		name_lbl.text = s[2]
		name_lbl.position = Vector3(0, 2.25, 0)
		name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_lbl.font_size = 30
		name_lbl.outline_size = 7
		name_lbl.pixel_size = 0.011
		name_lbl.modulate = Color("#F5EFE0")
		name_lbl.outline_modulate = Color("#211B16")
		n3.add_child(name_lbl)
		# Floating '!' Quest Marker
		var q_lbl := Label3D.new()
		q_lbl.text = "!"
		q_lbl.position = Vector3(0, 2.55, 0)
		q_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		q_lbl.font_size = 64
		q_lbl.outline_size = 10
		q_lbl.pixel_size = 0.014
		q_lbl.modulate = Color("#FFD166")
		q_lbl.outline_modulate = Color("#B8292F")
		q_lbl.visible = false
		n3.add_child(q_lbl)
		_npc_markers[n3.name.to_lower()] = q_lbl

func _build_quest_beacon() -> void:
	_beacon = Node3D.new()
	_beacon.name = "ActiveQuestBeacon"
	add_child(_beacon)
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(1.0, 0.82, 0.32, 0.2)
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beacon_pillar = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.95
	cm.height = 14.0
	_beacon_pillar.mesh = cm
	_beacon_pillar.material_override = p_mat
	_beacon_pillar.position = Vector3(0, 7.0, 0)
	_beacon.add_child(_beacon_pillar)
	var d_mat := StandardMaterial3D.new()
	d_mat.albedo_color = Color("#FFD166")
	d_mat.emission_enabled = true
	d_mat.emission = Color("#FFD166")
	d_mat.emission_energy_multiplier = 3.5
	_beacon_diamond = MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.7, 0.7, 0.7)
	dm.material = d_mat
	_beacon_diamond.mesh = dm
	_beacon_diamond.rotation_degrees = Vector3(45, 0, 45)
	_beacon_diamond.position = Vector3(0, 3.2, 0)
	_beacon.add_child(_beacon_diamond)

func _create_prop(id: String, pos: Vector3, label: String, color_hex: String, mesh_size: Vector3, req_quest: String = "", hide_after: bool = false, glow_hex: String = "#FFD166") -> QuestInteractable:
	var prop := QuestInteractable.new()
	prop.name = id
	prop.position = pos
	prop.action_id = id
	prop.prompt_label = label
	prop.required_quest_id = req_quest
	prop.hide_after_use = hide_after
	prop.collision_layer = 1
	prop.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := SphereShape3D.new()
	bs.radius = 1.35
	cs.shape = bs
	cs.position = Vector3(0, 0.7, 0)
	prop.add_child(cs)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = mesh_size
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(color_hex)
	bmat.roughness = 0.65
	bmat.metallic = 0.25
	bm.material = bmat
	base.mesh = bm
	base.position = Vector3(0, mesh_size.y * 0.5, 0)
	prop.add_child(base)
	var g := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.32, 0.32, 0.32)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(glow_hex)
	gmat.emission_enabled = true
	gmat.emission = Color(glow_hex)
	gmat.emission_energy_multiplier = 3.8
	gm.material = gmat
	g.mesh = gm
	g.position = Vector3(0, 1.3, 0)
	g.rotation_degrees = Vector3(45, 0, 45)
	prop.add_child(g)
	prop.glow_mesh = g
	prop.triggered.connect(_on_prop_triggered)
	add_child(prop)
	_mission_props[id] = prop
	return prop

func _build_mission_props() -> void:
	# Porch Irumbu Petti (Iron Chest)
	_create_prop("irumbu_petti", Vector3(2.8, 0.32, 18.0), "Open Irumbu Petti (Brass Key)", "#3C4045", Vector3(1.1, 0.72, 0.75), "pettiyin_ragasiyam", false, "#FFD166")
	# Paattan Kitchen Stove (Side quest: Paatti's secret recipe)
	_create_prop("kitchen_stove", Vector3(-2.6, 0.32, 18.0), "Cook Paatti Samayal (Kambu Koozh)", "#AE5B37", Vector3(1.0, 0.65, 0.8), "", false, "#FF9F43")
	# Farm Motor Pump Check
	_create_prop("farm_pump", Vector3(10.0, 0.0, 18.0), "Inspect Farm Motor Pump", "#2A6D74", Vector3(0.95, 0.9, 0.95), "rathiri_kaaval", false, "#63E665")
	# East Road Sand Lorry Tail Trigger
	_create_prop("lorry_start", Vector3(18.0, 0.0, -2.0), "Start Night Sand Lorry Watch", "#F2EFE4", Vector3(0.9, 1.1, 0.9), "manal_thirudargal", false, "#FF9F43")
	# Kalvettu Ancient Stone (East Ayyanar Kaadu)
	_create_prop("kalvettu_stone", Vector3(21.2, 0.0, -16.5), "Decode Kalvettu Stone Inscription", "#8C7A65", Vector3(0.8, 1.65, 0.45), "zamindar_bungalow_marmam", false, "#3AD97E")
	# Agreement Papers (North Check-Dam)
	_create_prop("agreement_papers", Vector3(-5.0, 0.0, -31.5), "Seize Corporate Agreement Papers", "#F5EFE0", Vector3(0.8, 0.45, 0.8), "madai_thirappu", true, "#FFD166")
	# Oor School Help Box (Side quest: Meenakshi-yin Pallikoodam)
	_create_prop("school_donate", Vector3(12.2, 0.0, -1.2), "Donate to Oor School (+15 Nambikkai)", "#F29F05", Vector3(0.8, 0.9, 0.65), "", true, "#63E665")
	# Kollan Challenge Anvil (Side quest: Kollan-oda Saval)
	_create_prop("kollan_saval_prop", Vector3(-13.2, 0.0, -5.8), "Kollan-oda Saval (Forge Trial)", "#3C4045", Vector3(0.85, 0.75, 0.6), "", true, "#FF6E24")
	# 3-Step Check-Dam Breach Seals (Mission 12: Pachai Marutham!)
	_create_prop("dam_seal_west", Vector3(-10.0, 0.0, -32.0), "Break West Chain Bolt (1/3)", "#B8292F", Vector3(1.1, 1.35, 1.1), "pachai_marutham", true, "#FF6B6B")
	_create_prop("dam_seal_center", Vector3(0.0, 0.0, -31.5), "Break Center Concrete Seal (2/3)", "#B8292F", Vector3(1.3, 1.5, 1.1), "pachai_marutham", true, "#FFD166")
	_create_prop("dam_seal_east", Vector3(10.0, 0.0, -32.0), "Turn Dual Stone Winch (3/3)", "#B8292F", Vector3(1.1, 1.35, 1.1), "pachai_marutham", true, "#3AD97E")

func _seed_starter_demo_crops() -> void:
	# Give the new farm a lively lived-in look: 2 plots ready to harvest, 2 growing, 2 ploughed!
	if GameState.has_save():
		return
	var kambu: Dictionary = DataLoader.crops_by_id.get("kambu", {})
	var malli: Dictionary = DataLoader.crops_by_id.get("malli", {})
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if not (node is CropPlot):
			continue
		var cp := node as CropPlot
		match cp.plot_id:
			"plot_01":
				cp.crop_id = "kambu"
				cp.crop_data = kambu
				cp.days_grown = 2
				cp.watered_today = true
				cp.state = CropPlot.State.READY
				cp._refresh_visuals()
			"plot_02":
				cp.crop_id = "malli"
				cp.crop_data = malli
				cp.days_grown = 3
				cp.watered_today = true
				cp.compost_applied = true
				cp.state = CropPlot.State.READY
				cp._refresh_visuals()
			"plot_05", "plot_06":
				cp.crop_id = "kambu"
				cp.crop_data = kambu
				cp.days_grown = 1
				cp.watered_today = true
				cp.state = CropPlot.State.GROWING
				cp._refresh_visuals()
			"plot_03", "plot_04":
				cp.state = CropPlot.State.PLOUGHED
				cp._refresh_visuals()

func _connect_world_signals() -> void:
	GameState.quest_updated.connect(_refresh_quest_target)
	QuestManager.act_changed.connect(_on_act_changed)
	if dialogue_runner != null:
		dialogue_runner.dialogue_ended.connect(_on_dialogue_ended)
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if node is CropPlot:
			(node as CropPlot).crop_harvested.connect(_on_crop_harvested)
	for enemy in get_tree().get_nodes_in_group("stealth_enemies"):
		if enemy is EnemyRowdyAI:
			(enemy as EnemyRowdyAI).defeated.connect(_on_enemy_defeated)
	var boar := get_parent().get_node_or_null("Threats/KaattuPanni")
	if boar is KaattuPanniAI:
		(boar as KaattuPanniAI).boar_scared_away.connect(_on_boar_cleared)
	if santhai_market != null:
		santhai_market.sale_completed.connect(_on_market_sale)

func _on_dialogue_ended(scene_id: String) -> void:
	var q: String = GameState.active_quest_id
	if q == "pazhaya_vaasal" and (GameState.has_flag("met_muthu") or GameState.has_flag("met_vellaiyan")):
		QuestManager.complete_quest_by_id("pazhaya_vaasal")
		GameState.emit_toast("Mission 1 Done! Now visit Vellaiyan at Tea Kadai")
	elif q == "tea_kadai_ragasiyam" and GameState.has_flag("met_vellaiyan"):
		QuestManager.complete_quest_by_id("tea_kadai_ragasiyam")
		ProgressionManager.add_item("seed_kambu", 2)
		GameState.emit_toast("Tea boost! Harvest Crop Plot & sell at Vaara Santhai")
	elif q == "thiruvizha_kalavaram" and scene_id == "key_branch_scenes":
		QuestManager.complete_quest_by_id("thiruvizha_kalavaram")
		GameState.emit_toast("Break all 3 Check-Dam seals to release the water!")

func _on_crop_harvested(_crop_id: String, _stars: int, _val: int) -> void:
	if GameState.active_quest_id == "muthal_aruvadai":
		GameState.add_respect(4)
		QuestManager.complete_quest_by_id("muthal_aruvadai")
		GameState.emit_toast("First Harvest Complete! Open Paattan's Iron Chest")

func _on_market_sale(_crop_id: String, _qty: int, _inr: int, _ch: int) -> void:
	if GameState.active_quest_id == "muthal_aruvadai":
		QuestManager.complete_quest_by_id("muthal_aruvadai")

func _on_boar_cleared(_boar: Node3D) -> void:
	_boar_defeated = true
	if GameState.active_quest_id == "rathiri_kaaval":
		QuestManager.complete_quest_by_id("rathiri_kaaval")
		GameState.emit_toast("Wild boar chased away! Track Sand Lorry East")

func _on_enemy_defeated(_enemy: Node3D) -> void:
	_defeated_rowdies += 1
	GameState.add_respect(4)
	if GameState.active_quest_id == "neruppu_vaithavan":
		QuestManager.complete_quest_by_id("neruppu_vaithavan")
		GameState.emit_toast("Guards beaten! Seize papers at Check-Dam")
	elif GameState.active_quest_id == "thiruvizha_kalavaram" and _defeated_rowdies >= 2:
		QuestManager.complete_quest_by_id("thiruvizha_kalavaram")
		GameState.emit_toast("Ambush cleared! Break all 3 Check-Dam seals!")

func _on_prop_triggered(action_id: String, _actor: Node3D) -> void:
	match action_id:
		"irumbu_petti":
			if GameState.active_quest_id == "pettiyin_ragasiyam":
				ProgressionManager.add_diary_entry("Found Paattan's ancient Madai underground map!")
				GameState.add_cash(1200)
				QuestManager.complete_quest_by_id("pettiyin_ragasiyam")
				GameState.emit_toast("ACT 2: Madai Map Found! +INR 1200")
			else:
				GameState.emit_toast("Paattan's Iron Chest — contains ancestral brass key lore.")
		"kitchen_stove":
			if not GameState.has_flag("paatti_recipe_unlocked"):
				QuestManager.complete_quest_by_id("paatti_samayal")
				ProgressionManager.add_item("dish_koozh", 2)
				GameState.emit_toast("Unlocked Paatti's Recipe! +2 Kambu Koozh")
			elif cooking_station != null:
				if cooking_station.cook_and_store("koozh"):
					cooking_station.eat_dish("koozh")
				elif ProgressionManager.get_item_count("dish_koozh") > 0:
					cooking_station.eat_dish("koozh")
		"farm_pump":
			if GameState.active_quest_id == "rathiri_kaaval":
				GameState.add_respect(5)
				QuestManager.complete_quest_by_id("rathiri_kaaval")
				GameState.emit_toast("Motor pump repaired! Head East for Sand Lorry")
			else:
				GameState.emit_toast("Paattan's Motor Pump is running smoothly.")
		"lorry_start":
			var mover := get_parent().get_node_or_null("LorryPath/LorryMover") as LorryPathMover
			if mover != null and not _lorry_started:
				_lorry_started = true
				mover.start_driving()
			if GameState.active_quest_id == "manal_thirudargal":
				QuestManager.complete_quest_by_id("manal_thirudargal")
				GameState.emit_toast("Sand Yard Exposed! Decode Kalvettu in East Forest")
			else:
				GameState.emit_toast("Tracking sand smugglers' lorry route...")
		"kalvettu_stone":
			if GameState.active_quest_id == "zamindar_bungalow_marmam":
				ProgressionManager.add_item("river_iron_ore", 2)
				QuestManager.complete_quest_by_id("zamindar_bungalow_marmam")
				GameState.emit_toast("Kalvettu decoded! +2 Iron Ore. Confront Guards North")
			else:
				GameState.emit_toast("Ancient Tamil sluice inscription carved into granite.")
		"agreement_papers":
			if GameState.active_quest_id == "madai_thirappu":
				ProgressionManager.add_diary_entry("Stolen corporate land-deal papers prove Singaram's fraud.")
				QuestManager.complete_quest_by_id("madai_thirappu")
				GameState.emit_toast("ACT 3: Evidence Secured! Speak to Meenakshi at Panchayat")
			else:
				GameState.emit_toast("Corporate land agreement papers.")
		"school_donate":
			QuestManager.complete_quest_by_id("meenakshi_pallikoodam")
			GameState.emit_toast("School books funded! +15 Nambikkai")
		"kollan_saval_prop":
			ProgressionManager.add_item("river_iron_ore", 3)
			QuestManager.complete_quest_by_id("kollan_saval")
			GameState.emit_toast("Kollan Challenge Complete! Legendary gear unlocked")
		"dam_seal_west", "dam_seal_center", "dam_seal_east":
			_dam_seals_broken[action_id] = true
			var count: int = _dam_seals_broken.size()
			AudioManager.play_parry_clang()
			GameState.emit_toast("Check-Dam Seal Broken! (%d / 3)" % count)
			# Gradually raise shimmering blue Kanmoi water!
			_set_kanmoi_fill(0.30 + float(count) * 0.22)
			if count >= 3:
				_set_kanmoi_fill(0.95)
				AudioManager.set_music_mood(AudioManager.MusicMood.CLIMAX_NADHASWARAM, 1.0)
				if GameState.active_quest_id != "pachai_marutham":
					GameState.start_quest("pachai_marutham")
				QuestManager.complete_quest_by_id("pachai_marutham")

func _on_act_changed(new_act: int) -> void:
	_set_kanmoi_fill(0.0 if new_act == 1 else (0.25 if new_act == 2 else 0.72))
	GameState.emit_toast("ACT %d BEGINS!" % new_act)

func _set_kanmoi_fill(fill: float) -> void:
	if kanmoi_water_mesh != null:
		var mat := kanmoi_water_mesh.get_active_material(0)
		if mat is ShaderMaterial:
			(mat as ShaderMaterial).set_shader_parameter("fill_amount", fill)

func _resolve_target_node(key: String) -> Node3D:
	var parent := get_parent()
	match key:
		"npc_muthu": return parent.get_node_or_null("NPCs/Muthu") as Node3D
		"npc_vellaiyan": return parent.get_node_or_null("NPCs/Vellaiyan") as Node3D
		"npc_meenakshi": return parent.get_node_or_null("NPCs/Meenakshi") as Node3D
		"npc_kollan": return parent.get_node_or_null("NPCs/Kollan") as Node3D
		"npc_singaram": return parent.get_node_or_null("NPCs/Singaram") as Node3D
		"santhai_stall": return parent.get_node_or_null("Stations/SanthaiStation") as Node3D
		"rowdy_guard": return parent.get_node_or_null("Threats/EnemyRowdy1") as Node3D
		_:
			if _mission_props.has(key):
				return _mission_props[key] as Node3D
	return null

func _refresh_quest_target(quest_id: String) -> void:
	for k in _npc_markers.keys():
		(_npc_markers[k] as Label3D).visible = false
	var info: Dictionary = MISSION_INFO.get(quest_id, {})
	if info.is_empty():
		if _beacon != null:
			_beacon.visible = false
		return
	var tkey: String = str(info["target_key"])
	var target := _resolve_target_node(tkey)
	if target != null:
		if _beacon != null:
			_beacon.visible = true
			_beacon.global_position = target.global_position
		if hud != null:
			var radar := hud.get_node_or_null("MiniMapRoot/RadarOverlay") as MinimapRadar
			if radar != null:
				radar.quest_target = target
	if tkey.begins_with("npc_"):
		var npc_name := tkey.trim_prefix("npc_")
		if _npc_markers.has(npc_name):
			(_npc_markers[npc_name] as Label3D).visible = true
	_update_live_objective_hud()

func _update_live_objective_hud() -> void:
	if hud == null or hud.objective_label == null:
		return
	var q: String = GameState.active_quest_id
	if q.is_empty() or not MISSION_INFO.has(q):
		return
	var info: Dictionary = MISSION_INFO[q]
	var label_txt: String = str(info["label"])
	var target := _resolve_target_node(str(info["target_key"]))
	if target != null and player != null:
		var dist: int = roundi(Vector2(target.global_position.x - player.global_position.x, target.global_position.z - player.global_position.z).length())
		hud.objective_label.text = "%s\n▶ %dm away" % [label_txt, dist]
		hud.objective_label.visible = true
		if _beacon != null:
			_beacon.global_position = target.global_position
