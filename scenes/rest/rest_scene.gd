extends Control

## RestScene — upgrade one card from the deck (CARD-05, D-R-01..06).
## Entered via GameState.transition_to(Phase.REST, ...) from DungeonScene.
## Deck is mutated in-place: RunData.deck.erase(base_id) + RunData.deck.append(base_id + "_plus").
## Skip allowed (Leave button). Both pick and skip mark the rest room cleared.

@onready var title_label: Label = $TitleLabel
@onready var card_list_vbox: VBoxContainer = $ScrollContainer/CardListVBox
@onready var leave_button: Button = $LeaveButton

func _ready() -> void:
	title_label.text = "Choose a card to upgrade"
	_populate_deck_list()
	leave_button.pressed.connect(_on_leave_pressed)

func _populate_deck_list() -> void:
	for child in card_list_vbox.get_children():
		child.queue_free()

	for card_id in RunData.deck:
		var card: CardData = CardRegistry.get_card(card_id)
		if card == null:
			continue

		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT

		if _is_upgradeable(card_id):
			var plus_card: CardData = CardRegistry.get_card(card_id + "_plus")
			row.text = "%s  %d cr  · %s  →  %s" % [
				card.card_name, card.cost, card.description, plus_card.description
			]
			row.pressed.connect(_on_card_picked.bind(card_id))
		else:
			## D-R-03: already upgraded (or no overlay registered) — disabled row.
			row.text = "%s  %d cr  · %s  (already upgraded)" % [
				card.card_name, card.cost, card.description
			]
			row.disabled = true

		card_list_vbox.add_child(row)

func _is_upgradeable(card_id: String) -> bool:
	## An id is upgradeable iff it has no _plus suffix AND its _plus variant is registered.
	if card_id.ends_with("_plus"):
		return false
	return CardRegistry.get_card(card_id + "_plus") != null

func _on_card_picked(card_id: String) -> void:
	## D-R-05: one occurrence. erase removes first match.
	RunData.deck.erase(card_id)
	RunData.deck.append(card_id + "_plus")
	_exit_to_dungeon()

func _on_leave_pressed() -> void:
	## D-R-04: skip allowed.
	_exit_to_dungeon()

func _exit_to_dungeon() -> void:
	## D-R-06: rest room cleared after BOTH skip and pick.
	var room_id: int = GameState.pending_room_id
	if room_id != -1 and not RunData.cleared_rooms.has(room_id):
		RunData.cleared_rooms.append(room_id)
	GameState.pending_room_id = -1
	GameState.pending_room_type = ""
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
