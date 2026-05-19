# Phase 6: Meta-Progression and Save/Load - Context

**Gathered:** 2026-05-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Доставить полный пост-ран цикл и save/load инфраструктуру:

1. **Permadeath** — при `Events.player_died` (или поражении в combat) `run.sav` удаляется, in-run state сбрасывается, игрок попадает на RunSummaryScene → Main Menu.
2. **RunSummaryScene** — единая сцена для death и victory (`scenes/run_summary/run_summary_scene.tscn`). Показывает floor, deck contents, kills, заработанные Data Fragments + cumulative balance. Одна кнопка "Return to Main Menu".
3. **Data Fragments (df)** — новая meta-валюта. Начисляется: `5 × floor cleared + 20 × regular boss + 50 victory bonus`. Mid-run quit НЕ начисляет валюту. Хранится в `MetaData.data_fragments: int`, persist через существующий `SaveManager.save_meta()`.
4. **Meta-spend каталог (Phase 6 регистрирует ID + API; UI экран — Phase 7 UI-05):**
   - **Unlocks (additive policy):** базовый пул всегда доступен (8 cards + 10 relics). +8 unlockable cards (30 df каждая) + 5 unlockable relics (60 df каждая) — Phase 6 регистрирует ID и фильтр в Registry; .tres файлы и effects авторит Phase 8.
   - **Permanent buffs (5 штук, по 100 df):** `+2 max_hp` (tier1), `+5 starting_credits`, `+1 starting_card_draw`, `+2 max_hp` (tier2), `+1 starting_relic`. Применяются в `RunData.reset_for_new_run()`.
5. **Mid-run save** — на каждом `GameState.transition_to()` в in-run фазах (DUNGEON/COMBAT/SHOP/REWARD/REST). НЕ сохраняем для MAIN_MENU/DEATH/VICTORY. Restore путь — `last_phase` + `last_scene_path` в run.sav.
6. **Continue button gating** — `SaveManager.has_active_run()` в main_scene._ready() (Phase 6 готовит логику + populate из save; Phase 7 рисует и роутит UI).

**Out of scope:**
- Главное меню UI (New Run / Continue / Progression buttons layout) — Phase 7 (UI-01).
- Meta-progression UI экран (визуализация unlocks, покупка) — Phase 7 (UI-05).
- Авторинг effects + art для 8 новых unlockable карт и 5 реликвий — Phase 8.
- Victory scene flow на floor-3 boss kill — сейчас уже стаб (`transition_to(VICTORY, dungeon_scene.tscn)`); Phase 6 правит routing на RunSummaryScene.
- Save mid-combat / suspend during card play — отдельный Out of Scope в REQUIREMENTS (QOL Phase v2).
- Pick-rate UI на death screen (визуализация `card_stats.json`) — Phase 6 НЕ показывает, Phase 7/8 polish при желании.

</domain>

<decisions>
## Implementation Decisions

### Currency: Data Fragments

- **D-C-01:** Имя — **Data Fragments**, аббревиатура `df`. Согласовано с cyberpunk-флейвором (deferred reskin из Phase 4 `04-CONTEXT.md`) и существующим `credits/cr` именованием.
- **D-C-02:** Формула начисления: `5 × floor_cleared + 20 × boss_killed + 50 × victory_bonus`. `floor_cleared` = достигнутые этажи (1, 2, 3). `boss_killed` инкрементируется когда `pending_room_type == "boss"` и player win. `victory_bonus` начисляется один раз при полном clear floor 3 (текущий код в `scenes/combat/combat_scene.gd:623-627`).
- **D-C-03:** Хранение — новое поле `data_fragments: int = 0` в `scripts/autoloads/MetaData.gd`. `SaveManager.save_meta()` дописывает ключ `data_fragments` в существующий dict. `populate_from_save()` берёт `.get("data_fragments", 0)` для backward-compat.
- **D-C-04:** API MetaData: `award_data_fragments(n: int)`, `can_afford(cost: int) -> bool`, `spend(cost: int) -> bool` (возвращает true если успешно, false если не хватает). Каждая мутация вызывает `SaveManager.save_meta(self)` внутри метода — синхронное persist.
- **D-C-05:** Mid-run quit (игрок ушёл в main menu через любой механизм при наличии `run.sav`) — валюта НЕ начисляется. Валюта только при реальном финале рана: `Events.player_died` или successful floor-3 boss kill. Это убирает save-then-die exploit.

