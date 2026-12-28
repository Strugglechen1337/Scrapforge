class_name MechParts
extends RefCounted
## The kit in the hangar: every mech has five places, and into each fits one part. Parts come from won
## missions, the common ones can also be bought. They count for the own mech only, never for hulls from
## the map or in the daily mission.

const SLOTS := ["legs", "reactor", "shoulder", "armor", "special"]
const SLOT_TITLES := {"legs": "BEINE", "reactor": "REAKTOR", "shoulder": "SCHULTERN", "armor": "PANZERUNG", "special": "SPEZIAL"}
## Numbers: "hull" points, "armor" share, "speed" share, "dash", "fire", "stomp" and "ability" factors on top of 1,
## "repair" hull per second.
const DEFS := {
	"track": {"slot": "legs", "title": "KETTENLAUFWERK", "desc": "+35 Hülle, +6 % Schutz, dafür 6 % langsamer.", "price": 500, "hull": 35.0, "armor": 0.06, "speed": -0.06},
	"spider": {"slot": "legs", "title": "SPINNENBEINE", "desc": "+12 % Tempo. Trümmer bremsen nicht mehr.", "price": 600, "speed": 0.12, "surefoot": 1.0},
	"jets": {"slot": "legs", "title": "SPRUNGDÜSEN", "desc": "Schub lädt 35 % schneller und stampft 60 % härter.", "price": 700, "dash": 0.35, "stomp": 0.6},
	"overload": {"slot": "reactor", "title": "ÜBERLADUNG", "desc": "Alle Waffen feuern 15 % schneller, dafür 15 Hülle weniger.", "price": 700, "fire": 0.15, "hull": -15.0},
	"cooling": {"slot": "reactor", "title": "KÜHLKREISLAUF", "desc": "Spezialfähigkeit lädt 40 % schneller, Schub 12 %.", "price": 500, "ability": 0.4, "dash": 0.12},
	"recovery": {"slot": "reactor", "title": "RÜCKGEWINNUNG", "desc": "Jeder Abschuss repariert ein kleines Stück Hülle.", "price": 800, "leech": 0.22},
	"phoenix": {"slot": "reactor", "title": "PHÖNIX-REAKTOR", "desc": "Einmal pro Einsatz steht dein Mech mit halber Hülle wieder auf.", "legend": true, "fire": 0.08},
	"rockets": {"slot": "shoulder", "title": "RAKETENBATTERIE", "desc": "Feuert alle paar Sekunden von selbst vier Raketen.", "price": 600},
	"drones": {"slot": "shoulder", "title": "DROHNENNEST", "desc": "Zwei Drohnen kreisen um dich und schießen mit.", "price": 700},
	"shield": {"slot": "shoulder", "title": "SCHILDPROJEKTOR", "desc": "Fängt alle 11 Sekunden einen Treffer ganz ab.", "price": 650},
	"zeus": {"slot": "shoulder", "title": "ZEUS-SPULE", "desc": "Blitze springen von Gegner zu Gegner, immer wieder.", "legend": true},
	"reactive": {"slot": "armor", "title": "REAKTIVPANZER", "desc": "Sprengt bei Treffern alles zurück, was dir zu nahe ist.", "price": 550, "armor": 0.03},
	"titan": {"slot": "armor", "title": "TITANPLATTEN", "desc": "+10 % Schutz und +20 Hülle.", "price": 800, "armor": 0.10, "hull": 20.0},
	"nano": {"slot": "armor", "title": "SELBSTREPARATUR", "desc": "Repariert 0,5 Hülle pro Sekunde.", "price": 750, "repair": 0.5},
	"omega": {"slot": "armor", "title": "OMEGA-PANZER", "desc": "+16 % Schutz, +45 Hülle und 0,3 Reparatur pro Sekunde.", "legend": true, "armor": 0.16, "hull": 45.0, "repair": 0.3},
	"emp": {"slot": "special", "title": "EMP-WELLE", "desc": "Fähigkeit: lähmt den Schwarm und löscht Geschosse.", "price": 500},
	"slowmo": {"slot": "special", "title": "ZEITLUPE", "desc": "Fähigkeit: 5 Sekunden lang wird der Schwarm langsam.", "price": 700},
	"artillery": {"slot": "special", "title": "ARTILLERIE", "desc": "Fähigkeit: ruft sieben schwere Granaten herbei.", "price": 650},
}
const LEGEND_CHANCE := 0.10
## A win when there is nothing left to find.
const NOTHING_NEW := 400
const GOLD := Color("ffc24a")


static func of_slot(slot: String) -> Array:
	return DEFS.keys().filter(func(id): return DEFS[id].slot == slot)


static func legendary(id: String) -> bool:
	return DEFS[id].get("legend", false)


## A part nobody has yet, "" when all are there. `luck` adds to the chance of a legendary one.
static func draw(progress: ProgressState, dice: RandomNumberGenerator, luck := 0.0) -> String:
	var open := DEFS.keys().filter(func(id): return id not in progress.parts)
	if open.is_empty():
		return ""
	var great: Array = open.filter(legendary)
	var plain: Array = open.filter(func(id): return not legendary(id))
	var from := great if not great.is_empty() and (plain.is_empty() or dice.randf() < LEGEND_CHANCE + luck) else plain
	return from[dice.randi() % from.size()]


## What a won mission brings: one part, and one more for bringing in the salvage. Goes straight into an empty place.
static func reward(game) -> Array[String]:
	var progress: ProgressState = game.progress
	var found: Array[String] = []
	var luck: float = 0.05 * progress.difficulty + (0.10 if game.mission.id == "boss_rush" else 0.0)
	for i in 2 if game.mission.id == "salvage" else 1:
		var id := draw(progress, game.dice, luck)
		if id == "":
			progress.scrap += NOTHING_NEW
			game.last_banked_scrap += NOTHING_NEW
			break
		put(progress, id)
		found.append(id)
	return found


## Into the store, and straight into the mech if that place is empty.
static func put(progress: ProgressState, id: String) -> void:
	progress.parts.append(id)
	if str(progress.fitted.get(DEFS[id].slot, "")) == "":
		progress.fitted[DEFS[id].slot] = id


static func take(game, id: String) -> void:
	put(game.progress, id)
	game.new_parts.append(id)


static func picture(id: String) -> Texture2D:
	return load("res://assets/ui/part_%s.webp" % id)
