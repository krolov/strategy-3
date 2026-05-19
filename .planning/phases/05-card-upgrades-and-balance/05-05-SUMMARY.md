---
phase: 05-card-upgrades-and-balance
plan: 05
subsystem: verification
tags: [godot, verification, regression, smoke-test, card-removal]
dependency_graph:
  requires:
    - Phase 4 Plan 04-06 (CARD-06 shipped: scenes/shop/shop_scene.gd:9, 178, 209)
    - test/unit/test_economy.gd (pre-existing CARD-06 unit tests)
  provides:
    - CARD-06 non-regression confirmation for Phase 5
  affects: []
key_files:
  created: []
  modified: []
decisions:
  - "Verification-only plan: NO source modification per CONTEXT.md §Phase Boundary"
  - "Shop card-removal code byte-untouched throughout Phase 5"
verification:
  automated:
    targeted_economy: |
      Scripts               1
      Tests                 8
      Passing Tests         8
      Asserts              16
      Time              0.474s
      Ran Scripts matching "test_economy.gd"
      ---- All tests passed! ----
    full_suite: |
      Scripts              18
      Tests               161
      Passing Tests       161
      Asserts             590
      Time              4.939s
      ---- All tests passed! ----
    code_intact:
      - "scenes/shop/shop_scene.gd:9   — const REMOVAL_COST: int = 50"
      - "scenes/shop/shop_scene.gd:169  — if RunData.credits < REMOVAL_COST"
      - "scenes/shop/shop_scene.gd:178  — func _show_deck_list_for_removal"
      - "scenes/shop/shop_scene.gd:201  — row.pressed.connect(_on_removal_card_selected.bind(...))"
      - "scenes/shop/shop_scene.gd:209  — func _on_removal_card_selected"
      - "scenes/shop/shop_scene.gd:211  — guard: RunData.credits < REMOVAL_COST or RunData.deck.size() <= 2"
      - "scenes/shop/shop_scene.gd:214  — RunData.credits -= REMOVAL_COST"
  human:
    status: "deferred"
    smoke_a:
      name: "Credit-block (credits < 50)"
      result: "deferred — no manual playtest run"
    smoke_b:
      name: "Deck viewer reflects removal immediately"
      result: "deferred — no manual playtest run"
    note: |
      User opted to defer both manual smoke checks. Automated regression evidence is unambiguous: pre-existing CARD-06 unit tests (`test_card_removal_deducts_50_credits_and_shrinks_deck`, `test_card_removal_blocked_when_deck_too_small`) pass, and Phase 4 shop code is structurally intact at expected line ranges. The two deferred checks cover gaps that have no automated coverage (credit-block UI feedback, deck-viewer UI sync). Re-run before milestone v1.0 sign-off.
metrics:
  duration: "~5m (orchestrator-inline verification)"
  completed: "2026-05-19"
  tasks_completed: 2
  tasks_total: 2
  files_changed: 0
---

# Plan 05-05: CARD-06 regression verification

## Verification record (NO new code)

### Task 1 — Automated regression (PASS)

- Targeted run `test_economy.gd`: 8/8 GREEN, 16 asserts, 0.474s.
  Both CARD-06 tests present and passing:
  - `test_card_removal_deducts_50_credits_and_shrinks_deck`
  - `test_card_removal_blocked_when_deck_too_small`
- Full unit suite: 161/161 GREEN, 590 asserts, 4.939s (no regressions across the phase).
- Phase 4 shop-removal code is byte-intact at `scenes/shop/shop_scene.gd:9, 169, 178, 201, 209, 211, 214` — no Phase 5 plan modified the CARD-06 surface.

### Task 2 — Manual smoke checks (DEFERRED by user)

- Smoke A (credit-block when credits < 50): not executed. Flagged for milestone v1.0 sign-off.
- Smoke B (deck viewer sync after shop removal): not executed. Flagged for milestone v1.0 sign-off.

Both deferred checks cover behaviors that have no automated coverage. The automated evidence above is sufficient to confirm no structural regression of CARD-06, but the UI-affordance gaps remain unverified for this session.

## Conclusion

Per CONTEXT.md §Phase Boundary: "CARD-06 — already реализовано в Phase 4; в Phase 5 — только smoke-verification, не новая работа." That contract is honored: Phase 5 added zero lines to the CARD-06 surface, all pre-existing tests still pass, and no test was modified.
