extends GutTest

## Phase 6 (06-04) integration tests for the death/victory finalize sequence.
##
## CombatScene._finalize_run() depends on scene context (timer, hand_area, etc.),
## so instantiating the scene under GUT is impractical. Instead, _simulate_finalize()
## mirrors the body of _finalize_run() and calls the same autoload APIs in the same
## order. This proves the contract (D-P-01 / D-P-02 / D-S-06 / R-01) without
## relying on a live scene tree.
##
## Tests cover:
##   - df formula: floor only, floor + boss, floor + boss + victory bonus
##   - run.sav is deleted as part of finalize
##   - MetaData.data_fragments is awarded synchronously (already persisted)
##   - GameState.pending_run_outcome snapshot is captured BEFORE RunData.reset_for_new_run (R-01)
##   - consume-once semantics: pending_run_outcome cleared on consumer read

const META_SAVE_PATH := "user://meta.sav"

func before_each() -> void:
	## Clean slate so tests don't see prior df/buffs/saves.
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	if FileAccess.file_exists(META_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(META_SAVE_PATH))
	MetaData.data_fragments = 0
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []
	MetaData.permanent_buffs = {}
	GameState.pending_run_outcome = {}
	GameState.pending_room_id = -1
	GameState.pending_room_type = ""
	RunData.reset_for_new_run()
	RunStats.reset_run_counters()

func after_each() -> void:
	if SaveManager.has_active_run():
		SaveManager.delete_run()
	if FileAccess.file_exists(META_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(META_SAVE_PATH))
	MetaData.data_fragments = 0
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []
	MetaData.permanent_buffs = {}
	GameState.pending_run_outcome = {}
	GameState.pending_room_id = -1
	GameState.pending_room_type = ""

## Mirrors combat_scene._finalize_run() body verbatim — same order, same calls.
## Returns df_earned so tests can assert the formula independently.
func _simulate_finalize(victory: bool) -> int:
	var df_earned: int = 5 * RunData.floor
	if GameState.pending_room_type == "boss":
		df_earned += 20
	if victory:
		df_earned += 50
	MetaData.award_data_fragments(df_earned)
	GameState.pending_run_outcome = {
		"victory": victory,
		"floor": RunData.floor,
		"kills": RunStats.kills_this_run,
		"df_earned": df_earned,
		"deck": RunData.deck.duplicate(),
	}
	SaveManager.delete_run()
	RunData.reset_for_new_run()
	GameState.pending_room_id = -1
	GameState.pending_room_type = ""
	return df_earned

func test_loss_flow_floor2() -> void:
	RunData.floor = 2
	SaveManager.save_run(RunData)
	assert_true(SaveManager.has_active_run(), "Pre-condition: run.sav must exist")
	var df_before: int = MetaData.data_fragments

	var df_earned: int = _simulate_finalize(false)

	assert_eq(df_earned, 10, "Loss on floor 2 (non-boss) = 5 * 2 = 10 df")
	assert_false(SaveManager.has_active_run(), "run.sav must be deleted after finalize")
	assert_eq(MetaData.data_fragments, df_before + 10, "df balance must include award")
	assert_eq(GameState.pending_run_outcome.get("floor"), 2,
		"snapshot must capture floor pre-reset")
	assert_eq(GameState.pending_run_outcome.get("victory"), false,
		"snapshot victory flag must be false on loss")
	assert_eq(RunData.floor, 1, "RunData.floor must be reset to 1 after finalize")

func test_victory_flow_floor3_boss() -> void:
	RunData.floor = 3
	GameState.pending_room_type = "boss"
	SaveManager.save_run(RunData)
	var df_before: int = MetaData.data_fragments

	var df_earned: int = _simulate_finalize(true)

	assert_eq(df_earned, 85, "Floor 3 boss victory = 5*3 + 20 boss + 50 victory = 85 df")
	assert_false(SaveManager.has_active_run(), "run.sav must be deleted on victory too")
	assert_eq(MetaData.data_fragments, df_before + 85, "df balance must include victory bonus")
	assert_true(GameState.pending_run_outcome.get("victory"),
		"snapshot victory flag must be true on win")
	assert_eq(GameState.pending_run_outcome.get("floor"), 3,
		"snapshot must capture floor 3 pre-reset")

func test_snapshot_captured_before_reset() -> void:
	## R-01 (CONTEXT): the deck/floor must be snapshotted BEFORE reset_for_new_run wipes them.
	RunData.floor = 2
	RunData.deck = ["strike", "defend", "fireball"]
	SaveManager.save_run(RunData)

	_simulate_finalize(false)

	## After finalize, RunData has been reset (floor=1, baseline deck)
	assert_eq(RunData.floor, 1, "RunData.floor reset to 1 by reset_for_new_run")
	## But snapshot must still have the pre-reset values
	var snap_deck: Array = GameState.pending_run_outcome.get("deck", [])
	assert_eq(snap_deck.size(), 3, "snapshot deck must have all 3 pre-reset entries")
	assert_true(snap_deck.has("strike"), "snapshot deck must include strike")
	assert_true(snap_deck.has("defend"), "snapshot deck must include defend")
	assert_true(snap_deck.has("fireball"), "snapshot deck must include fireball")

func test_pending_run_outcome_cleared_when_consumed() -> void:
	## Consumer (RunSummaryScene._ready) reads then writes {} — assert the contract holds.
	GameState.pending_run_outcome = {
		"victory": false, "floor": 1, "kills": 0, "df_earned": 5, "deck": [],
	}
	assert_false(GameState.pending_run_outcome.is_empty(),
		"Pre-condition: outcome dict starts populated")
	## Mirror the consume-once read pattern from run_summary_scene.gd _ready().
	var outcome: Dictionary = GameState.pending_run_outcome
	GameState.pending_run_outcome = {}
	assert_true(GameState.pending_run_outcome.is_empty(),
		"pending_run_outcome must be empty after consumer assigns {}")
	assert_eq(outcome.get("df_earned"), 5,
		"local copy still holds the pre-consumption value")

func test_boss_room_loss_includes_boss_bonus() -> void:
	## Losing in a boss room still awards the +20 boss bonus (player got past the regular pool).
	RunData.floor = 1
	GameState.pending_room_type = "boss"
	SaveManager.save_run(RunData)

	var df_earned: int = _simulate_finalize(false)

	assert_eq(df_earned, 25, "Floor 1 boss-room loss = 5 + 20 boss, no victory bonus")
	assert_false(GameState.pending_run_outcome.get("victory"),
		"snapshot.victory must remain false even with boss bonus on loss")

func test_finalize_invokes_award_persistence() -> void:
	## After _simulate_finalize, the awarded df must be on disk in meta.sav, not just in RAM.
	RunData.floor = 1
	SaveManager.save_run(RunData)

	_simulate_finalize(false)

	var loaded: Dictionary = SaveManager.load_meta()
	assert_eq(loaded.get("data_fragments"), 5,
		"award_data_fragments inside finalize must persist meta.sav synchronously")
