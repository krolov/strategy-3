extends GutTest

## GUT tests for Phase 8 new card .tres files (CARD-01).
## Verifies that all new/populated card .tres files load with correct fields and effects.
## Tests fail RED until Wave 1 populates stubs and creates new .tres files.

# ---- unlockable_card_01: Flex (StrengthEffect, cost=1, amount=4) ----

func test_unlockable_card_01_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_01.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_01.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_01", "unlockable_card_01.tres must have id='unlockable_card_01'")

func test_unlockable_card_01_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_01.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_01 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_01 card_name must not be placeholder '???'")

func test_unlockable_card_01_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_01.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 1, "unlockable_card_01 cost must be 1")

func test_unlockable_card_01_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_01.tres") as CardData
	if card == null:
		return
	assert_false(card.effects.is_empty(), "unlockable_card_01 must have at least one effect")
	assert_true(card.effects[0] is StrengthEffect, "unlockable_card_01 effects[0] must be StrengthEffect")
	assert_eq((card.effects[0] as StrengthEffect).amount, 4, "unlockable_card_01 StrengthEffect.amount must be 4")

func test_unlockable_card_01_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_01_plus"),
		"CardRegistry must register 'unlockable_card_01_plus' on boot")

# ---- unlockable_card_02: Inflame (StrengthEffect, cost=1, amount=2) ----

func test_unlockable_card_02_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_02.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_02.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_02", "unlockable_card_02.tres must have id='unlockable_card_02'")

func test_unlockable_card_02_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_02.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_02 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_02 card_name must not be placeholder '???'")

func test_unlockable_card_02_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_02.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 1, "unlockable_card_02 cost must be 1")

func test_unlockable_card_02_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_02.tres") as CardData
	if card == null:
		return
	assert_false(card.effects.is_empty(), "unlockable_card_02 must have at least one effect")
	assert_true(card.effects[0] is StrengthEffect, "unlockable_card_02 effects[0] must be StrengthEffect")
	assert_eq((card.effects[0] as StrengthEffect).amount, 2, "unlockable_card_02 StrengthEffect.amount must be 2")

func test_unlockable_card_02_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_02_plus"),
		"CardRegistry must register 'unlockable_card_02_plus' on boot")

# ---- unlockable_card_03: Bash (DamageEffect amount=8, VulnerabilityEffect amount=2, cost=2) ----

func test_unlockable_card_03_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_03.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_03.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_03", "unlockable_card_03.tres must have id='unlockable_card_03'")

func test_unlockable_card_03_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_03.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_03 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_03 card_name must not be placeholder '???'")

func test_unlockable_card_03_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_03.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 2, "unlockable_card_03 cost must be 2")

func test_unlockable_card_03_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_03.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "unlockable_card_03 must have at least 2 effects")
	assert_true(card.effects[0] is DamageEffect, "unlockable_card_03 effects[0] must be DamageEffect")
	assert_eq((card.effects[0] as DamageEffect).amount, 8, "unlockable_card_03 DamageEffect.amount must be 8")
	assert_true(card.effects[1] is VulnerabilityEffect, "unlockable_card_03 effects[1] must be VulnerabilityEffect")
	assert_eq((card.effects[1] as VulnerabilityEffect).amount, 2, "unlockable_card_03 VulnerabilityEffect.amount must be 2")

func test_unlockable_card_03_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_03_plus"),
		"CardRegistry must register 'unlockable_card_03_plus' on boot")

# ---- unlockable_card_04: Clothesline (DamageEffect amount=12, WeaknessEffect amount=1, cost=2) ----

func test_unlockable_card_04_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_04.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_04.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_04", "unlockable_card_04.tres must have id='unlockable_card_04'")

func test_unlockable_card_04_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_04.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_04 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_04 card_name must not be placeholder '???'")

func test_unlockable_card_04_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_04.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 2, "unlockable_card_04 cost must be 2")

func test_unlockable_card_04_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_04.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "unlockable_card_04 must have at least 2 effects")
	assert_true(card.effects[0] is DamageEffect, "unlockable_card_04 effects[0] must be DamageEffect")
	assert_eq((card.effects[0] as DamageEffect).amount, 12, "unlockable_card_04 DamageEffect.amount must be 12")
	assert_true(card.effects[1] is WeaknessEffect, "unlockable_card_04 effects[1] must be WeaknessEffect")
	assert_eq((card.effects[1] as WeaknessEffect).amount, 1, "unlockable_card_04 WeaknessEffect.amount must be 1")

func test_unlockable_card_04_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_04_plus"),
		"CardRegistry must register 'unlockable_card_04_plus' on boot")

# ---- unlockable_card_05: Uppercut (DamageEffect amount=13, WeaknessEffect amount=1, cost=2) ----

func test_unlockable_card_05_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_05.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_05.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_05", "unlockable_card_05.tres must have id='unlockable_card_05'")

