extends GutTest

## GUT tests for CardData.deep_duplicate() (FOUN-02).
## These tests verify the primary structural safety guarantee of Phase 1:
## every card added to a deck is an independent instance that cannot be
## mutated by combat operations without affecting the base card definition.

func test_deep_duplicate_returns_different_instance() -> void:
	## Arrange
	var original := CardData.new()
	original.id = "strike"
	original.cost = 1

	## Act
	var copy := original.deep_duplicate()

	## Assert
	assert_not_null(copy, "deep_duplicate should not return null")
	assert_ne(
		original.get_instance_id(),
		copy.get_instance_id(),
		"deep_duplicate must return a NEW object with a different instance_id"
	)
	assert_eq(copy.id, "strike", "id field must be copied to the duplicate")
	assert_eq(copy.cost, 1, "cost field must be copied to the duplicate")

func test_deep_duplicate_effects_are_independent() -> void:
	## This is the critical test for the #1 structural pitfall:
	## a SHALLOW duplicate() would share the effects Array between original and copy.
	## Mutating an effect in combat would then permanently modify the base card.
	## deep_duplicate() calls duplicate(true) to break this sharing.

	## Arrange — original card with one DamageEffect
	var effect := DamageEffect.new()
	effect.amount = 5
	var original := CardData.new()
	original.effects.append(effect)

	## Act — duplicate and modify the copy's effect
	var copy := original.deep_duplicate()
	(copy.effects[0] as DamageEffect).amount = 99

	## Assert — original must be completely unaffected
	assert_eq(
		effect.amount,
		5,
		"Original effect.amount must be 5 after modifying the copy. " +
		"If this fails, deep_duplicate() is using shallow copy (duplicate() without true)"
	)
	assert_eq(
		(original.effects[0] as DamageEffect).amount,
		5,
		"original.effects[0].amount must still be 5 — effects arrays must be independent"
	)
