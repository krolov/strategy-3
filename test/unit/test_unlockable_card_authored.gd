extends GutTest

## Verifies all 8 unlockable card stubs have been authored with real content (CARD-01).
## Phase 6 test_unlockable_tres_loadable.gd confirmed structural load; this confirms authoring.
## Tests fail RED until Wave 1 populates the stubs with real card designs.

const CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
]

func test_all_unlockable_cards_have_real_name() -> void:
	for cid in CARD_IDS:
		var path: String = "res://data/cards/%s.tres" % cid
		var card: CardData = load(path) as CardData
		assert_not_null(card, "Failed to load %s" % path)
		if card == null:
			continue
		assert_ne(card.card_name, "???", "%s still has placeholder card_name '???'" % cid)
		assert_false(card.card_name.is_empty(), "%s has empty card_name" % cid)

func test_all_unlockable_cards_have_real_description() -> void:
	for cid in CARD_IDS:
		var path: String = "res://data/cards/%s.tres" % cid
		var card: CardData = load(path) as CardData
		if card == null:
			continue
		assert_false(card.description.contains("Phase 8 will populate"),
			"%s still has stub description" % cid)

func test_all_unlockable_cards_have_at_least_one_effect() -> void:
	for cid in CARD_IDS:
		var path: String = "res://data/cards/%s.tres" % cid
		var card: CardData = load(path) as CardData
		if card == null:
			continue
		assert_false(card.effects.is_empty(), "%s must have at least one effect" % cid)