func test_unlockable_card_05_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_05.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_05 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_05 card_name must not be placeholder '???'")

func test_unlockable_card_05_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_05.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 2, "unlockable_card_05 cost must be 2")

func test_unlockable_card_05_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_05.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "unlockable_card_05 must have at least 2 effects")
	assert_true(card.effects[0] is DamageEffect, "unlockable_card_05 effects[0] must be DamageEffect")
	assert_eq((card.effects[0] as DamageEffect).amount, 13, "unlockable_card_05 DamageEffect.amount must be 13")
	assert_true(card.effects[1] is WeaknessEffect, "unlockable_card_05 effects[1] must be WeaknessEffect")
	assert_eq((card.effects[1] as WeaknessEffect).amount, 1, "unlockable_card_05 WeaknessEffect.amount must be 1")

func test_unlockable_card_05_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_05_plus"),
		"CardRegistry must register 'unlockable_card_05_plus' on boot")

# ---- unlockable_card_06: Disarm (WeaknessEffect amount=2, cost=1) ----

func test_unlockable_card_06_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_06.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_06.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_06", "unlockable_card_06.tres must have id='unlockable_card_06'")

func test_unlockable_card_06_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_06.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_06 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_06 card_name must not be placeholder '???'")

func test_unlockable_card_06_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_06.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 1, "unlockable_card_06 cost must be 1")

func test_unlockable_card_06_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_06.tres") as CardData
	if card == null:
		return
	assert_false(card.effects.is_empty(), "unlockable_card_06 must have at least one effect")
	assert_true(card.effects[0] is WeaknessEffect, "unlockable_card_06 effects[0] must be WeaknessEffect")
	assert_eq((card.effects[0] as WeaknessEffect).amount, 2, "unlockable_card_06 WeaknessEffect.amount must be 2")

func test_unlockable_card_06_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_06_plus"),
		"CardRegistry must register 'unlockable_card_06_plus' on boot")

# ---- unlockable_card_07: Blind (WeaknessEffect amount=1, VulnerabilityEffect amount=1, cost=1) ----

func test_unlockable_card_07_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_07.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_07.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_07", "unlockable_card_07.tres must have id='unlockable_card_07'")

func test_unlockable_card_07_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_07.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_07 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_07 card_name must not be placeholder '???'")

func test_unlockable_card_07_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_07.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 1, "unlockable_card_07 cost must be 1")

func test_unlockable_card_07_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_07.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "unlockable_card_07 must have at least 2 effects")
	assert_true(card.effects[0] is WeaknessEffect, "unlockable_card_07 effects[0] must be WeaknessEffect")
	assert_eq((card.effects[0] as WeaknessEffect).amount, 1, "unlockable_card_07 WeaknessEffect.amount must be 1")
	assert_true(card.effects[1] is VulnerabilityEffect, "unlockable_card_07 effects[1] must be VulnerabilityEffect")
	assert_eq((card.effects[1] as VulnerabilityEffect).amount, 1, "unlockable_card_07 VulnerabilityEffect.amount must be 1")

func test_unlockable_card_07_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_07_plus"),
		"CardRegistry must register 'unlockable_card_07_plus' on boot")

# ---- unlockable_card_08: Fortify (BlockEffect amount=20, cost=2) ----

func test_unlockable_card_08_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_08.tres") as CardData
	assert_not_null(card, "Failed to load unlockable_card_08.tres")
	if card == null:
		return
	assert_eq(card.id, "unlockable_card_08", "unlockable_card_08.tres must have id='unlockable_card_08'")

func test_unlockable_card_08_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_08.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "unlockable_card_08 card_name must not be empty")
	assert_ne(card.card_name, "???", "unlockable_card_08 card_name must not be placeholder '???'")

func test_unlockable_card_08_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_08.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 2, "unlockable_card_08 cost must be 2")

func test_unlockable_card_08_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/unlockable_card_08.tres") as CardData
	if card == null:
		return
	assert_false(card.effects.is_empty(), "unlockable_card_08 must have at least one effect")
	assert_true(card.effects[0] is BlockEffect, "unlockable_card_08 effects[0] must be BlockEffect")
	assert_eq((card.effects[0] as BlockEffect).amount, 20, "unlockable_card_08 BlockEffect.amount must be 20")

func test_unlockable_card_08_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("unlockable_card_08_plus"),
		"CardRegistry must register 'unlockable_card_08_plus' on boot")

# ---- battle_stance: Battle Stance (StrengthEffect amount=1, BlockEffect amount=3, cost=0) ----

func test_battle_stance_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/battle_stance.tres") as CardData
	assert_not_null(card, "Failed to load battle_stance.tres")
	if card == null:
		return
	assert_eq(card.id, "battle_stance", "battle_stance.tres must have id='battle_stance'")

func test_battle_stance_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/battle_stance.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "battle_stance card_name must not be empty")
	assert_ne(card.card_name, "???", "battle_stance card_name must not be placeholder '???'")

