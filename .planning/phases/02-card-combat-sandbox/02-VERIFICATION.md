---
phase: 02-card-combat-sandbox
verified: 2026-05-18T06:05:22Z
status: human_needed
score: 9/10 must-haves verified
overrides_applied: 0
human_verification:
  - test: "Open Godot 4 editor, load project at /Users/krolov/study/strategy-3, run combat_scene.tscn (F6) and play ~5 full combat fights to confirm D-12 fun gate holds after post-review fixes"
    expected: "Combat loop is playable end-to-end: draw 5 cards, play with energy gating, end turn, enemy cycles attack(6)/block(5)/weakness(1), status phase runs, victory/defeat overlays appear, scene restarts after 1.5s. After 5 fights, developer still wants to play another fight."
    why_human: "The code review introduced three logic changes (CR-01: DamageEffect now routes through CombatLogic.calculate_damage; CR-02: Strength is now permanent; CR-03: mid-turn resume uses skip_draw path instead of _resume_player_turn). The 02-06-SUMMARY marks D-12 as passed, but that was confirmed before the post-review fixes. The changed logic paths (especially CR-03 mid-turn resume) require a fresh play-test to confirm no regressions introduced by the fixes. Additionally, CardUI hover StyleBox border (#E94560) is documented but not applied in code — verified visually."
---

# Phase 02: Card Combat Sandbox Verification Report

**Phase Goal:** Playable card combat sandbox — player can draw cards, play them with energy cost gating, trigger effects (damage, block, status), face an enemy that acts on a fixed intent cycle, and reach a win/lose condition. All combat logic is unit-tested and the fun gate (D-12) is passed.
**Verified:** 2026-05-18T06:05:22Z
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|---------|
| 1 | FSM has exactly 6 named states: PLAYER_TURN, CARD_RESOLVE, ENEMY_INTENT, ENEMY_TURN, STATUS_PHASE, COMBAT_END | ✓ VERIFIED | `combat_scene.gd:44-51` — enum State with all 6 names |
| 2 | Player can draw 5 cards per turn start; draw pile exhaustion reshuffles discard | ✓ VERIFIED | `combat_scene.gd:282-305` — `_draw_cards(5)` + `_reshuffle_discard()` with `discard_pile.clear()` |
| 3 | Playing a card costs energy; energy gates play; insufficient energy flashes warning | ✓ VERIFIED | `combat_scene.gd:237-242` — `if current_energy < card_data.cost: _flash_card_ui(card_data); return` |
| 4 | Enemy cycles attack(6)/block(5)/weakness(1); intent displayed before enemy acts | ✓ VERIFIED | `combat_scene.gd:127-136` — stub EnemyData created in `_ready()` with 3-entry cycle; `_show_enemy_intent()` at ENEMY_INTENT state |
| 5 | All 4 status effects exist: Strength, Weakness, Vulnerability, Block (counter-based) | ✓ VERIFIED | `block_effect.gd`, `strength_effect.gd`, `weakness_effect.gd`, `vulnerability_effect.gd` — all extend CardEffect, null-guarded, additive stacking |
| 6 | Block absorbs damage and resets at owner's turn start | ✓ VERIFIED | `CombatEntity.take_damage()` at `combat_scene.gd:30-34` absorbs block; block reset at PLAYER_TURN start (`combat_scene.gd:213`) and ENEMY_TURN start (`combat_scene.gd:369`) |
| 7 | Card damage applies Strength/Weakness/Vulnerability modifiers (CR-01 fix) | ✓ VERIFIED | `damage_effect.gd:16-21` — routes through `CombatLogic.calculate_damage(amount, context.caster.as_dict(), context.target.as_dict())` then `context.target.take_damage(final_damage)` |
| 8 | Win/lose condition reached; Events.combat_ended emitted; scene restarts | ✓ VERIFIED | `combat_scene.gd:431-454` — `_end_combat()` emits `Events.combat_ended.emit(victory)`, shows result label, timer → `reload_current_scene()` |
| 9 | All unit-testable combat logic covered by GUT tests | ✓ VERIFIED | 14 tests in `test_combat_logic.gd` (damage modifiers, Fisher-Yates draw pile), 9 tests in `test_card_resources.gd` (card .tres fields), 7+5 in `test_block_strength_effects.gd` + `test_weakness_vulnerability_effects.gd`, 5 in `test_combat_fsm.gd` (STATUS_PHASE) |
| 10 | D-12 fun gate passed: developer played ~5 fights and wants to continue | ? NEEDS HUMAN | Developer committed `6756539` ("D-12 fun gate passed") pre-code-review. Three post-review logic changes (CR-01, CR-02, CR-03) alter combat behavior. Needs fresh verification after fixes. |

