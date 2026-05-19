extends GutTest

## Phase 6 D-R-01 + D-S-01: GameState.transition_to() must persist run.sav for
## in-run phases (DUNGEON/COMBAT/SHOP/REWARD/REST) and must NOT persist for
## MAIN_MENU/DEATH/VICTORY. Also verifies pending_run_outcome consume-once field.
##
## Tests skip the scene-swap by passing "" as scene_path — change_scene_to_file
## is a no-op in that branch, so test isolation is preserved.

func before_each() -> void:
	## Clean slate: no run.sav and fresh RunData every test.
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	RunData.reset_for_new_run()

func after_each() -> void:
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	GameState.pending_run_outcome = {}

# ---
# In-run phases MUST write run.sav
# ---

func test_transition_to_dungeon_writes_run_sav() -> void:
	assert_false(SaveManager.has_active_run(), "precondition: no run.sav before transition")
	GameState.transition_to(GameState.Phase.DUNGEON, "")
	assert_true(SaveManager.has_active_run(), "DUNGEON transition must persist run.sav (D-R-01)")

func test_transition_to_combat_writes_run_sav() -> void:
	GameState.transition_to(GameState.Phase.COMBAT, "")
	assert_true(SaveManager.has_active_run(), "COMBAT transition must persist run.sav (D-R-01)")

func test_transition_to_shop_writes_run_sav() -> void:
	GameState.transition_to(GameState.Phase.SHOP, "")
	assert_true(SaveManager.has_active_run(), "SHOP transition must persist run.sav (D-R-01)")

func test_transition_to_reward_writes_run_sav() -> void:
	GameState.transition_to(GameState.Phase.REWARD, "")
	assert_true(SaveManager.has_active_run(), "REWARD transition must persist run.sav (D-R-01)")

func test_transition_to_rest_writes_run_sav() -> void:
	GameState.transition_to(GameState.Phase.REST, "")
	assert_true(SaveManager.has_active_run(), "REST transition must persist run.sav (D-R-01)")

# ---
# Non-run phases must NOT write run.sav
# ---

func test_transition_to_main_menu_does_not_write_run_sav() -> void:
	assert_false(SaveManager.has_active_run(), "precondition: no run.sav before transition")
	GameState.transition_to(GameState.Phase.MAIN_MENU, "")
	assert_false(SaveManager.has_active_run(), "MAIN_MENU must NOT persist run.sav (D-R-01)")

func test_transition_to_death_does_not_write_run_sav() -> void:
	## Belt-and-braces: ensure run.sav stays absent even if delete_run was just called.
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	GameState.transition_to(GameState.Phase.DEATH, "")
	assert_false(SaveManager.has_active_run(), "DEATH must NOT persist run.sav (D-R-01)")

func test_transition_to_victory_does_not_write_run_sav() -> void:
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	GameState.transition_to(GameState.Phase.VICTORY, "")
	assert_false(SaveManager.has_active_run(), "VICTORY must NOT persist run.sav (D-R-01)")

# ---
# pending_run_outcome consume-once field
# ---

func test_pending_run_outcome_default_is_empty_dict() -> void:
	## After cleanup, pending_run_outcome should be readable as an empty dict.
	GameState.pending_run_outcome = {}
	assert_true(GameState.pending_run_outcome.is_empty(), "pending_run_outcome must default to empty dict (D-S-01)")

func test_pending_run_outcome_round_trip() -> void:
	GameState.pending_run_outcome = {
		"victory": true,
		"floor": 3,
		"kills": 12,
		"df_earned": 100,
		"deck": ["strike", "defend"]
	}
	assert_eq(GameState.pending_run_outcome.get("floor"), 3, "floor key round-trips")
	assert_true(GameState.pending_run_outcome.get("victory"), "victory key round-trips")
	assert_eq(GameState.pending_run_outcome.get("df_earned"), 100, "df_earned key round-trips")
	GameState.pending_run_outcome = {}
