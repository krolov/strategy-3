# Phase 5: Card Upgrades and Balance — Pattern Map

**Mapped:** 2026-05-19
**Files analyzed:** 13 (4 modify, 9 new)
**Analogs found:** 13 / 13

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/autoloads/CardRegistry.gd` (MODIFY) | autoload (registry) | read-only lookup + boot-time mutator | self (extend `_ready()`); secondary: `RelicRegistry.gd` (preload pattern) | exact |
| `scripts/autoloads/RunStats.gd` (NEW) | autoload (aggregator) | signal handler + file mutator | `RelicRegistry.gd` (signal-connect autoload shape) + `SaveManager.gd` (file I/O) | role-match (split) |
| `scripts/autoloads/RunData.gd` (MODIFY) | autoload (state container) | mutator (one extra line in `reset_for_new_run`) | self | exact |
| `scripts/autoloads/GameState.gd` (MODIFY) | autoload (scene-phase tracker) | mutator (enum addition) | self (`Phase.SHOP` / `Phase.REWARD` additions in Phase 4) | exact |
| `scripts/autoloads/Events.gd` (MODIFY) | autoload (signal bus) | declaration only | self (signal already declared, just needs emitter) | exact |
| `scenes/rest/rest_scene.tscn` (NEW) | scene (.tscn) | scene transition target | `scenes/shop/shop_scene.tscn` | exact |
| `scripts/scenes/rest_scene.gd` (NEW — placed at `scenes/rest/rest_scene.gd` per Phase 4 convention) | scene controller | mutator (RunData.deck) + scene transition | `scenes/shop/shop_scene.gd` (esp. `_show_deck_list_for_removal` + `_on_leave_pressed`) | exact |
| `scenes/dungeon/dungeon_scene.gd` (MODIFY) | scene controller | routing | self (`shop` case in `_handle_room_entry`, lines 413-416) | exact |
| `data/cards/strike.upgrade.tres` + 7 more (NEW) | resource (overlay data) | read-only at boot | `data/cards/strike.tres`, `data/cards/iron_wave.tres` | exact |
| `project.godot` (MODIFY) | config | declaration | self (existing `[autoload]` block, RelicRegistry line) | exact |
| `test/unit/test_card_registry_overlay.gd` (NEW) | test (GUT) | read-only assertions | `test/unit/test_relic_registry.gd` + `test/unit/test_card_data.gd` | role-match |
| `test/unit/test_run_stats.gd` (NEW) | test (GUT) | signal-emit + JSON assertions | `test/unit/test_relic_registry.gd` (signal emit pattern) + `test/unit/test_economy.gd` (RunData mutation pattern) | role-match |
| `test/unit/test_rest_scene_deck_mutation.gd` (NEW) | test (GUT) | RunData.deck mutation assertions | `test/unit/test_economy.gd` (`test_card_removal_deducts_50_credits_and_shrinks_deck`, line 36-45) | exact |

---

## Pattern Assignments

### `scripts/autoloads/CardRegistry.gd` (MODIFY — autoload registry)

**Analog:** `scripts/autoloads/CardRegistry.gd` (extend self) + `scripts/autoloads/RelicRegistry.gd` (preload + `_register` pattern).

**Existing `_ready()` pattern** (`scripts/autoloads/CardRegistry.gd:8-26`):
```gdscript
func _ready() -> void:
	## Preload and register all cards at boot.
	var strike: CardData = load("res://data/cards/strike.tres")
	register_card(strike)
	var defend: CardData = load("res://data/cards/defend.tres")
	register_card(defend)
	## ... (6 more)
```

**Existing registration helper** (`scripts/autoloads/CardRegistry.gd:28-32`):
```gdscript
func register_card(card: CardData) -> void:
	if card == null:
		push_error("CardRegistry.register_card(): received null CardData — check that the .tres path is correct")
		return
	_cards[card.id] = card
