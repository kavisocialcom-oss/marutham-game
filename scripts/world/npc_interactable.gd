class_name NpcInteractable
extends StaticBody3D

@export var npc_id: String = "vellaiyan"
@export var display_name: String = "Vellaiyan"
@export var dialogue_json_path: String = "res://data/dialogues_act1.json"
@export var start_node_id: String = ""
@export var dialogue_runner: DialogueRunner

func _ready() -> void:
	add_to_group("village_npcs")

func get_interact_label() -> String:
	return "Pesu (%s)" % display_name

func interact(_player: Node3D) -> void:
	if dialogue_runner != null and dialogue_runner.load_dialogue_file(dialogue_json_path):
		dialogue_runner.start_dialogue(start_node_id)
