class_name CropPlot
extends Node3D

signal state_changed(plot_id: String, new_state: State)
signal crop_harvested(crop_id: String, quality_stars: int, sell_value: int)

enum State { EMPTY, PLOUGHED, GROWING, READY }

@export var plot_id: String = "plot_01"
@export var soil_mesh: MeshInstance3D
@export var plant_mesh: MeshInstance3D

var state: State = State.EMPTY
var crop_data: Dictionary = {}
var crop_id: String = ""

var days_grown: int = 0
var regrowth_count: int = 0
var watered_today: bool = false
var missed_water_days: int = 0
var compost_applied: bool = false
var damaged_by_boar: bool = false

func _ready() -> void:
	add_to_group("crop_plots")
	_refresh_visuals()

func interact(tool_id: String, selected_crop_data: Dictionary = {}) -> bool:
	match tool_id:
		"manvetti":
			if state == State.EMPTY:
				state = State.PLOUGHED
				_refresh_visuals()
				state_changed.emit(plot_id, state)
				return true
		"seed_bag":
			if state == State.PLOUGHED and not selected_crop_data.is_empty():
				var cid: String = str(selected_crop_data.get("id", ""))
				var seed_key: String = "seed_" + cid
				if ProgressionManager.get_item_count(seed_key) <= 0:
					GameState.emit_toast("No %s seeds left!" % cid.capitalize())
					return false
				ProgressionManager.remove_item(seed_key, 1)
				crop_data = selected_crop_data
				crop_id = cid
				days_grown = 0
				regrowth_count = 0
				missed_water_days = 0
				compost_applied = false
				damaged_by_boar = false
				state = State.GROWING
				_refresh_visuals()
				state_changed.emit(plot_id, state)
				return true
		"water_can":
			if state in [State.PLOUGHED, State.GROWING] and not watered_today:
				watered_today = true
				_refresh_visuals()
				return true
		"compost":
			if state == State.GROWING and not compost_applied:
				if ProgressionManager.remove_item("organic_compost", 1):
					compost_applied = true
					return true
				GameState.emit_toast("No Organic Uram!")
				return false
		"aruvaal":
			if state == State.READY:
				var stars: int = _calculate_quality_stars()
				var value: int = _calculate_sell_value(stars)
				var finished_id: String = crop_id
				_handle_post_harvest()
				crop_harvested.emit(finished_id, stars, value)
				return true
	# Smart farming UX fallback: tapping USE on a plot automatically performs the natural next step
	match state:
		State.EMPTY:
			state = State.PLOUGHED
			_refresh_visuals()
			state_changed.emit(plot_id, state)
			GameState.emit_toast("Ploughed %s" % plot_id)
			return true
		State.PLOUGHED:
			var chosen: Dictionary = selected_crop_data
			if chosen.is_empty() or ProgressionManager.get_item_count("seed_" + str(chosen.get("id", ""))) <= 0:
				for cid in DataLoader.crops_by_id.keys():
					if ProgressionManager.get_item_count("seed_" + str(cid)) > 0:
						chosen = DataLoader.crops_by_id[cid]
						break
			if not chosen.is_empty():
				return interact("seed_bag", chosen)
			GameState.emit_toast("Buy seeds in FARM menu!")
			return false
		State.GROWING:
			if not watered_today:
				return interact("water_can")
			elif not compost_applied and ProgressionManager.get_item_count("organic_compost") > 0:
				if ProgressionManager.remove_item("organic_compost", 1):
					compost_applied = true
					GameState.emit_toast("Organic Uram applied (+3★ chance)!")
					return true
			GameState.emit_toast("Watered! Sleep / Next Day to grow")
			return false
		State.READY:
			return interact("aruvaal")
	return false

func advance_day(rained: bool, boar_hit_tonight: bool) -> void:
	if rained:
		watered_today = true
	if state == State.GROWING:
		if watered_today:
			days_grown += 1
		else:
			missed_water_days += 1
		if boar_hit_tonight:
			damaged_by_boar = true
		var target_days: int = int(crop_data.get("growth_days", 2))
		if regrowth_count > 0:
			target_days = int(crop_data.get("regrow_days", target_days))
		if days_grown >= target_days:
			state = State.READY
			state_changed.emit(plot_id, state)
	watered_today = false
	_refresh_visuals()

func _calculate_quality_stars() -> int:
	if damaged_by_boar or missed_water_days >= 2:
		return 1
	if compost_applied and missed_water_days == 0:
		return 3
	if missed_water_days <= 1:
		return 2
	return 1

func _calculate_sell_value(stars: int) -> int:
	var base: float = float(crop_data.get("base_yield_inr", 100))
	var mult: float = 1.5 if stars == 3 else (1.25 if stars == 2 else 1.0)
	if damaged_by_boar:
		mult *= 0.75
	return int(round(base * mult))

func _handle_post_harvest() -> void:
	var max_regrows: int = int(crop_data.get("max_regrows", 0))
	if max_regrows > 0 and regrowth_count < max_regrows:
		regrowth_count += 1
		days_grown = 0
		damaged_by_boar = false
		state = State.GROWING
	else:
		crop_id = ""
		crop_data = {}
		days_grown = 0
		regrowth_count = 0
		compost_applied = false
		damaged_by_boar = false
		state = State.EMPTY
	_refresh_visuals()
	state_changed.emit(plot_id, state)

func _refresh_visuals() -> void:
	if soil_mesh != null:
		var mat := soil_mesh.get_active_material(0)
		var sm := (mat.duplicate() if mat is StandardMaterial3D else StandardMaterial3D.new()) as StandardMaterial3D
		if damaged_by_boar:
			sm.albedo_color = Color("#3E2E28")
		elif watered_today:
			sm.albedo_color = Color("#5A3420")
		elif state in [State.PLOUGHED, State.GROWING, State.READY]:
			sm.albedo_color = Color("#8B4E30")
		else:
			sm.albedo_color = Color("#C16E45")
		soil_mesh.set_surface_override_material(0, sm)
	if plant_mesh != null:
		plant_mesh.visible = state in [State.GROWING, State.READY]
		if state == State.GROWING:
			var target: float = maxf(1.0, float(crop_data.get("growth_days", 2)))
			var ratio: float = clampf(float(days_grown) / target, 0.25, 0.9)
			plant_mesh.scale = Vector3(0.75 + ratio * 0.25, ratio * 1.1, 0.75 + ratio * 0.25)
		elif state == State.READY:
			plant_mesh.scale = Vector3(1.12, 1.35 if crop_id in ["nel", "karumbu", "vaazhai"] else 1.08, 1.12)
		var pmat := StandardMaterial3D.new()
		if state == State.READY:
			var ripe_colors: Dictionary = {
				"kambu": "#E8B944", "cholam": "#D99F38", "malli": "#F7F4E8",
				"nilakkadalai": "#7D9E3A", "thakkali": "#D93B2B", "vaazhai": "#E6CF2E",
				"nel": "#E3C54B", "karumbu": "#6FB84B"
			}
			pmat.albedo_color = Color(str(ripe_colors.get(crop_id, "#E8B944")))
			pmat.emission_enabled = true
			pmat.emission = pmat.albedo_color
			pmat.emission_energy_multiplier = 0.25
		else:
			pmat.albedo_color = Color("#3A7D2C")
		plant_mesh.set_surface_override_material(0, pmat)
