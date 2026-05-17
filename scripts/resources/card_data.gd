class_name CardData
extends Resource

## Card definition — loaded from .tres files in data/cards/.
## NEVER add a card directly to a deck. Always call .deep_duplicate() first (see below).

@export var id: String = ""
@export var card_name: String = ""
@export var cost: int = 1
@export var description: String = ""
@export var effects: Array[CardEffect] = []
@export var art: Texture2D

## Returns a new independent instance of this card.
## MUST be called every time a card is added to a deck.
##
## Rationale: Resource objects are shared references. If CombatScene modifies
## card.effects[0].amount directly, it mutates the base card definition for
## all future uses — including future runs. deep_duplicate() ensures isolation.
##
## Uses duplicate(true) (deep=true) — NOT duplicate() which is shallow and
## would share the effects Array between the original and the copy.
func deep_duplicate() -> CardData:
	return duplicate(true) as CardData
