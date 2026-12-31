class_name DamageReport
extends RefCounted
## Every hit on an enemy goes through here, so the end of a run can show which weapon did the work.

## What is not a module of the build.
const OTHER := {
	"stomp": "STAMPFER", "nuke": "ATOMRAKETE", "city": "EINSTURZ", "bomb": "KETTENREAKTION", "wreck": "BOSS-WRACK",
	"legend": "LEGENDÄRE HÜLLE", "crush": "ÜBERFAHREN", "eject": "NOTAUSSTIEG", "charge": "SPRENGLADUNG", "rack": "RAKETENBATTERIE", "wasp": "DROHNENNEST", "zeus": "ZEUS-SPULE", "reactive": "REAKTIVPANZER", "phoenix": "PHÖNIX-REAKTOR", "hacked": "ÜBERNOMMENE MASCHINEN", "emp": "EMP-WELLE", "artillery": "ARTILLERIE",
	"soldier": "SOLDATEN", "tower": "GESCHÜTZTÜRME", "combo": "KOMBOS", "train": "GÜTERZUG", "metal": "FLÜSSIGES METALL", "strike": "LUFTANGRIFF", "gas": "STRAHLUNG", "beam": "SCHNEIDELASER", "overheat": "ÜBERHITZUNG", "find": "PROTOTYPEN",
}

## Source -> hull taken from enemies in this run. Evolutions count for the weapon they came from.
var dealt := {}
## Weapon -> factor from its mastery, see WeaponMastery.
var skill := {}


## Takes hull from an enemy. What goes beyond its last bit of hull does not count.
static func hit(game, enemy: Dictionary, amount: float, source: String) -> void:
	var dealt: Dictionary = game.report.dealt
	var key: String = UpgradeState.EVOLUTIONS[source]["weapon"] if UpgradeState.EVOLUTIONS.has(source) else source
	amount *= game.report.skill.get(key, 1.0)
	amount = game.finds.amplify(game, enemy, game.combos.amplify(game, enemy, amount, key)) * game.champions.ward(enemy)
	if amount > 0.0:
		enemy["died_of"] = Wrecks3D.style_of(key)
	dealt[key] = float(dealt.get(key, 0.0)) + clampf(amount, 0.0, maxf(enemy.hp, 0.0))
	enemy.hp -= amount
	if game.finds.finishes(enemy):
		dealt[key] += enemy.hp
		enemy.hp = 0.0


func total() -> float:
	var sum := 0.0
	for source: String in dealt:
		sum += dealt[source]
	return sum


func share(source: String) -> float:
	var sum := total()
	return float(dealt.get(source, 0.0)) / sum if sum > 0.0 else 0.0


## Sources in order of what they did, as [id, name, damage, share].
func rows(game) -> Array:
	var sum := maxf(total(), 1.0)
	var out := []
	for source: String in dealt:
		if dealt[source] < 1.0:
			continue
		var id := source
		for evo: String in UpgradeState.EVOLUTIONS:
			if UpgradeState.EVOLUTIONS[evo]["weapon"] == source and game.state.level(evo) > 0:
				id = evo
		var title: String = OTHER.get(source, "")
		if title.is_empty():
			title = game.definitions[id].title.to_upper() if game.definitions.has(id) else source.to_upper()
		out.append([id, title, dealt[source], dealt[source] / sum])
	out.sort_custom(func(a, b): return a[2] > b[2])
	return out
