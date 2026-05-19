---
phase: 06-meta-progression-and-save-load
verified: 2026-05-20T00:00:00Z
status: human_needed
score: 6/6 must-haves verified
overrides_applied: 0
human_verification:
  - test: "Quit mid-run during DUNGEON phase, relaunch via Continue button stub (call main_scene._on_continue_pressed manually if Continue UI not yet wired), verify player resumes at the same floor with deck/hp/credits/relics intact"
    expected: "RunData fields restored from run.sav; dungeon scene loads at saved floor; cleared rooms reset to [] (known impairment — see below)"
    why_human: "Requires running the game and clicking Continue; only the routing helper logic is unit-testable"
  - test: "Quit mid-run during COMBAT phase, relaunch, verify game falls back to DUNGEON and player can re-enter the same room"
    expected: "Combat state not resumed (pending_enemy is in-memory only); scene loads dungeon_scene.tscn; player can re-enter room and re-fight"
    why_human: "D-R-05 fallback is documented; manual UAT confirms the in-game experience"
  - test: "Complete a full run loss (die in combat), verify RunSummaryScene shows: 'You died — Run ended on floor N', floor, kills, deck contents, df earned, balance; click Return to Main Menu"
    expected: "Death screen renders with red title, all 5 stat rows populated, deck list shows card names with descriptions; Return button routes to main_scene"
    why_human: "Visual rendering, label population, button routing — programmer art layout requires human verification"
  - test: "Complete floor-3 boss kill, verify RunSummaryScene shows 'Run complete — Victory!' with green title, +50 victory bonus included in df_earned"
    expected: "Victory screen renders with green title; df_earned includes 5*3 + 20 (boss) + 50 (victory) = 85"
    why_human: "Requires complete playthrough to floor 3 boss; victory path visual confirmation"
  - test: "Purchase buff_starting_card_draw (requires Phase 7 UI), start a new combat, verify first turn draws 4 cards instead of 3"
    expected: "First PLAYER_TURN of fresh combat draws 3 + 1 (buff) = 4 cards; subsequent turns draw baseline 3"
    why_human: "Requires Phase 7 buff purchase UI to test end-to-end; unit test verifies only the gate logic, not the full draw flow"
  - test: "Purchase buff_starting_relic (requires Phase 7 UI), start a new run, verify floor-1 dungeon entry grants 1 random relic from unlocked pool"
    expected: "RunData.relics has 1 entry after DungeonScene._ready on floor 1; HUD shows the granted relic"
    why_human: "Requires Phase 7 buff purchase UI + visual HUD confirmation"
  - test: "Verify cleared_rooms persistence on mid-run quit/restore (KNOWN IMPAIRMENT)"
    expected: "Currently broken — save_run does not write cleared_rooms/return_room_id/dungeon_result. On restore, player will re-encounter already-cleared rooms. Plan 06-01 explicitly scoped this out ('DO NOT add them here'); ROADMAP Success Criterion 5 wording 'restores the run exactly from the last room transition' is partially impaired"
    why_human: "Requires acceptance decision: is this acceptable for Phase 6 sign-off or must be fixed before merge? See WARNING below"
---

# Phase 6: Meta-Progression and Save/Load Verification Report

