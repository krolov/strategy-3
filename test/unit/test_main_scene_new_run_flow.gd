extends GutTest

## Phase 7 UI-01: automated gate for main_scene new-run flow.
##
## Tests 1-2 verify the SaveManager state that gates ConfirmationDialog display.
## Tests 3-5 are smoke gates verifying main_scene.gd contains the required identifiers
## after Plan 02 executes. These tests START RED (identifiers absent before Plan 02).
##
## Run command: godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_main_scene_new_run_flow.gd

func before_each() -> void:
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	RunData.reset_for_new_run()

func after_each() -> void:
	if SaveManager.has_active_run():
		SaveManager.delete_run()

func test_has_active_run_false_when_no_save() -> void:
	assert_false(SaveManager.has_active_run(),
		"UI-01: has_active_run() must be false with no run.sav — Continue must be disabled")

func test_has_active_run_true_after_dungeon_transition() -> void:
	GameState.transition_to(GameState.Phase.DUNGEON, "")
	assert_true(SaveManager.has_active_run(),
		"UI-01: has_active_run() must be true after DUNGEON transition — ConfirmationDialog path active")
	SaveManager.delete_run()

func test_main_scene_contains_start_new_run() -> void:
	var file := FileAccess.open("res://scenes/main/main_scene.gd", FileAccess.READ)
	assert_not_null(file, "main_scene.gd must be readable")
	var contents := file.get_as_text()
	file.close()
	assert_true(contents.contains("_start_new_run"),
		"UI-01: main_scene.gd must contain func _start_new_run() (Plan 02 implementation gate)")

func test_main_scene_contains_on_new_run_confirmed() -> void:
	var file := FileAccess.open("res://scenes/main/main_scene.gd", FileAccess.READ)
	assert_not_null(file, "main_scene.gd must be readable")
	var contents := file.get_as_text()
	file.close()
	assert_true(contents.contains("_on_new_run_confirmed"),
		"UI-01: main_scene.gd must contain func _on_new_run_confirmed() (Plan 02 gate)")

func test_main_scene_contains_confirm_dialog_ref() -> void:
	var file := FileAccess.open("res://scenes/main/main_scene.gd", FileAccess.READ)
	assert_not_null(file, "main_scene.gd must be readable")
	var contents := file.get_as_text()
	file.close()
	assert_true(contents.contains("_confirm_dialog"),
		"UI-01: main_scene.gd must reference _confirm_dialog (Plan 02 gate)")
