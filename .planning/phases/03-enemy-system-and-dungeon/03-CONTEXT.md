# Phase 3: Enemy System and Dungeon - Context

**Gathered:** 2026-05-18
**Status:** Ready for planning

<domain>
## Phase Boundary

Трёхэтажный BSP-данжеон с тайловым перемещением (вид сверху), туманом войны и иконками комнат; 5+ типов врагов с фиксированными intent-циклами и финальный босс с конфигурируемыми HP-фазовыми переходами подключены к существующей CombatScene из Phase 2.

</domain>

<decisions>
## Implementation Decisions

### Навигация по данжеону (DUNG-06)
- **D-01:** Вход в комнату триггерится **любым тайлом**, помеченным как room. Никакого отдельного «центрального тайла» или дверного проёма — шаг на тайл комнаты = активация.
- **D-02:** Тайлы коридоров остаются видимыми после прохождения (стандарт). Туман распространяется только на неисследованные зоны.

### Fog of War + иконки комнат (DUNG-03, DUNG-04)
- **D-03:** **Гибрид «силуэт + ?»**. Контуры (силуэты) всех комнат этажа видны со старта — игрок знает структуру. Тип комнаты скрыт знаком «?».
- **D-04:** Иконка типа (combat / shop / rest / boss) раскрывается **в радиусе ≈4–5 тайлов** (Manhattan distance) от игрока. Константа `REVEAL_RADIUS` в DungeonScene — легко тюнится.
- **D-05:** Содержимое внутри комнаты (враги, предметы) не видно до входа.

### UI этажа (UI-03)
- **D-06:** Нет мини-карты. Игрок ориентируется через **прокрутку камеры** (Camera2D следует за игроком). Все 15–20 комнат доступны за счёт скролла. Можно добавить мини-карту в Phase 7/8 при необходимости.

### Размер и состав этажа (DUNG-02)
- **D-07:** **15–20 комнат** на этаж (BSP-параметр — конфигурируется через константу `ROOM_COUNT_RANGE`). Три этажа: floor 3 заканчивается boss-комнатой.

### ИИ обычных врагов (COMB-08)
- **D-08:** Все обычные враги используют **фиксированный intent-цикл** (как stub в Phase 2): `intent_cycle: Array` в EnemyData, индекс продвигается каждый ход, циклится. Предсказуемость — фича: игрок учится паттернам.
- **D-09:** Семь типов интентов для 5+ архетипов врагов:
  - Унаследованные из Phase 2: `attack` (X dmg), `block` (X shield self), `weakness` (+N weakness player)
  - Новые в Phase 3: `vulnerability` (+N vulnerability player), `strength_buff` (+N strength self), `multi_attack` (hits × dmg), `attack_and_block` (X dmg + Y shield self)
- **D-10:** Минимум 5 уникальных типов врагов, каждый с узнаваемым паттерном (например: «агрессор» — attack/multi_attack/attack; «защитник» — block/attack_and_block/block; «дебаффер» — weakness/vulnerability/attack и т.д.). Конкретные архетипы и значения HP/урона — на усмотрение планировщика.

### Финальный босс (COMB-09)
- **D-11:** EnemyData для боссов расширяется полем `phases: Array[Dictionary]`, каждая фаза: `{ "cycle": Array, "hp_threshold": float }`. Обычные враги не используют поле `phases` (оно пустое / null). Механика: при HP ≤ threshold → переход на следующую фазу, сброс индекса цикла + один **telegraph-ход** (специальный интент-тип `telegraph`, нулевой урон, визуальная анимация/текст «Rage!»).
- **D-12:** Финальный босс v1 — **2 фазы** (порог 50%), но схема поддерживает 3, 5 и любое количество фаз без изменений кода.
- **D-13:** boss_room на floor 3 всегда единственная; победа над боссом → `Events.combat_ended(true)` → run_victory.

### Claude's Discretion
- Точный алгоритм BSP (разбиение, минимальный размер листа, число итераций) — на усмотрение планировщика. Минимум: комната ≥ 4×4 тайлов (ROADMAP Success Criterion 1), нет изолированных комнат.
- Размер тайла (рекомендация: 32×32 px) и параметры Camera2D (smoothing, limits) — на усмотрение.
- Распределение типов комнат (~60% combat, 1–2 shop, 1–2 rest, 1 boss) — на усмотрение.
- Конкретные HP, урон, циклы 5+ архетипов — баланс на усмотрение планировщика.
- Смежная тайловая память (какие corridor-тайлы были пройдены) — стандартный подход (Dictionary visited_tiles).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture Decisions
- `CLAUDE.md` — Primary architecture reference. Особенно важны разделы: §Scene Architecture (Resource vs Scene), §Dungeon Generation (BSP approach), §Dungeon Map Navigation (Dream Quest Style), §TileMapLayer (Not TileMap), §Do Not Over-Engineer the Enemy AI.
- `.planning/phases/01-foundation/01-CONTEXT.md` — Зафиксированные решения Phase 1: 6 autoloads, Events-сигналы (room_entered, combat_ended, player_died), GameState.Phase enum, RunData (hp, floor, dungeon_seed), схема сохранений. Всё остаётся неизменным.
- `.planning/phases/02-card-combat-sandbox/02-CONTEXT.md` — CombatScene FSM, EnemyData (enemy_name, max_hp, intent_cycle), intent-типы Phase 2 (attack/block/weakness). Phase 3 расширяет, не меняет существующее.

