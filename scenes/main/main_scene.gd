extends Node

func _on_new_game_pressed() -> void:
	RunData.reset_for_new_run()
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
