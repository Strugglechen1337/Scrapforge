extends RefCounted
class_name UpgradeState

var levels: Dictionary = {}
## What a pilot or a tank can learn. Empty for a mech, which can carry every module.
var pool: Array = []
## Modules banished for the rest of this run.
var banned: Array[String] = []

func level(id: String) -> int:
	return int(levels.get(id, 0))

const ARM_WEAPONS = ["minigun", "laser", "flamethrower", "plasma", "autocannon", "railgun", "cryo", "disc"]
const EVOLVED_ARM_WEAPONS = {
	"vulcan": "minigun",
	"prism_laser": "laser",
	"inferno": "flamethrower",
	"singularity": "plasma",
	"titan_cannon": "autocannon",
	"gauss": "railgun",
	"blizzard": "cryo",
	"buzzstorm": "disc",
}
## The weapon must be complete, its partner only this far.
const EVOLUTION_SUPPORT_LEVEL := 3
const EVOLUTIONS = {
	"swarm": {"weapon": "rocket", "support": "radar"},
	"vulcan": {"weapon": "minigun", "support": "cooldown"},
	"prism_laser": {"weapon": "laser", "support": "sensor"},
	"inferno": {"weapon": "flamethrower", "support": "thruster"},
	"singularity": {"weapon": "plasma", "support": "magnet"},
	"bastion": {"weapon": "turret", "support": "shield"},
	"hive_drone": {"weapon": "drone", "support": "cooldown"},
	"shredder": {"weapon": "saw", "support": "armor"},
	"titan_cannon": {"weapon": "autocannon", "support": "armor"},
	"gauss": {"weapon": "railgun", "support": "radar"},
	"barrage": {"weapon": "mortar", "support": "sensor"},
	"storm": {"weapon": "tesla", "support": "battery"},
	"blizzard": {"weapon": "cryo", "support": "repair"},
	"minefield": {"weapon": "mines", "support": "breaker"},
	"buzzstorm": {"weapon": "disc", "support": "spikes"},
}


## The weapon whose model and sound an evolution uses. The swarm launcher has its own.
static func base_of(id: String) -> String:
	return EVOLUTIONS[id]["weapon"] if EVOLUTIONS.has(id) and id != "swarm" else id


func arm_socket(id: String) -> String:
	var is_arm := id in ARM_WEAPONS or id in EVOLVED_ARM_WEAPONS
	if not is_arm or level(id) == 0:
		return ""
	var arms: Array = []
	for weapon in levels:
		if (weapon in ARM_WEAPONS or weapon in EVOLVED_ARM_WEAPONS) and level(weapon) > 0:
			arms.append(weapon)
	var index := arms.find(id)
	return "right_arm" if index == 0 else "left_arm"

func banish(id: String) -> bool:
	if id in banned or EVOLUTIONS.has(id):
		return false
	banned.append(id)
	return true


func can_upgrade(id: String) -> bool:
	if id in banned:
		return false
	if not pool.is_empty():
		if id not in pool or level(id) >= 5:
			return false
		if id in PilotCatalog.GUNS and level(id) == 0:
			return PilotCatalog.GUNS.filter(func(gun): return level(gun) > 0).size() < PilotCatalog.MAX_GUNS
		return true
	for evo_id in EVOLUTIONS:
		if EVOLUTIONS[evo_id]["weapon"] == id and level(evo_id) > 0:
			return false
	if level(id) >= 5:
		return false
	if id in ARM_WEAPONS and level(id) == 0:
		var count := 0
		for weapon in ARM_WEAPONS:
			if level(weapon) > 0:
				count += 1
		for evo_id in EVOLVED_ARM_WEAPONS:
			if level(evo_id) > 0:
				count += 1
		return count < 2
	return true

func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	levels[id] = level(id) + 1
	return true

func can_evolve_id(evo_id: String) -> bool:
	if not pool.is_empty() or not EVOLUTIONS.has(evo_id) or level(evo_id) > 0:
		return false
	var recipe: Dictionary = EVOLUTIONS[evo_id]
	return level(recipe["weapon"]) == 5 and level(recipe["support"]) >= EVOLUTION_SUPPORT_LEVEL

func available_evolutions() -> Array[String]:
	var result: Array[String] = []
	for evo_id: String in EVOLUTIONS:
		if can_evolve_id(evo_id):
			result.append(evo_id)
	return result

func can_evolve() -> bool:
	return not available_evolutions().is_empty()

func evolve_id(evo_id: String) -> bool:
	if not can_evolve_id(evo_id):
		return false
	var recipe: Dictionary = EVOLUTIONS[evo_id]
	levels[recipe["weapon"]] = 0
	levels[evo_id] = 1
	return true

func evolve() -> bool:
	var avail := available_evolutions()
	if avail.is_empty():
		return false
	return evolve_id(avail[0])
