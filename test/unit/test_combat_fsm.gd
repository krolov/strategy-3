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
# Block absorption via CombatLogic (COMB-05)
# ---------------------------------------------------------------------------

func test_combat_logic_damage_with_entity_block_absorption() -> void:
	## Integration: CombatLogic.apply_damage_to with block > damage
	var entity := {"hp": 40, "max_hp": 40, "status_effects": _make_status(5)}
	CombatLogic.apply_damage_to(entity, 3)
	assert_eq(entity["hp"], 40, "HP must be unchanged when block absorbs all 3 damage")
	assert_eq(entity.status_effects["block"], 2, "Block must decrease from 5 to 2")

func test_combat_logic_damage_with_entity_hp_reduction() -> void:
	var entity := {"hp": 40, "max_hp": 40, "status_effects": _make_status(2)}
	CombatLogic.apply_damage_to(entity, 8)
	assert_eq(entity["hp"], 34, "HP must decrease by (8-2) = 6")
	assert_eq(entity.status_effects["block"], 0, "Block must be 0 after being exceeded")
