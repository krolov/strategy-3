---
status: partial
phase: 06-meta-progression-and-save-load
source: [06-VERIFICATION.md]
started: 2026-05-20T00:00:00Z
updated: 2026-05-20T00:00:00Z
---

## Current Test

[awaiting human testing]

## Tests

### 1. Mid-run quit/restore at DUNGEON phase
expected: RunData fields restored from run.sav; dungeon scene loads at saved floor; cleared rooms reset to [] (known impairment — see warning)
result: [pending]

### 2. Mid-run quit/restore at COMBAT phase (fallback to DUNGEON)
expected: Combat state not resumed (pending_enemy in-memory only); scene loads dungeon_scene.tscn; player can re-enter room and re-fight
result: [pending]

### 3. Death screen visual rendering
expected: Death screen renders with red title "You died — Run ended on floor N", 5 stat rows populated, deck list shows card names with descriptions; Return button routes to main_scene
result: [pending]

### 4. Victory screen on floor-3 boss kill
expected: Victory screen renders with green title "Run complete — Victory!"; df_earned includes 5*3 + 20 (boss) + 50 (victory) = 85
result: [pending]

### 5. buff_starting_card_draw end-to-end behavior
expected: First PLAYER_TURN of fresh combat draws 3 + 1 (buff) = 4 cards; subsequent turns draw baseline 3
result: [pending]
blocked_by: Phase 7 buff purchase UI

### 6. buff_starting_relic end-to-end behavior
expected: RunData.relics has 1 entry after DungeonScene._ready on floor 1; HUD shows the granted relic
result: [pending]
blocked_by: Phase 7 buff purchase UI

### 7. Acceptance decision on cleared_rooms impairment
expected: Acceptance decision: is partial restore (no cleared_rooms / return_room_id / dungeon_result persistence) acceptable for Phase 6 sign-off, or must be fixed before merge? Plan 06-01 explicitly scoped this out.
result: [pending]

## Summary

total: 7
passed: 0
issues: 0
pending: 7
skipped: 0
blocked: 2

## Gaps
