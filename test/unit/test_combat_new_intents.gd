extends GutTest

## GUT tests for new enemy intent types and multi-phase boss logic (03-03 TDD).
## Tests use Dictionary stubs matching the CombatEntity.status_effects structure.
## Phase transition logic tested via helper functions that replicate combat_scene.gd logic.
##
## Headless tests: no scene tree required. All logic isolated via Dictionary stubs and
## inline replicas of the intent-handling match cases.
##
## Requirements: COMB-08, COMB-09

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

## Creates a status_effects dict — matches CombatEntity.status_effects layout.
func _make_status(block: int = 0, strength: int = 0, weakness: int = 0, vulnerability: int = 0) -> Dictionary:
	return {"block": block, "strength": strength, "weakness": weakness, "vulnerability": vulnerability}

## Creates a minimal entity dict stub.
func _make_entity(hp: int = 40, max_hp: int = 40, block: int = 0, strength: int = 0, weakness: int = 0, vulnerability: int = 0) -> Dictionary:
	return {
		"hp": hp,
		"max_hp": max_hp,
		"status_effects": _make_status(block, strength, weakness, vulnerability)
	}

## Replicates the take_damage logic from CombatEntity.take_damage() for Dictionary stub entities.
func _take_damage(entity: Dictionary, amount: int) -> void:
	var block: int = entity.status_effects.get("block", 0)
	var absorbed: int = mini(block, amount)
	entity.status_effects["block"] = block - absorbed
	entity["hp"] = maxi(0, entity["hp"] - (amount - absorbed))

## Replicates _execute_enemy_turn() match case logic for isolation testing.
## Returns true if the intent was handled, false if unknown type.
func _apply_intent(intent: Dictionary, enemy: Dictionary, player: Dictionary) -> bool:
	match intent.get("type", ""):
		"vulnerability":
			player.status_effects["vulnerability"] = (
				player.status_effects.get("vulnerability", 0) + intent.get("value", 0)
			)
			return true
		"strength_buff":
			enemy.status_effects["strength"] = (
				enemy.status_effects.get("strength", 0) + intent.get("value", 0)
			)
			return true
		"multi_attack":
			var hits: int = intent.get("hits", 1)
			var hit_dmg: int = intent.get("value", 0)
			for _h in range(hits):
				var dmg: int = CombatLogic.calculate_damage(
					hit_dmg, enemy, player)
				_take_damage(player, dmg)
			return true
		"attack_and_block":
			var base_dmg: int = intent.get("value", 0)
			var shield: int = intent.get("block_value", 0)
			var final_dmg: int = CombatLogic.calculate_damage(base_dmg, enemy, player)
			_take_damage(player, final_dmg)
			enemy.status_effects["block"] = (
				enemy.status_effects.get("block", 0) + shield
			)
			return true
		"telegraph":
			pass  # Zero damage — visual only
			return true
	return false

## Replicates _check_phase_transition() logic from combat_scene.gd.
## The threshold to check is phases[current_phase_index].hp_threshold — "when HP drops to this
## fraction, transition to the next phase." (Rule 1 fix: plan implementation code used
## phases[next_index].hp_threshold which would always read 0.0 for the boss and never fire.)
## Returns updated state dict: {"phase_index": int, "intent_index": int, "transitioning": bool}
func _check_phase_transition(
		enemy_data: EnemyData,
		enemy_hp: int,
		enemy_max_hp: int,
		current_phase_index: int,
		current_intent_index: int,
		already_transitioning: bool) -> Dictionary:
	var result := {
		"phase_index": current_phase_index,
		"intent_index": current_intent_index,
		"transitioning": already_transitioning
	}
	if enemy_data == null or enemy_data.phases.is_empty():
		return result
	if already_transitioning:
		return result  # Guard against double-fire (Pitfall 4)
	if current_phase_index >= enemy_data.phases.size() - 1:
		return result  # Already on final phase
	# Read threshold from CURRENT phase — it means "transition when HP drops to this fraction".
	# (phases[current_phase_index].hp_threshold, not phases[next_index].hp_threshold)
	var current_phase: Dictionary = enemy_data.phases[current_phase_index]
	var threshold: float = current_phase.get("hp_threshold", 0.0)
	var next_index: int = current_phase_index + 1
	if float(enemy_hp) / float(enemy_max_hp) <= threshold:
		result["phase_index"] = next_index
		result["intent_index"] = 0
		result["transitioning"] = true
	return result

