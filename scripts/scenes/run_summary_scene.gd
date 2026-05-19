extends Control

## RunSummaryScene — single death/victory screen (Phase 6 D-S-01..D-S-04).
##
## Reads GameState.pending_run_outcome (set by CombatScene._finalize_run BEFORE
## RunData.reset_for_new_run wipes state) and renders floor/kills/deck/df_earned/balance.
## Implements the consume-once pattern: pending_run_outcome is cleared immediately on read
## (mirrors GameState.pending_loot_card_id consumed by RewardScene._ready).
##
## Single [Return to Main Menu] button — Phase 7 (UI-01) will add New Run / Progression
## directly on the main menu, so we do NOT duplicate that routing here.

@onready var title_label: Label = $TitleLabel
@onready var stats_grid: GridContainer = $StatsGrid
@onready var deck_list_vbox: VBoxContainer = $DeckPanel/DeckListVBox
@onready var return_button: Button = $ReturnButton

func _ready() -> void:
	## Phase 6 D-S-01 / D-S-06: consume pending_run_outcome and clear immediately (consume-once).
	var outcome: Dictionary = GameState.pending_run_outcome
	GameState.pending_run_outcome = {}

	var victory: bool = outcome.get("victory", false)
	var floor_n: int = outcome.get("floor", 1)

	## Phase 6 D-S-03: header text + color flips by outcome.
	if victory:
		title_label.text = "Run complete — Victory!"
		title_label.add_theme_color_override("font_color", Color(0.298, 0.686, 0.314, 1))
	else:
		title_label.text = "You died — Run ended on floor %d" % floor_n
		title_label.add_theme_color_override("font_color", Color(0.898, 0.224, 0.208, 1))

	_populate_stats(outcome)
	_populate_deck(outcome.get("deck", []))

	if not return_button.pressed.is_connected(_on_return_pressed):
		return_button.pressed.connect(_on_return_pressed)

## Phase 6 D-S-02: floor reached + kills + deck size + df earned + cumulative balance.
func _populate_stats(outcome: Dictionary) -> void:
	for child in stats_grid.get_children():
		child.queue_free()
	_add_row("Floor reached:", str(outcome.get("floor", 1)))
	_add_row("Enemies killed:", str(outcome.get("kills", 0)))
	var deck: Array = outcome.get("deck", [])
	_add_row("Cards in deck:", str(deck.size()))
	_add_row("Data Fragments earned:", "+%d df" % int(outcome.get("df_earned", 0)))
	_add_row("Balance:", "%d df" % MetaData.data_fragments)

func _add_row(label_text: String, value_text: String) -> void:
	var label_node := Label.new()
	label_node.text = label_text
	stats_grid.add_child(label_node)
	var value_node := Label.new()
	value_node.text = value_text
	value_node.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
	stats_grid.add_child(value_node)

## Phase 6 D-S-02: deck rows formatted "card_name  ·  cost cr  ·  description"
## (matches combat_scene/shop_scene deck-viewer convention).
func _populate_deck(deck_ids: Array) -> void:
	for child in deck_list_vbox.get_children():
		child.queue_free()
	for cid in deck_ids:
		var card: CardData = CardRegistry.get_card(cid)
		if card == null:
			continue
		var row := Label.new()
		row.text = "%s  ·  %d cr  ·  %s" % [card.card_name, card.cost, card.description]
		row.add_theme_font_size_override("font_size", 14)
		deck_list_vbox.add_child(row)

## Phase 6 D-S-04: single Return button → MAIN_MENU. Phase 7 (UI-01) adds New Run / Progression there.
func _on_return_pressed() -> void:
	GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")
