class_name CardEffect
extends Resource

## Abstract base for all card effects. Each effect type is a separate subclass.
## Do NOT add game logic here — subclasses implement apply() for each effect type.
## This is an open/closed design: new effects add new files, never edit this base.

## Override in subclasses. context must have keys "caster" and "target".
## caster: the entity playing the card (player entity in Phase 2)
## target: the entity being affected by the card
func apply(context: Dictionary) -> void:
	push_error("CardEffect.apply() not implemented in subclass: " + get_class())