**Score:** 9/10 truths verified

### Deferred Items

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `scripts/resources/effects/block_effect.gd` | BlockEffect applies block to caster | ✓ VERIFIED | class_name BlockEffect, extends CardEffect, writes to context.caster.status_effects["block"] |
| `scripts/resources/effects/strength_effect.gd` | StrengthEffect applies strength to caster | ✓ VERIFIED | class_name StrengthEffect, extends CardEffect, writes to context.caster.status_effects["strength"] |
| `scripts/resources/effects/weakness_effect.gd` | WeaknessEffect applies weakness to target | ✓ VERIFIED | class_name WeaknessEffect, extends CardEffect, writes to context.target.status_effects["weakness"] |
| `scripts/resources/effects/vulnerability_effect.gd` | VulnerabilityEffect applies vulnerability to target | ✓ VERIFIED | class_name VulnerabilityEffect, extends CardEffect, writes to context.target.status_effects["vulnerability"] |
| `scripts/resources/enemy_data.gd` | EnemyData Resource with intent_cycle | ✓ VERIFIED | class_name EnemyData, extends Resource, @export enemy_name/max_hp(40)/intent_cycle(Array) |
| `scripts/combat_logic.gd` | CombatLogic pure math helpers | ✓ VERIFIED | class_name CombatLogic, extends RefCounted, static calculate_damage() and build_draw_pile(); apply_damage_to() intentionally removed (WR-02) — behavior lives in CombatEntity.take_damage() |
| `data/cards/strike.tres` | Strike card: id=strike, cost=1, DamageEffect(6) | ✓ VERIFIED | id="strike", card_name="Strike", cost=1, description="Deal 6 damage.", DamageEffect amount=6 |
| `data/cards/defend.tres` | Defend card: id=defend, cost=1, BlockEffect(5) | ✓ VERIFIED | id="defend", card_name="Defend", cost=1, description="Gain 5 Block.", BlockEffect amount=5 |
| `scenes/combat/card_ui.gd` | CardUI controller with setup(), flash_unplayable(), card_clicked signal | ✓ VERIFIED | class_name CardUI, extends Panel, signal card_clicked, setup()/flash_unplayable()/set_playable()/animate_play_and_free(); no await |
| `scenes/combat/card_ui.tscn` | CardUI scene with 4 child nodes | ✓ VERIFIED | Panel root, CostLabel/ArtRect/NameLabel/DescLabel children, script ref to card_ui.gd, minimum size 80x110 |
| `scenes/combat/combat_scene.gd` | CombatScene FSM with complete battle loop | ✓ VERIFIED | extends Control, CombatEntity inner class, enum State with 6 states, _set_state() dispatcher, complete turn sequence; no await |
| `scenes/combat/combat_scene.tscn` | Full combat scene with all UI nodes wired | ✓ VERIFIED | HandArea, EnemyArea/EnemyPanel/EnemyIntentDisplay, PlayerArea/PlayerHPBar, ActionBar/EndTurnButton, ResultLabel all present; EndTurnButton.pressed connected to _on_end_turn_pressed |
| `test/unit/test_combat_logic.gd` | GUT tests for CombatLogic | ✓ VERIFIED | 14 test functions covering damage modifiers, draw pile length/mutation; extends GutTest |
| `test/unit/test_card_resources.gd` | GUT tests for card .tres files | ✓ VERIFIED | 9 test functions; strike.tres and defend.tres field values + deep_duplicate isolation |
| `test/unit/test_combat_fsm.gd` | GUT tests for STATUS_PHASE and entity logic | ✓ VERIFIED | 5 test functions (down from plan's 7 — 2 apply_damage_to tests removed per WR-02 intentional cleanup; remaining 5 cover STATUS_PHASE counter logic) |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `combat_scene.gd` | `scripts/combat_logic.gd` | `CombatLogic.calculate_damage()` | ✓ WIRED | `combat_scene.gd:377-381` (enemy damage), `damage_effect.gd:16-21` (player damage) |
| `combat_scene.gd` | `scripts/autoloads/Events.gd` | `Events.combat_ended.emit()` | ✓ WIRED | `combat_scene.gd:447`, `events.card_played.emit()` at `combat_scene.gd:256`, `Events.deck_reshuffled.emit()` at `combat_scene.gd:305` |
| `combat_scene.gd` | `scripts/autoloads/RunData.gd` | `RunData.deck` read at start, `RunData.hp` written at COMBAT_END | ✓ WIRED | `combat_scene.gd:161-165` (deck read), `combat_scene.gd:449` (hp write) |
| `combat_scene.tscn` | `combat_scene.gd` | script reference on root node | ✓ WIRED | `combat_scene.tscn:3` — `ext_resource path="res://scenes/combat/combat_scene.gd"` |
| `combat_scene.tscn` | HandArea, all @onready nodes | node paths matching @onready declarations | ✓ WIRED | HandArea at `combat_scene.tscn:138`; all @onready paths match .tscn node hierarchy |
| `scripts/autoloads/CardRegistry.gd` | `data/cards/strike.tres` | `load()` in `_ready()` | ✓ WIRED | `CardRegistry.gd:11` — uses `load()` not `preload()` (minor deviation — functionally equivalent at runtime) |
| `card_ui.gd` | `scripts/resources/card_data.gd` | `var card_data: CardData` in setup() | ✓ WIRED | `card_ui.gd:18` — `var card_data: CardData` |
| `damage_effect.gd` | `combat_scene.gd` CombatEntity | `context.target.take_damage(final_damage)` | ✓ WIRED | `damage_effect.gd:21` — calls take_damage on CombatEntity after calculate_damage (CR-01 fix applied) |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `combat_scene.gd` HP bars | `player_entity.hp` / `enemy_entity.hp` | `CombatEntity.take_damage()` mutating hp; initialized from RunData.hp / enemy_data.max_hp | Yes — entity hp updates on each damage event | ✓ FLOWING |
| `combat_scene.gd` energy label | `current_energy` | Reset at PLAYER_TURN (`current_energy = max_energy`), decremented at card play | Yes — real-time energy state | ✓ FLOWING |
| `combat_scene.gd` draw/discard counts | `draw_pile.size()` / `discard_pile.size()` | Managed by `_draw_cards()`, `_reshuffle_discard()`, `_on_end_turn_pressed()` | Yes — array lengths reflect actual pile sizes | ✓ FLOWING |
| `CardUI` labels | `card_data.card_name`, `cost`, `description` | `deep_duplicate()` of CardData loaded from `.tres` via CardRegistry | Yes — real .tres data, isolated copy per card instance | ✓ FLOWING |

### Behavioral Spot-Checks

Not runnable headlessly — Godot project requires editor or exported build. Skipped: no standalone entry point outside Godot editor.

### Requirements Coverage

| Requirement | Source Plan(s) | Description | Status | Evidence |
|-------------|----------------|-------------|--------|---------|
| COMB-01 | 02-05, 02-06 | Turn-based combat with explicit FSM | ✓ SATISFIED | 6-state enum, `_set_state()` dispatcher, full turn sequence in `combat_scene.gd` |
| COMB-02 | 02-05, 02-06 | Energy system, resets per turn, gates card play | ✓ SATISFIED | `max_energy=3`, reset at PLAYER_TURN, decrement on play, gate check `current_energy < card_data.cost` |
| COMB-03 | 02-05 | Draw/discard cycle with reshuffle | ✓ SATISFIED | `_draw_cards()`, `_reshuffle_discard()`, `Events.deck_reshuffled.emit()` |
| COMB-04 | 02-04 | Player plays cards from hand by click | ✓ SATISFIED | CardUI emits `card_clicked`, CombatScene wires `_on_card_clicked` with state guard |
| COMB-05 | 02-01, 02-05 | Block absorbs damage, resets at turn start | ✓ SATISFIED | `CombatEntity.take_damage()` with block absorption; block reset at PLAYER_TURN and ENEMY_TURN start |
| COMB-06 | 02-05, 02-06 | Enemy displays intent icon+value before acting | ✓ SATISFIED | ENEMY_INTENT state, `_show_enemy_intent()` sets IntentIcon color and IntentLabel text |
| COMB-07 | 02-01, 02-05 | 4 status effects: Strength, Weakness, Vulnerability, Block | ✓ SATISFIED | 4 CardEffect subclasses, CombatLogic.calculate_damage applies modifiers, STATUS_PHASE decrements weakness/vulnerability |
| CARD-02 | 02-02 | Cards have: name, energy cost, description, pixel art | ✓ PARTIAL | strike.tres and defend.tres have name, cost, description. Art field is a ColorRect programmer-art placeholder (ArtRect in card_ui.tscn) — no pixel art yet. CLAUDE.md and Phase 2 plan explicitly scope pixel art to Phase 8. |
| UI-02 | 02-06 | Combat screen: hand, HP bars, energy, status, enemy intent | ✓ SATISFIED | combat_scene.tscn has HandArea, PlayerHPBar, EnemyHPBar, EnergyDisplay, EnemyIntentDisplay, EnemyStatusRow, PlayerStatusRow |

**Note on CARD-02:** The requirement text specifies "pixel art" but CLAUDE.md §Art and the Phase 2 plan explicitly state programmer-art placeholders through Phase 7, with real pixel art in Phase 8. The `art: Texture2D` field exists on CardData (CARD-02 structural requirement met). The pixel art content requirement is tracked to Phase 8.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `scripts/autoloads/CardRegistry.gd` | 11, 13 | Uses `load()` instead of `preload()` | ℹ️ Info | Plan specified `preload()` for compile-time path validation; `load()` defers to runtime. Functionally equivalent for existing files. No crash risk since files are present. |
| `test/unit/test_card_resources.gd` | 9, 13, 17, etc. | Uses `load()` instead of `preload()` | ℹ️ Info | Plan required `preload()`. Functionally equivalent for existing .tres files. GUT tests run correctly. |
| `scenes/combat/card_ui.gd` | 72 | Hover StyleBox border (#E94560) commented out | ℹ️ Info | "StyleBox border accent applied at mouse hover" is a comment-only; no actual `add_theme_stylebox_override()` call. 02-04-SUMMARY explicitly defers this to Plan 05/Phase 5. Non-blocking for sandbox. |

No blockers found. No empty implementations, no TODO/FIXME stubs in critical paths, no await in combat scripts.

### Human Verification Required

#### 1. Post-Review Combat Playtest (D-12 Re-verification)

**Test:** Open Godot 4.4 editor at `/Users/krolov/study/strategy-3`. Run `scenes/combat/combat_scene.tscn` (F6). Play approximately 5 complete combat fights.

**What to verify per fight:**
- Turn 1: Draw 5 cards, energy shows "3 / 3 Energy", DrawCount shows 4 (9 deck - 5 drawn), DiscardCount shows 0
- Play a Strike: enemy HP decreases by 6 (no modifiers), energy decreases by 1, card animates away
- Try playing a card with 0 energy: card flashes yellow (#FFC107), no play occurs
- Play a Defend: player Block counter should increment (verify via damage absorption next enemy turn)
- Click End Turn: "Attack 6" intent appears on EnemyIntentDisplay with red icon, enemy deals 6 damage after 0.8s
- Turn 2: enemy does "Block 5" (second intent cycle entry), enemy takes no damage from next attack up to 5
- Turn 3: enemy does "Weakness 1" — player should have 1 weakness stack applied
- Play Strike with weakness active: damage should be floor(6 * 0.75) = 4 (verifies CR-01 fix is live)
- Play until enemy HP = 0: "You Win!" overlay appears (green), scene restarts after 1.5s
- Play until player HP = 0: "You Lose!" overlay appears (red), scene restarts after 1.5s
- After ~5 fights: "Do I want to play another fight?" — YES passes D-12, NO requires balance rebalancing

**Expected:** All of the above work correctly with no crashes or stuck states. Particularly, mid-turn card plays do NOT reset block/energy (CR-03 fix). Strength modifier on player applies when player has strength stacks (CR-01 fix).

**Why human:** Combat requires the Godot editor runtime. The D-12 fun gate is inherently a subjective developer judgment. The three post-review logic changes (CR-01, CR-02, CR-03) changed runtime behavior that cannot be verified without running the scene. The 02-06-SUMMARY's D-12 confirmation predates these fixes.

---

### Gaps Summary

No blocking gaps identified. All 12 production files exist, are substantive, and are correctly wired. The `CombatLogic.apply_damage_to()` was intentionally removed (WR-02 code review finding — dead production code); its behavior is correctly implemented in `CombatEntity.take_damage()` which handles Block absorption with the same logic. The STATUS_PHASE deviation (Strength not decremented) correctly follows D-10 (permanent buff) as documented in 02-CONTEXT.md; the plan's own behavior spec had an internal inconsistency that was correctly resolved in favor of the locked design decision.

The one open item is re-verification of D-12 after post-review fixes, which requires human play-testing. This is categorized as `human_needed` not `gaps_found` because the automated portion is fully verified.

---

_Verified: 2026-05-18T06:05:22Z_
_Verifier: Claude (gsd-verifier)_
