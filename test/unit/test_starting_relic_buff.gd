extends GutTest

## Phase 6 06-05 Task 3: tests for D-B-03 buff_starting_relic consumer.
##
## The consumer lives in DungeonScene._ready (added in Task 2), but DungeonScene
## depends on @onready TileMapLayer nodes that are nil in unit-test context.
## We simulate the full guard chain here — including the helper body — so the
## logic is exercised end to end without instantiating the scene.

## Mirror of DungeonScene._ready()'s buff_starting_relic block + _grant_starting_relic().
func _simulate_starting_relic_check() -> void:
	if (MetaData.permanent_buffs.get("buff_starting_relic", false)
			and RunData.floor == 1
			and RunData.relics.is_empty()):
		var pool: Array = RelicRegistry.get_unlocked_pool()
		if pool.is_empty():
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = max(1, RunData.dungeon_seed + 7777)
		var picked: RelicData = pool[rng.randi_range(0, pool.size() - 1)]
		if picked != null:
			RunData.relics.append(picked.id)

func before_each() -> void:
	MetaData.permanent_buffs = {}
	MetaData.unlocked_relics = []
	RunData.relics = []
	RunData.floor = 1
	RunData.dungeon_seed = 42

func after_each() -> void:
	MetaData.permanent_buffs = {}
	MetaData.unlocked_relics = []
	RunData.relics = []
	RunData.floor = 1

func test_no_buff_does_not_grant_relic() -> void:
	MetaData.permanent_buffs = {}
	_simulate_starting_relic_check()
	assert_eq(RunData.relics.size(), 0)

func test_buff_with_empty_relics_grants_one() -> void:
	MetaData.permanent_buffs = {"buff_starting_relic": true}
	RunData.relics = []
	_simulate_starting_relic_check()
	assert_eq(RunData.relics.size(), 1)
	## Granted relic id is from the unlocked pool — must not be unlockable_ when no unlocks
	var granted: String = RunData.relics[0]
	assert_false(granted.begins_with("unlockable_"))

func test_buff_with_non_empty_relics_does_not_grant_second() -> void:
	MetaData.permanent_buffs = {"buff_starting_relic": true}
	RunData.relics = ["iron_plating"]
	_simulate_starting_relic_check()
	assert_eq(RunData.relics.size(), 1)
	assert_eq(RunData.relics[0], "iron_plating")

func test_buff_not_at_floor_1_does_not_grant() -> void:
	MetaData.permanent_buffs = {"buff_starting_relic": true}
	RunData.floor = 2
	RunData.relics = []
	_simulate_starting_relic_check()
	assert_eq(RunData.relics.size(), 0)
