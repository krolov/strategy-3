extends GutTest

## Phase 6 06-02 Task 1: tests for RunStats.kills_this_run telemetry (D-S-05).
## Increments on Events.combat_ended(true); stays 0 on combat_ended(false);
## resets via RunStats.reset_run_counters() (dragged in by RunData.reset_for_new_run()).

func before_each() -> void:
	RunStats.reset_run_counters()

func after_each() -> void:
	RunStats.reset_run_counters()

func test_combat_ended_victory_increments_kills() -> void:
	Events.combat_ended.emit(true)
	Events.combat_ended.emit(true)
	assert_eq(RunStats.kills_this_run, 2, "Two victories must yield kills_this_run == 2")

func test_combat_ended_defeat_does_not_increment() -> void:
	Events.combat_ended.emit(false)
	assert_eq(RunStats.kills_this_run, 0, "Defeat must not increment kills_this_run")

func test_reset_for_new_run_clears_kills() -> void:
	Events.combat_ended.emit(true)
	assert_eq(RunStats.kills_this_run, 1, "Sanity: one victory yields kills_this_run == 1")
	RunData.reset_for_new_run()
	assert_eq(RunStats.kills_this_run, 0, "RunData.reset_for_new_run() must reset kills_this_run via RunStats.reset_run_counters()")
