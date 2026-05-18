---
phase: 03-enemy-system-and-dungeon
reviewed: 2026-05-18T00:00:00Z
depth: standard
files_reviewed: 16
files_reviewed_list:
  - scripts/autoloads/GameState.gd
  - scripts/resources/enemy_data.gd
  - scenes/combat/combat_scene.gd
  - scripts/dungeon/bsp_generator.gd
  - scenes/dungeon/dungeon_scene.gd
  - test/unit/test_bsp_generator.gd
  - test/unit/test_combat_new_intents.gd
  - test/unit/test_gamestate_enemy_data.gd
  - test/unit/test_enemy_data_phases.gd
  - test/unit/test_dungeon_scene_integration.gd
  - data/enemies/goblin.tres
  - data/enemies/orc_warrior.tres
  - data/enemies/witch.tres
  - data/enemies/shield_guard.tres
  - data/enemies/cursed_archer.tres
  - data/enemies/dungeon_boss.tres
findings:
  critical: 5
  warning: 6
  info: 3
  total: 14
status: issues_found
---

# Phase 03: Code Review Report

**Reviewed:** 2026-05-18
**Depth:** standard
**Files Reviewed:** 16
**Status:** issues_found

## Summary

Phase 3 implements the enemy intent system, BSP dungeon generation, and the DungeonScene
exploration controller. The .tres data files are well-formed and the combat FSM logic is
generally sound. However, the DungeonScene ↔ CombatScene handoff contains a fundamental
architectural flaw that breaks the exploration loop: cleared-room state is never persisted
because DungeonScene is freed before `combat_ended` fires, making `_on_combat_ended`
unreachable. Five critical blockers are identified, all in the scene transition layer. The
BSP generator and enemy data files are free of defects.

---

## Critical Issues

### CR-01: DungeonScene is freed before `combat_ended` fires — `_on_combat_ended` is a dead path

**File:** `scenes/dungeon/dungeon_scene.gd:92` and `scenes/combat/combat_scene.gd:540`

**Issue:** When the player enters a combat room, `_handle_room_entry` calls
`GameState.transition_to(COMBAT, "res://scenes/combat/combat_scene.tscn")` (line 331), which
calls `get_tree().change_scene_to_file(...)`. This **frees the current DungeonScene** and loads
CombatScene. Later, when combat ends, CombatScene emits `Events.combat_ended.emit(victory)` at
line 540 of `combat_scene.gd`. At this point the DungeonScene instance that connected to that
signal in its `_ready()` is **already freed**. The `is_instance_valid(self)` guard at line 346
of `dungeon_scene.gd` evaluates to `false` and the function returns immediately. As a result:

- Rooms are never marked `cleared = true`.
- Victory on floor 3 boss is never detected.
- `_can_move` is never reset.

Then 1.5 s later `_on_restart_timer_timeout` calls
`GameState.transition_to(DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")`, which creates a
brand-new DungeonScene — regenerating the dungeon from scratch and discarding all session state.
The entire exploration loop is broken: every combat return rebuilds the dungeon and presents all
rooms as uncleared.

**Fix:** There are two acceptable approaches.

Option A — Keep DungeonScene alive (single-scene overlay model). Do not call
`change_scene_to_file` for combat transitions. Instead load CombatScene as a child overlay of
DungeonScene (or use a CanvasLayer for UI overlay). DungeonScene stays in tree; `_on_combat_ended`
fires correctly. This matches the comment at line 344 that says "DungeonScene was NOT freed".

Option B — Persist cleared-room state in RunData. Move room cleared state into
`RunData.cleared_rooms: Array[int]` (a set of cleared room IDs). DungeonScene reloads from this
persistent store on each entry. `_on_restart_timer_timeout` is the correct place to set cleared
state before transitioning if Option B is chosen.

The current code has a comment that says "DungeonScene was NOT freed — it is still in tree"
(line 344) but this is factually wrong given how `GameState.transition_to` is implemented.
Either the transition strategy must change (Option A) or the comment and design are both wrong
(Option B).

---

### CR-02: `_check_phase_transition()` fires after `_check_combat_end()` sets COMBAT_END, leaving `_phase_transitioning = true` as dangling state

**File:** `scenes/combat/combat_scene.gd:276-278`