func test_battle_stance_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/battle_stance.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 0, "battle_stance cost must be 0")

func test_battle_stance_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/battle_stance.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "battle_stance must have at least 2 effects")
	assert_true(card.effects[0] is StrengthEffect, "battle_stance effects[0] must be StrengthEffect")
	assert_eq((card.effects[0] as StrengthEffect).amount, 1, "battle_stance StrengthEffect.amount must be 1")
	assert_true(card.effects[1] is BlockEffect, "battle_stance effects[1] must be BlockEffect")
	assert_eq((card.effects[1] as BlockEffect).amount, 3, "battle_stance BlockEffect.amount must be 3")

func test_battle_stance_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("battle_stance_plus"),
		"CardRegistry must register 'battle_stance_plus' on boot")

# ---- dual_wield: Dual Wield (DamageEffect amount=5, DamageEffect amount=5, cost=1) ----

func test_dual_wield_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/dual_wield.tres") as CardData
	assert_not_null(card, "Failed to load dual_wield.tres")
	if card == null:
		return
	assert_eq(card.id, "dual_wield", "dual_wield.tres must have id='dual_wield'")

func test_dual_wield_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/dual_wield.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "dual_wield card_name must not be empty")
	assert_ne(card.card_name, "???", "dual_wield card_name must not be placeholder '???'")

func test_dual_wield_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/dual_wield.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 1, "dual_wield cost must be 1")

func test_dual_wield_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/dual_wield.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "dual_wield must have at least 2 effects")
	assert_true(card.effects[0] is DamageEffect, "dual_wield effects[0] must be DamageEffect")
	assert_eq((card.effects[0] as DamageEffect).amount, 5, "dual_wield effects[0] DamageEffect.amount must be 5")
	assert_true(card.effects[1] is DamageEffect, "dual_wield effects[1] must be DamageEffect")
	assert_eq((card.effects[1] as DamageEffect).amount, 5, "dual_wield effects[1] DamageEffect.amount must be 5")

func test_dual_wield_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("dual_wield_plus"),
		"CardRegistry must register 'dual_wield_plus' on boot")

# ---- power_strike: Power Strike (DamageEffect amount=20, cost=3) ----

func test_power_strike_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/power_strike.tres") as CardData
	assert_not_null(card, "Failed to load power_strike.tres")
	if card == null:
		return
	assert_eq(card.id, "power_strike", "power_strike.tres must have id='power_strike'")

func test_power_strike_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/power_strike.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "power_strike card_name must not be empty")
	assert_ne(card.card_name, "???", "power_strike card_name must not be placeholder '???'")

func test_power_strike_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/power_strike.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 3, "power_strike cost must be 3")

func test_power_strike_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/power_strike.tres") as CardData
	if card == null:
		return
	assert_false(card.effects.is_empty(), "power_strike must have at least one effect")
	assert_true(card.effects[0] is DamageEffect, "power_strike effects[0] must be DamageEffect")
	assert_eq((card.effects[0] as DamageEffect).amount, 20, "power_strike DamageEffect.amount must be 20")

func test_power_strike_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("power_strike_plus"),
		"CardRegistry must register 'power_strike_plus' on boot")

# ---- iron_curtain: Iron Curtain (BlockEffect amount=15, StrengthEffect amount=1, cost=2) ----

func test_iron_curtain_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/iron_curtain.tres") as CardData
	assert_not_null(card, "Failed to load iron_curtain.tres")
	if card == null:
		return
	assert_eq(card.id, "iron_curtain", "iron_curtain.tres must have id='iron_curtain'")

func test_iron_curtain_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/iron_curtain.tres") as CardData
	if card == null:
		return
	assert_false(card.card_name.is_empty(), "iron_curtain card_name must not be empty")
	assert_ne(card.card_name, "???", "iron_curtain card_name must not be placeholder '???'")

func test_iron_curtain_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/iron_curtain.tres") as CardData
	if card == null:
		return
	assert_eq(card.cost, 2, "iron_curtain cost must be 2")

func test_iron_curtain_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/iron_curtain.tres") as CardData
	if card == null:
		return
	assert_true(card.effects.size() >= 2, "iron_curtain must have at least 2 effects")
	assert_true(card.effects[0] is BlockEffect, "iron_curtain effects[0] must be BlockEffect")
	assert_eq((card.effects[0] as BlockEffect).amount, 15, "iron_curtain BlockEffect.amount must be 15")
	assert_true(card.effects[1] is StrengthEffect, "iron_curtain effects[1] must be StrengthEffect")
	assert_eq((card.effects[1] as StrengthEffect).amount, 1, "iron_curtain StrengthEffect.amount must be 1")

func test_iron_curtain_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("iron_curtain_plus"),
		"CardRegistry must register 'iron_curtain_plus' on boot")
