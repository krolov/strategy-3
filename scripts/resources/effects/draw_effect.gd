class_name DrawEffect
extends CardEffect

## Draws N cards from the draw pile mid-turn (cantrip effect).
## Reads draw_fn callable from context — avoids direct scene coupling.
## Context keys used: draw_fn (required — Callable(count: int)).
## Companion patch: combat_scene.gd _handle_card_click must add "draw_fn": _draw_cards to context.

@export var amount: int = 1

func apply(context: Dictionary) -> void:
	var draw_fn: Callable = context.get("draw_fn", Callable())
	if not draw_fn.is_valid():
		push_error("DrawEffect.apply: context.draw_fn not set or invalid")
		return
	draw_fn.call(amount)
