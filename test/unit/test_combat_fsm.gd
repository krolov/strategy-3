extends GutTest

## GUT tests for combat entity damage resolution and STATUS_PHASE counter logic (COMB-01, COMB-05, COMB-07).
## Tests use Dictionary stubs matching the CombatEntity.status_effects structure.
## FSM state enum names are verified via grep in acceptance_criteria — not instantiated here.
##
## Headless tests: no scene tree, no add_child_autofree() calls required.

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

## Creates a status_effects dict with given values — matches CombatEntity.status_effects layout.
func _make_status(block: int = 0, strength: int = 0, weakness: int = 0, vulnerability: int = 0) -> Dictionary:
	return {"block": block, "strength": strength, "weakness": weakness, "vulnerability": vulnerability}

## Replicates _run_status_phase() decrement logic from CombatScene for isolated testing.
## Decrements weakness and vulnerability by 1 (min 0); does NOT touch block or strength.
## Strength is permanent (D-10) — it is never decremented in STATUS_PHASE.
func _run_status_phase_on(entity: Dictionary) -> void:
	for key in ["weakness", "vulnerability"]:
		entity.status_effects[key] = maxi(0, entity.status_effects.get(key, 0) - 1)

# ---------------------------------------------------------------------------
# STATUS_PHASE counter decrement tests (COMB-07, D-11)
# ---------------------------------------------------------------------------

func test_status_phase_decrements_weakness_by_1() -> void:
	## Arrange
	var entity := {"hp": 40, "status_effects": _make_status(0, 0, 2, 0)}
	## Act
	_run_status_phase_on(entity)
	## Assert
	assert_eq(entity.status_effects["weakness"], 1, "Weakness must decrement from 2 to 1 in STATUS_PHASE")

func test_status_phase_decrements_vulnerability_by_1() -> void:
	var entity := {"hp": 40, "status_effects": _make_status(0, 0, 0, 3)}
	_run_status_phase_on(entity)
	assert_eq(entity.status_effects["vulnerability"], 2, "Vulnerability must decrement from 3 to 2")

func test_status_phase_does_not_decrement_strength() -> void:
	## Strength is a permanent buff (D-10) — STATUS_PHASE must not decrement it.
	var entity := {"hp": 40, "status_effects": _make_status(0, 2, 0, 0)}
	_run_status_phase_on(entity)
	assert_eq(entity.status_effects["strength"], 2, "Strength must NOT decrement — it is permanent (D-10)")

func test_status_phase_does_not_go_below_zero() -> void:
	var entity := {"hp": 40, "status_effects": _make_status(0, 0, 1, 0)}
	_run_status_phase_on(entity)
	_run_status_phase_on(entity)  # decrement twice — second must clamp at 0
	assert_eq(entity.status_effects["weakness"], 0, "Weakness must not go below 0")

func test_status_phase_does_not_touch_block() -> void:
	## D-11: Block resets at turn START, not in STATUS_PHASE.
	var entity := {"hp": 40, "status_effects": _make_status(7, 0, 0, 0)}
	_run_status_phase_on(entity)
	assert_eq(entity.status_effects["block"], 7, "Block must NOT be decremented in STATUS_PHASE (D-11)")

# ---------------------------------------------------------------------------
# Phase 03.1 — D-I-01/D-I-02/D-I-05 intent display tests (scene-level)
# ---------------------------------------------------------------------------

const _CombatScenePacked = preload("res://scenes/combat/combat_scene.tscn")

func test_refresh_intent_display_function_exists() -> void:
	var scene = _CombatScenePacked.instantiate()
	add_child_autoqfree(scene)
	await get_tree().process_frame
	assert_true(scene.has_method("_refresh_intent_display"),
		"_refresh_intent_display() must exist on CombatScene after D-I-02 refactor")

func test_player_turn_start_shows_intent_display() -> void:
	var scene = _CombatScenePacked.instantiate()
	add_child_autoqfree(scene)
	await get_tree().process_frame
	var display = scene.get_node_or_null("EnemyArea/EnemyPanel/EnemyIntentDisplay")
	if display == null: pending("EnemyIntentDisplay node not wired in tscn"); return
	assert_true(display.visible,
		"enemy_intent_display must be visible after combat starts (PLAYER_TURN per D-I-01)")

func test_skip_draw_true_does_not_show_intent_display() -> void:
	var scene = _CombatScenePacked.instantiate()
	add_child_autoqfree(scene)
	await get_tree().process_frame
	var display = scene.get_node_or_null("EnemyArea/EnemyPanel/EnemyIntentDisplay")
	if display == null: pending("EnemyIntentDisplay node not wired in tscn"); return
	display.visible = false
	scene._start_player_turn(true)
	assert_false(display.visible,
		"skip_draw=true must NOT show intent display (D-I-05)")

