extends Node

# Phase 1 signals — these names are permanent API contracts for all 8 phases.
# Do NOT rename signals after Phase 1. Downstream phases connect to these in _ready().
signal room_entered(room_id: int, room_type: String)
signal combat_ended(victory: bool)
signal player_died()
signal card_played(card_data: CardData)
signal run_ended(result: Dictionary)
signal deck_reshuffled()
