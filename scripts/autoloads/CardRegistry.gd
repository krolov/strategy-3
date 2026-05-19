extends Node

## Card lookup by ID. Callers must null-check the return value.
## Phase 5 Plan 02: boot-time overlay assembly produces "<base_id>_plus" variants
## from <id>.upgrade.tres (D-U-01..05). Sentinel contract per RESEARCH §Pattern 1:
##   - card_name == ""         -> inherit base
##   - cost == -1              -> inherit base (sentinel MUST be -1; 0 is a legitimate value)
##   - description == ""       -> inherit base
##   - effects.is_empty()      -> inherit base effects
##   - effects non-empty       -> wholesale replace (no element-wise merge)
##   - art == null             -> inherit base
const BASE_CARD_IDS: Array[String] = [
	"strike", "defend", "fireball", "iron_wave",
	"quick_slash", "heavy_blow", "body_slam", "shrug_it_off"
]

var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
	_load_base_cards()
	_build_upgraded_variants()

func _load_base_cards() -> void:
	for base_id in BASE_CARD_IDS:
		var base: CardData = load("res://data/cards/%s.tres" % base_id)
		register_card(base)

func _build_upgraded_variants() -> void:
	for base_id in BASE_CARD_IDS:
		var overlay_path: String = "res://data/cards/%s.upgrade.tres" % base_id
		if not ResourceLoader.exists(overlay_path):
			continue
		var overlay: CardData = load(overlay_path) as CardData
		if overlay == null:
			push_warning("CardRegistry: failed to load overlay %s" % overlay_path)
			continue
		var upgraded: CardData = _build_upgraded_variant(_cards[base_id], overlay)
		register_card(upgraded)

func _build_upgraded_variant(base: CardData, overlay: CardData) -> CardData:
	## D-U-04 firewall: deep_duplicate so effects array is independent.
	var result: CardData = base.deep_duplicate()
	## Force the public id to "<base_id>_plus" (overlay.id is sentinel "").
	result.id = "%s_plus" % base.id
	## Per-field sentinel checks (D-U-05).
	if overlay.card_name != "":
		result.card_name = overlay.card_name
	if overlay.cost != -1:
		result.cost = overlay.cost
	if overlay.description != "":
		result.description = overlay.description
	if not overlay.effects.is_empty():
		## D-U-05: wholesale replace; deep-duplicate each effect so two _plus variants
		## don't share a CardEffect instance if a future overlay reuses one via ext_resource.
		var dup_effects: Array[CardEffect] = []
		for eff in overlay.effects:
			dup_effects.append(eff.duplicate(true) as CardEffect)
		result.effects = dup_effects
	if overlay.art != null:
		result.art = overlay.art
	return result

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
