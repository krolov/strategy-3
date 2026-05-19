---
phase: 05-card-upgrades-and-balance
verified: 2026-05-19T00:00:00Z
status: human_needed
score: 6/6 must-haves verified (automated)
overrides_applied: 0
requirements_covered:
  - CARD-05
  - CARD-06
test_results:
  scripts: 18
  tests: 161
  passing: 161
  asserts: 590
  time_s: 4.909
  all_green: true
human_verification:
  - test: "RestScene 9-step UAT (Plan 05-04 deferred)"
    expected: "Scene transition Phase.REST works; upgradeable rows show base→plus; disabled rows for _plus and missing overlays; pick mutates deck (erase first match + append _plus); skip leaves deck untouched; both paths mark room cleared; re-entry to cleared rest room is blocked; upgraded card deals upgraded damage in subsequent combat"
    why_human: "Visual layout, real-time scene transitions, and end-to-end combat-after-upgrade flow cannot be verified via grep/unit tests"
  - test: "CARD-06 manual smoke A (credit-block)"
    expected: "Player with credits < 50 cannot complete the deck-removal flow; UI shows an error message and credits are not deducted"
    why_human: "ErrorLabel display + UI feedback timing has no automated coverage"
  - test: "CARD-06 manual smoke B (deck viewer reflects removal immediately)"
    expected: "After removing a card via the shop, the dungeon HUD deck viewer reflects the new count and contents on next open"
    why_human: "UI state sync between scenes — not exercised by unit tests"
---

# Phase 5: Card Upgrades and Balance — Verification Report

**Phase Goal:** Deliver card-upgrade system via rest-site rooms (each base card gets a _plus variant), add per-run pick-rate telemetry (`RunStats` autoload → `user://card_stats.json`), and validate CARD-06 (shop card-removal, shipped in Phase 4) has not regressed.

**Verified:** 2026-05-19
**Status:** human_needed (all automated checks PASS; user explicitly deferred two manual UATs)
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| #   | Truth                                                                              | Status     | Evidence                                                                                                              |
| --- | ---------------------------------------------------------------------------------- | ---------- | --------------------------------------------------------------------------------------------------------------------- |
| 1   | DungeonScene routes rest rooms to `Phase.REST` with a real scene (not stub)         | ✓ VERIFIED | `scenes/dungeon/dungeon_scene.gd:417-424` — `"rest"` case sets pending_room_id/_type, return_room_id, blocks movement, calls `GameState.transition_to(Phase.REST, "res://scenes/rest/rest_scene.tscn")`. D-R-06 re-entry guard at line 418 returns early if `room.cleared`. |
| 2   | RestScene exists with all 5 required functions and node tree matches @onready paths | ✓ VERIFIED | `scenes/rest/rest_scene.gd` defines `_populate_deck_list` (L17), `_is_upgradeable` (L44), `_on_card_picked` (L50), `_on_leave_pressed` (L56), `_exit_to_dungeon` (L60). `scenes/rest/rest_scene.tscn` node tree: `$TitleLabel` (L19), `$ScrollContainer/CardListVBox` (L33+L43), `$LeaveButton` (L48) — exact @onready path match. |
| 3   | 8 `.upgrade.tres` files exist for all base cards and CardRegistry assembles `_plus` variants | ✓ VERIFIED | `ls data/cards/*.upgrade.tres` returns all 8: strike, defend, fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off. `CardRegistry._build_upgraded_variants()` at `scripts/autoloads/CardRegistry.gd:28-38` scans `BASE_CARD_IDS` and registers `<id>_plus`. Sentinel contract (cost=-1, empty strings, empty effects array → inherit) at L46-60. Test `test_strike_plus_is_registered_after_boot` and `test_all_8_base_cards_have_plus_variant_registered` GREEN. |
| 4   | RunStats is the 8th autoload, accumulates `Events.card_played`, flushes on run-end | ✓ VERIFIED | `project.godot:28` registers RunStats as 8th autoload. `scripts/autoloads/RunStats.gd`: `_per_run: Dictionary` at L15, `_on_card_played` increments per id at L24-28, subscribes to `Events.card_played` + `Events.player_died` + `Events.run_ended` at L18-22, JSON flush at L40-63 with int coercion (Pitfall 2) and per_run clear (Pitfall 3). 8 GUT tests in `test_run_stats.gd` all GREEN. |
| 5   | `Events.run_ended` emits on victory path                                            | ✓ VERIFIED | `scenes/dungeon/dungeon_scene.gd:484`: `Events.run_ended.emit({"victory": true, "floor": RunData.floor})` inside `_show_victory_overlay()`. Signal declared in `scripts/autoloads/Events.gd:9`. |
| 6   | CARD-06 (shop card removal) Phase 4 code intact at expected lines                   | ✓ VERIFIED | `scenes/shop/shop_scene.gd:167-217` matches CONTEXT line range. `_on_remove_button_pressed` (L167), `_show_deck_list_for_removal` (L178), `_on_removal_card_selected` (L209), guards at L168-175 + L211, `RunData.credits -= REMOVAL_COST` at L214, `RunData.deck.erase(card_id)` at L215. `test_economy.gd` pre-existing CARD-06 tests 8/8 GREEN. |

