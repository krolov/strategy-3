---
phase: 02-card-combat-sandbox
reviewed: 2026-05-18T00:00:00Z
depth: standard
files_reviewed: 19
files_reviewed_list:
  - data/cards/defend.tres
  - data/cards/strike.tres
  - scenes/combat/card_ui.gd
  - scenes/combat/card_ui.tscn
  - scenes/combat/combat_scene.gd
  - scenes/combat/combat_scene.tscn
  - scripts/autoloads/CardRegistry.gd
  - scripts/combat_logic.gd
  - scripts/resources/effects/block_effect.gd
  - scripts/resources/effects/strength_effect.gd
  - scripts/resources/effects/vulnerability_effect.gd
  - scripts/resources/effects/weakness_effect.gd
  - scripts/resources/enemy_data.gd
  - test/unit/test_block_strength_effects.gd
  - test/unit/test_card_resources.gd
  - test/unit/test_card_ui.gd
  - test/unit/test_combat_fsm.gd
  - test/unit/test_combat_logic.gd
  - test/unit/test_weakness_vulnerability_effects.gd
findings:
  critical: 3
  warning: 3
  info: 2
  total: 8
status: issues_found
---

# Phase 02: Code Review Report

**Reviewed:** 2026-05-18
**Depth:** standard
**Files Reviewed:** 19
**Status:** issues_found

## Summary

Reviewed the full card combat sandbox implementation: two card resources, CardUI, CombatScene FSM, CombatLogic static helpers, four effect classes, EnemyData, and six GUT test suites. The scene architecture (Resources for data, Scenes for presentation, three autoloads) is correctly applied. The FSM structure, Block absorption, draw/discard cycle, and deep_duplicate pattern are all sound.

Three blockers were found. Two are architectural: player card damage bypasses the status modifier pipeline entirely (Strength and Weakness have zero effect on player attack output), and Strength is simultaneously documented as a permanent buff and implemented as a decaying counter — with the tests validating the incorrect behavior. The third blocker is a direct FSM invariant violation in `_resume_player_turn()`. Three warnings cover a SceneTreeTimer lifetime hazard, dead production code that inflates test confidence, and redundant is_connected guards that mask a design issue. Two info items cover dead UI nodes and a confusing preload placement.

---

## Critical Issues

### CR-01: Player card damage bypasses Strength, Weakness, and Vulnerability modifiers entirely

**File:** `scripts/resources/effects/damage_effect.gd:13`

**Issue:** `DamageEffect.apply()` calls `context.target.take_damage(amount)` directly, where `amount` is the raw card value. `CombatEntity.take_damage()` only performs Block absorption — it does not invoke `CombatLogic.calculate_damage()`. As a result:

