extends Node

## RunStats — 8th autoload, pick-rate telemetry aggregator (D-B-01..04).
## Listens to Events.card_played for the lifetime of the process; flushes
## merged counters to user://card_stats.json on run-end signals.
##
## NOT a game-state mutator. Has zero side effects on RunData / GameState.
## File format is JSON (NOT FileAccess.store_var) — telemetry must stay human-readable.

const STATS_PATH = "user://card_stats.json"
const SCHEMA_VERSION = 1

## In-memory current-run counter (id → int).
## Test access: tests read this directly via RunStats._per_run.
var _per_run: Dictionary = {}

## Phase 6 D-S-05: kills_this_run is the per-run enemy-kill counter consumed
## by RunSummaryScene. Increments on Events.combat_ended(true); reset to 0
## inside reset_run_counters() (which is dragged in by RunData.reset_for_new_run()).
var kills_this_run: int = 0

func _ready() -> void:
	Events.card_played.connect(_on_card_played)
	Events.combat_ended.connect(_on_combat_ended)    ## Phase 6 D-S-05
	Events.player_died.connect(_on_run_ended)
	## Events.run_ended is declared in Events.gd but currently only emitted from
	## DungeonScene._show_victory_overlay() (added in this plan's Task 3).
	Events.run_ended.connect(_on_run_ended_with_result)

func _on_card_played(card_data: CardData) -> void:
	if card_data == null:
		return
	var id: String = card_data.id
	_per_run[id] = _per_run.get(id, 0) + 1

## Phase 6 D-S-05: count successful combats. Defeats do not increment.
func _on_combat_ended(victory: bool) -> void:
	if victory:
		kills_this_run += 1

func _on_run_ended() -> void:
	flush_to_disk()

func _on_run_ended_with_result(_result: Dictionary) -> void:
	flush_to_disk()

func reset_run_counters() -> void:
	## Called by RunData.reset_for_new_run().
	_per_run.clear()
	kills_this_run = 0    ## Phase 6 D-S-05

func flush_to_disk() -> void:
	if _per_run.is_empty():
		return  ## Pitfall 3 mitigation — second flush after player_died + run_ended sees empty dict.

	var existing: Dictionary = _read_stats_file()
	var totals: Dictionary = existing.get("totals", {})

	## Pitfall 2: JSON has no integer type. Coerce on read before merging.
	for id in totals.keys():
		totals[id] = int(totals[id])
	for id in _per_run.keys():
		totals[id] = totals.get(id, 0) + int(_per_run[id])

	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"totals": totals,
		"runs_recorded": int(existing.get("runs_recorded", 0)) + 1,
		"last_updated": Time.get_datetime_string_from_system(true)
	}
	_write_stats_file(payload)

	## D-B-02 + Pitfall 3: clear per-run after flush so a single run is only counted once
	## even if both Events.player_died and Events.run_ended fire.
	_per_run.clear()

func _read_stats_file() -> Dictionary:
	if not FileAccess.file_exists(STATS_PATH):
		return {}
	var file := FileAccess.open(STATS_PATH, FileAccess.READ)
	if file == null:
		push_error("RunStats: could not open %s for reading" % STATS_PATH)
		return {}
	var text: String = file.get_as_text()
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_warning("RunStats: %s is malformed, ignoring" % STATS_PATH)
		return {}
	return parsed

func _write_stats_file(payload: Dictionary) -> void:
	var file := FileAccess.open(STATS_PATH, FileAccess.WRITE)
	if file == null:
		push_error("RunStats: could not open %s for writing" % STATS_PATH)
		return
	file.store_string(JSON.stringify(payload, "\t"))
