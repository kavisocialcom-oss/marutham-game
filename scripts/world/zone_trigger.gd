class_name ZoneTrigger
extends Area3D

@export var zone_name: String = "Oor Maiyam"
@export var minimap: MinimapRadar
@export var zone_music: AudioManager.MusicMood = AudioManager.MusicMood.VILLAGE_BUSTLE

func _ready() -> void:
	body_entered.connect(_on_enter)

func _on_enter(body: Node3D) -> void:
	if not (body is KathirController):
		return
	if minimap != null:
		minimap.set_zone_name(zone_name)
	if get_node_or_null("/root/AudioManager") != null:
		AudioManager.set_music_mood(zone_music)
