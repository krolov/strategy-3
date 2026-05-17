# Dream Quest Modern Clone

## What This Is

Современный рогалик-дечбилдер, вдохновлённый Dream Quest. Игрок ходит по процедурно-генерируемому данжеону (BSP), собирает колоду карт и сражается с врагами в пошаговых боях. Проект строится на Godot 4.x с пиксельной графикой.

## Core Value

Затягивающий цикл «исследование лабиринта → сбор карт → победа боссов» с permadeath и meta-progression, который мотивирует начать новый забег сразу после смерти.

## Requirements

### Validated

(None yet — ship to validate)

### Active

- [ ] Игрок перемещается по процедурно-генерируемому данжеону (BSP-алгоритм)
- [ ] Данжеон — 3 этажа + финальный босс на каждый забег
- [ ] Пошаговый бой на основе карт (атака, защита, HP)
- [ ] Один игровой класс с уникальным стартовым деком
- [ ] ~20–30 уникальных карт в v1
- [ ] Карты подбираются внутри забега (дроп с врагов или выбор после боя)
- [ ] Магазин в данжеоне — покупка карт и реликвий за внутриигровую валюту
- [ ] Реликвии — пассивные эффекты, найденные/купленные во время забега
- [ ] Permadeath — при смерти забег начинается заново
- [ ] Meta-progression — между забегами разблокируются новые карты, реликвии и постоянные баффы
- [ ] Пиксельная графика (2D спрайты)
- [ ] Сохранение прогресса meta-progression между сессиями

### Out of Scope

- Мультиплеер — фокус на соло-опыт
- Несколько классов в v1 — добавятся позже после отшлифовки механик
- Онлайн-таблицы лидеров — усложнение инфраструктуры не нужно на старте
- 100+ карт в v1 — лучше 20–30 хорошо сбалансированных, чем 100 сырых

## Context

- **Движок:** Godot 4.x, GDScript 2.0
- **Жанр:** Roguelike deckbuilder — жанр с понятными конвенциями (Dream Quest, Slay the Spire, Monster Train)
- **Аудитория:** Прежде всего сам разработчик + аудитория инди-рогаликов
- **Вдохновение:** Dream Quest (Peter Whalen) — ASCII-визуал, навигация по карте, простая система боя
- **Ключевое отличие от оригинала:** нормальная пиксельная графика, улучшенный UX, современный Godot 4

## Constraints

- **Tech Stack:** Godot 4.x — уже выбрано, менять не планируется
- **Art:** Pixel art создаётся разработчиком — темп добавления контента ограничен скоростью рисования
- **Scope v1:** 1 класс, 20–30 карт, 3 этажа — не расширять до стабилизации механик

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Godot 4.x | Современный движок, GDScript 2.0, хорошая 2D-поддержка | — Pending |
| BSP генерация данжеона | Даёт структурированные комнаты с коридорами, подходит для тайловой карты | — Pending |
| Один класс в v1 | Фокус на механики, не на breadth контента | — Pending |
| 3 этажа + финальный босс | Классическая дуга рогалика, достаточно для одного забега ~30–45 мин | — Pending |
| Meta-progression: карты + реликвии + постоянные баффы | Все три типа дают разные мотивации для реранов | — Pending |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-05-17 after initialization*
