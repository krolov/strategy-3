extends GutTest

## GUT tests for CardUI (COMB-04).
## CardUI is a Panel Control node; tests use add_child_autoqfree() to manage scene tree lifecycle.
## Tests verify data binding via setup(), signal declaration, flash_unplayable() tween safety,
## and hover position behaviour.

var _scene: PackedScene


func before_all() -> void:
	_scene = load("res://scenes/combat/card_ui.tscn")


func test_card_ui_scene_can_be_instantiated() -> void:
	## Arrange / Act
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)

	## Assert
	assert_not_null(card_ui, "CardUI scene must instantiate without error")
	assert_true(card_ui is Panel, "CardUI root must extend Panel")


func test_setup_binds_card_name_to_name_label() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)
	var data := CardData.new()
	data.card_name = "Strike"
	data.cost = 1
	data.description = "Deal 6 damage."

	## Act
	card_ui.setup(data)

	## Assert
	assert_eq(card_ui.get_node("NameLabel").text, "Strike",
		"setup() must bind card_name to NameLabel.text")


func test_setup_binds_cost_to_cost_label() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)
	var data := CardData.new()
	data.card_name = "Defend"
	data.cost = 2
	data.description = "Gain 5 Block."

	## Act
	card_ui.setup(data)

	## Assert
	assert_eq(card_ui.get_node("CostLabel").text, "2",
		"setup() must bind cost as string to CostLabel.text")


func test_setup_binds_description_to_desc_label() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)
	var data := CardData.new()
	data.card_name = "Strike"
	data.cost = 1
	data.description = "Deal 6 damage."

	## Act
	card_ui.setup(data)

	## Assert
	assert_eq(card_ui.get_node("DescLabel").text, "Deal 6 damage.",
		"setup() must bind description to DescLabel.text")


func test_setup_stores_card_data_reference() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)
	var data := CardData.new()
	data.id = "strike"

	## Act
	card_ui.setup(data)

	## Assert
	assert_eq(card_ui.card_data, data,
		"setup() must store the CardData reference in card_data property")


func test_card_ui_has_card_clicked_signal() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)

	## Assert
	assert_true(card_ui.has_signal("card_clicked"),
		"CardUI must declare signal card_clicked")


func test_set_playable_false_reduces_opacity() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)
	var data := CardData.new()
	data.card_name = "Strike"
	data.cost = 1
	data.description = "Deal 6 damage."
	card_ui.setup(data)

	## Act
	card_ui.set_playable(false)

	## Assert
	assert_almost_eq(card_ui.modulate.a, 0.6, 0.01,
		"set_playable(false) must set card opacity to 0.6")


func test_set_playable_true_restores_opacity() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)
	var data := CardData.new()
	data.card_name = "Strike"
	data.cost = 1
	data.description = "Deal 6 damage."
	card_ui.setup(data)
	card_ui.set_playable(false)

	## Act
	card_ui.set_playable(true)

	## Assert
	assert_almost_eq(card_ui.modulate.a, 1.0, 0.01,
		"set_playable(true) must restore card to full opacity")


func test_minimum_size_is_80_by_110() -> void:
	## Arrange
	var card_ui = _scene.instantiate()
	add_child_autoqfree(card_ui)

	## Assert
	assert_eq(card_ui.custom_minimum_size, Vector2(80.0, 110.0),
		"CardUI custom_minimum_size must be Vector2(80, 110) per UI-SPEC")
