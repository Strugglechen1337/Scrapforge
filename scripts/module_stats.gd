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
	"tesla": 1.25, "storm": 0.95, "cryo": 0.2, "blizzard": 0.2, "mines": 1.7, "minefield": 1.9, "disc": 1.6, "buzzstorm": 1.5,
	"carbine": 0.34, "smg": 0.15, "sniper": 1.5, "shotgun": 1.0, "arc_pistol": 0.8, "launcher": 2.4, "grenade": 3.2, "knife": 0.55,
	"tank_twin": 0.42, "tank_howitzer": 1.9, "tank_plasma": 1.05, "coax": 0.16,
}
const LOADER_STEP := 0.10
const BATTERY_STEP := 0.06
const REPAIR_STEP := 0.35
const BREAKER_STEP := 0.10
const SPIKE_REACH := 14.0
const VEST_LIFE := 14.0
const VEST_ARMOR := 0.04
const PLATING_HULL := 30.0
const PLATING_ARMOR := 0.05
const BOOTS_SPEED := 14.0
const ENGINE_SPEED := 13.0


# ---- Support modules ----

static func fire_rate(state: UpgradeState) -> float:
	return 1.0 + state.level("cooldown") * FIRE_RATE_STEP + state.level("loader") * LOADER_STEP

static func interval(id: String, state: UpgradeState) -> float:
	return INTERVALS[id] / fire_rate(state)

static func crit_chance(state: UpgradeState) -> float:
	return state.level("radar") * CRIT_STEP

static func roll_crit(state: UpgradeState, rng: RandomNumberGenerator = null) -> bool:
	var chance := crit_chance(state)
	return chance > 0.0 and (rng.randf() if rng != null else randf()) < chance

## Scales the range and the blast size of every weapon.
static func reach(state: UpgradeState) -> float:
	return 1.0 + state.level("sensor") * REACH_STEP

static func armor(level: int, chassis_bonus := 0.0) -> float:
	return minf(ARMOR_CAP, level * ARMOR_STEP + chassis_bonus)

## Hull or life that upgrades of the current run add.
static func extra_hull(state: UpgradeState) -> float:
	return state.level("vest") * VEST_LIFE + state.level("plating") * PLATING_HULL

static func total_armor(state: UpgradeState, body_bonus: float) -> float:
	return armor(state.level("armor"), body_bonus + state.level("vest") * VEST_ARMOR + state.level("plating") * PLATING_ARMOR)

static func speed_bonus(state: UpgradeState) -> float:
	return state.level("thruster") * SPEED_STEP + state.level("boots") * BOOTS_SPEED + state.level("engine") * ENGINE_SPEED

## Share of damage that energy cells add to every weapon.
static func damage_boost(state: UpgradeState) -> float:
	return state.level("battery") * BATTERY_STEP

## Extra share of damage against bosses and elites, from this run and from the laboratory.
static func boss_bonus(state: UpgradeState, progress: ProgressState) -> float:
	return state.level("breaker") * BREAKER_STEP + progress.level("hunter") * 0.06

## Hull that comes back per second.
static func repair_rate(game) -> float:
	if Mutations.has(game, "rust"):
		return 0.0
	return game.state.level("repair") * REPAIR_STEP + game.progress.part_sum("repair") + game.progress.level("nanobots") * 0.12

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
		"carbine":
			return 2 if level >= 4 else 1
		"shotgun":
			return 4 + level
		"arc_pistol":
			return 2 + level
		"tank_twin":
			return 2 if level >= 3 else 1
		"rocket":
			return 3 if level >= 5 else 1
		"mines":
			return 3 if level >= 5 else (2 if level >= 3 else 1)
		"disc":
			return 3 if level >= 5 else (2 if level >= 3 else 1)
		"minefield", "buzzstorm":
			return 6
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

## Lightning bolts per discharge, and how many enemies each of them reaches.
static func bolts(id: String) -> int:
	return 3 if id == "storm" else 1

static func jumps(id: String, level: int) -> int:
	return 6 if id == "storm" else 2 + level

## Share of its speed that a cold enemy loses.
static func slow(id: String, level: int) -> float:
	return 0.80 if id == "blizzard" else 0.30 + level * 0.06

