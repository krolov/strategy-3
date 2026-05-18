extends GutTest

## GUT tests for enemy .tres data files (03-04 — COMB-08, COMB-09).
## Verifies that EnemyData class has the phases field and that the 6 .tres files
## (5 regular enemies + 1 boss) are correctly authored.
##
## RED phase: tests written before .tres files exist.
## Run: godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_enemy_data_phases.gd -gexit

func test_enemy_data_has_phases_field() -> void:
	var enemy: EnemyData = EnemyData.new()
	assert_true(enemy.phases is Array, "EnemyData.new().phases must be an Array (added by Plan 01)")

func test_regular_enemy_phases_is_empty() -> void:
	var goblin: EnemyData = load("res://data/enemies/goblin.tres")
	assert_not_null(goblin, "goblin.tres must load without error")
	assert_true(goblin.phases.is_empty(), "Regular enemy goblin.tres must have an empty phases array")

func test_boss_has_two_phases() -> void:
	var boss: EnemyData = load("res://data/enemies/dungeon_boss.tres")
	assert_not_null(boss, "dungeon_boss.tres must load without error")
	assert_eq(boss.phases.size(), 2, "Boss must have exactly 2 phases")

func test_boss_first_phase_threshold_is_50_percent() -> void:
	var boss: EnemyData = load("res://data/enemies/dungeon_boss.tres")
	assert_not_null(boss, "dungeon_boss.tres must load without error")
	assert_eq(boss.phases[0]["hp_threshold"], 0.5, "Boss phase 0 hp_threshold must be 0.5")

func test_boss_final_phase_threshold_is_zero() -> void:
	var boss: EnemyData = load("res://data/enemies/dungeon_boss.tres")
	assert_not_null(boss, "dungeon_boss.tres must load without error")
	assert_eq(boss.phases[1]["hp_threshold"], 0.0, "Boss final phase hp_threshold must be 0.0")

func test_all_five_enemy_files_load_without_error() -> void:
	var enemy_ids: Array = ["goblin", "orc_warrior", "witch", "shield_guard", "cursed_archer"]
	for enemy_id in enemy_ids:
		var enemy: EnemyData = load("res://data/enemies/" + enemy_id + ".tres")
		assert_not_null(enemy, enemy_id + ".tres must load without error")
		assert_true(
			enemy.enemy_name.length() > 0,
			enemy_id + ".tres must have a non-empty enemy_name"
		)

func test_regular_enemy_intent_cycle_is_not_empty() -> void:
	var enemy_ids: Array = ["goblin", "orc_warrior", "witch", "shield_guard", "cursed_archer"]
	for enemy_id in enemy_ids:
		var enemy: EnemyData = load("res://data/enemies/" + enemy_id + ".tres")
		assert_not_null(enemy, enemy_id + ".tres must load without error")
		assert_true(
			enemy.intent_cycle.size() > 0,
			enemy_id + ".tres must have a non-empty intent_cycle"
		)
