class_name VillageAmbientAI
extends Node3D

## Populates Marutham with live wandering villagers, grazing cows, goats, chickens,
## and keeps the village moving and alive every single frame (mobile-friendly).

var _agents: Array[Dictionary] = []
var _time: float = 0.0

func _ready() -> void:
	_spawn_villagers()
	_spawn_cows()
	_spawn_goats()
	_spawn_chickens()

func _make_mat(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.86
	return m

func _spawn_villagers() -> void:
	var palette: Array = [
		["#D94E28", "#F5EFE0"], # Saffron saree / ivory
		["#2A6D74", "#E69F3D"], # Peacock teal / gold
		["#F5EFE0", "#FFFFFF"], # White veshti / shirt
		["#B8292F", "#FFD166"], # Kumkum / marigold
		["#5C8D3E", "#F5EFE0"], # Paddy green
		["#7C4D94", "#FFD166"]  # Temple violet
	]
	var loops: Array = [
		[Vector3(-6, 0, -4), Vector3(-2, 0, -9), Vector3(-8, 0, -14), Vector3(-11, 0, -7)],
		[Vector3(3, 0, -11), Vector3(11, 0, -11), Vector3(12, 0, -4), Vector3(3, 0, -4)],
		[Vector3(-2, 0, 5), Vector3(-2, 0, -2), Vector3(-15, 0, -2), Vector3(-2, 0, -2)],
		[Vector3(-12, 0, -15), Vector3(-6, 0, -17), Vector3(-4, 0, -12)],
		[Vector3(9, 0, -14), Vector3(14, 0, -17), Vector3(13, 0, -9)],
		[Vector3(-18, 0, -1), Vector3(-22, 0, -1), Vector3(-20, 0, 4)]
	]
	for i in range(6):
		var v := Node3D.new()
		v.name = "Villager_%d" % i
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.28
		cm.height = 1.45
		cm.material = _make_mat(palette[i][0])
		body.mesh = cm
		body.position = Vector3(0, 0.75, 0)
		v.add_child(body)
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.20
		hm.height = 0.40
		hm.material = _make_mat("#7A4E33")
		head.mesh = hm
		head.position = Vector3(0, 1.56, 0)
		v.add_child(head)
		var shawl := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.46, 0.14, 0.28)
		sm.material = _make_mat(palette[i][1])
		shawl.mesh = sm
		shawl.position = Vector3(0, 1.28, 0)
		v.add_child(shawl)
		var pts: Array = loops[i]
		v.position = pts[0]
		add_child(v)
		_agents.append({
			"node": v, "pts": pts, "idx": 1, "speed": randf_range(1.3, 1.9),
			"wait": randf_range(0.0, 2.0), "base_y": 0.0, "bob_amp": 0.05, "bob_spd": 7.5
		})

func _spawn_cows() -> void:
	var cow_loops: Array = [
		[Vector3(8, 0, 10), Vector3(13, 0, 11), Vector3(11, 0, 15)],
		[Vector3(-12, 0, 10), Vector3(-16, 0, 14), Vector3(-14, 0, 6)]
	]
	for i in range(cow_loops.size()):
		var c := Node3D.new()
		c.name = "PasuMaadu_%d" % i
		var col := _make_mat("#F2ECE0" if i == 0 else "#9A6744")
		var torso := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.75, 0.72, 1.65)
		bm.material = col
		torso.mesh = bm
		torso.position = Vector3(0, 0.92, 0)
		c.add_child(torso)
		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.42, 0.44, 0.55)
		hm.material = col
		head.mesh = hm
		head.position = Vector3(0, 1.18, -0.95)
		c.add_child(head)
		for lx in [-0.25, 0.25]:
			for lz in [-0.55, 0.55]:
				var leg := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(0.14, 0.62, 0.14)
				lm.material = col
				leg.mesh = lm
				leg.position = Vector3(lx, 0.31, lz)
				c.add_child(leg)
		var pts: Array = cow_loops[i]
		c.position = pts[0]
		add_child(c)
		_agents.append({
			"node": c, "pts": pts, "idx": 1, "speed": 0.9,
			"wait": randf_range(1.0, 3.0), "base_y": 0.0, "bob_amp": 0.02, "bob_spd": 4.0
		})

func _spawn_goats() -> void:
	var centers: Array[Vector3] = [Vector3(-13, 0, 17), Vector3(13, 0, 7), Vector3(-16, 0, -10)]
	for i in range(centers.size()):
		var g := Node3D.new()
		g.name = "Aadu_%d" % i
		var col := _make_mat("#D8D0C2" if i != 1 else "#5C4738")
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.38, 0.42, 0.85)
		bm.material = col
		body.mesh = bm
		body.position = Vector3(0, 0.52, 0)
		g.add_child(body)
		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.24, 0.24, 0.30)
		hm.material = col
		head.mesh = hm
		head.position = Vector3(0, 0.72, -0.48)
		g.add_child(head)
		var ctr := centers[i]
		var pts := [ctr, ctr + Vector3(3.0, 0, 2.0), ctr + Vector3(-2.5, 0, 3.0), ctr + Vector3(2.0, 0, -2.5)]
		g.position = ctr
		add_child(g)
		_agents.append({
			"node": g, "pts": pts, "idx": 1, "speed": 1.45,
			"wait": randf_range(0.5, 2.5), "base_y": 0.0, "bob_amp": 0.04, "bob_spd": 9.0
		})

func _spawn_chickens() -> void:
	var home := Vector3(-4.0, 0, 19.2)
	for i in range(5):
		var ch := Node3D.new()
		ch.name = "NaattuKozhi_%d" % i
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.20
		sm.height = 0.34
		sm.material = _make_mat("#E67B35" if i % 2 == 0 else "#F5EFE0")
		body.mesh = sm
		body.position = Vector3(0, 0.22, 0)
		ch.add_child(body)
		var comb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.08, 0.1, 0.14)
		cm.material = _make_mat("#B8292F")
		comb.mesh = cm
		comb.position = Vector3(0, 0.40, -0.10)
		ch.add_child(comb)
		var pts := [
			home + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-2.5, 2.5)),
			home + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-2.5, 2.5)),
			home + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-2.5, 2.5))
		]
		ch.position = pts[0]
		add_child(ch)
		_agents.append({
			"node": ch, "pts": pts, "idx": 1, "speed": 1.65,
			"wait": randf_range(0.3, 1.8), "base_y": 0.0, "bob_amp": 0.05, "bob_spd": 13.0
		})

func _process(delta: float) -> void:
	_time += delta
	for a in _agents:
		var node: Node3D = a["node"]
		var wait_t: float = float(a["wait"])
		if wait_t > 0.0:
			a["wait"] = wait_t - delta
			node.position.y = float(a["base_y"])
			continue
		var pts: Array = a["pts"]
		var idx: int = int(a["idx"])
		var target: Vector3 = pts[idx]
		var diff: Vector3 = target - node.position
		diff.y = 0.0
		var dist: float = diff.length()
		if dist < 0.35:
			a["idx"] = (idx + 1) % pts.size()
			a["wait"] = randf_range(1.2, 3.4)
			continue
		var dir: Vector3 = diff / dist
		var spd: float = float(a["speed"])
		node.position += dir * spd * delta
		node.position.y = float(a["base_y"]) + absf(sin(_time * float(a["bob_spd"]))) * float(a["bob_amp"])
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.z), 6.0 * delta)