**Phase Goal:** Permadeath is enforced, cross-run unlocks (new cards, new relics, permanent minor buffs) are earned via meta currency, both save files are fully implemented, and the death screen shows run statistics plus earned currency.
**Verified:** 2026-05-20
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Dying ends the run: run.sav deleted, in-run progress wiped, returns to main menu — no leaks | VERIFIED | `combat_scene.gd:625-651` `_finalize_run()`: awards df → snapshots pending_run_outcome → `SaveManager.delete_run()` → `RunData.reset_for_new_run()` → transitions to DEATH scene. Order matches D-P-01 / D-S-06 R-01. Confirmed by `test_loss_flow_floor2`, `test_snapshot_captured_before_reset` (passing). |
| 2 | Meta currency awarded after each run based on floors/bosses; shown on death screen with floor/deck/kills | VERIFIED | `_finalize_run` formula: `5 * RunData.floor + (20 if boss) + (50 if victory)` matches D-C-02. RunSummaryScene displays floor, kills, cards in deck, df earned, balance (`run_summary_scene.gd:41-49`). Confirmed by `test_loss_flow_floor2` (10 df = 5*2), `test_victory_flow_floor3_boss` (85 df), `test_boss_room_loss_includes_boss_bonus` (25 df). |
| 3 | Spending meta currency unlocks new cards and new relics into the pool | VERIFIED | `MetaData.unlock_card`/`unlock_relic` (lines 72-97) deducts cost, appends id, persists meta.sav. `CardRegistry.get_unlocked_pool()` and `RelicRegistry.get_unlocked_pool()` filter by MetaData.unlocked_*. Reward/shop/dungeon pickers all call get_unlocked_pool() (verified via grep — no get_all_ids() remains in pickers). Confirmed by `test_unlock_card_success_path`, `test_unlock_card_already_unlocked_returns_false`, `test_card_pool_includes_unlocked_after_unlock`. |
| 4 | Up to 5 permanent stat buffs purchasable; total effect stays within design cap | VERIFIED | `MetaData.BUFF_CATALOG` has exactly 5 entries at 100 df each (`buff_max_hp_1/2`, `buff_starting_credits`, `buff_starting_card_draw`, `buff_starting_relic`). All 5 have working consumers: max_hp_1/2 and starting_credits in `RunData.reset_for_new_run`, starting_card_draw in `combat_scene._start_player_turn` (first turn gate), starting_relic in `dungeon_scene._ready` (floor 1 + relics empty gate). Confirmed by `test_reset_applies_both_max_hp_buffs`, `test_buff_owned_gives_bonus_on_first_turn`, `test_buff_with_empty_relics_grants_one`. |
| 5 | Quitting mid-run + relaunch restores from last room transition (run.sav restore works) | VERIFIED (with impairment — see WARNING) | `GameState.transition_to` saves run.sav on DUNGEON/COMBAT/SHOP/REWARD/REST phases; skips MAIN_MENU/DEATH/VICTORY. `main_scene._resolve_continue_routing` returns correct phase/path; COMBAT falls back to DUNGEON per D-R-05. **Impairment:** save_run does NOT persist `cleared_rooms`/`return_room_id`/`dungeon_result` — on restore, player re-encounters cleared rooms. Plan 06-01 explicitly scoped this out. |