```

**RelicRegistry parallel** (`scripts/autoloads/RelicRegistry.gd:24-42`) shows the same shape — explicit `load(...)` per resource, `_register(...)` guard, dictionary keyed by id.

**Key pattern to replicate:** After registering all 8 bases, iterate the same id list again. For each, call `ResourceLoader.exists("res://data/cards/%s.upgrade.tres" % base_id)`. If present, `load()` the overlay, build `_plus` variant via new helper `_build_upgraded_variant(base, overlay)` (sentinel-merge from RESEARCH.md §Pattern 1), set `result.id = "<base_id>_plus"`, call existing `register_card(result)`. The existing `get_card("strike_plus")` / `get_all_ids()` then work unchanged for all downstream callers (ShopScene, RewardScene, RestScene, RelicRegistry, GUT).

**Differences from analog:**
- Add new private helper `_build_upgraded_variant(base: CardData, overlay: CardData) -> CardData` returning `base.deep_duplicate()` mutated by sentinel checks on `card_name`/`cost`/`description`/`effects`/`art` (RESEARCH.md lines 253-278 provides the full body verbatim).
- The base id list (`["strike", "defend", ...]`) should be hoisted into a `const` array so both registration loops iterate the same source of truth.

---

### `scripts/autoloads/RunStats.gd` (NEW — 8th autoload, aggregator)

**Analog:** `scripts/autoloads/RelicRegistry.gd` (autoload-with-signals shape) + `scripts/autoloads/SaveManager.gd` (file I/O pattern).

**Signal-connect-in-`_ready` pattern** (`scripts/autoloads/RelicRegistry.gd:36, 97-103`):
```gdscript
func _ready() -> void:
	## ... (registration)
	_connect_signal_driven_relics()

func _connect_signal_driven_relics() -> void:
	var lucky_coin_cb := func(room_id: int, _room_type: String) -> void:
		if RunData.relics.has("lucky_coin"):
			RunData.credits += 5
	Events.room_entered.connect(lucky_coin_cb)
	_relic_connections.append(lucky_coin_cb)
```

**FileAccess write pattern** (`scripts/autoloads/SaveManager.gd:9-25`):
```gdscript
func save_run(run_data: RunData) -> void:
	var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open run save for writing: " + str(FileAccess.get_open_error()))
		return
	file.store_var({
		"hp": run_data.hp,
		## ...
	})
```

**FileAccess read pattern** (`scripts/autoloads/SaveManager.gd:27-34`):
```gdscript
func load_run() -> Dictionary:
	if not FileAccess.file_exists(RUN_SAVE_PATH):
		return {}
	var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: could not open run save for reading")
		return {}
	return file.get_var()
```

**Key pattern to replicate:** Plain `Node` autoload (no `class_name`). In `_ready()`: connect lambda to `Events.card_played(card_data)` that bumps `_per_run[card_data.id]`; connect `Events.player_died` and `Events.run_ended` to a `_on_run_end()` handler that calls `flush_to_disk()`. Public methods: `reset_run_counters()` (cleared by `RunData.reset_for_new_run`), `flush_to_disk()` (merge `_per_run` into existing `user://card_stats.json` totals, bump `runs_recorded`, write back via `FileAccess` + `JSON.stringify`).

