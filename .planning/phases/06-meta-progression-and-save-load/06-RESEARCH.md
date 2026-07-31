# Phase 6: Meta-Progression and Save/Load — Research

**Researched:** 2026-05-19
**Domain:** Godot 4.4 save/load patterns, autoload state management, scene transition orchestration, GUT 9.x integration testing
**Confidence:** HIGH

## Summary

Phase 6 doesn't introduce a new technical domain — it composes patterns already proven in Phases 1–5. The investigation confirms that **every Phase 6 decision in 06-CONTEXT.md maps cleanly to an existing Godot 4 idiom or a Phase 1–5 precedent in this codebase**. The only genuine engineering risk is **ordering** (snapshot run state before `reset_for_new_run()` wipes it) and **scope discipline** around the mid-run save trigger inside `GameState.transition_to()`.

Three things stand out as worth attention during planning:

1. **`MetaData` is currently pure data (no `_ready()`).** Phase 6 decisions D-C-04, D-U-05, D-B-04 require it to gain mutation methods that call `SaveManager.save_meta(self)` synchronously. This is a small but real shape change — the only autoload currently with this kind of "knows about SaveManager" coupling is `RunStats` (which writes its own JSON, not via SaveManager). Pattern is fine; just be explicit about it.
2. **`get_unlocked_pool()` is a Phase 4 break-change.** Five existing call sites use `CardRegistry.get_all_ids()` / `RelicRegistry.get_all_ids()` directly (RewardScene, ShopScene, treasure room loot in DungeonScene, plus indirect users). Migrating each to `get_unlocked_pool()` must happen in the same plan as adding the method, or `unlockable_card_01..08` placeholders will leak into reward pools before unlock.
3. **Combat-restore fallback (D-R-05) is the cleanest part of the design but needs a code comment.** `GameState.pending_enemy` is in-memory only; if `last_phase == COMBAT` is honored on restore the combat scene crashes on a null enemy. The decision to fall back to `DUNGEON` is correct; just document why so a future contributor doesn't "fix" it.

**Primary recommendation:** Execute Phase 6 as 4 small plans following the wave order: (1) Wave 0 GUT scaffolds + MetaData/SaveManager schema extensions + `kills_this_run`, (2) Registry pool migration + placeholder unlockable .tres authoring, (3) RunSummaryScene + permadeath/victory routing fixes in combat_scene.gd, (4) `GameState.transition_to()` mid-run save trigger + main_scene Continue hook + integration smoke. Order matters: never start (3) before (1) because `pending_run_outcome` consume-once contract must be tested first.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Currency: Data Fragments**
- **D-C-01:** Name — **Data Fragments**, abbreviation `df`. Cyberpunk-aligned with existing `credits/cr`.
- **D-C-02:** Award formula: `5 × floor_cleared + 20 × boss_killed + 50 × victory_bonus`. `floor_cleared` = reached floors (1, 2, 3). `boss_killed` increments when `pending_room_type == "boss"` and player wins. `victory_bonus` once on full floor-3 clear.
- **D-C-03:** Storage — new field `data_fragments: int = 0` in `scripts/autoloads/MetaData.gd`. `SaveManager.save_meta()` adds key `data_fragments` to existing dict; `populate_from_save()` uses `.get("data_fragments", 0)` for backward-compat.
- **D-C-04:** MetaData API: `award_data_fragments(n: int)`, `can_afford(cost: int) -> bool`, `spend(cost: int) -> bool` (true on success, false if insufficient). Each mutation calls `SaveManager.save_meta(self)` synchronously inside the method.
- **D-C-05:** Mid-run quit does NOT award currency. Currency only on actual run end: `Events.player_died` or successful floor-3 boss kill. Eliminates save-then-die exploit.

**Death/Victory Screen**
- **D-S-01:** Single scene — `scenes/run_summary/run_summary_scene.tscn` + `scripts/scenes/run_summary_scene.gd`. Accepts victory:bool via new field `GameState.pending_run_outcome: Dictionary` (consume-once like `pending_enemy`/`pending_loot_card_id`).
- **D-S-02:** Content (all 4 of META-06): floor reached, deck contents (Label rows), kills this run, df earned + cumulative `MetaData.data_fragments` after award.
- **D-S-03:** Header varies by outcome: `"You died — Run ended on floor N"` vs `"Run complete — Victory!"`. Color too (Red vs Green, programmer art).
- **D-S-04:** Single button `[Return to Main Menu]` → `GameState.transition_to(MAIN_MENU, "res://scenes/main/main_scene.tscn")`. Phase 7 adds New Run/Progression — Phase 6 does not duplicate routing.
- **D-S-05:** Kill count — extend existing `scripts/autoloads/RunStats.gd`. New var `kills_this_run: int`. Increment in `Events.combat_ended(true)` handler. Reset in `reset_run_counters()` (already exists, already called from `RunData.reset_for_new_run()`).
- **D-S-06:** RunSummaryScene reads data from `RunData` + `RunStats` BEFORE `reset_for_new_run()`. Order: death/victory triggers → snapshot stats → award df → delete run.sav → reset → transition to summary. Order is critical.

**Permadeath Flow**
- **D-P-01:** On `Events.player_died` (loss):
  1. `MetaData.award_data_fragments(formula)` — formula uses reached floor.
  2. `SaveManager.delete_run()` — run.sav deleted.
  3. `GameState.pending_run_outcome = {"victory": false, "floor":…, "kills":…, "df_earned":…, "deck":…}` — snapshot BEFORE reset.
  4. `RunData.reset_for_new_run()` — next run clean.
  5. `GameState.transition_to(DEATH, "res://scenes/run_summary/run_summary_scene.tscn")`.
- **D-P-02:** On victory (floor-3 boss kill, `combat_scene.gd:624`): same flow with `victory: true` + `df_earned` includes +50 victory bonus. Current `transition_to(VICTORY, "...dungeon_scene.tscn")` is a bug Phase 6 fixes.
- **D-P-03:** Mid-run quit via main menu with live run — run.sav remains, df NOT awarded. Continue resumes run; df awards if subsequently dies.

**Unlock Pool (additive policy)**
- **D-U-01:** Additive policy — all 8 base cards and 10 base relics ALWAYS available. Player never loses starter content.
- **D-U-02:** Phase 6 registers **8 unlockable card IDs + 5 unlockable relic IDs** with placeholder .tres (minimal stub: id + name + 1 placeholder DamageEffect/RelicData). Phase 8 re-authors effects/art. Namespace `unlockable_*` (e.g., `unlockable_card_01..08`).
- **D-U-03:** Filter in Registry: add `CardRegistry.get_unlocked_pool() -> Array[CardData]` and `RelicRegistry.get_unlocked_pool() -> Array[RelicData]`. Logic: `base_pool + [card for card in unlockable_pool if MetaData.unlocked_cards.has(card.id)]`.
- **D-U-04:** All downstream pickers (RewardScene, ShopScene, treasure room loot, RelicRegistry.connect_active_relics) MUST use `get_unlocked_pool()` instead of direct scans of `_all_cards`/`_all_relics`. Break-change in Phase 4 code that Phase 6 must fix in same plan.
- **D-U-05:** MetaData API: `unlock_card(id: String) -> bool` (false if already unlocked OR insufficient df; else deduct df + append + save_meta). Same for `unlock_relic(id: String)`. Cost from constants in MetaData.gd.

**Permanent Buffs**
- **D-B-01:** 5 permanent buffs, each 100 df:
  | Buff ID | Effect | Cost |
  |---|---|---|
  | `buff_max_hp_1` | +2 max HP | 100 df |
  | `buff_starting_credits` | +5 starting credits per run | 100 df |
  | `buff_starting_card_draw` | +1 starting card draw per combat | 100 df |
  | `buff_max_hp_2` | +2 max HP (additional) | 100 df |
  | `buff_starting_relic` | +1 random starting relic | 100 df |

  Independent — no prerequisites. Purchase in any order.
- **D-B-02:** Storage — existing `MetaData.permanent_buffs: Dictionary`. Format `{"buff_max_hp_1": true, ...}`.
- **D-B-03:** Apply in `RunData.reset_for_new_run()`:
  - `max_hp = 80 + (2 if buff_max_hp_1 else 0) + (2 if buff_max_hp_2 else 0)`.
  - `credits = 0 + (5 if buff_starting_credits else 0)`.
  - `buff_starting_card_draw` — NOT in RunData; consumed in `combat_scene._setup_initial_draw()`: `var bonus_draw = 1 if MetaData.permanent_buffs.get("buff_starting_card_draw", false) else 0`.
  - `buff_starting_relic` — after reset, DungeonScene on first floor-1 entry rolls one random relic from `RelicRegistry.get_unlocked_pool()` if relics empty.
- **D-B-04:** MetaData API: `purchase_buff(buff_id: String) -> bool` (validates id from BUFF_CATALOG + can_afford + deduct + set `permanent_buffs[id] = true` + save_meta).

