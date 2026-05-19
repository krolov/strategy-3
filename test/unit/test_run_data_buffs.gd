extends GutTest

## Phase 6 06-02 Task 1: tests for permanent-buff application inside RunData.reset_for_new_run().
## Covers D-B-03: buff_max_hp_1 (+2 HP), buff_max_hp_2 (+2 HP), buff_starting_credits (+5 cr).
## buff_starting_card_draw and buff_starting_relic are NOT applied here — wired in 06-04 / 06-05.

func before_each() -> void:
	MetaData.permanent_buffs = {}

func after_each() -> void:
	MetaData.permanent_buffs = {}
	RunData.reset_for_new_run()

func test_reset_applies_max_hp_buff_tier1() -> void:
	MetaData.permanent_buffs = {"buff_max_hp_1": true}
	RunData.reset_for_new_run()
	assert_eq(RunData.max_hp, 82, "buff_max_hp_1 must raise max_hp to 82 (80 + 2)")
	assert_eq(RunData.hp, 82, "hp must equal max_hp after reset")

func test_reset_applies_both_max_hp_buffs() -> void:
	MetaData.permanent_buffs = {"buff_max_hp_1": true, "buff_max_hp_2": true}
	RunData.reset_for_new_run()
	assert_eq(RunData.max_hp, 84, "buff_max_hp_1 + buff_max_hp_2 must yield 84 max_hp")
	assert_eq(RunData.hp, 84, "hp must equal max_hp after reset")

func test_reset_no_buffs_baseline() -> void:
	MetaData.permanent_buffs = {}
	RunData.reset_for_new_run()
	assert_eq(RunData.max_hp, 80, "baseline max_hp must be 80 when no buffs are set")
	assert_eq(RunData.credits, 0, "baseline credits must be 0 when no buffs are set")

func test_reset_applies_starting_credits_buff() -> void:
	MetaData.permanent_buffs = {"buff_starting_credits": true}
	RunData.reset_for_new_run()
	assert_eq(RunData.credits, 5, "buff_starting_credits must grant 5 starting credits")
