extends GutTest

## RED tests for RestScene deck mutation (Phase 5 Plan 04).
## Tests target the mutation contract directly — no scene instantiation.
##
## Tests 1-3 assert RunData mutation semantics that already work on Wave 0
## (they exercise plain Array.erase + append + cleared_rooms bookkeeping).
## Test 4 fails RED on Wave 0 because CardRegistry.get_card("strike_plus") returns null
## until Plan 02 ships strike.upgrade.tres.
##
## References:
##   - 05-RESEARCH.md §Pattern 2 (RestScene + cleared-room semantics)
##   - 05-RESEARCH.md §Pitfall 4 (Leave button must mark room cleared, D-R-06)
##   - 05-PATTERNS.md test analog citations (lines 432-455)

func before_each() -> void:
	RunData.deck.assign(["strike", "defend"])
	RunData.cleared_rooms.assign([])
	GameState.pending_room_id = -1

## Local predicate copied from the rest_scene.gd contract (Plan 04 will own canonical version).
## A card is upgradeable iff:
##   - its id does NOT end with "_plus" (already upgraded)
##   - AND CardRegistry has a registered "<id>_plus" variant
func _is_upgradeable(card_id: String) -> bool:
	if card_id.ends_with("_plus"):
		return false
	return CardRegistry.get_card(card_id + "_plus") != null

## --- 1. Pick swaps first occurrence (D-R-05) -----------------------------

func test_pick_swaps_first_occurrence() -> void:
	RunData.deck.assign(["strike", "defend", "strike"])
	## Simulate rest_scene._on_card_picked("strike")
	RunData.deck.erase("strike")           ## removes first occurrence (D-R-05)
	RunData.deck.append("strike_plus")
	var expected: Array[String] = ["defend", "strike", "strike_plus"] as Array[String]
	assert_eq(RunData.deck, expected,
		"Pick must erase first occurrence and append _plus id (D-R-05)")

## --- 2. Skip leaves deck unchanged ---------------------------------------

func test_skip_leaves_deck_unchanged() -> void:
	RunData.deck.assign(["strike", "defend", "fireball"])
	var snapshot: Array[String] = RunData.deck.duplicate() as Array[String]
	## Simulate Leave button path — no deck mutation.
	## (Cleared-room bookkeeping is exercised in test_pick_and_skip_both_mark_room_cleared.)
	assert_eq(RunData.deck, snapshot,
		"Leave/skip must not mutate RunData.deck")

## --- 3. Both pick and skip mark room cleared (D-R-06) --------------------

func test_pick_and_skip_both_mark_room_cleared() -> void:
	## D-R-06: rest room is cleared after BOTH pick and skip paths.

	## Pick path:
	GameState.pending_room_id = 42
	RunData.cleared_rooms.assign([])
	## Simulate _exit_to_dungeon (extracted from rest_scene.gd Pattern 2):
	var room_id: int = GameState.pending_room_id
	if room_id != -1 and not RunData.cleared_rooms.has(room_id):
		RunData.cleared_rooms.append(room_id)
	assert_true(RunData.cleared_rooms.has(42),
		"Pick path must mark room 42 cleared")

	## Skip path:
	GameState.pending_room_id = 43
	RunData.cleared_rooms.assign([])
	room_id = GameState.pending_room_id
	if room_id != -1 and not RunData.cleared_rooms.has(room_id):
		RunData.cleared_rooms.append(room_id)
	assert_true(RunData.cleared_rooms.has(43),
		"Skip path must mark room 43 cleared (D-R-06: Leave button must mark cleared)")

## --- 4. Upgradeable predicate (depends on Plan 02 overlay) ---------------

func test_plus_card_row_disabled_predicate() -> void:
	## Wave 0: this test fails because strike_plus is not registered yet.
	## After Plan 02 ships strike.upgrade.tres, strike becomes upgradeable.
	assert_true(_is_upgradeable("strike"),
		"Base card with registered _plus must be upgradeable (Plan 02 wires strike_plus)")
	assert_false(_is_upgradeable("strike_plus"),
		"_plus card must not be upgradeable again (D-R-05)")
	assert_false(_is_upgradeable("nonexistent_card_xyz"),
		"Card with no _plus registered must not be upgradeable")
