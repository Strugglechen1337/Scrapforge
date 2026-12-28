class_name SpecialWeapons
extends RefCounted
## Coil, cryo thrower, mine layer and disc launcher. None of them fires plain rounds: lightning jumps from
## enemy to enemy, cold slows them down, mines wait on the ground and discs come back.

const PAIRS := {"tesla": "storm", "cryo": "blizzard", "mines": "minefield", "disc": "buzzstorm"}
const JUMP := 165.0
const CHILL_TIME := 1.6
## Cosine of half the opening of the cold cone.
const CONE := 0.86
const COLD_SHARE := 0.2
const MOST_MINES := 40
const MINE_LIFE := 16.0
const MINE_ARMS := 0.45
const MINE_TRIGGER := 46.0
const DISC_SPEED := 560.0
const DISC_FLIGHT := 0.75
## A disc cuts the same enemy again after this many seconds.
const DISC_AGAIN := 0.3

var clocks := {}
## pos, age, damage, radius, crit
var mines: Array[Dictionary] = []
## pos, dir, age, damage, reach, cut (enemy -> time of its last cut)
var discs: Array[Dictionary] = []
## Seconds the cold jet still shows, and where it leaves.
var frost := 0.0
var frost_from := Vector3.ZERO
var frost_way := Vector2.RIGHT
var frost_wide := false


## Fires whatever is mounted and ready.
func update(game, delta: float) -> void:
	for base: String in PAIRS:
		var evolved: bool = game.state.level(PAIRS[base]) > 0
		var id: String = PAIRS[base] if evolved else base
		var level: int = game.state.level(id)
		if level == 0:
			continue
		clocks[id] = float(clocks.get(id, 0.3)) - delta
		if clocks[id] > 0.0 or game.enemies.is_empty():
			continue
		var damage: float = game.definitions[id].values[level - 1] * game.progress.damage_multiplier()
		var fired := false
		match base:
			"tesla":
				fired = _strike(game, id, level, damage)
			"cryo":
				fired = _freeze(game, id, level, damage)
			"mines":
				fired = _lay(game, id, level, damage)
			"disc":
				fired = _throw(game, id, level, damage)
		if fired:
			clocks[id] = ModuleStats.interval(id, game.state)


## Mines and discs that are already out. Also runs after the mech is lost.
func step(game, delta: float) -> void:
	frost = maxf(0.0, frost - delta)
	for i in range(mines.size() - 1, -1, -1):
		var mine := mines[i]
		mine.age += delta
		if mine.age < MINE_ARMS:
			continue
		var near: bool = game.enemies.any(func(e): return e.hp > 0.0 and e.pos.distance_to(mine.pos) < MINE_TRIGGER + WeaponLogic.hit_radius(e) * 0.5)
		if near or mine.age > MINE_LIFE:
			mines.remove_at(i)
			WeaponLogic.land(game, mine)
	for i in range(discs.size() - 1, -1, -1):
		var disc := discs[i]
		disc.age += delta
		var home: Vector2 = game.player - disc.pos
		if disc.age < DISC_FLIGHT:
			disc.pos += disc.dir * DISC_SPEED * disc.reach * (1.0 - pow(disc.age / DISC_FLIGHT, 3.0)) * delta
		else:
			# On the way back it follows the mech.
			disc.pos += home.normalized() * DISC_SPEED * minf(1.5, (disc.age - DISC_FLIGHT) * 4.0) * delta
			if home.length() < 40.0 or disc.age > 5.0:
				discs.remove_at(i)
				continue
		_cut(game, disc)


func _cut(game, disc: Dictionary) -> void:
	for enemy in game.enemies:
		if enemy.hp <= 0.0 or enemy.pos.distance_to(disc.pos) > disc.width + WeaponLogic.hit_radius(enemy) * 0.5:
			continue
		var last := -9.0
		for entry: Array in disc.cut:
			if is_same(entry[0], enemy):
				last = entry[1]
				if disc.age - last >= DISC_AGAIN:
					entry[1] = disc.age
				break
		if disc.age - last < DISC_AGAIN:
			continue
		if last < 0.0:
			disc.cut.append([enemy, disc.age])
		var hit: float = disc.damage * (ModuleStats.CRIT_DAMAGE if disc.crit else 1.0) * EnemyTraits.guard(enemy, disc.pos)
		DamageReport.hit(game, enemy, hit, "disc")
		enemy.flash = 0.15
		SwarmPhysics.knock(enemy, enemy.pos - disc.pos, 150.0)
		game.world_3d.effects_3d.hit(enemy.pos, disc.dir)
		game.world_3d.effects_3d.damage(enemy.pos, int(hit), disc.crit)
		game.play_sfx(&"enemy_hit", enemy.pos)


func _kick(game, id: String, dir: Vector2, strength := 1.0) -> Vector3:
	var robot: Node3D = game.world_3d.robot
	robot.trigger_weapon_fire(id, strength)
	game.recoil(dir, WeaponLogic.RECOIL.get(UpgradeState.base_of(id), 0.0))
	return robot.weapon_muzzle_world(id, game.player, dir)