**Issue:**
```gdscript
_check_combat_end()        # may set state = COMBAT_END
_check_phase_transition()  # runs unconditionally even when state == COMBAT_END
```
When a card kills the boss (hp drops from above `hp_threshold` to 0 in one hit), both checks
run. `_check_combat_end()` sets `state = COMBAT_END`. Then `_check_phase_transition()` reads
`float(0) / float(120) = 0.0 <= 0.5` and sets `_phase_transitioning = true` and advances
`_current_phase_index`. This state is never consumed because `_get_current_intent()` is never
called again — but `_phase_transitioning = true` with a wrong `_current_phase_index` is
persisted until the scene is freed. If the scene is somehow not freed immediately (e.g. Option
A fix from CR-01 is applied), this dangling state could corrupt the next combat session if the
same CombatScene instance is reused.

More concretely: a boss with `hp_threshold = 0.5` and `max_hp = 120` that takes 61+ damage in
a single card chain will trigger combat end AND phase transition simultaneously. The phase
transition's `_enemy_intent_index = 0` reset at line 605 is harmless here but the code
executes dead work after COMBAT_END.

**Fix:** Guard `_check_phase_transition()` to skip when combat is already ended:
```gdscript
_check_combat_end()
if state != State.COMBAT_END:
    _check_phase_transition()
if state != State.COMBAT_END:
    _set_state(State.PLAYER_TURN, true)
```

---

### CR-03: Infinite-loop tween created on every telegraph turn with no cleanup path

**File:** `scenes/combat/combat_scene.gd:397-400`

**Issue:** When the enemy's intent is `"telegraph"`, `_show_enemy_intent()` creates a Tween with
`set_loops(999)` (line 400). Although `bind_node(self)` is used, the tween is never stored in a
variable and is never explicitly killed. The only cleanup is through `_execute_enemy_turn()`
freeing the TelegraphBanner node (line 429) — but `bind_node(self)` binds to CombatScene, not
the banner. The tween pulses `intent_icon.modulate:a` — if the `intent_icon` node is still
alive (it is, for the full combat duration), the tween keeps running through 999 loops
(approximately 999 × 0.4 s ≈ 400 s).

If the boss cycles back to a telegraph intent on a second phase transition (which can happen
if `_current_phase_index` is reset elsewhere), a second tween is spawned on top of the first,
both running simultaneously and fighting each other for `intent_icon.modulate:a`.

**Fix:** Store the tween reference as an instance variable and kill it before creating a new one:
```gdscript
var _telegraph_tween: Tween = null

# in _show_enemy_intent(), "telegraph" branch:
if _telegraph_tween != null and _telegraph_tween.is_valid():
    _telegraph_tween.kill()
_telegraph_tween = create_tween().bind_node(self)
_telegraph_tween.tween_property(intent_icon, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
_telegraph_tween.tween_property(intent_icon, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE)
_telegraph_tween.set_loops(3)   # finite loops; 3 pulses is enough visual feedback
```

---

### CR-04: Fog reveal uses distance-to-room-center; player inside large room may trigger combat without visual reveal

**File:** `scenes/dungeon/dungeon_scene.gd:184-196`

**Issue:** `_update_fog` computes Manhattan distance from the player tile to the **room center**
(line 191) and reveals the room only when `dist <= REVEAL_RADIUS` (5 tiles). Room entry
detection in `_on_player_moved` uses `_room_cell_map`, which covers every tile inside the room
rect. These two systems are independent.

For a room with `size.x = 10, size.y = 10`, the maximum distance from a corner to center is
`5 + 5 = 10` Manhattan tiles. A player entering a 10×10 room at its corner tile has `dist = 10 >
REVEAL_RADIUS (5)` — the room is not revealed, no room icon is shown, yet `_handle_room_entry`
fires immediately (line 313) and triggers combat (for an uncleared combat room). The player
enters combat with no visual indication the room exists.

BSP rooms can be up to `leaf.size - 2*ROOM_PADDING` in width/height. With `MIN_PARTITION_SIZE =
8` and `SPLIT_DEPTH = 4` on a 60×60 map, leaves can be up to ~30 tiles wide. The maximum room
half-width is `(30 - 2*2) / 2 = 13`, making corner-to-center distances well over 5 tiles.