## Enemies a projectile passes through before it stops.
static func pierce(id: String, level: int) -> int:
	match id:
		"minigun":
			return 2 if level >= 4 else 1
		"vulcan":
			return 3
		"carbine":
			return 1 if level >= 3 else 0
		"sniper":
			return 2 + level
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
		"launcher":
			return 85.0 + level * 9.0
		"grenade":
			return 85.0 + level * 10.0
		"tank_twin":
			return 38.0 + level * 5.0
		"tank_howitzer":
			return 105.0 + level * 11.0
		"tank_plasma":
			return 70.0 + level * 9.0
		"barrage":
			return 110.0
		"mines":
			return 78.0 + level * 8.0
		"minefield":
			return 125.0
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
		"tesla":
			return 300.0 + level * 18.0
		"storm":
			return 460.0
		"cryo":
			return 215.0 + (level - 1) * 18.0
		"blizzard":
			return 330.0
		"arc_pistol":
			return 300.0 + level * 20.0
		"knife":
			return 62.0 + level * 7.0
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
	var hit := roundi(definition.values[level - 1] * damage_scale) if definition.values.size() >= level else 0
	match id:
		"shield":
			out["Blockt alles für"] = "%s s" % _num(shield_time(level))
			out["Ladezeit"] = "%s s" % _num(shield_recharge(level))
		"thruster":
			out["Tempo"] = "+%d %%" % roundi(level * SPEED_STEP / base_speed * 100.0)
			out["Schub lädt in"] = "%s s" % _num(dash_cooldown(level))
		"armor":
			out["Weniger Schaden"] = "%d %%" % roundi(armor(level) * 100.0)
		"vest":
			out["Leben"] = "+%d" % roundi(level * VEST_LIFE)
			out["Weniger Schaden"] = "%d %%" % roundi(level * VEST_ARMOR * 100.0)
		"plating":
			out["Hülle"] = "+%d" % roundi(level * PLATING_HULL)
			out["Weniger Schaden"] = "%d %%" % roundi(level * PLATING_ARMOR * 100.0)
		"boots", "engine":
			out["Tempo"] = "+%d %%" % roundi(level * (BOOTS_SPEED if id == "boots" else ENGINE_SPEED) / base_speed * 100.0)
			if id == "boots":
				out["Rolle lädt in"] = "%s s" % _num(dash_cooldown(level) / 1.5)
			else:
				out["Rammschaden"] = "+%d %%" % (level * 18)
		"loader":
			out["Feuerrate"] = "+%d %%" % roundi(level * LOADER_STEP * 100.0)
		"arc_pistol":
			out["Schaden"] = str(hit)
			out["Überschläge"] = str(salvo(id, level) - 1)
		"magnet":
			out["Sammelradius"] = "+%s m" % _num(level * MAGNET_STEP / 50.0)
		"cooldown":
			out["Feuerrate"] = "+%d %%" % roundi(level * FIRE_RATE_STEP * 100.0)
		"radar":
			out["Kritische Treffer"] = "%d %%" % roundi(level * CRIT_STEP * 100.0)
		"sensor":
			out["Reichweite, Radius"] = "+%d %%" % roundi(level * REACH_STEP * 100.0)
			out["Sammelradius"] = "+%s m" % _num(level * SENSOR_PICKUP_STEP / 50.0)
		"battery":
			out["Schaden"] = "+%d %%" % roundi(level * BATTERY_STEP * 100.0)
		"repair":
			out["Hülle"] = "+%s pro s" % _num(level * REPAIR_STEP, 2)
		"breaker":
			out["Gegen Bosse"] = "+%d %%" % roundi(level * BREAKER_STEP * 100.0)
		"spikes":
			out["Schaden/s"] = str(hit)
		"tesla", "storm":
			out["Schaden"] = str(hit) if bolts(id) == 1 else "%d × %d" % [bolts(id), hit]
			out["Ziele"] = str(jumps(id, level) * bolts(id))
			out["Reichweite"] = "%s m" % _num(weapon_range(id, level) / 50.0)
		"cryo", "blizzard":
			out["Schaden/s"] = str(roundi(definition.values[level - 1] * damage_scale * SpecialWeapons.COLD_SHARE / INTERVALS[id]))
			out["Verlangsamt"] = "%d %%" % roundi(slow(id, level) * 100.0)
			out["Reichweite"] = "%s m" % _num(weapon_range(id, level) / 50.0)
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
	if not state.pool.is_empty():
		return ""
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

static func _num(value: float, digits := 1) -> String:
	return ("%.*f" % [digits, value]).replace(".", ",")
