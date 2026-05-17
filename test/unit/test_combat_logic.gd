extends GutTest

## GUT tests for CombatLogic static helpers (02-02 TDD).
## CombatLogic extends RefCounted — no scene tree required.
## EnemyData extends Resource — instantiated headlessly.

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _make_entity(hp: int = 40, block: int = 0, strength: int = 0,
		weakness: int = 0, vulnerability: int = 0) -> Dictionary:
	return {
		"hp": hp,
		"max_hp": hp,
		"status_effects": {
			"block": block,
			"strength": strength,
			"weakness": weakness,
			"vulnerability": vulnerability
		}
	}

# ---------------------------------------------------------------------------
# EnemyData Resource
# ---------------------------------------------------------------------------

func test_enemy_data_has_enemy_name_field() -> void:
	var ed := EnemyData.new()
	ed.enemy_name = "Goblin"
	assert_eq(ed.enemy_name, "Goblin",
		"EnemyData must expose @export var enemy_name: String")

func test_enemy_data_default_max_hp_is_40() -> void:
	var ed := EnemyData.new()
	assert_eq(ed.max_hp, 40,
		"EnemyData.max_hp must default to 40 (D-09)")

func test_enemy_data_intent_cycle_is_array() -> void:
	var ed := EnemyData.new()
	assert_true(ed.intent_cycle is Array,
		"EnemyData.intent_cycle must be an Array")

func test_enemy_data_intent_cycle_supports_stub_entries() -> void:
	var ed := EnemyData.new()
	ed.intent_cycle = [
		{"type": "attack", "value": 6},
		{"type": "block",  "value": 5},
		{"type": "weakness", "value": 1}
	]
	assert_eq(ed.intent_cycle.size(), 3,
		"Stub enemy intent cycle must hold 3 entries (D-07/D-04)")
	assert_eq(ed.intent_cycle[0]["type"], "attack",
		"First intent must be attack")
	assert_eq(ed.intent_cycle[0]["value"], 6,
		"First intent value must be 6")

# ---------------------------------------------------------------------------
# CombatLogic.calculate_damage
# ---------------------------------------------------------------------------

func test_calculate_damage_base_only() -> void:
	var attacker := _make_entity()
	var defender := _make_entity()
	var result: int = CombatLogic.calculate_damage(6, attacker, defender)
	assert_eq(result, 6, "No modifiers: damage must equal base")

func test_calculate_damage_strength_adds_flat() -> void:
	var attacker := _make_entity(40, 0, 2)  # strength=2
	var defender := _make_entity()
	var result: int = CombatLogic.calculate_damage(6, attacker, defender)
	assert_eq(result, 8, "Strength 2 adds 2 flat: 6+2=8")

func test_calculate_damage_weakness_floors_75_percent() -> void:
	var attacker := _make_entity(40, 0, 0, 1)  # weakness=1
	var defender := _make_entity()
	var result: int = CombatLogic.calculate_damage(6, attacker, defender)
	# 6 * 0.75 = 4.5 → floor → 4
	assert_eq(result, 4, "Weakness: floor(6*0.75)=4")

func test_calculate_damage_vulnerability_ceils_150_percent() -> void:
	var attacker := _make_entity()
	var defender := _make_entity(40, 0, 0, 0, 1)  # vulnerability=1
	var result: int = CombatLogic.calculate_damage(6, attacker, defender)
	# 6 * 1.5 = 9.0 → ceil → 9
	assert_eq(result, 9, "Vulnerability: ceil(6*1.5)=9")

func test_calculate_damage_weakness_then_vulnerability() -> void:
	## Strength + Weakness → Vulnerability applied last (order matters)
	## base=6, weakness: floor(6*0.75)=4, vulnerability: ceil(4*1.5)=6
	var attacker := _make_entity(40, 0, 0, 1)   # weakness=1
	var defender := _make_entity(40, 0, 0, 0, 1) # vulnerability=1
	var result: int = CombatLogic.calculate_damage(6, attacker, defender)
	assert_eq(result, 6, "Weakness then Vulnerability: floor(6*0.75)=4, ceil(4*1.5)=6")

