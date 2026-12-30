class_name FarmExpansionBuilder
extends Node3D

## Builds the full 3D village farm expansion right beside Paattan Ottu Veedu:
## - Red-roofed Farm Barn & Brass-banded Grain Silo Tower
## - Elevated Water Storage Tank & Drip Line visuals
## - Wooden Livestock Paddock & Chicken Coop
## - Compost Bin & Classic Wooden Village Cart (original, copyright-free)
## - 12 additional expandable Crop Plots (plot_13 .. plot_24 -> 24 total plots!)
## - Drivable Marutham Tractor spawned cleanly beside the farm lane

@export var crop_plot_scene: PackedScene
@export var farm_sim_ui: FarmSimUI
@export var livestock: LivestockManager
@export var player: KathirController

var tractor_ref: TractorController = null
var _extra_animal_root: Node3D = null

func _ready() -> void:
	_build_barn_and_silo()
	_build_water_tower_and_compost()
	_build_livestock_paddock()
	_build_village_bullock_cart()
	_spawn_expanded_crop_plots()
	_spawn_tractor()
	_build_farm_shop_trigger()
	_extra_animal_root = Node3D.new()
	_extra_animal_root.name = "OwnedAnimals"
	add_child(_extra_animal_root)
	if livestock != null:
		livestock.animal_bought.connect(_on_animal_bought)