**Score:** 6/6 observable truths verified (automated)

### Required Artifacts

| Artifact                                                  | Expected                                            | Status     | Details                                                                                                       |
| --------------------------------------------------------- | --------------------------------------------------- | ---------- | ------------------------------------------------------------------------------------------------------------- |
| `scenes/rest/rest_scene.gd`                               | RestScene controller with 5 funcs                   | ✓ VERIFIED | 68 LOC, all required funcs present, @onready paths match .tscn                                                |
| `scenes/rest/rest_scene.tscn`                             | TitleLabel, ScrollContainer/CardListVBox, LeaveButton | ✓ VERIFIED | Node tree at lines 19, 33-43, 48 matches @onready selectors                                                   |
| `scripts/autoloads/RunStats.gd`                           | 8th autoload, pick-rate aggregator                  | ✓ VERIFIED | Registered in `project.godot:28`; signal hookups + flush logic intact                                          |
| `data/cards/*.upgrade.tres` × 8                           | One per base card                                   | ✓ VERIFIED | All 8 files present: strike, defend, fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off    |
| `CardRegistry._build_upgraded_variants` + `_build_upgraded_variant` | Overlay merge with sentinels                | ✓ VERIFIED | Sentinel checks at `CardRegistry.gd:46-60`; deep_duplicate-based isolation; tests GREEN                       |
| `GameState.Phase.REST`                                    | Enum value for rest phase                            | ✓ VERIFIED | `scripts/autoloads/GameState.gd:5` — `enum Phase { ..., REST, ... }`                                          |
| `RunData.reset_for_new_run` calls `RunStats.reset_run_counters` | Per-run counter reset                          | ✓ VERIFIED | `scripts/autoloads/RunData.gd:36` — last line of reset func                                                    |

### Key Link Verification