func test_calculate_damage_strength_and_weakness() -> void:
	## strength adds first, then weakness floor
	## base=6, strength=2 → 8, weakness: floor(8*0.75)=6
	var attacker := _make_entity(40, 0, 2, 1)  # strength=2, weakness=1
	var defender := _make_entity()
	var result: int = CombatLogic.calculate_damage(6, attacker, defender)
	assert_eq(result, 6, "Strength 2 then Weakness: floor((6+2)*0.75)=6")

# ---------------------------------------------------------------------------
# CombatLogic.apply_damage_to
# ---------------------------------------------------------------------------

func test_apply_damage_no_block_reduces_hp() -> void:
	var target := _make_entity(40, 0)  # no block
	CombatLogic.apply_damage_to(target, 10)
	assert_eq(target["hp"], 30, "10 damage, no block: hp 40→30")

func test_apply_damage_block_absorbs_partial() -> void:
	var target := _make_entity(40, 3)  # 3 block
	CombatLogic.apply_damage_to(target, 7)
	# absorbed=3, damage to hp=4
	assert_eq(target["hp"], 36, "Block 3 absorbs 3 of 7 dmg: hp=36")
	assert_eq(target["status_effects"]["block"], 0, "Block fully consumed: block=0")

func test_apply_damage_block_absorbs_full_damage() -> void:
	var target := _make_entity(40, 10)  # 10 block
	CombatLogic.apply_damage_to(target, 4)
	assert_eq(target["hp"], 40, "Block 10 absorbs all 4 dmg: hp unchanged")
	assert_eq(target["status_effects"]["block"], 6, "Remaining block=6 (10-4)")

func test_apply_damage_hp_floors_at_zero() -> void:
	var target := _make_entity(5, 0)  # 5 hp, no block
	CombatLogic.apply_damage_to(target, 100)
	assert_eq(target["hp"], 0, "HP cannot go below 0")

func test_apply_damage_block_decrements_by_absorbed_not_reset() -> void:
	## Block=8, damage=3 → absorbed=3, block remainder=5 (not reset to 0)
	var target := _make_entity(40, 8)
	CombatLogic.apply_damage_to(target, 3)
	assert_eq(target["status_effects"]["block"], 5,
		"Block must decrement by absorbed amount (8-3=5), not reset to 0")
	assert_eq(target["hp"], 40, "HP untouched when block fully covers damage")

# ---------------------------------------------------------------------------
# CombatLogic.build_draw_pile
# ---------------------------------------------------------------------------

func test_build_draw_pile_returns_same_size() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var deck := ["strike", "strike", "defend", "defend", "strike"]
	var pile: Array = CombatLogic.build_draw_pile(deck, rng)
	assert_eq(pile.size(), deck.size(), "build_draw_pile must return same number of cards")

func test_build_draw_pile_does_not_mutate_input() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var deck := ["strike", "defend", "strike"]
	var original_order := deck.duplicate()
	CombatLogic.build_draw_pile(deck, rng)
	assert_eq(deck, original_order, "build_draw_pile must NOT mutate the input array")

func test_build_draw_pile_same_seed_same_order() -> void:
	## Seeded RNG must produce deterministic results
	var deck := ["a", "b", "c", "d", "e"]
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = 12345
	var pile1: Array = CombatLogic.build_draw_pile(deck, rng1)

	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 12345
	var pile2: Array = CombatLogic.build_draw_pile(deck, rng2)

	assert_eq(pile1, pile2, "Same seed must produce identical draw pile order")

func test_build_draw_pile_contains_all_original_ids() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var deck := ["strike", "defend", "strike", "defend", "strike"]
	var pile: Array = CombatLogic.build_draw_pile(deck, rng)
	# Count occurrences of each card ID
	var strike_count := 0
	var defend_count := 0
	for id in pile:
		if id == "strike":
			strike_count += 1
		elif id == "defend":
			defend_count += 1
	assert_eq(strike_count, 3, "Must have 3 strikes in pile")
	assert_eq(defend_count, 2, "Must have 2 defends in pile")
