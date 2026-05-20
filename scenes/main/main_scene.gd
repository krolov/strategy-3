extends Node

## Phase 7 UI-01: extends Phase 6 main_scene with Continue + Progression buttons
## and ConfirmationDialog guard for destructive new-run action.
## Phase 6 functions (_on_continue_pressed, _resolve_continue_routing, has_active_run)
## are preserved verbatim — Phase 7 adds wiring only.

@onready var _new_game_btn: Button = $UI/VBox/NewGameButton
@onready var _continue_btn: Button = $UI/VBox/ContinueButton
@onready var _progression_btn: Button = $UI/VBox/ProgressionButton
@onready var _confirm_dialog: ConfirmationDialog = $UI/ConfirmationDialog

func _ready() -> void:
	## WR-06: defensive connections in case .tscn editor wiring is lost during refactor.
	if not _new_game_btn.pressed.is_connected(_on_new_game_pressed):
		_new_game_btn.pressed.connect(_on_new_game_pressed)
	if not _continue_btn.pressed.is_connected(_on_continue_pressed):
		_continue_btn.pressed.connect(_on_continue_pressed)
	if not _progression_btn.pressed.is_connected(_on_progression_pressed):
		_progression_btn.pressed.connect(_on_progression_pressed)
	if not _confirm_dialog.confirmed.is_connected(_on_new_run_confirmed):
		_confirm_dialog.confirmed.connect(_on_new_run_confirmed)
	## UI-01 D-M-02: Continue always visible; disabled when no active run.
	_continue_btn.disabled = not has_active_run()
	## UI-01 D-M-01: ConfirmationDialog text set here (not in .tscn) for changeability.
	_confirm_dialog.title = "Active Run Exists"
	_confirm_dialog.dialog_text = "Starting a new run will permanently lose your current progress. Continue?"
	_confirm_dialog.get_ok_button().text = "Start New Run"

## UI-01 D-M-01: guard new-run with ConfirmationDialog when active run exists.
func _on_new_game_pressed() -> void:
	if has_active_run():
		_confirm_dialog.popup_centered()
	else:
		_start_new_run()

## Called by ConfirmationDialog.confirmed signal (D-M-01).
func _on_new_run_confirmed() -> void:
	_start_new_run()

## Shared by both no-confirm and confirmed paths.
func _start_new_run() -> void:
	RunData.reset_for_new_run()
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")

## UI-01: Navigate to meta-progression screen.
## Uses MAIN_MENU phase per R-01 — MAIN_MENU is not in _IN_RUN_PHASES so save_run() is never called.
## Do NOT use a new Phase.PROGRESSION enum (see 07-CONTEXT.md R-01 and 07-RESEARCH.md R-01 Resolution).
func _on_progression_pressed() -> void:
	GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/progression/progression_scene.tscn")

## Phase 6 D-R-06: synchronous check used by Continue button disabled state.
## No caching — read straight from disk so the answer is always current.
func has_active_run() -> bool:
	return SaveManager.has_active_run()

## Phase 6 D-R-05: pure routing helper extracted for testability.
## Returns {"phase": int, "scene_path": String}.
## - Empty data → sentinel {-1, ""} so caller can detect "no save" and abort.
## - last_phase == COMBAT → falls back to DUNGEON (combat mid-state cannot be resumed).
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
## R-03: Do NOT modify this function.
func _on_continue_pressed() -> void:
	var data: Dictionary = SaveManager.load_run_with_routing()
	var routing: Dictionary = _resolve_continue_routing(data)
	if routing.get("phase", -1) == -1:
		return  ## No active run; UI layer gates this button via has_active_run().
	RunData.populate_from_save(data)
	GameState.transition_to(routing["phase"] as GameState.Phase, routing["scene_path"])
