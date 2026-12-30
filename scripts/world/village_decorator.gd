class_name VillageDecorator
extends Node3D

## Builds the stylized, colorful, populated Tamil village of Marutham around the base landmarks
## using lightweight mobile-friendly primitive meshes and shared materials.

var _mats: Dictionary = {}
var _festival_lights: Array[MeshInstance3D] = []
var _night_bulbs: Array[MeshInstance3D] = []
var _birds: Array[Node3D] = []
var _steam_puffs: Array[MeshInstance3D] = []
var _anim_t: float = 0.0
var _water_river_mat: StandardMaterial3D = null

func _ready() -> void:
	_init_materials()
	_build_roads_and_paths()
	_build_grass_patches()
	_build_paattan_house_details()
	_build_farm_fences_and_motor_room()
	_build_tea_kadai_details()
	_build_vaara_santhai_stalls()
	_build_temple_and_festival_arches()
	_build_kollan_forge_details()
	_build_muthu_mechanic_and_bullet()
	_build_school_and_clinic()
	_build_bus_stand_and_town_bus()
	_build_river_forest_and_ayyanar()
	_build_dam_and_singaram_suv()
	_build_palm_trees_and_foliage()
	_build_streetlamps_row()
	_build_landmark_signs()
	_build_ambient_birds()
	_build_dust_particles()
	TimeManager.phase_changed.connect(_on_phase_changed)
	_on_phase_changed(TimeManager.current_phase, "")

func _process(delta: float) -> void:
	_anim_t += delta
	# Gentle circling birds overhead
	for i in range(_birds.size()):
		var b := _birds[i]
		var ang: float = _anim_t * (0.28 + float(i) * 0.04) + float(i) * 1.15
		var rad: float = 16.0 + float(i % 3) * 7.0
		var center := Vector3(sin(_anim_t * 0.05) * 6.0, 14.5 + float(i % 2) * 2.5 + sin(_anim_t * 1.4 + float(i)) * 0.8, -6.0)
		var next_pos := center + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
		b.look_at(next_pos, Vector3.UP)
		b.global_position = next_pos
		b.rotation.z = sin(_anim_t * 8.0 + float(i) * 2.0) * 0.25
	# Rising tea steam puffs
	for i in range(_steam_puffs.size()):
		var p := _steam_puffs[i]
		var life: float = fmod(_anim_t * 0.55 + float(i) * 0.33, 1.0)
		p.position = Vector3(1.1 + sin(life * 5.0 + float(i)) * 0.14, 1.2 + life * 1.6, 1.6)
		p.scale = Vector3.ONE * (0.12 + life * 0.35)
	# Subtle river shimmer
	if _water_river_mat != null:
		_water_river_mat.uv1_offset.y = fmod(_anim_t * 0.08, 1.0)

func _on_phase_changed(_phase: TimeManager.Phase, _lbl: String) -> void:
	var night: bool = TimeManager.is_night()
	for bulb in _night_bulbs:
		if bulb.material_override is StandardMaterial3D:
			(bulb.material_override as StandardMaterial3D).emission_energy_multiplier = 5.5 if night else 1.2
	for fl in _festival_lights:
		if fl.material_override is StandardMaterial3D:
			(fl.material_override as StandardMaterial3D).emission_energy_multiplier = 4.2 if (night or GameState.current_act >= 2) else 1.0