### Death/Victory Screen

- **D-S-01:** Одна сцена — `scenes/run_summary/run_summary_scene.tscn` + `scripts/scenes/run_summary_scene.gd`. Принимает victory:bool через новое поле `GameState.pending_run_outcome: Dictionary` (consume-once pattern, как `pending_enemy`/`pending_loot_card_id`).
- **D-S-02:** Содержимое (все 4 из META-06): floor reached, deck contents (Label rows: `id  ·  cost cr  ·  description`), kills this run, df earned (run total). Дополнительно: cumulative balance `MetaData.data_fragments` после начисления.
- **D-S-03:** Шапка меняется в зависимости от outcome: `"You died — Run ended on floor N"` vs `"Run complete — Victory!"`. Цвет шапки тоже (Red vs Green, programmer art).
- **D-S-04:** Одна кнопка — `[Return to Main Menu]` → `GameState.transition_to(MAIN_MENU, "res://scenes/main/main_scene.tscn")`. Phase 7 main menu добавит "New Run" и "Progression" — Phase 6 не должна дублировать routing.
- **D-S-05:** Kill count — расширяем существующий `scripts/autoloads/RunStats.gd` (Phase 5). Новый var `kills_this_run: int`. Инкремент в обработчике `Events.combat_ended(true)` (RunStats уже подписан на combat). Reset в `reset_run_counters()` (метод уже существует и дёргается из `RunData.reset_for_new_run()`).
- **D-S-06:** RunSummaryScene снимает данные из `RunData` (deck, floor) + `RunStats` (kills) ДО того, как `RunData.reset_for_new_run()` будет вызван при старте следующего рана. То есть: death/victory triggers → save copy of stats → award df → delete run.sav → reset → transition to summary. Порядок критичен.

### Permadeath Flow

- **D-P-01:** При `Events.player_died` (loss):
  1. `MetaData.award_data_fragments(formula)` — формула применяется к достигнутому floor.
  2. `SaveManager.delete_run()` — `run.sav` удалён.
  3. `GameState.pending_run_outcome = {"victory": false, "floor": ..., "kills": ..., "df_earned": ..., "deck": ...}` — snapshot ДО reset.
  4. `RunData.reset_for_new_run()` — следующий ран чистый.
  5. `GameState.transition_to(DEATH, "res://scenes/run_summary/run_summary_scene.tscn")`.
- **D-P-02:** При victory (floor-3 boss kill, `combat_scene.gd:624`): тот же flow, но `victory: true` + `df_earned` включает victory bonus 50. Текущий `transition_to(VICTORY, "res://scenes/dungeon/dungeon_scene.tscn")` — баг, который Phase 6 исправляет на RunSummaryScene.
- **D-P-03:** Если игрок quit'нул через main menu при живом ране — `run.sav` остаётся, df НЕ начисляется. Когда вернётся через Continue — продолжит ран. Если потом умрёт — df начислится по достигнутому состоянию.

### Unlock Pool (additive policy)

