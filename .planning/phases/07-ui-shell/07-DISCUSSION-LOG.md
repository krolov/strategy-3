# Phase 7: UI Shell - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-05-20
**Phase:** 7-ui-shell
**Areas discussed:** Раскладка экрана прогрессии, Отображение залоченных предметов, UX подтверждения перезаписи, Поток покупки

---

## Раскладка экрана прогрессии

| Option | Description | Selected |
|--------|-------------|----------|
| Три вкладки: Карты / Реликвии / Баффы | TabContainer с 3 вкладками, ScrollContainer+VBox внутри | ✓ |
| Одна прокручиваемая простыня | ScrollContainer → VBox с заголовками-секциями | |
| Три колонки рядом | HBox с тремя вертикальными панелями | |

**User's choice:** Три вкладки (TabContainer).

### Объём вкладок

| Option | Description | Selected |
|--------|-------------|----------|
| Только unlockable + баффы | Базовые карты/реликвии не показываются | ✓ |
| База + unlockable, разделены | Секции Available + Locked/Unlocked | |

**User's choice:** Только unlockable + баффы.

### Header chrome

| Option | Description | Selected |
|--------|-------------|----------|
| Сверху: баланс и Back одной строкой | HBox: [Back] слева, df-баланс справа | ✓ |
| Top для баланса, bottom для Back | Баланс header вверху, Back внизу | |

**User's choice:** Сверху одной строкой.

### Содержимое строки

| Option | Description | Selected |
|--------|-------------|----------|
| name · description · cost · [Buy] | Одна HBox-строка | ✓ |
| name · cost · [Buy] | Без description | |
| name+description колонкой, cost+Buy справа | Card-like блок | |

**User's choice:** name · description · cost · [Buy].

---

## Отображение залоченных предметов

| Option | Description | Selected |
|--------|-------------|----------|
| name «Unlockable Card N» + cost (без description) | Механическое имя, без спойлеров | ✓ |
| Полный reveal: name + description из .tres + cost | Читаем placeholder .tres как есть | |

**User's choice:** «Unlockable Card N» + cost, без description.

### После разблокировки

| Option | Description | Selected |
|--------|-------------|----------|
| Прячем из списка | queue_free/hide строки | ✓ |
| Остаётся серым с меткой 'Unlocked' | disabled + dim + ✓ | |

**User's choice:** Прячем из списка.

### Empty state вкладки

| Option | Description | Selected |
|--------|-------------|----------|
| Label 'Всё разблокировано!' | Центрированный Label | ✓ |
| Пустая вкладка | Ничего не рисуем | |

**User's choice:** Label «Всё разблокировано!».

---

## UX подтверждения перезаписи

| Option | Description | Selected |
|--------|-------------|----------|
| Встроенный ConfirmationDialog | Godot ConfirmationDialog узел | ✓ |
| Кастомный Panel overlay | ColorRect + Panel + 2 Button | |

**User's choice:** Встроенный ConfirmationDialog.

### Поведение Continue без рана

| Option | Description | Selected |
|--------|-------------|----------|
| Видна, но disabled (серая) | disabled = not has_active_run() | ✓ |
| Скрыта полностью | visible = false | |

**User's choice:** Видна, но disabled — соответствует ROADMAP «greyed out».

---

## Поток покупки

| Option | Description | Selected |
|--------|-------------|----------|
| Сразу покупаем (без подтверждения) | Клик → unlock/purchase → строка исчезает | ✓ |
| ConfirmationDialog перед списанием | Клик → диалог → confirmed → покупка | |

**User's choice:** Сразу покупаем (зеркалит ShopScene).

### Affordability feedback

| Option | Description | Selected |
|--------|-------------|----------|
| Buy disabled когда не хватает | Buy.disabled = not can_afford(cost) | ✓ |
| Buy всегда активна, отказ при клике | unlock_* вернёт false → flash | |

**User's choice:** Buy disabled.

---

## Главное меню (доп. вопрос)

| Option | Description | Selected |
|--------|-------------|----------|
| Только кнопки (минимализм) | Title + 3 кнопки, без stats | ✓ |
| Показывать df и run_count | Label со статистикой | |

**User's choice:** Только кнопки — df-баланс только на экране прогрессии.

---

## Claude's Discretion

- Точные размеры/отступы/font/цвета (programmer art в духе ShopScene/RewardScene/RunSummaryScene).
- Имя и путь файла нового экрана прогрессии.
- Способ перестроения вкладки после покупки (full rebuild vs queue_free строки).
- Текст ConfirmationDialog.
- Порядок кнопок и текст Title.
- Нужен ли отдельный GameState.Phase для PROGRESSION экрана (см. R-01 в CONTEXT).

## Deferred Ideas

- Реальные имена/effects/art unlockable контента — Phase 8.
- Confirm перед покупкой — отклонён для v1.
- Серый «✓ Unlocked» вид — отклонён.
- df/run_count на главном меню — отклонено для минимализма.
- Статистика забегов / pick-rate — v2.
- Анимации/звук — Phase 8.
