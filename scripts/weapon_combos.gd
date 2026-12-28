class_name WeaponCombos
extends RefCounted
## Two weapons that belong together do more than their sum. A combo needs one part from each side at any
## level; evolutions count as the weapon they came from. DamageReport.hit() asks amplify() about every hit.

const IDS := ["napalm", "ion", "marked", "shatter", "thermo", "conductor", "minegrid", "overcharge", "burnbeam", "shrapnel"]
const DEFS := {
	"napalm": {"title": "NAPALM", "a": ["flamethrower"], "b": ["rocket", "mortar"], "text": "Raketen und Mörser setzen den Boden in Brand"},
	"ion": {"title": "IONISIERT", "a": ["plasma"], "b": ["minigun"], "text": "Plasma macht mürbe: Minigun +50 % Schaden"},
	"marked": {"title": "ZIELMARKIERUNG", "a": ["laser"], "b": ["drone", "turret"], "text": "Drohne und Geschütz: +60 % auf Laserziele"},
	"shatter": {"title": "SPLITTEREIS", "a": ["cryo"], "b": ["autocannon", "railgun", "mortar"], "text": "Schwere Treffer zersplittern Gefrorene, +60 %"},
	"thermo": {"title": "THERMOSCHOCK", "a": ["cryo"], "b": ["flamethrower"], "text": "Feuer auf Gefrorene: Dampfexplosion"},
	"conductor": {"title": "STROMKLINGEN", "a": ["tesla"], "b": ["saw", "disc"], "text": "Klingen verschießen Blitze ringsum"},
	"minegrid": {"title": "MINENGITTER", "a": ["tesla"], "b": ["mines"], "text": "Jede Mine schleudert Blitze auf vier Gegner"},
	"overcharge": {"title": "ÜBERLADUNG", "a": ["plasma"], "b": ["railgun"], "text": "Railgun auf Plasma-Ziele: +45 % & Schockwelle"},
	"burnbeam": {"title": "BRENNSTRAHL", "a": ["flamethrower"], "b": ["laser"], "text": "Laser auf brennende Gegner: +50 % Schaden"},
	"shrapnel": {"title": "SCHRAPNELL-STURM", "a": ["autocannon"], "b": ["disc"], "text": "Scheiben sprengen erschütterte Ziele ringsum"},
}
## Seconds that ionised and marked enemies stay that way.
const LASTS := 4.0
const ION := 1.5
const MARKED := 1.6
const SHATTER := 1.6
const OVERCHARGE := 1.45
const OVERCHARGE_RADIUS := 120.0
const OVERCHARGE_DAMAGE := 32.0
const OVERCHARGE_EVERY := 0.25
const BURNBEAM := 1.5
const SHRAPNEL_RADIUS := 110.0
const SHRAPNEL_DAMAGE := 24.0
const SHRAPNEL_EVERY := 0.28
const SHARD_RADIUS := 105.0
const SHARD_DAMAGE := 26.0
const STEAM_RADIUS := 100.0
const STEAM_DAMAGE := 30.0
const STEAM_EVERY := 0.22
const ARC_REACH := 175.0
const ARC_DAMAGE := 20.0
const ARC_EVERY := 0.4
const GRID_REACH := 270.0
const GRID_BOLTS := 4
const GRID_DAMAGE := 24.0
const FIRE_TIME := 3.6
const FIRE_RADIUS := 74.0
const FIRE_DPS := 30.0
const FIRE_EVERY := 0.8
const MOST_FIRES := 4

## Which combos the build of this run has right now.
var active: Array[String] = []
var known: Array[String] = []
## Burning floor that only hurts enemies: pos, left.
var fires: Array[Dictionary] = []
var clocks := {}
var levels_seen := -1
## Something the current hit set off must not set off more.
var busy := false


static func has_part(state: UpgradeState, id: String) -> bool:
	if state.level(id) > 0:
		return true
	for evo: String in UpgradeState.EVOLUTIONS:
		if UpgradeState.EVOLUTIONS[evo]["weapon"] == id and state.level(evo) > 0:
			return true
	return false


static func complete(state: UpgradeState, combo: String) -> bool:
	var info: Dictionary = DEFS[combo]
	return info.a.any(func(id): return has_part(state, id)) and info.b.any(func(id): return has_part(state, id))


