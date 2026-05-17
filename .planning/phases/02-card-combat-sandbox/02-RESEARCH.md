# Phase 2: Card Combat Sandbox - Research

**Researched:** 2026-05-17
**Domain:** Godot 4 turn-based card combat — FSM, energy, deck cycling, status effects, enemy intent, UI Control nodes
**Confidence:** HIGH

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**D-01:** Single click plays a card immediately — no drag-and-drop, no target selection. Enemy is always the sole target.
**D-02:** Insufficient energy: card flashes Warning (#FFC107) and is rejected visually. No confirmation dialog.
**D-03:** Starter test deck: Strike ×5 and Defend ×4 (9 cards total).
**D-04:** Status effects via CardEffect subclasses. Stub enemy intent includes Weakness for testability.
**D-05:** Draw 5 cards per turn start. No hand size lower limit (draw whatever remains if fewer than 5 exist).
**D-06:** Base energy: 3 per turn. Unused energy burns at turn end (no carry-over).
**D-07:** Stub enemy alternates: Attack 6 / Block 5 each turn.
**D-08:** Intent icon + value displayed above enemy before its turn; cleared after ENEMY_TURN.
**D-09:** Stub enemy HP = 40.
**D-10:** Four status effects as counters in Dictionary per entity: Block (resets at turn start), Strength (+N per attack), Weakness (×0.75 attacker), Vulnerability (×1.5 defender, round up).
**D-11:** Status application in STATUS_PHASE (after ENEMY_TURN); Block resets at start of owner's turn.
**D-12:** Fun gate: developer plays ~5 fights. If still wanting more → Phase 2 complete.
**D-13:** Not wanting to continue → fix balance, re-run gate.

### Claude's Discretion

- Concrete structure of CombatScene.gd (scene+script vs. pure GDScript object).
- Visual card hand layout and hover animation (placeholder level; Phase 8 finalizes).
- Names of CardEffect subclasses (follow Phase 1 naming convention: PascalCase, `_effect.gd` suffix pattern).

### Deferred Ideas (OUT OF SCOPE)

- Drag-and-drop card management — deferred to Phase 8 polish.
- Additional status-carrying cards (Ironclad, Weaken) — add only if Phase 2 status testing reveals gaps.
- External playtesters — self-testing only for Phase 2.
- Phantom Camera for dungeon — Phase 3.
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| COMB-01 | Turn-based combat with explicit FSM states | FSM pattern verified; enum State + `_set_state()` dispatcher documented below |
| COMB-02 | Energy/mana refills each turn; cards cost energy | Energy counter pattern verified from slashskill.com + guladam reference |
| COMB-03 | Draw/Discard cycle; empty draw pile reshuffles discard | `pop_back()` + reshuffle pattern verified from reference project |
| COMB-04 | Player plays cards from hand via click | `_gui_input()` on Panel node — verified from Godot docs |
| COMB-05 | Block absorbs damage, resets at turn start | Dictionary counter pattern; take_damage() modifier chain documented |
| COMB-06 | Enemy shows intent icon + value before acting | EnemyData Resource with `intent_cycle: Array[Dictionary]` pattern |
| COMB-07 | 4 status effects: Strength, Weakness, Vulnerability, Block | CardEffect subclass pattern per D-04; modifier math documented |
| CARD-02 | Card has name, cost, description, art | CardData Resource already built in Phase 1; art = Texture2D (null for Phase 2) |
| UI-02 | Combat screen: hand, HP, energy, statuses, enemy intent | UI-SPEC.md (approved) + Godot Control node hierarchy documented |
</phase_requirements>

---

## Summary

Phase 2 builds a self-contained combat loop on top of the Phase 1 foundation. All data contracts are already established: `CardData`, `CardEffect.apply(context)`, `Events` signals, and the six autoloads. Phase 2 adds the runtime layer: `CombatScene.gd` (the FSM coordinator), entity scripts with HP/block/status dictionaries, four new `CardEffect` subclasses, two starter card `.tres` files, one stub enemy `EnemyData` Resource, and the full UI layout defined in the approved `02-UI-SPEC.md`.

The architecture is deliberately flat: a single `CombatScene.gd` owns the FSM enum and all state transitions; no sub-state-machines, no behavior trees. The guladam reference project confirms this approach is sufficient for a 3-floor game. The critical technical risks are (1) shared Resource mutation if `deep_duplicate()` is skipped when building the combat hand, and (2) `await`-on-freed-node crashes during combat cleanup — both are well-understood with known mitigations.

The UI layer uses only Godot's built-in Control nodes and Tween API per `02-UI-SPEC.md`. No new addons are required; GUT (already installed) covers all unit-testable logic.

**Primary recommendation:** Implement CombatScene.gd as a single script with a `_set_state(new_state)` dispatcher method. Keep all entity logic in lightweight inner classes (or standalone `.gd` scripts) — avoid scenes for data objects. Use `pop_back()` for O(1) draw-pile operations. Status effects live as Dictionary counters on each entity, not as node children.

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| FSM state transitions | CombatScene (script) | — | Single owner of game loop; no split ownership |
| Card data (name, cost, effects) | Resource / `.tres` files | CardRegistry autoload | Data layer established in Phase 1 |
| Card UI presentation | CardUI scene (.tscn + .gd) | CombatScene (instantiates) | Resources hold data, Scenes hold presentation (CLAUDE.md rule) |
| Energy tracking | CombatScene local var | EnergyDisplay UI node | Not in RunData (D-06: combat-local) |
| Hand / draw pile / discard | CombatScene local arrays | — | Ephemeral combat state; not saved mid-combat (out of scope) |
| Status effect counters | Entity object (player_entity / enemy_entity) | STATUS_PHASE handler in CombatScene | Per-entity Dictionary; CombatScene reads/writes during STATUS_PHASE |
| Enemy intent display | EnemyIntentDisplay Control node | EnemyData Resource | View reads from data Resource; CombatScene drives when to show/hide |
| Damage calculation | CombatScene (modifier chain) | CardEffect subclasses | Modifiers applied before `apply(context)` is called |
| Scene transitions | GameState autoload | — | All transitions via `GameState.transition_to()` (established pattern) |
| Events / signals | Events autoload | — | `card_played`, `combat_ended`, `deck_reshuffled` already declared |

---

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| GDScript | Godot 4.4 built-in | All game logic | CLAUDE.md mandate; GDScript-only project |
| Godot Control nodes | 4.4 | All UI (Panel, HBoxContainer, VBoxContainer, ProgressBar, Label, Button) | Native Godot UI toolkit; no external deps |
| Tween (create_tween()) | 4.4 built-in | Card play animation, damage flash, modulate effects | Standard Godot animation API; bind_node() ensures cleanup |
| GUT v9.x | Already installed (Phase 1) | Unit tests for FSM logic, effect math, deck cycling | Already configured; no new install needed |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Resource (.tres) | Godot 4.4 | CardData instances, EnemyData definition | All data definitions; never store logic |
| preload() | Built-in | Preload CardUI.tscn, card .tres files at scene load | Use for frequently instantiated scenes (card hand) |
| PackedScene.instantiate() | Built-in | Spawn CardUI nodes into HandArea | Every draw operation creates a new CardUI instance |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Dictionary counters for status effects | Node children (StatusUI instances) | guladam uses node children; for Phase 2 with 4 statuses and no animation, Dictionary is simpler and directly matches D-10 decision |
| Single CombatScene.gd FSM | Separate PlayerHandler + EnemyHandler classes | guladam splits into handlers; valid for large projects; for Phase 2 solo loop, monolithic CombatScene is simpler and Claude's discretion |

**Installation:** No new packages. All tools are Godot 4.4 built-ins or already-installed addons.

---

## Architecture Patterns

### System Architecture Diagram

```
[Player click on CardUI]
        |
        v
CombatScene._handle_card_click(card_data)
        |
        +--[energy < cost]--> flash Warning color --> return
        |
        +--[energy >= cost]
              |
              v
        _set_state(CARD_RESOLVE)
              |
              v
        Tween: card animates to center
              |
              v
        _apply_card(card_data)
          - modifier chain: apply Weakness/Vulnerability modifiers
          - CardEffect.apply(context) for each effect in card.effects
          - Events.card_played.emit(card_data)
          - current_energy -= card.cost
          - move card ID to discard_pile
              |
              v
        CardUI.queue_free()
        _set_state(PLAYER_TURN)  [if hand still has cards]

[Player clicks End Turn]
        |
        v
CombatScene._on_end_turn_pressed()
        |
        v
_set_state(CARD_RESOLVE)  → discard remaining hand
        |
        v
_set_state(ENEMY_INTENT)  → show intent display
        |
        [0.8s delay or await signal]
        v
_set_state(ENEMY_TURN)    → enemy executes intent
        |
        v
_set_state(STATUS_PHASE)  → decrement counters; reset Block if at turn start
        |
        v
_check_combat_end()       → if player_hp<=0 or enemy_hp<=0 → COMBAT_END
        |
        v
_set_state(PLAYER_TURN)   → reset energy, draw 5, enable controls
```

### Recommended Project Structure (Phase 2 additions)

```
scenes/
├── combat/
│   ├── combat_scene.tscn       # CombatScene root
│   ├── combat_scene.gd         # FSM, game loop, event wiring
│   └── card_ui.tscn            # CardUI scene (Panel + CostLabel + ArtRect + NameLabel + DescLabel)
│       └── card_ui.gd          # _gui_input() click handler, hover, flash animation
scripts/
├── resources/
│   ├── enemy_data.gd           # EnemyData Resource: hp, max_hp, intent_cycle
│   └── effects/
│       ├── block_effect.gd     # BlockEffect: adds N to entity status_effects["block"]
│       ├── strength_effect.gd  # StrengthEffect: adds N to entity status_effects["strength"]
│       ├── weakness_effect.gd  # WeaknessEffect: adds N to entity status_effects["weakness"]
│       └── vulnerability_effect.gd  # VulnerabilityEffect: adds N to status_effects["vulnerability"]
data/
└── cards/
    ├── strike.tres             # CardData: id="strike", cost=1, effects=[DamageEffect(6)]
    └── defend.tres             # CardData: id="defend", cost=1, effects=[BlockEffect(5)]
```

### Pattern 1: Enum FSM with `_set_state()` Dispatcher

**What:** CombatScene owns a single `state` variable of type `enum State`. All transitions go through `_set_state()`.
**When to use:** Every state change — never assign `state` directly from outside `_set_state()`.

```gdscript
# Source: CLAUDE.md §Battle State Machine + slashskill.com FSM pattern
extends Control

enum State {
    PLAYER_TURN,
    CARD_RESOLVE,
    ENEMY_INTENT,
    ENEMY_TURN,
    STATUS_PHASE,
    COMBAT_END
}

var state: State = State.PLAYER_TURN

func _set_state(new_state: State) -> void:
    state = new_state
    match state:
        State.PLAYER_TURN:
            _start_player_turn()
        State.CARD_RESOLVE:
            pass  # transition only; resolved synchronously
        State.ENEMY_INTENT:
            _show_enemy_intent()
        State.ENEMY_TURN:
            _execute_enemy_turn()
        State.STATUS_PHASE:
            _run_status_phase()
        State.COMBAT_END:
            _end_combat()

func _start_player_turn() -> void:
    current_energy = max_energy          # D-06: 3 energy
    # Block resets at START of player's own turn (D-11 exception)
    player_entity.status_effects["block"] = 0
    _draw_cards(5)                       # D-05
    end_turn_button.disabled = false
    _update_ui()
```

[VERIFIED: CLAUDE.md §Battle State Machine, slashskill.com deckbuilder patterns]

### Pattern 2: Draw Pile Cycling with `pop_back()`

**What:** Draw pile is an `Array[String]` of card IDs. Pop from back (O(1)). Reshuffle discard into draw when draw is empty.
**When to use:** Every `_draw_cards()` call at turn start.

```gdscript
# Source: slashskill.com deckbuilder tutorial — pop_back() for O(1) draw
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
var hand: Array[CardData] = []

func _draw_cards(count: int) -> void:
    for i in count:
        if draw_pile.is_empty():
            if discard_pile.is_empty():
                return  # no cards left anywhere
            _reshuffle_discard()
        var card_id: String = draw_pile.pop_back()
        var card_data: CardData = CardRegistry.get_card(card_id)
        if card_data == null:
            push_error("Unknown card ID in draw pile: " + card_id)
            continue
        # CRITICAL: deep_duplicate() before adding to hand (D-12 / Phase 1 rule)
        hand.append(card_data.deep_duplicate())
        _spawn_card_ui(hand.back())

func _reshuffle_discard() -> void:
    draw_pile.assign(discard_pile)
    discard_pile.clear()
    draw_pile.shuffle()
    Events.deck_reshuffled.emit()
```

[VERIFIED: slashskill.com pattern; deep_duplicate requirement from Phase 1 CONTEXT.md D-12]

### Pattern 3: Status Effect Dictionary on Entity

**What:** Each entity (player, stub enemy) carries `status_effects: Dictionary`. Keys: "block", "strength", "weakness", "vulnerability". Values: `int` counters. CombatScene reads and modifies these during state transitions.
**When to use:** All status application, modifier math, expiry.

```gdscript
# Entity structure (inline in CombatScene or separate entity script)
var player_entity := {
    "hp": 0,
    "max_hp": 80,
    "status_effects": {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0}
}
var enemy_entity := {
    "hp": 40,
    "max_hp": 40,
    "status_effects": {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0},
    "intent_index": 0
}

# Damage calculation with modifiers (D-10 math)
func _calculate_damage(base: int, attacker: Dictionary, defender: Dictionary) -> int:
    var dmg: float = float(base)
    # Strength: attacker deals +N per hit
    dmg += float(attacker.status_effects.get("strength", 0))
    # Weakness: attacker deals 0.75x (floor)
    if attacker.status_effects.get("weakness", 0) > 0:
        dmg = floor(dmg * 0.75)
    # Vulnerability: defender takes 1.5x (ceil)
    if defender.status_effects.get("vulnerability", 0) > 0:
        dmg = ceil(dmg * 1.5)
    return int(dmg)

func _apply_damage_to(target: Dictionary, amount: int) -> void:
    var block: int = target.status_effects.get("block", 0)
    var absorbed: int = mini(block, amount)
    target.status_effects["block"] = block - absorbed
    target["hp"] = maxi(0, target.hp - (amount - absorbed))
```

[VERIFIED: Math rules from CONTEXT.md D-10; Dictionary pattern matches Phase 1 RunData.status_effects field]

### Pattern 4: CardEffect Subclass with Status Modifier

**What:** New CardEffect subclasses for Phase 2. Each modifies `context.target.status_effects[key]` (stacking by addition).

```gdscript
# scripts/resources/effects/block_effect.gd
# Source: CardEffect base established in Phase 1; pattern verified from guladam statuses
class_name BlockEffect
extends CardEffect

@export var amount: int = 0

func apply(context: Dictionary) -> void:
    if context.get("caster") == null:
        push_error("BlockEffect.apply: context.caster is null")
        return
    # Block applies to CASTER (player defends themselves)
    var target = context.caster
    target.status_effects["block"] = target.status_effects.get("block", 0) + amount
```

```gdscript
# scripts/resources/effects/weakness_effect.gd
class_name WeaknessEffect
extends CardEffect

@export var amount: int = 0  # stacks of weakness to apply

func apply(context: Dictionary) -> void:
    if context.get("target") == null:
        push_error("WeaknessEffect.apply: context.target is null")
        return
    context.target.status_effects["weakness"] = \
        context.target.status_effects.get("weakness", 0) + amount
```

[VERIFIED: CardEffect.apply(context) signature from Phase 1 CONTEXT.md D-05/D-06; composition pattern from guladam exposed.gd]

### Pattern 5: Card UI Click Handling

**What:** CardUI extends Panel. Mouse clicks are caught in `_gui_input()`. Signals the parent CombatScene.
**When to use:** The single interaction model — click plays card (D-01).

```gdscript
# scenes/combat/card_ui.gd
# Source: Godot docs class_control.md _gui_input pattern
class_name CardUI
extends Panel

signal card_clicked(card_data: CardData)

var card_data: CardData

func setup(data: CardData) -> void:
    card_data = data
    $NameLabel.text = data.card_name
    $CostLabel.text = str(data.cost)
    $DescLabel.text = data.description

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton \
            and event.button_index == MOUSE_BUTTON_LEFT \
            and event.pressed:
        card_clicked.emit(card_data)

func flash_unplayable() -> void:
    # D-02: flash Warning color for 0.3s
    var tween := create_tween().bind_node(self)
    tween.tween_property(self, "modulate", Color("#FFC107"), 0.15)
    tween.tween_property(self, "modulate", Color.WHITE, 0.15)
```

[VERIFIED: `_gui_input` pattern from Godot docs class_control.md; Tween.bind_node() from Godot docs class_tween.md]

### Pattern 6: Stub Enemy EnemyData Resource

**What:** `EnemyData` extends Resource with hp, intent_cycle (Array[Dictionary]). Phase 3 extends this with more types.
**Consistent with:** CONTEXT.md §Specifics — "Stub-враг — отдельный Resource".

```gdscript
# scripts/resources/enemy_data.gd
class_name EnemyData
extends Resource

@export var enemy_name: String = ""
@export var max_hp: int = 40
@export var intent_cycle: Array[Dictionary] = []
# Intent dict format: {"type": "attack"|"block", "value": int}
# D-07: cycle = [{"type":"attack","value":6}, {"type":"block","value":5}]
```

[VERIFIED: Resource pattern from CLAUDE.md §Scene Architecture; intent_cycle from CONTEXT.md D-07]

### Anti-Patterns to Avoid

- **Card as Scene:** Do not create a scene for CardData. CardUI is the scene; CardData is the Resource it receives. (CLAUDE.md: Do Not Model Cards as Scenes)
- **Shared Resource in hand:** Never append `CardRegistry.get_card(id)` directly to hand — always call `.deep_duplicate()` first. Mutation during combat will corrupt the base definition.
- **await on Events signals in CombatScene:** CombatScene may be freed when combat ends. `await Events.some_signal` held in a freed node causes a crash. Use callback-based or flag-based transitions instead.
- **State-checking inside _process():** Don't poll `if state == X: do_thing()` in `_process()`. Use `_set_state()` + match dispatch to trigger behavior exactly once per transition.
- **Storing entity objects in save files:** Entity objects (player_entity, enemy_entity) are ephemeral combat state — never serialize them directly. RunData.hp updates at combat end, not during.
- **Unseeded RNG for discard shuffle:** Use `RunData.dungeon_seed`-derived rng or explicitly seed with `randomize()` at scene start. Per CLAUDE.md: "Do Not Use Godot's Built-In Random Without Seeding".

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Tween animations for card movement and flash | Custom timer-based animation | `create_tween().bind_node(self)` | Godot Tween handles cleanup automatically when node is freed; `bind_node()` prevents orphaned tweens |
| Scene transitions after combat | Direct `change_scene_to_file()` in CombatScene | `GameState.transition_to(Phase.COMBAT, path)` | Established pattern from Phase 1; all transitions through GameState |
| Signal bus | Custom signals on CombatScene | `Events` autoload signals | Already declared: `card_played`, `combat_ended`, `deck_reshuffled`, `player_died` |
| Card data lookup | Inline dictionary | `CardRegistry.get_card(id)` | Forward-compatible with Phase 6 save/load; nulls are handled by caller |
| GDScript unit testing | Custom test runner | GUT v9.x (already installed) | Already configured; `test_*.gd` files in `test/unit/` |

**Key insight:** The entire combat loop is pure data manipulation (arrays, dictionaries, integers). Almost every operation has a trivial test without a scene tree. Write tests first for the deck cycling math, damage calculation, and status modifier chain.

---

## Common Pitfalls

### Pitfall 1: Shared Resource Mutation
**What goes wrong:** Drawing a card from the registry directly (`hand.append(CardRegistry.get_card("strike"))`) and then modifying its effects during combat mutates the base card definition. All future draws of "strike" have the modified values. Permanent and silent.
**Why it happens:** Godot Resource objects are shared references by default.
**How to avoid:** Always call `.deep_duplicate()` after `get_card()` — every draw, every time. GUT test `test_deep_duplicate_effects_are_independent` already catches this regression.
**Warning signs:** Card stats change between fights; duplicate card names have different values.

### Pitfall 2: `await` on Freed Node
**What goes wrong:** `await Events.combat_ended` inside CombatScene. If the scene is freed before the signal fires (e.g., restart button pressed), Godot throws `Resumed after await, but class instance was freed`. Can also happen with `await get_tree().create_timer(X).timeout` if the node is freed mid-wait.
**Why it happens:** Godot's `await` holds a continuation reference. Freed nodes don't cancel awaited signals.
**How to avoid:** For inter-state delays, use `get_tree().create_timer(X).timeout` with `bind_node(self)`, OR use `_set_state()` called from a `Callable` scheduled via `call_deferred()`. Never `await Events.*` inside CombatScene.
**Warning signs:** Editor prints "Resumed after await, but the class instance was freed." during combat restart.

### Pitfall 3: Energy / State Gate Missing
**What goes wrong:** Player clicks End Turn during CARD_RESOLVE (animation phase). The FSM receives a second End Turn, skipping ENEMY_TURN entirely or double-transitioning.
**Why it happens:** Button is still physically visible and not disabled.
**How to avoid:** `end_turn_button.disabled = true` at the top of every state except PLAYER_TURN. Re-enable in `_start_player_turn()`.
**Warning signs:** Enemy turn skipped; FSM ends up in unexpected state; hand empty after first play.

### Pitfall 4: Discard Pile Not Cleared Before Reshuffle
**What goes wrong:** `draw_pile.assign(discard_pile)` copies but `discard_pile.clear()` is omitted. Both piles now contain the same IDs. Next reshuffle doubles all cards.
**Why it happens:** Forgetting `discard_pile.clear()` after copy.
**How to avoid:** Atomically: `draw_pile.assign(discard_pile)` then immediately `discard_pile.clear()` then `draw_pile.shuffle()`.
**Warning signs:** Deck count grows each cycle; player has 18 cards after 2 reshuffles.

### Pitfall 5: Block Effect Applied to Wrong Entity
**What goes wrong:** Defend card applies Block to `context.target` (the enemy) instead of `context.caster` (the player). Player takes full damage anyway.
**Why it happens:** BlockEffect mirrors DamageEffect's `context.target` usage, but Block is a defensive effect on the caster.
**How to avoid:** BlockEffect uses `context.caster`. DamageEffect uses `context.target`. Document this asymmetry in the class docstring.
**Warning signs:** Defend card has no visible effect on player Block counter; enemy Block increases when player plays Defend.

### Pitfall 6: STATUS_PHASE Counter Expiry Logic
**What goes wrong:** Weakness and Vulnerability counters never decrement (permanent debuffs). Or they all decrement including Block (Block should reset at turn start, not STATUS_PHASE).
**Why it happens:** D-11 is non-obvious: Block resets at start-of-turn; Strength/Weakness/Vulnerability decrement in STATUS_PHASE.
**How to avoid:** `_start_player_turn()` resets `player_entity.status_effects["block"] = 0`. `_run_status_phase()` decrements strength/weakness/vulnerability by 1 (minimum 0) — for BOTH entities.
**Warning signs:** Weakness debuff lasts more than 1 turn; Block persists across player turns.

---

## Code Examples

Verified patterns from official and reference sources:

### Tween Card Play Animation (bind_node safety)
```gdscript
# Source: Godot docs class_tween.md — bind_node prevents orphaned tween on node free
func _animate_card_play(card_ui: CardUI) -> void:
    var tween := create_tween().bind_node(card_ui)
    var center := get_viewport_rect().size / 2.0
    tween.tween_property(card_ui, "global_position", center, 0.15)
    tween.tween_callback(card_ui.queue_free)
```

### Random Shuffle with Seeded RNG
```gdscript
# Source: CLAUDE.md §Do Not Use Godot's Built-In Random Without Seeding
func _start_combat(enemy_data: EnemyData) -> void:
    # Seed combat RNG from run seed so replays are reproducible
    var rng := RandomNumberGenerator.new()
    rng.seed = RunData.dungeon_seed
    # Build draw pile from RunData.deck
    draw_pile.assign(RunData.deck)
    draw_pile.shuffle()   # note: Array.shuffle() uses global RNG — use rng.shuffle() workaround
    # Workaround for typed Array shuffle with seeded RNG:
    for i in range(draw_pile.size() - 1, 0, -1):
        var j := rng.randi_range(0, i)
        var tmp := draw_pile[i]
        draw_pile[i] = draw_pile[j]
        draw_pile[j] = tmp
```

### Enemy Intent Cycle (alternating pattern from D-07)
```gdscript
# EnemyData .tres resource content (conceptual)
# intent_cycle = [
#   {"type": "attack", "value": 6},   # turn 1, 3, 5 ...
#   {"type": "block",  "value": 5}    # turn 2, 4, 6 ...
# ]

func _get_current_intent(enemy: Dictionary) -> Dictionary:
    var cycle: Array = enemy_data.intent_cycle
    return cycle[enemy.intent_index % cycle.size()]

func _advance_enemy_intent(enemy: Dictionary) -> void:
    enemy.intent_index += 1
```

### GUT Test Pattern for Damage Calculation
```gdscript
# Source: GUT v9.x pattern; matches test_damage_effect.gd structure from Phase 1
extends GutTest

func test_vulnerability_increases_damage_by_50_percent_ceil() -> void:
    var defender := {"hp": 40, "max_hp": 40,
        "status_effects": {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 1}}
    var attacker := {"status_effects": {"weakness": 0, "strength": 0}}
    var result: int = CombatScene._calculate_damage(6, attacker, defender)
    assert_eq(result, 9, "6 * 1.5 = 9.0, ceiled = 9")

func test_weakness_reduces_damage_by_25_percent_floor() -> void:
    var attacker := {"status_effects": {"weakness": 1, "strength": 0}}
    var defender := {"status_effects": {"vulnerability": 0}}
    var result: int = CombatScene._calculate_damage(6, attacker, defender)
    assert_eq(result, 4, "6 * 0.75 = 4.5, floored = 4")
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| TileMap node | TileMapLayer | Godot 4.3 | N/A for Phase 2 (dungeon is Phase 3) |
| Godot 3 `yield` | `await` | Godot 4.0 | Use `await` carefully — see Pitfall 2 |
| `duplicate()` (shallow) | `duplicate(true)` via `deep_duplicate()` | Phase 1 decision | Critical for cards in hand |
| Enum match in CardEffect | Subclassed Resources | Phase 1 decision (D-05) | New effects = new files, no editing base |

**Deprecated/outdated:**
- `TileMap`: replaced by `TileMapLayer` in Godot 4.3 — not used in Phase 2 but enforce on any test tilemap cleanup.
- `yield`: Godot 3 only. All async patterns in this project use `await`.

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `Array.shuffle()` uses global (unseeded) RNG in Godot 4.4 | Code Examples | Minor: deck order non-reproducible across runs; workaround provided |
| A2 | `BlockEffect` should apply to `context.caster` (self-defense) for Defend card | Pattern 4, Pitfall 5 | High: Block never works; player takes full damage |
| A3 | STATUS_PHASE decrements all non-Block status counters by 1 per cycle (Slay the Spire convention) | Pattern 3 | Medium: statuses either permanent or expire too fast |

**A2 and A3 are design decisions confirmed by CONTEXT.md D-10 and D-11 respectively — treated as locked.**
A1 is a Godot API detail; the seeded Fisher-Yates workaround in Code Examples eliminates the risk.

---

## Open Questions (RESOLVED)

1. **CombatScene static method access for GUT tests**
   - What we know: `_calculate_damage()` is a pure function; ideal for unit testing
   - What's unclear: GUT testing static methods on a scene script requires either extracting to a standalone .gd or using GUT's `partial_double()` — the exact approach depends on whether `CombatScene` extends Control (needs scene tree) or can be instantiated headlessly
   - Recommendation: Extract `_calculate_damage()` and deck cycle math to a standalone `CombatLogic.gd` helper script that does not extend Node — makes unit testing trivial without scene tree
   - RESOLVED: CombatLogic.gd created as RefCounted (not Node); Plans 02-02 and 02-03 implement and test it headlessly.

2. **Entity representation: Dictionary vs. inner class vs. Node**
   - What we know: guladam uses Nodes for entities (player.gd extends Node2D); CONTEXT.md says entity stats can be a Dictionary on CombatScene
   - What's unclear: Whether player/enemy should be standalone scripts (cleaner API, type safety) or Dictionary literals (minimal setup, no extra files)
   - Recommendation: Use a lightweight `CombatEntity` inner class inside `CombatScene.gd` — gets type checking, avoids extra files, stays out of scene tree
   - RESOLVED: CombatEntity implemented as inner class in combat_scene.gd (Plan 05, Task 1).

3. **ENEMY_INTENT state timing**
   - What we know: UI-SPEC says intent display appears at ENEMY_INTENT state; enemy executes in ENEMY_TURN
   - What's unclear: How long ENEMY_INTENT stays visible (should player be able to "read" it)
   - Recommendation: 0.8s delay via `get_tree().create_timer(0.8).timeout` with bind_node safety, then auto-transition to ENEMY_TURN. No user input required.
   - RESOLVED: 0.8s timer with CONNECT_ONE_SHOT used in _show_enemy_intent() (Plan 05, Task 1); no await.

---

## Environment Availability

Step 2.6: Godot 4 project — no external CLI tools or services required. GUT addon is already installed (`addons/gut/`). No database, no docker, no package manager install needed for Phase 2.

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Godot 4.4 editor | All development | Assumed present | 4.4 | — |
| GUT v9.x addon | Unit tests | Already installed (Phase 1) | v9.x | — |
| GDScript (built-in) | All code | Always available | 4.4 | — |

---

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | GUT v9.x (Godot Unit Test) |
| Config file | `.gutconfig.json` (created in Phase 1) |
| Quick run command | `gut -gtest=test/unit/test_combat_logic.gd` |
| Full suite command | `gut -gdir=test/unit/` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| COMB-01 | FSM transitions through all 6 named states | unit | `gut -gtest=test/unit/test_combat_fsm.gd` | ❌ Wave 0 |
| COMB-02 | Energy refills to 3 at turn start; decrements on card play; rejects if insufficient | unit | `gut -gtest=test/unit/test_combat_logic.gd` | ❌ Wave 0 |
| COMB-03 | Draw 5; discard cycle; reshuffle discard when draw empty | unit | `gut -gtest=test/unit/test_combat_logic.gd` | ❌ Wave 0 |
| COMB-04 | Click plays card; card removed from hand | manual (UI interaction) | manual smoke test | — |
| COMB-05 | Block absorbs damage; resets at player turn start | unit | `gut -gtest=test/unit/test_combat_logic.gd` | ❌ Wave 0 |
| COMB-06 | Enemy displays correct intent icon + value | manual (visual) | manual smoke test | — |
| COMB-07 | Strength +N damage; Weakness ×0.75 floor; Vulnerability ×1.5 ceil; Block absorb | unit | `gut -gtest=test/unit/test_combat_logic.gd` | ❌ Wave 0 |
| CARD-02 | strike.tres and defend.tres load with correct name/cost/description fields | unit | `gut -gtest=test/unit/test_card_resources.gd` | ❌ Wave 0 |
| UI-02 | Combat screen shows all required elements | manual (visual) | manual smoke test | — |

### Sampling Rate
- **Per task commit:** `gut -gtest=test/unit/test_combat_logic.gd -glog=1`
- **Per wave merge:** `gut -gdir=test/unit/ -glog=1`
- **Phase gate:** Full suite green + ~5 manual combat fights pass fun-gate (D-12)

### Wave 0 Gaps
- [ ] `test/unit/test_combat_logic.gd` — covers COMB-02, COMB-03, COMB-05, COMB-07 (pure math/data, no scene tree)
- [ ] `test/unit/test_combat_fsm.gd` — covers COMB-01 (FSM state transitions; may require headless CombatScene or extracted CombatLogic helper)
- [ ] `test/unit/test_card_resources.gd` — covers CARD-02 (load strike.tres, defend.tres, verify fields)

**Recommendation:** Extract pure logic (damage calc, deck cycling, status math) into `scripts/combat_logic.gd` (extends RefCounted, no Node inheritance) — this makes test_combat_logic.gd trivially testable without scene tree.

---

## Security Domain

`security_enforcement` not set in `.planning/config.json` (absent = enabled per instructions).

Phase 2 is a local single-player game with no network calls, no user authentication, no external data input, and no save file write in this phase (save is Phase 6). The only ASVS categories that apply:

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | Not applicable — offline game |
| V3 Session Management | No | Not applicable |
| V4 Access Control | No | Not applicable |
| V5 Input Validation | Minimal | Null-checks in CardEffect.apply(); validate card IDs from registry |
| V6 Cryptography | No | No secrets in Phase 2 |

**Applicable control:** Maintain null-guards in all `CardEffect.apply()` implementations (established pattern from Phase 1 DamageEffect). Validate that `CardRegistry.get_card(id)` returns non-null before drawing.

---

## Project Constraints (from CLAUDE.md)

Directives the planner must verify compliance with:

1. **GDScript only** — no C#, no GDNative. All Phase 2 files are `.gd`.
2. **Resources hold data, Scenes hold presentation** — CardData and EnemyData are Resources; CardUI is a Scene.
3. **Do Not Model Cards as Scenes** — card `.tres` files only; CardUI is the single reusable scene for display.
4. **TileMapLayer (not TileMap)** — not directly relevant to Phase 2, but test_tilemap.tscn must not introduce TileMap.
5. **Do Not Store Resource Objects in Save Files** — entities are ephemeral; only RunData.hp is updated at end of combat.
6. **Do Not Use `await` on Long-Lived Signals in Freed Nodes** — all combat timing via `create_tween().bind_node()` or `call_deferred()`.
7. **Do Not Over-Engineer Enemy AI** — stub enemy uses `choose_intent()` with alternating index; no behavior tree.
8. **Do Not Use Godot's Built-In Random Without Seeding** — deck shuffle uses seeded Fisher-Yates (Code Examples).
9. **Three Autoloads (actually Six)** — Phase 2 does NOT add new autoloads. Uses existing: Events, GameState, RunData, CardRegistry.
10. **GUT v9.x for testing** — already installed; use it for all unit-testable logic.
11. **Scope v1: 1 class, 20-30 cards** — Phase 2 creates only 2 card `.tres` files (Strike, Defend). Do not expand.

---

## Sources

### Primary (HIGH confidence)
- Phase 1 CONTEXT.md — established interface contracts (CardEffect, Events signals, 6 autoloads)
- CLAUDE.md — architecture rules, forbidden patterns, addon guidance
- Phase 2 CONTEXT.md — locked decisions D-01 through D-13
- Phase 2 UI-SPEC.md (approved) — all UI layout, color, and interaction contracts
- Godot docs class_control.md — `_gui_input()` pattern [VERIFIED: Context7 /godotengine/godot-docs]
- Godot docs class_tween.md — `create_tween().bind_node()` pattern [VERIFIED: Context7 /godotengine/godot-docs]
- Godot docs class_scenetree.md — `create_tween()` [VERIFIED: Context7 /godotengine/godot-docs]
- Existing source code: Events.gd, RunData.gd, CardRegistry.gd, CardData, CardEffect, DamageEffect, test files [VERIFIED: codebase grep]

### Secondary (MEDIUM confidence)
- guladam/deck_builder_tutorial — reference Godot 4 deckbuilder; structure verified via GitHub [VERIFIED: GitHub]
- slashskill.com deckbuilder tutorial — FSM pattern, energy pattern, `pop_back()` draw cycle [CITED: slashskill.com/how-to-build-a-card-game-in-godot-4-deckbuilder-systems-from-scratch/]
- Godot forum turn-based battle discussion — state machine approach confirmed [CITED: forum.godotengine.org/t/turn-based-battle-system-how-to-handle-turn-states/113193]

### Tertiary (LOW confidence)
- None — all critical claims are verified or cited.

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all tools are Phase 1 carry-overs or Godot built-ins
- Architecture: HIGH — FSM pattern matches CLAUDE.md template and guladam reference exactly
- Pitfalls: HIGH — shared Resource and await-freed-node are documented Godot 4 issues with known fixes
- UI patterns: HIGH — UI-SPEC.md is approved; Godot Control API verified

**Research date:** 2026-05-17
**Valid until:** 2026-07-17 (Godot 4.4 stable; patterns do not change within a stable release)
