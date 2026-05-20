extends Control

## Phase 7 UI-05: Meta-progression screen.
## Renders MetaData catalogs in a TabContainer (Cards / Relics / Buffs).
## Pure UI — no save calls. MetaData mutators handle deduction + SaveManager.save_meta().
## Follows ShopScene purchase pattern: guard(can_afford) → MetaData.unlock_*/purchase_buff → on true: remove row.
## R-01: transitions use GameState.Phase.MAIN_MENU (not a new PROGRESSION enum — confirmed safe).
## R-02: _refresh_affordability iterates ALL _item_rows across all tabs after every purchase.

@onready var _back_btn: Button = $HeaderHBox/BackButton
@onready var _df_label: Label = $HeaderHBox/DfBalanceLabel
@onready var _cards_vbox: VBoxContainer = $TabsContainer/Cards/CardsVBox
@onready var _relics_vbox: VBoxContainer = $TabsContainer/Relics/RelicsVBox
@onready var _buffs_vbox: VBoxContainer = $TabsContainer/Buffs/BuffsVBox

## Ordered list of unlockable card IDs. Index used as fallback label index (D-D-01).
## Phase 8 D-D-01 resolved: real card_name read via CardRegistry.get_card(id) with fallback.
## Phase 8: extended to 12 entries (8 original + 4 new cards).
const _CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
	"battle_stance", "dual_wield", "power_strike", "iron_curtain",
]

const _RELIC_IDS: Array[String] = [
	"unlockable_relic_01", "unlockable_relic_02", "unlockable_relic_03",
	"unlockable_relic_04", "unlockable_relic_05"
]

## Flat array across all three tabs: [{btn: Button, cost: int, vbox: VBoxContainer}]
## Used by _refresh_affordability() to recalculate ALL buy buttons after any purchase (R-02).
var _item_rows: Array = []

func _ready() -> void:
	_build_cards_tab()
	_build_relics_tab()
	_build_buffs_tab()
	_update_df_label()
	## WR-06: defensive connection (supplements .tscn signal, survives refactor/merge).
	if not _back_btn.pressed.is_connected(_on_back_pressed):
		_back_btn.pressed.connect(_on_back_pressed)

## --- Tab builders ---

func _build_cards_tab() -> void:
	for i in _CARD_IDS.size():
		var id: String = _CARD_IDS[i]
		if MetaData.unlocked_cards.has(id):
			continue  ## D-D-02: owned items do not appear in the list
		## Phase 8 D-D-01 resolved: read real card_name from registry now that stubs are authored.
		var card: CardData = CardRegistry.get_card(id)
		var display_name: String = card.card_name \
			if (card != null and card.card_name != "" and card.card_name != "???") \
			else "Unlockable Card %d" % (i + 1)
		_add_item_row(_cards_vbox, id, display_name, MetaData.UNLOCK_CARD_COSTS[id])
	## WR-02 fix: use _item_rows filter (deferred-safe) instead of get_child_count().
	if _item_rows.filter(func(e): return e["vbox"] == _cards_vbox).is_empty():
		_add_empty_label(_cards_vbox)

func _build_relics_tab() -> void:
	for i in _RELIC_IDS.size():
		var id: String = _RELIC_IDS[i]
		if MetaData.unlocked_relics.has(id):
			continue
		## Phase 8: read real relic_name from registry now that stubs are authored.
		var relic: RelicData = RelicRegistry.get_relic(id)
		var display_name: String = relic.relic_name \
			if (relic != null and relic.relic_name != "" and relic.relic_name != "???") \
			else "Unlockable Relic %d" % (i + 1)
		_add_item_row(_relics_vbox, id, display_name, MetaData.UNLOCK_RELIC_COSTS[id])
	## WR-02 fix: use _item_rows filter (deferred-safe).
	if _item_rows.filter(func(e): return e["vbox"] == _relics_vbox).is_empty():
		_add_empty_label(_relics_vbox)

