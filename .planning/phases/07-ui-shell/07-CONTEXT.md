# Phase 7: UI Shell - Context

**Gathered:** 2026-05-20
**Status:** Ready for planning

<domain>
## Phase Boundary

Собрать два внешних экрана игры — главное меню и экран meta-прогрессии — поверх API, которое Phase 6 уже подготовил. Phase 7 это **чистая UI/wiring работа**: `.tscn` файлы + небольшие `.gd`-контроллеры, которые дёргают существующие методы. Новой gameplay-логики и новых autoload не добавляем (cap = 8 autoloads).

1. **Главное меню** (`scenes/main/main_scene.tscn` + `.gd` — расширяем существующее):
   - Три кнопки: **New Run**, **Continue**, **Progression**.
   - **Continue** — `disabled = not has_active_run()` (видна, но серая когда нет run.sav). Жмёт уже существующий `_on_continue_pressed()`.
   - **New Run** при наличии активного run.sav → `ConfirmationDialog` перед перезаписью; на confirmed → `RunData.reset_for_new_run()` + transition в DUNGEON.
   - **Progression** → transition на новый экран прогрессии.
   - Меню минималистичное: title + 3 кнопки. df-баланс и run_count на главном меню НЕ показываем (только на экране прогрессии).

2. **Экран meta-прогрессии** (новая сцена, UI-05):
   - `TabContainer` с 3 вкладками: **Cards / Relics / Buffs**.
   - Каждая вкладка — `ScrollContainer` → `VBox` со строками.
   - Сверху общий header-HBox: **[Back]** слева, **баланс `N df`** справа.
   - Показываем **только покупаемое**: вкладка Cards = 8 unlockable карт, Relics = 5 unlockable реликвий, Buffs = 5 баффов. Базовые 8 карт и 10 реликвий НЕ показываем.
   - Покупка карт/реликвий/баффов через `MetaData.unlock_card/unlock_relic/purchase_buff`.

**Out of scope:**
- Авторинг реальных effects + art + имён для 8 unlockable карт и 5 реликвий — Phase 8 (placeholder .tres из Phase 6 остаются).
- Pixel art / реальная графика — programmer art через Phase 7 (Labels + ColorRect + встроенные Control-узлы).
- Pick-rate / статистика забегов на экранах — v2 (QOL-02).
- Звук/анимации/transitions — Phase 8 polish.
- Логика начисления df, mid-run save, permadeath flow — всё реализовано в Phase 6, Phase 7 только читает/вызывает API.

</domain>

<decisions>
## Implementation Decisions

### Раскладка экрана прогрессии

- **D-L-01:** `TabContainer` с 3 вкладками — **Cards / Relics / Buffs**. Внутри каждой вкладки `ScrollContainer` → `VBox` со строками. (Не single-list, не три колонки.)
- **D-L-02:** Каждая вкладка показывает **только unlockable + баффы**, не базовый пул. Cards = 8 `unlockable_card_*`, Relics = 5 `unlockable_relic_*`, Buffs = 5 из `BUFF_CATALOG`. Базовые 8 карт / 10 реликвий не рендерим вообще — экран фокусируется на «что можно купить».
- **D-L-03:** Общий header сверху: HBox с `[Back]` слева и Label баланса `N df` справа. Под ним `TabContainer` + контент. (Не split top/bottom.)
- **D-L-04:** Строка элемента = одна HBox-строка: `name · description · cost · [Buy]`. Buffs берут реальные `description` из `MetaData.BUFF_CATALOG[id]["description"]`; для unlockable cards/relics description в v1 пустой/опускается (см. D-D-01).

### Отображение залоченных предметов

