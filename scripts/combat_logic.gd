class_name CombatLogic
extends RefCounted

## Pure combat math — no scene tree, no autoload access.
## All functions are static so GUT tests can call CombatLogic.calculate_damage() directly
## without instantiating CombatLogic. extends RefCounted for clean memory management.

## Calculates final damage after applying Strength, Weakness, and Vulnerability modifiers.
## D-10 math (order matters):
##   1. Strength: +N flat damage (N = attacker strength counter)
##   2. Weakness: floor(damage * 0.75) when attacker weakness > 0
##   3. Vulnerability: ceil(damage * 1.5) when defender vulnerability > 0
static func calculate_damage(base: int, attacker: Dictionary, defender: Dictionary) -> int:
	var dmg: float = float(base)
	dmg += float(attacker.status_effects.get("strength", 0))
	if attacker.status_effects.get("weakness", 0) > 0:
		dmg = floor(dmg * 0.75)
	if defender.status_effects.get("vulnerability", 0) > 0:
		dmg = ceil(dmg * 1.5)
	return int(dmg)

## Applies `amount` damage to `target`, subtracting Block first.
## Block decrements by the absorbed portion (not reset — reset is handled at turn start).
## HP floors at 0 (cannot go negative).
static func apply_damage_to(target: Dictionary, amount: int) -> void:
	var block: int = target.status_effects.get("block", 0)
	var absorbed: int = mini(block, amount)
	target.status_effects["block"] = block - absorbed
	target["hp"] = maxi(0, target["hp"] - (amount - absorbed))

## Builds a shuffled draw pile from deck IDs using a seeded RNG.
## CLAUDE.md §Do Not Use Godot's Built-In Random Without Seeding:
##   Array.shuffle() uses global unseeded RNG. Use Fisher-Yates with seeded rng instead.
## Caller must pass a RandomNumberGenerator already seeded (e.g. from RunData.dungeon_seed).
## Returns a new Array — does NOT mutate the input deck_ids array.
static func build_draw_pile(deck_ids: Array, rng: RandomNumberGenerator) -> Array:
	var pile: Array = deck_ids.duplicate()
	for i in range(pile.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = pile[i]
		pile[i] = pile[j]
		pile[j] = tmp
	return pile
