extends GutTest

## RED tests for CardRegistry overlay assembly (Phase 5 Plan 02). All tests must FAIL on Wave 0.
##
## These tests encode the overlay-merge contract from 05-RESEARCH.md §Pattern 1
## (Overlay Merge with Field-Level Sentinels) and 05-VALIDATION.md test names.
##
## Wave 0 expectation:
##   - CardRegistry.get_card("strike_plus") returns null until Plan 02 ships strike.upgrade.tres
##   - CardRegistry._build_upgraded_variant() does not exist yet (parse-time failure caught by GUT)
##   - All 10 tests fail RED until Plan 02 (CardRegistry overlay) goes GREEN.

const CardDataScript = preload("res://scripts/resources/card_data.gd")
const DamageEffectScript = preload("res://scripts/resources/effects/damage_effect.gd")

const BASE_IDS: Array[String] = [
	"strike", "defend", "fireball", "iron_wave",
	"quick_slash", "heavy_blow", "body_slam", "shrug_it_off",
]

func before_each() -> void:
	## Reset RunData.deck so mutation tests cannot leak between cases.
	RunData.deck.assign(["strike", "defend"])

## Build a synthetic base CardData (cost=1, one DamageEffect amount=5).
func _make_base() -> CardData:
	var c: CardData = CardDataScript.new()
	c.id = "test_base"
	c.card_name = "Test"
	c.cost = 1
	c.description = "Base."
	var eff: DamageEffect = DamageEffectScript.new()
	eff.amount = 5
	c.effects = [eff] as Array[CardEffect]
	return c

## Build a synthetic overlay CardData with sentinel-friendly defaults.
func _make_overlay(
	cost: int = -1,
	card_name: String = "",
	description: String = "",
	effects: Array[CardEffect] = [] as Array[CardEffect],
) -> CardData:
	var c: CardData = CardDataScript.new()
	c.id = ""
	c.card_name = card_name
	c.cost = cost
	c.description = description
	c.effects = effects
	return c

## --- 1. _plus registration -----------------------------------------------

func test_strike_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("strike_plus"),
		"CardRegistry must register 'strike_plus' on boot (Plan 02 overlay assembly)")

## --- 2. Balance cheatsheet -----------------------------------------------

func test_strike_plus_has_damage_9_per_balance_cheatsheet() -> void:
	var card: CardData = CardRegistry.get_card("strike_plus")
	assert_not_null(card, "strike_plus must exist")
	assert_eq(card.cost, 1, "strike_plus cost must remain 1 (balance cheatsheet)")
	assert_eq(card.description, "Deal 9 damage.",
		"strike_plus description must be 'Deal 9 damage.' (balance cheatsheet)")
	assert_eq(card.effects.size(), 1, "strike_plus must have exactly one effect")
	assert_eq((card.effects[0] as DamageEffect).amount, 9,
		"strike_plus DamageEffect.amount must be 9 (balance cheatsheet: 6 -> 9)")

## --- 3-8. Overlay sentinels (direct calls to _build_upgraded_variant) ----

func test_overlay_cost_sentinel_minus_one_inherits_base_cost() -> void:
	var base := _make_base()
	var overlay := _make_overlay(-1)
	var result: CardData = CardRegistry._build_upgraded_variant(base, overlay)
	assert_eq(result.cost, base.cost,
		"overlay.cost == -1 must inherit base.cost (RESEARCH §Pattern 1, sentinel contract)")

func test_overlay_cost_zero_overrides_base_cost() -> void:
	var base := _make_base()
	base.cost = 1
	var overlay := _make_overlay(0)
	var result: CardData = CardRegistry._build_upgraded_variant(base, overlay)
	assert_eq(result.cost, 0,
		"overlay.cost == 0 must override base.cost (proves sentinel is -1, not 0)")

func test_overlay_empty_card_name_inherits_base() -> void:
	var base := _make_base()
	var overlay := _make_overlay(-1, "")
	var result: CardData = CardRegistry._build_upgraded_variant(base, overlay)
	assert_eq(result.card_name, base.card_name,
		"overlay.card_name == '' must inherit base.card_name (D-U-05)")

func test_overlay_empty_description_inherits_base() -> void:
	var base := _make_base()
	var overlay := _make_overlay(-1, "", "")
	var result: CardData = CardRegistry._build_upgraded_variant(base, overlay)
	assert_eq(result.description, base.description,
		"overlay.description == '' must inherit base.description (D-U-05)")

func test_overlay_empty_effects_inherits_base_effects() -> void:
	var base := _make_base()
	var overlay := _make_overlay(-1, "", "", [] as Array[CardEffect])
	var result: CardData = CardRegistry._build_upgraded_variant(base, overlay)
	assert_eq(result.effects.size(), 1,
		"empty overlay effects must inherit base.effects (D-U-05 sentinel)")
	assert_eq((result.effects[0] as DamageEffect).amount,
		(base.effects[0] as DamageEffect).amount,
		"inherited effect amount must match base effect amount")

func test_overlay_nonempty_effects_replaces_wholesale() -> void:
	var base := _make_base()
	var override_eff: DamageEffect = DamageEffectScript.new()
	override_eff.amount = 99
	var overlay := _make_overlay(-1, "", "", [override_eff] as Array[CardEffect])
	var result: CardData = CardRegistry._build_upgraded_variant(base, overlay)
	assert_eq(result.effects.size(), 1,
		"non-empty overlay must wholesale-replace base effects (D-U-05)")
	assert_eq((result.effects[0] as DamageEffect).amount, 99,
		"replaced effect amount must equal overlay value (99), not base (5)")

## --- 9. Deep-copy independence (mirrors test_card_data.gd) ---------------

func test_plus_variant_effects_are_independent_from_base() -> void:
	## Mirrors test_card_data.gd::test_deep_duplicate_effects_are_independent.
	## After Plan 02 ships, mutating the _plus variant's effect must not bleed
	## back into the base card definition.
	var base: CardData = CardRegistry.get_card("strike")
	assert_not_null(base, "Guard: 'strike' base must exist")
	var plus: CardData = CardRegistry.get_card("strike_plus")
	assert_not_null(plus, "Guard: 'strike_plus' must exist (Plan 02)")
	var original_base_amount: int = (base.effects[0] as DamageEffect).amount
	(plus.effects[0] as DamageEffect).amount = 12345
	assert_eq((base.effects[0] as DamageEffect).amount, original_base_amount,
		"Mutating _plus effect must NOT mutate base effect (deep-copy independence)")

## --- 10. All 8 base cards have _plus variants registered -----------------

func test_all_8_base_cards_have_plus_variant_registered() -> void:
	for id in BASE_IDS:
		assert_not_null(CardRegistry.get_card(id + "_plus"),
			"Each base card must have a _plus variant: missing " + id + "_plus")
	var total: int = CardRegistry.get_all_ids().size()
	assert_true(total >= 16,
		"CardRegistry must register >=16 cards (8 base + 8 _plus); got " + str(total))
