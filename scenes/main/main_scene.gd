extends Node

@onready var _new_game_btn: Button = $UI/VBox/NewGameButton

func _ready() -> void:
	## WR-06: defensive code connection in case .tscn editor wiring is lost during refactor.
	if not _new_game_btn.pressed.is_connected(_on_new_game_pressed):
		_new_game_btn.pressed.connect(_on_new_game_pressed)

func _on_new_game_pressed() -> void:
	RunData.reset_for_new_run()
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")

## Phase 6 D-R-06: synchronous check used by Phase 7 Continue button to enable/disable.
## No caching — read straight from disk so the answer is always current.
func has_active_run() -> bool:
	return SaveManager.has_active_run()

## Phase 6 D-R-05: pure routing helper extracted for testability.
## Returns {"phase": int, "scene_path": String}.
## - Empty data → sentinel {-1, ""} so caller can detect "no save" and abort.
## - last_phase == COMBAT → falls back to DUNGEON (combat mid-state cannot be resumed
##   because GameState.pending_enemy / pending_room_* are in-memory consume-once and
##   are not part of run.sav schema). Trade-off documented in 06-CONTEXT.md D-R-05.
## - Missing keys → DUNGEON defaults (defensive — handles legacy saves without these keys).
func _resolve_continue_routing(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {"phase": -1, "scene_path": ""}
	var phase_int: int = data.get("last_phase", int(GameState.Phase.DUNGEON))
	var scene_path: String = data.get("last_scene_path", "res://scenes/dungeon/dungeon_scene.tscn")
	if phase_int == int(GameState.Phase.COMBAT):
		phase_int = int(GameState.Phase.DUNGEON)
		scene_path = "res://scenes/dungeon/dungeon_scene.tscn"
	return {"phase": phase_int, "scene_path": scene_path}

## Phase 6 D-R-03: restore an active run on Continue button press.
## D-R-05 limitation: COMBAT cannot be resumed — see _resolve_continue_routing.
## Phase 7 (UI-01) will wire the Continue button widget to this handler.
func _on_continue_pressed() -> void:
	var data: Dictionary = SaveManager.load_run_with_routing()
	var routing: Dictionary = _resolve_continue_routing(data)
	if routing.get("phase", -1) == -1:
		return  ## No active run; UI layer (Phase 7) gates this button via has_active_run().
	RunData.populate_from_save(data)
	GameState.transition_to(routing["phase"] as GameState.Phase, routing["scene_path"])
