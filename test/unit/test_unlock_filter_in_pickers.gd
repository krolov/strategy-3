extends GutTest

## Phase 6 06-05 Task 3: tests for D-U-04 picker rewire.
## Asserts unlockable_* ids never leak into reward / shop / treasure pools
## when MetaData.unlocked_cards / unlocked_relics are empty.
##
## Direct integration tests of the scene .gd files via instantiation would require
## @onready node refs that are nil in unit context. Tests target the underlying
## contract (the get_unlocked_pool() source) plus FileAccess-based grep guards
## that fail if a future regression reintroduces get_all_ids() at a picker site.

func before_each() -> void:
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []

func after_each() -> void:
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []

func test_reward_pool_excludes_unlockables_when_none_unlocked() -> void:
	## RewardScene reads CardRegistry.get_unlocked_pool() directly (06-05 Task 1).
	var pool: Array = CardRegistry.get_unlocked_pool()
	assert_eq(pool.size(), 8)
	for c in pool:
		assert_false((c as CardData).id.begins_with("unlockable_"))

func test_shop_card_pool_excludes_unlockables_when_none_unlocked() -> void:
	var pool: Array = CardRegistry.get_unlocked_pool()
	assert_eq(pool.size(), 8)
	for c in pool:
		assert_false((c as CardData).id.begins_with("unlockable_"))

func test_shop_relic_pool_excludes_unlockables_when_none_unlocked() -> void:
	var pool: Array = RelicRegistry.get_unlocked_pool()
	assert_eq(pool.size(), 10)
	for r in pool:
		assert_false((r as RelicData).id.begins_with("unlockable_"))

func test_treasure_loot_excludes_unlockables_when_none_unlocked() -> void:
	## DungeonScene._assign_enemy_ids reads CardRegistry.get_unlocked_pool() (06-05 Task 1).
	var pool: Array = CardRegistry.get_unlocked_pool()
	for c in pool:
		assert_false((c as CardData).id.begins_with("unlockable_"))

func test_reward_scene_does_not_call_get_all_ids() -> void:
	var file := FileAccess.open("res://scenes/reward/reward_scene.gd", FileAccess.READ)
	assert_not_null(file, "reward_scene.gd must be readable")
	var contents := file.get_as_text()
	file.close()
	assert_false(contents.contains("CardRegistry.get_all_ids()"), "reward_scene must use get_unlocked_pool, not get_all_ids")

func test_shop_scene_does_not_call_get_all_ids() -> void:
	var file := FileAccess.open("res://scenes/shop/shop_scene.gd", FileAccess.READ)
	assert_not_null(file)
	var contents := file.get_as_text()
	file.close()
	assert_false(contents.contains("CardRegistry.get_all_ids()"))
	assert_false(contents.contains("RelicRegistry.get_all_ids()"))

func test_dungeon_scene_does_not_call_card_get_all_ids() -> void:
	var file := FileAccess.open("res://scenes/dungeon/dungeon_scene.gd", FileAccess.READ)
	assert_not_null(file)
	var contents := file.get_as_text()
	file.close()
	assert_false(contents.contains("CardRegistry.get_all_ids()"))