| From                              | To                                       | Via                                                                  | Status     | Details                                                            |
| --------------------------------- | ---------------------------------------- | -------------------------------------------------------------------- | ---------- | ------------------------------------------------------------------ |
| DungeonScene `_handle_room_entry` | RestScene                                | `GameState.transition_to(REST, rest_scene.tscn)`                      | ✓ WIRED    | `dungeon_scene.gd:424`                                              |
| RestScene `_on_card_picked`       | RunData.deck                              | `RunData.deck.erase(id) + append(id+"_plus")`                          | ✓ WIRED    | `rest_scene.gd:52-53`                                               |
| RestScene `_exit_to_dungeon`      | RunData.cleared_rooms                     | append if not present (idempotent)                                    | ✓ WIRED    | `rest_scene.gd:62-65`                                               |
| RestScene `_populate_deck_list`   | CardRegistry                              | `CardRegistry.get_card(id)` + `get_card(id + "_plus")`                | ✓ WIRED    | `rest_scene.gd:22, 30`                                              |
| CombatScene card play             | RunStats                                  | `Events.card_played.emit(card_data)` → `RunStats._on_card_played`     | ✓ WIRED    | Events signal connected in `RunStats.gd:18`                          |
| RunData.reset_for_new_run         | RunStats                                  | `RunStats.reset_run_counters()`                                       | ✓ WIRED    | `RunData.gd:36`                                                     |
| DungeonScene victory              | RunStats flush                            | `Events.run_ended.emit({...})` → `RunStats._on_run_ended_with_result` | ✓ WIRED    | `dungeon_scene.gd:484` + `RunStats.gd:22, 33`                       |
| Events.player_died                | RunStats flush                            | `RunStats._on_run_ended` → `flush_to_disk`                            | ✓ WIRED    | `RunStats.gd:19, 30-31`                                             |

### Data-Flow Trace (Level 4)

| Artifact            | Data Variable      | Source                                                       | Produces Real Data | Status      |
| ------------------- | ------------------ | ------------------------------------------------------------ | ------------------ | ----------- |
| RestScene deck list | `RunData.deck`     | Authoritative in-memory deck written by Phase 2 combat/Phase 4 shop/reward | Yes — real per-run deck                | ✓ FLOWING   |
| RestScene rows      | `CardRegistry.get_card(id)` / `get_card(id + "_plus")` | CardRegistry `_cards` dict populated on _ready() from .tres + overlay tres | Yes — real CardData instances | ✓ FLOWING   |
| RunStats counters   | `_per_run`         | `Events.card_played` (emitted in `scenes/combat/combat_scene.gd` per CONTEXT) | Yes — real card plays | ✓ FLOWING   |
| RunStats JSON       | `user://card_stats.json` | `flush_to_disk` payload from `_per_run` + read-merge of existing JSON | Yes — real accumulation across runs | ✓ FLOWING   |

### Behavioral Spot-Checks

| Behavior                                                       | Command                                                                     | Result                              | Status   |
| -------------------------------------------------------------- | --------------------------------------------------------------------------- | ----------------------------------- | -------- |
| All 8 upgrade .tres files exist                                | `ls data/cards/*.upgrade.tres`                                              | 8 files listed                      | ✓ PASS   |
| RunStats is registered as 8th autoload                         | `grep RunStats project.godot`                                                | Line 28 — 8th entry                  | ✓ PASS   |
| Phase.REST enum value declared                                 | `grep -E "Phase\b.*REST" scripts/autoloads/GameState.gd`                    | Line 5 — `enum Phase { ..., REST, ... }` | ✓ PASS |
| Full GUT unit suite                                            | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | 161/161 passed, 590 asserts, 4.909s | ✓ PASS   |
| RestScene UAT (9 steps)                                        | Manual playtest                                                              | Deferred by user                    | ? SKIP   |
| CARD-06 smoke A (credit-block UX)                              | Manual playtest                                                              | Deferred by user                    | ? SKIP   |
| CARD-06 smoke B (deck viewer sync after removal)               | Manual playtest                                                              | Deferred by user                    | ? SKIP   |

### Requirements Coverage

| Requirement | Source Plan       | Description                                                          | Status      | Evidence                                                                                                                                                                                                            |
| ----------- | ----------------- | -------------------------------------------------------------------- | ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| CARD-05     | 05-02, 05-03, 05-04 | Каждая карта имеет улучшенную версию; апгрейд доступен на rest site | ✓ SATISFIED (automated); ? NEEDS HUMAN for UX | 8 overlays + CardRegistry _plus build (Plan 02) + RunStats (Plan 03) + RestScene + DungeonScene routing (Plan 04). All unit tests GREEN. UAT manual flow deferred. |
| CARD-06     | 05-05             | Карту можно удалить из деки в магазине за золото                     | ✓ SATISFIED (automated); ? NEEDS HUMAN for UX | Phase 4 shop_scene.gd:167-217 intact byte-for-byte; `test_economy.gd` CARD-06 tests GREEN; smoke checks A & B deferred.                                                                                              |

