class_name ModuleStats
extends RefCounted
## The one place that knows what a module does at which level. Weapons read their numbers
## here and the upgrade cards print the same numbers, so a card can never lie.
## Damage per hit lives in data/*.tres (`values`); 50 units are one metre.

const FIRE_RATE_STEP := 0.10
const CRIT_STEP := 0.06
const CRIT_DAMAGE := 2.0
const REACH_STEP := 0.06
const ARMOR_STEP := 0.06
const ARMOR_CAP := 0.65
const SPEED_STEP := 12.0
const DASH_STEP := 0.08
const BASE_PICKUP := 70.0
const MAGNET_STEP := 40.0
const SENSOR_PICKUP_STEP := 20.0
const SPLASH_SHARE := 0.6

const GUN_INTERVAL := 0.65
const INTERVALS := {
	"laser": 0.65, "prism_laser": 0.55, "flamethrower": 0.18, "inferno": 0.14, "plasma": 1.4,
	"singularity": 1.15, "turret": 0.65, "bastion": 0.42, "drone": 0.65, "hive_drone": 0.38,
	"minigun": 0.65, "vulcan": 0.42, "swarm": 0.65, "autocannon": 0.95, "titan_cannon": 0.6,
	"railgun": 1.9, "gauss": 1.3, "mortar": 2.1, "barrage": 1.6,
}


# ---- Support modules ----

static func fire_rate(state: UpgradeState) -> float:
	return 1.0 + state.level("cooldown") * FIRE_RATE_STEP

static func interval(id: String, state: UpgradeState) -> float:
	return INTERVALS[id] / fire_rate(state)

static func crit_chance(state: UpgradeState) -> float:
	return state.level("radar") * CRIT_STEP

static func roll_crit(state: UpgradeState) -> bool:
	var chance := crit_chance(state)
	return chance > 0.0 and randf() < chance

## Scales the range and the blast size of every weapon.
static func reach(state: UpgradeState) -> float:
	return 1.0 + state.level("sensor") * REACH_STEP

static func armor(level: int, chassis_bonus := 0.0) -> float:
	return minf(ARMOR_CAP, level * ARMOR_STEP + chassis_bonus)

static func shield_time(level: int) -> float:
	return 0.4 + level * 0.12

static func shield_recharge(level: int) -> float:
	return 10.0 - level

static func dash_cooldown(level: int) -> float:
	return PlayerDash.COOLDOWN * (1.0 - level * DASH_STEP)

static func pickup_range(state: UpgradeState, hangar_bonus := 0.0) -> float:
	return BASE_PICKUP + state.level("magnet") * MAGNET_STEP + state.level("sensor") * SENSOR_PICKUP_STEP + 2.0 * hangar_bonus


# ---- Weapons ----

## Projectiles, beams or blades per salvo.
static func salvo(id: String, level: int) -> int:
	match id:
		"minigun", "turret":
			return 3 if level >= 5 else (2 if level >= 3 else 1)
		"rocket":
			return 3 if level >= 5 else 1
		"plasma", "autocannon", "mortar":
			return 2 if level >= 5 else 1
		"drone":
			return 4 if level >= 5 else (3 if level >= 3 else 2)
		"saw":
			return level
		"vulcan", "titan_cannon":
			return 3
		"swarm", "barrage":
			return 5
		"bastion":
			return 4
		"hive_drone", "shredder":
			return 6
	return 1

## Enemies a projectile passes through before it stops.
static func pierce(id: String, level: int) -> int:
	match id:
		"minigun":
			return 2 if level >= 4 else 1
		"vulcan":
			return 3
		"bastion":
			return 1
	return 0

## Every how many gun salvos a rocket leaves the launcher.
static func rocket_every(level: int) -> int:
	return 2 if level >= 3 else 3

static func blast_radius(id: String, level: int) -> float:
	match id:
		"rocket":
			return 45.0 + level * 9.0
		"plasma":
			return 75.0 + (level - 1) * 12.0
		"swarm":
			return 64.0
		"singularity":
			return 175.0
		"autocannon":
			return 45.0 + level * 6.0
		"titan_cannon":
			return 95.0
		"mortar":
			return 90.0 + (level - 1) * 10.0
		"barrage":
			return 110.0
	return 0.0