## The combo that taking this module would complete, or "".
static func opened_by(state: UpgradeState, id: String) -> String:
	if state.level(id) > 0:
		return ""
	for combo: String in IDS:
		var info: Dictionary = DEFS[combo]
		if complete(state, combo):
			continue
		var others: Array = info.b if id in info.a else (info.a if id in info.b else [])
		if others.any(func(other): return has_part(state, other)):
			return combo
	return ""


## The weapon of the build that makes this combo with `id`.
static func partner_of(state: UpgradeState, combo: String, id: String) -> String:
	var others: Array = DEFS[combo].b if id in DEFS[combo].a else DEFS[combo].a
	for other: String in others:
		if has_part(state, other):
			return other
	return ""


func has(combo: String) -> bool:
	return combo in active


## Looks at the build again after every change. A new combo is announced once per run.
func refresh(game) -> void:
	var seen: int = game.state.levels.hash()
	if seen == levels_seen:
		return
	levels_seen = seen
	active.clear()
	for combo: String in IDS:
		if not complete(game.state, combo):
			continue
		active.append(combo)
		if combo not in known:
			known.append(combo)
			if not game.autoplay:
				RunBanner.say(game, "KOMBO: " + DEFS[combo].title, DEFS[combo].text, ScrapUI.VIOLET.lightened(0.2), false, 3.6)
				game.play_sfx(&"evolution")


func update(game, delta: float) -> void:
	refresh(game)
	for key: String in clocks:
		clocks[key] = maxf(0.0, clocks[key] - delta)
	if fires.is_empty():
		return
	var hurt: float = FIRE_DPS * game.progress.damage_multiplier() * delta
	for enemy in game.enemies:
		for fire in fires:
			if enemy.pos.distance_to(fire.pos) < FIRE_RADIUS:
				strike(game, enemy, hurt, "napalm")
				break
	for fire in fires:
		fire.left -= delta
	fires = fires.filter(func(fire): return fire.left > 0.0)


func _ready_again(what: String, every: float) -> bool:
	if float(clocks.get(what, 0.0)) > 0.0:
		return false
	clocks[what] = every
	return true


## Damage that a combo itself deals.
func strike(game, enemy: Dictionary, amount: float, how: String) -> void:
	var before := busy
	busy = true
	DamageReport.hit(game, enemy, amount, "combo")
	enemy["died_of"] = how
	busy = before


## Called for every hit with the weapon it came from. Returns what it really takes.
func amplify(game, enemy: Dictionary, amount: float, weapon: String) -> float:
	if busy or active.is_empty() or enemy.hp <= 0.0:
		return amount
	var now: float = game.elapsed
	match weapon:
		"plasma":
			if has("ion") or has("overcharge"):
				enemy["ion_until"] = now + LASTS
		"minigun":
			if has("ion") and enemy.get("ion_until", -1.0) > now:
				return amount * ION
		"laser":
			if has("marked"):
				enemy["marked_until"] = now + LASTS
			if has("burnbeam") and enemy.get("burn_until", -1.0) > now:
				return amount * BURNBEAM
		"drone", "turret":
			if has("marked") and enemy.get("marked_until", -1.0) > now:
				return amount * MARKED
		"autocannon", "railgun", "mortar":
			if weapon == "autocannon" and has("shrapnel"):
				enemy["cracked_until"] = now + LASTS
			var scale := 1.0
			if weapon == "railgun" and has("overcharge") and enemy.get("ion_until", -1.0) > now:
				scale *= OVERCHARGE
				if _ready_again("overcharge", OVERCHARGE_EVERY):
					_overcharge(game, enemy)
			if has("shatter") and enemy.get("chill", 0.0) > 0.0:
				if enemy.hp <= amount * scale * SHATTER:
					_shatter(game, enemy)
				scale *= SHATTER
			return amount * scale
		"flamethrower":
			if has("burnbeam"):
				enemy["burn_until"] = now + LASTS
			if has("thermo") and enemy.get("chill", 0.0) > 0.0 and _ready_again("steam", STEAM_EVERY):
				_steam(game, enemy)
		"saw", "disc":
			if weapon == "disc" and has("shrapnel") and enemy.get("cracked_until", -1.0) > now and _ready_again("shrapnel", SHRAPNEL_EVERY):
				_shrapnel(game, enemy)
			if has("conductor") and _ready_again("arc", ARC_EVERY):
				arcs(game, enemy.pos, 0.6, 2, ARC_REACH, ARC_DAMAGE, enemy)
	return amount


