extends RefCounted
class_name ArenaCatalog

const ARENA_IDS := ["ruins", "foundry", "rainyard", "base", "graveyard", "icewaste", "reactor", "factory"]
const ARENAS := {
	"ruins": {
		"title": "RUINENSTADT",
		"short": "RUINEN",
		"subtitle": "STADTGEBIET · STAUB",
		"desc": "Zerbombte Straßen. Die letzten Häuser stürzen ein, wenn du hindurchläufst.",
		"site": "ruins",
		"fog_color": Color("6e5f4e"),
		"ambient_tint": Color("a7adb8"),
		"sun_color": Color("ffe2bd"),
		"sun": 1.5, "ambient": 0.42, "rim": 0.22,
		"fog": Vector2(21.0, 62.0),
		"bosses": [BossAttacks.APOCALYPSE, BossAttacks.REAPER, BossAttacks.HELLBRINGER],
	},
	"foundry": {
		"title": "SCHROTT-HALLE",
		"short": "HALLE",
		"subtitle": "WERKHALLE · NACHTSCHICHT",
		"desc": "Halbfertige Mechs, schweißende Roboterarme und Kistenstapel. Alles im Weg, nichts hält stand.",
		"site": "hall",
		"fog_color": Color("10151b"),
		"ambient_tint": Color("9ea6ab"),
		"sun_color": Color("e6e6de"),
		"sun": 1.15, "ambient": 0.40, "rim": 0.35,
		"fog": Vector2(22.0, 52.0),
		"bosses": [BossAttacks.APOCALYPSE, BossAttacks.HELLBRINGER, BossAttacks.IRON_SWARM],
	},
	"rainyard": {
		"title": "VERLADEHOF",
		"short": "HOF",
		"subtitle": "AUSSENGELÄNDE · GLEISE",
		"desc": "Containerstapel, Güterwagen und Portalkräne hinter hohen Mauern. Sturm-Drohnen kreisen darüber.",
		"site": "yard",
		"fog_color": Color("79848a"),
		"ambient_tint": Color("a9b4bd"),
		"sun_color": Color("fff0da"),
		"sun": 1.75, "ambient": 0.46, "rim": 0.2,
		"fog": Vector2(24.0, 74.0),
		"bosses": [BossAttacks.GOLIATH, BossAttacks.REAPER, BossAttacks.IRON_SWARM],
	},
	"base": {
		"title": "MILITÄRBASIS",
		"short": "BASIS",
		"subtitle": "SPERRGEBIET · LANDEBAHN",
		"desc": "Kasernen, Tankwagen und Panzer in Reih und Glied. Die Luftwaffe wirft noch immer nach altem Plan.",
		"site": "base",
		"fog_color": Color("8a8a6e"),
		"ambient_tint": Color("aeb4a8"),
		"sun_color": Color("ffeccb"),
		"sun": 1.7, "ambient": 0.45, "rim": 0.2,
		"fog": Vector2(24.0, 72.0),
		"bosses": [BossAttacks.APOCALYPSE, BossAttacks.GOLIATH, BossAttacks.HELLBRINGER],
	},
	"graveyard": {
		"title": "MECH-FRIEDHOF",
		"short": "FRIEDHOF",
		"subtitle": "SCHROTTFELD · ABENDROT",
		"desc": "Hier liegen die Giganten des letzten Kriegs. Nicht alle von ihnen sind wirklich tot.",
		"site": "graveyard",
		"fog_color": Color("6b4636"),
		"ambient_tint": Color("a99aa6"),
		"sun_color": Color("ffcaa0"),
		"sun": 1.45, "ambient": 0.46, "rim": 0.3,
		"fog": Vector2(21.0, 60.0),
		"bosses": [BossAttacks.REAPER, BossAttacks.GOLIATH, BossAttacks.IRON_SWARM],
	},
	"icewaste": {
		"title": "EISWÜSTE",
		"short": "EIS",
		"subtitle": "GLETSCHER · DAUERFROST",
		"desc": "Eine verlassene Forschungsstation. Auf dem Eis rutscht dein Mech weiter, als dir lieb ist.",
		"site": "ice",
		"fog_color": Color("a9bccb"),
		"ambient_tint": Color("a6bdd6"),
		"sun_color": Color("eaf3ff"),
		"sun": 1.15, "ambient": 0.42, "rim": 0.25,
		"fog": Vector2(22.0, 60.0),
		"bosses": [BossAttacks.GOLIATH, BossAttacks.REAPER, BossAttacks.APOCALYPSE],
	},
	"reactor": {
		"title": "ATOMKRAFTWERK",
		"short": "REAKTOR",
		"subtitle": "SPERRZONE · STRAHLUNG",
		"desc": "Der Kern glüht noch. Aus den Kühlkanälen steigen giftige Wolken und ziehen über das Gelände.",
		"site": "reactor",
		"fog_color": Color("62705c"),
		"ambient_tint": Color("a3b5a6"),
		"sun_color": Color("eef0cf"),
		"sun": 1.45, "ambient": 0.42, "rim": 0.28,
		"fog": Vector2(22.0, 66.0),
		"bosses": [BossAttacks.HELLBRINGER, BossAttacks.APOCALYPSE, BossAttacks.IRON_SWARM],
	},
	"factory": {
		"title": "UNTERGRUND-FABRIK",
		"short": "FABRIK",
		"subtitle": "TIEFE EBENE · VOLLBETRIEB",
		"desc": "Hier baut die Maschine ihre Armee. Schneidelaser fahren durch die Hallen: Spring mit dem Schub hindurch.",
		"site": "factory",
		"fog_color": Color("150f0d"),
		"ambient_tint": Color("a89c96"),
		"sun_color": Color("ffdcc0"),
		"sun": 1.05, "ambient": 0.40, "rim": 0.4,
		"fog": Vector2(20.0, 48.0),
		"bosses": [BossAttacks.IRON_SWARM, BossAttacks.HELLBRINGER, BossAttacks.APOCALYPSE],
	},
}


static func get_def(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS["ruins"])


## Which layout and which models the arena uses, see CityBlocks and SiteLayouts.
static func site(id: String) -> String:
	return get_def(id)["site"]


## The bosses that may show up in this arena.
static func bosses(id: String) -> Array:
	return get_def(id)["bosses"]