**Differences from analog:**
- Use `JSON.stringify(data, "  ", true)` + `file.store_string(...)` for write, and `JSON.parse_string(file.get_as_text())` for read — NOT `file.store_var()` (that's binary, used by SaveManager for save-state; telemetry JSON must stay human-readable per D-B-03).
- Path constant: `const CARD_STATS_PATH = "user://card_stats.json"`.
- No `class_name` — autoload only (matches RelicRegistry, CardRegistry).
- Internal state: `var _per_run: Dictionary = {}` (id -> int). Reset via public method, not in `_ready()` directly.

---

### `scripts/autoloads/RunData.gd` (MODIFY — state container)

**Analog:** self.

**Existing `reset_for_new_run` body** (`scripts/autoloads/RunData.gd:24-35`):
```gdscript
func reset_for_new_run(starting_hp: int = 80) -> void:
	hp = starting_hp
	max_hp = starting_hp
	credits = 0
	floor = 1
	deck = ["strike", "strike", "strike", "defend", "defend", "defend"]
	relics = []
	dungeon_seed = randi()
	status_effects = {}
	cleared_rooms = []
	dungeon_result = {}
	return_room_id = -1
```

**Key pattern to replicate:** Add one line at the end: `RunStats.reset_run_counters()`. Direct call (RunStats is an autoload, accessible by name). This mirrors the existing direct-autoload-call convention (e.g., `ShopScene` calls `RunData.credits -= price` directly with no signal indirection).

**Differences from analog:** Single new line; no other changes. The existing function signature, default arg, and ordering stay identical.

---

### `scripts/autoloads/GameState.gd` (MODIFY — phase tracker)

**Analog:** self (the existing `Phase` enum already grew to include `SHOP` and `REWARD` in Phase 4 — same pattern).

**Existing enum** (`scripts/autoloads/GameState.gd:5`):
```gdscript
enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }
```

**Existing `transition_to`** (`scripts/autoloads/GameState.gd:33-36`):
```gdscript
func transition_to(phase: Phase, scene_path: String = "") -> void:
	current_phase = phase
	if scene_path != "":
		get_tree().change_scene_to_file(scene_path)
```

**Key pattern to replicate:** Append `REST` to the enum. Recommended position: between `REWARD` and `DEATH`, i.e. `enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, REST, DEATH, VICTORY }`. `transition_to()` itself unchanged — it already accepts any `Phase` value and any `scene_path`.

**Differences from analog:** Single enum-member addition. No new method, no new state.

---

### `scripts/autoloads/Events.gd` (MODIFY — signal bus; emission, not declaration)

**Analog:** self — `signal run_ended(result: Dictionary)` already exists at `scripts/autoloads/Events.gd:9` but has zero emitters.

**Existing emission of `player_died`** (`scenes/combat/combat_scene.gd:596`):
```gdscript
Events.player_died.emit()
```

**Existing victory path that should emit `run_ended`** (`scenes/dungeon/dungeon_scene.gd:460-478`, `_show_victory_overlay`).

**Key pattern to replicate:** In `DungeonScene._show_victory_overlay()` (or just before it in `_on_combat_ended` when the boss-on-floor-3 condition is detected at line 452), call `Events.run_ended.emit({"victory": true, "floor": RunData.floor})`. This unblocks RunStats's run-end listener for victory runs (`player_died` already covers the death path).

**Differences from analog:** No code in `Events.gd` itself changes — the signal already exists. The emit call lives in `DungeonScene`, but it's grouped here because RunStats depends on the signal being live.

---

### `scenes/rest/rest_scene.tscn` (NEW — scene asset)

**Analog:** `scenes/shop/shop_scene.tscn`.

**Layout template** (`scenes/shop/shop_scene.tscn:5-43, 110-135`):
```
[node name="ShopScene" type="Control"]
script = ExtResource("1_shopscene")
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0

[node name="Background" type="ColorRect" parent="."]
color = Color(0.102, 0.102, 0.18, 1)

[node name="TitleLabel" type="Label" parent="."]
text = "The Shop"
horizontal_alignment = 1
theme_override_font_sizes/font_size = 24

[node name="ErrorLabel" type="Label" parent="."]
... (red, hidden by default)

[node name="LeaveButton" type="Button" parent="."]
text = "Leave Shop"
```

**Key pattern to replicate:** Copy the structure verbatim. Keep: root Control (anchors_preset=15), Background ColorRect, TitleLabel ("Choose a card to upgrade"), ErrorLabel (red, hidden), LeaveButton ("Leave"). DROP: CreditsLabel, CardsSection, RelicsSection, RemovalSection (rest is free; no shop inventory). ADD: a single VBoxContainer named e.g. `DeckList` between TitleLabel and LeaveButton that the script populates at runtime with one Button per upgradeable deck card.

**Differences from analog:** Strip out the three section panels (cards / relics / removal) — RestScene shows a single dynamically-populated VBox of deck buttons. No CreditsLabel.

---

### `scenes/rest/rest_scene.gd` (NEW — scene controller)

**Analog:** `scenes/shop/shop_scene.gd` (esp. `_show_deck_list_for_removal` lines 178-207, `_on_removal_card_selected` lines 209-217, `_on_leave_pressed` line 242-243).

**Deck-list build pattern** (`scenes/shop/shop_scene.gd:178-207`):
```gdscript
func _show_deck_list_for_removal() -> void:
	## Build a modal panel listing all deck cards as clickable Labels.
	var panel := Panel.new()
	## ...
	var vbox := VBoxContainer.new()
	## ...
	for card_id in RunData.deck:
		var card_data: CardData = CardRegistry.get_card(card_id)
		if card_data == null:
			continue
		var row := Button.new()
		row.text = "%s  %d cr  · %s" % [card_data.card_name, card_data.cost, card_data.description]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(_on_removal_card_selected.bind(card_id, panel))
		vbox.add_child(row)
```

**Deck mutation pattern** (`scenes/shop/shop_scene.gd:209-217`):
```gdscript
func _on_removal_card_selected(card_id: String, panel: Node) -> void:
	if RunData.credits < REMOVAL_COST or RunData.deck.size() <= 2:
		panel.queue_free()
		return
	RunData.credits -= REMOVAL_COST
	RunData.deck.erase(card_id)  ## Removes first occurrence (erase by value)
	_update_credits_label()
	panel.queue_free()
```

**Leave-button transition pattern** (`scenes/shop/shop_scene.gd:242-243`):
```gdscript
func _on_leave_pressed() -> void:
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

**Key pattern to replicate:** `_ready()` iterates `RunData.deck`, calls `CardRegistry.get_card(id)`. For each id, check `CardRegistry.get_card(id + "_plus") != null` — that's the "upgradeable" predicate (D-R-03). For upgradeable rows, build a Button labelled `"<name>  <cost> cr  · <base_desc>  →  <plus_desc>"` connected to `_on_card_picked.bind(id)`. For non-upgradeable rows (id already ends with `_plus`, or no `_plus` registered), build a `disabled = true` Button showing the current state with no arrow. `_on_card_picked(base_id)`: `RunData.deck.erase(base_id)` then `RunData.deck.append(base_id + "_plus")` (D-R-05); also mark the current rest room cleared via the same mechanism shop uses (set `RunData.cleared_rooms.append(...)` if not present — actually that path lives in DungeonScene for combat rooms; for shop/rest we mark the room cleared via `RunData.return_room_id` consumption — confirm against Phase 4 mechanics during planning); then `GameState.transition_to(DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")`. `_on_leave_pressed` exactly mirrors shop (D-R-04, D-R-06).

**Differences from analog:**
- No credit checks, no `REMOVAL_COST`, no `_update_credits_label`, no `_generate_inventory` / `_build_*_slots` (rest has no shop inventory).
- The deck-list is rendered directly into the scene's root container in `_ready()`, NOT via a modal Panel opened by a button (shop opens the deck list on-demand from a "Remove" button; rest is the deck list).
- Rest mutation is `erase + append <id>_plus`, NOT `erase` alone.
- Rest-room cleared-room bookkeeping: per D-R-06, RestScene must record `RunData.return_room_id` into `RunData.cleared_rooms`, OR have DungeonScene treat any return-from-rest as a clear. Planner: confirm parity with how shop visits are marked cleared (Phase 4 may or may not mark shop rooms cleared — verify before implementing).

---

### `scenes/dungeon/dungeon_scene.gd` (MODIFY — routing)

**Analog:** self — the existing `"shop"` case in `_handle_room_entry()`.

**Existing `"shop"` case** (`scenes/dungeon/dungeon_scene.gd:413-416`):
```gdscript
"shop":
	RunData.return_room_id = room.get("id", -1)
	_can_move = false
	GameState.transition_to(GameState.Phase.SHOP, "res://scenes/shop/shop_scene.tscn")
```

**Existing `"rest"` stub** (`scenes/dungeon/dungeon_scene.gd:417-418`):
```gdscript
"rest":
	pass  ## Phase 5 stub — rest site (card upgrade) not yet implemented
```

**Key pattern to replicate:** Replace the `pass` stub with the three lines mirroring `"shop"` exactly, swapping the phase enum and scene path:
```gdscript
"rest":
	RunData.return_room_id = room.get("id", -1)
	_can_move = false
	GameState.transition_to(GameState.Phase.REST, "res://scenes/rest/rest_scene.tscn")
```

**Differences from analog:** Phase enum value (REST instead of SHOP) and scene path (`res://scenes/rest/rest_scene.tscn`).

**Also (separate hunk):** Add `Events.run_ended.emit({"victory": true, "floor": RunData.floor})` inside `_show_victory_overlay()` (lines 460-478) so RunStats sees victory runs. See the Events.gd entry above.

---

### `data/cards/*.upgrade.tres` (NEW × 8 — overlay resource files)

**Analog:** `data/cards/strike.tres` and `data/cards/iron_wave.tres` (multi-effect template).

**Single-effect template** (`data/cards/strike.tres:1-17`):
```ini
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://comb02strike1"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 6

[resource]
script = ExtResource("1_carddata")
id = "strike"
card_name = "Strike"
cost = 1
description = "Deal 6 damage."
effects = Array[Resource]([SubResource("DamageEffect_1")])
```

**Multi-effect template** (`data/cards/iron_wave.tres:1-21`) — same shape with two sub_resources and two-element `effects` array.

**Key pattern to replicate:** Mirror `.tres` shape exactly, but:
- File name = `<base_id>.upgrade.tres` (e.g., `strike.upgrade.tres`).
- UID must be unique — fabricate as `uid://<base_id>_plus_v1` or similar.
- `id` field stays as the BASE id (`"strike"`, not `"strike_plus"`) — `CardRegistry._build_upgraded_variant()` rewrites it to `"strike_plus"` at boot per RESEARCH.md line 258.
- Populate ONLY the fields that change (sentinel contract per RESEARCH.md §Pattern 1, lines 215-225). Leave other fields at sentinel: `card_name = ""`, `cost = -1`, `description = ""`, no `effects =` line (or `effects = Array[Resource]([])` if Godot insists on emitting it).
- The 8 overlay values come from RESEARCH.md §Balance Cheatsheet (referenced in CONTEXT.md `<specifics>` line 132: strike 6→9, defend 5→8, fireball 8→11, quick_slash 3→5 cost 0, heavy_blow 14→18, iron_wave 4/4→5/5 or cost 0, body_slam case-by-case, shrug_it_off +block).

**Differences from analog:** Overlay is a sparse subset. Most fields are intentionally absent from the `[resource]` block; only changed values (typically `description` + the relevant sub_resource amounts in `effects`) appear.

---

### `project.godot` (MODIFY — autoload registration)

**Analog:** self — the existing `[autoload]` block.

**Existing block:**
```ini
[autoload]

Events="*res://scripts/autoloads/Events.gd"
GameState="*res://scripts/autoloads/GameState.gd"
RunData="*res://scripts/autoloads/RunData.gd"
MetaData="*res://scripts/autoloads/MetaData.gd"
SaveManager="*res://scripts/autoloads/SaveManager.gd"
CardRegistry="*res://scripts/autoloads/CardRegistry.gd"
RelicRegistry="*res://scripts/autoloads/RelicRegistry.gd"
```

**Key pattern to replicate:** Append a single line AFTER `RelicRegistry` (boot order matters — RunStats subscribes to `Events.card_played`, and Events must already be ready; Events is line 1 of the block, so RunStats at the end is safe):
```
RunStats="*res://scripts/autoloads/RunStats.gd"
```

**Differences from analog:** Single line append. Do NOT reorder existing autoloads.

---

### `test/unit/test_card_registry_overlay.gd` (NEW)

**Analog:** `test/unit/test_relic_registry.gd` (autoload-registry test shape) + `test/unit/test_card_data.gd` (CardData identity/value assertions).

**Registry assertion pattern** (`test/unit/test_relic_registry.gd:32-43`):
```gdscript
func test_relic_registry_get_relic_returns_iron_plating() -> void:
	var relic: RelicData = RelicRegistry.get_relic("iron_plating")
	assert_not_null(relic, "RelicRegistry.get_relic('iron_plating') must not return null")
	assert_eq(relic.relic_name, "Iron Plating")

func test_relic_registry_get_relic_returns_null_for_unknown() -> void:
	var result = RelicRegistry.get_relic("nonexistent_relic_xyz")
	assert_null(result, "get_relic with unknown ID must return null")

func test_relic_registry_get_all_ids_returns_10_ids() -> void:
	var ids: Array = RelicRegistry.get_all_ids()
	assert_eq(ids.size(), 10, "RelicRegistry must have exactly 10 relics registered")
```

**Independent-instance assertion pattern** (`test/unit/test_card_data.gd:27-54`) — the deep-duplicate isolation test is the model for proving `_plus` doesn't share `effects` with base.

**Key pattern to replicate:**
- `test_strike_plus_is_registered()`: `assert_not_null(CardRegistry.get_card("strike_plus"))`.
- `test_strike_plus_has_higher_damage()`: load base + plus, assert `plus.effects[0].amount > base.effects[0].amount`.
- `test_strike_plus_effects_are_independent_from_base()`: clone of `test_deep_duplicate_effects_are_independent` — mutate `_plus`'s effect amount, assert base unchanged (proves the overlay merge deep-copied).
- `test_get_all_ids_returns_16_after_overlay_assembly()`: 8 base + 8 plus = 16 registered (or whatever the count is when overlay files ship).
- `test_overlay_sentinel_cost_minus_one_inherits()`: unit test the `_build_upgraded_variant` helper directly with a synthetic overlay (constructed in-test, not loaded from disk) where `cost = -1` and assert the result inherits the base cost.

**Differences from analog:** Tests target the new overlay-assembly logic; no relic-specific tests. No `before_each` needed for stateless lookups, but reset `RunData.deck` if any test populates it.

---

### `test/unit/test_run_stats.gd` (NEW)

**Analog:** `test/unit/test_relic_registry.gd` (signal emit pattern, lines 77-91) + `test/unit/test_economy.gd` (RunData mutation + `before_each` pattern).

**Signal-emit-in-test pattern** (`test/unit/test_relic_registry.gd:77-84`):
```gdscript
func test_lucky_coin_room_entered_adds_5_credits() -> void:
	RunData.relics = ["lucky_coin"]
	RunData.credits = 0
	Events.room_entered.emit(1, "combat")
	assert_eq(RunData.credits, 5,
		"lucky_coin must add 5 credits when room_entered emits and relic is active")
```

**`before_each` reset pattern** (`test/unit/test_economy.gd:9-12`):
```gdscript
func before_each() -> void:
	RunData.credits = 0
	RunData.deck.assign(["strike", "defend", "strike"])  ## 3-card test deck
	RunData.relics = []
```

**Key pattern to replicate:**
- `before_each`: call `RunStats.reset_run_counters()` and delete `user://card_stats.json` (or use a test-only path constant if Phase 5 plan introduces one).
- `test_card_played_increments_counter`: emit `Events.card_played.emit(CardRegistry.get_card("strike"))`, assert `RunStats._per_run["strike"] == 1` (or via a public getter if planner adds one).
- `test_card_played_emit_twice_accumulates`: emit twice, assert counter = 2.
- `test_reset_run_counters_clears_state`: emit, reset, assert empty.
- `test_flush_to_disk_writes_valid_json`: emit a few plays, call `flush_to_disk()`, read the file with `FileAccess.get_as_text` + `JSON.parse_string`, assert `result["totals"]["strike"] == N` and `result["runs_recorded"] == 1`.
- `test_flush_to_disk_merges_across_runs`: flush, reset, emit different cards, flush again; assert merged totals (existing + new) and `runs_recorded == 2`.
- `test_player_died_triggers_flush`: emit `Events.player_died.emit()`, then read disk, assert file exists with counter data.

**Differences from analog:** Tests emit `Events.card_played` (not `Events.room_entered`) and assert on file contents (not on RunData fields). Need to clean up `user://card_stats.json` to avoid polluting subsequent test runs.

---

### `test/unit/test_rest_scene_deck_mutation.gd` (NEW)

**Analog:** `test/unit/test_economy.gd:test_card_removal_deducts_50_credits_and_shrinks_deck` (lines 36-45).

**Deck-mutation assertion pattern** (`test/unit/test_economy.gd:36-45`):
```gdscript
func test_card_removal_deducts_50_credits_and_shrinks_deck() -> void:
	RunData.credits = 100
	RunData.deck.assign(["strike", "defend", "strike"])
	assert_true(RunData.deck.size() > 2, "Guard: deck must have more than 2 cards")
	assert_true(RunData.credits >= 50, "Guard: must have 50 cr")
	RunData.credits -= 50
	RunData.deck.erase("strike")  ## removes first occurrence
	assert_eq(RunData.credits, 50, "Card removal must deduct 50 cr")
	assert_eq(RunData.deck.size(), 2, "Deck must shrink by 1 after removal")
```

**Key pattern to replicate:** Direct RunData.deck mutation (no scene instantiation needed unless planner decides to test through the scene's `_on_card_picked` handler):
- `before_each`: `RunData.deck.assign(["strike", "defend"])`.
- `test_upgrade_replaces_base_with_plus_id`: simulate the rest-pick (`RunData.deck.erase("strike")`, `RunData.deck.append("strike_plus")`), assert deck = `["defend", "strike_plus"]`.
- `test_upgrade_replaces_only_one_copy` (D-R-05): start with `["strike", "strike"]`, perform one upgrade, assert deck = `["strike", "strike_plus"]` (one base remains).
- `test_skip_does_not_mutate_deck`: snapshot deck, simulate leave-button path (no mutation), assert deck unchanged.
- `test_already_upgraded_card_is_not_in_upgradeable_list`: build the predicate `id has _plus suffix OR CardRegistry.get_card(id + "_plus") == null → not upgradeable`, assert behavior.

**Differences from analog:** No credit dimension (rest is free). The assertion is about the precise id swap, not about gold deduction. The `erase + append` order matters (erase first to avoid the new `_plus` being the one erased).

---

## Shared Patterns

### Pattern A: Autoload preload + register dictionary

**Source:** `scripts/autoloads/CardRegistry.gd:1-32`, `scripts/autoloads/RelicRegistry.gd:24-42`
**Apply to:** Any extension of CardRegistry. RunStats does NOT use this — RunStats is an aggregator, not a registry.
```gdscript
var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
	var strike: CardData = load("res://data/cards/strike.tres")
	register_card(strike)
	## ... (per-resource explicit load + register)

func register_card(card: CardData) -> void:
	if card == null:
		push_error("...")
		return
	_cards[card.id] = card

func get_card(id: String) -> CardData:
	return _cards.get(id, null)

func get_all_ids() -> Array:
	return _cards.keys()
```

### Pattern B: Signal-bus emission

**Source:** `scenes/combat/combat_scene.gd:304, 596`, `scripts/autoloads/RelicRegistry.gd:97-103`
**Apply to:** RunStats (subscriber side), DungeonScene victory path (emitter for `run_ended`).
```gdscript
# Emit
Events.card_played.emit(card_data)
Events.player_died.emit()
Events.run_ended.emit({"victory": true, "floor": RunData.floor})

# Subscribe (in autoload _ready)
Events.card_played.connect(_on_card_played)
Events.player_died.connect(_on_run_end)
Events.run_ended.connect(_on_run_end)
```

### Pattern C: Full scene transition

**Source:** `scripts/autoloads/GameState.gd:33-36`, all `_on_leave_pressed` / `_on_skip_pressed` handlers
**Apply to:** RestScene leave/pick handlers, DungeonScene rest-room routing.
```gdscript
GameState.transition_to(GameState.Phase.<TARGET>, "res://path/to/scene.tscn")
```

### Pattern D: RunData.deck as `Array[String]` of IDs only

**Source:** CLAUDE.md §Card System, `scripts/autoloads/RunData.gd:10`, `scenes/shop/shop_scene.gd:143, 215`, `scenes/reward/reward_scene.gd:60-62`
**Apply to:** RestScene upgrade mutation, and all related GUT tests.
- Always store id strings, never Resource objects.
- Mutate via `RunData.deck.erase(id)` + `RunData.deck.append(id)`.
- When adding a NEW card from a live UI source (e.g., RewardScene), call `card.deep_duplicate()` first per D-12 (RewardScene does this; ShopScene and RestScene do not need to because they have no live CardUI holding the resource at mutation time — see `shop_scene.gd:143-148` comment for the rationale).

### Pattern E: GUT test isolation via `before_each`

**Source:** `test/unit/test_economy.gd:9-12`, `test/unit/test_relic_registry.gd:8-9`
**Apply to:** All three new test files.
```gdscript
func before_each() -> void:
	RunData.deck.assign([...])
	RunData.credits = 0
	RunData.relics = []
	## For RunStats tests: also delete user://card_stats.json
```

### Pattern F: ASVS-style guard before mutation

**Source:** `scenes/shop/shop_scene.gd:138-139, 169-175, 211`
**Apply to:** RestScene `_on_card_picked` — null-check `CardRegistry.get_card(base_id + "_plus")` before mutation; skip-button always safe.
```gdscript
if RunData.credits < price:
	_show_error("Not enough credits.")
	return
```
(For rest: replace with `if CardRegistry.get_card(base_id + "_plus") == null: return` defensive guard.)

---

## No Analog Found

None. Every Phase 5 file has at least a role-match analog in the existing codebase. The only genuinely novel logic is the sentinel-merge in `_build_upgraded_variant`, but its caller (`_ready()` extension) and storage (`_cards` dictionary) have direct analogs.

---

## Metadata

**Analog search scope:** `scripts/autoloads/`, `scripts/resources/`, `scenes/shop/`, `scenes/reward/`, `scenes/dungeon/`, `scenes/combat/`, `data/cards/`, `test/unit/`, `project.godot`.
**Files scanned (read in full or via targeted offset):** 13 (CardRegistry.gd, RelicRegistry.gd, Events.gd, GameState.gd, RunData.gd, SaveManager.gd, card_data.gd, strike.tres, iron_wave.tres, shop_scene.gd, shop_scene.tscn, reward_scene.gd, dungeon_scene.gd, combat_scene.gd lines 295-310 and 590-600, test_relic_registry.gd, test_economy.gd, test_card_data.gd, project.godot).
**Pattern extraction date:** 2026-05-19.

## PATTERN MAPPING COMPLETE

All 13 Phase 5 files mapped to concrete analogs with line-cited excerpts; no novel-pattern gaps remain — overlay assembly, JSON telemetry, and rest-scene mutation all build directly on Phase 1–4 conventions.
