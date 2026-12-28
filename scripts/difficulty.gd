class_name Difficulty
extends RefCounted
## How hard a run is: three levels to choose from, and the pressure that rises with every minute.
## `hp`, `bite`, `spawns` and `boss` are factors, `scrap` is an extra share of the loot.

const LEVELS := [
	{"title": "NORMAL", "hint": "Der Schwarm wird mit jeder Minute zäher.", "hp": 1.0, "bite": 1.0, "spawns": 1.0, "boss": 1.0, "scrap": 0.0},
	{"title": "HART", "hint": "Zähere Gegner, mehr davon und bissiger. Ein Sieg öffnet Stufe 4 im Hangar.", "hp": 1.45, "bite": 1.4, "spawns": 1.15, "boss": 1.35, "scrap": 0.5},
	{"title": "ALBTRAUM", "hint": "Jeder Fehler tut weh. Ein Sieg öffnet Stufe 5 im Hangar.", "hp": 2.0, "bite": 1.9, "spawns": 1.3, "boss": 1.75, "scrap": 1.0},
]
## What five minutes add to the hull of the swarm and to its damage.
const GROWTH := 1.4
const BITE_GROWTH := 1.2
const RAMP := 300.0
## Bosses have this much more than their basic hull, and answer a strong hangar with a part of its strength.
const BOSS_HULL := 2.6
const BOSS_ANSWER := 0.75


static func of(game) -> Dictionary:
	return LEVELS[game.progress.difficulty]


static func _minutes(game) -> float:
	return pow(clampf(game.elapsed / RAMP, 0.0, 1.0), 1.3)


static func toughness(game, boss: bool) -> float:
	if boss:
		return of(game).boss * Campaign.factor(game, "hull") * BOSS_HULL * pow(maxf(game.progress.damage_multiplier() / (1.0 + game.progress.boost), 1.0), BOSS_ANSWER)
	return of(game).hp * Campaign.factor(game, "foes") * (1.0 + GROWTH * _minutes(game))


static func bite(game) -> float:
	return of(game).bite * Campaign.factor(game, "foes") * (1.0 + BITE_GROWTH * _minutes(game))
