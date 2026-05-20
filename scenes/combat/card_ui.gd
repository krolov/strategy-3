class_name CardUI
extends Panel

## Reusable card display component. Receives a CardData Resource via setup().
## Emits card_clicked when the player left-clicks a playable card.
## CombatScene connects to card_clicked and handles energy/state checks.
##
## Phase 2: programmer-art placeholder. Phase 8 replaces ArtRect with actual sprite.

signal card_clicked(card_data: CardData)

const COLOR_BACKGROUND := Color("#16213E")
const COLOR_ACCENT := Color("#E94560")
const COLOR_WARNING := Color("#FFC107")
const COLOR_TEXT_PRIMARY := Color("#EAEAEA")
const COLOR_TEXT_MUTED := Color("#888888")

var card_data: CardData
var _base_position_y: float = 0.0
var _is_hovered: bool = false

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	custom_minimum_size = Vector2(80.0, 110.0)

## Binds a CardData resource to this UI instance.
## Must be called immediately after instantiation, before the node enters the scene tree.
func setup(data: CardData) -> void:
	card_data = data
	$NameLabel.text = data.card_name
	$CostLabel.text = str(data.cost)
	$DescLabel.text = data.description
	## Phase 8: Null-safe art display. ArtRect (ColorRect) is the fallback placeholder.
	## ArtTextureRect (TextureRect) is shown only when art is assigned.
	if data.art != null:
		$ArtTextureRect.texture = data.art
		$ArtTextureRect.visible = true
		$ArtRect.visible = false
	else:
		$ArtTextureRect.visible = false
		$ArtRect.visible = true

## Called by CombatScene when player has insufficient energy for this card (D-02).
## Flashes Warning color for 0.3s using bind_node() tween for safe cleanup.
func flash_unplayable() -> void:
	var tween := create_tween().bind_node(self)
	tween.tween_property(self, "modulate", COLOR_WARNING, 0.15)
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)

## Visually indicates whether this card can be played.
## Unplayable: grey cost label + 60% opacity. Playable: full color.
func set_playable(can_play: bool) -> void:
	if can_play:
		$CostLabel.modulate = COLOR_TEXT_PRIMARY
		modulate = Color.WHITE
	else:
		$CostLabel.modulate = COLOR_TEXT_MUTED
		modulate = Color(1.0, 1.0, 1.0, 0.6)

## Animates card moving to the board center, then frees this node.
## Called by CombatScene after a card is played.
func animate_play_and_free() -> void:
	var tween := create_tween().bind_node(self)
	var center := get_viewport_rect().size / 2.0
	tween.tween_property(self, "global_position", center, 0.15)
	tween.tween_callback(queue_free)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.pressed:
		card_clicked.emit(card_data)

func _on_mouse_entered() -> void:
	if not _is_hovered:
		_is_hovered = true
		_base_position_y = position.y
		position.y -= 4.0
		# StyleBox border accent applied at mouse hover — Accent border #E94560 width 2

func _on_mouse_exited() -> void:
	if _is_hovered:
		_is_hovered = false
		position.y = _base_position_y
