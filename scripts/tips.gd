class_name Tips
extends RefCounted
## Short explanations at the moment they are needed. Every one shows once and never again; what was read is
## kept in the saved progress. Never two at a time, never over a large announcement.

const TIME := 6.5
const GAP := 7.0
## In this order they get their turn when several fit.
const IDS := ["foot", "ability", "hack", "wreck", "falling", "low", "train", "metal", "storm", "frost", "strike", "leak", "laser", "rise", "core", "golden", "leader", "event", "surrounded", "xp", "houses", "evolution", "hull", "nuke", "reroll"]
const IN_BOSS_FIGHT := ["foot", "falling", "low", "core", "hack", "wreck", "nuke"]
## What somebody with a few finished runs has long found out.
const BASICS := ["surrounded", "xp", "houses", "low", "event", "nuke", "reroll"]
const TITLES := {
	"surrounded": "EINGEKREIST?", "xp": "ERFAHRUNG", "houses": "HÄUSER", "low": "HÜLLE FAST WEG", "falling": "RAUS DA!",
	"foot": "ZU FUSS", "event": "ZWISCHENAUFTRAG", "evolution": "EVOLUTION", "hull": "VERLASSENE MASCHINE", "nuke": "SPRENGKOPF",
	"reroll": "NICHTS DABEI?", "ability": "FÄHIGKEIT", "hack": "FEINDLICHE MASCHINE", "wreck": "DEIN WRACK", "train": "ZUG KOMMT", "metal": "FLÜSSIGES METALL", "storm": "SANDSTURM", "frost": "BLIZZARD", "strike": "LUFTANGRIFF", "leak": "STRAHLUNG", "laser": "SCHNEIDELASER", "rise": "UNTOTER SCHROTT",
	"core": "KERN OFFEN", "leader": "EIN ANFÜHRER", "golden": "GOLDENE KISTE",
}

var now := ""
var left := 0.0
var rest := 4.0


static func text(game, id: String) -> String:
	match id:
		"surrounded":
			return "Mit dem Schub %s brichst du durch. Dabei trifft dich nichts, und am Ende stampft der Mech." % InputHints.pick("[UMSCHALT]", "[X]", "(Knopf rechts)")
		"xp":
			return "Sammle die leuchtenden Kugeln ein. Ist der Balken voll, suchst du dir ein Upgrade aus."
		"houses":
			return "Lauf einfach hindurch! Einstürzende Häuser begraben Gegner und lassen Schrott zurück."
		"low":
			return "Reparatursätze liegen bei zerstörten Häusern und großen Gegnern. Fällt der Mech, steigt der Pilot aus."
		"falling":
			return "Drück %s, um auszusteigen. Der Mech explodiert und reißt den Schwarm mit." % InputHints.pick("[LEERTASTE]", "[A]", "auf den Bildschirm")
		"foot":
			return "Der Einsatz geht weiter! Folge dem orangen Pfeil zu einer verlassenen Maschine und steig ein."
		"event":
			return "Folge dem blauen Pfeil. Wer den Auftrag schafft, bekommt immer eine Kiste."
		"evolution":
			return "Waffe auf Stufe 5, Partner auf Stufe 3: daraus wird eine Evolution. Den Partner nennt die Karte unten."
		"hull":
			return "Stell dich daneben, um einzusteigen. Dein bisheriger Mech bleibt dann zurück."
		"nuke":
			return "Lauf über den Sprengkopf, und dein Mech startet eine Atomrakete."
		"reroll":
			return "Gefällt dir keine Karte, kannst du mit %s neu würfeln." % InputHints.pick("[R]", "[Y]", "dem Würfelknopf")
		"ability":
			return "Mit %s setzt du deine Fähigkeit ein. Danach lädt sie wieder auf." % InputHints.pick("[Q]", "[Y]", "dem runden Knopf neben dem Schub")
		"hack":
			return "Bleib kurz neben einer schweren Maschine stehen, und sie kämpft für dich."
		"wreck":
			return "Der grüne Pfeil führt zu deinem Mech. Stell dich daneben, und du reparierst ihn."
		"train":
			return "Runter von den Gleisen! Er überrollt alles, auch deine Gegner. Locke sie davor."
		"metal":
			return "Raus aus den roten Kreisen! Gegner verbrennen darin genauso wie du."
		"storm":
			return "Der Wind schiebt alles in eine Richtung und bremst den Schwarm. Lauf mit ihm, nicht dagegen."
		"frost":
			return "Die Kälte lähmt den Schwarm noch stärker als dich. Jetzt ist die Zeit zum Zurückschlagen."
		"strike":
			return "Die Bomben fallen der Reihe nach. Lauf quer zur Schneise hinaus und locke den Schwarm hinein."
		"leak":
			return "Die grünen Wolken ziehen weiter. Gegner darin verlieren schneller Leben als du."
		"laser":
			return "Der Strahl kommt zurück! Mit %s springst du unbeschadet hindurch." % InputHints.pick("[UMSCHALT]", "[X]", "dem Schub-Knopf")
		"rise":
			return "Geh aus den Kreisen. Was dort aufsteht, ist halb verrostet und fällt schnell."
		"core":
			return "Nach einem großen Angriff kühlt der Boss ab und glüht. Dann trifft ihn alles härter."
		"leader":
			return "Anführer haben einen Namen und eine eigene Masche. Wer sie besiegt, bekommt eine goldene Kiste."
		"golden":
			return "Folge dem goldenen Pfeil und hol dir die Kiste. Darin liegt ein Prototyp für diesen Einsatz."
	return ""


