extends GutTest

## RED tests for Phase 3 plan 01 Task 1.
## Tests verify:
##   - GameState.pending_enemy field exists and is null by default
##   - EnemyData.phases field exists and is an empty Array by default
##
## These tests MUST fail before the fields are added (TDD RED gate).
## After adding the fields they MUST pass (TDD GREEN gate).

func test_gamestate_has_pending_enemy_field() -> void:
	## GameState.pending_enemy must exist and default to null.
	assert_true("pending_enemy" in GameState, "GameState must have pending_enemy field")
	assert_null(GameState.pending_enemy, "GameState.pending_enemy must default to null")

func test_gamestate_pending_enemy_accepts_enemy_data() -> void:
	## Must accept EnemyData assignment (type-safe).
	var enemy := EnemyData.new()
	enemy.enemy_name = "Test"
	GameState.pending_enemy = enemy
	assert_eq(GameState.pending_enemy.enemy_name, "Test",
		"GameState.pending_enemy must accept EnemyData assignment")
	## Clean up — consume-once pattern.
	GameState.pending_enemy = null

func test_enemy_data_has_phases_field() -> void:
	## EnemyData.phases must exist and default to empty Array.
	var enemy := EnemyData.new()
	assert_true("phases" in enemy, "EnemyData must have phases field")
	assert_true(enemy.phases is Array, "EnemyData.phases must be an Array")
	assert_eq(enemy.phases.size(), 0, "EnemyData.phases must default to empty array")

func test_enemy_data_phases_accepts_boss_format() -> void:
	## phases Array must accept the boss format: [{cycle: Array, hp_threshold: float}]
	var enemy := EnemyData.new()
	enemy.phases = [
		{"cycle": [{"type": "attack", "value": 8}], "hp_threshold": 0.5},
		{"cycle": [{"type": "attack", "value": 12}], "hp_threshold": 0.0}
	]
	assert_eq(enemy.phases.size(), 2, "EnemyData.phases must accept boss phase array")
	assert_eq(enemy.phases[1].get("hp_threshold", -1.0), 0.0,
		"Last phase entry must have hp_threshold 0.0")
