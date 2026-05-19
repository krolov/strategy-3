extends Control

## ShopScene — purchase cards, relics, and card removal service (ECON-02, ECON-03).
## Entered via GameState.transition_to(Phase.SHOP, ...) from DungeonScene shop room.
## D-S-01: Full scene transition — fresh instance per visit (sold state does not persist).
## D-S-02: Seeded RNG using dungeon_seed + floor * 1000 + 500. Same items on revisit.
## D-S-03: Card prices 40–60 cr, relic prices 75–100 cr, card removal 50 cr fixed.

const REMOVAL_COST: int = 50
const CARD_PRICE_MIN: int = 40
const CARD_PRICE_MAX: int = 60
const RELIC_PRICE_MIN: int = 75
const RELIC_PRICE_MAX: int = 100

@onready var credits_label: Label = $CreditsLabel
@onready var card_slot_row: HBoxContainer = $CardsSection/CardSlotRow
@onready var relic_slot_row: HBoxContainer = $RelicsSection/RelicSlotRow
@onready var remove_button: Button = $RemovalSection/RemoveButton
@onready var error_label: Label = $ErrorLabel
@onready var leave_button: Button = $LeaveButton

var _card_ui_scene: PackedScene = preload("res://scenes/combat/card_ui.tscn")
var _rng := RandomNumberGenerator.new()

## Internal shop state — generated once in _ready().
var _shop_cards: Array = []   ## Array of {id, price, sold}
var _shop_relics: Array = []  ## Array of {id, price, sold}

func _ready() -> void:
	_rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 500)
	_generate_inventory()
	_build_card_slots()
	_build_relic_slots()
	_update_credits_label()
	remove_button.pressed.connect(_on_remove_button_pressed)
	leave_button.pressed.connect(_on_leave_pressed)

func _generate_inventory() -> void:
	## Phase 6 D-U-04: pull from unlock-filtered pool, not raw registry.
	## get_unlocked_pool() returns CardData/RelicData objects — extract .id for shop entry dict.
	var card_pool: Array = CardRegistry.get_unlocked_pool()
	var relic_pool: Array = RelicRegistry.get_unlocked_pool()

	var card_count: int = _rng.randi_range(3, 4)
	for _i in card_count:
		if card_pool.is_empty():
			break
		var idx: int = _rng.randi_range(0, card_pool.size() - 1)
		var card: CardData = card_pool[idx]
		_shop_cards.append({
			"id": card.id,
			"price": _rng.randi_range(CARD_PRICE_MIN, CARD_PRICE_MAX),
			"sold": false
		})

	var relic_count: int = _rng.randi_range(1, 2)
	for _i in relic_count:
		if relic_pool.is_empty():
			break
		var idx: int = _rng.randi_range(0, relic_pool.size() - 1)
		var relic: RelicData = relic_pool[idx]
		_shop_relics.append({
			"id": relic.id,
			"price": _rng.randi_range(RELIC_PRICE_MIN, RELIC_PRICE_MAX),
			"sold": false
		})

func _build_card_slots() -> void:
	for i in _shop_cards.size():
		var entry: Dictionary = _shop_cards[i]
		var card_data: CardData = CardRegistry.get_card(entry["id"])
		if card_data == null:
			continue
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 4)

		var card_ui = _card_ui_scene.instantiate()
		card_ui.setup(card_data)
		card_ui.set_playable(false)  ## Not playable — display only
		slot.add_child(card_ui)

		var price_label := Label.new()
		price_label.text = "%d cr" % entry["price"]
		price_label.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
		price_label.add_theme_font_size_override("font_size", 14)
		slot.add_child(price_label)

		var buy_btn := Button.new()
		buy_btn.text = "Buy  %d cr" % entry["price"]
		buy_btn.custom_minimum_size = Vector2(80, 36)
		buy_btn.pressed.connect(_on_buy_card_pressed.bind(i, slot, buy_btn, price_label, card_ui))
		slot.add_child(buy_btn)

		card_slot_row.add_child(slot)

func _build_relic_slots() -> void:
	for i in _shop_relics.size():
		var entry: Dictionary = _shop_relics[i]
		var relic_data: RelicData = RelicRegistry.get_relic(entry["id"])
		if relic_data == null:
			continue
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 4)

		var icon := ColorRect.new()
		icon.color = relic_data.placeholder_color
		icon.custom_minimum_size = Vector2(32, 32)
		slot.add_child(icon)

		var name_label := Label.new()
		name_label.text = relic_data.relic_name
		name_label.add_theme_font_size_override("font_size", 14)
		slot.add_child(name_label)

		var desc_label := Label.new()
		desc_label.text = relic_data.description
		desc_label.add_theme_font_size_override("font_size", 12)
		desc_label.add_theme_color_override("font_color", Color(0.533, 0.533, 0.533, 1))
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(desc_label)

		var price_label := Label.new()
		price_label.text = "%d cr" % entry["price"]
		price_label.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
		price_label.add_theme_font_size_override("font_size", 14)
		slot.add_child(price_label)

		var buy_btn := Button.new()
		buy_btn.text = "Buy  %d cr" % entry["price"]
		buy_btn.custom_minimum_size = Vector2(80, 36)
		buy_btn.pressed.connect(_on_buy_relic_pressed.bind(i, slot, buy_btn, price_label, icon))
		slot.add_child(buy_btn)

		relic_slot_row.add_child(slot)

