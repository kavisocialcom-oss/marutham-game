class_name TractorController
extends CharacterBody3D

## Original, copyright-free stylized village farm tractor ("Marutham Tractor").
## Mount/dismount with [E] / USE. Driving over crop plots auto-ploughs, plants,
## waters, or harvests so farming on mobile touchscreens feels smooth and fun.

signal riding_changed(is_riding: bool)
signal plot_worked(plot_id: String, action_label: String)

@export var player: KathirController
@export var drive_speed: float = 9.5
@export var reverse_speed: float = 4.5
@export var turn_speed: float = 2.1
@export var work_radius_m: float = 2.8

var is_driven: bool = false
var headlight_on: bool = true
var auto_work_enabled: bool = true

var _wheels: Array[MeshInstance3D] = []
var _headlight: SpotLight3D = null
var _exhaust_puff: MeshInstance3D = null
var _exhaust_t: float = 0.0
var _work_cd: Dictionary = {}
var _gravity: float = 9.8
var _saved_cam_parent: Node = null
var _tractor_cam: Camera3D = null

func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	collision_layer = 1
	collision_mask = 1
	_build_visuals()

func _make_mat(hex: String, roughness: float = 0.6, metallic: float = 0.15, emit_hex: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = roughness
	m.metallic = metallic
	if not emit_hex.is_empty():
		m.emission_enabled = true
		m.emission = Color(emit_hex)
		m.emission_energy_multiplier = 4.0
	return m

func _build_visuals() -> void:
	var green := _make_mat("#2E7D32", 0.45, 0.25)
	var gold := _make_mat("#E6A82E", 0.38, 0.45)
	var dark := _make_mat("#23211E", 0.72, 0.25)
	var tyre := _make_mat("#1A1918", 0.92, 0.05)
	var wood := _make_mat("#7A4E2A", 0.85, 0.05)
	var lamp := _make_mat("#FFF2B2", 0.2, 0.0, "#FFD166")

	# Collision body
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.9, 1.8, 3.2)
	cs.shape = bs
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)

	# Engine hood (classic rounded green + gold stripe)
	var hood := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.15, 0.82, 1.85)
	hm.material = green
	hood.mesh = hm
	hood.position = Vector3(0, 1.1, -0.55)
	add_child(hood)

	var stripe := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(1.18, 0.14, 1.86)
	stm.material = gold
	stripe.mesh = stm
	stripe.position = Vector3(0, 1.15, -0.55)
	add_child(stripe)

	# Driver seat & brass steering column
	var seat := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.75, 0.28, 0.65)
	sm.material = dark
	seat.mesh = sm
	seat.position = Vector3(0, 1.25, 0.72)
	add_child(seat)

	var canopy_posts := [Vector3(-0.62, 1.85, 0.25), Vector3(0.62, 1.85, 0.25), Vector3(-0.62, 1.85, 1.05), Vector3(0.62, 1.85, 1.05)]
	for pp in canopy_posts:
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.04
		pm.bottom_radius = 0.04
		pm.height = 1.25
		pm.material = dark
		post.mesh = pm
		post.position = pp
		add_child(post)
	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(1.48, 0.12, 1.05)
	rm.material = gold
	roof.mesh = rm
	roof.position = Vector3(0, 2.5, 0.65)
	add_child(roof)

	# Exhaust pipe + puff
	var pipe := MeshInstance3D.new()
	var exm := CylinderMesh.new()
	exm.top_radius = 0.06
	exm.bottom_radius = 0.06
	exm.height = 0.85
	exm.material = dark
	pipe.mesh = exm
	pipe.position = Vector3(0.45, 1.75, -1.1)
	add_child(pipe)
	_exhaust_puff = MeshInstance3D.new()
	var epm := SphereMesh.new()
	epm.radius = 0.18
	epm.height = 0.36
	epm.material = _make_mat("#D8D8D8", 0.95, 0.0)
	_exhaust_puff.mesh = epm
	_exhaust_puff.position = Vector3(0.45, 2.3, -1.1)
	_exhaust_puff.visible = false
	add_child(_exhaust_puff)

	# Front headlights
	for hx in [-0.42, 0.42]:
		var hb := MeshInstance3D.new()
		var hbm := SphereMesh.new()
		hbm.radius = 0.12
		hbm.height = 0.24
		hbm.material = lamp
		hb.mesh = hbm
		hb.position = Vector3(hx, 1.15, -1.5)
		add_child(hb)
	_headlight = SpotLight3D.new()
	_headlight.position = Vector3(0, 1.2, -1.55)
	_headlight.spot_range = 24.0
	_headlight.light_energy = 2.6
	_headlight.light_color = Color("#FFEAB3")
	add_child(_headlight)

	# Big rear wheels & smaller front wheels
	var wheel_specs := [
		[Vector3(-0.98, 0.72, 0.62), 0.72, 0.42],
		[Vector3(0.98, 0.72, 0.62), 0.72, 0.42],
		[Vector3(-0.78, 0.42, -1.05), 0.42, 0.26],
		[Vector3(0.78, 0.42, -1.05), 0.42, 0.26]
	]
	for ws in wheel_specs:
		var w := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = ws[1]
		wm.bottom_radius = ws[1]
		wm.height = ws[2]
		wm.radial_segments = 14
		wm.material = tyre
		w.mesh = wm
		w.position = ws[0]
		w.rotation_degrees = Vector3(0, 0, 90)
		add_child(w)
		_wheels.append(w)

	# Small tow implement / plough bar at rear
	var bar := MeshInstance3D.new()
	var barm := BoxMesh.new()
	barm.size = Vector3(2.2, 0.16, 0.32)
	barm.material = wood
	bar.mesh = barm
	bar.position = Vector3(0, 0.38, 1.55)
	add_child(bar)

	# Overhead chase camera for driving
	_tractor_cam = Camera3D.new()
	_tractor_cam.position = Vector3(0, 4.6, 8.2)
	_tractor_cam.rotation_degrees = Vector3(-22, 0, 0)
	_tractor_cam.current = false
	add_child(_tractor_cam)

	# Label3D
	var lbl := Label3D.new()
	lbl.text = "Marutham Tractor"
	lbl.position = Vector3(0, 3.15, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 32
	lbl.outline_size = 7
	lbl.pixel_size = 0.011
	lbl.modulate = Color("#FFD166")
	lbl.outline_modulate = Color("#211B16")
	add_child(lbl)

func get_interact_label() -> String:
	return "Dismount Tractor" if is_driven else "Drive Marutham Tractor"

func interact(actor: Node3D) -> void:
	if actor is KathirController:
		player = actor as KathirController
	toggle_drive()

func toggle_drive() -> void:
	set_driving(not is_driven)

func set_driving(enable: bool) -> void:
	if is_driven == enable:
		return
	is_driven = enable
	if player != null:
		player.set_riding_vehicle(is_driven)
		player.visible = not is_driven
		if not is_driven:
			player.global_position = global_position + global_transform.basis.x * 2.2 + Vector3(0, 0.3, 0)
	if _tractor_cam != null:
		_tractor_cam.current = is_driven
		if not is_driven and player != null:
			var pcam := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
			if pcam != null:
				pcam.current = true
	if _exhaust_puff != null:
		_exhaust_puff.visible = is_driven
	riding_changed.emit(is_driven)
	GameState.emit_toast("Tractor ON! Drive over plots to farm" if is_driven else "Exited Tractor")

func _unhandled_input(event: InputEvent) -> void:
	if not is_driven:
		return
	if event.is_action_pressed("torch_flash"):
		headlight_on = not headlight_on
		if _headlight != null:
			_headlight.visible = headlight_on
		GameState.emit_toast("Headlights " + ("ON" if headlight_on else "OFF"))
	elif event.is_action_pressed("interact"):
		set_driving(false)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	for k in _work_cd.keys():
		_work_cd[k] = float(_work_cd[k]) - delta
		if float(_work_cd[k]) <= 0.0:
			_work_cd.erase(k)
	if not is_driven:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
		return
	# Read joystick or WASD
	var move_in := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if player != null and player.touch_joystick != null and player.touch_joystick.move_vector.length() > 0.05:
		move_in = player.touch_joystick.move_vector
	var throttle: float = -move_in.y
	var steer: float = -move_in.x
	var spd: float = (drive_speed if throttle >= 0.0 else reverse_speed) * throttle
	if absf(throttle) > 0.05:
		var dir_sign: float = 1.0 if throttle >= 0.0 else -1.0
		rotation.y += steer * turn_speed * dir_sign * delta
	var fwd: Vector3 = -global_transform.basis.z
	velocity.x = move_toward(velocity.x, fwd.x * spd, 12.0 * delta)
	velocity.z = move_toward(velocity.z, fwd.z * spd, 12.0 * delta)
	move_and_slide()
	if player != null:
		player.global_position = global_position
	# Spin wheels & puff exhaust
	for w in _wheels:
		w.rotate_x(-spd * delta * 1.4)
	_exhaust_t += delta
	if _exhaust_puff != null:
		var life := fmod(_exhaust_t * (2.6 if absf(throttle) > 0.1 else 1.2), 1.0)
		_exhaust_puff.position = Vector3(0.45, 2.25 + life * 1.1, -1.1 + life * 0.4)
		_exhaust_puff.scale = Vector3.ONE * (0.4 + life * 0.9)
	# Auto-work nearby crop plots!
	if auto_work_enabled and absf(spd) > 0.4:
		_auto_work_plots()

func _auto_work_plots() -> void:
	for node in get_tree().get_nodes_in_group("crop_plots"):
		if not (node is CropPlot):
			continue
		var cp := node as CropPlot
		if _work_cd.has(cp.plot_id):
			continue
		var d: float = Vector2(cp.global_position.x - global_position.x, cp.global_position.z - global_position.z).length()
		if d > work_radius_m:
			continue
		var worked_lbl: String = _smart_work_plot(cp)
		if not worked_lbl.is_empty():
			_work_cd[cp.plot_id] = 1.8
			AudioManager.play_sfx_2d("step_mud", -6.0, 0.08)
			plot_worked.emit(cp.plot_id, worked_lbl)

func _smart_work_plot(cp: CropPlot) -> String:
	match cp.state:
		CropPlot.State.EMPTY:
			if cp.interact("manvetti"):
				return "Ploughed"
		CropPlot.State.PLOUGHED:
			# Use player's selected seed or first owned seed
			var seed_data: Dictionary = {}
			if player != null and not player.active_seed_crop_data.is_empty():
				var sid: String = str(player.active_seed_crop_data.get("id", ""))
				if ProgressionManager.get_item_count("seed_" + sid) > 0:
					seed_data = player.active_seed_crop_data
			if seed_data.is_empty():
				for cid in DataLoader.crops_by_id.keys():
					if ProgressionManager.get_item_count("seed_" + cid) > 0:
						seed_data = DataLoader.crops_by_id[cid]
						break
			if not seed_data.is_empty() and cp.interact("seed_bag", seed_data):
				return "Planted %s" % str(seed_data.get("id", "")).capitalize()
		CropPlot.State.GROWING:
			if not cp.watered_today and cp.interact("water_can"):
				return "Watered"
		CropPlot.State.READY:
			if cp.interact("aruvaal"):
				return "Harvested"
	return ""
