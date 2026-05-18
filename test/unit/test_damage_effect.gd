extends GutTest

## GUT tests for DamageEffect.apply(context) (FOUN-03).
## Uses a StubTarget inner class — no scene tree required.

## Minimal stub to receive take_damage() calls.
class StubTarget:
	var last_damage: int = 0
	func take_damage(amount: int) -> void:
		last_damage = amount
	func as_dict() -> Dictionary:
		return {"status_effects": {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0}}

## Minimal caster stub — no status effects active, so calculate_damage returns base amount unchanged.
class StubCaster:
	func as_dict() -> Dictionary:
		return {"status_effects": {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0}}

func test_apply_calls_take_damage_on_target() -> void:
	var effect := DamageEffect.new()
	effect.amount = 7
	var target := StubTarget.new()
	var context := { "caster": StubCaster.new(), "target": target }

	effect.apply(context)

	assert_eq(
		target.last_damage,
		7,
		"apply() must call target.take_damage(amount) with the correct amount"
	)

func test_apply_uses_effect_amount_field() -> void:
	var effect := DamageEffect.new()
	effect.amount = 12
	var target := StubTarget.new()

	effect.apply({ "caster": StubCaster.new(), "target": target })

	assert_eq(target.last_damage, 12, "apply() must use effect.amount, not a hardcoded value")

func test_apply_with_null_target_does_not_crash() -> void:
	var effect := DamageEffect.new()
	effect.amount = 3
	var context := { "caster": StubCaster.new(), "target": null }

	effect.apply(context)

	assert_push_error_count(1, "apply() with null target must push_error exactly once")

func test_apply_with_null_caster_does_not_crash() -> void:
	var effect := DamageEffect.new()
	effect.amount = 3
	var context := { "caster": null, "target": StubTarget.new() }

	effect.apply(context)

	assert_push_error_count(1, "apply() with null caster must push_error exactly once")
