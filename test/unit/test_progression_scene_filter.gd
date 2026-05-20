extends GutTest

## Phase 7 UI-05: automated gate for progression_scene filtering, empty-state, and affordability.
##
## Tests 1-7 exercise MetaData API state logic directly — no Godot scene tree required.
## Tests 8-9 are smoke gates (RED until Plan 03 creates progression_scene.gd).
##
## Filter logic mirrors _build_cards_tab() in progression_scene.gd:
##   for each id in CARD_IDS: if unlocked_cards.has(id) -> skip
## These tests verify that underlying MetaData state produces the expected filter results.

const _CARD_IDS: Array = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08"
]
const _RELIC_IDS: Array = [
	"unlockable_relic_01", "unlockable_relic_02", "unlockable_relic_03",
	"unlockable_relic_04", "unlockable_relic_05"
]

func before_each() -> void:
	MetaData.data_fragments = 0
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []
	MetaData.permanent_buffs = {}

func after_each() -> void:
	MetaData.data_fragments = 0
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []
	MetaData.permanent_buffs = {}
	if SaveManager.has_active_run():
		SaveManager.delete_run()

func _count_unowned_cards() -> int:
	var count := 0
	for id in _CARD_IDS:
		if not MetaData.unlocked_cards.has(id):
			count += 1
	return count

func _count_unowned_buffs() -> int:
	var count := 0
	for id in MetaData.BUFF_CATALOG.keys():
		if not MetaData.permanent_buffs.get(id, false):
			count += 1
	return count

func test_filter_skips_owned_card() -> void:
	var owned: Array[String] = ["unlockable_card_01"]
	MetaData.unlocked_cards = owned
	assert_eq(_count_unowned_cards(), 7,
		"UI-05: Filter must skip owned unlockable_card_01 — 7 rows expected not 8")

func test_filter_shows_all_when_none_owned() -> void:
	MetaData.unlocked_cards = []
	assert_eq(_count_unowned_cards(), 8,
		"UI-05: Filter must show all 8 cards when none owned")

func test_empty_state_when_all_owned() -> void:
	## Assign all 8 card IDs individually to preserve Array[String] typed constraint.
	var all_cards: Array[String] = []
	for id in _CARD_IDS:
		all_cards.append(id)
	MetaData.unlocked_cards = all_cards
	assert_eq(_count_unowned_cards(), 0,
		"UI-05: Empty-state triggered when all 8 cards owned — count must be 0")

func test_affordability_zero_df() -> void:
	MetaData.data_fragments = 0
	assert_false(MetaData.can_afford(30),
		"UI-05: can_afford(30) must be false when data_fragments = 0 (Buy button disabled)")

func test_affordability_exact_df() -> void:
	MetaData.data_fragments = 30
	assert_true(MetaData.can_afford(30),
		"UI-05: can_afford(30) must be true when data_fragments = 30")
	assert_false(MetaData.can_afford(31),
		"UI-05: can_afford(31) must be false when data_fragments = 30")

func test_affordability_drops_after_purchase() -> void:
	MetaData.data_fragments = 30
	var result := MetaData.unlock_card("unlockable_card_01")
	assert_true(result, "unlock_card must return true when affordable")
	assert_false(MetaData.can_afford(30),
		"UI-05: After purchasing 30df card, can_afford(30) must be false (R-02 cross-tab gate)")

func test_buff_filter_skips_owned_buff() -> void:
	MetaData.permanent_buffs = {"buff_max_hp_1": true}
	assert_eq(_count_unowned_buffs(), 4,
		"UI-05: Buff tab filter must skip owned buff — 4 rows expected not 5")

func test_progression_scene_contains_build_cards_tab() -> void:
	var file := FileAccess.open("res://scenes/progression/progression_scene.gd", FileAccess.READ)
	assert_not_null(file,
		"UI-05: progression_scene.gd must exist at res://scenes/progression/ (Plan 03 gate)")
	if file == null:
		return
	var contents := file.get_as_text()
	file.close()
	assert_true(contents.contains("_build_cards_tab"),
		"UI-05: progression_scene.gd must contain func _build_cards_tab()")

func test_progression_scene_contains_refresh_affordability() -> void:
	var file := FileAccess.open("res://scenes/progression/progression_scene.gd", FileAccess.READ)
	assert_not_null(file,
		"UI-05: progression_scene.gd must exist (Plan 03 gate)")
	if file == null:
		return
	var contents := file.get_as_text()
	file.close()
	assert_true(contents.contains("_refresh_affordability"),
		"UI-05: progression_scene.gd must contain func _refresh_affordability() (R-02 gate)")