## Lightning looks for its own targets. Every bolt starts at another enemy and jumps on from there.
func _strike(game, id: String, level: int, damage: float) -> bool:
	var reach := ModuleStats.weapon_range(id, level) * ModuleStats.reach(game.state)
	var struck: Array = []
	for bolt in ModuleStats.bolts(id):
		var next := _nearest(game, game.player, reach, struck)
		if next.is_empty():
			break
		var from: Vector3 = _kick(game, id, (next.pos - game.player).normalized()) if bolt == 0 else game.world_3d.robot.weapon_muzzle_world(id, game.player, Vector2.RIGHT)
		var hit := damage * (ModuleStats.CRIT_DAMAGE if ModuleStats.roll_crit(game.state, game.dice) else 1.0)
		for jump in ModuleStats.jumps(id, level):
			struck.append(next)
			DamageReport.hit(game, next, hit, "tesla")
			next.flash = 0.15
			SwarmPhysics.knock(next, next.pos - game.player, 90.0)
			var at := Vector3(next.pos.x / 50.0, WeaponLogic.target_height(next), next.pos.y / 50.0)
			game.world_3d.bolts.strike(from, at)
			if jump == 0 and not ComicLook.lite():
				game.world_3d.effects_3d.blow(next.pos, "shock", 1.15, 0.7)
			game.world_3d.effects_3d.hit(next.pos, (next.pos - game.player).normalized())
			if jump < 2:
				game.world_3d.effects_3d.damage(next.pos, int(hit), hit > damage)
			from = at
			next = _nearest(game, next.pos, JUMP, struck)
			if next.is_empty():
				break
	if struck.is_empty():
		return false
	game.play_sfx(&"zap", game.player)
	return true


static func _nearest(game, from: Vector2, reach: float, without: Array) -> Dictionary:
	var best := {}
	var near := reach
	for enemy in game.enemies:
		var gap: float = enemy.pos.distance_to(from)
		if enemy.hp > 0.0 and gap < near and not without.any(func(e): return is_same(e, enemy)):
			near = gap
			best = enemy
	return best


func _freeze(game, id: String, level: int, damage: float) -> bool:
	var target := EnemyTraits.pick_target(game)
	var reach := ModuleStats.weapon_range(id, level) * ModuleStats.reach(game.state)
	if target.pos.distance_to(game.player) > reach + 40.0:
		return false
	var dir: Vector2 = (target.pos - game.player).normalized()
	frost_wide = id == "blizzard"
	frost_from = _kick(game, id, dir, 0.5)
	frost_way = dir
	frost = ModuleStats.interval(id, game.state) + 0.12
	game.play_sfx(&"frost", game.player)
	var hit := damage * COLD_SHARE * (ModuleStats.CRIT_DAMAGE if ModuleStats.roll_crit(game.state, game.dice) else 1.0)
	var opening := 0.45 if frost_wide else CONE
	for enemy in game.enemies:
		var offset: Vector2 = enemy.pos - game.player
		if offset.length() > reach or offset.normalized().dot(dir) < opening:
			continue
		DamageReport.hit(game, enemy, hit * EnemyTraits.guard(enemy, game.player), "cryo")
		chill(enemy, ModuleStats.slow(id, level))
	return true


static func chill(enemy: Dictionary, share: float) -> void:
	if enemy.kind in CameraFeedback.BOSS_KINDS:
		return
	enemy["chill"] = CHILL_TIME
	enemy["slow"] = share


## How much of its speed a cold enemy keeps. Counts the time down.
static func thaw(enemy: Dictionary, delta: float) -> float:
	var left: float = enemy.get("chill", 0.0)
	if left <= 0.0:
		return 1.0
	enemy["chill"] = left - delta
	return 1.0 - float(enemy.slow)


func _lay(game, id: String, level: int, damage: float) -> bool:
	var count := ModuleStats.salvo(id, level)
	_kick(game, id, game.facing, 0.7)
	for i in count:
		var spot: Vector2 = game.player
		if count > 1:
			spot += Vector2.from_angle(TAU * i / count + game.dice.randf() * 0.6) * (95.0 if id == "minefield" else 34.0)
		mines.append({"by": "mines", "pos": spot, "from": game.player, "age": 0.0, "damage": damage, "crit": ModuleStats.roll_crit(game.state, game.dice), "radius": ModuleStats.blast_radius(id, level) * ModuleStats.reach(game.state)})
	while mines.size() > MOST_MINES:
		mines.pop_front()
	game.play_sfx(&"mine", game.player)
	return true


func _throw(game, id: String, level: int, damage: float) -> bool:
	var target := EnemyTraits.pick_target(game)
	if target.pos.distance_to(game.player) > 420.0 * ModuleStats.reach(game.state):
		return false
	var dir: Vector2 = (target.pos - game.player).normalized()
	_kick(game, id, dir)
	var count := ModuleStats.salvo(id, level)
	for i in count:
		var way := dir.rotated(TAU * i / count if id == "buzzstorm" else (i - (count - 1) * 0.5) * 0.35)
		discs.append({"pos": game.player + way * 30.0, "dir": way, "age": 0.0, "damage": damage, "crit": ModuleStats.roll_crit(game.state, game.dice), "reach": ModuleStats.reach(game.state), "width": 34.0 if id == "buzzstorm" else 24.0, "cut": []})
	game.play_sfx(&"disc", game.player)
	return true