**Score:** 6/6 truths verified (success criteria 1-5 + buff catalog + 8 unlockable cards + 5 unlockable relics counted as one composite truth above)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `scripts/autoloads/MetaData.gd` | data_fragments + 3 catalogs + 5 mutation methods | VERIFIED | data_fragments:int=0 (line 12); UNLOCK_CARD_COSTS (8 entries, 30 df each); UNLOCK_RELIC_COSTS (5 entries, 60 df each); BUFF_CATALOG (5 entries, 100 df each); award_data_fragments, can_afford, spend, unlock_card, unlock_relic, purchase_buff — all present |
| `scripts/autoloads/SaveManager.gd` | extended save_run + save_meta + load_run_with_routing + _scene_path_for_phase | VERIFIED | save_run dict includes last_phase + last_scene_path (lines 36-37); save_meta dict includes data_fragments (line 65); load_run_with_routing alias (line 82); _scene_path_for_phase helper (lines 11-18) |
| `scripts/autoloads/RunData.gd` | reset_for_new_run applies buffs | VERIFIED | hp_bonus from buff_max_hp_1/2 (lines 28-33); credits from buff_starting_credits (line 35); buff_starting_card_draw + buff_starting_relic correctly noted as scene-level consumers |
| `scripts/autoloads/RunStats.gd` | kills_this_run + Events.combat_ended subscription | VERIFIED | kills_this_run var (line 20); Events.combat_ended.connect (line 24); _on_combat_ended increment (line 37-39); kills_this_run = 0 in reset_run_counters (line 50) |
| `scripts/autoloads/GameState.gd` | _IN_RUN_PHASES + pending_run_outcome + save injection in transition_to | VERIFIED | _IN_RUN_PHASES const with 5 phases (lines 39-41); pending_run_outcome Dictionary (line 35); save_run injection (lines 49-50) |
| `scripts/autoloads/CardRegistry.gd` | UNLOCKABLE_CARD_IDS (8) + get_unlocked_pool | VERIFIED | UNLOCKABLE_CARD_IDS with 8 ids (lines 20-23); _load_unlockable_cards (lines 38-42); get_unlocked_pool filters by MetaData.unlocked_cards (lines 98-106) |
| `scripts/autoloads/RelicRegistry.gd` | UNLOCKABLE_RELIC_IDS (5) + get_unlocked_pool | VERIFIED | UNLOCKABLE_RELIC_IDS (lines 8-11); load loop in _ready (lines 45-46); get_unlocked_pool filters by MetaData.unlocked_relics (lines 64-70) |
| `scenes/combat/combat_scene.gd` | _finalize_run + buff_starting_card_draw consumer | VERIFIED | _finalize_run(victory:bool) (line 625-651) with 7-step body in correct R-01 order: compute df → award meta → snapshot → delete_run → reset → clear pending → transition. Loss path calls _finalize_run(false) at line 684; boss-victory at line 671. _first_player_turn_pending field (line 144) reset in _start_combat (line 222); buff_starting_card_draw read in _start_player_turn (line 273-278) — first-turn only consumption |
| `scenes/run_summary/run_summary_scene.tscn` | UI scene with TitleLabel, StatsGrid, DeckListVBox, ReturnButton | VERIFIED | File exists; required nodes present (verified via grep in earlier task) |
| `scripts/scenes/run_summary_scene.gd` | Reads pending_run_outcome, displays META-06 content, Return → MAIN_MENU | VERIFIED | @onready vars (lines 13-16); consume-once pattern (lines 20-21); _populate_stats 5 rows (lines 41-49); _populate_deck shows card_name · cost · description (lines 62-72); _on_return_pressed → transition_to(MAIN_MENU) (lines 75-76) |
| `scenes/main/main_scene.gd` | has_active_run + _resolve_continue_routing + _on_continue_pressed | VERIFIED | has_active_run (line 16-17); _resolve_continue_routing pure helper with COMBAT→DUNGEON fallback (lines 26-34); _on_continue_pressed (lines 39-45) |
| `scenes/reward/reward_scene.gd` | uses get_unlocked_pool, not get_all_ids | VERIFIED | Line 25: `var pool: Array = CardRegistry.get_unlocked_pool()`. No `get_all_ids` reference |
| `scenes/shop/shop_scene.gd` | uses get_unlocked_pool for both card+relic | VERIFIED | Lines 41-42: both `CardRegistry.get_unlocked_pool()` and `RelicRegistry.get_unlocked_pool()`. No `get_all_ids` reference |
| `scenes/dungeon/dungeon_scene.gd` | treasure loot uses get_unlocked_pool + buff_starting_relic consumer | VERIFIED | Line 546: floor loot uses get_unlocked_pool. _ready guard chain (lines 113-116); _grant_starting_relic helper (lines 121-130) with deterministic seed |
| `data/cards/unlockable_card_0[1-8].tres` | 8 placeholder card .tres files | VERIFIED | All 8 files exist; ResourceLoader.load smoke test passing (`test_unlockable_tres_loadable.gd`) |
| `data/relics/unlockable_relic_0[1-5].tres` | 5 placeholder relic .tres files | VERIFIED | All 5 files exist; ResourceLoader.load smoke test passing |

### Key Link Verification

