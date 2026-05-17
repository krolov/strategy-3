class_name DamageEffect
extends CardEffect

## Deals damage to the target after applying Strength, Weakness, and Vulnerability modifiers.
## Routes through CombatLogic.calculate_damage() so the full status modifier pipeline is applied.

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("target") == null:
		push_error("DamageEffect.apply: context.target is null")
		return
	if context.get("caster") == null:
		push_error("DamageEffect.apply: context.caster is null")
		return
	var final_damage: int = CombatLogic.calculate_damage(
		amount,
		context.caster.as_dict(),
		context.target.as_dict()
	)
	context.target.take_damage(final_damage)
