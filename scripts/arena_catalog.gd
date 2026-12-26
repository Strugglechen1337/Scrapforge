extends RefCounted
class_name ArenaCatalog

const ARENA_IDS := ["ruins", "foundry", "rainyard"]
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
}


static func get_def(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS["ruins"])


## Which layout and which models the arena uses, see CityBlocks and SiteLayouts.
static func site(id: String) -> String:
	return get_def(id)["site"]


## The bosses that may show up in this arena.
static func bosses(id: String) -> Array:
	return get_def(id)["bosses"]