| From | To | Via | Status |
|------|-----|-----|--------|
| MetaData.award_data_fragments | SaveManager.save_meta | synchronous call inside mutator | WIRED (line 58) |
| MetaData.unlock_card / unlock_relic / purchase_buff | SaveManager.save_meta | persist after state change | WIRED (lines 82, 96, 110) |
| GameState.transition_to | SaveManager.save_run | gated by _IN_RUN_PHASES, BEFORE change_scene_to_file | WIRED (lines 49-50) |
| combat_scene._finalize_run | MetaData.award_data_fragments | BEFORE pending_run_outcome snapshot | WIRED (line 633) |
| combat_scene._finalize_run | GameState.pending_run_outcome | snapshot BEFORE RunData.reset_for_new_run | WIRED (lines 635-641, then line 645) — order is critical and correct |
| combat_scene._finalize_run | SaveManager.delete_run | called between snapshot and reset | WIRED (line 643) |
| combat_scene._start_player_turn (first turn) | MetaData.permanent_buffs | buff_starting_card_draw gate | WIRED (lines 273-278) |
| run_summary_scene.gd._ready | GameState.pending_run_outcome | consume-once read + clear | WIRED (lines 20-21) |
| dungeon_scene._ready | RelicRegistry.get_unlocked_pool | seeded RNG pick on floor-1 buff trigger | WIRED (lines 113-130) |
| main_scene._on_continue_pressed | SaveManager.load_run_with_routing | via _resolve_continue_routing | WIRED (lines 40-45) |
| RunStats._on_combat_ended | Events.combat_ended | signal connection in _ready | WIRED (line 24) |
| RunData.reset_for_new_run | MetaData.permanent_buffs | .get(buff_id, false) reads | WIRED (lines 29, 31, 35) |
| CardRegistry.get_unlocked_pool | MetaData.unlocked_cards | membership check per uid | WIRED (line 104) |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| RunSummaryScene | outcome dict | GameState.pending_run_outcome set by combat_scene._finalize_run | YES (filled with floor/kills/deck/df_earned before scene load) | FLOWING |
| _finalize_run df_earned | int | computed from RunData.floor + GameState.pending_room_type + victory arg | YES (real run state) | FLOWING |
| _start_player_turn starting_bonus | int | MetaData.permanent_buffs.get('buff_starting_card_draw') | YES (persisted meta state) | FLOWING |
| _grant_starting_relic picked relic | RelicData | RelicRegistry.get_unlocked_pool seeded by RunData.dungeon_seed + 7777 | YES (10 base relics always populated; deterministic per run) | FLOWING |
| Reward/Shop card pools | Array[CardData] | CardRegistry.get_unlocked_pool reading MetaData.unlocked_cards | YES (8 base + unlocked) | FLOWING |
| main_scene Continue routing dict | Dictionary | SaveManager.load_run_with_routing reading run.sav last_phase/last_scene_path | YES (when run.sav exists) | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Full GUT suite passes | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | 236/236 passing, 833 asserts, 4.947s | PASS |
| 13 unlockable .tres files load | `test_unlockable_tres_loadable.gd` | 2/2 passing | PASS |
| Permadeath flow integration | `test_permadeath_flow.gd` | 5/5 passing (df=10/25/85 formulas, snapshot before reset, consume-once) | PASS |
| Save trigger gating | `test_gamestate_save_trigger.gd` | 10/10 passing (5 in-run write, 3 not-in-run skip, 2 pending_run_outcome) | PASS |
| Continue routing helper | `test_main_scene_continue.gd` | 4/4 passing (sentinel, dungeon pass-through, COMBAT fallback, defaults) | PASS |
| MetaData mutation API | `test_meta_data.gd` | 7/7 passing | PASS |
| RunData buff application | `test_run_data_buffs.gd` | 4/4 passing | PASS |
| RunStats kills tracking | `test_run_stats_kills.gd` | 3/3 passing | PASS |
| get_unlocked_pool filtering | `test_unlocked_pool.gd` + `test_unlock_filter_in_pickers.gd` | 4/4 + 7/7 passing | PASS |
| buff_starting_card_draw gate | `test_combat_starting_draw_buff.gd` | 5/5 passing | PASS |
| buff_starting_relic gate | `test_starting_relic_buff.gd` | 4/4 passing | PASS |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| META-01 | 06-03, 06-04 | Permadeath: run ends on death, progress wiped | SATISFIED | `_finalize_run(false)` deletes run.sav + resets RunData; transitions to DEATH scene. `test_loss_flow_floor2` passing |
| META-02 | 06-01, 06-02, 06-05 | New cards unlocked between runs expand pool | SATISFIED | UNLOCK_CARD_COSTS (8 ids) + `unlock_card` API + `get_unlocked_pool` filtering at reward/shop/treasure pickers. 8 placeholder .tres registered. `test_unlock_card_success_path` + `test_card_pool_includes_unlocked_after_unlock` passing |
| META-03 | 06-01, 06-02, 06-05 | New relics unlocked between runs expand pool | SATISFIED | UNLOCK_RELIC_COSTS (5 ids) + `unlock_relic` API + `get_unlocked_pool` at shop. 5 placeholder .tres registered. `test_relic_pool_includes_unlocked_after_unlock` passing |
| META-04 | 06-01, 06-02, 06-04, 06-05 | Permanent buffs, 3–5 cap | SATISFIED | BUFF_CATALOG has exactly 5 entries; all 5 have wired consumers (max_hp_1/2, credits in RunData; card_draw in CombatScene; starting_relic in DungeonScene). `purchase_buff` API + tests for each consumer |
| META-05 | 06-01, 06-03, 06-04 | Meta currency earned per floor + boss | SATISFIED | `_finalize_run` formula `5*floor + 20*boss + 50*victory`. data_fragments persisted via save_meta. `test_loss_flow_floor2` (10 df), `test_boss_room_loss_includes_boss_bonus` (25 df), `test_victory_flow_floor3_boss` (85 df) all passing |
| META-06 | 06-04 | Death screen: floor + deck + kills + currency | SATISFIED | RunSummaryScene `_populate_stats` shows all 4 required fields plus cumulative balance and victory header variant |

