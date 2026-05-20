extends Node

## Meta-progression data container. Pure data — no save/load methods (SaveManager owns I/O per D-04).
## Phase 6 (D-C-03..04, D-U-05, D-B-04): adds data_fragments currency + unlock/buff catalogs +
## synchronous mutation API. Each mutator calls SaveManager.save_meta(self) immediately after
## state change so meta.sav is always in sync.

var unlocked_cards: Array[String] = []
var unlocked_relics: Array[String] = []
var permanent_buffs: Dictionary = {}
var run_count: int = 0
var data_fragments: int = 0    ## Phase 6 D-C-03

## Phase 6 catalogs — IDs and costs are constants so Phase 7 UI can render shop screens.

const UNLOCK_CARD_COSTS: Dictionary = {
	"unlockable_card_01": 30,
	"unlockable_card_02": 30,
	"unlockable_card_03": 30,
	"unlockable_card_04": 30,
	"unlockable_card_05": 30,
	"unlockable_card_06": 30,
	"unlockable_card_07": 30,
	"unlockable_card_08": 30,
	"battle_stance": 30,
	"dual_wield": 30,
	"power_strike": 40,
	"iron_curtain": 30,
}

const UNLOCK_RELIC_COSTS: Dictionary = {
	"unlockable_relic_01": 60,
	"unlockable_relic_02": 60,
	"unlockable_relic_03": 60,
	"unlockable_relic_04": 60,
	"unlockable_relic_05": 60,
}

const BUFF_CATALOG: Dictionary = {
	"buff_max_hp_1":           {"description": "+2 Max HP",                 "cost": 100},
	"buff_starting_credits":   {"description": "+5 starting credits",       "cost": 100},
	"buff_starting_card_draw": {"description": "+1 starting draw",          "cost": 100},
	"buff_max_hp_2":           {"description": "+2 Max HP (tier 2)",        "cost": 100},
	"buff_starting_relic":     {"description": "+1 random starting relic",  "cost": 100},
}

## Populates fields from a saved Dictionary. Uses .get(key, default) for forward-compatibility.
func populate_from_save(data: Dictionary) -> void:
	unlocked_cards = data.get("unlocked_cards", [])
	unlocked_relics = data.get("unlocked_relics", [])
	permanent_buffs = data.get("permanent_buffs", {})
	run_count = data.get("run_count", 0)
	data_fragments = data.get("data_fragments", 0)    ## Phase 6 D-C-03

## Phase 6 D-C-04: synchronous persist on mutation. Mirrors ShopScene guard→deduct→persist order.
## Each mutator persists exactly once after state change (no double save_meta() calls per op).

func award_data_fragments(n: int) -> void:
	if n <= 0:
		return
	data_fragments += n
	SaveManager.save_meta(self)

func can_afford(cost: int) -> bool:
	return data_fragments >= cost

func spend(cost: int) -> bool:
	if not can_afford(cost):
		return false
	data_fragments -= cost
	SaveManager.save_meta(self)
	return true

## Phase 6 D-U-05: unlock card by id. Returns false if already unlocked, unknown id, or insufficient df.
## Inlines spend logic to keep one save_meta() call per operation (idempotent but avoids wasted I/O).
func unlock_card(id: String) -> bool:
	if unlocked_cards.has(id):
		return false
	if not UNLOCK_CARD_COSTS.has(id):
		return false
	var cost: int = UNLOCK_CARD_COSTS[id]
	if not can_afford(cost):
		return false
	data_fragments -= cost
	unlocked_cards.append(id)
	SaveManager.save_meta(self)
	return true

## Phase 6 D-U-05: mirror of unlock_card for relics.
func unlock_relic(id: String) -> bool:
	if unlocked_relics.has(id):
		return false
	if not UNLOCK_RELIC_COSTS.has(id):
		return false
	var cost: int = UNLOCK_RELIC_COSTS[id]
	if not can_afford(cost):
		return false
	data_fragments -= cost
	unlocked_relics.append(id)
	SaveManager.save_meta(self)
	return true

## Phase 6 D-B-04: purchase permanent buff. Returns false if unknown id, already owned, or insufficient df.
func purchase_buff(buff_id: String) -> bool:
	if not BUFF_CATALOG.has(buff_id):
		return false
	if permanent_buffs.get(buff_id, false):
		return false
	var cost: int = BUFF_CATALOG[buff_id]["cost"]
	if not can_afford(cost):
		return false
	data_fragments -= cost
	permanent_buffs[buff_id] = true
	SaveManager.save_meta(self)
	return true