func _overcharge(game, enemy: Dictionary) -> void:
	var hurt: float = OVERCHARGE_DAMAGE * game.progress.damage_multiplier()
	var r_sq := OVERCHARGE_RADIUS * OVERCHARGE_RADIUS
	for other in game.enemies:
		if other.hp > 0.0 and not is_same(other, enemy) and other.pos.distance_squared_to(enemy.pos) < r_sq:
			strike(game, other, hurt, "plasma")
			other.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, enemy.pos, OVERCHARGE_RADIUS, 240.0)
	if is_instance_valid(game.world_3d):
		game.world_3d.effects_3d.plasma_impact(enemy.pos, OVERCHARGE_RADIUS)
	game.play_sfx(&"plasma", enemy.pos, 1.2)


func _shrapnel(game, enemy: Dictionary) -> void:
	var hurt: float = SHRAPNEL_DAMAGE * game.progress.damage_multiplier()
	var r_sq := SHRAPNEL_RADIUS * SHRAPNEL_RADIUS
	for other in game.enemies:
		if other.hp > 0.0 and not is_same(other, enemy) and other.pos.distance_squared_to(enemy.pos) < r_sq:
			strike(game, other, hurt, "shrapnel")
			other.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, enemy.pos, SHRAPNEL_RADIUS, 190.0)
	if is_instance_valid(game.world_3d):
		game.world_3d.effects_3d.shock_ring(enemy.pos, SHRAPNEL_RADIUS, false)
	game.play_sfx(&"explosion", enemy.pos, 1.4)


func _shatter(game, enemy: Dictionary) -> void:
	var hurt: float = SHARD_DAMAGE * game.progress.damage_multiplier()
	for other in game.enemies:
		if other.hp > 0.0 and not is_same(other, enemy) and other.pos.distance_to(enemy.pos) < SHARD_RADIUS:
			strike(game, other, hurt, "ice")
			other.flash = 0.15
	game.world_3d.effects_3d.ice(enemy.pos, 1.5)


func _steam(game, enemy: Dictionary) -> void:
	enemy["chill"] = 0.0
	var hurt: float = STEAM_DAMAGE * game.progress.damage_multiplier()
	for other in game.enemies:
		if other.hp > 0.0 and other.pos.distance_to(enemy.pos) < STEAM_RADIUS:
			strike(game, other, hurt, "blast")
			other.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, enemy.pos, STEAM_RADIUS, 210.0)
	game.world_3d.effects_3d.shock_ring(enemy.pos, STEAM_RADIUS, true)
	game.world_3d.effects_3d.ice(enemy.pos, 1.0)
	game.world_3d.effects_3d.damage(enemy.pos, int(hurt), true)
	game.play_sfx(&"explosion", enemy.pos, 1.35)


## Lightning from one spot to the nearest enemies around it.
func arcs(game, from: Vector2, height: float, count: int, reach: float, base: float, without := {}) -> int:
	var hurt: float = base * game.progress.damage_multiplier()
	var struck: Array = [without]
	for i in count:
		var next := SpecialWeapons._nearest(game, from, reach, struck)
		if next.is_empty():
			break
		struck.append(next)
		strike(game, next, hurt, "tesla")
		next.flash = 0.15
		game.world_3d.bolts.strike(Vector3(from.x / 50.0, height, from.y / 50.0), Vector3(next.pos.x / 50.0, WeaponLogic.target_height(next), next.pos.y / 50.0))
	if struck.size() > 1:
		game.play_sfx(&"zap", from, 1.2)
	return struck.size() - 1


## A mine went up.
func mine(game, at: Vector2) -> void:
	if has("minegrid"):
		arcs(game, at, 0.3, GRID_BOLTS, GRID_REACH, GRID_DAMAGE)


## A rocket or a mortar shell went up.
func explosion(game, at: Vector2) -> void:
	if not has("napalm") or not _ready_again("napalm", FIRE_EVERY):
		return
	if fires.size() >= MOST_FIRES:
		fires.pop_front()
	fires.append({"pos": at, "left": FIRE_TIME})
	game.world_3d.effects_3d.fire_patch(at, FIRE_TIME)