**Fix:** Replace the center-distance heuristic with a direct containment check:
```gdscript
func _update_fog(player_cell: Vector2i) -> void:
    _visited_tiles[player_cell] = true
    fog_layer.erase_cell(player_cell)
    for room in _rooms:
        var rect: Rect2i = room["rect"]
        if rect.has_point(player_cell):
            _reveal_room(room)
        else:
            var room_center: Vector2i = rect.get_center() as Vector2i
            var dist: int = absi(player_cell.x - room_center.x) + absi(player_cell.y - room_center.y)
            if dist <= REVEAL_RADIUS:
                _reveal_room(room)
            elif not _silhouette_shown.get(room["id"], false):
                _show_silhouette(room)
```

---

### CR-05: `_on_combat_ended` sets `_can_move = true` unconditionally before checking for death

**File:** `scenes/dungeon/dungeon_scene.gd:348-352`

**Issue:**
```gdscript
func _on_combat_ended(victory: bool) -> void:
    if not is_instance_valid(self):
        return
    _can_move = true          # line 348 — set BEFORE the defeat check
    if not victory:
        GameState.current_phase = GameState.Phase.DEATH
        return
```
When the player dies (`victory = false`), `_can_move` is set to `true` before the death path
is taken. The dead player can move around the dungeon. The `return` on line 353 prevents any
further processing, but movement is now re-enabled. Phase 6 is planned to handle death properly,
but this is a bug that exists today and allows illegitimate post-death movement.

**Fix:** Only re-enable movement on victory:
```gdscript
func _on_combat_ended(victory: bool) -> void:
    if not is_instance_valid(self):
        return
    if not victory:
        GameState.current_phase = GameState.Phase.DEATH
        return
    _can_move = true
    # ... rest of victory logic
```

---

## Warnings

### WR-01: `TelegraphBanner` node may accumulate if multiple telegraphs fire before `_execute_enemy_turn` cleans up

**File:** `scenes/combat/combat_scene.gd:379-394` and `428-431`

**Issue:** The banner is added as `$EnemyArea.add_child(banner)` with the fixed name
`"TelegraphBanner"`. Cleanup uses `get_node_or_null("TelegraphBanner")` which returns only the
first child with that name. If `_show_enemy_intent()` could be called twice in rapid succession
(e.g. due to an unexpected signal double-fire or state machine edge case), a second banner node
with the same name would be added and never cleaned up. While the FSM makes this unlikely today,
the pattern is fragile: cleanup should use `get_children()` and free all nodes named
`"TelegraphBanner"`, or the banner should be a pre-existing hidden node in the scene tree rather
than dynamically created.

**Fix:** Use `get_children()` to free all matching banners:
```gdscript
for child in $EnemyArea.get_children():
    if child.name == "TelegraphBanner":
        child.queue_free()
```

---

### WR-02: `dungeon_scene.gd` connects `Events.combat_ended` on every `_load_floor()` call with no disconnect

**File:** `scenes/dungeon/dungeon_scene.gd:92`

**Issue:** `Events.combat_ended.connect(_on_combat_ended)` is called once in `_ready()`. Each
staircase transition calls `_load_floor()` directly on the same instance (no scene reload). The
signal connection accumulates: across floors 1→2→3, `_on_combat_ended` would be connected 1
time (since `_ready()` runs only once per scene lifetime). This specific case is fine.

However, there is no corresponding `disconnect()` call anywhere, and no `CONNECT_ONE_SHOT` flag.
If the architectural fix for CR-01 is applied (DungeonScene stays in tree across combat
transitions), the signal connection persists for the lifetime of the DungeonScene instance.
This is acceptable, but the absence of cleanup on `_exit_tree` creates a risk if the design
evolves to allow multiple DungeonScene instances.

**Fix:** Add cleanup in `_exit_tree()`:
```gdscript
func _exit_tree() -> void:
    if Events.combat_ended.is_connected(_on_combat_ended):
        Events.combat_ended.disconnect(_on_combat_ended)
```

---

### WR-03: `_show_victory_overlay` adds a `Control` node to `$HUD` without verifying HUD is a `Control` parent