**Mid-Run Save / Restore**
- **D-R-01:** Save trigger — `GameState.transition_to()` after setting `current_phase` and BEFORE `change_scene_to_file()`, if `phase in {DUNGEON, COMBAT, SHOP, REWARD, REST}` — call `SaveManager.save_run(RunData)`. Single point of change.
- **D-R-02:** `run.sav` schema additions:
  - Existing keys remain: `hp, max_hp, credits, floor, deck, relics, dungeon_seed, status_effects, cleared_rooms`.
  - **New keys:** `last_phase: int` (GameState.Phase enum int value) + `last_scene_path: String`.
- **D-R-03:** Continue flow:
  1. `main_scene._ready()` — `SaveManager.has_active_run()` → enable/show Continue button (Phase 6 logic; Phase 7 UI).
  2. On Continue: `var data = SaveManager.load_run()` → `RunData.populate_from_save(data)` → `GameState.transition_to(data.last_phase as Phase, data.last_scene_path)`.
- **D-R-04:** NOT in RunData (gameplay state) — return from SaveManager helper `SaveManager.load_run_with_routing() -> Dictionary` giving RunData fields + routing fields. RunData.populate_from_save() ignores unknown keys.
- **D-R-05:** Edge case "quit during COMBAT": run.sav has `last_phase = COMBAT`. But `pending_enemy`/`pending_room_id`/`pending_room_type` are in-memory consume-once. On restore COMBAT — NOT honor last_phase=COMBAT; fall back to DUNGEON. Documented compromise.
- **D-R-06:** Continue button gating — `SaveManager.has_active_run()` called directly from `main_scene._ready()` — synchronous, no caching.

**Schema versioning**
- **D-V-01:** No explicit schema version in v1 — `populate_from_save()` uses `.get(key, default)` for forward-compat (as already done for `gold→credits`). Each new field gets a safe default.

### Claude's Discretion

- Exact animation/transition speeds on RunSummaryScene (fade-in, label cascade) — programmer art, Claude's call.
- RunSummaryScene layout (Label positions, font size, spacing) — programmer art in ShopScene/RewardScene style.
- Exact placeholder IDs for 8 unlockable cards / 5 unlockable relics (suggested: `unlockable_card_01..08`).
- Random seed for `buff_starting_relic` roll — `RunData.dungeon_seed` or fresh `randi()`.
- GUT test structure — per-decision unit tests + integration test for permadeath flow.
- Exact placement of save call inside `GameState.transition_to()` (before/after change_scene_to_file) — but save MUST happen BEFORE change_scene to not lose state on failed scene change.
- Logic for combat-restore fallback (D-R-05) — either fallback to DUNGEON immediately or snapshot pending fields. Claude picks simplest with explicit trade-off comment.

### Deferred Ideas (OUT OF SCOPE)

- **Save mid-combat / suspend during card play** — separate QOL Phase v2 (QOL-03). Phase 6 combat-restore falls back to DUNGEON.
- **Schema versioning** (explicit `schema_version: int`) — not needed in v1; `.get(key, default)` sufficient.
- **Pick-rate visualization** on death screen (using Phase 5 `card_stats.json`) — Phase 7 polish or v2.
- **Victory celebration screen** (separate scene with unique animation for floor-3 boss kill) — Phase 8 polish; v1 uses one RunSummaryScene with different header.
- **Confirm dialog on main menu when overwriting active run** — Phase 7 (UI-01); Phase 6 lays API.
- **Tiered buff escalation** (`buff_max_hp_2` requires `buff_max_hp_1` as prereq) — v2 balance.
- **Multiple meta-currencies** (e.g., ascension shards) — v2 (QOL-01).
- **Statistics screen** (winrate, favorite cards) — v2 (QOL-02).
- **Audio cue for df-earned popup** — Phase 8 audio polish (AUD-02).
- **Animated transitions** (RunSummaryScene fade-in cascade, df-counter tick-up) — Phase 8 visual polish.

</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| **META-01** | Permadeath — death ends run, in-run progress wipes | D-P-01..03 flow (snapshot → award → delete run.sav → reset → transition); `SaveManager.delete_run()` already exists; combat_scene.gd:607-641 routing fix required |
| **META-02** | Meta-currency unlocks new cards into pool | D-U-01..05 additive Registry filter; `MetaData.unlock_card(id)`; placeholder `unlockable_card_01..08` .tres for testability |
| **META-03** | Meta-currency unlocks new relics into pool | Same as META-02 but for relics; `MetaData.unlock_relic(id)`; placeholder `unlockable_relic_01..05` .tres |
| **META-04** | Up to 5 permanent stat buffs, design cap | D-B-01..04 with 5 buffs locked to 100 df each; applied in `RunData.reset_for_new_run()` (max_hp, credits) + `combat_scene._setup_initial_draw()` (bonus draw) + DungeonScene first-entry (starting relic) |
| **META-05** | Currency earned per floor/boss | D-C-02 formula `5 × floor + 20 × boss + 50 × victory`; `MetaData.award_data_fragments()` with synchronous `save_meta()` |
| **META-06** | Death screen: floor + deck + kills + currency | D-S-01..06 RunSummaryScene reads `RunData.deck`, `RunData.floor`, `RunStats.kills_this_run`, `MetaData.data_fragments`; order-of-ops snapshot BEFORE reset |

