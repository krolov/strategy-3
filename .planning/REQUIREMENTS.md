# Requirements: Dream Quest Modern Clone

**Defined:** 2026-05-17
**Core Value:** Затягивающий цикл «исследование лабиринта → сбор карт → победа боссов» с permadeath и meta-progression, который мотивирует начать новый забег сразу после смерти.

## v1 Requirements

### Foundation (Проект / Архитектура)

- [ ] **FOUN-01**: Autoload-структура проекта: Events (signal bus), RunState, MetaProgress, CardRegistry
- [ ] **FOUN-02**: CardData — Resource-подкласс с полями cost, effects, art; `deep_duplicate()` хелпер при добавлении в деку
- [ ] **FOUN-03**: CardEffect — абстрактный Resource-подкласс с методом `apply(context)`, каждый эффект — отдельный файл
- [ ] **FOUN-04**: Сохранение meta-прогресса между сессиями (два файла: `meta.save` постоянный, `run.save` пер-ран)
- [ ] **FOUN-05**: TileMapLayer (не TileMap) для тайловых карт

### Combat (Боевая система)

- [ ] **COMB-01**: Пошаговый бой: ход игрока → ход врага, явный FSM с состояниями
- [ ] **COMB-02**: Энергия/мана — восполняется в начале каждого хода, карты стоят энергию
- [ ] **COMB-03**: Draw/Discard цикл: рука, колода, сброс; при пустой колоде — перетасовать сброс
- [ ] **COMB-04**: Игрок может разыгрывать карты из руки в свой ход (перетаскивание или клик)
- [ ] **COMB-05**: Блок/щит — поглощает урон, сбрасывается в начале хода
- [x] **COMB-06**: Враг показывает намерение на текущий ход (иконка + значение: удар, блок, дебафф)
- [ ] **COMB-07**: 4 базовых статус-эффекта: Слабость, Уязвимость, Сила, Блок (стекаются счётчиком)
- [ ] **COMB-08**: Враги в v1: не менее 5 уникальных типов с разными паттернами намерений
- [x] **COMB-09**: Финальный босс на каждом третьем этаже с уникальным паттерном атак

### Cards (Карты)

- [ ] **CARD-01**: 20–30 уникальных карт для стартового класса в v1
- [ ] **CARD-02**: Каждая карта имеет: название, стоимость энергии, описание эффекта, пиксельный арт
- [ ] **CARD-03**: После победы в бою игрок выбирает 1 из 3 предложенных карт (RewardScene)
- [ ] **CARD-04**: Карты также можно подобрать в комнатах данжеона (дроп-лут в определённых комнатах)
- [ ] **CARD-05**: Каждая карта имеет улучшенную версию; апгрейд доступен на rest site
- [ ] **CARD-06**: Карту можно удалить из деки в магазине за золото

### Dungeon (Данжеон)

- [ ] **DUNG-01**: BSP процедурная генерация данжеона — комнаты + коридоры, тайловая карта
- [ ] **DUNG-02**: 3 этажа на забег, каждый — отдельная генерация; финальный босс на 3-м
- [ ] **DUNG-03**: Туман войны — неисследованные комнаты скрыты до посещения
- [x] **DUNG-04**: Иконки типов комнат видны до входа (бой, магазин, отдых, босс)
- [x] **DUNG-05**: Типы комнат: боевая, магазин, rest site, босс; переход на следующий этаж через лестницу/портал
- [ ] **DUNG-06**: Игрок перемещается по данжеону тайл-за-тайлом (вид сверху)

### Economy (Экономика)

- [ ] **ECON-01**: Враги дропают золото после смерти
- [ ] **ECON-02**: Магазин: продаёт карты (выбор из 3–4) и реликвии (1–2) за золото
- [ ] **ECON-03**: Магазин: услуга удаления карты из деки за золото

### Relics (Реликвии)

- [ ] **RELI-01**: Реликвии — пассивные предметы с уникальными эффектами, подбираются в данжеоне или покупаются
- [ ] **RELI-02**: Не менее 10 уникальных реликвий в v1
- [ ] **RELI-03**: Реликвии отображаются в UI во время забега (иконки с тултипами)

### Meta-Progression (Прогрессия)

- [x] **META-01**: Permadeath — при смерти забег заканчивается, прогресс внутри забега сбрасывается
- [x] **META-02**: Между забегами разблокируются новые карты (расширяют пул карт в будущих забегах)
- [x] **META-03**: Между забегами разблокируются новые реликвии (расширяют доступный пул)
- [x] **META-04**: Постоянные баффы (очень скромные: +2 макс HP, +1 золото старт) — не более 3–5 штук в v1
- [x] **META-05**: Валюта meta-прогрессии зарабатывается за забеги (за этажи, победы над боссами)
- [x] **META-06**: Экран смерти — показывает этаж, колоду, количество убитых врагов, заработанную meta-валюту

### UI/UX

- [x] **UI-01**: Главное меню: «Новый забег», «Продолжить» (если есть активный ран), «Прогрессия»
- [ ] **UI-02**: Экран combat: рука карт, HP игрока и врага, энергия, статусы, намерение врага
- [ ] **UI-03**: Экран данжеона: тайловая карта, мини-карта или обзор этажа
- [ ] **UI-04**: Инвентарь/деки — просмотр текущей деки во время забега
- [x] **UI-05**: Экран meta-прогрессии: что разблокировано, что доступно для разблокировки

