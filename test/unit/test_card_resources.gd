extends GutTest

## GUT tests for strike.tres and defend.tres card resources (CARD-02).
## Verifies that .tres files have correct field values and effect configurations.
## Phase 2 critical test: if CardRegistry.get_card("strike") returns wrong data,
## every Strike play in combat will deal wrong damage.

func test_strike_has_correct_id() -> void:
	## Arrange
	var strike: CardData = preload("res://data/cards/strike.tres")
	## Assert
	assert_eq(strike.id, "strike", "strike.tres must have id='strike'")

func test_strike_has_correct_cost() -> void:
	var strike: CardData = preload("res://data/cards/strike.tres")
	assert_eq(strike.cost, 1, "strike.tres must have cost=1 (D-03)")

func test_strike_has_non_empty_card_name() -> void:
	var strike: CardData = preload("res://data/cards/strike.tres")
	assert_false(strike.card_name.is_empty(), "strike.tres must have a non-empty card_name")

func test_strike_has_damage_effect_with_correct_amount() -> void:
	## Arrange
	var strike: CardData = preload("res://data/cards/strike.tres")
	## Assert — effects array must contain one DamageEffect with amount=6
	assert_false(strike.effects.is_empty(), "strike.tres must have at least one effect")
	var effect = strike.effects[0]
	assert_true(effect is DamageEffect, "strike.tres effects[0] must be a DamageEffect")
	assert_eq((effect as DamageEffect).amount, 6, "DamageEffect amount must be 6 (D-03)")

func test_defend_has_correct_id() -> void:
	var defend: CardData = preload("res://data/cards/defend.tres")
	assert_eq(defend.id, "defend", "defend.tres must have id='defend'")

func test_defend_has_correct_cost() -> void:
	var defend: CardData = preload("res://data/cards/defend.tres")
	assert_eq(defend.cost, 1, "defend.tres must have cost=1 (D-03)")

func test_defend_has_non_empty_card_name() -> void:
	var defend: CardData = preload("res://data/cards/defend.tres")
	assert_false(defend.card_name.is_empty(), "defend.tres must have a non-empty card_name")

func test_defend_has_block_effect_with_correct_amount() -> void:
	## Arrange
	var defend: CardData = preload("res://data/cards/defend.tres")
	## Assert — effects array must contain one BlockEffect with amount=5
	assert_false(defend.effects.is_empty(), "defend.tres must have at least one effect")
	var effect = defend.effects[0]
	assert_true(effect is BlockEffect, "defend.tres effects[0] must be a BlockEffect")
	assert_eq((effect as BlockEffect).amount, 5, "BlockEffect amount must be 5 (D-03)")

func test_strike_deep_duplicate_has_independent_effect() -> void:
	## Critical safety test: deep_duplicate() must not share effect instances.
	## If this fails, playing Strike in combat will permanently mutate the base card.
	var strike: CardData = preload("res://data/cards/strike.tres")
	var copy: CardData = strike.deep_duplicate()
	(copy.effects[0] as DamageEffect).amount = 999
	assert_eq(
		(strike.effects[0] as DamageEffect).amount,
		6,
		"Modifying copy.effects[0].amount must not affect the original strike.tres effect"
	)
