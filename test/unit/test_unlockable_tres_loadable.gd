extends GutTest

## Phase 6 06-02 Task 4: smoke-test all 13 placeholder unlockable .tres files load correctly.
## A grep verify gate confirms files exist with the expected id string, but only
## ResourceLoader.load() catches ExtResource path typos, malformed script_class, or
## broken sub_resource definitions.

const CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
]

const RELIC_IDS: Array[String] = [
	"unlockable_relic_01", "unlockable_relic_02", "unlockable_relic_03",
	"unlockable_relic_04", "unlockable_relic_05",
]

func test_all_unlockable_cards_load() -> void:
	for cid in CARD_IDS:
		var path: String = "res://data/cards/%s.tres" % cid
		var res: Resource = ResourceLoader.load(path)
		assert_not_null(res, "Failed to load %s" % path)
		if res == null:
			continue
		assert_true(res is CardData, "%s is not a CardData (got %s)" % [path, res.get_class()])
		assert_eq((res as CardData).id, cid, "%s has wrong id" % path)

func test_all_unlockable_relics_load() -> void:
	for rid in RELIC_IDS:
		var path: String = "res://data/relics/%s.tres" % rid
		var res: Resource = ResourceLoader.load(path)
		assert_not_null(res, "Failed to load %s" % path)
		if res == null:
			continue
		assert_true(res is RelicData, "%s is not a RelicData (got %s)" % [path, res.get_class()])
		assert_eq((res as RelicData).id, rid, "%s has wrong id" % path)