func _mat(hex: String, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	return m

func _box(p: Node, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, col: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	p.add_child(mi)
	if col:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = sz
		cs.shape = s
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _cyl(p: Node, tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = 12
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	p.add_child(mi)
	return mi

func _sign3d(p: Node, txt: String, pos: Vector3, col: String = "#FFD166") -> void:
	var l := Label3D.new()
	l.text = txt
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 34
	l.outline_size = 7
	l.pixel_size = 0.012
	l.modulate = Color(col)
	l.outline_modulate = Color("#211B16")
	p.add_child(l)

func _build_barn_and_silo() -> void:
	var root := Node3D.new()
	root.name = "FarmBarnAndSilo"
	root.position = Vector3(-16.0, 0, 18.0)
	add_child(root)
	var red := _mat("#A63A2B", 0.85)
	var cream := _mat("#F2EAE0", 0.88)
	var wood := _mat("#634125", 0.9)
	var steel := _mat("#C2BDB2", 0.35, 0.55)
	var brass := _mat("#C89D54", 0.32, 0.72)
	# Barn body & sloped roof
	_box(root, Vector3(6.8, 3.8, 5.2), Vector3(0, 1.9, 0), red, Vector3.ZERO, true)
	_box(root, Vector3(7.4, 0.3, 5.8), Vector3(0, 4.1, 0), wood)
	_box(root, Vector3(2.4, 2.5, 0.16), Vector3(0, 1.25, -2.62), cream)
	_box(root, Vector3(2.1, 0.14, 0.2), Vector3(0, 1.25, -2.64), red, Vector3(0, 0, 40))
	_box(root, Vector3(2.1, 0.14, 0.2), Vector3(0, 1.25, -2.64), red, Vector3(0, 0, -40))
	# Tall Grain Silo Tower
	_cyl(root, 1.55, 1.6, 7.2, Vector3(-5.0, 3.6, 0.0), steel)
	for y in [1.8, 3.6, 5.4]:
		_cyl(root, 1.64, 1.64, 0.14, Vector3(-5.0, y, 0.0), brass)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.58
	sm.height = 1.9
	sm.material = brass
	dome.mesh = sm
	dome.position = Vector3(-5.0, 7.2, 0.0)
	root.add_child(dome)
	_sign3d(root, "Farm Barn & Silo", Vector3(-1.5, 6.2, 0), "#FFD166")

func _build_water_tower_and_compost() -> void:
	var root := Node3D.new()
	root.name = "WaterTowerAndCompost"
	add_child(root)
	var wood := _mat("#634125")
	var blue := _mat("#2D6F91", 0.5, 0.25)
	var dark_wood := _mat("#422B18")
	var wt := Node3D.new()
	wt.position = Vector3(14.5, 0, 19.0)
	root.add_child(wt)
	for lx in [-0.9, 0.9]:
		for lz in [-0.9, 0.9]:
			_cyl(wt, 0.1, 0.12, 4.2, Vector3(lx, 2.1, lz), wood)
	_cyl(wt, 1.35, 1.35, 1.9, Vector3(0, 5.1, 0), blue)
	_sign3d(wt, "Irrigation Tank", Vector3(0, 6.8, 0), "#82B8D6")
	# Compost Bin beside farm
	_box(root, Vector3(1.9, 0.85, 1.4), Vector3(7.6, 0.42, 11.0), dark_wood, Vector3.ZERO, true)
	_box(root, Vector3(1.6, 0.55, 1.1), Vector3(7.6, 0.62, 11.0), _mat("#3D2B1F"))
	_sign3d(root, "Compost Bin", Vector3(7.6, 1.9, 11.0), "#A3D977")

func _build_livestock_paddock() -> void:
	var root := Node3D.new()
	root.name = "LivestockPaddock"
	root.position = Vector3(-15.5, 0, 9.0)
	add_child(root)
	var rail := _mat("#9B7A4B")
	var post := _mat("#5C3D22")
	var grass := _mat("#4B7F32")
	_box(root, Vector3(8.0, 0.04, 6.5), Vector3(0, 0.02, 0), grass)
	for x in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		_cyl(root, 0.08, 0.09, 1.05, Vector3(x, 0.52, -3.2), post)
		_cyl(root, 0.08, 0.09, 1.05, Vector3(x, 0.52, 3.2), post)
	for z in [-3.2, 0.0, 3.2]:
		_cyl(root, 0.08, 0.09, 1.05, Vector3(-4.0, 0.52, z), post)
		_cyl(root, 0.08, 0.09, 1.05, Vector3(4.0, 0.52, z), post)
	_box(root, Vector3(8.2, 0.1, 0.08), Vector3(0, 0.85, -3.2), rail)
	_box(root, Vector3(8.2, 0.1, 0.08), Vector3(0, 0.85, 3.2), rail)
	_box(root, Vector3(0.08, 0.1, 6.6), Vector3(-4.0, 0.85, 0), rail)
	_box(root, Vector3(0.08, 0.1, 6.6), Vector3(4.0, 0.85, 0), rail)
	# Hay trough
	_box(root, Vector3(2.2, 0.45, 0.7), Vector3(-1.5, 0.22, -1.8), _mat("#C9B27C"))
	_sign3d(root, "Livestock Paddock", Vector3(0, 2.2, 0), "#FFD166")

func _build_village_bullock_cart() -> void:
	var cart := Node3D.new()
	cart.name = "WoodenVillageCart"
	cart.position = Vector3(6.8, 0, 21.0)
	cart.rotation_degrees.y = -20.0
	add_child(cart)
	var wood := _mat("#6E4625")
	var wheel := _mat("#3D2715")
	_box(cart, Vector3(1.5, 0.2, 2.8), Vector3(0, 0.72, 0), wood)
	_box(cart, Vector3(0.12, 0.45, 2.8), Vector3(-0.7, 1.0, 0), wood)
	_box(cart, Vector3(0.12, 0.45, 2.8), Vector3(0.7, 1.0, 0), wood)
	for wx in [-0.88, 0.88]:
		_cyl(cart, 0.62, 0.62, 0.12, Vector3(wx, 0.62, 0.0), wheel, Vector3(0, 0, 90))
	_box(cart, Vector3(1.2, 0.5, 1.6), Vector3(0, 1.05, 0.2), _mat("#C9B27C"))

func _spawn_expanded_crop_plots() -> void:
	if crop_plot_scene == null:
		return
	var root := Node3D.new()
	root.name = "ExpandedCropPlots"
	add_child(root)
	# Second field beside the starter 12 plots -> plots 13..24 (total 24 plots!)
	var idx: int = 13
	var start_positions := [
		Vector3(6.5, 0, 8), Vector3(9.5, 0, 8), Vector3(12.5, 0, 8), Vector3(15.5, 0, 8),
		Vector3(6.5, 0, 11), Vector3(9.5, 0, 11), Vector3(12.5, 0, 11), Vector3(15.5, 0, 11),
		Vector3(6.5, 0, 14), Vector3(9.5, 0, 14), Vector3(12.5, 0, 14), Vector3(15.5, 0, 14)
	]
	for p in start_positions:
		var inst := crop_plot_scene.instantiate() as CropPlot
		if inst == null:
			continue
		inst.name = "CropPlot%02d" % idx
		inst.plot_id = "plot_%02d" % idx
		inst.position = p
		# Pre-seed 2 extra plots with tomato & paddy so the expanded field looks rich!
		root.add_child(inst)
		if idx == 13 and DataLoader.crops_by_id.has("thakkali"):
			inst.crop_id = "thakkali"
			inst.crop_data = DataLoader.crops_by_id["thakkali"]
			inst.days_grown = 4
			inst.watered_today = true
			inst.state = CropPlot.State.READY
			inst._refresh_visuals()
		elif idx == 14 and DataLoader.crops_by_id.has("nel"):
			inst.crop_id = "nel"
			inst.crop_data = DataLoader.crops_by_id["nel"]
			inst.days_grown = 7
			inst.watered_today = true
			inst.state = CropPlot.State.READY
			inst._refresh_visuals()
		idx += 1
	_sign3d(root, "East Crop Field (Plots 13–24)", Vector3(11.0, 2.5, 6.2), "#A3D977")

func _spawn_tractor() -> void:
	var t := TractorController.new()
	t.name = "MaruthamTractor"
	t.position = Vector3(-9.5, 0.25, 11.5)
	t.rotation_degrees.y = -90.0
	t.player = player
	add_child(t)
	tractor_ref = t
	if farm_sim_ui != null:
		farm_sim_ui.tractor = t

func _build_farm_shop_trigger() -> void:
	var st := StaticBody3D.new()
	st.name = "FarmShopStation"
	st.position = Vector3(-11.8, 0, 17.5)
	st.collision_layer = 1
	st.collision_mask = 0
	st.set_script(load("res://scripts/world/shop_station.gd"))
	st.set("station_label", "Open Marutham Farm Hub")
	st.set("target_panel", farm_sim_ui)
	st.set("is_santhai", false)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 1.8, 2.4)
	cs.shape = bs
	cs.position = Vector3(0, 0.9, 0)
	st.add_child(cs)
	_box(st, Vector3(1.8, 0.95, 1.0), Vector3(0, 0.48, 0), _mat("#7A4E2A"))
	_box(st, Vector3(2.2, 0.14, 1.3), Vector3(0, 2.1, 0), _mat("#2E7D32"), Vector3(8, 0, 0))
	_sign3d(st, "FARM SHOP & SILO", Vector3(0, 2.9, 0), "#FFD166")
	add_child(st)

func _on_animal_bought(animal_type: String, _count: int) -> void:
	# Visually spawn a live animal inside the paddock!
	var a := Node3D.new()
	var mat := _mat("#FFFFFF" if animal_type == "pasu_maadu" else ("#D9CBB8" if animal_type == "aadu" else "#E67B35"))
	var sz := Vector3(0.75, 0.72, 1.5) if animal_type == "pasu_maadu" else (Vector3(0.4, 0.42, 0.85) if animal_type == "aadu" else Vector3(0.28, 0.28, 0.34))
	_box(a, sz, Vector3(0, sz.y * 0.65, 0), mat)
	a.position = Vector3(-15.5 + randf_range(-2.8, 2.8), 0, 9.0 + randf_range(-2.0, 2.0))
	a.rotation_degrees.y = randf_range(0, 360)
	_extra_animal_root.add_child(a)