### Requirements
- `.planning/REQUIREMENTS.md` §Combat — COMB-08, COMB-09: 5+ врагов + финальный босс.
- `.planning/REQUIREMENTS.md` §Dungeon — DUNG-01 — DUNG-06: все требования данжеона.
- `.planning/REQUIREMENTS.md` §UI/UX — UI-03: экран данжеона с тайловой картой.
- `.planning/ROADMAP.md` §Phase 3: Enemy System and Dungeon — цель, success criteria (6 пунктов).

### Key Patterns (в CLAUDE.md)
- `CLAUDE.md` §Dungeon Generation — BSP approach: разбиение, комнаты, коридоры, TileMapLayer.
- `CLAUDE.md` §TileMapLayer (Not TileMap) — обязательно использовать TileMapLayer.
- `CLAUDE.md` §Do Not Over-Engineer the Enemy AI — `choose_intent()` per enemy type, no behavior tree.
- `CLAUDE.md` §Scene Architecture — EnemyData и будущий DungeonData = Resources; DungeonScene = Scene.

### Existing Code (Phase 2 outputs)
- `scripts/resources/enemy_data.gd` — EnemyData Resource (enemy_name, max_hp, intent_cycle). Phase 3 расширяет этот файл полем `phases`.
- `scripts/autoloads/Events.gd` — `room_entered(room_id, room_type)` сигнал уже объявлен в Phase 1 — DungeonScene emit'ит его при входе в комнату.
- `scripts/autoloads/GameState.gd` — `Phase.DUNGEON` и `Phase.COMBAT` enum-значения уже определены.
- `scripts/autoloads/RunData.gd` — поля `floor` и `dungeon_seed` уже определены.
- `scenes/combat/combat_scene.gd` — полный FSM-цикл Phase 2. Phase 3 передаёт EnemyData через `@export var enemy_data` перед сменой сцены.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/resources/enemy_data.gd` — EnemyData с `intent_cycle: Array`. Phase 3 добавляет поле `phases: Array` для multi-phase boss, обратная совместимость сохраняется (пустой массив = обычный враг).
- `scripts/combat_logic.gd` — вся логика damage/status calculation. Phase 3 добавляет обработку intent-типов: `vulnerability`, `strength_buff`, `multi_attack`, `attack_and_block`.
- `scenes/combat/combat_scene.gd` — FSM боя подключает EnemyData через `@export var enemy_data`. При входе в combat-room DungeonScene передаёт нужный EnemyData и вызывает `GameState.transition_to(Phase.COMBAT, path)`.
- `scripts/autoloads/RunData.gd` — `dungeon_seed` используется для детерминированной генерации BSP. Floor-specific seeds: `dungeon_seed + floor_number` (на усмотрение планировщика).

### Established Patterns
- Resources hold data, Scenes hold presentation — DungeonData (если нужен) как Resource; DungeonScene как Scene с TileMapLayer.
- EnemyData .tres файлы для каждого типа врага (5+ штук) — один файл на тип, как `data/cards/strike.tres`.
- Все переходы сцен через `GameState.transition_to()`.
- `Events.room_entered(room_id, room_type)` emit'ится при входе в комнату до инициации room-логики.

### Integration Points
- DungeonScene → CombatScene: передать EnemyData через GameState/RunData или напрямую при смене сцены. Pattern: GameState хранит `pending_enemy: EnemyData` перед переходом.
- После боя: `Events.combat_ended(victory)` → DungeonScene получает сигнал и возобновляет управление (или переход на victory screen если boss).
- Floor transition: `Events.room_entered(stair_id, "staircase")` → RunData.floor += 1, новая BSP генерация через тот же dungeon_seed + floor.

</code_context>

<specifics>
## Specific Ideas

- CLAUDE.md §Dungeon Generation содержит описание BSP-подхода — планировщик начинает оттуда.
- «Силуэт + ?» fog: в TileMapLayer можно использовать два слоя (floor_tiles, fog_overlay) или управлять visibility/modulate через GDScript. Конкретный подход — на усмотрение планировщика.
- telegraph-интент для босса: `{ "type": "telegraph", "value": 0, "message": "Rage!" }` — отображается как особая иконка, урон 0, но визуально сигнализирует о переходе фазы.
- EnemyData `phases` array format: `[ { "cycle": [...], "hp_threshold": 0.5 }, { "cycle": [...], "hp_threshold": 0.0 } ]`. Последний элемент = финальная фаза (threshold=0 = никогда не переключается дальше).
- Константы для тюнинга в DungeonScene: `ROOM_COUNT_RANGE = Vector2i(15, 20)`, `REVEAL_RADIUS = 5`.

</specifics>

<deferred>
## Deferred Ideas

- **Мини-карта** — явно отложена пользователем. Пересмотреть в Phase 7/8 если нужна навигация.
- **Полноэкранная карта (M-клавиша)** — обсуждалась, не выбрана. Добавить в Phase 7 как QOL если нужно.
- **Elite-комнаты** — не в scope Phase 3 (REQUIREMENTS.md v2: CONT-04). Если баланс потребует — отдельная фаза.
- **Event-комнаты** — REQUIREMENTS.md v2: CONT-03. После стабилизации механик.
- **Drag-and-drop карт** — отложено из Phase 2, не в scope Phase 3 (Phase 8 polish).

</deferred>

---

*Phase: 3-Enemy-System-and-Dungeon*
*Context gathered: 2026-05-18*
