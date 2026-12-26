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
		"boss_kind": 3,
		"boss_title": "WARNUNG // BOSS: APOCALYPSE",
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
		"boss_kind": 3,
		"boss_title": "WARNUNG // BOSS: APOCALYPSE",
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
		"boss_kind": 5,
		"boss_title": "WARNUNG // BOSS: TITAN-GOLIATH",
		"has_unique_scene": true,
	},
}


static func get_def(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS["ruins"])


static func has_rain(id: String) -> bool:
	return bool(get_def(id)["rain"])


static func has_city(id: String) -> bool:
	return bool(get_def(id).get("city", false))


static func boss_kind(id: String) -> int:
	return int(get_def(id)["boss_kind"])


static func has_unique_scene(id: String) -> bool:
	return bool(get_def(id).get("has_unique_scene", false))
