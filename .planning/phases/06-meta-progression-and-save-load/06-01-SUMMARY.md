---
phase: 06-meta-progression-and-save-load
plan: 01
subsystem: meta-progression
tags: [meta-progression, save-load, gdscript, autoload, gut]
requires:
  - "scripts/autoloads/SaveManager.gd (existing FileAccess + var_to_bytes I/O)"
  - "scripts/autoloads/MetaData.gd (existing populate_from_save pattern)"
  - "scripts/autoloads/GameState.gd (Phase enum for last_phase mapping)"
provides:
  - "MetaData.data_fragments currency + award/spend API"
  - "MetaData.unlock_card / unlock_relic (cost-gated, persisted)"
  - "MetaData.purchase_buff (catalog-validated, persisted)"
  - "MetaData.BUFF_CATALOG / UNLOCK_CARD_COSTS / UNLOCK_RELIC_COSTS constants for Phase 7 UI"
  - "SaveManager save_run with last_phase + last_scene_path (mid-run restore foundation)"
  - "SaveManager save_meta with data_fragments key"
  - "SaveManager.load_run_with_routing (D-R-04 routing contract alias)"
affects:
  - "scripts/autoloads/MetaData.gd"
  - "scripts/autoloads/SaveManager.gd"
  - "test/unit/test_meta_data.gd (NEW)"
  - "test/unit/test_save_manager.gd (extended)"
tech-stack:
  added: []
  patterns:
    - "Guard → deduct → persist (mirrors ShopScene buy guards at shop_scene.gd:132-150)"
    - "Forward-compat populate via .get(key, default) (D-V-01)"
    - "Synchronous SaveManager.save_meta(self) on every mutation (D-C-04)"
key-files:
  created:
    - "test/unit/test_meta_data.gd"
  modified:
    - "scripts/autoloads/MetaData.gd"
    - "scripts/autoloads/SaveManager.gd"
    - "test/unit/test_save_manager.gd"
decisions:
  - "D-C-04 single persist per mutation: unlock_* / purchase_buff inline the spend logic instead of calling spend() to avoid two save_meta() writes per operation (idempotent but wasteful I/O). Deviation from PATTERNS.md sketch, documented inline."
  - "D-R-04 load_run_with_routing kept as a thin alias of load_run() — explicit grep-able contract for Phase 7 main_scene._on_continue_pressed."
  - "All Phase 6 keys forward-compat by default (data_fragments, last_phase, last_scene_path) — old saves load without crash via .get(key, default)."
metrics:
  duration: "~25 minutes"
  completed: "2026-05-20"
  tasks: 3
  files_touched: 4
  tests_added: 10
  tests_passing: "171/171 full suite, 7/7 test_meta_data, 11/11 test_save_manager"
---

# Phase 6 Plan 01: MetaData + SaveManager schema extension — Summary

**One-liner:** Data Fragments currency + unlock/buff catalog + synchronous mutation API in MetaData, plus extended save_run/save_meta schemas with routing-aware load helper — the foundation Phases 06-02/03/04 depend on.

## What Was Built

### MetaData.gd

- New typed field `data_fragments: int = 0` (D-C-03).
- Three constants exposing Phase 6 catalogs (consumed by Phase 7 UI):
  - `UNLOCK_CARD_COSTS` — 8 entries, all `unlockable_card_0N`, cost 30 df each.
  - `UNLOCK_RELIC_COSTS` — 5 entries, all `unlockable_relic_0N`, cost 60 df each.
  - `BUFF_CATALOG` — 5 entries (`buff_max_hp_1`, `buff_starting_credits`, `buff_starting_card_draw`, `buff_max_hp_2`, `buff_starting_relic`), all `{description, cost: 100}`.
- Six-method mutation API, each persisting synchronously via `SaveManager.save_meta(self)`:
  - `award_data_fragments(n: int)` — early-return on `n <= 0`.
  - `can_afford(cost: int) -> bool`.
  - `spend(cost: int) -> bool` — generic affordable-deduct primitive.
  - `unlock_card(id: String) -> bool` — guards: already-unlocked, unknown id, insufficient df.
  - `unlock_relic(id: String) -> bool` — same shape as unlock_card.
  - `purchase_buff(buff_id: String) -> bool` — guards: unknown id, already owned, insufficient df.
- `populate_from_save` reads `data_fragments` with default 0 (forward-compat).

### SaveManager.gd

- New `_scene_path_for_phase(phase: int) -> String` helper mapping all 5 in-run phases (DUNGEON/COMBAT/SHOP/REWARD/REST) to their `.tscn` paths with a DUNGEON fallback.
- `save_run` dict literal extended with two keys at the end (preserves every existing key):
  - `"last_phase": int(GameState.current_phase)`
  - `"last_scene_path": _scene_path_for_phase(int(GameState.current_phase))`
- `save_meta` dict literal extended with one key: `"data_fragments": meta_data.data_fragments`.
- New `load_run_with_routing() -> Dictionary` — pure alias of `load_run()` so the routing contract is grep-able from `main_scene._on_continue_pressed`.

### Tests