- **D-D-01:** Залоченная unlockable карта/реликвия в v1 показывается как `name "Unlockable Card N"/"Unlockable Relic N"` + `cost`, **без description** (никаких спойлеров эффектов). Имя — механическое; Phase 8 переименует placeholder .tres и допишет effects. Phase 7 НЕ читает «???» description для unlockables в строку. Cost берётся из `MetaData.UNLOCK_CARD_COSTS` / `UNLOCK_RELIC_COSTS` (30 / 60 df).
- **D-D-02:** После покупки (карта/реликвия/бафф разблокированы) строка **исчезает из списка** (queue_free/hide + перестроение вкладки). Список «что можно купить» всегда короткий. (Не остаётся серой с меткой Unlocked.)
- **D-D-03:** Когда во вкладке не осталось элементов (всё куплено) — центрированный Label `"Всё разблокировано!"` (не пустая вкладка).

### UX подтверждения перезаписи / главное меню

- **D-M-01:** Подтверждение New Run при активном run.sav — встроенный Godot `ConfirmationDialog` (узел в сцене меню, `popup_centered()` при клике; сигнал `confirmed` → reset + transition). Не кастомный Panel overlay.
- **D-M-02:** Кнопка Continue: **видна всегда, `disabled = not has_active_run()`** (серая когда нет рана). Соответствует формулировке ROADMAP «greyed out when no active run». Не скрываем полностью.
- **D-M-03:** Главное меню минималистичное: Title + New Run + Continue + Progression. df-баланс и run_count на главном меню НЕ показываем — только на экране прогрессии (через D-L-03 header).

### Поток покупки

- **D-B-01:** Клик [Buy] → **сразу покупаем без подтверждения** (вызов `MetaData.unlock_card/unlock_relic/purchase_buff`). Зеркалит паттерн ShopScene (покупка в данжеоне тоже без confirm). На успех — строка исчезает (D-D-02), баланс в header обновляется.
- **D-B-02:** Affordability: кнопка `Buy.disabled = not MetaData.can_afford(cost)`. Пересчёт всех строк после каждой покупки (баланс упал → часть кнопок дизейблится). Зеркалит паттерн ShopScene.

### Claude's Discretion

- Точные размеры/отступы/font sizes/цвета — programmer art в духе ShopScene/RewardScene/RunSummaryScene.
- Имя и путь файла нового экрана прогрессии (suggested: `scenes/progression/progression_scene.tscn` + `scripts/scenes/progression_scene.gd` или по образцу остальных сцен) — на усмотрение планировщика.
- Способ перестроения вкладки после покупки (полный rebuild VBox vs queue_free конкретной строки) — Claude выбирает простейший корректный.
- Текст заголовка ConfirmationDialog и подпись (например «Active run will be lost. Start new run?») — на усмотрение Claude.
- Порядок кнопок в меню и текст Title — programmer art.
- Нужен ли отдельный `GameState.Phase` для PROGRESSION/MENU экрана или transition по scene_path без новой фазы — на усмотрение планировщика (см. R-01).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture & Project
- `CLAUDE.md` — §Scene Architecture (Resources hold data / Scenes hold presentation), §Autoload Singletons (только 8, не добавлять), §Save/Load.
- `.planning/PROJECT.md` — Core value loop (run → death → meta → new run); meta-progression как мотиватор реранов.
- `.planning/STATE.md` — Phase 6 закрыт; 3 deferred manual UAT остаются для v1.0 sign-off (Phase 7 не затрагивает).

### Phase History (CONTEXT, ranked by relevance)
- `.planning/phases/06-meta-progression-and-save-load/06-CONTEXT.md` — **критически важен**. Phase 6 подготовил весь API, который Phase 7 рендерит: `MetaData` mutation API + cost constants + `BUFF_CATALOG`; `main_scene.has_active_run()` + `_on_continue_pressed()` + `_resolve_continue_routing()`; `_on_new_game_pressed()` (Phase 7 добавляет confirm). См. секции D-U-05, D-B-04, D-R-03..06, D-S-04.
- `.planning/phases/04-economy-and-relics/04-CONTEXT.md` — ShopScene паттерн покупки (guard→deduct→persist, без confirm, disabled при нехватке валюты) — образец для D-B-01/D-B-02; scene transition через `GameState.transition_to()`.

