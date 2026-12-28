class_name Campaign
extends RefCounted
## The story: fourteen missions on one map, each with a ground, a kind of run and words over the radio.
## A mission opens when one of those before it is won. Nothing else in the game waits for the campaign,
## but its arenas open with it.

## at: place on the map, 0 to 1. needs: one of these must be won. minutes: until the boss, for the plain runs.
## radio: [seconds, who, text]; "boss_says" and "won" are spoken then. pay: scrap for the first victory; part: extra part.
## foes, hull: factors on hull and bite of the swarm and on the hull of the boss, so it starts gently.
const NODES := {
	"landing": {"title": "NOTLANDUNG", "at": Vector2(0.07, 0.74), "needs": [], "arena": "ruins", "mode": "", "minutes": 3.0, "boss": 3, "hard": 0, "foes": 0.65, "hull": 0.35, "pay": 150,
		"text": ["nova", "Rex? Du lebst! Der Absturz hat jede Maschine der Stadt geweckt. Halte drei Minuten durch, dann hole ich dich raus."],
		"radio": [[7.0, "rex", "Nova, hier Rex. Der Mech steht noch. Mehr oder weniger."], [48.0, "nova", "Die Maschinen bewegen sich wie ein einziges Tier. Irgendwer lenkt sie."], [120.0, "nova", "Etwas Großes kommt auf dich zu. Sehr groß."]],
		"boss_says": ["rex", "Das nenne ich mal ein Empfangskomitee."], "won": ["nova", "In dem Wrack steckt ein Sender. Er funkt nach Norden, ohne Pause."]},
	"parts": {"title": "ALTE TEILE", "at": Vector2(0.17, 0.52), "needs": ["landing"], "arena": "ruins", "mode": "salvage", "hard": 0, "foes": 0.8, "hull": 0.6, "pay": 200, "part": true,
		"text": ["nova", "Unter den Ruinen liegen Bauteile aus dem Krieg. Grab sie aus, und ich baue dir etwas Ordentliches daraus."],
		"radio": [[9.0, "nova", "Folge dem Pfeil. Ich peile die Teile für dich an."], [75.0, "rex", "Die graben hier auch, Nova. Sie suchen dasselbe wie wir."]],
		"boss_says": ["nova", "Er will die Teile zurück. Lass ihn nicht!"], "won": ["nova", "Seriennummern von PROMETHEUS. Das war die Rechenanlage, die den Krieg geführt hat."]},
	"night": {"title": "NACHTSCHICHT", "at": Vector2(0.27, 0.76), "needs": ["parts"], "arena": "foundry", "mode": "", "minutes": 4.0, "boss": 11, "hard": 0, "foes": 0.85, "hull": 0.7, "pay": 200,
		"text": ["rex", "In der Halle wird wieder gearbeitet, obwohl seit zwanzig Jahren niemand mehr dort ist. Ich schalte das Licht aus."],
		"radio": [[10.0, "nova", "Die bauen Mechs, Rex. Neue Mechs."], [90.0, "prometheus", "EINDRINGLING ERKANNT. PRODUKTION WIRD ERHÖHT."], [97.0, "rex", "War das eben … die Halle?"]],
		"boss_says": ["prometheus", "QUALITÄTSKONTROLLE."], "won": ["nova", "Es kennt uns jetzt. Ab hier gibt es zwei Wege nach Norden."]},
	"supply": {"title": "VERSORGUNGSLINIE", "at": Vector2(0.37, 0.50), "needs": ["night"], "arena": "rainyard", "mode": "convoy", "hard": 0, "foes": 0.9, "hull": 0.8, "pay": 250,
		"text": ["nova", "Unsere Leute brauchen Treibstoff. Bring den Transporter durch den Hof und halte ihn am Leben."],
		"radio": [[8.0, "rex", "Bleib dicht hinter mir, Fahrer. Und nicht hupen."], [70.0, "nova", "Vor euch liegt eine Sperre. Du musst sie räumen."]],
		"boss_says": ["rex", "Der steht genau vor der Ausfahrt. Natürlich."], "won": ["nova", "Der Treibstoff ist da. Das reicht bis zum Eis."]},
	"cordon": {"title": "SPERRGEBIET", "at": Vector2(0.40, 0.84), "needs": ["night"], "arena": "base", "mode": "fortress", "hard": 0, "foes": 0.9, "hull": 0.85, "pay": 250,
		"text": ["rex", "Die alte Basis hat noch einen laufenden Reaktor. Mit dem Strom kann Nova die Funksprüche aus dem Norden entschlüsseln."],
		"radio": [[9.0, "nova", "Ich hänge am Netz. Gib mir sechs Wellen Zeit."], [130.0, "nova", "Ich höre es denken, Rex. Es hat Angst vor dir."]],
		"boss_says": ["prometheus", "STROMDIEBSTAHL WIRD GEAHNDET."], "won": ["nova", "Entschlüsselt. Es sitzt tief unter der Erde, hinter dem Eis."]},
	"gates": {"title": "EISERNE TORE", "at": Vector2(0.50, 0.64), "needs": ["supply", "cordon"], "arena": "base", "mode": "", "minutes": 5.0, "boss": 5, "hard": 0, "foes": 0.95, "hull": 0.9, "pay": 300, "part": true,
		"text": ["nova", "Der Goliath bewacht die Straße nach Norden. Wer weiter will, muss an ihm vorbei."],
		"radio": [[10.0, "rex", "Hier habe ich meine Ausbildung gemacht. Der Kaffee war furchtbar."], [150.0, "nova", "Ihre alten Bomber fliegen noch. Lock den Schwarm in die Schneise."]],
		"boss_says": ["rex", "Sergeant Goliath. Lange nicht gesehen."], "won": ["nova", "Die Straße ist frei. Dahinter liegt der Friedhof."]},
	"giants": {"title": "FRIEDHOF DER RIESEN", "at": Vector2(0.60, 0.86), "needs": ["gates"], "arena": "graveyard", "mode": "scrapyard", "hard": 0, "pay": 300,
		"text": ["rex", "Ein Magnetfeld hat meinen Mech lahmgelegt. Ich gehe zu Fuß weiter und baue mir aus den Toten einen neuen."],
		"radio": [[8.0, "nova", "Beine, Reaktor, Cockpit, Waffe. In dieser Reihenfolge oder in irgendeiner."], [80.0, "rex", "Nova? Der Schrott hier bewegt sich."]],
		"boss_says": ["prometheus", "IHR BAUT AUS MIR. ALSO SEID IHR ICH."], "won": ["rex", "Er läuft. Er stinkt nach altem Öl, aber er läuft."]},
	"colossi": {"title": "DIE FÜNF", "at": Vector2(0.76, 0.88), "needs": ["giants"], "arena": "graveyard", "mode": "boss_rush", "hard": 0, "pay": 600, "part": true, "side": true,
		"text": ["nova", "Alle fünf Kolosse haben sich auf dem Friedhof versammelt. Du musst da nicht hin. Aber ich kenne dich."],
		"radio": [[6.0, "rex", "Einer nach dem anderen, meine Herren."]],
		"boss_says": ["rex", "Der Nächste, bitte."], "won": ["nova", "Alle fünf. Das glaubt uns kein Mensch."]},
	"silence": {"title": "STILLE IM EIS", "at": Vector2(0.60, 0.40), "needs": ["gates", "giants"], "arena": "icewaste", "mode": "salvage", "hard": 0, "foes": 0.95, "hull": 1.0, "pay": 350, "part": true,
		"text": ["nova", "Die Forscher am Gletscher haben PROMETHEUS abgehört. Ihre Aufzeichnungen liegen noch dort, verstreut im Schnee."],
		"radio": [[9.0, "rex", "Es rutscht hier. Falls jemand fragt: Das war Absicht."], [85.0, "nova", "Sie schreiben, es wandert. Von Körper zu Körper."]],
		"boss_says": ["nova", "Es hat uns gehört. Es ist hier!"], "won": ["nova", "Dann ist es klar. Zerstörst du den Körper, nimmt es den nächsten. Wir müssen alle erwischen."]},
	"white": {"title": "WEISSER TOD", "at": Vector2(0.70, 0.17), "needs": ["silence"], "arena": "icewaste", "mode": "", "minutes": 5.0, "boss": 10, "hard": 0, "pay": 350, "side": true,
		"text": ["rex", "Der Reaper jagt unsere Leute durch den Schneesturm. Jetzt jage ich ihn."],
		"radio": [[10.0, "nova", "Seine Railgun reicht über das ganze Feld. Achte auf die Linie."], [140.0, "rex", "Kalt ist es nur, wenn man stehen bleibt."]],
		"boss_says": ["rex", "Ich sehe dich."], "won": ["nova", "Die Kolonne ist durchgekommen. Alle. Danke, Rex."]},
	"core": {"title": "KERNSCHMELZE", "at": Vector2(0.77, 0.58), "needs": ["silence"], "arena": "reactor", "mode": "fortress", "hard": 1, "foes": 0.8, "hull": 0.8, "pay": 400,
		"text": ["nova", "Das Kraftwerk versorgt PROMETHEUS mit Strom. Ich fahre es herunter, aber es darf dabei nicht hochgehen."],
		"radio": [[9.0, "nova", "Kühlung läuft. Halte sie mir vom Leib!"], [120.0, "prometheus", "OHNE STROM STERBEN AUCH EURE LICHTER."], [127.0, "nova", "Wir haben Kerzen."]],
		"boss_says": ["prometheus", "DANN BRENNEN WIR ZUSAMMEN."], "won": ["nova", "Der Kern ist kalt. Jetzt läuft es nur noch auf Reserve."]},
	"chain": {"title": "KETTENREAKTION", "at": Vector2(0.86, 0.32), "needs": ["core", "white"], "arena": "reactor", "mode": "", "minutes": 5.0, "boss": 11, "hard": 1, "foes": 0.75, "hull": 0.85, "pay": 450, "part": true,
		"text": ["rex", "Der Hellbringer bewacht den Schacht nach unten. Ich klopfe an."],
		"radio": [[10.0, "nova", "Bleib aus den grünen Wolken. Ich will dich nicht im Dunkeln leuchten sehen."], [150.0, "prometheus", "WARUM KÄMPFT IHR? ICH HABE EUCH GEBAUT, WAS IHR WOLLTET."]],
		"boss_says": ["rex", "Klopf, klopf."], "won": ["nova", "Der Schacht ist offen. Er geht achthundert Meter nach unten."]},
	"descent": {"title": "HINAB", "at": Vector2(0.91, 0.60), "needs": ["chain"], "arena": "factory", "mode": "convoy", "hard": 1, "foes": 0.75, "hull": 0.7, "pay": 500,
		"text": ["nova", "Auf dem Transporter liegt alles, was wir an Sprengstoff haben. Bring ihn hinunter bis vor den Kern."],
		"radio": [[8.0, "rex", "Achthundert Meter Fabrik. Und alles davon will uns umbringen."], [90.0, "nova", "Die Schneidelaser fahren hin und zurück. Spring hindurch."]],
		"boss_says": ["prometheus", "HIER ENDET EURE STRASSE."], "won": ["nova", "Die Ladung sitzt. Es weiß, dass du kommst."]},
	"prometheus": {"title": "PROMETHEUS", "at": Vector2(0.95, 0.84), "needs": ["descent"], "arena": "factory", "mode": "finale", "hard": 1, "foes": 1.0, "hull": 1.8, "pay": 1500, "legend": true,
		"text": ["rex", "Drei Körper hat es noch. Ich nehme sie ihm alle. Nova, wenn das schiefgeht … nein. Das geht nicht schief."],
		"radio": [[6.0, "prometheus", "ICH WAR DER FRIEDEN. IHR HABT MICH ZUM KRIEG GEMACHT."], [14.0, "rex", "Und jetzt mache ich dich zu Schrott."]],
		"boss_says": ["prometheus", "ERSTER KÖRPER. BEREIT."], "won": ["nova", "Es ist still, Rex. Zum ersten Mal seit zwanzig Jahren ist es einfach nur still. Komm nach Hause."]},
}
## The core jumps from one body to the next.
const BODIES := [11, 12, 3]
const JUMP_WORDS := ["", "ZWEITER KÖRPER. ICH LERNE.", "LETZTER KÖRPER. ICH … HABE ANGST."]
const FINALE_AT := 75.0
const WHO := {"rex": ["REX", Color("ffb347")], "nova": ["NOVA", Color("5fe3ff")], "prometheus": ["PROMETHEUS", Color("ff5a3c")]}
const TALK := 6.5