static func _fits(game, id: String) -> bool:
	match id:
		"surrounded":
			return game.elapsed > 8.0 and game.pilot.phase == PilotRun.SEATED and game.enemies.filter(func(e): return e.pos.distance_to(game.player) < 95.0).size() >= 4
		"xp":
			return game.elapsed > 6.0 and game.motes.size() >= 5
		"houses":
			return game.elapsed > 22.0 and game.city.active() and game.pilot.phase == PilotRun.SEATED
		"low":
			return game.pilot.phase == PilotRun.SEATED and game.hp < game.max_hp() * 0.4 and game.hp > 0.0
		"falling":
			return game.pilot.falling()
		"foot":
			return game.pilot.on_foot() and not game.pilot.hulls.is_empty()
		"ability":
			return RunAbility.kind(game) != "" and game.pilot.leap <= 0.0 and game.enemies.size() > 5
		"hack":
			return game.pilot.on_foot() and game.enemies.any(func(e): return e.kind in FieldWork.HACKABLE and e.pos.distance_to(game.player) < 260.0)
		"wreck":
			return FieldWork.can_fix(game)
		"event":
			return game.events.active() and game.events.target != Vector2.INF
		"evolution":
			for evo: String in UpgradeState.EVOLUTIONS:
				if game.state.level(UpgradeState.EVOLUTIONS[evo]["weapon"]) >= 3:
					return true
			return false
		"hull":
			return not game.pilot.on_foot() and game.pilot.hulls.any(func(hull): return hull.pos.distance_to(game.player) < 300.0)
		"nuke":
			return not game.nuke.pickups.is_empty()
		"reroll":
			return game.level >= 4 and game.rerolls > 0
		"core":
			return game.boss_spawned and game.enemies.any(func(e): return e.kind in CameraFeedback.BOSS_KINDS and BossAttacks.open(e))
		"leader":
			return not game.champions.alive.is_empty()
		"golden":
			return not game.golden.is_empty()
		"train", "metal", "storm", "frost", "strike", "leak", "laser", "rise":
			return game.hazards.kind() == id and game.hazards.warned()
	return false


func visible() -> bool:
	return not now.is_empty()


## `delta` in real seconds: the falling mech runs in slow motion.
func update(game, delta: float) -> void:
	if game.autoplay:
		return
	if visible():
		left -= delta
		if left <= 0.0 or (now == "falling" and not game.pilot.falling()):
			now = ""
			rest = GAP
		return
	rest = maxf(0.0, rest - delta)
	var urgent: bool = game.pilot.falling()
	if not urgent and (rest > 0.0 or RunBanner.showing(game)):
		return
	for id: String in IDS:
		if id in game.progress.tips or not _fits(game, id) or (urgent and id != "falling"):
			continue
		# A boss needs all the attention: only what helps right now.
		if game.boss_spawned and id not in IN_BOSS_FIGHT:
			continue
		now = id
		left = TIME
		game.progress.tips.append(id)
		return
