extends Node

## Card lookup by ID. Callers must null-check the return value.
## In Phase 1 this is a stub — no .tres files exist yet.
## Phase 8 calls register_card() for each card .tres at boot.
var _cards: Dictionary = {}  # id -> CardData

func register_card(card: CardData) -> void:
	_cards[card.id] = card

## Returns the CardData for the given ID, or null if not registered.
## ALWAYS call .deep_duplicate() on the result before adding to a deck (D-12).
func get_card(id: String) -> CardData:
	return _cards.get(id, null)
