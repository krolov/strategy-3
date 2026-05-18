extends GutTest

## Phase 4 GUT tests for the credits economy system.
## Covers: ECON-01 (credit award), ECON-02 (shop deduction), ECON-03 (card removal + guards),
##         CARD-04 (floor loot flag), CARD-03 (deep_duplicate adds to deck).
## Wave 0: Credit/deduction tests run against RunData directly (no scene needed).
##         Tests referencing RunData.credits will FAIL until Plan 02 renames RunData.gold.

func before_each() -> void:
	RunData.credits = 0
	RunData.deck.assign(["strike", "defend", "strike"])  ## 3-card test deck
	RunData.relics = []

func test_credit_award_increments_credits() -> void:
	RunData.credits += 25  ## simulates enemy drop of 25 cr
	assert_eq(RunData.credits, 25, "Credit award must increment RunData.credits")

func test_credit_award_accumulates_correctly() -> void:
	RunData.credits += 20
	RunData.credits += 15
	assert_eq(RunData.credits, 35, "Multiple credit awards must accumulate")

func test_shop_purchase_deducts_credits() -> void:
	RunData.credits = 100
	var price: int = 45
	assert_true(RunData.credits >= price, "Guard: must have enough credits before deduction")
	RunData.credits -= price
	assert_eq(RunData.credits, 55, "Shop purchase must deduct exact cost from RunData.credits")

func test_shop_cannot_go_negative() -> void:
	RunData.credits = 30
	var price: int = 45
	## Guard check -- this is what ShopScene must enforce
	assert_false(RunData.credits >= price, "Guard must block purchase when credits < price")

func test_card_removal_deducts_50_credits_and_shrinks_deck() -> void:
	RunData.credits = 100
	RunData.deck.assign(["strike", "defend", "strike"])
	## Simulate removal logic: deduct 50 cr, remove one card
	assert_true(RunData.deck.size() > 2, "Guard: deck must have more than 2 cards")
	assert_true(RunData.credits >= 50, "Guard: must have 50 cr")
	RunData.credits -= 50
	RunData.deck.erase("strike")  ## removes first occurrence
	assert_eq(RunData.credits, 50, "Card removal must deduct 50 cr")
	assert_eq(RunData.deck.size(), 2, "Deck must shrink by 1 after removal")

func test_card_removal_blocked_when_deck_too_small() -> void:
	RunData.deck.assign(["strike", "defend"])  ## exactly 2 cards
	## Guard check -- ShopScene must enforce this
	assert_false(RunData.deck.size() > 2, "Guard must block removal when deck has <= 2 cards")

func test_floor_loot_flag_set_means_loot_card_id_non_empty() -> void:
	## Simulate room dict with floor_loot set (as DungeonScene will produce)
	var room: Dictionary = {
		"type": "combat",
		"floor_loot": true,
		"loot_card_id": "defend"
	}
	assert_true(room["floor_loot"], "floor_loot must be true")
	assert_false(room.get("loot_card_id", "").is_empty(),
		"loot_card_id must be non-empty when floor_loot=true")

func test_deep_duplicate_adds_card_to_deck() -> void:
	var initial_size: int = RunData.deck.size()
	var card: CardData = CardRegistry.get_card("strike")
	assert_not_null(card, "CardRegistry must have 'strike'")
	var copy: CardData = card.deep_duplicate()
	assert_not_null(copy, "deep_duplicate() must return non-null")
	assert_ne(copy.get_instance_id(), card.get_instance_id(),
		"deep_duplicate must produce independent instance")
	RunData.deck.append(copy.id)
	assert_eq(RunData.deck.size(), initial_size + 1,
		"Appending card ID after deep_duplicate must grow deck by 1")