static func node(id: String) -> Dictionary:
	return NODES.get(id, {})


static func done(progress: ProgressState, id: String) -> bool:
	return id in progress.campaign_done


static func open(progress: ProgressState, id: String) -> bool:
	var needs: Array = NODES[id].needs
	return needs.is_empty() or needs.any(func(before): return before in progress.campaign_done)


static func finished(progress: ProgressState) -> bool:
	return "prometheus" in progress.campaign_done


static func factor(game, key: String) -> float:
	return float(node(game.campaign).get(key, 1.0))


static func boss_name(game, kind: int) -> String:
	return "PROMETHEUS  ·  KÖRPER %d" % (mini(game.bosses_down, BODIES.size() - 1) + 1) if node(game.campaign).get("mode", "") == "finale" else str(BossAttacks.NAMES[kind])


## The mission to offer first: the first open one of the main road that is not won yet.
static func next(progress: ProgressState) -> String:
	for side in [false, true]:
		for id: String in NODES:
			if open(progress, id) and not done(progress, id) and NODES[id].get("side", false) == side:
				return id
	return "prometheus"


static func launch(game, id: String) -> void:
	var plan := node(id)
	game.campaign = id
	game.progress.enter(plan.arena, plan.hard)
	game.next_boss = -1
	if plan.mode == "finale":
		game.start_boss_rush()
		game.boss_order = BODIES
		game.boss_at = FINALE_AT
		game.next_boss = BODIES[0]
	else:
		RunMode.start(game, plan.mode)
		if plan.has("minutes"):
			game.boss_at = plan.minutes * 60.0
		if plan.has("boss"):
			game.next_boss = plan.boss
	game.radio = Radio.new()
	if plan.mode in ["", "finale", "boss_rush"]:
		RunBanner.say(game, plan.title, ArenaCatalog.get_def(plan.arena).title, Color("ffc873"), false, 3.4)
	game.build_hud()