**File:** `scenes/dungeon/dungeon_scene.gd:372-386`

**Issue:** `_show_victory_overlay()` adds a `ColorRect` using
`set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`. This preset only works correctly
when the parent is also a `Control` (or `CanvasLayer`). `$HUD` is accessed via `$HUD.add_child(overlay)`.
If `$HUD` is a plain `Node2D` (or `CanvasLayer`), the anchors on the overlay will compute
to zero-size or wrong position, making the overlay invisible or mispositioned. The label
inside uses `PRESET_FULL_RECT` against the ColorRect parent — this part is correct — but the
outer overlay itself may not cover the screen.

**Fix:** Verify `$HUD` is a `CanvasLayer` in the scene tree (or a `Control` root), and document
the expected node type with a type assertion:
```gdscript
assert($HUD is CanvasLayer or $HUD is Control,
    "DungeonScene: $HUD must be a CanvasLayer or Control for overlay to work")
```

---

### WR-04: `_check_phase_transition` reads `hp_threshold` from `phases[_current_phase_index]` — last-phase entry (threshold 0.0) prevents any transition guard, but the function also checks `_current_phase_index >= phases.size() - 1` before reading. This means if a boss has only 1 phase, the `hp_threshold = 0.0` final-phase contract is never exercised and there is nothing preventing `phases[0].hp_threshold = 0.0` from causing an immediate transition on the first card play

**File:** `scenes/combat/combat_scene.gd:593-606`

**Issue:** If an author sets `phases[0]["hp_threshold"] = 0.0` (i.e., the boss's only/first phase
has threshold 0.0), the function checks:
1. `phases.is_empty()` → false
2. `_phase_transitioning` → false
3. `_current_phase_index >= phases.size() - 1` → false if `phases.size() == 2` and index is 0
4. `float(enemy_entity.hp) / float(enemy_entity.max_hp) <= 0.0` → only true when hp == 0

So `0.0` threshold works correctly as a sentinel — transition fires only when dead. But if an
author accidentally puts `0.0` in `phases[0]` of a two-phase boss (intending it to be the
first-phase trigger), the boss never transitions until death. There is no validation of the
`.tres` data contract (last phase must have `hp_threshold = 0.0`, intermediate phases must have
`hp_threshold > 0.0`). This is a data integrity gap.

**Fix:** Add a validation call in `_start_combat()` that logs a warning if phase thresholds are
out of order or if intermediate phases have `hp_threshold = 0.0`:
```gdscript
func _validate_enemy_phases() -> void:
    if enemy_data == null or enemy_data.phases.is_empty():
        return
    for i in range(enemy_data.phases.size() - 1):
        var t: float = enemy_data.phases[i].get("hp_threshold", 0.0)
        if t <= 0.0:
            push_warning("EnemyData '%s': phase[%d].hp_threshold is %f — intermediate phases must be > 0.0" % [enemy_data.enemy_name, i, t])
    var last_t: float = enemy_data.phases.back().get("hp_threshold", -1.0)
    if last_t != 0.0:
        push_warning("EnemyData '%s': last phase hp_threshold is %f — must be 0.0" % [enemy_data.enemy_name, last_t])
```

---

### WR-05: `_start_combat` uses `RunData.dungeon_seed` as the RNG seed, but the BSP generator already consumed the RNG with this seed — draw pile shuffles share the same sequence as dungeon layout

**File:** `scenes/combat/combat_scene.gd:163`

**Issue:**
```gdscript
rng.seed = RunData.dungeon_seed if RunData.dungeon_seed != 0 else 1
```
The BSP generator also seeds its RNG as `max(1, RunData.dungeon_seed + floor_num)`. These are
different instances (no shared state), so there is no actual collision. However, the combat RNG
uses the *base* `dungeon_seed` without any floor offset. Two combats on different floors with the
same dungeon seed will produce identical draw pile shuffles. This means the initial hand on
floor 1 combat 1 is identical to the initial hand on floor 2 combat 1, which reduces gameplay
variety and makes the game predictable for players who know the seed.

**Fix:** Mix floor number and a combat-specific counter into the seed:
```gdscript
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + some_combat_counter)
```

---

### WR-06: `_generate_rooms` has a local `id_counter` that resets to 0 on every call — no stable IDs across regeneration