static func weapon_range(id: String, level: int) -> float:
	match id:
		"laser":
			return 650.0 + (level - 1) * 35.0
		"prism_laser":
			return 900.0
		"flamethrower":
			return 220.0 + (level - 1) * 20.0
		"inferno":
			return 340.0
		"railgun":
			return 800.0 + (level - 1) * 50.0
		"gauss":
			return 1200.0
	return 0.0

## Half the width of a beam.
static func beam_width(id: String, level: int) -> float:
	match id:
		"laser":
			return 23.0 + (level - 1) * 4.5
		"prism_laser":
			return 54.0
		"railgun":
			return 24.0 + (level - 1) * 2.0
		"gauss":
			return 48.0
	return 0.0


# ---- Cards ----

## What the module does at this level, as label -> text.
static func rows(id: String, level: int, definition: UpgradeDefinition, base_speed := 190.0, damage_scale := 1.0) -> Dictionary:
	if level <= 0:
		return {}
	var out := {}
	var hit := roundi(definition.values[level - 1] * damage_scale)
	match id:
		"shield":
			out["Blockt alles für"] = "%s s" % _num(shield_time(level))
			out["Ladezeit"] = "%s s" % _num(shield_recharge(level))
		"thruster":
			out["Tempo"] = "+%d %%" % roundi(level * SPEED_STEP / base_speed * 100.0)
			out["Schub lädt in"] = "%s s" % _num(dash_cooldown(level))
		"armor":
			out["Weniger Schaden"] = "%d %%" % roundi(armor(level) * 100.0)
		"magnet":
			out["Sammelradius"] = "+%s m" % _num(level * MAGNET_STEP / 50.0)
		"cooldown":
			out["Feuerrate"] = "+%d %%" % roundi(level * FIRE_RATE_STEP * 100.0)
		"radar":
			out["Kritische Treffer"] = "%d %%" % roundi(level * CRIT_STEP * 100.0)
		"sensor":
			out["Reichweite, Radius"] = "+%d %%" % roundi(level * REACH_STEP * 100.0)
			out["Sammelradius"] = "+%s m" % _num(level * SENSOR_PICKUP_STEP / 50.0)
		"flamethrower", "inferno":
			var per_second: float = definition.values[level - 1] * damage_scale * 0.18 / INTERVALS[id]
			out["Schaden/s"] = str(roundi(per_second))
			out["Reichweite"] = "%s m" % _num(weapon_range(id, level) / 50.0)
		"saw", "shredder":
			out["Klingen"] = str(salvo(id, level))
			out["Schaden/s"] = str(hit)
		_:
			var count := salvo(id, level)
			out["Schaden"] = str(hit) if count == 1 else "%d × %d" % [count, hit]
			if pierce(id, level) > 0:
				out["Durchschlag"] = str(pierce(id, level))
			if id in ["railgun", "gauss"]:
				out["Durchschlag"] = "alle"
			if id == "rocket":
				out["Rakete alle"] = "%s s" % _num(GUN_INTERVAL * rocket_every(level))
			if blast_radius(id, level) > 0.0:
				out["Explosion"] = "%s m" % _num(blast_radius(id, level) / 50.0)
			if weapon_range(id, level) > 0.0:
				out["Reichweite"] = "%s m" % _num(weapon_range(id, level) / 50.0)
	return out

## The evolution this module leads to. A support with two recipes names the weapon you carry.
static func evolution_for(id: String, state: UpgradeState) -> String:
	var fallback := ""
	for evo_id: String in UpgradeState.EVOLUTIONS:
		var recipe: Dictionary = UpgradeState.EVOLUTIONS[evo_id]
		if recipe["weapon"] == id:
			return evo_id if state.level(evo_id) == 0 else ""
		if recipe["support"] == id and state.level(evo_id) == 0:
			if state.level(recipe["weapon"]) > 0:
				return evo_id
			if fallback.is_empty() and state.can_upgrade(recipe["weapon"]):
				fallback = evo_id
	return fallback

static func _num(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")