- **D-U-01:** **Additive policy:** все 8 базовых карт (strike, defend, fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off) и все 10 базовых реликвий (Phase 4: ancient_tome, berserker_ring, blood_chalice, energy_crystal, iron_plating, lucky_coin, serpent_fang, shadow_cloak, thornmail, whetstone) **всегда доступны**. Игрок никогда не теряет старт-контент.
- **D-U-02:** Phase 6 регистрирует **8 unlockable card IDs + 5 unlockable relic IDs** в Registry с placeholder .tres-файлами (минимальный stub: только id + name + 1 placeholder DamageEffect/RelicData) ДЛЯ ТЕСТИРУЕМОСТИ. Phase 8 переавторит effects + art. Точные id placeholders — на усмотрение планировщика; namespace `unlockable_*` (например `unlockable_card_01..08`, `unlockable_relic_01..05`).
- **D-U-03:** Фильтрация в Registry: расширяем `CardRegistry.get_pool_for_rewards()` (если есть) или добавляем новый метод `CardRegistry.get_unlocked_pool() -> Array[CardData]`. Логика: `base_pool + [card for card in unlockable_pool if MetaData.unlocked_cards.has(card.id)]`. То же для `RelicRegistry.get_unlocked_pool()`.
- **D-U-04:** Все downstream-pickers (RewardScene, ShopScene, treasure room loot, RelicRegistry.connect_active_relics) должны использовать `get_unlocked_pool()` вместо прямого скана `_all_cards`/`_all_relics`. Это break-change в Phase 4 коде — Phase 6 правит call sites.
- **D-U-05:** API MetaData: `unlock_card(id: String) -> bool` (returns false если уже unlocked или cost не хватает; иначе deduct df + append + save_meta). То же `unlock_relic(id: String)`. Стоимость пробрасывается из constants внутри MetaData.gd.

### Permanent Buffs

