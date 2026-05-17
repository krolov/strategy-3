# Phase 2: Card Combat Sandbox - Context

**Gathered:** 2026-05-17
**Status:** Ready for planning

<domain>
## Phase Boundary

Самодостаточный экран боя: игрок рисует карты из колоды, тратит энергию на их розыгрыш, а явный FSM ведёт смену ходов (PLAYER_TURN → CARD_RESOLVE → ENEMY_INTENT → ENEMY_TURN → STATUS_PHASE → обратно). Stub-враг реагирует по фиксированному паттерну. Данжеон в Phase 2 не нужен — только боевой цикл в изоляции, проверенный разработчиком на «интересность» до перехода к Phase 3.

</domain>

<decisions>
## Implementation Decisions

### Управление картами (COMB-04)
- **D-01:** Одиночный клик по карте сразу её разыгрывает — без drag-and-drop, без выбора цели. В Phase 2 единственный возможный «враг» всегда один, поэтому цель неоднозначной не бывает. Drag-and-drop отложен до Phase 8 (polish), если вообще нужен.
- **D-02:** Если у игрока не хватает энергии на карту — клик визуально отклоняется (например, карта подсвечивается красным и не разыгрывается). Никакого окна подтверждения.

### Тест-колода sandbox (CARD-02)
- **D-03:** Стартовая тест-колода Phase 2 — минимальная: **Strike ×5 и Defend ×4** (всего 9 карт). Достаточно для проверки draw/discard-цикла, энергетики и блока.
- **D-04:** Статус-эффекты COMB-07 (Strength, Weakness, Vulnerability, Block) реализуются через соответствующие `CardEffect`-подклассы. Чтобы тестировщик мог проверить статусы без дополнительных карт, интент-паттерн stub-врага включает Weakness — этого достаточно для базовой проверки механики. Если нужны карты-носители статусов (типа Ironclad, Weaken), они добавляются чуть позже в той же Phase 2 без изменений в декиконструкции.
- **D-05:** Количество карт в руке при розыгрыше: **5 карт в начале каждого хода** (стандарт жанра). Лимит руки не ограничен снизу: если в draw pile и discard pile меньше 5 карт — добирается сколько есть.

### Энергия (COMB-02)
- **D-06:** Базовая энергия игрока: **3 очка в начале каждого хода**. Неиспользованная энергия сгорает в конце хода (не накапливается). Значение хранится в RunData или в CombatScene-локальном поле — не в CardData.

### Stub-враг (COMB-06)
- **D-07:** Stub-враг имеет **2 intent-паттерна**, которые чередуются по ходам (ход 1 → атака, ход 2 → блок, ход 3 → атака, …):
  - **Атака**: наносит 6 урона игроку.
  - **Блок**: набирает 5 блока себе.
- **D-08:** Intent отображается над врагом до его хода (иконка + число). После выполнения интента intent-иконка пропадает и появляется новая для следующего хода.
- **D-09:** Stub-враг начинает с **HP = 40**. Этого достаточно для нескольких ходов боя с тест-колодой.

### Статус-эффекты (COMB-07)
- **D-10:** Четыре статус-эффекта реализуются как счётчики в Dictionary на каждой сущности (игрок/враг):
  - **Block** — поглощает урон, **сбрасывается в начале хода** сущности.
  - **Strength** — каждый удар наносит `+N` урона, где N = счётчик.
  - **Weakness** — урон атакующего ×0.75 (округление вниз).
  - **Vulnerability** — урон, получаемый целью ×1.5 (округление вверх).
- **D-11:** Применение статусов происходит в **STATUS_PHASE** (после ENEMY_TURN), а убывание счётчиков — тоже там. Block — исключение: сбрасывается в начале хода своей сущности.

### Критерий «fun gate» (Phase 2 success)
- **D-12:** Разработчик самостоятельно проходит **~5 боёв**. Если после них хочется сыграть ещё — Phase 2 считается прошедшей. Внешние плейтестеры не нужны.
- **D-13:** «Не хочется продолжать» = сигнал проблемы. В этом случае нужно исправить механику (скорее всего — баланс урона/блока/энергии) и пройти gate снова.

### Claude's Discretion
- Конкретная структура CombatScene.gd (сцена + скрипт или чисто GDScript-объект) — на усмотрение плановика.
- Визуальное оформление карт в руке (расположение, hover-анимация) — placeholder-уровень, Phase 8 финализирует.
- Имена конкретных CardEffect-подклассов (DamageEffect, BlockEffect и т.д.) — следовать соглашению из Phase 1.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture Decisions
- `CLAUDE.md` — Primary architecture reference. Особенно важны разделы: §Scene Architecture (Resource vs Scene), §Card System Patterns, §Battle State Machine, §Do Not Use `await` on Long-Lived Signals in Freed Nodes.
- `.planning/phases/01-foundation/01-CONTEXT.md` — Зафиксированные решения Phase 1: 6 autoloads, CardEffect.apply(context) сигнатура, Events-сигналы, схема сохранений. Все они остаются неизменными.