**File:** `scripts/dungeon/bsp_generator.gd:112`

**Issue:** `id_counter` starts at 0 in `_generate_rooms`. Room IDs are always 0, 1, 2, ... N-1
where N is the number of rooms in this specific generation. This is fine for a single dungeon
floor lifetime. However, if a scenario arises where room IDs need to be stable across regeneration
with the same seed (e.g., for save/load mid-floor), IDs will match only if rooms are generated
in exactly the same order. This is currently guaranteed by the deterministic seeded BSP tree
traversal. There is no bug today, but the design is fragile if `get_leaves()` traversal order
ever changes.

**Fix:** Document explicitly that room IDs are per-generation sequential and are not stable
cross-session identifiers. Add a comment to `_generate_rooms()`.

---

## Info

### IN-01: `dungeon_scene.gd` uses `local_to_map(player_token.global_position)` — should use `local_to_map(player_token.position)` for consistency

**File:** `scenes/dungeon/dungeon_scene.gd:290`

**Issue:**
```gdscript
var cell: Vector2i = floor_layer.local_to_map(player_token.global_position)
```
`floor_layer` is a direct child of DungeonScene (`$FloorLayer`). `player_token` is also a direct
child (`$PlayerToken`). If DungeonScene itself is positioned at `(0,0)` in the world, global
position and local position are identical. But if DungeonScene is ever nested under another node
with a non-zero transform, `global_position` would be correct while `position` would be wrong.
Conversely, `local_to_map` expects local coordinates relative to the TileMapLayer. If
`floor_layer` has a non-zero position, `local_to_map(global_position)` may compute incorrect
tile coordinates. The two should use the same coordinate space:
```gdscript
var cell: Vector2i = floor_layer.local_to_map(floor_layer.to_local(player_token.global_position))
```

---

### IN-02: `test_dungeon_scene_integration.gd` test `test_combat_room_entry_sets_pending_enemy` does not clean up `GameState.pending_enemy`

**File:** `test/unit/test_dungeon_scene_integration.gd:68-73`

**Issue:** `test_combat_room_entry_sets_pending_enemy` sets `GameState.pending_enemy` via the
scene but does not reset it after the assertion. If this test runs before
`test_combat_room_enemy_is_valid_enemy_data` and the second test's `pending()` path is taken
(no combat room), `GameState.pending_enemy` is left non-null and may pollute subsequent tests.
The `before_each` fixture resets `GameState.pending_enemy = null` (line 22), which mitigates
this between test files, but ordering within the same test class is not guaranteed by GUT.

**Fix:** The `before_each` fixture already resets `GameState.pending_enemy = null`. No code
change is needed, but a `GameState.pending_enemy = null` call in `after_each` would make the
cleanup explicit and robust to test ordering.

---

### IN-03: `bsp_generator.gd` does not clamp seed 0 at the `generate()` call site — the max(1, seed_value) guard is internal, but tests call `_gen(0)` implicitly via default parameter

**File:** `scripts/dungeon/bsp_generator.gd:59` and `test/unit/test_bsp_generator.gd:12`

**Issue:** The `generate()` function clamps `seed_value` to at least 1 (line 59: `rng.seed =
max(1, seed_value)`). The comment says "SECURITY: never seed with 0". However, `_gen()` in the
test helper has a default of `seed_val: int = 42`, so no test exercises the seed=0 path. The
guard exists but is untested. Additionally, `DungeonScene._load_floor()` computes
`seed_value = RunData.dungeon_seed + floor_num` (line 115) — if `RunData.dungeon_seed = 0` and
`floor_num = 0` (which should not happen in practice since floors start at 1), the seed would
be 0 and the clamp would silently change it to 1. Since `floor_num` is always >= 1 in normal
gameplay, seed=0 cannot occur. The guard is correct but the absence of a test leaves it
un-exercised.

**Fix:** Add a test in `test_bsp_generator.gd` for the seed=0 edge case:
```gdscript
func test_seed_zero_is_handled_without_crash() -> void:
    var result := _gen(0)
    assert_true(result.has("rooms"), "seed=0 must produce a valid result (clamped to 1 internally)")
```

---

_Reviewed: 2026-05-18_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
