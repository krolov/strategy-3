extends Node

## Meta-progression data container. Pure data — no save/load methods (SaveManager owns I/O per D-04).

var unlocked_cards: Array[String] = []
var unlocked_relics: Array[String] = []
var permanent_buffs: Dictionary = {}
var run_count: int = 0

## Populates fields from a saved Dictionary. Uses .get(key, default) for forward-compatibility.
func populate_from_save(data: Dictionary) -> void:
	unlocked_cards = data.get("unlocked_cards", [])
	unlocked_relics = data.get("unlocked_relics", [])
	permanent_buffs = data.get("permanent_buffs", {})
	run_count = data.get("run_count", 0)
