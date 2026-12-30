class_name MinimapRadar
extends Control

@export var player_body: CharacterBody3D
@export var enemies_group: String = "stealth_enemies"
@export var npcs_group: String = "village_npcs"
@export var quest_target: Node3D
@export var zone_label: Label
@export var world_radius_m: float = 38.0
@export var cone_segments: int = 8

var noise_radius_m: float = 6.0

const COLOR_CALM := Color(0.95, 0.95, 0.95, 0.24)
const COLOR_SUSPICIOUS := Color(0.98, 0.80, 0.16, 0.34)
const COLOR_ALERT := Color(0.90, 0.24, 0.18, 0.44)

func _process(_delta: float) -> void:
	if player_body != null:
		var flat_speed: float = Vector2(player_body.velocity.x, player_body.velocity.z).length()
		noise_radius_m = (2.0 if flat_speed < 0.2 else lerpf(4.0, 12.0, clampf(flat_speed / 6.5, 0.0, 1.0))) * TimeManager.get_noise_multiplier()
	queue_redraw()

func set_zone_name(text_name: String) -> void:
	if zone_label != null:
		zone_label.text = text_name

func _draw() -> void:
	if player_body == null:
		return
	var center: Vector2 = size * 0.5
	var rad_px: float = minf(size.x, size.y) * 0.5 - 4.0
	var ppm: float = rad_px / maxf(world_radius_m, 1.0)
	draw_arc(center, rad_px * 0.5, 0.0, TAU, 32, Color(0.78, 0.62, 0.33, 0.18), 1.0)
	draw_arc(center, clampf(noise_radius_m * ppm, 4.0, rad_px), 0.0, TAU, 28, Color(0.90, 0.62, 0.24, 0.55), 1.6)
	for node in get_tree().get_nodes_in_group(enemies_group):
		if not (node is EnemyRowdyAI): continue
		var e := node as EnemyRowdyAI
		if e.state == EnemyRowdyAI.State.DEFEATED: continue
		var ep: Vector2 = _to_radar(e.global_position, center, ppm)
		var col: Color = COLOR_ALERT if e.alert_level == EnemyRowdyAI.AlertLevel.ALERT else (COLOR_SUSPICIOUS if e.alert_level == EnemyRowdyAI.AlertLevel.SUSPICIOUS else COLOR_CALM)
		var f3: Vector3 = -e.global_transform.basis.z
		var base_ang: float = atan2(f3.z, f3.x)
		var half_r: float = deg_to_rad(e.sight_angle_deg * 0.5)
		var v_px: float = e.sight_range * ppm * TimeManager.get_visibility_multiplier()
		var poly := PackedVector2Array([ep])
		for i in range(cone_segments + 1):
			var ang: float = lerpf(base_ang - half_r, base_ang + half_r, float(i) / float(cone_segments))
			poly.append(ep + Vector2(cos(ang), sin(ang)) * v_px)
		draw_colored_polygon(poly, col)
		if e.alert_level == EnemyRowdyAI.AlertLevel.ALERT:
			_draw_tri(ep, -PI * 0.5, 6.0, Color("#FF4D4D"))
		elif e.alert_level == EnemyRowdyAI.AlertLevel.SUSPICIOUS:
			draw_rect(Rect2(ep - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color("#FFD166"))
		else:
			draw_circle(ep, 3.5, Color("#E8E2D2"))
	for npc in get_tree().get_nodes_in_group(npcs_group):
		if npc is Node3D:
			var np: Vector2 = _to_radar((npc as Node3D).global_position, center, ppm)
			if np.distance_to(center) <= rad_px:
				draw_circle(np, 3.2, Color("#6BBF59"))
	if quest_target != null:
		var qp: Vector2 = _to_radar(quest_target.global_position, center, ppm)
		var off: Vector2 = (qp - center).limit_length(rad_px - 6.0)
		draw_circle(center + off, 5.0, Color("#FFD166"))
		draw_arc(center + off, 6.5, 0.0, TAU, 12, Color("#211B16"), 1.5)
	var pf: Vector3 = -player_body.global_transform.basis.z
	_draw_tri(center, atan2(pf.z, pf.x), 7.5, Color("#F5EFE0"))

func _to_radar(wp: Vector3, c: Vector2, ppm: float) -> Vector2:
	var d: Vector3 = wp - player_body.global_position
	return c + Vector2(d.x, d.z) * ppm

func _draw_tri(pos: Vector2, ang: float, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(cos(ang), sin(ang)) * r,
		pos + Vector2(cos(ang + 2.4), sin(ang + 2.4)) * (r * 0.8),
		pos + Vector2(cos(ang - 2.4), sin(ang - 2.4)) * (r * 0.8)
	]), col)
