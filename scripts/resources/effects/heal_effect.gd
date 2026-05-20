class_name HealEffect
extends CardEffect

## Restores HP to the caster (the entity playing this card).
## Heals by amount, clamped to caster.max_hp. Cannot overheal.
## Context keys used: caster (required — must have hp and max_hp int fields).

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("caster") == null:
		push_error("HealEffect.apply: context.caster is null")
		return
	var caster = context.caster
	caster.hp = mini(caster.hp + amount, caster.max_hp)