</phase_requirements>

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Permadeath flow trigger | Combat Scene (combat_scene.gd) | GameState (routing) | Combat is where `Events.player_died` and victory both originate |
| Run summary presentation | UI Scene (run_summary_scene.tscn/.gd) | GameState (consume-once pending_run_outcome) | Pure presentation, reads pending dict |
| Currency math + persistence | MetaData autoload | SaveManager (file I/O only) | Data lives in MetaData; SaveManager owns disk per D-04 |
| Mid-run save persistence | GameState.transition_to (trigger) | SaveManager (I/O) | Single global transition point — only place that knows about scene changes |
| Continue button logic | main_scene.gd | SaveManager.has_active_run() | Scene-local, synchronous file check |
| Unlock pool filtering | CardRegistry / RelicRegistry | MetaData (read-only of unlocked_cards/relics) | Pool composition is a registry responsibility |
| Permanent buff application (max_hp, credits) | RunData.reset_for_new_run | MetaData (read-only) | Run state lives in RunData |
| Permanent buff application (extra draw) | combat_scene._setup_initial_draw | MetaData (read-only) | Combat-time bonus, not run-time |
| Permanent buff application (starting relic) | DungeonScene._ready (floor 1, first entry) | RelicRegistry.get_unlocked_pool | Roll happens at dungeon entry, not at reset (reset doesn't have a scene context) |
| Kill tracking | RunStats autoload | Events.combat_ended subscription | Extends existing RunStats responsibility |

## Standard Stack

### Core (already installed — no new packages)
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Godot Engine | 4.4 (project config_version=5) [VERIFIED: project.godot] | Engine and `FileAccess`/`change_scene_to_file` primitives | Project standard since Phase 1 |
| GDScript | bundled | All code | CLAUDE.md mandate — no C# |
| GUT (Godot Unit Test) | 9.x [VERIFIED: addons/gut/plugin.cfg referenced; `.gutconfig.json` present] | Unit + integration tests in `test/unit/` | Established as test framework since Phase 1 (test_save_manager.gd, test_run_stats.gd already exist) |

### Supporting (existing autoloads — Phase 6 extends, does not add)
| Autoload | Purpose | Phase 6 Extension |
|----------|---------|-------------------|
| Events | Signal bus | NO change (existing `player_died`, `combat_ended`, `run_ended` cover Phase 6 needs) |
| GameState | Phase enum + scene transitions | Add `pending_run_outcome: Dictionary` field; add save trigger in `transition_to()` |
| RunData | In-run state | Add buff application in `reset_for_new_run()`; no new fields needed |
| MetaData | Persistent unlocks | Add `data_fragments: int`; add `BUFF_CATALOG`, `CARD_UNLOCK_COSTS`, `RELIC_UNLOCK_COSTS` constants; add mutation API |
| SaveManager | File I/O | Extend `save_run`/`load_run` dict schemas; add `load_run_with_routing()` helper |
| CardRegistry | Card lookup | Add `BASE_CARD_IDS` vs `UNLOCKABLE_CARD_IDS`; add `get_unlocked_pool()` |
| RelicRegistry | Relic lookup | Add `BASE_RELIC_IDS` vs `UNLOCKABLE_RELIC_IDS`; add `get_unlocked_pool()` |
| RunStats | Pick-rate + per-run counters | Add `kills_this_run: int`; subscribe to `Events.combat_ended` |

**Already 8 autoloads — DO NOT add a 9th.** All Phase 6 logic lives in existing autoloads or scene scripts. [VERIFIED: project.godot lines 21-28]

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `FileAccess.store_var()` (binary) | JSON via `JSON.stringify` | Binary is fixed for run/meta (CLAUDE.md, Phase 1 D-04). Use JSON only for telemetry (RunStats already does this for `card_stats.json`). Do NOT switch run.sav/meta.sav to JSON. |
| `MetaData.save_meta()` calling SaveManager synchronously | Emit signal, SaveManager listens | Synchronous is simpler and deterministic. The cost is MetaData "knowing about" SaveManager, but it only knows the function name, not the path — acceptable coupling for v1. |
| Atomic write (temp file + rename) for save corruption protection | Direct `FileAccess.open(WRITE)` | GDQuest official guide does NOT recommend atomic writes for hobby/v1 games. Current SaveManager uses direct write. Keep pattern; defer atomic writes to v2 if real corruption issues surface. |

**No new installs.** All packages already vendored.

## Architecture Patterns

### System Architecture Diagram

```
┌──────────────────────────────────────────────────────────────────┐
│                     Run-End Trigger Sources                       │
│                                                                   │
│   combat_scene.gd:_end_combat()                                   │
│       │                                                           │
│       ├─ NOT victory   →  Events.player_died.emit()               │
│       └─ victory + floor==3 + room_type=="boss" → victory path    │
│                                                                   │
└─────────────────┬─────────────────────────────┬──────────────────┘
                  │                             │
                  │ death path                  │ victory path
                  ▼                             ▼
       ┌─────────────────────────────────────────────────┐
       │   Single helper: _route_to_run_summary(victory) │
       │   (in combat_scene.gd OR a tiny RunEnd helper)  │
       │                                                  │
       │   1. snapshot = {floor, deck.duplicate(), kills, │
       │                  df_earned, victory}             │
       │   2. MetaData.award_data_fragments(df_earned)    │
       │   3. SaveManager.delete_run()                    │
       │   4. GameState.pending_run_outcome = snapshot    │
       │   5. RunData.reset_for_new_run()                 │
       │   6. GameState.transition_to(                    │
       │        DEATH or VICTORY,                         │
       │        run_summary_scene.tscn)                   │
       └────────────────┬────────────────────────────────┘
                        │
                        ▼
       ┌─────────────────────────────────────────────────┐
       │   GameState.transition_to(phase, scene_path)    │
       │                                                  │
       │   current_phase = phase                          │
       │   if phase in {DUNGEON,COMBAT,SHOP,REWARD,REST}: │
       │       save = build_save_dict(RunData,            │
       │              last_phase=phase,                   │
       │              last_scene_path=scene_path)         │
       │       SaveManager.save_run(save)                 │
       │   change_scene_to_file(scene_path)               │
       │                                                  │
       │   (Phase 6 only adds the save block; transition_ │
       │    to is the SINGLE point of save for mid-run.)  │
       └────────────────┬────────────────────────────────┘
                        │
                        ▼
       ┌─────────────────────────────────────────────────┐
       │   run_summary_scene.gd._ready()                  │
       │                                                  │
       │   outcome = GameState.pending_run_outcome        │
       │   GameState.pending_run_outcome = {}  # consume  │
       │                                                  │
       │   Render header (red/green by outcome.victory)   │
       │   Render floor / kills / deck rows               │
       │   Render df breakdown + cumulative balance       │
       │   Wire "Return to Main Menu" button              │
       └────────────────┬────────────────────────────────┘
                        │ button press
                        ▼
       GameState.transition_to(MAIN_MENU, main_scene.tscn)


       ─── Independent path: Continue from main menu ───

   main_scene._ready()
       │
       ▼
   if SaveManager.has_active_run():
       enable_continue_button()  # Phase 7 actually shows it

   continue_pressed →
       routing = SaveManager.load_run_with_routing()
       RunData.populate_from_save(routing)
       last_phase = routing.get("last_phase", DUNGEON)
       last_scene = routing.get("last_scene_path", dungeon.tscn)
       if last_phase == COMBAT:   # D-R-05 fallback
           last_phase = DUNGEON
           last_scene = "res://scenes/dungeon/dungeon_scene.tscn"
       GameState.transition_to(last_phase, last_scene)
```

### Recommended Project Structure

```
scripts/
├── autoloads/
│   ├── MetaData.gd          # +data_fragments, +BUFF_CATALOG, +unlock/spend/award API
│   ├── SaveManager.gd       # +last_phase/last_scene_path in run schema, +data_fragments in meta schema
│   ├── GameState.gd         # +pending_run_outcome, +save trigger in transition_to
│   ├── RunData.gd           # +buff application in reset_for_new_run
│   ├── RunStats.gd          # +kills_this_run, +combat_ended subscription
│   ├── CardRegistry.gd      # +UNLOCKABLE_CARD_IDS, +get_unlocked_pool()
│   └── RelicRegistry.gd     # +UNLOCKABLE_RELIC_IDS, +get_unlocked_pool()
scenes/
├── run_summary/             # NEW directory
│   ├── run_summary_scene.tscn
│   └── run_summary_scene.gd
data/
├── cards/
│   ├── unlockable_card_01.tres ... 08.tres   # NEW placeholders (Phase 8 re-authors)
└── relics/
    ├── unlockable_relic_01.tres ... 05.tres  # NEW placeholders (Phase 8 re-authors)
test/unit/
├── test_meta_data_currency.gd      # NEW (D-C-* tests)
├── test_meta_data_unlocks.gd       # NEW (D-U-* tests)
├── test_meta_data_buffs.gd         # NEW (D-B-* tests)
├── test_save_manager_v2.gd         # EXTEND test_save_manager.gd for new schema keys
├── test_run_stats_kills.gd         # EXTEND test_run_stats.gd or NEW
├── test_registry_unlocked_pool.gd  # NEW (D-U-03 filter)
├── test_permadeath_flow.gd         # NEW (integration: snapshot→award→delete→reset)
└── test_run_data_buffs.gd          # NEW (D-B-03 application in reset_for_new_run)
```

### Pattern 1: Resource-Backed Registry Filter (D-U-03)
**What:** `get_unlocked_pool()` returns `base_pool + filter(unlockable_pool by MetaData.unlocked_cards)`.
**When to use:** Any time a downstream picker needs the "real" pool, not the raw registered set.
**Example:**
```gdscript
# scripts/autoloads/CardRegistry.gd
const BASE_CARD_IDS: Array[String] = [
    "strike", "defend", "fireball", "iron_wave",
    "quick_slash", "heavy_blow", "body_slam", "shrug_it_off",
]
const UNLOCKABLE_CARD_IDS: Array[String] = [
    "unlockable_card_01", "unlockable_card_02", "unlockable_card_03",
    "unlockable_card_04", "unlockable_card_05", "unlockable_card_06",
    "unlockable_card_07", "unlockable_card_08",
]

func get_unlocked_pool() -> Array[CardData]:
    var pool: Array[CardData] = []
    for id in BASE_CARD_IDS:
        var c: CardData = _cards.get(id, null)
        if c != null:
            pool.append(c)
    for id in UNLOCKABLE_CARD_IDS:
        if not MetaData.unlocked_cards.has(id):
            continue
        var c: CardData = _cards.get(id, null)
        if c != null:
            pool.append(c)
    return pool
```
[CITED: pattern derived from Phase 5 CardRegistry overlay merge — same registry, additive policy]

### Pattern 2: Consume-Once Pending Dictionary (D-S-01)
**What:** `GameState.pending_run_outcome: Dictionary = {}`. Set by run-end producer, consumed and cleared by `run_summary_scene._ready()`.
**When to use:** Cross-scene one-shot handoff with structured payload.
**Example:**
```gdscript
# scripts/autoloads/GameState.gd
var pending_run_outcome: Dictionary = {}

# scripts/scenes/run_summary_scene.gd
func _ready() -> void:
    var outcome := GameState.pending_run_outcome
    GameState.pending_run_outcome = {}  # consume immediately
    if outcome.is_empty():
        push_warning("RunSummaryScene entered with no pending_run_outcome")
        return
    _render(outcome)
```
[VERIFIED: pattern matches existing `pending_enemy`, `pending_loot_card_id`, `pending_room_id`, `pending_room_type` in `scripts/autoloads/GameState.gd:11-29`]

### Pattern 3: Mid-Run Save Trigger in transition_to (D-R-01)
**What:** Single source of truth for "the run state changed and the player can resume here".
**When to use:** Every scene transition during an active run.
**Example:**
```gdscript
# scripts/autoloads/GameState.gd
const IN_RUN_PHASES: Array[int] = [
    Phase.DUNGEON, Phase.COMBAT, Phase.SHOP, Phase.REWARD, Phase.REST
]

func transition_to(phase: Phase, scene_path: String = "") -> void:
    current_phase = phase
    if scene_path != "" and phase in IN_RUN_PHASES:
        # Save BEFORE change_scene so a failed scene change doesn't lose state.
        SaveManager.save_run_with_routing(RunData, int(phase), scene_path)
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```
**Key design point:** `phase in IN_RUN_PHASES` excludes MAIN_MENU, DEATH, VICTORY — which is precisely what D-R-01 specifies.

### Pattern 4: Synchronous save-on-mutation in MetaData (D-C-04)
**What:** Each mutation method writes to disk inline. No "dirty flag" or batch flush.
**When to use:** Persistent state changes that must survive a crash mid-session (Phase 6: every currency award and unlock).
**Example:**
```gdscript
# scripts/autoloads/MetaData.gd
func award_data_fragments(n: int) -> void:
    if n <= 0:
        return
    data_fragments += n
    SaveManager.save_meta(self)

func spend(cost: int) -> bool:
    if cost < 0 or data_fragments < cost:
        return false
    data_fragments -= cost
    SaveManager.save_meta(self)
    return true
```
**Rationale:** For a card game with <1000 ops per session, the I/O cost is invisible (~1ms per write on SSD). Simpler than buffering and impossible to "forget to flush".

### Pattern 5: Order-of-ops snapshot before reset (D-S-06, R-01)
**What:** Build a self-contained Dictionary BEFORE mutating any of its sources.
**Why critical:** `reset_for_new_run()` wipes deck, floor, kills. If snapshot happens after, RunSummaryScene gets zeros.
**Example:**
```gdscript
# scripts/scenes/run_end_routing.gd (helper, or inline in combat_scene.gd)
func _route_to_run_summary(victory: bool) -> void:
    var df_earned: int = _compute_df_earned(victory, RunData.floor, _was_boss())
    # SNAPSHOT — all reads happen before any mutation.
    var outcome := {
        "victory": victory,
        "floor": RunData.floor,
        "kills": RunStats.kills_this_run,
        "deck": RunData.deck.duplicate(),   # deep copy — RunData.deck is Array[String]
        "df_earned": df_earned,
    }
    # MUTATIONS — order matters but each is independent of subsequent reads.
    MetaData.award_data_fragments(df_earned)
    SaveManager.delete_run()
    GameState.pending_run_outcome = outcome
    RunData.reset_for_new_run()
    # TRANSITION — last step; main_scene won't re-enter because there's no run.sav.
    var phase: GameState.Phase = GameState.Phase.VICTORY if victory else GameState.Phase.DEATH
    GameState.transition_to(phase, "res://scenes/run_summary/run_summary_scene.tscn")
```
**Note:** `transition_to(DEATH/VICTORY, ...)` will NOT save because those phases are not in `IN_RUN_PHASES`. Good — we already deleted run.sav.

### Anti-Patterns to Avoid

- **Storing Resource objects in pending_run_outcome.** The snapshot must hold primitives + Array[String] only. If `deck` ever becomes Array[CardData] we corrupt the consume-once contract (and saves; CLAUDE.md mandate). Use `.duplicate()` on the IDs array.
- **Calling `SaveManager.save_run()` from inside scene `_ready()`.** Scenes don't own save policy; GameState.transition_to does (D-R-01). Don't sprinkle save calls.
- **Mutating `MetaData.unlocked_cards` without `save_meta()`.** Always go through `unlock_card(id)`. Direct mutation bypasses persistence.
- **Awarding currency on mid-run quit.** D-C-05 is explicit: only `player_died` or floor-3 victory triggers award. Quit-to-menu is a "save and leave", not a "run ended".
- **Trusting `last_phase == COMBAT` on restore.** Fall back to DUNGEON (D-R-05). The `pending_enemy` data is gone.
- **Using `randi()` without seeding for `buff_starting_relic` roll.** Use `RunData.dungeon_seed` so the same seed reproduces the same starting relic (CLAUDE.md "Do Not Use Godot's Built-In Random Without Seeding").

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Mid-run scene persistence | Custom per-scene "save hooks" called from each scene's `_exit_tree()` | Single `SaveManager.save_run()` call inside `GameState.transition_to()` | Single source of truth; impossible to forget for a new scene |
| Run-end orchestration | Inline save+award+reset+transition spread across combat_scene paths | Single `_route_to_run_summary(victory)` helper called from both death and victory paths | DRY for the two run-end paths; one place to test |
| Atomic file write protection | Temp file + DirAccess.rename pattern | Direct `FileAccess.open(WRITE)` per CLAUDE.md / existing SaveManager pattern | GDQuest does not recommend; v1 hobby roguelike doesn't need it; would complicate testing |
| Schema versioning | Explicit `schema_version: int` + migration switch | `.get(key, default)` for every new field | Forward-compat as already used for `gold→credits`; no migration needed when fields are additive |
| Currency formula scattered across call sites | Hardcode `5*floor + 20*boss + 50*victory` in combat_scene.gd | `MetaData.compute_run_award(floor, boss_killed, victory) -> int` static-style helper | Single formula, one test target, refactorable in one place |
| RunSummaryScene custom signal bus | New signal in Events.gd for "summary_done" | Direct `GameState.transition_to(MAIN_MENU, …)` from button | Events.gd is for game state; UI navigation goes through GameState directly per established pattern |

**Key insight:** Phase 6 is mostly composition of existing patterns. Adding new infrastructure is a smell — check each tentative new class/signal/file against an existing equivalent first.

## Runtime State Inventory

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | `user://run.sav` (Phase 1, FileAccess.store_var) — extends schema with `last_phase`, `last_scene_path`. `user://meta.sav` (Phase 1) — extends schema with `data_fragments`. `user://card_stats.json` (Phase 5) — NOT touched by Phase 6. | Schema extension only — no migration. `.get(key, default)` per D-V-01 handles old saves. |
| Live service config | None — single-process game, no external services. | None. |
| OS-registered state | None — no shell integration, no scheduled tasks, no global installs. | None. |
| Secrets/env vars | None — no API keys, no remote endpoints. | None. |
| Build artifacts | `addons/gut/` (Phase 1) — no rebuild needed. `.uid` files for new .tres / .gd files will auto-generate on next editor open. | Generate `.uid` for new files by opening Godot editor once after creating placeholder unlockable .tres and run_summary_scene.gd. |

**Critical nothings:**
- No database migration — flat file schema is additive.
- No saved-state-with-old-key — `data_fragments`, `last_phase`, `last_scene_path` use `.get(key, default)`, so a player loading Phase 5 meta.sav gets `data_fragments = 0` cleanly.
- No need to wipe existing `user://run.sav` — schema extension is forward-only.

## Common Pitfalls

### Pitfall 1: Snapshot after reset
**What goes wrong:** RunSummaryScene shows floor=1, kills=0, deck=["strike","strike","strike",...] regardless of how far the player got.
**Why it happens:** `RunData.reset_for_new_run()` and `RunStats.reset_run_counters()` mutate the very fields the summary scene needs to read.
**How to avoid:** Build the `pending_run_outcome` Dictionary BEFORE any reset call. Use `RunData.deck.duplicate()` so the Dictionary owns its own copy.
**Warning signs:** Test for snapshot order explicitly — `test_permadeath_flow.gd` should set `RunData.floor = 3, RunData.deck = ["strike","fireball"], RunStats.kills_this_run = 7`, trigger run end, assert `pending_run_outcome.floor == 3` and `deck == ["strike","fireball"]` and `kills == 7` BEFORE checking that RunData.floor is now back to 1.

### Pitfall 2: Save inside `change_scene_to_file()` lifecycle
**What goes wrong:** `await get_tree().tree_changed` or scene-change side effects break the save-then-transition contract; under crash conditions you might call `change_scene_to_file` and the save never lands.
**Why it happens:** Beginners might think "save when the scene exits" via `_exit_tree()`, but that's called by the engine AFTER the new scene is queued.
**How to avoid:** Save SYNCHRONOUSLY before `get_tree().change_scene_to_file(...)` in `transition_to()`. `FileAccess.open(WRITE)` is blocking and complete by the time the function returns.
**Warning signs:** GUT test `test_transition_to_writes_run_sav_before_scene_change` — call `GameState.transition_to(DUNGEON, scene_path)`, assert `SaveManager.has_active_run()` is true synchronously after the call returns.

### Pitfall 3: Placeholder unlockables leaking into reward pool
**What goes wrong:** `RewardScene` shows `unlockable_card_01` with name "???" and cost=1 before the player has unlocked anything.
**Why it happens:** If `RewardScene` still calls `CardRegistry.get_all_ids()` instead of `get_unlocked_pool()`, the placeholders are in the pool.
**How to avoid:** Migrate ALL of `scenes/shop/shop_scene.gd:39-40`, `scenes/reward/reward_scene.gd:24`, `scenes/dungeon/dungeon_scene.gd:524` to call `get_unlocked_pool()`. Verify via integration test that immediately after `MetaData.populate_from_save({})` (clean meta), reward pool contains exactly 8 base cards.
**Warning signs:** `test_registry_unlocked_pool.gd` — `MetaData.unlocked_cards = []; assert CardRegistry.get_unlocked_pool().size() == 8`. Then `MetaData.unlocked_cards = ["unlockable_card_01"]; assert size == 9`.

### Pitfall 4: Double-firing player_died on victory path
**What goes wrong:** Combat scene emits `Events.player_died.emit()` on loss, then routes to summary. But if the routing happens via `Events.player_died` handler, and there's also a victory routing path, both might fire on the wrong path.
**Why it happens:** `combat_scene.gd:594-598` already emits `player_died` ONLY when `not victory`. Phase 6 must NOT re-emit it from the routing helper.
**How to avoid:** The routing helper `_route_to_run_summary(victory)` is called directly from `_on_restart_timer_timeout`, NOT from an `Events.player_died` handler. The existing emit at line 596 is fine; it's heard by RunStats (existing Phase 5 subscriber) for `flush_to_disk`.
**Warning signs:** `test_permadeath_flow.gd` should NOT subscribe to `Events.player_died` to trigger the summary routing — that's an integration smell. Test the call to `_route_to_run_summary(false)` directly.

### Pitfall 5: `change_scene_to_file` invalidates `self`
**What goes wrong:** Calling `transition_to(DEATH, ...)` from inside `combat_scene.gd._on_restart_timer_timeout()`, then trying to access `self` or `enemy_entity` afterwards — but the scene is being freed.
**Why it happens:** Godot 4 frees the previous scene at the start of the next frame after `change_scene_to_file`. Any `self.member` access after the call may fail.
**How to avoid:** Make `transition_to(...)` the LAST statement in the function. The existing combat_scene.gd:627 and 635 already follow this pattern (`return` right after).
**Warning signs:** Linter/reviewer should reject any code after `GameState.transition_to(...)` in run-end paths.

### Pitfall 6: `await` on freed nodes in run summary flow
**What goes wrong:** Hooking `await get_tree().create_timer(...)` followed by `transition_to(...)` after the scene is freed crashes silently.
**Why it happens:** CLAUDE.md flags this as a recurring Godot 4 bug — `await` on signals from a node that gets freed leaves a dangling resume.
**How to avoid:** Existing combat_scene.gd:603-605 uses `create_timer(...).timeout.connect(callback, CONNECT_ONE_SHOT)` rather than `await`. Keep this pattern in Phase 6.
**Warning signs:** No `await` in the run-end routing helper. Use direct calls or one-shot signal connections.

### Pitfall 7: TileMap (deprecated) sneaking in
**What goes wrong:** Phase 6 adds no map content, but if a copy-paste from an old example brings in `TileMap`, Godot 4.4 prints deprecation warnings and Phase 8 will need to migrate.
**How to avoid:** RunSummaryScene is pure UI (Control + VBoxContainer + Labels + Button) — no TileMap of any kind. Verified by grepping the existing scenes/ for non-deprecated patterns.
**Warning signs:** Run `grep -rn "extends TileMap" scenes/` returns nothing after Phase 6.

### Pitfall 8: `randi()` for buff_starting_relic produces non-deterministic runs
**What goes wrong:** Same dungeon_seed gives different starting relics. Players reporting "I started 2 runs from the same seed and got different relics" — confusing.
**Why it happens:** CLAUDE.md: "Do Not Use Godot's Built-In Random Without Seeding". `randi()` uses a global generator not bound to the run seed.
**How to avoid:** Use a local `RandomNumberGenerator` seeded from `RunData.dungeon_seed + 12345` (or similar offset to avoid collision with other RNGs already using floor*1000+500/+100).
**Warning signs:** `test_buff_starting_relic_is_seeded.gd` — set `RunData.dungeon_seed = 42`, trigger reset+entry twice, assert same relic ID both times.

## Code Examples

### MetaData mutation API (D-C-04, D-U-05, D-B-04)
```gdscript
# scripts/autoloads/MetaData.gd
extends Node

const BUFF_CATALOG: Dictionary = {
    "buff_max_hp_1":          {"description": "+2 Max HP", "cost": 100},
    "buff_starting_credits":  {"description": "+5 starting credits", "cost": 100},
    "buff_starting_card_draw":{"description": "+1 starting card draw per combat", "cost": 100},
    "buff_max_hp_2":          {"description": "+2 Max HP (additional)", "cost": 100},
    "buff_starting_relic":    {"description": "Start with +1 random relic", "cost": 100},
}
const CARD_UNLOCK_COST: int = 30
const RELIC_UNLOCK_COST: int = 60

var unlocked_cards: Array[String] = []
var unlocked_relics: Array[String] = []
var permanent_buffs: Dictionary = {}
var run_count: int = 0
var data_fragments: int = 0  ## Phase 6 D-C-03

func populate_from_save(data: Dictionary) -> void:
    unlocked_cards = data.get("unlocked_cards", [])
    unlocked_relics = data.get("unlocked_relics", [])
    permanent_buffs = data.get("permanent_buffs", {})
    run_count = data.get("run_count", 0)
    data_fragments = data.get("data_fragments", 0)  ## D-C-03 backward-compat default

func award_data_fragments(n: int) -> void:
    if n <= 0:
        return
    data_fragments += n
    SaveManager.save_meta(self)

func can_afford(cost: int) -> bool:
    return cost >= 0 and data_fragments >= cost

func spend(cost: int) -> bool:
    if not can_afford(cost):
        return false
    data_fragments -= cost
    SaveManager.save_meta(self)
    return true

func unlock_card(id: String) -> bool:
    if unlocked_cards.has(id):
        return false
    if not can_afford(CARD_UNLOCK_COST):
        return false
    data_fragments -= CARD_UNLOCK_COST
    unlocked_cards.append(id)
    SaveManager.save_meta(self)
    return true

func unlock_relic(id: String) -> bool:
    if unlocked_relics.has(id):
        return false
    if not can_afford(RELIC_UNLOCK_COST):
        return false
    data_fragments -= RELIC_UNLOCK_COST
    unlocked_relics.append(id)
    SaveManager.save_meta(self)
    return true

func purchase_buff(buff_id: String) -> bool:
    if not BUFF_CATALOG.has(buff_id):
        return false
    if permanent_buffs.get(buff_id, false):
        return false
    var cost: int = BUFF_CATALOG[buff_id]["cost"]
    if not can_afford(cost):
        return false
    data_fragments -= cost
    permanent_buffs[buff_id] = true
    SaveManager.save_meta(self)
    return true

## Pure helper — no side effects, easy to unit test.
static func compute_run_award(floor_reached: int, boss_killed: bool, victory_floor3: bool) -> int:
    var total: int = 0
    total += 5 * floor_reached
    if boss_killed:
        total += 20
    if victory_floor3:
        total += 50
    return total
```

### SaveManager schema extension (D-R-02, D-V-01)
```gdscript
# scripts/autoloads/SaveManager.gd

func save_run_with_routing(run_data: RunData, last_phase: int, last_scene_path: String) -> void:
    var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("SaveManager: could not open run save: " + str(FileAccess.get_open_error()))
        return
    file.store_var({
        "hp": run_data.hp,
        "max_hp": run_data.max_hp,
        "credits": run_data.credits,
        "floor": run_data.floor,
        "deck": run_data.deck,
        "relics": run_data.relics,
        "dungeon_seed": run_data.dungeon_seed,
        "status_effects": run_data.status_effects,
        "cleared_rooms": run_data.cleared_rooms,
        "return_room_id": run_data.return_room_id,
        ## Phase 6 additions:
        "last_phase": last_phase,
        "last_scene_path": last_scene_path,
    })

## Existing save_run() kept for tests that don't need routing; delegates to new method
## with sensible defaults to avoid divergent schemas.
func save_run(run_data: RunData) -> void:
    save_run_with_routing(run_data, int(GameState.current_phase), "")

func load_run_with_routing() -> Dictionary:
    ## Returns full dict including last_phase / last_scene_path. Callers should pass
    ## the whole dict to RunData.populate_from_save() and read routing keys separately.
    return load_run()

func save_meta(meta_data: MetaData) -> void:
    var file := FileAccess.open(META_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("SaveManager: could not open meta save: " + str(FileAccess.get_open_error()))
        return
    file.store_var({
        "unlocked_cards": meta_data.unlocked_cards,
        "unlocked_relics": meta_data.unlocked_relics,
        "permanent_buffs": meta_data.permanent_buffs,
        "run_count": meta_data.run_count,
        ## Phase 6 addition:
        "data_fragments": meta_data.data_fragments,
    })
```

### RunData.reset_for_new_run with buffs (D-B-03)
```gdscript
# scripts/autoloads/RunData.gd

func reset_for_new_run(starting_hp_base: int = 80) -> void:
    var hp_bonus: int = 0
    if MetaData.permanent_buffs.get("buff_max_hp_1", false):
        hp_bonus += 2
    if MetaData.permanent_buffs.get("buff_max_hp_2", false):
        hp_bonus += 2
    max_hp = starting_hp_base + hp_bonus
    hp = max_hp

    credits = 5 if MetaData.permanent_buffs.get("buff_starting_credits", false) else 0
    floor = 1
    deck = ["strike", "strike", "strike", "defend", "defend", "defend"]
    relics = []  ## starting_relic added by DungeonScene at floor-1 entry; NOT here
    dungeon_seed = randi()
    status_effects = {}
    cleared_rooms = []
    dungeon_result = {}
    return_room_id = -1
    RunStats.reset_run_counters()
```

### Run-end routing (D-P-01, D-P-02, D-S-06)
```gdscript
# scenes/combat/combat_scene.gd  (modifications inside _on_restart_timer_timeout)

func _on_restart_timer_timeout() -> void:
    if not is_instance_valid(self):
        return
    var victory: bool = (enemy_entity != null and enemy_entity.hp <= 0)

    if not victory:
        ## Phase 6: death path — replaces "return to dungeon" line 641.
        _route_to_run_summary(false)
        return

    var room_id: int = GameState.pending_room_id
    if room_id != -1 and not RunData.cleared_rooms.has(room_id):
        RunData.cleared_rooms.append(room_id)
    var award_amount: int = rng.randi_range(15, 40)
    RunData.credits += award_amount
    _show_credit_award_popup(award_amount)

    ## Phase 6: floor-3 boss victory — replaces lines 624-628.
    if RunData.floor == 3 and GameState.pending_room_type == "boss":
        GameState.pending_room_id = -1
        GameState.pending_room_type = ""
        _route_to_run_summary(true)
        return

    ## Non-boss victory unchanged: reward scene.
    GameState.pending_loot_card_id = _combat_loot_card_id
    _combat_loot_card_id = ""
    GameState.pending_room_id = -1
    GameState.pending_room_type = ""
    GameState.transition_to(GameState.Phase.REWARD, "res://scenes/reward/reward_scene.tscn")

func _route_to_run_summary(victory: bool) -> void:
    var boss_killed: bool = victory and (GameState.pending_room_type == "boss")
    var df_earned: int = MetaData.compute_run_award(
        RunData.floor,
        boss_killed,
        victory and RunData.floor == 3 and GameState.pending_room_type == "boss"
    )
    var outcome := {
        "victory": victory,
        "floor": RunData.floor,
        "kills": RunStats.kills_this_run,
        "deck": RunData.deck.duplicate(),
        "df_earned": df_earned,
    }
    MetaData.award_data_fragments(df_earned)
    SaveManager.delete_run()
    GameState.pending_run_outcome = outcome
    RunData.reset_for_new_run()
    var phase := GameState.Phase.VICTORY if victory else GameState.Phase.DEATH
    GameState.transition_to(phase, "res://scenes/run_summary/run_summary_scene.tscn")
```

### RunStats kills_this_run (D-S-05)
```gdscript
# scripts/autoloads/RunStats.gd  (additions only)

var kills_this_run: int = 0

func _ready() -> void:
    Events.card_played.connect(_on_card_played)
    Events.player_died.connect(_on_run_ended)
    Events.run_ended.connect(_on_run_ended_with_result)
    Events.combat_ended.connect(_on_combat_ended)  ## Phase 6 addition

func _on_combat_ended(victory: bool) -> void:
    if victory:
        kills_this_run += 1

func reset_run_counters() -> void:
    _per_run.clear()
    kills_this_run = 0  ## Phase 6 addition
```

### main_scene Continue hook (D-R-03, D-R-05)
```gdscript
# scenes/main/main_scene.gd  (Phase 6 prep for Phase 7 UI)

@onready var _new_game_btn: Button = $UI/VBox/NewGameButton
## Phase 7 will add: @onready var _continue_btn: Button = $UI/VBox/ContinueButton

func _ready() -> void:
    if not _new_game_btn.pressed.is_connected(_on_new_game_pressed):
        _new_game_btn.pressed.connect(_on_new_game_pressed)
    ## Phase 6 lays the API; Phase 7 wires the button.
    ## Continue gating logic (D-R-06): synchronous file check.
    ## If Phase 7 adds _continue_btn, uncomment:
    ## _continue_btn.disabled = not SaveManager.has_active_run()

func _on_new_game_pressed() -> void:
    RunData.reset_for_new_run()
    GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")

func continue_run() -> void:
    ## Public API called by Phase 7 Continue button OR by GUT integration test.
    if not SaveManager.has_active_run():
        push_warning("continue_run() with no active run")
        return
    var data := SaveManager.load_run()
    RunData.populate_from_save(data)
    ## D-R-05: combat-restore fallback — never honor last_phase == COMBAT.
    var saved_phase_int: int = data.get("last_phase", int(GameState.Phase.DUNGEON))
    var saved_scene: String = data.get("last_scene_path", "res://scenes/dungeon/dungeon_scene.tscn")
    if saved_phase_int == int(GameState.Phase.COMBAT):
        ## Compromise: pending_enemy is in-memory only and gone after relaunch.
        ## Return player to the dungeon where they can re-trigger the room.
        ## Cleared-rooms state is preserved so they won't fight already-killed enemies.
        saved_phase_int = int(GameState.Phase.DUNGEON)
        saved_scene = "res://scenes/dungeon/dungeon_scene.tscn"
    GameState.transition_to(saved_phase_int as GameState.Phase, saved_scene)
```

### Placeholder unlockable .tres (minimal stub, Phase 8 re-authors)
```ini
# data/cards/unlockable_card_01.tres
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://unlockcard01"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 1

[resource]
script = ExtResource("1_carddata")
id = "unlockable_card_01"
card_name = "???"
cost = 1
description = "(Locked content — Phase 8)"
effects = Array[Resource]([SubResource("DamageEffect_1")])
```

```ini
# data/relics/unlockable_relic_01.tres
[gd_resource type="Resource" script_class="RelicData" format=3 uid="uid://unlockrelic01"]

[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="1_relic"]

[resource]
script = ExtResource("1_relic")
id = "unlockable_relic_01"
relic_name = "???"
description = "(Locked content — Phase 8)"
trigger_signal = "none"
effect_type = ""
effect_value = 0
placeholder_color = Color(0.4, 0.4, 0.4, 1)
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `transition_to(VICTORY, "...dungeon_scene.tscn")` for floor-3 boss kill | `_route_to_run_summary(true)` → RunSummaryScene | Phase 6 | Fixes existing routing bug in combat_scene.gd:627 |
| Loss returns player to dungeon (`transition_to(DUNGEON, ...)` line 641) | `_route_to_run_summary(false)` → RunSummaryScene | Phase 6 | Implements META-01 permadeath |
| `MetaData` as pure data (no methods beyond `populate_from_save`) | `MetaData` with mutation API (`award_data_fragments`, `unlock_*`, `purchase_buff`) calling `SaveManager.save_meta(self)` | Phase 6 | Required by D-C-04; mirrors pattern Phase 5 used for RunStats |
| RewardScene/ShopScene/Dungeon use `CardRegistry.get_all_ids()` | All callers use `CardRegistry.get_unlocked_pool()` | Phase 6 | Required by D-U-04 to prevent placeholder leakage |

**Deprecated/outdated:**
- TileMap (deprecated in Godot 4.3+) — not used by Phase 6, but verify no copy-paste introduces it.
- `await` on `signal` from a freed node — CLAUDE.md flags as recurring bug. Phase 6 uses `connect(..., CONNECT_ONE_SHOT)`.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | GUT 9.x is installed and functional in the project (only verified via .gutconfig.json existence + addons/gut/plugin.cfg reference in project.godot) | Standard Stack | Tests can't run — but evidence is strong (existing test files use `extends GutTest` and the editor_plugins line confirms enabled) |
| A2 | `FileAccess.store_var()` writes synchronously and is durable by function return on macOS APFS (no fsync needed for v1 reliability) | Pattern 3 | If false, mid-run save trigger could race a process kill. v2 mitigation: add fsync. v1 acceptable per CLAUDE.md. |
| A3 | `change_scene_to_file()` after `save_run()` will not race the file write | Pattern 3 | If false, a corrupted run.sav could appear on disk. Since `FileAccess.open()`/`store_var()` is blocking and `file = null` on scope exit flushes, this is safe. |
| A4 | `BSP rooms / dungeon state` can survive a save/load round-trip because `cleared_rooms: Array[int]` and `dungeon_seed: int` deterministically regenerate the floor | D-R-02 schema | If BSP generator output is non-deterministic for a given seed, mid-run save will give a different layout on restore. Phase 3 was verified to be deterministic — but if Phase 6 testing reveals divergence, document and defer to Phase 8 polish. |
| A5 | RunStats.kills_this_run incremented in `_on_combat_ended(true)` only counts non-cleared rooms (i.e., a re-entry doesn't double-count) | D-S-05 | Re-entry should be impossible because `cleared_rooms` prevents combat re-trigger (Phase 4 logic). If false, kills inflate. Worth a smoke check in `test_run_stats_kills`. |
| A6 | `RunData.deck.duplicate()` produces a deep-enough copy for `pending_run_outcome` snapshot — true because deck is `Array[String]` (primitives only) | Pattern 5 | If deck ever changes to Array[CardData], `.duplicate()` defaults to shallow. As-of Phase 5, deck is still IDs only [VERIFIED: scripts/autoloads/RunData.gd:10]. |

## Open Questions

1. **Should mid-run quit-to-main-menu explicitly save, or rely on the most recent `transition_to()` having saved?**
   - What we know: Current main_scene has no "Quit to Menu" button mid-run. If Phase 7 adds one, the natural pattern is `GameState.transition_to(MAIN_MENU, main_scene.tscn)` — which under D-R-01 does NOT save (MAIN_MENU not in IN_RUN_PHASES).
   - What's unclear: Is the last room-transition save sufficient? Probably yes — between transitions there's no mutation worth losing.
   - Recommendation: Phase 6 does NOT add an explicit mid-quit save. Document as known limitation: player may lose at most the credits/cards earned since the last room transition. Phase 7 polish can add explicit `SaveManager.save_run(RunData)` on quit button if needed.

2. **`buff_starting_relic` — what if `RelicRegistry.get_unlocked_pool()` returns an empty list (impossible in practice but theoretically possible if base relics are empty)?**
   - What we know: 10 base relics always available (D-U-01), so pool is never empty in v1.
   - What's unclear: Should the buff silently no-op or push_warning?
   - Recommendation: `if pool.is_empty(): push_warning("buff_starting_relic active but pool empty"); return`. Then continue without granting the relic.

3. **Where should the run-end routing helper live: `combat_scene.gd` (private method) or a new `scripts/services/run_end.gd` utility?**
   - What we know: Only combat_scene.gd needs to call it today.
   - What's unclear: Future "die from outside combat" (poison damage on map?) would force extraction.
   - Recommendation: Phase 6 puts it in `combat_scene.gd` as `_route_to_run_summary(victory: bool)`. Defer extraction to v2; YAGNI.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Godot Engine | All work | ✓ (per project.godot config_version=5) | 4.4+ | — |
| GUT addon | All test work | ✓ (per `addons/gut/plugin.cfg` referenced in project.godot:33) | 9.x | — |
| `FileAccess` API | SaveManager | ✓ (built-in) | bundled | — |
| `randi()` / RandomNumberGenerator | Buff roll | ✓ (built-in) | bundled | — |

**Missing dependencies with no fallback:** None.
**Missing dependencies with fallback:** None.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | GUT 9.x [VERIFIED: addons/gut + .gutconfig.json] |
| Config file | `.gutconfig.json` (dirs=`test/unit/`, prefix=`test_`, suffix=`.gd`, include_subdirs, log_level=1) |
| Quick run command | Godot editor: GUT panel "Run All" — OR headless: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gexit` |
| Full suite command | Same — single suite |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|--------------|
| **META-01** | Death routes to RunSummaryScene; run.sav deleted; in-run state reset | integration (GUT) | `gut_cmdln.gd -gtest=test_permadeath_flow.gd::test_player_died_deletes_run_sav_and_resets` | ❌ Wave 0 — new file |
| **META-01** | Combat-scene `_route_to_run_summary(false)` produces correct routing | unit (GUT) | `test_permadeath_flow.gd::test_route_to_run_summary_loss_sets_phase_death` | ❌ Wave 0 |
| **META-01** | Order-of-ops: snapshot built before reset (R-01) | unit (GUT) | `test_permadeath_flow.gd::test_snapshot_captured_before_reset` — set floor=3 deck=[…] kills=7, call routing, assert pending_run_outcome captures original values | ❌ Wave 0 |
| **META-01** | Floor-3 boss victory routes to summary (fixes combat_scene.gd:627 bug) | integration (GUT) | `test_permadeath_flow.gd::test_floor3_boss_victory_routes_to_summary` | ❌ Wave 0 |
| **META-02** | `unlock_card(id)` deducts df, appends ID, persists | unit (GUT) | `test_meta_data_unlocks.gd::test_unlock_card_deducts_and_persists` | ❌ Wave 0 |
| **META-02** | `unlock_card(id)` returns false if insufficient df, mutates nothing | unit (GUT) | `test_meta_data_unlocks.gd::test_unlock_card_rejects_when_insufficient` | ❌ Wave 0 |
| **META-02** | `CardRegistry.get_unlocked_pool()` includes base always + unlocked unlockables | unit (GUT) | `test_registry_unlocked_pool.gd::test_card_pool_additive` | ❌ Wave 0 |
| **META-02** | RewardScene/ShopScene/DungeonScene loot use `get_unlocked_pool()` | integration (GUT) | `test_registry_unlocked_pool.gd::test_reward_scene_uses_unlocked_pool` — clean MetaData, instantiate RewardScene, assert no `unlockable_*` shown | ❌ Wave 0 |
| **META-03** | `unlock_relic(id)` deducts df, appends ID, persists | unit (GUT) | `test_meta_data_unlocks.gd::test_unlock_relic_deducts_and_persists` | ❌ Wave 0 |
| **META-03** | `RelicRegistry.get_unlocked_pool()` additive | unit (GUT) | `test_registry_unlocked_pool.gd::test_relic_pool_additive` | ❌ Wave 0 |
| **META-04** | `purchase_buff(id)` validates against BUFF_CATALOG, deducts, persists | unit (GUT) | `test_meta_data_buffs.gd::test_purchase_buff_valid_id` | ❌ Wave 0 |
| **META-04** | `purchase_buff` rejects unknown ID, already-purchased, insufficient df | unit (GUT) | `test_meta_data_buffs.gd::test_purchase_buff_rejection_paths` | ❌ Wave 0 |
| **META-04** | `RunData.reset_for_new_run()` applies max_hp buffs | unit (GUT) | `test_run_data_buffs.gd::test_max_hp_buffs_stack_independent` — set both buffs true, assert max_hp == 80+2+2 = 84 | ❌ Wave 0 |
| **META-04** | `RunData.reset_for_new_run()` applies starting_credits buff | unit (GUT) | `test_run_data_buffs.gd::test_starting_credits_buff` | ❌ Wave 0 |
| **META-04** | buff_starting_card_draw applied in combat (extra draw on first turn) | manual UAT | Human: enable buff in meta.sav, start combat, count starting hand | — manual |
| **META-04** | buff_starting_relic grants random relic on floor-1 entry | manual UAT | Human: enable buff in meta.sav, start run, observe relic on entry; rerun with same seed → same relic | — manual |
| **META-04** | Total effect cap respected (5 buffs × small effects) | review (no test) | Plan reviewer checks BUFF_CATALOG against design cap | — n/a |
| **META-05** | `compute_run_award(floor, boss, victory)` formula | unit (GUT) | `test_meta_data_currency.gd::test_award_formula_table` — table-driven: floor=1,no boss → 5; floor=3,boss,victory → 5*3+20+50=85; floor=3,no boss → 15 | ❌ Wave 0 |
| **META-05** | `award_data_fragments(n)` persists to disk | unit (GUT) | `test_meta_data_currency.gd::test_award_persists_via_save_meta` | ❌ Wave 0 |
| **META-05** | `spend(cost)` rejects when balance insufficient | unit (GUT) | `test_meta_data_currency.gd::test_spend_rejects_when_insufficient` | ❌ Wave 0 |
| **META-05** | Mid-run quit does NOT award df (D-C-05) | integration (GUT) | `test_permadeath_flow.gd::test_mid_run_quit_does_not_award` — simulate `transition_to(MAIN_MENU, ...)` from DUNGEON, assert MetaData.data_fragments unchanged | ❌ Wave 0 |
| **META-06** | RunSummaryScene reads pending_run_outcome and shows floor + deck + kills + df | integration (GUT) | `test_run_summary_scene.gd::test_renders_all_four_required_fields` — instantiate scene with mock pending_run_outcome, query Label nodes for expected text | ❌ Wave 0 |
| **META-06** | RunSummaryScene victory header differs from death header (D-S-03) | integration (GUT) | `test_run_summary_scene.gd::test_header_varies_by_outcome` | ❌ Wave 0 |
| **META-06** | "Return to Main Menu" button transitions to MAIN_MENU phase | integration (GUT) | `test_run_summary_scene.gd::test_return_button_routes_to_main_menu` | ❌ Wave 0 |
| **FOUN-04** (cross-cutting) | run.sav v2 round-trip preserves new keys (last_phase, last_scene_path) | unit (GUT) | `test_save_manager_v2.gd::test_run_sav_v2_round_trip` | ❌ Wave 0 |
| **FOUN-04** | meta.sav v2 round-trip preserves data_fragments | unit (GUT) | `test_save_manager_v2.gd::test_meta_sav_v2_round_trip` | ❌ Wave 0 |
| **FOUN-04** | Forward-compat: old run.sav without last_phase loads with default DUNGEON | unit (GUT) | `test_save_manager_v2.gd::test_old_run_sav_loads_with_defaults` | ❌ Wave 0 |
| **FOUN-04** | Forward-compat: old meta.sav without data_fragments loads with 0 | unit (GUT) | `test_save_manager_v2.gd::test_old_meta_sav_loads_with_zero_df` | ❌ Wave 0 |
| **FOUN-04** | `transition_to(DUNGEON, scene_path)` writes run.sav synchronously | integration (GUT) | `test_game_state_transition_save.gd::test_in_run_transition_writes_save` | ❌ Wave 0 |
| **FOUN-04** | `transition_to(MAIN_MENU, ...)` does NOT write run.sav | integration (GUT) | `test_game_state_transition_save.gd::test_main_menu_transition_skips_save` | ❌ Wave 0 |
| **RunStats** kills_this_run extension | `combat_ended(true)` increments kills | unit (GUT) | `test_run_stats_kills.gd::test_kills_increment_on_victory` | ❌ Wave 0 |
| **RunStats** kills_this_run extension | `combat_ended(false)` does not increment | unit (GUT) | `test_run_stats_kills.gd::test_kills_not_incremented_on_loss` | ❌ Wave 0 |
| **RunStats** kills_this_run extension | `reset_run_counters()` zeroes kills | unit (GUT) | `test_run_stats_kills.gd::test_reset_zeroes_kills` | ❌ Wave 0 |
| **Continue flow** | `continue_run()` populates RunData from run.sav | integration (GUT) | `test_continue_flow.gd::test_populates_run_data` | ❌ Wave 0 |
| **Continue flow** | Combat-restore fallback (D-R-05): last_phase=COMBAT → DUNGEON | unit (GUT) | `test_continue_flow.gd::test_combat_phase_falls_back_to_dungeon` | ❌ Wave 0 |
| **Continue flow — manual** | Quit mid-run from DUNGEON, relaunch, Continue, verify same floor + state | manual UAT | Human: play, quit at floor 2, relaunch, click Continue, verify HP/deck/relics/floor match | — manual |

### Sampling Rate
- **Per task commit:** Run the specific test file just modified — `gut_cmdln.gd -gtest=test_<file>.gd`. < 5 seconds.
- **Per wave merge:** Full GUT suite via `gut_cmdln.gd -gdir=res://test/unit/`. < 30 seconds locally.
- **Phase gate:** Full suite GREEN before `/gsd-verify-work`; 2 manual UATs documented as deferred-to-human (buff_starting_card_draw, mid-run quit+relaunch) or executed during verify-work.

### Wave 0 Gaps

All test files are NEW for Phase 6 except `test_save_manager.gd` and `test_run_stats.gd` (which exist and need EXTENSION, not replacement).

- [ ] `test/unit/test_meta_data_currency.gd` — covers META-05 (award formula, persist, spend)
- [ ] `test/unit/test_meta_data_unlocks.gd` — covers META-02, META-03 (unlock_card, unlock_relic)
- [ ] `test/unit/test_meta_data_buffs.gd` — covers META-04 (purchase_buff API)
- [ ] `test/unit/test_run_data_buffs.gd` — covers META-04 (buff application in reset_for_new_run)
- [ ] `test/unit/test_registry_unlocked_pool.gd` — covers D-U-03, D-U-04 (additive pool, downstream caller migration)
- [ ] `test/unit/test_permadeath_flow.gd` — covers META-01, META-05 (integration: snapshot order, df award, run.sav delete, reset, routing)
- [ ] `test/unit/test_run_summary_scene.gd` — covers META-06 (scene reads pending_run_outcome and renders all 4 fields)
- [ ] `test/unit/test_save_manager_v2.gd` — covers FOUN-04 schema v2 (new keys + forward-compat for old saves)
- [ ] `test/unit/test_game_state_transition_save.gd` — covers D-R-01 (mid-run save trigger in transition_to)
- [ ] `test/unit/test_continue_flow.gd` — covers D-R-03, D-R-05 (Continue button + combat fallback)
- [ ] `test/unit/test_run_stats_kills.gd` — covers D-S-05 (kills_this_run increment + reset)

**No framework install needed** — GUT 9.x already installed per project.godot:33.

## Project Constraints (from CLAUDE.md)

- **GDScript only** — no C# (Phase 6 has no temptation; all code is GDScript).
- **Resources hold data, Scenes hold view** — RunSummaryScene is `.tscn` (pure UI); BUFF_CATALOG is a const Dictionary in MetaData.gd (data); .tres files for cards/relics (data).
- **TileMapLayer (not TileMap)** — RunSummaryScene uses no map; verified no TileMap will be introduced.
- **Three (now 8) autoloads only — no logic in autoloads** — caveat: MetaData mutation methods (award/spend/unlock/purchase) are I/O orchestration, not game logic; they call `SaveManager.save_meta(self)`. This is consistent with existing Phase 5 RunStats which writes JSON. Verify reviewer accepts this; if rejected, move methods to a `scripts/services/meta_service.gd` static helper.
- **FileAccess.store_var() never JSON for save** — Phase 6 keeps run.sav/meta.sav binary; only `card_stats.json` (Phase 5) is JSON.
- **Save schema additive via `.get(key, default)`** — Phase 6 D-V-01 mandates this; matches Phase 4 `gold→credits` precedent.
- **GUT 9.x for tests** — all Phase 6 tests use `extends GutTest`.
- **GSD workflow enforcement** — Phase 6 execution must go through `/gsd-execute-phase`, not direct edits.
- **deep_duplicate() before adding to deck** — Phase 6 doesn't add cards to decks (Phase 8 does); only registers .tres in CardRegistry. No risk in Phase 6 directly.
- **`await` not on freed nodes** — Phase 6 uses one-shot timer connections in combat_scene routing (existing pattern).
- **Don't model cards as scenes** — Phase 6 doesn't; cards remain .tres.
- **Don't store Resource in save files** — Phase 6 doesn't; deck/relics remain Array[String].
- **Seed RNG** — `buff_starting_relic` roll must use seeded RandomNumberGenerator, not bare `randi()`.

## Sources

### Primary (HIGH confidence)
- `scripts/autoloads/SaveManager.gd` — API surface VERIFIED by direct read; all 6 methods exist as documented.
- `scripts/autoloads/MetaData.gd` — current shape VERIFIED; 4 fields + `populate_from_save`. No methods to remove or rename.
- `scripts/autoloads/RunData.gd` — `reset_for_new_run()` and `populate_from_save()` VERIFIED at lines 24-54.
- `scripts/autoloads/GameState.gd` — Phase enum, `pending_*` fields, `transition_to()` shape VERIFIED.
- `scripts/autoloads/RunStats.gd` — current shape VERIFIED; subscription points exist for extension.
- `scripts/autoloads/CardRegistry.gd` — `BASE_CARD_IDS` and `get_all_ids()` VERIFIED; overlay merge pattern VERIFIED.
- `scripts/autoloads/RelicRegistry.gd` — explicit preloads of 10 base relics VERIFIED.
- `scripts/autoloads/Events.gd` — all 6 signal names VERIFIED.
- `scenes/combat/combat_scene.gd:582-641` — current routing logic VERIFIED; bugs at line 627 (VICTORY routing to dungeon) and 641 (loss routing to dungeon) CONFIRMED.
- `scenes/main/main_scene.gd` — current minimal scene with only `_on_new_game_pressed` VERIFIED.
- `scenes/reward/reward_scene.gd:24`, `scenes/shop/shop_scene.gd:39-40`, `scenes/dungeon/dungeon_scene.gd:524` — direct callers of `get_all_ids()` VERIFIED via grep.
- `project.godot` — 8 autoloads VERIFIED; GUT plugin enabled VERIFIED.
- `.gutconfig.json` — GUT settings VERIFIED.
- `test/unit/test_save_manager.gd`, `test/unit/test_run_stats.gd` — existing GUT test patterns VERIFIED.
- `data/cards/strike.tres`, `data/relics/lucky_coin.tres` — placeholder .tres template format VERIFIED.

### Secondary (MEDIUM confidence)
- `.planning/phases/06-meta-progression-and-save-load/06-CONTEXT.md` — all decisions copied verbatim.
- `.planning/REQUIREMENTS.md` — META-01..06 + FOUN-04 mapped.
- `.planning/STATE.md` — Phase 5 complete, Phase 6 next.
- `.planning/ROADMAP.md` — Phase 6 success criteria confirmed.
- [GDQuest Save Game Godot 4](https://www.gdquest.com/library/save_game_godot4/) — confirms `FileAccess.store_var()` is the recommended binary path; no atomic writes recommended for v1.

### Tertiary (LOW confidence)
- None — all critical claims are VERIFIED against project files or CITED to GDQuest official guide / CLAUDE.md.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — every autoload, scene, and library directly inspected.
- Architecture: HIGH — all patterns derived from existing Phase 1–5 code; no novel patterns introduced.
- Pitfalls: HIGH — pitfalls cross-referenced against CLAUDE.md "What NOT To Use" + R-01/R-02/R-03 risks already identified in CONTEXT.md.
- Validation Architecture: HIGH — every META-* requirement has a concrete test target named.

**Research date:** 2026-05-19
**Valid until:** 2026-06-18 (30 days — stable codebase, no fast-moving deps).

## RESEARCH COMPLETE
