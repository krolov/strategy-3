# test/unit/test_save_manager.gd
extends GutTest

## GUT tests for the two-file save schema (FOUN-04).
## Verifies SaveManager read/write round-trips and forward-compatible loading.
## These tests use the actual autoloads (SaveManager, RunData, MetaData) which
## are registered in project.godot and available as global singletons during tests.

func after_each() -> void:
	## Clean up save files after every test to prevent cross-test contamination.
	## SaveManager.delete_run() and a manual meta delete ensure isolation.
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	## Clean up meta save manually since SaveManager has no delete_meta() in Phase 1.
	var meta_path := "user://meta.sav"
	if FileAccess.file_exists(meta_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(meta_path))
	## Phase 6: reset MetaData mutation state so tests don't bleed across files.
	MetaData.data_fragments = 0
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []
	MetaData.permanent_buffs = {}

# ---
# RunData round-trip tests
# ---

func test_save_run_and_load_run_preserves_all_fields() -> void:
	## Arrange — set non-default values for all 8 fields
	RunData.hp = 45
	RunData.max_hp = 80
	RunData.credits = 150
	RunData.floor = 2
	RunData.deck = ["strike", "defend", "bash"]
	RunData.relics = ["burning_blood"]
	RunData.dungeon_seed = 99999
	RunData.status_effects = {"strength": 3, "poison": 0}

	## Act
	SaveManager.save_run(RunData)
	var loaded := SaveManager.load_run()

	## Assert — every field must survive the round-trip
	assert_eq(loaded.get("hp"), 45, "hp must survive round-trip")
	assert_eq(loaded.get("max_hp"), 80, "max_hp must survive round-trip")
	assert_eq(loaded.get("credits"), 150, "credits must survive round-trip")
	assert_eq(loaded.get("floor"), 2, "floor must survive round-trip")
	assert_eq(loaded.get("deck"), ["strike", "defend", "bash"], "deck must survive round-trip")
	assert_eq(loaded.get("relics"), ["burning_blood"], "relics must survive round-trip")
	assert_eq(loaded.get("dungeon_seed"), 99999, "dungeon_seed must survive round-trip")
	assert_eq(loaded.get("status_effects"), {"strength": 3, "poison": 0}, "status_effects must survive round-trip")

func test_populate_from_save_applies_loaded_data_to_run_data() -> void:
	## Arrange
	RunData.hp = 20
	RunData.deck = ["strike"]
	SaveManager.save_run(RunData)
	RunData.hp = 0
	RunData.deck = []

	## Act — simulate loading a saved run
	var loaded := SaveManager.load_run()
	RunData.populate_from_save(loaded)

	## Assert
	assert_eq(RunData.hp, 20, "populate_from_save must restore hp")
	assert_eq(RunData.deck, ["strike"], "populate_from_save must restore deck")

func test_load_run_with_missing_status_effects_key_returns_safe_default() -> void:
	## Tests forward-compatibility: an older save file without "status_effects" key
	## must not crash; populate_from_save must use the {} default.
	## Arrange — write a dictionary that lacks status_effects (simulating an old save)
	var old_save_data := {
		"hp": 60,
		"max_hp": 80,
		"gold": 50,
		"floor": 1,
		"deck": [],
		"relics": [],
		"dungeon_seed": 42
		## status_effects intentionally absent
	}
	var file := FileAccess.open("user://run.sav", FileAccess.WRITE)
	assert_not_null(file, "Should be able to open run.sav for writing")
	file.store_var(old_save_data)
	file = null

	## Act
	var loaded := SaveManager.load_run()
	RunData.populate_from_save(loaded)

	## Assert
	assert_eq(RunData.status_effects, {}, "Missing status_effects key must default to empty Dictionary")
	assert_eq(RunData.hp, 60, "Other fields must load correctly from old-format save")

# ---
# MetaData round-trip tests
# ---

func test_save_meta_and_load_meta_preserves_all_fields() -> void:
	## Arrange
	MetaData.unlocked_cards = ["heavy_strike", "iron_wave"]
	MetaData.unlocked_relics = ["burning_blood"]
	MetaData.permanent_buffs = {"max_hp": 2}
	MetaData.run_count = 5

	## Act
	SaveManager.save_meta(MetaData)
	var loaded := SaveManager.load_meta()

	## Assert
	assert_eq(loaded.get("unlocked_cards"), ["heavy_strike", "iron_wave"], "unlocked_cards must survive round-trip")
	assert_eq(loaded.get("unlocked_relics"), ["burning_blood"], "unlocked_relics must survive round-trip")
	assert_eq(loaded.get("permanent_buffs"), {"max_hp": 2}, "permanent_buffs must survive round-trip")
	assert_eq(loaded.get("run_count"), 5, "run_count must survive round-trip")

# ---
# has_active_run / delete_run lifecycle tests
# ---

func test_has_active_run_false_when_no_save_exists() -> void:
	## Ensure no save file exists (after_each cleanup handles this between tests)
	assert_false(SaveManager.has_active_run(), "has_active_run must be false when no save file exists")

func test_has_active_run_true_after_save() -> void:
	RunData.hp = 80
	SaveManager.save_run(RunData)
	assert_true(SaveManager.has_active_run(), "has_active_run must be true after save_run()")

func test_delete_run_removes_save_file() -> void:
	## Arrange — create a save first
	RunData.hp = 80
	SaveManager.save_run(RunData)
	assert_true(SaveManager.has_active_run(), "precondition: save exists before delete")

	## Act
	SaveManager.delete_run()

	## Assert
	assert_false(SaveManager.has_active_run(), "has_active_run must be false after delete_run()")

func test_load_run_returns_empty_dict_when_no_save_exists() -> void:
	var result := SaveManager.load_run()
	assert_eq(result, {}, "load_run must return empty Dictionary when no save file exists")

# ---
# Phase 6 — extended save_run + save_meta schemas + load_run_with_routing
# ---

func test_save_run_writes_last_phase_and_path() -> void:
	GameState.current_phase = GameState.Phase.DUNGEON
	RunData.reset_for_new_run()
	SaveManager.save_run(RunData)
	var loaded := SaveManager.load_run()
	assert_eq(loaded.get("last_phase"), int(GameState.Phase.DUNGEON), "last_phase must equal current_phase int")
	assert_eq(loaded.get("last_scene_path"), "res://scenes/dungeon/dungeon_scene.tscn", "last_scene_path must map to dungeon scene for DUNGEON phase")

func test_save_meta_writes_data_fragments() -> void:
	MetaData.data_fragments = 99
	SaveManager.save_meta(MetaData)
	var loaded := SaveManager.load_meta()
	assert_eq(loaded.get("data_fragments"), 99, "data_fragments must survive save_meta/load_meta round-trip")

func test_load_run_with_routing_returns_empty_when_no_save() -> void:
	SaveManager.delete_run()
	var data: Dictionary = SaveManager.load_run_with_routing()
	assert_true(data.is_empty(), "load_run_with_routing must return empty Dictionary when no save exists")