func _mat(key: String, hex: String, roughness: float = 0.88, metallic: float = 0.0, emit_hex: String = "", emit_power: float = 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = roughness
	m.metallic = metallic
	if not emit_hex.is_empty():
		m.emission_enabled = true
		m.emission = Color(emit_hex)
		m.emission_energy_multiplier = emit_power
	_mats[key] = m
	return m

func _init_materials() -> void:
	_mat("road", "#A96E47", 0.96)
	_mat("stone_path", "#9C907E", 0.92)
	_mat("grass", "#4B7F32", 0.95)
	_mat("grass_lush", "#3A7D2C", 0.92)
	_mat("dry_straw", "#C9B27C", 0.95)
	_mat("wall_cream", "#EFE6D4", 0.90)
	_mat("wall_terracotta", "#B85C3A", 0.90)
	_mat("wall_blue", "#4B7E9D", 0.88)
	_mat("roof_tile", "#8F3A26", 0.85)
	_mat("thatch", "#B89352", 0.96)
	_mat("wood", "#634125", 0.88)
	_mat("wood_dark", "#3E2615", 0.90)
	_mat("bamboo", "#A6894D", 0.86)
	_mat("brass", "#C89D54", 0.32, 0.72)
	_mat("iron", "#3C4045", 0.45, 0.65)
	_mat("white", "#F5F2EA", 0.75)
	_mat("black", "#1F1D1B", 0.60, 0.25)
	_mat("kumkum", "#B8292F", 0.80)
	_mat("marigold", "#F29F05", 0.78)
	_mat("teal", "#2A6D74", 0.80)
	_mat("saffron", "#E37425", 0.80)
	_mat("bus_green", "#2C7346", 0.55, 0.15)
	_mat("leaf_dark", "#2E5E24", 0.92)
	_mat("leaf_mid", "#4E8A35", 0.90)
	_mat("palm_trunk", "#6E553E", 0.95)
	_mat("rock", "#787066", 0.95)
	_mat("pot", "#AE5B37", 0.82)
	_mat("ember", "#FF5A1F", 0.4, 0.0, "#FF6E24", 4.5)
	_mat("lamp_gold", "#FFD166", 0.25, 0.0, "#FFBA42", 2.5)
	_mat("bulb_red", "#FF4E50", 0.3, 0.0, "#FF4E50", 2.2)
	_mat("bulb_green", "#63E665", 0.3, 0.0, "#63E665", 2.2)
	_mat("steam", "#FFFFFF", 0.9)
	_mat("glass", "#82B8D6", 0.18, 0.3)
	_mat("ore", "#8BB8D6", 0.28, 0.82, "#59A8D8", 1.8)
	_mat("herb", "#3AD97E", 0.6, 0.0, "#3AD97E", 1.6)
	_water_river_mat = StandardMaterial3D.new()
	_water_river_mat.albedo_color = Color("#3B7EA1")
	_water_river_mat.roughness = 0.16
	_water_river_mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX

func _box(parent: Node, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _cyl(parent: Node, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = 10
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _sphere(parent: Node, r: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = mat
	mi.mesh = sm
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _sign3d(parent: Node, text_val: String, pos: Vector3, color_hex: String = "#FFD166", px_size: float = 0.014) -> void:
	var lbl := Label3D.new()
	lbl.text = text_val
	lbl.position = pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 42
	lbl.outline_size = 8
	lbl.modulate = Color(color_hex)
	lbl.outline_modulate = Color("#211B16")
	lbl.pixel_size = px_size
	lbl.no_depth_test = false
	parent.add_child(lbl)

func _build_roads_and_paths() -> void:
	var root := Node3D.new()
	root.name = "RoadsAndPaths"
	add_child(root)
	# Main North-South village street (Farm -> Oor Maiyam -> Kanmoi Check-Dam)
	_box(root, Vector3(4.8, 0.04, 62.0), Vector3(-1.5, 0.02, -4.0), _mats["road"])
	# East-West highway / village crossroad (West Bus Stand -> Oor Maiyam -> East River)
	_box(root, Vector3(68.0, 0.04, 4.4), Vector3(0.0, 0.025, -2.0), _mats["road"])
	# Path into Paattan Ottu Veedu porch
	_box(root, Vector3(4.2, 0.05, 10.0), Vector3(0.0, 0.025, 16.5), _mats["stone_path"])
	# Temple plaza cobblestone
	_box(root, Vector3(13.0, 0.05, 12.0), Vector3(15.0, 0.03, -12.0), _mats["stone_path"])
	# Market ground
	_box(root, Vector3(14.0, 0.04, 10.0), Vector3(-9.0, 0.028, -16.0), _mats["dry_straw"])
	# Panchayat mandapam platform under Aalamaram
	_cyl(root, 4.6, 4.9, 0.35, Vector3(1.5, 0.175, -10.5), _mats["stone_path"])
	_box(root, Vector3(6.4, 0.04, 0.6), Vector3(1.5, 0.36, -10.5), _mats["wall_cream"])

func _build_grass_patches() -> void:
	var root := Node3D.new()
	root.name = "MeadowPatches"
	add_child(root)
	var patches: Array = [
		[Vector3(-18, 0.015, 14), Vector3(16, 0.03, 18), "grass"],
		[Vector3(16, 0.015, 14), Vector3(16, 0.03, 16), "grass_lush"],
		[Vector3(24, 0.015, -10), Vector3(22, 0.03, 30), "grass_lush"],
		[Vector3(-22, 0.015, -22), Vector3(22, 0.03, 18), "grass"],
		[Vector3(22, 0.015, -24), Vector3(20, 0.03, 18), "grass_lush"],
		[Vector3(-1, 0.015, 11), Vector3(14, 0.03, 10), "dry_straw"]
	]
	for p in patches:
		_box(root, p[1], p[0], _mats[p[2]])

func _build_paattan_house_details() -> void:
	var root := Node3D.new()
	root.name = "PaattanHouseDetails"
	root.position = Vector3(0, 0, 22)
	add_child(root)
	# Veranda floor & steps
	_box(root, Vector3(9.4, 0.32, 2.6), Vector3(0, 0.16, -4.1), _mats["stone_path"], Vector3.ZERO, true)
	_box(root, Vector3(2.4, 0.18, 0.8), Vector3(0, 0.09, -5.6), _mats["stone_path"])
	# Wooden doorway & veranda pillars
	_box(root, Vector3(1.5, 2.2, 0.15), Vector3(0, 1.35, -3.12), _mats["wood_dark"])
	_box(root, Vector3(1.2, 0.9, 0.12), Vector3(-2.6, 1.7, -3.12), _mats["wood_dark"])
	_box(root, Vector3(1.2, 0.9, 0.12), Vector3(2.6, 1.7, -3.12), _mats["wood_dark"])
	for px in [-3.8, -1.6, 1.6, 3.8]:
		_cyl(root, 0.12, 0.14, 2.8, Vector3(px, 1.7, -4.9), _mats["wood"])
	# Extended porch roof awning
	_box(root, Vector3(9.6, 0.2, 2.8), Vector3(0, 3.15, -4.2), _mats["roof_tile"], Vector3(10, 0, 0))
	# Marigold thoranam banner across doorway
	for i in range(7):
		_sphere(root, 0.11, Vector3(-1.35 + i * 0.45, 2.62, -4.95), _mats["marigold"] if i % 2 == 0 else _mats["leaf_mid"])
	# Terracotta pots on porch
	_cyl(root, 0.22, 0.32, 0.55, Vector3(-2.8, 0.58, -4.4), _mats["pot"])
	_cyl(root, 0.18, 0.26, 0.42, Vector3(2.9, 0.52, -4.4), _mats["pot"])
	# Porch brass lantern
	var bulb := _sphere(root, 0.18, Vector3(0.0, 2.65, -4.75), _mats["lamp_gold"])
	_night_bulbs.append(bulb)
	# Brass kolam circle at front step
	_cyl(root, 0.72, 0.72, 0.02, Vector3(0.0, 0.04, -6.5), _mats["white"])
	_cyl(root, 0.45, 0.45, 0.025, Vector3(0.0, 0.045, -6.5), _mats["kumkum"])

func _build_farm_fences_and_motor_room() -> void:
	var root := Node3D.new()
	root.name = "FarmDetails"
	add_child(root)
	# Wooden perimeter fence around the 12 crop plots (x: -8 to 5, z: 6 to 16)
	for x in [-8.0, -5.5, -3.0, 2.0, 4.8]:
		_cyl(root, 0.09, 0.1, 1.15, Vector3(x, 0.57, 6.1), _mats["wood"])
		if x != -3.0:
			_box(root, Vector3(2.6, 0.1, 0.08), Vector3(x + 1.25, 0.85, 6.1), _mats["bamboo"])
			_box(root, Vector3(2.6, 0.1, 0.08), Vector3(x + 1.25, 0.45, 6.1), _mats["bamboo"])
	for z in [6.5, 9.5, 12.5, 15.5]:
		_cyl(root, 0.09, 0.1, 1.15, Vector3(-8.0, 0.57, z), _mats["wood"])
		_cyl(root, 0.09, 0.1, 1.15, Vector3(5.2, 0.57, z), _mats["wood"])
		if z < 15.0:
			_box(root, Vector3(0.08, 0.1, 3.0), Vector3(-8.0, 0.82, z + 1.5), _mats["bamboo"])
			_box(root, Vector3(0.08, 0.1, 3.0), Vector3(5.2, 0.82, z + 1.5), _mats["bamboo"])
	# Farm gate arch at front opening
	_cyl(root, 0.12, 0.14, 2.6, Vector3(-3.0, 1.3, 6.1), _mats["wood_dark"], Vector3.ZERO)
	_cyl(root, 0.12, 0.14, 2.6, Vector3(0.2, 1.3, 6.1), _mats["wood_dark"], Vector3.ZERO)
	_box(root, Vector3(3.6, 0.25, 0.18), Vector3(-1.4, 2.55, 6.1), _mats["wood"])
	# Motor Room shed near Kinaru Well
	var mr := Node3D.new()
	mr.position = Vector3(11.8, 0, 19.0)
	root.add_child(mr)
	_box(mr, Vector3(3.2, 2.3, 2.8), Vector3(0, 1.15, 0), _mats["wall_blue"], Vector3.ZERO, true)
	_box(mr, Vector3(3.7, 0.22, 3.3), Vector3(0, 2.4, 0), _mats["roof_tile"])
	_box(mr, Vector3(1.1, 1.6, 0.14), Vector3(0, 0.8, -1.42), _mats["wood_dark"])
	# Well wooden pulley frame
	_cyl(root, 0.08, 0.08, 2.4, Vector3(8.8, 1.6, 16.0), _mats["wood"])
	_cyl(root, 0.08, 0.08, 2.4, Vector3(11.2, 1.6, 16.0), _mats["wood"])
	_box(root, Vector3(2.8, 0.14, 0.14), Vector3(10.0, 2.75, 16.0), _mats["wood"])
	# Blue water inside well
	_cyl(root, 1.15, 1.15, 0.1, Vector3(10.0, 0.72, 16.0), _water_river_mat)
	# Haystack near farm
	_cyl(root, 0.35, 1.5, 2.1, Vector3(-10.5, 1.05, 15.5), _mats["dry_straw"])

func _build_tea_kadai_details() -> void:
	var root := Node3D.new()
	root.name = "TeaKadaiDetails"
	root.position = Vector3(-10, 0, -8)
	add_child(root)
	# Thatched awning extending south toward player
	for px in [-2.8, 0.0, 2.8]:
		_cyl(root, 0.09, 0.1, 2.6, Vector3(px, 1.3, 3.6), _mats["bamboo"])
	_box(root, Vector3(6.8, 0.22, 2.4), Vector3(0, 2.75, 3.1), _mats["thatch"], Vector3(-8, 0, 0))
	# Red/cream shop fascia board
	_box(root, Vector3(5.6, 0.6, 0.16), Vector3(0, 3.3, 2.28), _mats["kumkum"])
	# Counter, brass tea boiler, davara tumblers, bench
	_box(root, Vector3(3.4, 0.95, 0.9), Vector3(0, 0.48, 2.2), _mats["wood"], Vector3.ZERO, true)
	_cyl(root, 0.26, 0.3, 0.65, Vector3(1.1, 1.25, 2.1), _mats["brass"])
	_cyl(root, 0.08, 0.06, 0.14, Vector3(0.1, 1.02, 2.2), _mats["brass"])
	_cyl(root, 0.08, 0.06, 0.14, Vector3(-0.2, 1.02, 2.2), _mats["brass"])
	# Wooden tea bench
	_box(root, Vector3(2.8, 0.12, 0.52), Vector3(-1.4, 0.48, 4.1), _mats["wood"])
	_box(root, Vector3(0.14, 0.45, 0.44), Vector3(-2.6, 0.22, 4.1), _mats["wood_dark"])
	_box(root, Vector3(0.14, 0.45, 0.44), Vector3(-0.2, 0.22, 4.1), _mats["wood_dark"])
	# Warm lantern bulb
	var bulb := _sphere(root, 0.18, Vector3(0, 2.4, 3.4), _mats["lamp_gold"])
	_night_bulbs.append(bulb)
	# Animated steam puffs rising from boiler
	for i in range(3):
		var puff := _sphere(root, 0.2, Vector3(1.1, 1.6 + float(i) * 0.4, 2.0), _mats["steam"])
		_steam_puffs.append(puff)

func _build_vaara_santhai_stalls() -> void:
	var root := Node3D.new()
	root.name = "VaaraSanthaiStalls"
	root.position = Vector3(-9.0, 0, -16.0)
	add_child(root)
	var awning_keys: Array[String] = ["kumkum", "marigold", "grass_lush", "teal"]
	for i in range(4):
		var s := Node3D.new()
		s.position = Vector3(-4.5 + float(i) * 3.0, 0, -1.8 if i % 2 == 0 else 1.8)
		root.add_child(s)
		_box(s, Vector3(2.2, 0.85, 1.1), Vector3(0, 0.42, 0), _mats["wood"], Vector3.ZERO, true)
		_cyl(s, 0.06, 0.06, 2.2, Vector3(-1.0, 1.1, -0.45), _mats["bamboo"])
		_cyl(s, 0.06, 0.06, 2.2, Vector3(1.0, 1.1, -0.45), _mats["bamboo"])
		_cyl(s, 0.06, 0.06, 2.0, Vector3(-1.0, 1.0, 0.45), _mats["bamboo"])
		_cyl(s, 0.06, 0.06, 2.0, Vector3(1.0, 1.0, 0.45), _mats["bamboo"])
		_box(s, Vector3(2.5, 0.12, 1.6), Vector3(0, 2.15, 0), _mats[awning_keys[i]], Vector3(10, 0, 0))
		# Produce baskets & sacks
		_sphere(s, 0.24, Vector3(-0.55, 0.95, 0.05), _mats["saffron"] if i % 2 == 0 else _mats["grass_lush"])
		_sphere(s, 0.22, Vector3(0.05, 0.93, 0.05), _mats["marigold"] if i % 2 == 1 else _mats["white"])
		_sphere(s, 0.22, Vector3(0.6, 0.93, 0.05), _mats["kumkum"])

func _build_temple_and_festival_arches() -> void:
	var root := Node3D.new()
	root.name = "TempleAndFestival"
	add_child(root)
	# Tiered temple sanctum stripes + brass kalasams
	var kpos := Vector3(16, 0, -14)
	_box(root, Vector3(6.2, 0.5, 6.2), kpos + Vector3(0, 0.25, 0), _mats["stone_path"])
	_box(root, Vector3(5.2, 0.65, 5.2), kpos + Vector3(0, 6.3, 0), _mats["white"])
	_box(root, Vector3(3.6, 0.55, 3.6), kpos + Vector3(0, 9.7, 0), _mats["marigold"])
	_box(root, Vector3(2.0, 1.4, 2.0), kpos + Vector3(0, 10.6, 0), _mats["kumkum"])
	for sx in [-0.7, 0.0, 0.7]:
		_cyl(root, 0.05, 0.18, 0.75, kpos + Vector3(sx, 11.65, 0), _mats["brass"])
	# Temple doorway facing west toward village
	_box(root, Vector3(0.2, 2.4, 1.6), kpos + Vector3(-2.55, 1.4, 0), _mats["wood_dark"])
	# Oil lamps (vilakku) on both sides of temple steps
	for lz in [-1.8, 1.8]:
		_cyl(root, 0.16, 0.24, 1.1, kpos + Vector3(-3.3, 0.55, lz), _mats["brass"])
		var fl := _sphere(root, 0.15, kpos + Vector3(-3.3, 1.25, lz), _mats["lamp_gold"])
		_night_bulbs.append(fl)
	# Festival serial light strings across main lane!
	for z_line in [-4.0, -9.0, -14.0]:
		_cyl(root, 0.06, 0.07, 4.4, Vector3(-4.5, 2.2, z_line), _mats["bamboo"])
		_cyl(root, 0.06, 0.07, 4.4, Vector3(3.5, 2.2, z_line), _mats["bamboo"])
		for j in range(9):
			var t: float = float(j) / 8.0
			var lx: float = lerpf(-4.2, 3.2, t)
			var ly: float = 4.25 - sin(t * PI) * 0.65
			var bmat: Material = _mats["lamp_gold"] if j % 3 == 0 else (_mats["bulb_red"] if j % 3 == 1 else _mats["bulb_green"])
			var bm := _sphere(root, 0.11, Vector3(lx, ly, z_line), bmat)
			_festival_lights.append(bm)

func _build_kollan_forge_details() -> void:
	var root := Node3D.new()
	root.name = "KollanForge"
	root.position = Vector3(-16.0, 0, -4.0)
	add_child(root)
	_box(root, Vector3(4.8, 2.8, 4.2), Vector3(0, 1.4, 0), _mats["wall_terracotta"], Vector3.ZERO, true)
	_box(root, Vector3(5.6, 0.22, 5.0), Vector3(0, 2.9, 0), _mats["iron"])
	# Forge glowing ember pit & anvil
	_box(root, Vector3(1.2, 0.65, 1.2), Vector3(2.8, 0.32, 0.8), _mats["rock"])
	var em := _sphere(root, 0.36, Vector3(2.8, 0.72, 0.8), _mats["ember"])
	_night_bulbs.append(em)
	_box(root, Vector3(0.8, 0.55, 0.45), Vector3(2.8, 0.28, -0.7), _mats["iron"])
	_box(root, Vector3(0.55, 0.22, 0.3), Vector3(2.8, 0.65, -0.7), _mats["iron"])

func _build_muthu_mechanic_and_bullet() -> void:
	var root := Node3D.new()
	root.name = "MuthuMechanicShed"
	root.position = Vector3(8.5, 0, 14.0)
	add_child(root)
	_box(root, Vector3(4.6, 2.7, 3.6), Vector3(2.2, 1.35, -1.6), _mats["wall_cream"], Vector3.ZERO, true)
	_box(root, Vector3(5.2, 0.18, 4.2), Vector3(2.2, 2.78, -1.6), _mats["teal"])
	# Classic Cruiser Village Bike (original design)
	var bike := Node3D.new()
	bike.position = Vector3(-0.6, 0, 0.4)
	bike.rotation_degrees.y = -35.0
	root.add_child(bike)
	_cyl(bike, 0.34, 0.34, 0.14, Vector3(0, 0.34, -0.68), _mats["black"], Vector3(0, 0, 90))
	_cyl(bike, 0.34, 0.34, 0.14, Vector3(0, 0.34, 0.68), _mats["black"], Vector3(0, 0, 90))
	_box(bike, Vector3(0.28, 0.45, 1.25), Vector3(0, 0.72, 0), _mats["iron"])
	_box(bike, Vector3(0.32, 0.24, 0.55), Vector3(0, 0.96, -0.25), _mats["kumkum"])
	_box(bike, Vector3(0.75, 0.08, 0.08), Vector3(0, 1.12, -0.58), _mats["brass"])
	var hl := _sphere(bike, 0.12, Vector3(0, 0.94, -0.78), _mats["lamp_gold"])
	_night_bulbs.append(hl)

func _build_school_and_clinic() -> void:
	var root := Node3D.new()
	root.name = "OorSchoolAndClinic"
	root.position = Vector3(14.5, 0, -4.0)
	add_child(root)
	_box(root, Vector3(6.8, 3.1, 4.5), Vector3(0, 1.55, 0), _mats["wall_cream"], Vector3.ZERO, true)
	_box(root, Vector3(7.4, 0.26, 5.2), Vector3(0, 3.2, 0), _mats["roof_tile"])
	_box(root, Vector3(1.4, 1.9, 0.16), Vector3(-1.4, 0.95, 2.26), _mats["teal"])
	_box(root, Vector3(1.4, 1.9, 0.16), Vector3(1.4, 0.95, 2.26), _mats["kumkum"])
	# School bell post
	_cyl(root, 0.07, 0.08, 2.5, Vector3(-4.2, 1.25, 2.2), _mats["wood"])
	_cyl(root, 0.12, 0.22, 0.3, Vector3(-4.2, 2.2, 2.2), _mats["brass"])

func _build_bus_stand_and_town_bus() -> void:
	var root := Node3D.new()
	root.name = "OorBusStand"
	root.position = Vector3(-26.0, 0, -1.5)
	add_child(root)
	# Bus shelter
	_box(root, Vector3(6.0, 2.8, 0.35), Vector3(0, 1.4, -2.5), _mats["wall_cream"], Vector3.ZERO, true)
	_box(root, Vector3(6.5, 0.25, 3.0), Vector3(0, 2.85, -1.3), _mats["wall_blue"])
	_box(root, Vector3(4.5, 0.45, 0.6), Vector3(0, 0.45, -1.7), _mats["stone_path"])
	# Classic Tamil Nadu green town bus parked on highway
	var bus := Node3D.new()
	bus.position = Vector3(-0.5, 0, 4.2)
	root.add_child(bus)
	_box(bus, Vector3(8.2, 2.5, 2.45), Vector3(0, 1.75, 0), _mats["bus_green"], Vector3.ZERO, true)
	_box(bus, Vector3(8.25, 0.45, 2.5), Vector3(0, 2.7, 0), _mats["white"])
	_box(bus, Vector3(7.4, 0.78, 2.52), Vector3(0, 2.15, 0), _mats["glass"])
	for wx in [-2.6, 2.6]:
		for wz in [-1.18, 1.18]:
			_cyl(bus, 0.48, 0.48, 0.24, Vector3(wx, 0.48, wz), _mats["black"], Vector3(90, 0, 0))

func _build_river_forest_and_ayyanar() -> void:
	var root := Node3D.new()
	root.name = "EastRiverAndForest"
	add_child(root)
	# Shimmering Aaru riverbed strip
	_box(root, Vector3(7.5, 0.08, 66.0), Vector3(29.0, 0.04, -2.0), _water_river_mat)
	# Sandy banks & boulders
	for z in range(-28, 28, 8):
		_sphere(root, randf_range(0.55, 1.1), Vector3(25.2 + randf_range(-1.0, 1.0), 0.35, float(z)), _mats["rock"], Vector3(1.2, 0.75, 1.0))
	# Glowing visual props at Fishing, Herb, and Ore gathering spots!
	_box(root, Vector3(2.8, 0.25, 1.6), Vector3(24.8, 0.14, 6.0), _mats["wood"]) # Fishing pier
	_sphere(root, 0.55, Vector3(22.0, 0.5, -6.0), _mats["herb"], Vector3(1.3, 0.85, 1.3)) # Rare herb bush
	_box(root, Vector3(1.1, 0.85, 1.1), Vector3(26.0, 0.42, -14.0), _mats["ore"], Vector3(15, 35, 10)) # River iron ore crystal
	# Ayyanar terracotta shrine in forest
	_box(root, Vector3(2.6, 0.45, 2.6), Vector3(22.5, 0.22, -18.0), _mats["stone_path"])
	_cyl(root, 0.35, 0.55, 1.8, Vector3(22.5, 1.3, -18.0), _mats["wall_terracotta"])
	_sphere(root, 0.42, Vector3(22.5, 2.4, -18.0), _mats["marigold"])

func _build_dam_and_singaram_suv() -> void:
	var root := Node3D.new()
	root.name = "CheckDamDetails"
	add_child(root)
	# Dramatic iron sluice gate center on CheckDamWall (z = -34)
	_box(root, Vector3(6.2, 3.8, 3.4), Vector3(0, 1.9, -34), _mats["iron"])
	_box(root, Vector3(4.6, 2.4, 3.6), Vector3(0, 1.3, -34), _mats["wood_dark"])
	# Flanking stone pillars
	for px in [-18.0, 18.0]:
		_box(root, Vector3(2.4, 4.4, 3.8), Vector3(px, 2.2, -34), _mats["rock"])
	# Singaram's crisp white SUV parked near the dam
	var suv := Node3D.new()
	suv.position = Vector3(-11.5, 0, -28.0)
	suv.rotation_degrees.y = 25.0
	root.add_child(suv)
	_box(suv, Vector3(2.1, 1.15, 4.6), Vector3(0, 0.9, 0), _mats["white"], Vector3.ZERO, true)
	_box(suv, Vector3(1.9, 0.85, 2.8), Vector3(0, 1.75, 0.2), _mats["white"])
	_box(suv, Vector3(1.95, 0.62, 2.3), Vector3(0, 1.72, 0.2), _mats["black"])
	for wx in [-1.05, 1.05]:
		for wz in [-1.45, 1.45]:
			_cyl(suv, 0.42, 0.42, 0.26, Vector3(wx, 0.42, wz), _mats["black"], Vector3(0, 0, 90))

func _build_palm_trees_and_foliage() -> void:
	var root := Node3D.new()
	root.name = "Vegetation"
	add_child(root)
	var palm_positions: Array[Vector3] = [
		Vector3(-12, 0, 20), Vector3(-15, 0, 12), Vector3(-14, 0, 2), Vector3(-18, 0, -8),
		Vector3(-19, 0, -19), Vector3(-12, 0, -25), Vector3(12, 0, 22), Vector3(16, 0, 17),
		Vector3(17, 0, 8), Vector3(20, 0, 2), Vector3(21, 0, -9), Vector3(24, 0, -21),
		Vector3(18, 0, -25), Vector3(-24, 0, 10), Vector3(-28, 0, -12), Vector3(-26, 0, -24),
		Vector3(33, 0, 14), Vector3(34, 0, 0), Vector3(34, 0, -16), Vector3(34, 0, -28),
		Vector3(-6, 0, 28), Vector3(6, 0, 28), Vector3(-16, 0, 26), Vector3(14, 0, 26)
	]
	for i in range(palm_positions.size()):
		var p := palm_positions[i]
		var tree := Node3D.new()
		tree.position = p
		tree.rotation_degrees.y = float((i * 53) % 360)
		root.add_child(tree)
		var h: float = 6.2 + float(i % 4) * 1.1
		_cyl(tree, 0.16, 0.28, h, Vector3(0, h * 0.5, 0), _mats["palm_trunk"], Vector3(4 if i % 2 == 0 else -3, 0, 3))
		for f in range(6):
			var ang: float = float(f) * 60.0
			_box(tree, Vector3(2.8, 0.16, 0.65), Vector3(cos(deg_to_rad(ang)) * 1.2, h, sin(deg_to_rad(ang)) * 1.2), _mats["leaf_dark" if f % 2 == 0 else "leaf_mid"], Vector3(0, -ang, -18))
	# Rounded neem / village bushes along paths
	var bush_positions: Array[Vector3] = [
		Vector3(-6, 0, 19), Vector3(6, 0, 20), Vector3(-11, 0, 4), Vector3(7, 0, 3),
		Vector3(-4, 0, -18), Vector3(6, 0, -18), Vector3(18, 0, -1), Vector3(-16, 0, -14),
		Vector3(-21, 0, 6), Vector3(12, 0, -24), Vector3(-6, 0, -29), Vector3(20, 0, 12)
	]
	for i in range(bush_positions.size()):
		var bp := bush_positions[i]
		_sphere(root, 0.9 + float(i % 3) * 0.25, bp + Vector3(0, 0.6, 0), _mats["leaf_mid" if i % 2 == 0 else "grass_lush"], Vector3(1.25, 0.85, 1.15))

func _build_streetlamps_row() -> void:
	var root := Node3D.new()
	root.name = "VillageLamps"
	add_child(root)
	var spots: Array[Vector3] = [
		Vector3(-4.5, 0, 15.0), Vector3(4.5, 0, 4.0), Vector3(-4.5, 0, -12.0),
		Vector3(10.0, 0, -8.0), Vector3(-13.0, 0, -1.0), Vector3(-22.0, 0, -4.0),
		Vector3(4.5, 0, -24.0), Vector3(-5.0, 0, -24.0)
	]
	for sp in spots:
		_cyl(root, 0.07, 0.1, 4.0, sp + Vector3(0, 2.0, 0), _mats["brass"])
		var b := _sphere(root, 0.22, sp + Vector3(0, 4.15, 0), _mats["lamp_gold"])
		_night_bulbs.append(b)

func _build_landmark_signs() -> void:
	var root := Node3D.new()
	root.name = "LandmarkSigns"
	add_child(root)
	_sign3d(root, "Paattan Ottu Veedu", Vector3(0, 6.2, 22), "#FFD166")
	_sign3d(root, "Vellaiyan Tea Kadai", Vector3(-10, 4.8, -8), "#FFD166")
	_sign3d(root, "Vaara Santhai", Vector3(-9, 3.6, -16), "#63E665")
	_sign3d(root, "Kollan Pattarai", Vector3(-16, 4.5, -4), "#FF9F43")
	_sign3d(root, "Mariamman Koil", Vector3(16, 12.2, -14), "#FFD166")
	_sign3d(root, "Oor School & Clinic", Vector3(14.5, 4.8, -4), "#F5EFE0")
	_sign3d(root, "Oor Bus Stand", Vector3(-26, 4.4, -1.5), "#F5EFE0")
	_sign3d(root, "Panchayat Mandapam", Vector3(1.5, 4.4, -10.5), "#FFD166")
	_sign3d(root, "Check-Dam & Kanmoi", Vector3(0, 5.2, -34), "#FF6B6B")
	_sign3d(root, "Aaru Fishing", Vector3(24.5, 2.4, 6), "#82B8D6", 0.012)
	_sign3d(root, "Mooligai Herbs", Vector3(22.0, 2.3, -6), "#3AD97E", 0.012)
	_sign3d(root, "River Iron Ore", Vector3(26.0, 2.3, -14), "#8BB8D6", 0.012)

func _build_ambient_birds() -> void:
	var root := Node3D.new()
	root.name = "SkyBirds"
	add_child(root)
	for i in range(6):
		var bird := Node3D.new()
		bird.position = Vector3(0, 15.0, 0)
		_box(bird, Vector3(0.95, 0.06, 0.24), Vector3.ZERO, _mats["white"])
		_box(bird, Vector3(0.18, 0.14, 0.42), Vector3.ZERO, _mats["wood_dark"])
		root.add_child(bird)
		_birds.append(bird)

func _build_dust_particles() -> void:
	var particles := GPUParticles3D.new()
	particles.name = "GoldenDustMotes"
	particles.amount = 48
	particles.lifetime = 5.0
	particles.position = Vector3(0, 2.5, 4.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26.0, 2.5, 28.0)
	pm.gravity = Vector3(0.25, 0.06, 0.08)
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.45
	particles.process_material = pm
	var quad := SphereMesh.new()
	quad.radius = 0.06
	quad.height = 0.12
	quad.material = _mats["lamp_gold"]
	particles.draw_pass_1 = quad
	add_child(particles)
