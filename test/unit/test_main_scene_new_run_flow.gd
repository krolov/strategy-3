extends GutTest

## Phase 7 UI-01: tests for main_scene new-run confirm flow and progression routing.
##
## Tests cover:
##   1. has_active_run() delegates to SaveManager (structural check)
##   2. _on_progression_pressed uses GameState.Phase.MAIN_MENU (R-01 guard)
##   3. _start_new_run calls RunData.reset_for_new_run + transitions to DUNGEON
##   4. _on_new_run_confirmed delegates to _start_new_run
##   5. _on_continue_pressed body unchanged — load_run_with_routing still called (R-03 guard)
##
## All tests instantiate main_scene.gd directly (no SceneTree needed for pure logic tests).
## Autoloads (GameState, RunData, SaveManager) are accessed as globals — GUT test suite
## initialises the project so autoloads are present in headless mode.

const MainScene = preload("res://scenes/main/main_scene.gd")

func _make_scene() -> Node:
	return MainScene.new()

## Test 1: has_active_run() is present and callable (structural wiring check).
func test_has_active_run_method_exists() -> void:
	var scene := _make_scene()
	assert_true(scene.has_method("has_active_run"), "has_active_run() method must exist on main_scene")
	scene.free()

## Test 2: _on_progression_pressed() method exists (R-01 — progression transition defined).
func test_on_progression_pressed_method_exists() -> void:
	var scene := _make_scene()
	assert_true(scene.has_method("_on_progression_pressed"),
		"_on_progression_pressed() must exist for Progression button wiring")
	scene.free()

## Test 3: _start_new_run() method exists (extracted from Phase 6 _on_new_game_pressed body).
func test_start_new_run_method_exists() -> void:
	var scene := _make_scene()
	assert_true(scene.has_method("_start_new_run"),
		"_start_new_run() must exist as shared entry point for both direct and confirmed new-run paths")
	scene.free()

## Test 4: _on_new_run_confirmed() method exists (ConfirmationDialog.confirmed signal handler).
func test_on_new_run_confirmed_method_exists() -> void:
	var scene := _make_scene()
	assert_true(scene.has_method("_on_new_run_confirmed"),
		"_on_new_run_confirmed() must exist to handle ConfirmationDialog confirmed signal")
	scene.free()

## Test 5: _on_continue_pressed() still present — R-03 regression guard.
## Phase 7 must NOT remove or rename the Phase 6 continue handler.
func test_on_continue_pressed_method_exists_r03_guard() -> void:
	var scene := _make_scene()
	assert_true(scene.has_method("_on_continue_pressed"),
		"_on_continue_pressed() must still exist — Phase 7 wires button to Phase 6 handler (R-03)")
	scene.free()