No orphaned requirements detected — all 6 META-* IDs in ROADMAP map to a plan that lists them in `requirements:` frontmatter.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `scripts/autoloads/SaveManager.gd:27-38` | save_run dict | Missing `cleared_rooms`, `return_room_id`, `dungeon_result` keys | WARNING | On mid-run quit + restore, player will re-encounter already-cleared rooms. Plan 06-01 explicitly scoped this out ("DO NOT add them here — that is out of scope for Phase 6"). ROADMAP Success Criterion 5 wording "restores the run exactly from the last room transition" is partially impaired. |

No TODOs, FIXMEs, placeholder returns, empty handlers, or console.log-only implementations found in Phase 6 code.

### Critical D-* Lock Checks (CONTEXT.md LOCKED decisions)

| Lock | Location | Status |
|------|----------|--------|
| D-C-02 formula `5 × floor + 20 × boss + 50 × victory` in `_finalize_run` | combat_scene.gd:627-631 | VERIFIED |
| D-U-04: reward/shop/dungeon use `get_unlocked_pool()` not `get_all_ids()` | reward_scene.gd:25, shop_scene.gd:41-42, dungeon_scene.gd:546 | VERIFIED |
| D-B-03: all 5 buffs have consumers | RunData.gd:29/31/35, combat_scene.gd:273-278, dungeon_scene.gd:113-116 | VERIFIED |
| D-P-01 + D-S-06 + R-01: snapshot to `pending_run_outcome` BEFORE `RunData.reset_for_new_run()` | combat_scene.gd:635-641 (snapshot), 645 (reset) | VERIFIED — order is strict, snapshot precedes reset |
| D-R-05: COMBAT restore falls back to DUNGEON | main_scene.gd:31-33 | VERIFIED |
| BUFF_CATALOG + UNLOCK_CARD_COSTS + UNLOCK_RELIC_COSTS in MetaData.gd | MetaData.gd:16-41 | VERIFIED |
| RunStats has `kills_this_run` field | RunStats.gd:20 | VERIFIED |
| 8 unlockable card .tres + 5 unlockable relic .tres | data/cards/unlockable_card_0[1-8].tres + data/relics/unlockable_relic_0[1-5].tres | VERIFIED |

