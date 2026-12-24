extends RefCounted
class_name ArenaCatalog

const ARENA_IDS := ["ruins", "foundry", "rainyard"]
const ARENAS := {
	"ruins": {
		"title": "RUINENSTADT",
		"short": "RUINEN",
		"subtitle": "STADTGEBIET · STAUB",
		"desc": "Zerbombte Straßen. Die letzten Häuser stürzen ein, wenn du hindurchläufst.",
		"rain": false,
		"city": true,
		"fog_color": Color("6e5f4e"),
		"ambient_tint": Color("a7adb8"),
		"sun_color": Color("ffe2bd"),
		"floor_tint": Color(1.0, 1.0, 1.0),
		"floor_roughness": 1.0,
		"bosses": [BossAttacks.APOCALYPSE, BossAttacks.REAPER, BossAttacks.HELLBRINGER],
		"has_unique_scene": true,
	},
	"foundry": {
		"title": "SCHROTT-HALLE",
		"short": "HALLE",
		"subtitle": "INDUSTRIEHALLE · NACHT",
		"desc": "Verlassene Werkhalle mit warmen Feuern und Hallenstrahlern.",
		"rain": false,
		"fog_color": Color("0e1726"),
		"ambient_tint": Color("1a2638"),
		"sun_color": Color("9ec5ff"),
		"floor_tint": Color(1.0, 1.0, 1.0),
		"floor_roughness": 0.72,
		"bosses": [BossAttacks.APOCALYPSE, BossAttacks.HELLBRINGER, BossAttacks.IRON_SWARM],
		"has_unique_scene": true,
	},
	"rainyard": {
		"title": "VERLADEHOF",
		"short": "HOF",
		"subtitle": "AUSSENGELÄNDE · REGEN",
		"desc": "Nasser Schrottplatz bei Nachtregen mit Sturm-Drohnen und Belagerungs-Koloss.",
		"rain": true,
		"fog_color": Color("14181e"),
		"ambient_tint": Color("1c2026"),
		"sun_color": Color("b8c4d0"),
		"floor_tint": Color(0.85, 0.87, 0.90),
		"floor_roughness": 0.28,
		"bosses": [BossAttacks.GOLIATH, BossAttacks.REAPER, BossAttacks.IRON_SWARM],
		"has_unique_scene": true,
	},
}


static func get_def(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS["ruins"])


static func has_rain(id: String) -> bool:
	return bool(get_def(id)["rain"])


static func has_city(id: String) -> bool:
	return bool(get_def(id).get("city", false))


## The bosses that may show up in this arena.
static func bosses(id: String) -> Array:
	return get_def(id)["bosses"]


static func has_unique_scene(id: String) -> bool:
	return bool(get_def(id).get("has_unique_scene", false))
