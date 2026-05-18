extends Node

## Card lookup by ID. Callers must null-check the return value.
## Phase 2 adds _ready() to preload strike.tres and defend.tres.
## Phase 4 adds 6 more cards for reward/shop pool variety. Phase 8 will expand to all 20-30 cards.
var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
	## Preload and register all cards at boot.
	## Phase 4 adds 6 more cards for reward/shop pool variety. Phase 8 will expand to all 20-30 cards.
	var strike: CardData = load("res://data/cards/strike.tres")
	register_card(strike)
	var defend: CardData = load("res://data/cards/defend.tres")
	register_card(defend)
	var fireball: CardData = load("res://data/cards/fireball.tres")
	register_card(fireball)
	var iron_wave: CardData = load("res://data/cards/iron_wave.tres")
	register_card(iron_wave)
	var quick_slash: CardData = load("res://data/cards/quick_slash.tres")
	register_card(quick_slash)
	var heavy_blow: CardData = load("res://data/cards/heavy_blow.tres")
	register_card(heavy_blow)
	var body_slam: CardData = load("res://data/cards/body_slam.tres")
	register_card(body_slam)
	var shrug_it_off: CardData = load("res://data/cards/shrug_it_off.tres")
	register_card(shrug_it_off)

func register_card(card: CardData) -> void:
	if card == null:
		push_error("CardRegistry.register_card(): received null CardData — check that the .tres path is correct")
		return
	_cards[card.id] = card

## Returns the CardData for the given ID, or null if not registered.
## ALWAYS call .deep_duplicate() on the result before adding to a deck (D-12).
func get_card(id: String) -> CardData:
	return _cards.get(id, null)

## Returns all registered card IDs. Used by RewardScene and ShopScene for pool selection.
## Phase 4 addition: CARD-03, CARD-04.
func get_all_ids() -> Array:
	return _cards.keys()
