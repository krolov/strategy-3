extends GutTest

## GUT tests for DamageEffect.apply(context) (FOUN-03).
## Uses a StubTarget inner class — no scene tree required.

## Minimal stub to receive take_damage() calls.
## Inner class pattern: no preload needed, no scene node required.
class StubTarget:
	var last_damage: int = 0
	func take_damage(amount: int) -> void:
		last_damage = amount

func test_apply_calls_take_damage_on_target() -> void:
	## Arrange
	var effect := DamageEffect.new()
	effect.amount = 7
	var target := StubTarget.new()
	var context := { "caster": null, "target": target }

	## Act
	effect.apply(context)

	## Assert
	assert_eq(
		target.last_damage,
		7,
		"apply() must call target.take_damage(amount) with the correct amount"
	)

func test_apply_uses_effect_amount_field() -> void:
	## Verify that different amount values produce different take_damage calls
	var effect := DamageEffect.new()
	effect.amount = 12
	var target := StubTarget.new()

	effect.apply({ "caster": null, "target": target })

	assert_eq(target.last_damage, 12, "apply() must use effect.amount, not a hardcoded value")

func test_apply_with_null_target_does_not_crash() -> void:
	## Verifies the null-guard in DamageEffect.apply():
	## context.target == null must push_error and return, NOT crash with a null reference.
	## GUT 9.x treats push_error() calls as unexpected errors by default.
	## assert_push_error_count(1) tells GUT that exactly ONE push_error is expected here,
	## converting what would be a failure into a passing assertion.
	var effect := DamageEffect.new()
	effect.amount = 3
	var context := { "caster": null, "target": null }

	## Act — if this crashes, DamageEffect is missing its null-guard
	effect.apply(context)

	## One push_error is expected — the null-guard fires, then returns without crashing
	assert_push_error_count(1, "apply() with null target must push_error exactly once")
