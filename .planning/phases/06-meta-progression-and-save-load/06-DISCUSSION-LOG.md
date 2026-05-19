# Phase 6 Discussion Log

**Date:** 2026-05-19
**Mode:** discuss (default, interactive, 4 single-question turns per area)
**Areas selected:** Meta-валюта, Death/Victory screen, Meta-spend catalog (buffs + unlocks), Mid-run save trigger + restore

---

## Area 1: Meta-валюта (currency)

### Q1: Как называется meta-валюта?
- Options: Souls (recommended) / Memory Shards / Data Fragments / Soul Embers
- **User chose:** Data Fragments
- Notes: Согласовано с deferred cyberpunk reskin из Phase 4 (`04-CONTEXT.md`). Аббревиатура `df`. Pairs nicely with existing `credits/cr`.

### Q2: Сколько Data Fragments начисляем за ран (базовая формула)?
- Options: Linear 5/floor + 20/boss + 50 victory (recommended) / Steep 10/30/100 / Performance-weighted (kills × floors)
- **User chose:** Linear: 5/floor + 20/boss + 50 victory
- Notes: Средний ran ≈ 15–35 df, полная победа = 100 df. 4–7 ранов на базовый unlock (30 df card), 10+ на buff (100 df).

### Q3: Mid-run quit (игрок вышел через main menu, технически не умер) — начисляем Data Fragments?
- Options: Нет — валюта только при реальном финале (recommended) / Да + стираем ran / Да + сохраняем ran (exploit)
- **User chose:** Нет — валюта только при реальном финале
- Notes: Quit = `run.sav` жив, ран продолжается потом. Никаких save-then-die exploit.

### Q4: Где хранится накопленный баланс Data Fragments и как он тратится?
- Options: `MetaData.data_fragments: int` + API (recommended) / Dictionary 'currencies' / отдельный fragments.sav
- **User chose:** `MetaData.data_fragments: int` + spend/award/can_afford
- Notes: Сохраняется через существующий SaveManager.save_meta() — расширяем dict схему.

---

## Area 2: Death/Victory Screen

### Q1: Death и Victory — одна сцена или две?
- Options: Одна RunSummaryScene (recommended) / Две сцены / Overlay в DungeonScene
- **User chose:** Одна сцена RunSummaryScene
- Notes: `scenes/run_summary/run_summary_scene.tscn`; victory:bool в `GameState.pending_run_outcome`.

### Q2: Что показывает RunSummaryScene?
- Options: Все 4 из META-06 (recommended) / Минимум floor+df / META-06 + relics + cards picked
- **User chose:** Все 4 элемента из META-06
- Notes: Floor + deck contents + kill count + df earned + cumulative balance.

### Q3: Где отслеживается kill count?
- Options: `RunStats.kills_this_run` + Events.combat_ended (recommended) / `RunData.kills_this_run` / RunStats + persist в run.sav
- **User chose:** RunStats.kills_this_run
- Notes: Расширяем существующий Phase 5 RunStats; reset в reset_run_counters() (уже метод существует).

### Q4: Какие кнопки на RunSummaryScene?
- Options: [Return to Main Menu] one button (recommended) / [Meta Menu]+[Main Menu] / [Main Menu]+[New Run]
- **User chose:** [Return to Main Menu] — одна кнопка
- Notes: Phase 7 main menu добавит New Run и Progression. Phase 6 не дублирует UI shell.

---

## Area 3: Meta-spend catalog (buffs + unlocks)

### Q1: Как unlocks взаимодействуют с текущим пулом?
- Options: Additive (base всегда доступен) (recommended) / Subtractive (всё locked) / Mixed
- **User chose:** Additive
- Notes: 8 base cards + 10 base relics всегда доступны; unlocks расширяют пул.