func _on_buy_card_pressed(idx: int, slot: VBoxContainer, buy_btn: Button, price_label: Label, card_ui: Node) -> void:
	var entry: Dictionary = _shop_cards[idx]
	if entry["sold"]:
		return
	var price: int = entry["price"]
	## ASVS L1 guard: validate credits before deduction (T-04-06-01).
	if RunData.credits < price:
		_show_error("Not enough credits.")
		return
	RunData.credits -= price
	entry["sold"] = true
	RunData.deck.append(entry["id"])  ## Card ID only — no deep_duplicate() needed here.
	## WHY: RewardScene calls deep_duplicate() because a live CardUI instance holds the CardData
	## Resource during hover animations; mutating it would corrupt the singleton in CardRegistry.
	## ShopScene never instantiates a live CardUI that holds the resource during purchase — it only
	## reads the ID string from _shop_cards[idx]["id"]. Appending the ID string directly is safe
	## and matches the same final result (RunData.deck stores string IDs in both flows).
	_update_credits_label()
	_mark_sold(slot, buy_btn, price_label, card_ui)

func _on_buy_relic_pressed(idx: int, slot: VBoxContainer, buy_btn: Button, price_label: Label, icon: ColorRect) -> void:
	var entry: Dictionary = _shop_relics[idx]
	if entry["sold"]:
		return
	var price: int = entry["price"]
	## ASVS L1 guard: validate credits before deduction (T-04-06-01).
	if RunData.credits < price:
		_show_error("Not enough credits.")
		return
	RunData.credits -= price
	entry["sold"] = true
	RunData.relics.append(entry["id"])  ## ID only — never store RelicData Resource in RunData (D-R-02)
	_update_credits_label()
	_mark_sold(slot, buy_btn, price_label, icon)

func _on_remove_button_pressed() -> void:
	## Guard: insufficient credits.
	if RunData.credits < REMOVAL_COST:
		_show_error("Not enough credits.")
		return
	## Guard: deck too small (min 3 cards before removal = result >= 2).
	if RunData.deck.size() <= 2:
		_show_error("Add cards to your deck first.")
		return
	_show_deck_list_for_removal()

func _show_deck_list_for_removal() -> void:
	## Build a modal panel listing all deck cards as clickable Labels.
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(300, 400)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(vbox)

	var title_label := Label.new()
	title_label.text = "Select a card to remove:"
	title_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(title_label)

	for card_id in RunData.deck:
		var card_data: CardData = CardRegistry.get_card(card_id)
		if card_data == null:
			continue
		var row := Button.new()
		row.text = "%s  %d cr  · %s" % [card_data.card_name, card_data.cost, card_data.description]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(_on_removal_card_selected.bind(card_id, panel))
		vbox.add_child(row)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(panel.queue_free)
	vbox.add_child(cancel_btn)

func _on_removal_card_selected(card_id: String, panel: Node) -> void:
	## Final guard before mutation.
	if RunData.credits < REMOVAL_COST or RunData.deck.size() <= 2:
		panel.queue_free()
		return
	RunData.credits -= REMOVAL_COST
	RunData.deck.erase(card_id)  ## Removes first occurrence (erase by value)
	_update_credits_label()
	panel.queue_free()

func _mark_sold(slot: VBoxContainer, buy_btn: Button, price_label: Label, display_node: Node) -> void:
	buy_btn.queue_free()
	price_label.queue_free()
	var sold_label := Label.new()
	sold_label.text = "[SOLD]"
	sold_label.add_theme_color_override("font_color", Color(0.533, 0.533, 0.533, 1))
	slot.add_child(sold_label)
	display_node.modulate = Color(0.5, 0.5, 0.5, 1)

func _show_error(msg: String) -> void:
	if error_label == null:
		return
	error_label.text = msg
	error_label.visible = true
	var tween := create_tween().bind_node(self)
	tween.tween_interval(1.5)
	tween.tween_callback(func(): error_label.visible = false)

func _update_credits_label() -> void:
	if credits_label == null:
		return
	credits_label.text = "Credits: %d cr" % RunData.credits

func _on_leave_pressed() -> void:
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
