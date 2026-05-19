# Phase 5: Card Upgrades and Balance - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-05-19
**Phase:** 5-card-upgrades-and-balance
**Areas discussed:** Upgrade storage model, Rest site interaction, Balance pass approach, Upgrade content scope
**Language:** Russian (per user request mid-discussion)

---

## Upgrade storage model — Хранение апгрейдов

| Option | Description | Selected |
|--------|-------------|----------|
| Separate .tres per variant | strike.tres + strike_plus.tres. Two glances, no runtime mutation. 2× files (16 → 60 at v1). | |
| `is_upgraded` bool on CardData | One .tres, flag changes numbers via CardEffect.apply(). Fewer files, complicates CardEffect, shared-state risk. | |
| Base + upgrade-overlay .tres | strike.tres holds base, strike.upgrade.tres holds only diff. Hybrid. | ✓ |

**User's choice:** Base + upgrade-overlay .tres.

### Follow-up: когда применять overlay

| Option | Description | Selected |
|--------|-------------|----------|
| Merge at upgrade time → store strike_plus in deck | On rest, build a fresh CardData from base + overlay, register in CardRegistry, deck stores id. | |
| Register both at boot, deck stores ids | CardRegistry._ready() scans for `.upgrade.tres` and registers `<id>_plus`. Rest site swaps id in deck. | ✓ |
| Runtime merge on every get_card() | Merge on the fly; lower memory but harder to debug. | |

**User's choice:** Register both at boot.

---

## Rest site interaction — Взаимодействие на rest site

| Option | Description | Selected |
|--------|-------------|----------|
| Upgrade only | Pick a card to «plus», skip allowed. Minimal code. | ✓ |
| Rest OR Upgrade (StS-style) | Heal 30% HP OR upgrade. Adds dilemma. Needs max_hp. | |
| Rest + Upgrade + bonus | Both plus a one-shot bonus. Stretches scope. | |

**User's choice:** Upgrade only.

### Follow-up: UI и правила

| Option | Description | Selected |
|--------|-------------|----------|
| Full scene, no double upgrade, skip allowed | New REST phase + rest_scene.tscn, mirrors Shop/Reward pattern. | ✓ |
| Modal overlay on DungeonScene | CanvasLayer overlay, no scene change. Breaks pattern with Shop/Reward. | |
| Full scene + allow re-upgrade (++) | strike → strike_plus → strike_plus_plus. Doubles content + balancing burden. | |

**User's choice:** Full scene, no double upgrade, skip allowed.

---

## Balance pass approach — Балансовый пасс

| Option | Description | Selected |
|--------|-------------|----------|
| Lightweight logger + design judgment tuning | Subscribe to Events.card_played, count plays per id, persist to user://. Tune via heuristics; logs feed future phases. | ✓ |
| No logging — pure design judgment | Faster, no data for later. | |
| Logging + visualize on death screen | Crosses with Phase 6 death screen scope. | |

**User's choice:** Lightweight logger.

### Follow-up: пороги и хранилище

| Option | Description | Selected |
|--------|-------------|----------|
| user://card_stats.json, threshold = no card >40% of plays | JSON for easy hand-inspection; aggregated across runs; RunStats autoload writes at run end. | ✓ |
| user://card_stats.tres (FileAccess.store_var), same threshold | Binary; matches meta.sav style but harder to review. | |
| In-memory only (print on death) | No persistence; only useful for dev tests. | |

**User's choice:** JSON + 40% threshold.

---

## Upgrade content scope — Объём контента

| Option | Description | Selected |
|--------|-------------|----------|
| All 8 existing cards get .upgrade.tres | 8 base + 8 overlay = 16 .tres. Full success criteria coverage. Phase 8 adds new bases together with upgrades. | ✓ |
| System + 3-4 examples, rest in Phase 8 | Less balance work now; risk of useless rest site if starter cards aren't covered. | |
| System + strike.upgrade.tres + defend.upgrade.tres | Minimal slice. Fastest, but coverage is too thin. | |

**User's choice:** All 8 existing cards.

---

## Claude's Discretion

- Конкретные цифровые значения апгрейдов для каждой из 8 карт (damage / block / cost shifts).
- Layout RestScene (программерское искусство уровня ShopScene).
- Внутренние имена helper-методов для overlay merge в CardRegistry.
- Точная схема JSON-полей в `user://card_stats.json`.
- Структура GUT-тестов для overlay сборки и RunStats аккумуляции.

## Deferred Ideas

- Повторные апгрейды (`_plus_plus`) — Phase 8 polish или v2.
- Rest + Heal опция — Phase 8 если потребует играбельность.
- Pick-rate UI на death screen — Phase 6/7.
- Card tier/rarity для весов reward/shop пула — Phase 8 balance.
- Shop removal price scaling — Phase 8 balance.
- Lore-текст для апгрейднутых карт — Phase 8 content pass.
- Драг-н-дроп переупорядочивание в deck viewer — Phase 8 polish.