### Q2: Сколько unlock-able карт/реликвий в v1?
- Options: 4 cards + 3 relics / **8 cards + 5 relics** / Только механизм, без id в Phase 6
- **User chose:** 8 cards + 5 relics
- Notes: Phase 6 регистрирует placeholder IDs (unlockable_card_01..08, unlockable_relic_01..05). Phase 8 авторит effects + art. Общий пул к v1.0: 16 cards + 15 relics.

### Q3: Список permanent buffs (до 5 штук по success criterion #4)?
- Options: 5 buffs с двумя HP-тирами (recommended) / 5 buffs без дубликатов / 3 buffs / другое
- **User chose:** 5 buffs: +2 HP / +5 credits / +1 card draw / +2 HP (tier2) / +1 starting relic
- Notes: Tier2 HP — отдельный unlock-id, не prereq tier1. Покупаются в любом порядке.

### Q4: Цены unlock'ов в Data Fragments?
- Options: Cards 30 / Relics 60 / Buffs 100 (recommended) / Tiered диапазон / Единая цена 50
- **User chose:** Cards 30 df / Relics 60 df / Buffs 100 df
- Notes: При 15–35 df/ran: card 1–2 ранов, relic 2–4 ранов, buff 3–7 ранов.

---

## Area 4: Mid-Run Save / Restore

### Q1: Когда вызываем SaveManager.save_run()?
- Options: На каждом GameState.transition_to() в in-run фазах (recommended) / Только на смене этажа / На каждом Events.room_entered + combat win
- **User chose:** На каждом GameState.transition_to() в in-run фазах
- Notes: Save в transition_to() для DUNGEON/COMBAT/SHOP/REWARD/REST. НЕ для MAIN_MENU/DEATH/VICTORY. Одно место изменения.

### Q2: Игрок quit'нул в REWARD/SHOP/REST — что восстанавливаем?
- Options: Сохраняем last in-run phase + scene path (recommended) / Всегда DUNGEON / Не сохраняем reward/shop/rest
- **User chose:** Сохраняем last in-run phase + scene path
- Notes: Новые ключи в run.sav: `last_phase: int`, `last_scene_path: String`. Combat-restore fallback на DUNGEON (pending_enemy не persist'ится — D-R-05).

### Q3: Continue в main menu — как решаем показывать ли кнопку?
- Options: `SaveManager.has_active_run()` в main_scene._ready() (recommended) / Cached `MetaData.has_active_run` flag / Autoload _ready() pre-load
- **User chose:** SaveManager.has_active_run() прямо в main_scene._ready()
- Notes: Synchronous file check; no caching. Phase 6 готовит логику; Phase 7 рисует UI.

### Q4: Когда вызывается SaveManager.save_meta()?
- Options: Ручно после каждой мутации MetaData (recommended) / Signal `meta_changed` reactive / Только при выходе из игры
- **User chose:** Ручно после каждой мутации MetaData
- Notes: Каждый award/unlock/purchase внутри MetaData методов синхронно вызывает SaveManager.save_meta(self).

---

## Final Check

- **User:** I'm ready for context.
- All 4 selected areas resolved. CONTEXT.md captured all decisions, code-context, deferred ideas, and canonical refs.

---

## Deferred Ideas Captured

- Save mid-combat (QOL-03 v2)
- Schema versioning (forward-compat .get(key, default) достаточно для v1)
- Pick-rate визуализация на death screen (Phase 7/8)
- Animated victory screen (Phase 8 polish)
- Confirm dialog при overwrite ранa (Phase 7 UI-01)
- Tiered buff prereq chain (v2)
- Multiple meta-currencies (v2)
- Statistics screen (QOL-02 v2)
- Audio cues (Phase 8 AUD-02)

## Claude's Discretion Items

- RunSummaryScene layout/animations (programmer art)
- Placeholder unlockable card/relic effects (Phase 8 переавторит)
- Random seed для buff_starting_relic roll
- GUT test structure (per-decision unit + integration)
- Combat-restore fallback strategy (simplest first, comment on trade-off)
- Save call timing inside transition_to() (before change_scene_to_file)