- **`test/unit/test_meta_data.gd`** (NEW, 7 tests):
  1. `test_award_data_fragments_persists_to_disk` — round-trip via SaveManager.load_meta.
  2. `test_unlock_card_fails_when_insufficient_funds` — df=10, no mutation, returns false.
  3. `test_unlock_card_success_path` — df=30, deducts to 0, appends id.
  4. `test_unlock_card_already_unlocked_returns_false` — duplicate guard.
  5. `test_purchase_buff_deducts_and_sets_flag` — df=200 → 100, flag true.
  6. `test_purchase_buff_unknown_id_returns_false` — catalog validation.
  7. `test_can_afford_returns_true_at_exact_balance` — boundary test (`==` true, `+1` false).
- **`test/unit/test_save_manager.gd`** (extended, 3 new tests):
  1. `test_save_run_writes_last_phase_and_path` — phase int + scene path round-trip.
  2. `test_save_meta_writes_data_fragments` — df=99 round-trip.
  3. `test_load_run_with_routing_returns_empty_when_no_save` — alias safety.
- `after_each` in `test_save_manager.gd` extended to reset all four MetaData mutation fields so the new tests don't bleed.

## Files Modified

| File | Change |
|---|---|
| `scripts/autoloads/MetaData.gd` | +96 lines: data_fragments + 3 catalogs + 6 mutation methods + populate_from_save extension |
| `scripts/autoloads/SaveManager.gd` | +24/-2 lines: _scene_path_for_phase + 2 save dict keys + load_run_with_routing |
| `test/unit/test_meta_data.gd` | NEW — 64 lines, 7 GUT tests + after_each cleanup |
| `test/unit/test_save_manager.gd` | +28 lines: 3 new tests + extended after_each |

## Commits

1. `dec7462` — feat(06-01): extend MetaData with data_fragments + catalogs + mutation API
2. `1a10863` — feat(06-01): extend SaveManager save_run/save_meta schemas + add load_run_with_routing
3. `d315340` — test(06-01): cover MetaData mutation API + SaveManager extended schemas

## Tests Run

| Suite | Result |
|---|---|
| `test/unit/test_meta_data.gd` | 7/7 passing |
| `test/unit/test_save_manager.gd` | 11/11 passing (8 pre-existing + 3 new) |
| Full project suite (171 tests, 19 scripts) | 171/171 passing |

Test runner: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gselect=<file> -gexit` (Godot 4.6.2.stable, GUT 9.x).

## Acceptance Verification

All `<verify>` grep blocks from the plan returned PASS:

- ✅ `^var data_fragments: int = 0` in MetaData.gd
- ✅ All 5 mutation method signatures present (`award_data_fragments`, `unlock_card`, `unlock_relic`, `purchase_buff`, plus helpers `can_afford`/`spend`)
- ✅ All 3 catalog constants present (`BUFF_CATALOG`, `UNLOCK_CARD_COSTS`, `UNLOCK_RELIC_COSTS`)
- ✅ `data_fragments = data.get("data_fragments", 0)` in populate_from_save
- ✅ `"last_phase": int(GameState.current_phase)` in save_run
- ✅ `"last_scene_path"` in save_run
- ✅ `"data_fragments": meta_data.data_fragments` in save_meta
- ✅ `^func load_run_with_routing()` exists
- ✅ `^func _scene_path_for_phase(phase: int)` exists
- ✅ `test/unit/test_meta_data.gd` exists with 7 test_* functions (≥7 required)
- ✅ All 3 new test names present in `test_save_manager.gd`

All success criteria from the plan: ✅ met.

## Decisions Made

### D-C-04 single-persist deviation (inline spend)
PATTERNS.md sketch had `unlock_card` calling `spend()`, which would yield **two** `SaveManager.save_meta(self)` calls per unlock (one inside spend, one after appending). The plan's `<action>` explicitly resolved this by inlining the spend logic in `unlock_card`, `unlock_relic`, and `purchase_buff`. The plan called this out as "per D-C-04: single synchronous persist per mutation". Implemented as specified.

### D-R-04 alias rather than transformation
`load_run_with_routing()` is kept as a thin pass-through to `load_run()`. The intent is to give Phase 7 main_scene a stable, grep-able function name to call when restoring a run — without adding logic to `load_run` itself. Phase 7 will read `.get("last_phase", DUNGEON)` and `.get("last_scene_path", dungeon.tscn)` on the consumer side (D-R-05 COMBAT fallback also lives there, not here).

### Forward-compat for legacy meta.sav
`populate_from_save` reads `data_fragments` with default 0, so meta.sav files written before Phase 6 load cleanly. Verified by the test_meta_data after_each: `MetaData.data_fragments = 0` is the safe baseline.

## Deviations from Plan

None — plan executed exactly as written. The "deviation" from PATTERNS.md (inline spend in unlock_*) was explicitly directed by the plan's `<action>` block and Note section.

## Known Stubs

None. This plan only adds data + API surface; no UI is wired and no placeholder views were created.

## Threat Flags

None. No new network endpoints, auth paths, file-access patterns outside the existing `user://*.sav` two-file system, or schema changes at trust boundaries were introduced. All new persistence keys flow through the existing FileAccess + var_to_bytes pipeline established in Phase 1 (FOUN-04).

## Self-Check: PASSED

- Files claimed:
  - `scripts/autoloads/MetaData.gd` — FOUND
  - `scripts/autoloads/SaveManager.gd` — FOUND
  - `test/unit/test_meta_data.gd` — FOUND
  - `test/unit/test_save_manager.gd` — FOUND
- Commits claimed:
  - `dec7462` — FOUND in git log
  - `1a10863` — FOUND in git log
  - `d315340` — FOUND in git log
