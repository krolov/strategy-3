class_name BlockEffect
extends CardEffect

## Adds Block counter to the caster (the entity playing this card).
## Block absorbs incoming damage and resets at the start of the owner's turn.
## Asymmetry note: Block applies to CASTER, not target — opposite of DamageEffect.

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("caster") == null:
		push_error("BlockEffect.apply: context.caster is null")
		return
	var caster = context.caster
	caster.status_effects["block"] = caster.status_effects.get("block", 0) + amount
