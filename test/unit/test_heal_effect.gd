extends GutTest

## GUT tests for HealEffect (CARD-01).
## Verifies HealEffect adds HP to caster, clamps at max_hp, and null-guards.
## Tests fail RED until scripts/resources/effects/heal_effect.gd is created (Wave 1).

class StubCaster:
	var hp: int = 10
	var max_hp: int = 30
	var status_effects: Dictionary = {
		"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0
	}

func test_heal_effect_adds_hp_to_caster() -> void:
	var script = load("res://scripts/resources/effects/heal_effect.gd")
	assert_not_null(script, "heal_effect.gd must exist at res://scripts/resources/effects/heal_effect.gd")
	if script == null:
		return
	var effect = script.new()
	effect.amount = 5
	var caster := StubCaster.new()
	caster.hp = 10
	caster.max_hp = 30
	var context := {"caster": caster, "target": null}
	effect.apply(context)
	assert_eq(caster.hp, 15, "HealEffect must add amount to caster.hp: 10 + 5 = 15")

func test_heal_effect_clamps_at_max_hp() -> void:
	var script = load("res://scripts/resources/effects/heal_effect.gd")
	assert_not_null(script, "heal_effect.gd must exist at res://scripts/resources/effects/heal_effect.gd")
	if script == null:
		return
	var effect = script.new()
	effect.amount = 50
	var caster := StubCaster.new()
	caster.hp = 25
	caster.max_hp = 30
	var context := {"caster": caster, "target": null}
	effect.apply(context)
	assert_eq(caster.hp, 30, "HealEffect must not exceed max_hp: mini(25+50, 30) = 30")

func test_heal_effect_with_null_caster_pushes_error() -> void:
	var script = load("res://scripts/resources/effects/heal_effect.gd")
	assert_not_null(script, "heal_effect.gd must exist at res://scripts/resources/effects/heal_effect.gd")
	if script == null:
		return
	var effect = script.new()
	effect.amount = 5
	var context := {"caster": null, "target": null}
	effect.apply(context)
	assert_push_error_count(1, "apply() with null caster must push_error exactly once")
