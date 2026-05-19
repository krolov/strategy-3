extends GutTest

## Phase 6 06-02 Task 2: tests for CardRegistry/RelicRegistry.get_unlocked_pool().
## Additive policy (D-U-01): 8 base cards + 10 base relics always present.
## Unlockables (D-U-02): 8 cards / 5 relics, included only when MetaData.unlocked_* contains the id.

func before_each() -> void:
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []

func after_each() -> void:
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []

func test_card_pool_includes_only_base_when_no_unlocks() -> void:
	MetaData.unlocked_cards = []
	var pool: Array = CardRegistry.get_unlocked_pool()
	assert_eq(pool.size(), 8, "Pool must contain exactly 8 base cards when no unlockables are unlocked")
	for c in pool:
		assert_false((c as CardData).id.begins_with("unlockable_"),
			"No unlockable_* id may appear when MetaData.unlocked_cards is empty (got: " + (c as CardData).id + ")")

func test_card_pool_includes_unlocked_after_unlock() -> void:
	MetaData.unlocked_cards = ["unlockable_card_01"]
	var pool: Array = CardRegistry.get_unlocked_pool()
	var ids: Array = []
	for c in pool:
		ids.append((c as CardData).id)
	assert_eq(pool.size(), 9, "Pool must contain 8 base + 1 unlocked = 9 cards")
	assert_true(ids.has("unlockable_card_01"), "unlocked unlockable_card_01 must appear in pool")

func test_relic_pool_includes_only_base_when_no_unlocks() -> void:
	MetaData.unlocked_relics = []
	var pool: Array = RelicRegistry.get_unlocked_pool()
	assert_eq(pool.size(), 10, "Pool must contain exactly 10 base relics when no unlockables are unlocked")
	for r in pool:
		assert_false((r as RelicData).id.begins_with("unlockable_"),
			"No unlockable_* id may appear when MetaData.unlocked_relics is empty (got: " + (r as RelicData).id + ")")

func test_relic_pool_includes_unlocked_after_unlock() -> void:
	MetaData.unlocked_relics = ["unlockable_relic_01"]
	var pool: Array = RelicRegistry.get_unlocked_pool()
	var ids: Array = []
	for r in pool:
		ids.append((r as RelicData).id)
	assert_eq(pool.size(), 11, "Pool must contain 10 base + 1 unlocked = 11 relics")
	assert_true(ids.has("unlockable_relic_01"), "unlocked unlockable_relic_01 must appear in pool")
