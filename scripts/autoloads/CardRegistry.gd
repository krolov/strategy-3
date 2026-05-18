extends Node

## Card lookup by ID. Callers must null-check the return value.
## Phase 2 adds _ready() to preload strike.tres and defend.tres.
## Phase 8 calls register_card() for each card .tres at boot.
var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
	## Preload and register Phase 2 test deck cards at boot.
	## Phase 8 will expand this list to all 20-30 cards.
	var strike: CardData = load("res://data/cards/strike.tres")
	register_card(strike)
	var defend: CardData = load("res://data/cards/defend.tres")
	register_card(defend)

func register_card(card: CardData) -> void:
	_cards[card.id] = card

## Returns the CardData for the given ID, or null if not registered.
## ALWAYS call .deep_duplicate() on the result before adding to a deck (D-12).
func get_card(id: String) -> CardData:
	return _cards.get(id, null)

## Returns all registered card IDs. Used by RewardScene and ShopScene for pool selection.
## Phase 4 addition: CARD-03, CARD-04.
func get_all_ids() -> Array:
	return _cards.keys()
