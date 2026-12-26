extends RefCounted
class_name ChassisCatalog

## The ids "vanguard" and "bastion_mech" are older than the names, save files use them.
const CHASSIS_IDS := ["colossus", "vanguard", "assault", "bastion_mech", "artillery"]
const CHASSIS := {
	"colossus": {
		"title": "COLOSSUS MK-II",
		"role": "ALLROUNDER",
		"desc": "Ausgewogener Kampfmech. Startet mit der Minigun.",
		"start_weapon": "minigun",
		"gear": {"minigun": 3, "rocket": 3, "armor": 2, "saw": 3},
		"base_hp": 100.0,
		"base_speed": 190.0,
		"armor_bonus": 0.0,
	},
	"vanguard": {
		"title": "SCOUT MK-I",
		"role": "AUFKLÄRER",
		"desc": "Klein und schnell. Schub lädt 25 % schneller. Startet mit dem Laser.",
		"start_weapon": "laser",
		"gear": {"laser": 3},
		"base_hp": 85.0,
		"base_speed": 225.0,
		"armor_bonus": 0.0,
		"dash": 1.25,
		"size": 0.94,
		"sockets": {
			"left_arm": Vector3(0, -0.02, 0.36), "right_arm": Vector3(0, -0.02, 0.36),
			"left_shoulder": Vector3(0.05, 0.32, -0.06), "right_shoulder": Vector3(-0.05, 0.32, -0.06),
			"head": Vector3(0, 0.98, -0.02), "back": Vector3(0, 0.46, -0.36), "core": Vector3(0, 0.28, 0.26),
		},
	},
	"assault": {
		"title": "ASSAULT MK-III",
		"role": "STURM-MECH",
		"desc": "Feuert 18 % schneller. Startet mit dem Raketenwerfer.",
		"start_weapon": "rocket",
		"gear": {"rocket": 3, "minigun": 3},
		"base_hp": 115.0,
		"base_speed": 195.0,
		"armor_bonus": 0.0,
		"fire": 1.18,
		"sockets": {
			"left_shoulder": Vector3(0.03, 0.42, -0.04), "right_shoulder": Vector3(-0.03, 0.42, -0.04),
			"head": Vector3(0, 1.12, -0.04), "back": Vector3(0, 0.50, -0.42), "core": Vector3(0, 0.27, 0.32),
		},
	},
	"bastion_mech": {
		"title": "JUGGERNAUT MK-IV",
		"role": "BELAGERUNGS-TITAN",
		"desc": "Schwere Panzerung (+12 % Schutz). Startet mit dem Flammenwerfer.",
		"start_weapon": "flamethrower",
		"gear": {"flamethrower": 3, "autocannon": 3},
		"size": 1.08,
		"base_hp": 120.0,
		"base_speed": 165.0,
		"armor_bonus": 0.12,
		"sockets": {
			"left_shoulder": Vector3(0.05, 0.46, -0.02), "right_shoulder": Vector3(-0.05, 0.46, -0.02),
			"head": Vector3(0, 1.02, -0.02), "back": Vector3(0, 0.56, -0.56), "core": Vector3(0, 0.30, 0.40),
		},
	},
	"artillery": {
		"title": "ARTILLERY MK-V",
		"role": "FERNKÄMPFER",
		"desc": "Richtet 8 % mehr Schaden an. Startet mit dem Mörser.",
		"start_weapon": "mortar",
		"gear": {"mortar": 4, "autocannon": 3},
		"base_hp": 95.0,
		"base_speed": 172.0,
		"armor_bonus": 0.04,
		"damage": 1.08,
		"size": 1.04,
		"sockets": {
			"left_shoulder": Vector3(0.05, 0.42, -0.02), "right_shoulder": Vector3(-0.05, 0.42, -0.02),
			"head": Vector3(-0.12, 0.90, -0.02), "back": Vector3(-0.16, 0.62, -0.50), "core": Vector3(0, 0.27, 0.38),
		},
	},
	# The rest is never for sale in the hangar: the pilot on foot, and what stands around on the map.
	"pilot": {
		"title": "PILOT", "role": "ZU FUSS", "desc": "", "start_weapon": "carbine", "gear": {},
		"base_hp": 70.0, "base_speed": 222.0, "armor_bonus": 0.0, "dash": 1.5,
	},
	"tank_recon": {
		"title": "SPÄHPANZER", "role": "SCHNELL", "desc": "Flinker Kettenpanzer mit Zwillingskanone.", "start_weapon": "tank_twin", "gear": {},
		"base_hp": 150.0, "base_speed": 238.0, "armor_bonus": 0.10, "turn": 3.0, "track": 1.12, "ram": 240.0,
	},
	"tank_siege": {
		"title": "BELAGERUNGSPANZER", "role": "SCHWER", "desc": "Dicke Panzerung, Räumschild und Haubitze.", "start_weapon": "tank_howitzer", "gear": {},
		"base_hp": 250.0, "base_speed": 170.0, "armor_bonus": 0.28, "turn": 2.0, "track": 1.32, "ram": 420.0,
	},
	"tank_hover": {
		"title": "SCHWEBEPANZER", "role": "WENDIG", "desc": "Gleitet über alles hinweg und feuert Plasma.", "start_weapon": "tank_plasma", "gear": {},
		"base_hp": 160.0, "base_speed": 250.0, "armor_bonus": 0.08, "turn": 3.6, "hover": true, "ram": 160.0,
	},
	"salvaged": {
		"title": "GEBORGENER MECH", "role": "ZUSAMMENGEFLICKT", "desc": "Läuft noch. Gatling und Raketenwerfer sind schon montiert.", "start_weapon": "minigun", "gear": {},
		"base_hp": 95.0, "base_speed": 188.0, "armor_bonus": 0.0, "skin": "standard",
	},
	"prototype": {
		"title": "PROTOTYP X-01", "role": "LEGENDÄR", "desc": "Energieklingen, Gatling und Raketen aus eigener Hand.", "start_weapon": "minigun", "gear": {},
		"base_hp": 240.0, "base_speed": 238.0, "armor_bonus": 0.20, "dash": 1.6, "fire": 1.25, "damage": 1.25, "size": 1.05, "skin": "prototype",
		"sockets": {"left_shoulder": Vector3(0.16, 0.44, -0.10), "right_shoulder": Vector3(-0.16, 0.44, -0.10)},
	},
	"titan": {
		"title": "TITAN OMEGA", "role": "LEGENDÄR", "desc": "Schulter-Railgun, Raketenwand und Siegesschild.", "start_weapon": "minigun", "gear": {},
		"base_hp": 360.0, "base_speed": 178.0, "armor_bonus": 0.35, "damage": 1.4, "size": 1.14, "skin": "titan",
		"sockets": {"left_shoulder": Vector3(0.18, 0.46, -0.06), "right_shoulder": Vector3(-0.18, 0.46, -0.06), "back": Vector3(0, 0.56, -0.56)},
	},
}


static func get_def(id: String) -> Dictionary:
	return CHASSIS.get(id, CHASSIS["colossus"])


## Whether this is a mech, with legs and sockets.
static func is_mech(id: String) -> bool:
	return id in CHASSIS_IDS or get_def(id).has("skin")


static func start_weapon(id: String) -> String:
	return str(get_def(id)["start_weapon"])


static func base_hp(id: String) -> float:
	return float(get_def(id)["base_hp"])


static func base_speed(id: String) -> float:
	return float(get_def(id)["base_speed"])


static func armor_bonus(id: String) -> float:
	return float(get_def(id)["armor_bonus"])


## Strengths of one chassis: "dash" recharge, "fire" rate, "damage".
static func factor(id: String, key: String) -> float:
	return float(get_def(id).get(key, 1.0))


## What the mech wears in the base.
static func show_gear(id: String) -> Dictionary:
	return (get_def(id)["gear"] as Dictionary).duplicate()


## Where a weapon sits on this body, if it differs from the Colossus.
static func socket(id: String, socket_name: String, fallback: Vector3) -> Vector3:
	return get_def(id).get("sockets", {}).get(socket_name, fallback)
