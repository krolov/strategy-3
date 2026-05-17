extends GutTest

## GUT tests for BlockEffect and StrengthEffect (caster-targeted status effects).
## Tests run without a scene tree — uses inner stub class for entity simulation.

## Minimal stub to receive status_effects writes.
## Mirrors the entity status_effects Dictionary structure from RESEARCH.md Pattern 3.
class StubCaster:
	var status_effects: Dictionary = {
		"block": 0,
		"strength": 0,
		"weakness": 0,
		"vulnerability": 0
	}

# ---- BlockEffect tests ----

func test_block_effect_adds_amount_to_caster_block() -> void:
	## Arrange
	var effect := BlockEffect.new()
	effect.amount = 5
	var caster := StubCaster.new()
	var context := { "caster": caster, "target": null }

	## Act
	effect.apply(context)

	## Assert
	assert_eq(caster.status_effects["block"], 5, "apply() must add amount to caster.status_effects['block']")

func test_block_effect_stacks_additively() -> void:
	## Verify that applying BlockEffect twice accumulates the counters
	var effect := BlockEffect.new()
	effect.amount = 3
	var caster := StubCaster.new()
	caster.status_effects["block"] = 4  # pre-existing block
	var context := { "caster": caster, "target": null }

	## Act
	effect.apply(context)

	## Assert
	assert_eq(caster.status_effects["block"], 7, "BlockEffect must stack additively with existing block")

func test_block_effect_with_null_caster_pushes_error() -> void:
	## Null-guard: context.caster == null must push_error and not crash
	var effect := BlockEffect.new()
	effect.amount = 5
	var context := { "caster": null, "target": null }

	## Act
	effect.apply(context)

	## One push_error is expected — null-guard fires and returns
	assert_push_error_count(1, "apply() with null caster must push_error exactly once")

func test_block_effect_does_not_write_to_target() -> void:
	## Block is self-defense — it must NOT modify context.target
	var effect := BlockEffect.new()
	effect.amount = 5
	var caster := StubCaster.new()
	var target := StubCaster.new()  # target has its own status_effects
	var context := { "caster": caster, "target": target }

	## Act
	effect.apply(context)

	## Assert — target.status_effects["block"] must remain 0
	assert_eq(target.status_effects["block"], 0, "BlockEffect must not write to context.target")

# ---- StrengthEffect tests ----

func test_strength_effect_adds_amount_to_caster_strength() -> void:
	## Arrange
	var effect := StrengthEffect.new()
	effect.amount = 2
	var caster := StubCaster.new()
	var context := { "caster": caster, "target": null }

	## Act
	effect.apply(context)

	## Assert
	assert_eq(caster.status_effects["strength"], 2, "apply() must add amount to caster.status_effects['strength']")

func test_strength_effect_stacks_additively() -> void:
	## Verify that applying StrengthEffect twice accumulates the counters
	var effect := StrengthEffect.new()
	effect.amount = 3
	var caster := StubCaster.new()
	caster.status_effects["strength"] = 2  # pre-existing strength
	var context := { "caster": caster, "target": null }

	## Act
	effect.apply(context)

	## Assert
	assert_eq(caster.status_effects["strength"], 5, "StrengthEffect must stack additively with existing strength")

func test_strength_effect_with_null_caster_pushes_error() -> void:
	## Null-guard: context.caster == null must push_error and not crash
	var effect := StrengthEffect.new()
	effect.amount = 2
	var context := { "caster": null, "target": null }

	## Act
	effect.apply(context)

	## One push_error is expected — null-guard fires and returns
	assert_push_error_count(1, "apply() with null caster must push_error exactly once")