## Replicates _get_current_intent() phase-aware logic from combat_scene.gd.
## Returns {intent, phase_index, intent_index, transitioning} after consuming telegraph if needed.
func _get_current_intent(
		enemy_data: EnemyData,
		phase_index: int,
		intent_index: int,
		transitioning: bool) -> Dictionary:
	var result := {
		"intent": {},
		"phase_index": phase_index,
		"intent_index": intent_index,
		"transitioning": transitioning
	}
	if transitioning:
		result["transitioning"] = false  # Consumed
		result["intent"] = {"type": "telegraph", "value": 0, "message": "Rage!"}
		return result
	if enemy_data == null:
		result["intent"] = {"type": "attack", "value": 6}
		return result
	# Multi-phase boss: use current phase cycle
	if not enemy_data.phases.is_empty() and phase_index < enemy_data.phases.size():
		var phase_cycle: Array = enemy_data.phases[phase_index].get("cycle", [])
		if not phase_cycle.is_empty():
			result["intent"] = phase_cycle[intent_index % phase_cycle.size()]
			return result
	# Regular enemy: use intent_cycle
	if enemy_data.intent_cycle.is_empty():
		result["intent"] = {"type": "attack", "value": 6}
		return result
	result["intent"] = enemy_data.intent_cycle[intent_index % enemy_data.intent_cycle.size()]
	return result

# ---------------------------------------------------------------------------
# Tests: vulnerability intent
# ---------------------------------------------------------------------------

func test_vulnerability_intent_increments_player_vulnerability() -> void:
	## Arrange
	var player := _make_entity(40, 40, 0, 0, 0, 0)
	var enemy := _make_entity()
	var intent := {"type": "vulnerability", "value": 2}
	## Act
	_apply_intent(intent, enemy, player)
	## Assert
	assert_eq(player.status_effects["vulnerability"], 2,
		"vulnerability intent must set player vulnerability to 2")

func test_vulnerability_intent_stacks_additively() -> void:
	var player := _make_entity(40, 40, 0, 0, 0, 1)
	var enemy := _make_entity()
	var intent := {"type": "vulnerability", "value": 2}
	_apply_intent(intent, enemy, player)
	assert_eq(player.status_effects["vulnerability"], 3,
		"vulnerability must stack: existing 1 + new 2 = 3")

# ---------------------------------------------------------------------------
# Tests: strength_buff intent
# ---------------------------------------------------------------------------

func test_strength_buff_intent_increments_enemy_strength() -> void:
	## Arrange
	var player := _make_entity()
	var enemy := _make_entity(40, 40, 0, 0, 0, 0)
	var intent := {"type": "strength_buff", "value": 3}
	## Act
	_apply_intent(intent, enemy, player)
	## Assert
	assert_eq(enemy.status_effects["strength"], 3,
		"strength_buff intent must set enemy strength to 3")

# ---------------------------------------------------------------------------
# Tests: multi_attack intent
# ---------------------------------------------------------------------------

func test_multi_attack_hits_N_times() -> void:
	## Arrange: player 40hp, no block; enemy no modifiers; 3 hits of 5 = 15 total
	var player := _make_entity(40, 40, 0, 0, 0, 0)
	var enemy := _make_entity(40, 40, 0, 0, 0, 0)
	var intent := {"type": "multi_attack", "hits": 3, "value": 5}
	## Act
	_apply_intent(intent, enemy, player)
	## Assert: 40 - 15 = 25
	assert_eq(player["hp"], 25,
		"multi_attack 3x5 on unblocked player must reduce HP by 15 total")

func test_multi_attack_each_hit_checked_separately() -> void:
	## Arrange: player has 4 block; 2 hits of 3 each.
	## Hit 1: CombatLogic.calculate_damage(3) = 3; block=4, absorbs 3, block becomes 1.
	## Hit 2: CombatLogic.calculate_damage(3) = 3; block=1, absorbs 1, player takes 2 damage.
	## Player starts at 40 hp, ends at 38.
	var player := _make_entity(40, 40, 4, 0, 0, 0)
	var enemy := _make_entity(40, 40, 0, 0, 0, 0)
	var intent := {"type": "multi_attack", "hits": 2, "value": 3}
	## Act
	_apply_intent(intent, enemy, player)
	## Assert: 40 - 2 = 38; block should be 0 after both hits
	assert_eq(player["hp"], 38,
		"second hit of multi_attack must deal 2 after block is depleted by first hit")
	assert_eq(player.status_effects["block"], 0,
		"block must be 0 after both multi_attack hits exhaust it")

# ---------------------------------------------------------------------------
# Tests: attack_and_block intent
# ---------------------------------------------------------------------------

func test_attack_and_block_deals_damage_and_adds_enemy_block() -> void:
	## Arrange: player at 40hp, no block; enemy no block; intent: 6 dmg + 8 block
	var player := _make_entity(40, 40, 0, 0, 0, 0)
	var enemy := _make_entity(40, 40, 0, 0, 0, 0)
	var intent := {"type": "attack_and_block", "value": 6, "block_value": 8}
	## Act
	_apply_intent(intent, enemy, player)
	## Assert
	assert_eq(player["hp"], 34,
		"attack_and_block must deal 6 damage to player")
	assert_eq(enemy.status_effects["block"], 8,
		"attack_and_block must add 8 block to enemy")

# ---------------------------------------------------------------------------
# Tests: telegraph intent
# ---------------------------------------------------------------------------