### Requirements
- `.planning/REQUIREMENTS.md` §Combat — COMB-01 — COMB-07: требования, которые реализует Phase 2.
- `.planning/REQUIREMENTS.md` §Cards — CARD-02: карта должна иметь name, cost, description, art.
- `.planning/REQUIREMENTS.md` §UI/UX — UI-02: экран combat с рукой, HP, энергией, статусами, интентом.
- `.planning/ROADMAP.md` §Phase 2: Card Combat Sandbox — цель, success criteria (5 пунктов).

### Key Patterns (в CLAUDE.md)
- `CLAUDE.md` §Battle State Machine — шаблон FSM с enum State.
- `CLAUDE.md` §CardData Resource + §EffectData Resource — паттерн apply(context).
- `CLAUDE.md` §Do Not Over-Engineer the Enemy AI — враг Phase 2 реализует `choose_intent()`, не behavior tree.
- `CLAUDE.md` §Do Not Use `await` on Long-Lived Signals in Freed Nodes — критично для CombatScene cleanup.

### Events API (из Phase 1)
- `scripts/autoloads/Events.gd` — Сигнал `card_played(card_data)` уже объявлен. CombatScene emit'ит его при розыгрыше карты.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/resources/card_data.gd` — CardData с полями id, card_name, cost, description, effects[], art. Готово, не менять сигнатуру.
- `scripts/resources/card_effect.gd` — CardEffect.apply(context) абстрактный базовый класс. Phase 2 добавляет: BlockEffect, StrengthEffect, WeaknessEffect, VulnerabilityEffect.
- `scripts/resources/effects/damage_effect.gd` — DamageEffect (amount: int) — рабочий пример. Переиспользовать как Strike-эффект.
- `scripts/autoloads/RunData.gd` — hp, max_hp, deck (Array[String]) уже определены. CombatScene читает RunData.deck, пересобирает колоду через CardRegistry.
- `scripts/autoloads/Events.gd` — card_played, combat_ended(victory), player_died уже объявлены.
- `scripts/autoloads/CardRegistry.gd` — get_card(id) возвращает CardData (или null в Phase 1). Phase 2 должна заполнить реестр тест-картами.

### Established Patterns
- Cards store data as Resources, UI scene binds to resource — не хранить UI-состояние в CardData.
- CardEffect.apply(context) сигнатура: `context = {"caster": Entity, "target": Entity}` — не менять.
- Все Scene transitions через GameState.transition_to() — даже переход combat → victory.
- IDs в сохранениях, ресурсы через CardRegistry — даже в Phase 2 (чтобы сохранение mid-run работало с Phase 6).

### Integration Points
- CombatScene подключается к Events.combat_ended(victory) и emit'ит его при победе/смерти.
- После завершения боя GameState.transition_to(Phase.DUNGEON, ...) — в Phase 2 это может быть просто рестарт CombatScene или экран «You Win / You Lose».
- RunData.hp обновляется в конце боя (дамаж, полученный за бой).

</code_context>

<specifics>
## Specific Ideas

- FSM реализуется как `enum State { PLAYER_TURN, CARD_RESOLVE, ENEMY_INTENT, ENEMY_TURN, STATUS_PHASE, COMBAT_END }` — точные имена зафиксированы в ROADMAP.md Success Criterion 1 и должны совпадать.
- CLAUDE.md §Battle State Machine содержит шаблонный GDScript-код FSM — плановик должен начать с него, не изобретать заново.
- Stub-враг — отдельный Resource (`EnemyData` или `StubEnemy`) с полями hp, max_hp, intent_cycle: Array[Dictionary]. Это заготовка под Phase 3, где появятся 5+ типов врагов.
- Placeholder-арт карт: цветной прямоугольник с именем карты как Label — достаточно для Phase 2. Pixel art в Phase 8.

</specifics>

<deferred>
## Deferred Ideas

- **Drag-and-drop управление картами** — обсуждалось, отложено. Клик достаточен для sandbox. Пересмотреть в Phase 8 (polish).
- **Дополнительные карты со статус-эффектами** (Ironclad, Weaken, Vulnerable) — минимальная колода Strike+Defend выбрана сознательно. Если статус-тестирование покажет проблемы — добавить карты в Phase 2 итеративно.
- **Внешние плейтестеры** — разработчик решил тестировать самостоятельно. Внешний плейтест актуален для Phase 8 или beta.
- **Phantom Camera для dungeon** — отложено до Phase 3 (CLAUDE.md Tier 2).

</deferred>

---

*Phase: 2-Card-Combat-Sandbox*
*Context gathered: 2026-05-17*
