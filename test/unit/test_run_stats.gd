extends GutTest

## RED tests for RunStats autoload (Phase 5 Plan 03). All tests must FAIL on Wave 0 — RunStats does not exist yet.
##
## Tests encode contracts from 05-RESEARCH.md §Pattern 4 (RunStats autoload),
## §Pitfall 2 (JSON int->float drift), and §Pitfall 3 (double-counting on flush).
##
## Wave 0 expectation:
##   - RunStats autoload does not exist; `Engine.has_singleton("RunStats")` returns false.
##   - Plan 02's note suggested `if RunStats != null` as a guard, but GDScript treats
##     undeclared autoloads as parse errors. We use dynamic node lookup via
##     `_get_run_stats()` so this file parses even without the autoload.
##   - Each test fails at assertion time. Plan 03 wires the autoload to make these GREEN.

const STATS_PATH := "user://card_stats.json"

## Dynamic lookup so the file parses on Wave 0 (before the RunStats autoload exists).
## Once Plan 03 registers RunStats as an autoload at /root/RunStats, this returns the node.
func _get_run_stats() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null("RunStats")

func before_each() -> void:
	## Reset RunStats counters if the autoload exists yet.
	var rs := _get_run_stats()
	if rs != null and rs.has_method("reset_run_counters"):
		rs.call("reset_run_counters")
	## Clean up persisted JSON to avoid cross-test pollution (RESEARCH §Validation Architecture).
	if FileAccess.file_exists(STATS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STATS_PATH))
	## Reset RunData for predictable preconditions.
	RunData.deck.assign(["strike", "defend"])
	RunData.credits = 0

func after_each() -> void:
	if FileAccess.file_exists(STATS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STATS_PATH))

## --- 1. Counter increment on card_played ---------------------------------

func test_card_played_increments_per_card() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	assert_not_null(strike, "Guard: strike must be registered by CardRegistry")
	Events.card_played.emit(strike)
	Events.card_played.emit(strike)
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist (Plan 03 wires /root/RunStats)")
	var per_run: Dictionary = rs.get("_per_run") if rs != null else {}
	assert_eq(int(per_run.get("strike", 0)), 2,
		"Two card_played emissions must increment RunStats._per_run['strike'] to 2 (D-B-01)")

## --- 2. Reset clears counters --------------------------------------------

func test_reset_clears_counters() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	Events.card_played.emit(strike)
	Events.card_played.emit(strike)
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist")
	if rs != null:
		rs.call("reset_run_counters")
	var per_run: Dictionary = rs.get("_per_run") if rs != null else {"strike": 999}
	assert_true(per_run.is_empty(),
		"reset_run_counters() must clear all per-run counters")

## --- 3. RunData.reset_for_new_run triggers RunStats reset ----------------

func test_run_data_reset_clears_run_stats() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	Events.card_played.emit(strike)
	RunData.reset_for_new_run()
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist (Plan 03)")
	var per_run: Dictionary = rs.get("_per_run") if rs != null else {"strike": 999}
	assert_true(per_run.is_empty(),
		"RunData.reset_for_new_run() must call RunStats.reset_run_counters() as last action (D-B-01)")

## --- 4. Flush writes valid JSON ------------------------------------------

func test_flush_writes_valid_json() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	Events.card_played.emit(strike)
	Events.card_played.emit(strike)
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist")
	if rs != null:
		rs.call("flush_to_disk")
	assert_true(FileAccess.file_exists(STATS_PATH),
		"card_stats.json must exist after flush_to_disk()")
	var file := FileAccess.open(STATS_PATH, FileAccess.READ)
	assert_not_null(file, "card_stats.json must be readable after flush")
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	assert_true(parsed is Dictionary,
		"flushed JSON must parse to Dictionary; got " + str(typeof(parsed)))
	if not (parsed is Dictionary):
		return
	var totals: Dictionary = (parsed as Dictionary).get("totals", {})
	assert_true(int(totals.get("strike", 0)) >= 1,
		"flushed JSON.totals['strike'] must be >= 1")

## --- 5. Accumulation across simulated runs -------------------------------

func test_flush_accumulates_across_simulated_runs() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	var defend: CardData = CardRegistry.get_card("defend")
	assert_not_null(strike)
	assert_not_null(defend)
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist")
	## Run 1: 2x strike
	Events.card_played.emit(strike)
	Events.card_played.emit(strike)
	if rs != null:
		rs.call("flush_to_disk")
	## Run 2: 3x defend
	Events.card_played.emit(defend)
	Events.card_played.emit(defend)
	Events.card_played.emit(defend)
	if rs != null:
		rs.call("flush_to_disk")
	var file := FileAccess.open(STATS_PATH, FileAccess.READ)
	assert_not_null(file)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text) as Dictionary
	if parsed == null:
		assert_true(false, "Parsed JSON must be non-null Dictionary")
		return
	var totals: Dictionary = parsed.get("totals", {})
	assert_eq(int(totals.get("strike", 0)), 2,
		"Across two flushes, totals['strike'] must accumulate to 2")
	assert_eq(int(totals.get("defend", 0)), 3,
		"Across two flushes, totals['defend'] must accumulate to 3")
	assert_eq(int(parsed.get("runs_recorded", 0)), 2,
		"runs_recorded must equal 2 after two flushes")

## --- 6. JSON roundtrip preserves integer counts (Pitfall 2) --------------

func test_json_roundtrip_preserves_integer_counts() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	for i in range(7):
		Events.card_played.emit(strike)
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist")
	if rs != null:
		rs.call("flush_to_disk")
	var file := FileAccess.open(STATS_PATH, FileAccess.READ)
	assert_not_null(file, "card_stats.json must exist after flush")
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	assert_true(parsed is Dictionary, "Parsed JSON must be Dictionary")
	if not (parsed is Dictionary):
		return
	var totals: Dictionary = (parsed as Dictionary).get("totals", {})
	assert_eq(int(totals.get("strike", 0)), 7,
		"Strike counter must roundtrip as 7 (int coercion required — Pitfall 2)")

## --- 7. Flush clears _per_run after write (Pitfall 3) --------------------

func test_flush_clears_per_run_after_write() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	Events.card_played.emit(strike)
	Events.card_played.emit(strike)
	var rs := _get_run_stats()
	assert_not_null(rs, "RunStats autoload must exist")
	if rs != null:
		rs.call("flush_to_disk")
	var per_run: Dictionary = rs.get("_per_run") if rs != null else {"strike": 999}
	assert_true(per_run.is_empty(),
		"flush_to_disk() must clear _per_run after writing (Pitfall 3: prevents double-count on player_died + run_ended)")

## --- 8. player_died triggers flush --------------------------------------

func test_player_died_triggers_flush_to_disk() -> void:
	var strike: CardData = CardRegistry.get_card("strike")
	Events.card_played.emit(strike)
	Events.player_died.emit()
	assert_true(FileAccess.file_exists(STATS_PATH),
		"player_died signal must trigger RunStats.flush_to_disk() — card_stats.json must exist")
	if not FileAccess.file_exists(STATS_PATH):
		return
	var file := FileAccess.open(STATS_PATH, FileAccess.READ)
	var text := file.get_as_text()
	file.close()
	assert_true(text.find("strike") != -1,
		"flushed card_stats.json must contain 'strike' counter")