- **D-B-01:** 5 permanent buffs (success criterion #4: "up to 5"):

  | Buff ID | Effect | Cost (df) |
  |---|---|---|
  | `buff_max_hp_1` | +2 max HP | 100 |
  | `buff_starting_credits` | +5 starting credits per run | 100 |
  | `buff_starting_card_draw` | +1 starting card draw per combat | 100 |
  | `buff_max_hp_2` | +2 max HP (additional; second tier of HP buff) | 100 |
  | `buff_starting_relic` | +1 random starting relic at run start | 100 |

  Все по 100 df. Игрок покупает их в любом порядке (`buff_max_hp_2` не требует `buff_max_hp_1` как prerequisite — независимы).

- **D-B-02:** Хранение покупленных buffs — `MetaData.permanent_buffs: Dictionary` (уже существует как пустой Dict в `MetaData.gd`). Формат: `{"buff_max_hp_1": true, "buff_starting_credits": true, ...}`. Покупка = ставим ключ → true + save_meta.
- **D-B-03:** Применение buffs в `RunData.reset_for_new_run()`:
  - `max_hp = 80 + (2 if buff_max_hp_1 else 0) + (2 if buff_max_hp_2 else 0)`.
  - `credits = 0 + (5 if buff_starting_credits else 0)`.
  - `buff_starting_card_draw` — НЕ применяется в RunData; это сигнал для `combat_scene._on_combat_start()` (дополнительная карта в дроу). Phase 6 добавляет hook в `CombatScene._setup_initial_draw()`: `var bonus_draw = 1 if MetaData.permanent_buffs.get("buff_starting_card_draw", false) else 0`.
  - `buff_starting_relic` — после reset, dungeon scene при первом entry на floor 1 проверяет buff и rolls один случайный реликвий из `RelicRegistry.get_unlocked_pool()`, добавляет в `RunData.relics`. На усмотрение планировщика: где именно вызывается (на старте `DungeonScene._ready` если floor==1 и relics пустые, чтобы не множить на restart).
- **D-B-04:** API MetaData: `purchase_buff(buff_id: String) -> bool` (валидирует id из catalog constants + can_afford + deduct + set permanent_buffs[id] = true + save_meta).

### Mid-Run Save / Restore

- **D-R-01:** Save trigger — расширяем `GameState.transition_to()`: после установки `current_phase` и перед `change_scene_to_file()`, если `phase in {DUNGEON, COMBAT, SHOP, REWARD, REST}` — вызываем `SaveManager.save_run(RunData)`. Это единая точка change, одна строка кода.
- **D-R-02:** `run.sav` схема расширяется (`SaveManager.save_run()`):
  - Existing ключи остаются: `hp, max_hp, credits, floor, deck, relics, dungeon_seed, status_effects, cleared_rooms` (+ `dungeon_result`/`return_room_id` если уже есть).
  - **Новые ключи:** `last_phase: int` (GameState.Phase enum int value) + `last_scene_path: String`. Записываются из `GameState.current_phase` и pre-computed scene path.
- **D-R-03:** Continue flow:
  1. `main_scene._ready()` — `SaveManager.has_active_run()` → enable/show Continue button (Phase 6 готовит логику; UI шелл — Phase 7).
  2. При нажатии Continue: `var data = SaveManager.load_run()` → `RunData.populate_from_save(data)` (метод существует) → `GameState.transition_to(data.last_phase as Phase, data.last_scene_path)`.
- **D-R-04:** `RunData.populate_from_save()` обновляется чтобы прочитать `last_phase`/`last_scene_path` (или это staging-only в main_scene). Решение: НЕ кладём last_phase/path в RunData (gameplay state), а возвращаем из SaveManager helper `SaveManager.load_run_with_routing() -> Dictionary` дающий и RunData-полей и routing-полей. RunData.populate_from_save() игнорирует unknown keys (.get с default).
- **D-R-05:** Edge case "quit во время COMBAT": `run.sav` содержит `last_phase = COMBAT`, `last_scene_path = "res://scenes/combat/combat_scene.tscn"`. Но `GameState.pending_enemy` и `pending_room_id/type` не сохраняются — это in-memory consume-once. Resolution: при restore COMBAT — НЕ honor last_phase=COMBAT, а fallback на DUNGEON (`scenes/dungeon/dungeon_scene.tscn`) — игрок возвращается в комнату до начала боя, может перезайти. Это компромисс между D-R-01 семантикой и реалиями pending_*-полей.
- **D-R-06:** Continue button gating логика (для Phase 7 UI): `SaveManager.has_active_run()` дёргается прямо из main_scene._ready() — synchronous, без кеширования.

### Save/Load Schema versioning

- **D-V-01:** Schema versioning не вводим в v1 — `populate_from_save()` использует `.get(key, default)` для forward-compat (как уже сделано в Phase 4 при rename `gold→credits`). Каждое новое поле получает безопасный default.

### Claude's Discretion

- Точная скорость анимации/transitions на RunSummaryScene (fade-in, label cascade) — programmer art, на усмотрение Claude.
- Layout RunSummaryScene (Label позиции, font size, spacing) — programmer art в духе ShopScene/RewardScene.
- Конкретные имена 8 unlockable card IDs и 5 unlockable relic IDs (placeholders) — на усмотрение планировщика (suggested: `unlockable_card_01..08`).
- Random seed для buff_starting_relic roll — `RunData.dungeon_seed` или новый `randi()` (Claude выбирает).
- Структура GUT-тестов: per-decision unit tests + integration test для permadeath flow.
- Точное расположение save call внутри `GameState.transition_to()` (до/после change_scene_to_file) — но save ДО change_scene чтобы не потерять state если scene change падает.
- Логика для combat-restore fallback (D-R-05): можно либо сразу fallback в DUNGEON, либо хранить snapshot pending-полей. Claude выбирает простейший вариант с явной комментой о trade-off.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture & Project
- `CLAUDE.md` — §Save/Load (Meta-Progression) — two-file system, FileAccess + var_to_bytes, Run state vs Meta progression separation. §Autoload Singletons.
- `.planning/PROJECT.md` — Core value loop (run → death → meta → new run) и Permadeath constraint.
- `.planning/STATE.md` — Phase 5 закрыт; 3 deferred manual UATs остаются для v1.0 sign-off (Phase 6 не затрагивает).

### Phase History (CONTEXT, ranked by relevance)
- `.planning/phases/01-foundation/01-CONTEXT.md` — Five focused autoloads + CardRegistry + RelicRegistry (Phase 4) + RunStats (Phase 5); SaveManager.save_run/load_run/save_meta/load_meta API; FOUN-04 two-file decision.
- `.planning/phases/04-economy-and-relics/04-CONTEXT.md` — RelicRegistry pattern, "credits" currency naming, scene transition pattern via `GameState.transition_to()`, deferred cyberpunk reskin (now realised through "Data Fragments").
- `.planning/phases/05-card-upgrades-and-balance/05-CONTEXT.md` — RunStats autoload (Phase 5); подписан на `Events.card_played` и `Events.player_died/run_ended`; flush_to_disk pattern для `user://card_stats.json`. Phase 6 расширяет RunStats kills_this_run.

### Requirements
- `.planning/REQUIREMENTS.md` §Meta-Progression — META-01 (permadeath), META-02 (card unlocks), META-03 (relic unlocks), META-04 (permanent buffs, 3–5 cap), META-05 (currency earned per floor/boss), META-06 (death screen content: floor + deck + kills + currency).
- `.planning/REQUIREMENTS.md` §Foundation — FOUN-04 (two-file save: meta.save persistent, run.save per-run).
- `.planning/ROADMAP.md` §Phase 6 — goal + 5 success criteria (permadeath, df на death screen, unlock покупка, ≤5 buffs, mid-run restore).

### Existing Code (Phase 1–5 outputs that Phase 6 depends on)
- `scripts/autoloads/SaveManager.gd` — API уже существует: `save_run/load_run/has_active_run/delete_run/save_meta/load_meta`. Phase 6 расширяет save_run schema (last_phase/last_scene_path) и save_meta schema (data_fragments).
- `scripts/autoloads/RunData.gd` — `reset_for_new_run()` (применяет buffs Phase 6) + `populate_from_save()` (forward-compat .get pattern). Hp/max_hp/credits initial values — точки внедрения D-B-03.
- `scripts/autoloads/MetaData.gd` — `unlocked_cards: Array[String]`, `unlocked_relics: Array[String]`, `permanent_buffs: Dictionary`, `run_count: int` — все поля уже есть. Phase 6 добавляет `data_fragments: int` + API методы.
- `scripts/autoloads/GameState.gd` — `Phase` enum (включая `DEATH`, `VICTORY`); `transition_to()` — точка внедрения save trigger (D-R-01). `pending_*` consume-once pattern для `pending_run_outcome`.
- `scripts/autoloads/Events.gd` — `player_died`, `run_ended`, `combat_ended` signals — Phase 6 подписывается в новом обработчике (или расширяет существующий).
- `scripts/autoloads/RunStats.gd` — расширяется в Phase 6: `kills_this_run: int` + `_on_combat_ended(victory)` инкремент.
- `scripts/autoloads/CardRegistry.gd` — добавить `get_unlocked_pool()` метод и регистрацию 8 placeholder unlockable cards.
- `scripts/autoloads/RelicRegistry.gd` — добавить `get_unlocked_pool()` метод и регистрацию 5 placeholder unlockable relics.
- `scenes/combat/combat_scene.gd:594-641` — место где Events.player_died emit + `_on_restart_timer_timeout()` (текущая logic возвращает в Dungeon при loss — баг Phase 6). Также boss-victory routing (`current line 623-627`) — баг Phase 6 (routes на dungeon_scene.tscn для VICTORY).
- `scenes/main/main_scene.gd` — `_on_new_game_pressed()` существует; Phase 6 добавляет `_on_continue_pressed()` (логика; Phase 7 рисует кнопки).
- `data/cards/strike.tres`, `data/relics/lucky_coin.tres` — шаблоны для placeholder unlockable .tres файлов.

### External References
- `https://gdquest.com/library/save_game_godot4/` — официальный GDQuest гайд по save/load (FileAccess + store_var).
- `https://godotengine.org/asset-library/asset/1709` — GUT 9.x (используется для тестов).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/autoloads/SaveManager.gd` — все 6 публичных методов готовы. Phase 6 только расширяет dict schemas, не меняет API.
- `scripts/autoloads/MetaData.gd` — `populate_from_save()` с `.get(key, default)` — `data_fragments` пишется и читается без breakage старых meta.sav.
- `scripts/autoloads/RunData.gd:reset_for_new_run()` — единая точка применения permanent buffs (max_hp, starting credits).
- `scripts/autoloads/RunStats.gd:reset_run_counters()` — уже сбрасывает per-run state; добавляем `kills_this_run = 0`.
- `scenes/shop/shop_scene.tscn` — programmer art template (LeaveButton, Labels) — для RunSummaryScene layout как референс.
- `scenes/reward/reward_scene.tscn` — second template, full scene transition reference.
- `scenes/combat/combat_scene.gd:619-622` — pattern для credit award popup (`_show_credit_award_popup`) — можно повторить для df-earned-popup на RunSummaryScene.

### Established Patterns
- Resources hold data, Scenes hold presentation — RunSummaryScene = pure UI (.tscn), df/unlocks data = MetaData (Resource-backed).
- `RunData.deck` stores string IDs only — restore работает как сейчас.
- `MetaData.unlocked_cards/unlocked_relics` уже Array[String] — Phase 6 добавляет mutation API.
- Все scene transitions через `GameState.transition_to()` — RunSummaryScene следует тому же контракту.
- `pending_*` fields в GameState — consume-once (clear immediately after read). `pending_run_outcome` копирует pattern.
- `populate_from_save()` forward-compat через `.get(key, default)` — `data_fragments`/`last_phase`/`last_scene_path` следуют тому же контракту.
- 8 autoloads, не добавляем новых: расширяем RunStats + GameState + MetaData + SaveManager (4 файла), не создаём 9-й.
- Save call синхронный, не emit signal (D-R-01) — детерминированный порядок: save → change_scene.

### Integration Points
- `combat_scene._on_restart_timer_timeout()` — текущий routing на DUNGEON при loss (баг). Phase 6 правит: при loss → award df → delete run → set pending_run_outcome → reset → transition to DEATH RunSummaryScene.
- `combat_scene.gd:624` (floor-3 boss kill) — текущий `transition_to(VICTORY, "...dungeon_scene.tscn")` — баг. Phase 6 правит на RunSummaryScene с victory:true и df_earned включая +50 bonus.
- `GameState.transition_to()` — добавляем save_run() вызов в in-run фазах (D-R-01).
- `main_scene.gd._on_new_game_pressed()` — расширяем: если has_active_run(), confirm prompt перед overwrite (или Phase 7 решает — Phase 6 закладывает API). На усмотрение планировщика: либо Phase 6 пушит confirm, либо Phase 7 (UI-01).
- `RunData.reset_for_new_run()` → применяет buffs (D-B-03): max_hp adjustments, starting_credits adjustment, signal к combat для bonus_draw, signal к dungeon для starting_relic.
- `CardRegistry/RelicRegistry._ready()` → регистрируют placeholder unlockable IDs. `get_unlocked_pool()` метод используется во всех pickers (RewardScene, ShopScene, treasure rooms, RelicRegistry effect connector).

### Risk Points
- **R-01:** Order-of-ops в permadeath flow (D-S-06): если `reset_for_new_run()` вызывается до snapshot для RunSummaryScene — теряем все данные (floor, deck, kills). Снимаем snapshot в `pending_run_outcome` ДО reset.
- **R-02:** Combat-restore fallback (D-R-05): pending_enemy не persist'ится. Если игрок quit в середине combat и Continue — без fallback на DUNGEON, combat_scene упадёт. Документировать как known limitation.
- **R-03:** Placeholder unlockable .tres файлы могут попасть в reward pool до Phase 8 (если не отфильтрованы). Решение: `MetaData.unlocked_cards = []` на старте → `get_unlocked_pool()` возвращает только base → unlockables не появляются пока их не разблокируют (что требует df → требует играть → к этому моменту Phase 8 уже авторит реальные карты).

</code_context>

<specifics>
## Specific Ideas

- RunSummaryScene layout: VBox с заголовком (Label `"You died"` / `"Run complete"`), под ним grid `2×N`:
  ```
  Floor reached:   N
  Enemies killed:  N
  Cards in deck:   N
  ─────────────────
  Floor bonus:    +X df
  Boss bonus:     +X df
  Victory bonus:  +50 df  (только если victory)
  ─────────────────
  Total earned:    +X df
  Balance:         X df
  ```
  Под ним свёрнутый список deck contents (Label rows). Внизу одна кнопка `[Return to Main Menu]`.
- `MetaData.data_fragments` initial value = 0. Игрок умирает в первый раз ⇒ 5 df (floor 1 cleared) если дошёл хотя бы до конца floor 1, иначе 0.
- Победа над floor-3 boss даёт `5 + 10 + 15 + 20 (boss) + 50 (victory)` = 100 df ровно (округление вверх для UX feeling: «100 за победу»).
- Schema run.sav v2 ключи (добавляются): `last_phase: int`, `last_scene_path: String`. Backward compat: старые run.sav без этих ключей дают default `Phase.DUNGEON` и `"res://scenes/dungeon/dungeon_scene.tscn"`.
- Schema meta.sav v2 ключ (добавляется): `data_fragments: int`. Default 0.
- 8 placeholder unlockable card IDs: `unlockable_card_01` ... `unlockable_card_08`. Каждый .tres имеет cost=1, effect=[DamageEffect(amount=1)], name=`"???"`. Phase 8 переавторит.
- 5 placeholder unlockable relic IDs: `unlockable_relic_01` ... `unlockable_relic_05`. Каждый .tres имеет trigger_signal="combat_ended", effect_value=0. Phase 8 переавторит.
- 5 buffs catalog в `MetaData.BUFF_CATALOG: Dictionary` constant: `{"buff_max_hp_1": {"description": "+2 Max HP", "cost": 100}, ...}`. Используется UI Phase 7 для render.
- GUT tests (минимум): (1) award_data_fragments сохраняет через SaveManager; (2) unlock_card возвращает false при недостаточном балансе и не мутирует state; (3) `reset_for_new_run` применяет permanent_buffs к max_hp/credits; (4) save_run+load_run round-trip с новыми ключами; (5) `delete_run` после Events.player_died; (6) RunStats.kills_this_run инкремент на combat_ended(true) + reset; (7) get_unlocked_pool возвращает base+unlocked.

</specifics>

<deferred>
## Deferred Ideas

- **Save mid-combat / suspend during card play** — отдельный QOL Phase v2 (QOL-03). Phase 6 fallback при combat-restore на DUNGEON.
- **Schema versioning** для save файлов (явный `schema_version: int`) — не нужно в v1 (forward-compat через `.get(key, default)` достаточно).
- **Pick-rate визуализация** на death screen (использовать `user://card_stats.json` из Phase 5) — Phase 7 polish или v2.
- **Victory celebration screen** (отдельная сцена с уникальной анимацией для floor-3 boss kill) — Phase 8 polish; v1 разделяет одну RunSummaryScene с разной шапкой.
- **Confirm dialog на main menu при overwrite активного рана** — Phase 7 (UI-01 confirmation flow); Phase 6 закладывает API.
- **Tiered buff escalation** (`buff_max_hp_2` требует `buff_max_hp_1` как prereq) — v2 balance; v1 покупаются независимо.
- **Multiple meta-currencies** (например ascension shards для difficulty levels) — v2 (QOL-01).
- **Statistics screen** (winrate, favorite cards) — v2 (QOL-02).
- **Audio cue для df-earned popup** — Phase 8 audio polish (AUD-02).
- **Animated transitions** (RunSummaryScene fade-in cascade, df-counter tick-up) — Phase 8 visual polish.

</deferred>

---

*Phase: 6-Meta-Progression-and-Save-Load*
*Context gathered: 2026-05-19*