## v2 Requirements

### Classes (Классы)

- **CLAS-01**: Второй игровой класс с уникальным стартовым деком и механикой
- **CLAS-02**: Третий класс
- **CLAS-03**: Уникальные механики класса (не просто другие карты)

### Content Expansion

- **CONT-01**: 50–100 карт (расширение пула)
- **CONT-02**: 20+ реликвий
- **CONT-03**: Event-комнаты — случайные события с выбором (5–8 уникальных событий)
- **CONT-04**: Elite-враги (сильнее обычных, лучше лут)
- **CONT-05**: Комнаты отдыха с выбором: хилиться ИЛИ апгрейдить карту

### Quality of Life

- **QOL-01**: Ascension — уровни сложности для реиграбельности после мастерства
- **QOL-02**: Статистика: история забегов, winrate, любимые карты
- **QOL-03**: Сохранение прогресса mid-run (suspend & continue)

### Audio

- **AUD-01**: Фоновая музыка (атмосфера данжеона и боя)
- **AUD-02**: Звуковые эффекты карт и ударов

## Out of Scope

| Feature | Reason |
|---------|--------|
| Мультиплеер | Фундаментально меняет архитектуру; не соответствует жанру |
| 100+ карт в v1 | Лучше 25 хорошо сбалансированных, чем 100 сырых |
| Онлайн-таблицы лидеров | Инфраструктура не нужна на старте |
| Branching narrative | Отдельный жанр, не roguelike deckbuilder |
| Анимированный арт карт | Дорого по времени, не меняет геймплей |
| Несколько классов в v1 | Фокус на одном хорошо сбалансированном классе |
| Save mid-combat | Сложность save-системы, безопасно отложить |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| FOUN-01 | Phase 1 | Pending |
| FOUN-02 | Phase 1 | Pending |
| FOUN-03 | Phase 1 | Pending |
| FOUN-04 | Phase 1 | Pending |
| FOUN-05 | Phase 1 | Pending |
| COMB-01 | Phase 2 | Pending |
| COMB-02 | Phase 2 | Pending |
| COMB-03 | Phase 2 | Pending |
| COMB-04 | Phase 2 | Pending |
| COMB-05 | Phase 2 | Pending |
| COMB-06 | Phase 2 | Complete |
| COMB-07 | Phase 2 | Pending |
| COMB-08 | Phase 3 | Pending |
| COMB-09 | Phase 3 | Complete |
| CARD-01 | Phase 8 | Pending |
| CARD-02 | Phase 2 | Pending |
| CARD-03 | Phase 4 | Pending |
| CARD-04 | Phase 4 | Pending |
| CARD-05 | Phase 5 | Pending |
| CARD-06 | Phase 5 | Pending |
| DUNG-01 | Phase 3 | Pending |
| DUNG-02 | Phase 3 | Pending |
| DUNG-03 | Phase 3 | Pending |
| DUNG-04 | Phase 3 | Complete |
| DUNG-05 | Phase 3 | Complete |
| DUNG-06 | Phase 3 | Pending |
| ECON-01 | Phase 4 | Pending |
| ECON-02 | Phase 4 | Pending |
| ECON-03 | Phase 4 | Pending |
| RELI-01 | Phase 4 | Pending |
| RELI-02 | Phase 4 | Pending |
| RELI-03 | Phase 4 | Pending |
| META-01 | Phase 6 | Complete |
| META-02 | Phase 6 | Complete |
| META-03 | Phase 6 | Complete |
| META-04 | Phase 6 | Complete |
| META-05 | Phase 6 | Complete |
| META-06 | Phase 6 | Complete |
| UI-01 | Phase 7 | Complete |
| UI-02 | Phase 2 | Pending |
| UI-03 | Phase 3 | Pending |
| UI-04 | Phase 4 | Pending |
| UI-05 | Phase 7 | Complete |

**Coverage:**
- v1 requirements: 43 total
- Mapped to phases: 43
- Unmapped: 0

**Phase breakdown:**
- Phase 1 (Foundation): FOUN-01, FOUN-02, FOUN-03, FOUN-04, FOUN-05 (5 requirements)
- Phase 2 (Card Combat Sandbox): COMB-01, COMB-02, COMB-03, COMB-04, COMB-05, COMB-06, COMB-07, CARD-02, UI-02 (9 requirements)
- Phase 3 (Enemy System and Dungeon): COMB-08, COMB-09, DUNG-01, DUNG-02, DUNG-03, DUNG-04, DUNG-05, DUNG-06, UI-03 (9 requirements)
- Phase 4 (Economy and Relics): ECON-01, ECON-02, ECON-03, RELI-01, RELI-02, RELI-03, CARD-03, CARD-04, UI-04 (9 requirements)
- Phase 5 (Card Upgrades and Balance): CARD-05, CARD-06 (2 requirements)
- Phase 6 (Meta-Progression and Save/Load): META-01, META-02, META-03, META-04, META-05, META-06 (6 requirements)
- Phase 7 (UI Shell): UI-01, UI-05 (2 requirements)
- Phase 8 (Content and Polish): CARD-01 (1 requirement)

---
*Requirements defined: 2026-05-17*
*Last updated: 2026-05-17 — traceability filled after roadmap creation*