No orphaned requirements found — REQUIREMENTS.md maps exactly CARD-05 + CARD-06 to Phase 5 and both are claimed by plans.

### Anti-Patterns Found

| File                                            | Line  | Pattern                                | Severity | Impact                                                                                       |
| ----------------------------------------------- | ----- | -------------------------------------- | -------- | -------------------------------------------------------------------------------------------- |
| (none)                                          | —     | —                                      | —        | No TODO/FIXME/PLACEHOLDER comments, no stub returns, no hardcoded empty render targets, no console-log-only handlers. RestScene, RunStats, CardRegistry overlay code are all substantive (10+ LOC each, real wiring). |

### Human Verification Required

Three items deferred by the user during phase execution. They MUST be exercised before milestone v1.0 sign-off (the orchestrator will own scheduling).

#### 1. RestScene 9-step UAT (Plan 05-04 deferred)

**Test:** Run a real-game flow that enters a rest room from DungeonScene, checks row rendering, picks a card, returns to the dungeon, re-enters the same cleared room (should not re-trigger), plays the upgraded card in the next combat.
**Expected:** Scene transition Phase.REST works; upgradeable rows show base→plus; disabled rows for `_plus` and missing overlays; pick mutates deck (erase first match + append `_plus`); skip leaves deck untouched; both paths mark room cleared; re-entry is blocked; upgraded card deals upgraded damage.
**Why human:** Visual layout, real-time scene transitions, and combat-after-upgrade flow cannot be verified via grep/unit tests.

#### 2. CARD-06 Smoke A — Credit-block

**Test:** Enter shop with < 50 credits and click Remove.
**Expected:** Removal flow is blocked (no list opens or list closes); ErrorLabel shows "Not enough credits."; credits and deck unchanged.
**Why human:** ErrorLabel display + UI feedback timing has no automated coverage.

#### 3. CARD-06 Smoke B — Deck viewer reflects removal immediately

**Test:** Remove a card via shop, return to dungeon, open the deck viewer.
**Expected:** Deck viewer count and contents reflect the post-removal deck on next open.
**Why human:** UI state sync between scenes — not exercised by unit tests.

### Gaps Summary

No code-level gaps. Phase 5 delivered all six observable truths required by the goal: rest-site routing is real, RestScene controller and scene tree are correct, 8 overlay tres files exist, CardRegistry assembles `_plus` variants on boot, RunStats accumulates and flushes pick-rate telemetry, and CARD-06 shop code remains byte-untouched. The unit suite at 161/161 GREEN (was the same count at start; phase added tests by repurposing the RED tests written in Plan 01).

The only outstanding work is **manual playtest** of three UX-level checks that the user explicitly deferred from this session. These do not block phase completion — but they SHOULD be run before milestone v1.0 sign-off because they cover behavior with no automated proxy (scene-transition UX, error UI feedback, cross-scene UI sync).

## Recommendations for Milestone v1.0 Sign-Off

1. **Run the 9-step RestScene UAT** before declaring v1.0 ready. It is the only end-to-end check that the upgraded card actually deals upgraded damage in combat.
2. **Run CARD-06 smoke A & B** to confirm error UI and deck-viewer sync behave as expected post-Phase 5.
3. **Read `user://card_stats.json` after 2-3 full dev playtest runs** to apply the D-B-03 "no card > 40% of totals" balance check. If a card dominates, edit its `.tres` or `.upgrade.tres` numbers; no code changes needed.
4. Consider adding a one-shot integration test that loads `scenes/rest/rest_scene.tscn` headless and asserts `_populate_deck_list` produces the expected number of enabled rows for a synthetic deck — this would close the only Level-4 gap that currently relies on manual UAT.

---

*Verified: 2026-05-19*
*Verifier: Claude (gsd-verifier)*
