class_name DamageEffect
extends CardEffect

## Deals flat damage to the target. Phase 1 implementation: no status modifier checks.
## Strength/Weakness modifiers will be applied in Phase 2 by CombatScene before calling apply().

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("target") == null:
		push_error("DamageEffect.apply: context.target is null")
		return
	context.target.take_damage(amount)
