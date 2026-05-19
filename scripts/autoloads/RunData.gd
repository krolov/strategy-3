extends Node

## In-run data container. Pure data — no save/load methods (SaveManager owns I/O per D-04).
## deck and relics store string IDs only, never Resource objects (D-12).

var hp: int = 0
var max_hp: int = 80
var credits: int = 0  ## Renamed from gold in Phase 4 (D-S-04). All UI labels use "cr" abbreviation.
var floor: int = 1
var deck: Array[String] = []         ## card IDs — never Resource objects
var relics: Array[String] = []       ## relic IDs — never Resource objects
var dungeon_seed: int = 0
var status_effects: Dictionary = {}  ## e.g. {"strength": 2, "poison": 0}
## Cleared combat/boss room IDs — persisted across scene transitions (CR-01 fix).
## DungeonScene writes to this before transitioning; reads on each _load_floor().
var cleared_rooms: Array[int] = []
## Cached dungeon result for the current floor — rooms (with mutable state) + corridor/floor tiles.
## Generated once; reused on combat/shop returns so fog and cleared state are never lost.
## Cleared when advancing to a new floor (staircase) or starting a new run.
var dungeon_result: Dictionary = {}
var return_room_id: int = -1

## Resets all fields for a fresh run. Call when starting a new game.
func reset_for_new_run(starting_hp: int = 80) -> void:
	hp = starting_hp
	max_hp = starting_hp
	credits = 0
	floor = 1
	deck = ["strike", "strike", "strike", "defend", "defend", "defend"]
	relics = []
	dungeon_seed = randi()
	status_effects = {}
	cleared_rooms = []
	dungeon_result = {}
	return_room_id = -1
	RunStats.reset_run_counters()  ## Phase 5: clear per-run pick-rate counters (D-B-02).

## Populates fields from a saved Dictionary. Uses .get(key, default) for forward-compatibility:
## missing keys (from older saves) silently take the default rather than crashing.
##
## NOTE: file.get_var() returns untyped Arrays — assign() is required to convert them
## to the typed Array[String] fields. Without assign(), GDScript raises a type error at runtime.
func populate_from_save(data: Dictionary) -> void:
	hp = data.get("hp", max_hp)
	max_hp = data.get("max_hp", 80)
	credits = data.get("credits", 0)  ## Phase 4 rename: key changed from "gold" to "credits". Old save files silently default to 0.
	floor = data.get("floor", 1)
	deck.assign(data.get("deck", []))
	relics.assign(data.get("relics", []))
	dungeon_seed = data.get("dungeon_seed", 0)
	status_effects = data.get("status_effects", {})
	cleared_rooms.assign(data.get("cleared_rooms", []))
	dungeon_result = {}  ## always re-generate on load from save; in-memory only
	return_room_id = data.get("return_room_id", -1)