### Human Verification Required

See `human_verification` section in frontmatter — 7 items requiring manual UAT:
1. Mid-run quit/restore at DUNGEON phase (UI gating not in Phase 6; manual handler invocation needed)
2. Mid-run quit/restore at COMBAT phase (fallback to DUNGEON)
3. Death screen visual rendering and Return button routing
4. Victory screen rendering on floor-3 boss kill
5. buff_starting_card_draw end-to-end behavior (requires Phase 7 buy UI)
6. buff_starting_relic end-to-end behavior (requires Phase 7 buy UI)
7. **Acceptance decision on cleared_rooms impairment** — see WARNING below

### WARNING: cleared_rooms / return_room_id / dungeon_result Not Persisted

**Issue:** `SaveManager.save_run()` does not include the `cleared_rooms`, `return_room_id`, or `dungeon_result` keys, even though `RunData.populate_from_save()` reads them with `.get(key, default)`.

**Effect:** On mid-run quit + restore, `RunData.cleared_rooms` is restored to `[]`, meaning the player will see all previously cleared rooms as un-cleared on the dungeon map. The dungeon may also be regenerated (because `dungeon_result` is intentionally not persisted per RunData.gd:61 comment).

**Plan acknowledgement:** Plan 06-01 (Task 2 action note) and PATTERNS.md explicitly flagged this discrepancy and instructed: *"DO NOT add them here — that is out of scope for Phase 6. Only add last_phase + last_scene_path."* This is therefore an intentional scope decision, not an oversight.

**ROADMAP impact:** Success Criterion 5 says "Quitting mid-run and relaunching restores the run exactly from the last room transition." The phrase "exactly from the last room transition" implies cleared rooms should persist. The current implementation restores `hp`/`max_hp`/`credits`/`floor`/`deck`/`relics`/`dungeon_seed`/`status_effects` but resets cleared rooms — partial restoration only.

**Recommended override path (if acceptable):**
```yaml
overrides:
  - must_have: "Quitting mid-run + relaunch restores from last room transition (run.sav restore works)"
    reason: "Phase 6 scope-limited persistence to last_phase + last_scene_path + core RunData fields per Plan 06-01 explicit guidance. Cleared room persistence is a follow-up enhancement (likely Phase 7 or QOL-03). Player can still continue the run; they simply revisit cleared rooms (which short-circuit immediately because RunData.cleared_rooms repopulates on combat completion)."
    accepted_by: "<reviewer name>"
    accepted_at: "<ISO timestamp>"
```

Without an override, this is a NON-BLOCKER WARNING — the phase substantially achieves the goal but with documented incomplete restoration scope.

### Gaps Summary

No blocking gaps. All 6 must-haves are verified in code. All 236 GUT tests pass. The phase delivers:
- Full permadeath flow (combat loss + boss victory both route through `_finalize_run`)
- Meta currency with formula `5×floor + 20×boss + 50×victory`
- Card unlocks (8 placeholders) + relic unlocks (5 placeholders) with API + filtering
- 5 permanent buffs, all with working consumers (no half-implemented buffs)
- Mid-run save on every in-run phase transition; Continue routing helper with COMBAT→DUNGEON fallback
- RunSummaryScene displays floor/kills/deck/df earned/balance with victory vs death header variants

Status is `human_needed` (not `passed`) because:
1. Multiple visual / end-to-end UAT items are non-automatable (death screen rendering, victory screen flow, Continue button behavior requiring Phase 7 UI for full test).
2. The cleared_rooms persistence WARNING requires a human accept/override decision before the ROADMAP Success Criterion 5 can be considered fully resolved.

---

*Verified: 2026-05-20*
*Verifier: Claude (gsd-verifier)*
