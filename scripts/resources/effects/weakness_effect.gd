class_name WeaknessEffect
extends CardEffect

## Applies Weakness stacks to the target.
## Math: attacker with Weakness deals floor(damage * 0.75) — applied in CombatLogic, not here.
## This effect only sets the counter. CombatLogic reads it during damage calculation.

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("target") == null:
		push_error("WeaknessEffect.apply: context.target is null")
		return
	var target = context.target
	target.status_effects["weakness"] = target.status_effects.get("weakness", 0) + amount
