class_name Mutations
extends RefCounted
## Handicaps chosen before a run. Each one pays extra scrap, some bring an advantage as well.
## Everything a mutation changes is a number in its entry; the simulation asks for it with factor().

const MAX_ACTIVE := 3
const IDS := ["horde", "glass", "swift", "veterans", "mines", "titan", "rust", "reactor"]
const DEFS := {
	"horde": {"title": "SCHWARMFLUT", "icon": "swarm", "bad": "50 % mehr Gegner", "good": "Mehr Beute und Erfahrung", "scrap": 0.30, "spawns": 1.5},
	"glass": {"title": "GLASKANONE", "icon": "burst", "bad": "40 % weniger Hülle", "good": "35 % mehr Schaden", "scrap": 0.20, "hull": 0.6, "damage": 1.35},
	"swift": {"title": "HETZJAGD", "icon": "run", "bad": "Gegner 20 % schneller", "good": "", "scrap": 0.25, "speed": 1.2},
	"veterans": {"title": "VETERANEN", "icon": "crystal", "bad": "Doppelt so viele Elite-Gegner", "good": "Mehr Kisten und Sprengköpfe", "scrap": 0.15, "elite_gap": 0.5},
	"mines": {"title": "MINENFELD", "icon": "bomb", "bad": "Viel mehr Sprengläufer", "good": "Sie reißen auch Gegner mit", "scrap": 0.20, "bombers": 0.15},
	"titan": {"title": "TITANENJAGD", "icon": "skull", "bad": "Der Boss kommt nach 3 Minuten", "good": "Er ist 25 % schwächer", "scrap": 0.30, "boss_at": 0.6, "boss_hp": 0.75},
	"rust": {"title": "ERSATZTEILMANGEL", "icon": "wrench", "bad": "Keine Reparatur im Einsatz", "good": "", "scrap": 0.20},
	"reactor": {"title": "HEISSER REAKTOR", "icon": "flame", "bad": "Jede Überhitzung kostet 8 Hülle", "good": "Waffen überhitzen doppelt so schnell", "scrap": 0.10, "heat": 2.0},
}


## Product of one number over all active mutations, 1 when none changes it.
static func factor(active: Array, key: String) -> float:
	var out := 1.0
	for id: String in active:
		out *= float(DEFS[id].get(key, 1.0))
	return out


static func has(game, id: String) -> bool:
	return id in game.progress.mutations


## Extra share of scrap for everything collected in the run.
static func scrap_bonus(active: Array) -> float:
	var out := 0.0
	for id: String in active:
		out += DEFS[id].scrap
	return out


static func titles(active: Array) -> String:
	return ", ".join(active.map(func(id): return DEFS[id].title))