- Player Strength (written by `StrengthEffect`) **never adds damage** to a Strike.
- Player Weakness (applied by the enemy's "weakness" intent) **never reduces** player card output.
- Enemy Vulnerability **never increases** damage dealt by player cards.

The enemy turn correctly calls `CombatLogic.calculate_damage(base, enemy_entity.as_dict(), player_entity.as_dict())` before `take_damage`. The player turn does not. The entire status modifier pipeline exists in `CombatLogic.calculate_damage` but is only reached by one of the two damage paths.

No existing test catches this because all `test_combat_logic.gd` tests call `CombatLogic.calculate_damage()` in isolation; no test plays a Strike card from a player with non-zero Strength and asserts the final HP.

**Fix:** `DamageEffect.apply()` must call `calculate_damage` before forwarding to `take_damage`:

```gdscript
func apply(context: Dictionary) -> void:
    if context.get("target") == null:
        push_error("DamageEffect.apply: context.target is null")
        return
    if context.get("caster") == null:
        push_error("DamageEffect.apply: context.caster is null")
        return
    var final_damage: int = CombatLogic.calculate_damage(
        amount,
        context.caster.as_dict(),
        context.target.as_dict()
    )
    context.target.take_damage(final_damage)
```

Note: `CombatEntity` is an inner class of `CombatScene`. `DamageEffect` (a Resource) cannot import `CombatScene`. The cleanest fix is to move `calculate_damage` to a dedicated autoload, or pass the pre-calculated damage value into the context dictionary from `CombatScene._handle_card_click()` before calling `effect.apply()`.

---

### CR-02: Strength is documented as permanent but decremented each STATUS_PHASE — implementation contradicts spec

**File:** `scripts/resources/effects/strength_effect.gd:6` and `scenes/combat/combat_scene.gd:399-403`

**Issue:** `StrengthEffect`'s class docstring states:

> "Does not expire via STATUS_PHASE (permanent buff per D-10)."

But `_run_status_phase()` at line 399 explicitly decrements Strength by 1 each turn alongside Weakness and Vulnerability:

```gdscript
for key in ["weakness", "vulnerability", "strength"]:
    entity.status_effects[key] = maxi(0, entity.status_effects.get(key, 0) - 1)
```

`test_combat_fsm.gd:40-43` validates the decrement behavior, so the tests are internally consistent with the implementation — but both the test and the implementation contradict the design requirement stated in the docstring. One of these is wrong: either Strength should not decay (design intent, docstring is correct) and the loop must exclude `"strength"`, or Strength does decay (implementation is correct) and the docstring is actively misleading. The docstring cites D-10 as the authority for permanence.

**Fix (if Strength is permanent per D-10):**

```gdscript
func _run_status_phase() -> void:
    ## Weakness and Vulnerability decay by 1 per turn.
    ## Strength is a permanent buff (D-10) — NOT decremented here.
    for entity in [player_entity, enemy_entity]:
        for key in ["weakness", "vulnerability"]:
            entity.status_effects[key] = maxi(0, entity.status_effects.get(key, 0) - 1)
```

Also update `_run_status_phase_on()` in `test_combat_fsm.gd` and the `test_status_phase_decrements_strength_by_1` test to reflect the permanent behavior.

**Fix (if Strength does decay):** Remove the permanence claim from `strength_effect.gd`'s docstring.

---

### CR-03: `_resume_player_turn()` directly assigns `state`, violating the single-dispatcher FSM invariant

**File:** `scenes/combat/combat_scene.gd:489`

**Issue:** The code comment at line 113 states:

> "## Private FSM state — never set directly; always via _set_state()."

`_resume_player_turn()` at line 489 does exactly that:

```gdscript
func _resume_player_turn() -> void:
    state = State.PLAYER_TURN   # <-- direct assignment
```

`_set_state()` is documented as "The single gatekeeper for all state changes." The reason `_resume_player_turn()` cannot call `_set_state(State.PLAYER_TURN)` is that `_set_state` dispatches to `_start_player_turn()`, which resets Block, refills energy, and draws 5 cards — none of which should happen mid-turn after a card play. The workaround is correct in intent but wrong in form: it bypasses any future side effects added to the `PLAYER_TURN` case in `_set_state`, and silently breaks the invariant.

**Fix:** Separate the turn-start logic from the FSM dispatch. Introduce a dedicated path in `_set_state`:

```gdscript
enum State {
    PLAYER_TURN,
    PLAYER_TURN_RESUME,   # post-card-play resume: no draw, no block reset, no energy reset
    CARD_RESOLVE,
    ENEMY_INTENT,
    ENEMY_TURN,
    STATUS_PHASE,
    COMBAT_END
}

# In _set_state():
State.PLAYER_TURN:
    _start_player_turn()
State.PLAYER_TURN_RESUME:
    _resume_player_turn()  # now legal to call _set_state(State.PLAYER_TURN_RESUME)
```

Alternatively, extract the "resume controls" behavior into a shared helper and call `_set_state(State.PLAYER_TURN)` only at genuine turn boundaries (after `STATUS_PHASE`), keeping a separate non-state code path for mid-turn resumption that does not set `state` at all.

---

## Warnings

### WR-01: `SceneTreeTimer` is not bound to the node — callback fires on freed object if scene exits unexpectedly

**File:** `scenes/combat/combat_scene.gd:347-348` and `444-445`

**Issue:** Both timers use `get_tree().create_timer()`, which returns a `SceneTreeTimer` whose lifetime is independent of the calling node. If the scene is freed externally (e.g., a future game-over screen, quit handler, or chapter transition added in later phases) while a timer is pending, the connected callback (`_on_intent_timer_timeout` or `_on_restart_timer_timeout`) will be called on the already-freed `CombatScene` node. In Godot 4 this is a runtime crash.

The comment at line 346 correctly avoids `await` but does not address the lifetime coupling problem. `CONNECT_ONE_SHOT` prevents double-firing but not the freed-node call.

**Fix:** Pass `false` as the `process_always` argument so the timer pauses with the scene, and guard with `is_instance_valid(self)` or use `bind()` to capture a weakref:

```gdscript
# Option A: process_always=false so timer pauses/dies with the scene tree node
var timer := get_tree().create_timer(INTENT_DISPLAY_DURATION, false)
timer.timeout.connect(_on_intent_timer_timeout, CONNECT_ONE_SHOT)

# Option B: bind self and guard at callback entry
timer.timeout.connect(_on_intent_timer_timeout.bind(self), CONNECT_ONE_SHOT)

func _on_intent_timer_timeout() -> void:
    if not is_instance_valid(self) or state != State.ENEMY_INTENT:
        return
    _set_state(State.ENEMY_TURN)
```

---

### WR-02: `CombatLogic.apply_damage_to()` is tested but never called in production — inflates test confidence

**File:** `scripts/combat_logic.gd:25-29`

**Issue:** `CombatLogic.apply_damage_to()` is exercised by `test_combat_fsm.gd:61-72` and `test_combat_logic.gd:108-137`. Neither call site exists in production code. `CombatScene` uses `CombatEntity.take_damage()` for all damage resolution (confirmed at lines 30-34 and 374). The only mention of `apply_damage_to` in `combat_scene.gd` is a comment explaining why it was NOT used (line 20).

This creates false confidence: passing tests for `apply_damage_to` say nothing about the actual damage path. If `CombatEntity.take_damage()` contains a bug, these tests will not catch it.

**Fix:** Either delete `apply_damage_to` (it is dead code), or make it the single canonical damage path used by both `DamageEffect` and `CombatEntity.take_damage()`. If the design intends `CombatEntity.take_damage()` as the production path, replace the `apply_damage_to` tests with tests that exercise `take_damage` directly on a `CombatEntity` instance.

---

### WR-03: `end_turn_button.pressed` signal connected in both `.tscn` and conditionally in code — is_connected guard is dead code that masks a coupling

**File:** `scenes/combat/combat_scene.gd:218-219` and `combat_scene.tscn:198`

**Issue:** The `.tscn` file wires `EndTurnButton.pressed` to `_on_end_turn_pressed` at line 198:

```
[connection signal="pressed" from="ActionBar/EndTurnButton" to="." method="_on_end_turn_pressed"]
```

`_start_player_turn()` then checks `is_connected` before adding another connection (lines 218-219), and `_resume_player_turn()` repeats the same guard (lines 492-493). Because the `.tscn` connection is established in `_ready()` before any code runs, `is_connected` will always return `true` at these call sites. The `connect()` call is permanently dead.

This is not a double-connection bug (the guard correctly prevents it), but the intent is contradictory: the code reads as if the connection might be absent, which it never is. Future developers may delete the `.tscn` connection not realizing it is the only real one, causing the button to stop working.

**Fix:** Remove the `is_connected` guard blocks from `_start_player_turn()` and `_resume_player_turn()`. Rely solely on the `.tscn` connection. If runtime connection is genuinely needed (e.g., the button is dynamically instantiated), remove the `.tscn` connection and connect once in `_ready()`.

---

## Info

### IN-01: `EnemyStatusRow` and `PlayerStatusRow` nodes in the scene have no code references — dead UI

**File:** `scenes/combat/combat_scene.tscn:84` and `133`

**Issue:** Two `HBoxContainer` nodes (`EnemyStatusRow` and `PlayerStatusRow`) exist in the scene tree but have no `@onready` references in `combat_scene.gd` and are never written to. Status effect counters (Strength, Weakness, Vulnerability, Block) are tracked in `CombatEntity.status_effects` but are never displayed visually anywhere.

**Fix:** Either add `@onready` references and populate these rows in `_update_ui()`, or remove the nodes until the feature is ready to be built. Dead scene nodes increase cognitive load when reading the `.tscn` diff.

---

### IN-02: `preload()` placed inside a function body rather than at class scope

**File:** `scenes/combat/combat_scene.gd:473`

**Issue:**

```gdscript
func _spawn_card_ui(card_data: CardData) -> void:
    var card_ui_scene: PackedScene = preload("res://scenes/combat/card_ui.tscn")
```

In GDScript, `preload()` is evaluated at parse time regardless of where it appears, so there is no runtime cost per call. However, placing it inside a function that is called once per card draw (up to 5 times per turn, potentially many times per combat) makes the intent unclear to readers and obscures that this is a constant. GDScript style places class-level constants at the top of the file.

**Fix:**

```gdscript
const CARD_UI_SCENE: PackedScene = preload("res://scenes/combat/card_ui.tscn")

func _spawn_card_ui(card_data: CardData) -> void:
    var card_ui: CardUI = CARD_UI_SCENE.instantiate() as CardUI
```

---

_Reviewed: 2026-05-18_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