func _build_buffs_tab() -> void:
	for id in MetaData.BUFF_CATALOG.keys():
		if MetaData.permanent_buffs.get(id, false):
			continue
		var display_name: String = MetaData.BUFF_CATALOG[id]["description"]
		var cost: int = MetaData.BUFF_CATALOG[id]["cost"]
		_add_item_row(_buffs_vbox, id, display_name, cost)
	if _buffs_vbox.get_child_count() == 0:
		_add_empty_label(_buffs_vbox)

## --- Row construction ---

func _add_item_row(vbox: VBoxContainer, id: String, display_name: String, cost: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var name_lbl := Label.new()
	name_lbl.text = display_name
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_lbl)

	var cost_lbl := Label.new()
	cost_lbl.text = "%d df" % cost
	cost_lbl.add_theme_font_size_override("font_size", 14)
	## Gold colour — matches ShopScene currency label convention (07-PATTERNS.md shared patterns).
	cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
	row.add_child(cost_lbl)

	var buy_btn := Button.new()
	buy_btn.text = "Buy"
	buy_btn.custom_minimum_size = Vector2(64, 32)
	buy_btn.disabled = not MetaData.can_afford(cost)
	buy_btn.pressed.connect(_on_buy_pressed.bind(id, cost, row, vbox))
	row.add_child(buy_btn)

	vbox.add_child(row)
	_item_rows.append({"btn": buy_btn, "cost": cost, "vbox": vbox})

func _add_empty_label(vbox: VBoxContainer) -> void:
	var lbl := Label.new()
	lbl.text = "Всё разблокировано!"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.918, 0.918, 0.918, 1))
	vbox.add_child(lbl)

## --- Purchase handler ---

## D-B-01: instant buy, no confirm. Mirrors ShopScene pattern.
## Dispatches to correct MetaData mutator by catalog membership (Phase 8: cost-dict check
## replaces prefix check so new card IDs without "unlockable_card_" prefix route correctly).
func _on_buy_pressed(id: String, cost: int, row: HBoxContainer, vbox: VBoxContainer) -> void:
	var success: bool = false
	if MetaData.UNLOCK_CARD_COSTS.has(id):
		success = MetaData.unlock_card(id)
	elif MetaData.UNLOCK_RELIC_COSTS.has(id):
		success = MetaData.unlock_relic(id)
	else:
		## buff IDs: "buff_max_hp_1", "buff_starting_credits", etc.
		success = MetaData.purchase_buff(id)

	if not success:
		return

	## Pitfall 3 guard: remove from _item_rows BEFORE queue_free so empty-state check uses
	## array length not vbox.get_child_count() (queue_free is deferred — child not yet gone).
	## WR-01 fix: use parent-row identity instead of fragile child-index get_child(2).
	_item_rows = _item_rows.filter(func(e): return e["btn"].get_parent() != row)
	row.queue_free()
	_update_df_label()
	_refresh_affordability()
	## Empty-state check using array (deferred-safe — no get_child_count()).
	var remaining := _item_rows.filter(func(e): return e["vbox"] == vbox)
	if remaining.is_empty():
		_add_empty_label(vbox)

## --- Affordability + balance ---

## R-02: iterates ALL stored row entries across all three tabs.
## Must be called after every successful purchase because one purchase lowers the balance
## globally, potentially disabling Buy buttons in tabs other than the one that was clicked.
func _refresh_affordability() -> void:
	for entry in _item_rows:
		entry["btn"].disabled = not MetaData.can_afford(entry["cost"])

func _update_df_label() -> void:
	_df_label.text = "Data Fragments: %d df" % MetaData.data_fragments

## --- Navigation ---

## R-01: Use MAIN_MENU phase (not a new PROGRESSION enum). MAIN_MENU is NOT in
## GameState._IN_RUN_PHASES so transition_to() will NOT call SaveManager.save_run().
func _on_back_pressed() -> void:
	GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")