static func leave(game) -> void:
	if game.campaign.is_empty():
		return
	game.campaign = ""
	game.next_boss = -1
	game.boss_order = []


## Writes a victory down. Returns what it brought: scrap, whether it was the first, and the arena it opened.
static func win(game) -> Dictionary:
	var progress: ProgressState = game.progress
	var id: String = game.campaign
	var plan := node(id)
	var first := not done(progress, id)
	var out := {"first": first, "scrap": 0, "arena": ""}
	if not first:
		return out
	progress.campaign_done.append(id)
	out.scrap = plan.pay
	progress.scrap += plan.pay
	if not progress.is_arena_unlocked(plan.arena):
		progress.unlocked_goals.append("arena_" + plan.arena)
		out.arena = ArenaCatalog.get_def(plan.arena).title
	if plan.get("part", false) or plan.get("legend", false):
		var part := MechParts.draw(progress, game.dice, 1.0 if plan.get("legend", false) else 0.0)
		if part != "":
			MechParts.take(game, part)
	return out


## What is said over the radio during a run. Written so that nothing is lost while the cards are up.
class Radio:
	extends RefCounted
	var at := 0
	var who := ""
	var text := ""
	var since := 0.0
	var waiting: Array = []
	var bosses := 0

	func say(speaker: String, words: String) -> void:
		waiting.append([speaker, words])

	func update(game, delta: float) -> void:
		var plan := Campaign.node(game.campaign)
		if plan.is_empty():
			return
		var lines: Array = plan.radio
		if at < lines.size() and game.elapsed >= lines[at][0]:
			say(lines[at][1], lines[at][2])
			at += 1
		var seen: int = game.bosses_down + (1 if game.boss_spawned else 0)
		if seen > bosses:
			bosses = seen
			if bosses == 1:
				say(plan.boss_says[0], plan.boss_says[1])
			elif plan.mode == "finale" and bosses <= Campaign.BODIES.size():
				say("prometheus", Campaign.JUMP_WORDS[bosses - 1])
		since += delta
		if text != "" and since > Campaign.TALK:
			text = ""
		if text == "" and not waiting.is_empty():
			var next_one: Array = waiting.pop_front()
			who = next_one[0]
			text = next_one[1]
			since = 0.0
			game.play_sfx(&"menu_confirm" if who != "prometheus" else &"alarm", Vector2.INF, 1.2 if who != "prometheus" else 0.45)
