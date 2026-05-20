extends GutTest

## GUT tests for DrawEffect (CARD-01).
## Verifies DrawEffect calls draw_fn callable with correct amount and null-guards.
## Tests fail RED until scripts/resources/effects/draw_effect.gd is created (Wave 1).
## Note: uses Array[1] as capture holder because GDScript 4 lambdas capture int by value.

func test_draw_effect_calls_draw_fn_with_amount() -> void:
	var script = load("res://scripts/resources/effects/draw_effect.gd")
	assert_not_null(script, "draw_effect.gd must exist at res://scripts/resources/effects/draw_effect.gd")
	if script == null:
		return
	var effect = script.new()
	effect.amount = 2
	var drawn_count := [0]
	var draw_fn := func(count: int) -> void: drawn_count[0] = count
	var context := {"caster": null, "target": null, "draw_fn": draw_fn}
	effect.apply(context)
	assert_eq(drawn_count[0], 2, "apply() must call draw_fn with effect.amount (2)")

func test_draw_effect_calls_draw_fn_with_amount_one() -> void:
	var script = load("res://scripts/resources/effects/draw_effect.gd")
	assert_not_null(script, "draw_effect.gd must exist at res://scripts/resources/effects/draw_effect.gd")
	if script == null:
		return
	var effect = script.new()
	effect.amount = 1
	var drawn_count := [0]
	var draw_fn := func(count: int) -> void: drawn_count[0] = count
	var context := {"caster": null, "target": null, "draw_fn": draw_fn}
	effect.apply(context)
	assert_eq(drawn_count[0], 1, "apply() must call draw_fn with effect.amount (1)")

func test_draw_effect_with_missing_draw_fn_pushes_error() -> void:
	var script = load("res://scripts/resources/effects/draw_effect.gd")
	assert_not_null(script, "draw_effect.gd must exist at res://scripts/resources/effects/draw_effect.gd")
	if script == null:
		return
	var effect = script.new()
	effect.amount = 1
	var context := {"caster": null, "target": null}  ## no draw_fn key
	effect.apply(context)
	assert_push_error_count(1, "apply() with missing draw_fn must push_error exactly once")
