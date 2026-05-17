class_name StrengthEffect
extends CardEffect

## Adds Strength counter to the caster.
## Strength adds +N damage to every attack the caster makes (N = counter value).
## Stacks additively. Does not expire via STATUS_PHASE (permanent buff per D-10).

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("caster") == null:
		push_error("StrengthEffect.apply: context.caster is null")
		return
	var caster = context.caster
	caster.status_effects["strength"] = caster.status_effects.get("strength", 0) + amount
