class_name SleepSpot
extends StaticBody3D

@export var player_combat: SilambamCombat

func get_interact_label() -> String:
	return "Thoongu (Next Morning)"

func interact(_player: Node3D) -> void:
	TimeManager.sleep_to_morning(6.0)
	if player_combat != null:
		player_combat.stamina = player_combat.max_stamina
		player_combat.stamina_changed.emit(player_combat.stamina, player_combat.max_stamina)
	GameState.save_requested.emit()
	GameState.emit_toast("Kaalai 6:00 AM — Saved!")