func test_telegraph_intent_deals_no_damage_and_no_status() -> void:
	## Arrange: player at 40hp, enemy at default; telegraph intent
	var player := _make_entity(40, 40, 0, 0, 0, 0)
	var enemy := _make_entity()
	var player_hp_before: int = player["hp"]
	var player_status_before: Dictionary = player.status_effects.duplicate()
	var intent := {"type": "telegraph", "value": 0, "message": "Rage!"}
	## Act
	_apply_intent(intent, enemy, player)
	## Assert: nothing changed
	assert_eq(player["hp"], player_hp_before,
		"telegraph intent must NOT deal damage")
	assert_eq(player.status_effects, player_status_before,
		"telegraph intent must NOT modify any status effects")

# ---------------------------------------------------------------------------
# Tests: phase transition
# ---------------------------------------------------------------------------

func _make_boss_enemy_data() -> EnemyData:
	## Creates EnemyData with 2 phases: phase 0 threshold 0.5, phase 1 threshold 0.0
	var ed := EnemyData.new()
	ed.enemy_name = "Test Boss"
	ed.max_hp = 60
	ed.intent_cycle = []
	ed.phases = [
		{
			"cycle": [{"type": "attack", "value": 8}],
			"hp_threshold": 0.5
		},
		{
			"cycle": [{"type": "attack", "value": 12}],
			"hp_threshold": 0.0
		}
	]
	return ed

func test_phase_transition_fires_at_threshold() -> void:
	## Arrange: boss max_hp=60, threshold=0.5 (30 hp). HP after 31 damage = 29 (below threshold).
	var boss := _make_boss_enemy_data()
	var enemy_hp := 29  # 60 - 31 = 29; 29/60 ~= 0.483 < 0.5
	var result := _check_phase_transition(boss, enemy_hp, 60, 0, 0, false)
	## Assert: phase transition fired
	assert_true(result["transitioning"],
		"_check_phase_transition must set transitioning=true when HP crosses below 0.5 threshold")
	assert_eq(result["phase_index"], 1,
		"phase_index must advance to 1 when threshold crossed")
	assert_eq(result["intent_index"], 0,
		"intent_index must reset to 0 on phase transition")

func test_phase_transition_does_not_fire_above_threshold() -> void:
	## Arrange: boss at exactly 50% (30/60 = 0.5). Threshold check is <=, so 0.5 <= 0.5 means it DOES fire.
	## The test name says "above threshold" — so test at 31/60 ~= 0.517 which is ABOVE threshold.
	var boss := _make_boss_enemy_data()
	var enemy_hp := 31  # 31/60 ~= 0.517 > 0.5 — NOT at or below threshold
	var result := _check_phase_transition(boss, enemy_hp, 60, 0, 0, false)
	## Assert: no transition
	assert_false(result["transitioning"],
		"_check_phase_transition must NOT fire when HP is still above 0.5 threshold")
	assert_eq(result["phase_index"], 0,
		"phase_index must stay at 0 when threshold not crossed")

func test_phase_transition_prevents_double_fire() -> void:
	## Arrange: _phase_transitioning already true (already transitioning)
	var boss := _make_boss_enemy_data()
	var enemy_hp := 20  # Well below threshold — would normally fire again
	## Act: call with already_transitioning=true
	var result := _check_phase_transition(boss, enemy_hp, 60, 0, 0, true)
	## Assert: guard prevents double-fire — transitioning stays true but phase_index unchanged
	assert_true(result["transitioning"],
		"transitioning flag must remain true (not reset) when guard fires")
	assert_eq(result["phase_index"], 0,
		"phase_index must NOT advance when already transitioning (double-fire guard)")

# ---------------------------------------------------------------------------
# Tests: _get_current_intent with phase awareness
# ---------------------------------------------------------------------------

func test_get_current_intent_returns_telegraph_when_transitioning() -> void:
	## Arrange: transitioning=true
	var boss := _make_boss_enemy_data()
	var result := _get_current_intent(boss, 0, 0, true)
	## Assert: returns telegraph
	assert_eq(result["intent"].get("type"), "telegraph",
		"_get_current_intent must return telegraph when _phase_transitioning is true")
	assert_false(result["transitioning"],
		"_get_current_intent must clear _phase_transitioning after returning telegraph")

func test_get_current_intent_uses_phase_cycle_after_transition() -> void:
	## Arrange: transitioning=false (telegraph already consumed), current_phase_index=1
	var boss := _make_boss_enemy_data()
	## After telegraph consumed: transitioning=false, phase_index=1, intent_index=0
	var result := _get_current_intent(boss, 1, 0, false)
	## Assert: returns phase 1 cycle[0] = {"type": "attack", "value": 12}
	assert_eq(result["intent"].get("type"), "attack",
		"_get_current_intent must return phase 1 cycle after telegraph consumed")
	assert_eq(result["intent"].get("value"), 12,
		"_get_current_intent must return phase 1 attack value of 12")