### Requirements
- `.planning/REQUIREMENTS.md` §UI/UX — **UI-01** (главное меню: New Run / Continue / Progression), **UI-05** (экран meta-прогрессии: что разблокировано / что доступно).
- `.planning/ROADMAP.md` §Phase 7 — goal + 3 success criteria: (1) меню с 3 кнопками + Continue greyed когда нет run.sav; (2) New Run при активном ране → confirm; (3) экран прогрессии группирует locked/unlocked, показывает df-баланс, позволяет покупку.

### Existing Code (Phase 6 outputs Phase 7 wires to)
- `scenes/main/main_scene.gd` — уже есть `has_active_run()`, `_resolve_continue_routing()`, `_on_continue_pressed()`, `_on_new_game_pressed()`. Phase 7 добавляет Continue/Progression кнопки в `.tscn`, wiring, ConfirmationDialog в `_on_new_game_pressed()`.
- `scenes/main/main_scene.tscn` — текущая раскладка: CanvasLayer → Background + VBox(Title, Spacer, NewGameButton). Phase 7 добавляет Continue + Progression кнопки.
- `scripts/autoloads/MetaData.gd` — `data_fragments`, `can_afford(cost)`, `unlock_card(id)`, `unlock_relic(id)`, `purchase_buff(buff_id)` (все → bool), константы `UNLOCK_CARD_COSTS` (30 df ×8), `UNLOCK_RELIC_COSTS` (60 df ×5), `BUFF_CATALOG` (100 df ×5, с `description`/`cost`).
- `scripts/autoloads/GameState.gd` — `transition_to(phase, scene_path)`; `Phase` enum (есть MAIN_MENU). Проверить нужен ли PROGRESSION enum (R-01).
- `scripts/autoloads/CardRegistry.gd` / `RelicRegistry.gd` — `get_unlocked_pool()` + регистрация placeholder unlockable IDs (`unlockable_card_01..08`, `unlockable_relic_01..05`). Имена placeholder .tres = «???» в Phase 6.
- `scenes/shop/shop_scene.tscn` + `.gd` — образец purchase-row UI (Label + Buy button + disabled при нехватке валюты).
- `scenes/run_summary/run_summary_scene.tscn` — образец «Return to Main Menu» кнопки + programmer-art layout (создан в Phase 6).

