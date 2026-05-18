extends Node

@onready var _new_game_btn: Button = $UI/VBox/NewGameButton

func _ready() -> void:
	## WR-06: defensive code connection in case .tscn editor wiring is lost during refactor.
	if not _new_game_btn.pressed.is_connected(_on_new_game_pressed):
		_new_game_btn.pressed.connect(_on_new_game_pressed)

func _on_new_game_pressed() -> void:
	RunData.reset_for_new_run()
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
