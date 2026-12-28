class_name PilotCatalog
extends RefCounted
## The two pilots and what they can carry. On foot and in a tank every level-up draws from its own pool.

const IDS := ["rex", "nova"]
const TANKS := ["tank_recon", "tank_siege", "tank_hover"]
const PILOTS := {
	"rex": {
		"title": "REX", "role": "FRONTKÄMPFER", "model": "m", "start_weapon": "carbine",
		"ability": "charge",
		"desc": "Zäher Veteran: +15 Leben, Karabiner. Fähigkeit: Sprengladung.",
		"hp": 15.0, "speed": 0.0,
	},
	"nova": {
		"title": "NOVA", "role": "SPÄHERIN", "model": "f", "start_weapon": "smg",
		"ability": "cloak",
		"desc": "Schnell: +10 % Tempo, Maschinenpistole. Fähigkeit: Tarnfeld.",
		"hp": 0.0, "speed": 0.10,
	},
}

const GUNS := ["carbine", "smg", "sniper", "shotgun", "arc_pistol", "launcher"]
## More guns than this nobody can carry.
const MAX_GUNS := 3
const FOOT_POOL := ["carbine", "smg", "sniper", "shotgun", "arc_pistol", "launcher", "grenade", "knife", "vest", "boots", "radar", "magnet"]
const TANK_GUNS := {"tank_recon": "tank_twin", "tank_siege": "tank_howitzer", "tank_hover": "tank_plasma"}
const TANK_POOL := ["coax", "loader", "plating", "engine", "radar", "magnet"]
## Everything with a data file that is no part of a mech.
const GEAR := ["carbine", "smg", "sniper", "shotgun", "arc_pistol", "launcher", "grenade", "knife", "vest", "boots", "tank_twin", "tank_howitzer", "tank_plasma", "coax", "loader", "plating", "engine"]

## Same ids as the liveries of the mechs.
const OUTFITS := ["standard", "desert", "hazard", "arctic", "blackops"]
const OUTFIT_TITLES := {"standard": "STANDARD", "desert": "WÜSTE", "hazard": "GEFAHRGUT", "arctic": "ARKTIS", "blackops": "BLACK OPS"}

## Colour of the visor per outfit; the others keep their cyan.
const VISORS := {"blackops": Color(1.0, 0.14, 0.08, 1.0), "desert": Color(1.0, 0.50, 0.12, 1.0), "hazard": Color(1.0, 0.80, 0.25, 1.0)}

## What lies around on the map, and how often.
const HULLS := {"tank_recon": 14, "tank_siege": 8, "tank_hover": 8, "salvaged": 80, "prototype": 3, "titan": 3}
const LEGENDARY := ["prototype", "titan"]


static func get_def(id: String) -> Dictionary:
	return PILOTS.get(id, PILOTS["rex"])


static func model(pilot: String) -> String:
	return get_def(pilot).model


static func is_tank(body: String) -> bool:
	return TANK_GUNS.has(body)


static func tank_pool(body: String) -> Array:
	return [TANK_GUNS[body]] + TANK_POOL


## Draws a hull. `luck` adds to the weight of each legendary one.
static func draw_hull(luck := 0.0, roll := -1.0, tanks := true) -> String:
	var total := 0.0
	for id: String in HULLS:
		if tanks or not is_tank(id):
			total += HULLS[id] + (luck if id in LEGENDARY else 0.0)
	var left := (randf() if roll < 0.0 else roll) * total
	for id: String in HULLS:
		if is_tank(id) and not tanks:
			continue
		left -= HULLS[id] + (luck if id in LEGENDARY else 0.0)
		if left < 0.0:
			return id
	return "salvaged"
