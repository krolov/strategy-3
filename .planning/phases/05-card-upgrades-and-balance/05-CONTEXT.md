# Phase 5: Card Upgrades and Balance - Context

**Gathered:** 2026-05-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Доставить систему апгрейда карт через rest-site комнату: каждая базовая карта получает улучшенный вариант, доступ к апгрейду — full-scene RestScene, выбирающая одну карту из деки. Добавить лёгкий per-run pick-rate logger (Events.card_played → user://card_stats.json) и провести балансовый пасс по 8 существующим картам.

**Out of scope:**
- CARD-06 (card removal в шопе) — уже реализовано в Phase 4 (`scenes/shop/shop_scene.gd:167-217`); в Phase 5 — только smoke-verification, не новая работа.
- Повторные апгрейды (strike → strike_plus → strike_plus_plus). Только base → _plus.
- Heal/rest как опция на rest-site (только апгрейд).
- Авторинг новых базовых карт сверх существующих 8 — это Phase 8.
- UI-визуализация pick-rate статистики на death screen — это Phase 6/7.

</domain>

<decisions>
## Implementation Decisions

### Хранение апгрейдов (CARD-05)

- **D-U-01:** Гибридная overlay-схема. Базовая карта — `data/cards/strike.tres`. Апгрейд — `data/cards/strike.upgrade.tres`, содержит ТОЛЬКО diff (изменённые поля: новые значения effects, новый description, опционально новый card_name). Имя файла = `<base_id>.upgrade.tres`.
- **D-U-02:** Сборка на буте, не в рантайме. `CardRegistry._ready()` сканирует `data/cards/`, для каждой base.tres ищет соответствующий `<id>.upgrade.tres`. Если найден — собирает вторую CardData в памяти (deep_duplicate базы + applying overlay diff), регистрирует с id = `<base_id>_plus`. `get_card("strike_plus")` работает идентично `get_card("strike")`.
- **D-U-03:** RunData.deck хранит обычные id-строки. После апгрейда в RestScene запись `"strike"` заменяется на `"strike_plus"` (никаких флагов, никаких Resource-объектов в save).
- **D-U-04:** Никакого runtime-мутирования CardData и никаких новых полей на CardData. Текущий контракт `deep_duplicate()` сохраняется.
- **D-U-05:** Overlay-файл может переопределять любое @export-поле CardData (cost, description, card_name) и заменять массив effects целиком. Частичный мерж массива effects НЕ поддерживается — overlay либо содержит effects (заменяет полностью), либо не содержит (наследует от базы).

### Rest Site взаимодействие (CARD-05)

- **D-R-01:** RestScene — full scene transition. Новый `GameState.Phase.REST` + `scenes/rest/rest_scene.tscn` + `scripts/scenes/rest_scene.gd`. Согласовано с паттерном ShopScene/RewardScene из Phase 4.
- **D-R-02:** Routing: `DungeonScene._handle_room_entry()` получает case `"rest"` → `GameState.transition_to(REST, "res://scenes/rest/rest_scene.tscn")`. Иконка `+` и зелёный цвет для rest уже есть в `ROOM_ICON_LABELS` / `ROOM_ICON_COLORS`.
- **D-R-03:** RestScene показывает список карт деки (Button-ряды как `_show_deck_list_for_removal` в shop_scene.gd), но только апгрейдабельные (т.е. base id, для которого зарегистрирован `<id>_plus`). Уже апгрейднутые карты (`_plus` суффикс) — disabled или скрыты.
- **D-R-04:** Skip разрешён («Leave» кнопка возвращает в DungeonScene без апгрейда). Игрок может выйти и без выбора.
- **D-R-05:** Апгрейд однократный на карту. Если в деке две `strike` — апгрейдится только одна (первая erase, append `strike_plus`).
- **D-R-06:** Rest-комната считается cleared после выбора (включая skip): DungeonScene.cleared_rooms обновляется так же, как для combat/shop. Повторный заход не предлагает апгрейд снова.

### Pick-rate logging и баланс

- **D-B-01:** Новый автолоуд `RunStats` (`scripts/autoloads/RunStats.gd`, 8-й автолоуд). Подписывается в `_ready()` на `Events.card_played(card_data)`. Считает `plays_per_card: Dictionary[String, int]` за текущий ран.
- **D-B-02:** При окончании рана (`Events.player_died` или successful clear) — RunStats сливает текущие счётчики в `user://card_stats.json` (накопительно по всем ранам). Формат: `{ "totals": { "strike": 124, "strike_plus": 33, ... }, "runs_recorded": 7 }`. Reset in-memory counters происходит в `RunData.reset_for_new_run()`.
- **D-B-03:** Балансовый порог success criteria #3: «no single card dominates» = **ни одна карта не >40% от суммы totals**. Проверяется вручную через чтение `user://card_stats.json` в конце Phase 5; если карта зашкаливает — её цифры режутся в .tres / .upgrade.tres.
- **D-B-04:** Балансовый пасс в Phase 5 — это `tune existing 8 base cards + 8 upgrade variants` через дизайн-суждение (StS-like cost/effect эвристики). Логгер делает данные для будущих туров баланса (Phase 8 polish). В Phase 5 не требуется живых playtest-данных — порог 40% применяется к тому что есть после dev-плейтестов.

### Контент апгрейдов

- **D-C-01:** Все 8 существующих базовых карт получают `.upgrade.tres`: strike, defend, fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off. Итого +8 файлов в `data/cards/`.
- **D-C-02:** Дизайн апгрейдов на усмотрение Claude в рамках StS-like эвристик: damage-карты +30-50% урона, block-карты +30-50% блока, multi-effect (iron_wave) — оба числа подняты, либо снижение стоимости (cost: 1 → 0). Конкретные значения — в RESEARCH/PLAN.
- **D-C-03:** Стартовая дека (strike, defend) обязательно апгрейдабельна — иначе rest-сайт первого этажа бесполезен.

### Claude's Discretion

- Конкретные значения апгрейдов (damage, block, cost) — Claude balances per StS conventions в плане.
- Layout RestScene (расположение списка деки, размер Buttons, цвет «недоступных» рядов) — programmer art на уровне ShopScene.
- Алгоритм мерджа base+overlay в CardRegistry (точные имена внутренних helper-методов, как избежать circular references) — Claude.
- Точные имена JSON-полей в `card_stats.json` (totals vs counts, runs_recorded vs runs_count) — Claude.
- Структура GUT-тестов для CardRegistry overlay-сборки и RunStats аккумуляции — Claude.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture & Project
- `CLAUDE.md` — §Scene Architecture (Resource-for-data / Scene-for-view), §Card System Patterns (CardData / CardEffect / deep_duplicate contract), §Recommended Folder Structure.
- `.planning/PROJECT.md` — Core value loop and v1 scope (1 class, 20-30 cards).
- `.planning/STATE.md` — «Card upgrade storage» open question — resolved here as D-U-01..05.

### Phase History (CONTEXT, ranked by relevance)
- `.planning/phases/04-economy-and-relics/04-CONTEXT.md` — ShopScene + RewardScene pattern (full scene transitions, `GameState.transition_to(...)`), reusable `card_ui.tscn`, deferred items (card-tier system, removal price scaling) — both deferred to Phase 5/8 here.
- `.planning/phases/02-card-combat-sandbox/02-CONTEXT.md` — CardEffect.apply(context) pattern; how upgrade values translate into effect amounts.
- `.planning/phases/01-foundation/01-CONTEXT.md` — Six-autoload contract (Events, GameState, RunData, MetaData, SaveManager + Phase 4’s RelicRegistry) — Phase 5 adds RunStats (8th).

### Requirements
- `.planning/REQUIREMENTS.md` §Cards — CARD-05 (upgrade at rest), CARD-06 (removal at shop — Phase-4-shipped, verification only).
- `.planning/ROADMAP.md` §Phase 5 — goal + 3 success criteria (rest upgrade, shop removal still working, no-card-dominates pick-rate).

### Existing Code (Phase 4 outputs that Phase 5 depends on)
- `scripts/autoloads/CardRegistry.gd` — entrypoint for D-U-02 overlay assembly (extend `_ready()` to scan for `.upgrade.tres`).
- `scripts/autoloads/RunData.gd` — `deck`, `cleared_rooms`, `reset_for_new_run()`; RunStats hooks into reset.
- `scripts/autoloads/Events.gd` — `card_played(card_data)` signal exists; RunStats subscribes here.
- `scripts/autoloads/GameState.gd` — `Phase` enum needs `REST` value (mirrors `SHOP` / `REWARD` additions in Phase 4).
- `scripts/resources/card_data.gd` — CardData @export schema (D-U-04 forbids new fields).
- `data/cards/strike.tres`, `data/cards/iron_wave.tres` — templates for overlay file format (.upgrade.tres mirrors structure with subset of fields).
- `scenes/shop/shop_scene.gd` — `_show_deck_list_for_removal()` is the analog UI pattern for RestScene deck-pick list. Also: confirmation that CARD-06 is already wired (`_on_remove_button_pressed` + `_on_removal_card_selected`).
- `scenes/shop/shop_scene.tscn` — layout template for RestScene (Credits/error labels + leave button structure).
- `scenes/reward/` — second scene-transition reference for RestScene shape.
- `scenes/dungeon/dungeon_scene.gd` — `ROOM_ICON_LABELS["rest"] = "+"` already declared; `_handle_room_entry()` needs new `"rest"` case (D-R-02).
- `scenes/combat/combat_scene.gd:303-304` — confirms `Events.card_played.emit(card_data)` is fired on every play; RunStats hooks here.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/autoloads/CardRegistry.gd` — extend `_ready()` to scan `.upgrade.tres` alongside base loading; `register_card()` works as-is for derived `_plus` cards.
- `scenes/shop/shop_scene.gd:_show_deck_list_for_removal()` — almost identical UI need (list deck cards as Buttons, click to apply mutation). Pattern can be cloned for RestScene.
- `scenes/shop/shop_scene.tscn` — programmer-art layout (CreditsLabel, ErrorLabel, LeaveButton) usable as template for RestScene; remove credits and section panels not needed for free-upgrade rest.
- `scenes/combat/card_ui.tscn` — already used in ShopScene/RewardScene for displaying cards; can render an apgraded preview if RestScene shows a before/after.
- `data/cards/strike.tres` — template for `.upgrade.tres` structure: same `[gd_resource]` + `[ext_resource Script]` + sub_resource effects + `[resource]` block, but with only diff fields populated.

### Established Patterns
- Resources hold data, Scenes hold presentation — `.upgrade.tres` is pure data (Resource), RestScene is pure UI (.tscn).
- IDs only in `RunData.deck` (never Resource objects). Apgrade = swap string `"strike"` → `"strike_plus"`. Save/load Phase 6 не ломается.
- Все scene transitions через `GameState.transition_to()`.
- `deep_duplicate()` контракт сохраняется: при инициализации `_plus` варианта в CardRegistry мы один раз deep-duplicate базы + apply diff, дальше `_plus` живёт как самостоятельный singleton как любая базовая карта.
- Каждый автолоуд без логики (Phase 1 D); RunStats только агрегирует — никаких side-effects в гейм-стейт.

### Integration Points
- `CardRegistry._ready()` (extended) — overlay assembly happens here; downstream `get_card(id)` callers (CombatScene, ShopScene, RestScene, RewardScene, RelicRegistry, GUT tests) видят `_plus` карты как обычные.
- `DungeonScene._handle_room_entry()` — добавить `"rest"` → `GameState.transition_to(REST, "res://scenes/rest/rest_scene.tscn")`. CR-01 storage `GameState.pending_room_type` уже есть.
- `RunStats` (новый автолоуд) → `Events.card_played` (existing signal, fires in `scenes/combat/combat_scene.gd:304`).
- `RunData.reset_for_new_run()` → вызывает `RunStats.reset_run_counters()`.
- `RestScene` → `RunData.deck` (mutation: erase base id, append `_plus` id, save через GameState/SaveManager если save в Phase 6 уже подключен).
- При смерти/победе (`Events.player_died` или success transition) — RunStats.flush_to_disk(): merge `plays_per_card` в существующий `user://card_stats.json`.

</code_context>

<specifics>
## Specific Ideas

- `.upgrade.tres` пример для strike: id остаётся «strike» в overlay (CardRegistry знает что это overlay для strike), description=«Deal 9 damage.», effects содержит один DamageEffect с amount=9. Card_name можно оставить пустым (наследуется) или указать «Strike+» для маркировки в UI.
- Public ID для апгрейдов: суффикс `_plus` (НЕ `:upgraded`, НЕ `_2`, НЕ `_plus_plus`). Это плотно вписывается в существующий snake_case naming.
- RestScene UI: вверху Label «Choose a card to upgrade»; ниже VBox со Button-рядами «[card_name]  [cost] cr  ·  [description]  →  [upgraded_description]». Disabled-ряды для уже апгрейднутых карт показывают только текущее состояние без стрелки. Внизу «Leave» button (skip).
- Карта апгрейдится одна, тут же сцена закрывается через `GameState.transition_to(DUNGEON, ...)`.
- RunStats JSON формат: `{ "totals": { "strike": 124, "strike_plus": 33, "defend": 88 }, "runs_recorded": 7, "last_updated": "2026-05-19T14:30:00Z" }`. Schema-v1; в Phase 6 SaveManager может прочитать тот же файл для unlock-логики если надо.
- Балансовая шпаргалка (для планировщика): strike 6→9 dmg, defend 5→8 block, fireball 8→11 dmg (cost?), quick_slash 3→5 dmg cost 0→0, heavy_blow 14→18 dmg, iron_wave 4/4→5/5 или cost 1→0, body_slam — отдельный кейс (зависит от effect), shrug_it_off — +block scale. Конкретика — в плане.
- GUT тесты: (1) CardRegistry собирает strike_plus с правильными значениями; (2) RestScene заменяет один экземпляр строки в deck; (3) skip не мутирует deck; (4) RunStats увеличивает счётчик на card_played; (5) flush_to_disk пишет валидный JSON.

</specifics>

<deferred>
## Deferred Ideas

- **Повторные апгрейды (strike_plus → strike_plus_plus)** — Phase 8 polish или v2.
- **Rest + Heal опция** — отложено в Phase 8 если играбельность потребует.
- **Pick-rate UI на death screen** — Phase 6/7 (UI shell + death screen).
- **Card tier/rarity для весов в reward/shop пуле** — Phase 8 balance.
- **Shop removal price scaling** — Phase 8 balance.
- **Lore-текст для апгрейднутых карт (flavor)** — Phase 8 content pass.
- **Драг-н-дроп deck viewer переупорядочивание** — Phase 8 polish.

</deferred>

---

*Phase: 5-Card-Upgrades-and-Balance*
*Context gathered: 2026-05-19*