### External References
- `https://docs.godotengine.org/en/stable/classes/class_confirmationdialog.html` — Godot ConfirmationDialog API (D-M-01).
- `https://docs.godotengine.org/en/stable/classes/class_tabcontainer.html` — TabContainer (D-L-01).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scenes/main/main_scene.gd` — вся Continue-логика уже написана (Phase 6 D-R-03..06). Phase 7 только рисует виджеты и подключает сигналы.
- `scripts/autoloads/MetaData.gd` — полный API покупки + cost-константы готовы; экран прогрессии итерирует по `UNLOCK_CARD_COSTS` / `UNLOCK_RELIC_COSTS` / `BUFF_CATALOG` keys и фильтрует уже разблокированные через `unlocked_cards`/`unlocked_relics`/`permanent_buffs`.
- `scenes/shop/shop_scene.tscn` + `.gd` — почти 1:1 паттерн для строки прогрессии (Label + Buy + disabled). Адаптировать под TabContainer.
- `scenes/run_summary/run_summary_scene.tscn` — паттерн scene-transition назад в MAIN_MENU + programmer art Labels.

### Established Patterns
- Все scene transitions через `GameState.transition_to(phase, path)` — и New Run, и Continue, и Progression, и Back следуют контракту.
- Resources hold data / Scenes hold presentation — progression screen чистый UI; данные из `MetaData` (Resource-backed autoload).
- Покупка = guard (`can_afford`) → mutate (`unlock_*`/`purchase_buff`) → persist (внутри метода `save_meta`) — UI не пишет save сам.
- `MetaData.unlocked_cards/unlocked_relics` = `Array[String]`; `permanent_buffs` = `Dictionary{id: true}` — для фильтра «показать только не купленное».
- 8 autoloads — не добавляем 9-й. Progression screen — обычная сцена со скриптом, не autoload.

### Integration Points
- `main_scene.tscn` VBox — добавить Continue + Progression Button; `_ready()` ставит `Continue.disabled = not has_active_run()`.
- `main_scene._on_new_game_pressed()` — обернуть в проверку `has_active_run()`: если true → `ConfirmationDialog.popup_centered()`; confirmed → текущая reset+transition логика.
- Новая progression scene `_ready()` — построить 3 вкладки, заполнить строки из MetaData каталогов, подключить Buy-сигналы; header показывает `data_fragments`.
- Buy handler → `MetaData.unlock_*`/`purchase_buff` → on true: убрать строку, обновить df-Label, пересчитать `disabled` всех Buy-кнопок.

### Risk Points
- **R-01:** Новый экран прогрессии — нужен ли отдельный `GameState.Phase` enum (PROGRESSION)? Если `transition_to` логирует/сохраняет по фазе — добавление enum может затронуть mid-run save trigger (Phase 6 D-R-01 сохраняет только в DUNGEON/COMBAT/SHOP/REWARD/REST). PROGRESSION/MAIN_MENU НЕ должны триггерить save_run. Планировщик: либо использовать MAIN_MENU фазу для progression screen, либо новый enum, явно исключённый из save-триггера.
- **R-02:** После покупки нужно пересчитать `disabled` у ВСЕХ оставшихся Buy-кнопок (баланс упал), не только у купленной строки. Иначе игрок видит активные кнопки на недоступные теперь покупки.
- **R-03:** Continue restore при `last_phase == COMBAT` падает обратно в DUNGEON (Phase 6 D-R-05 known limitation) — Phase 7 не чинит, просто wiring к существующему `_on_continue_pressed()`. Не регрессировать эту логику.
- **R-04:** Placeholder unlockable .tres имеют name «???» — D-D-01 решает НЕ показывать это поле, а синтезировать «Unlockable Card N». Не подтягивать «???» в UI чтобы не выглядело как баг.

</code_context>

<specifics>
## Specific Ideas

- Раскладка progression screen:
  ```
  [Back]                              Data Fragments: 120 df
  ┌─[ Cards ]─[ Relics ]─[ Buffs ]──────────────────┐
  │  Unlockable Card 1        30 df        [Buy]      │
  │  Unlockable Card 2        30 df        [Buy]      │   ← scroll
  │  ...                                              │
  └───────────────────────────────────────────────────┘
  ```
- Вкладка Buffs строка: `+2 Max HP        100 df    [Buy]` (description из BUFF_CATALOG).
- Главное меню:
  ```
        Dream Quest
       [  New Run     ]
       [  Continue    ]   ← disabled/серая когда нет run.sav
       [  Progression ]
  ```
- ConfirmationDialog text: что-то вроде «Active run will be lost. Start a new run?» (Claude финализирует).
- Empty-state вкладки: центрированный Label «Всё разблокировано!».
- Цвет/dim disabled Buy — стандартный Godot disabled state, programmer art.

</specifics>

<deferred>
## Deferred Ideas

- **Реальные имена/описания/effects/art** для 8 unlockable карт и 5 реликвий — Phase 8 (CARD-01). Phase 7 показывает «Unlockable Card N».
- **Confirm-диалог перед покупкой** unlock/buff — отклонён для v1 (instant buy, D-B-01); можно добавить в polish если будут жалобы на мисклики.
- **Серый «✓ Unlocked» вид** вместо скрытия купленных — отклонён (D-D-02 прячет); вариант для v2 если захочется показывать прогресс-коллекцию.
- **df-баланс / run_count на главном меню** — отклонено для минимализма (D-M-03); возможный polish.
- **Статистика забегов / pick-rate визуализация** на экранах — v2 (QOL-02).
- **Анимации/transitions/звук** на меню и экране прогрессии — Phase 8 polish (AUD/visual).
- **Три-колоночная или single-scroll раскладка** прогрессии — отклонены в пользу TabContainer (D-L-01).

</deferred>

---

*Phase: 7-UI-Shell*
*Context gathered: 2026-05-20*
