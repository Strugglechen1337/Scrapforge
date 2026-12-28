class_name PilotWeapons
extends RefCounted
## What the pilot, a tank and the legendary mechs fire. Numbers live in ModuleStats and data/*.tres.

## How far each one shoots, and how long the pilot holds it before the next gun may fire.
const RANGE := {
	"carbine": 520.0, "smg": 330.0, "sniper": 900.0, "shotgun": 240.0, "launcher": 620.0, "grenade": 380.0,
	"tank_twin": 620.0, "tank_howitzer": 760.0, "tank_plasma": 560.0, "coax": 430.0,
}
const HOLD := {"sniper": 0.34, "launcher": 0.42, "shotgun": 0.28, "arc_pistol": 0.22}

const BLADE_REACH := 135.0
const BLADE_DAMAGE := 95.0
const BLADE_EVERY := 0.46
const HYPER_DAMAGE := 24.0
const HYPER_EVERY := 0.11
const VOLLEY_DAMAGE := 60.0
const RAIL_DAMAGE := 380.0
const RAIL_EVERY := 1.25
const RAIL_LENGTH := 1150.0


static func update(game, delta: float) -> void:
	var pilot: PilotRun = game.pilot
	delta *= game.combo.rate()
	if pilot.phase == PilotRun.SEATED:
		match game.progress.body():
			"prototype":
				_prototype(game, delta)
			"titan":
				_titan(game, delta)
		return
	if pilot.falling() or pilot.leap > 0.0:
		return
	for id: String in game.state.levels:
		if not ModuleStats.INTERVALS.has(id) or game.state.level(id) == 0:
			continue
		var clock: float = pilot.clocks.get(id, 0.25) - delta
		pilot.clocks[id] = clock
		if clock > 0.0 or game.enemies.is_empty() or (pilot.busy > 0.0 and id in PilotCatalog.GUNS):
			continue
		if _fire(game, id, game.state.level(id)):
			pilot.clocks[id] = ModuleStats.interval(id, game.state)


static func _fire(game, id: String, level: int) -> bool:
	var target := EnemyTraits.pick_target(game)
	var reach := ModuleStats.reach(game.state)
	var way: Vector2 = target.pos - game.player
	var dir := way.normalized()
	var free: bool = game.manual_aim and id != "knife"
	if not free and way.length() > (RANGE[id] if RANGE.has(id) else ModuleStats.weapon_range(id, level)) * reach + (30.0 if id == "knife" else 0.0):
		return false
	if id in PilotCatalog.GUNS:
		game.pilot.busy = HOLD.get(id, 0.0)
		game.world_3d.actor().draw_gun(id)
	match id:
		"carbine":
			WeaponLogic.launch(game, id, level, dir, 0.05, 760.0, {}, target)
			game.play_sfx(&"rifle", game.player)
		"smg":
			WeaponLogic.launch(game, id, level, dir.rotated(game.dice.randf_range(-0.06, 0.06)), 0.10, 700.0, {"visual": "spark", "life": 0.6}, target)
			game.play_sfx(&"smg", game.player)
		"sniper":
			dir = game.weapons.best_line(game, dir, 900.0, 26.0)
			WeaponLogic.launch(game, id, level, dir, 0.0, 1650.0, {"visual": "turret"}, target)
			game.play_sfx(&"sniper", game.player)
		"shotgun":
			for shot in ModuleStats.salvo(id, level):
				WeaponLogic.launch(game, id, level, dir.rotated(game.dice.randf_range(-0.30, 0.30)), 0.0, game.dice.randf_range(560.0, 760.0), {"visual": "spark", "life": 0.42, "quiet": shot > 0, "one": true}, target)
			game.play_sfx(&"shotgun", game.player)
		"launcher":
			WeaponLogic.launch(game, id, level, dir, 0.16, 560.0, {"rocket": true}, target)
			game.play_sfx(&"rocket", game.player)
		"arc_pistol":
			_arc(game, level, target)
		"grenade":
			var radius := ModuleStats.blast_radius(id, level) * reach
			var spot: Vector2 = game.weapons.densest_spot(game, RANGE[id] * reach, radius)
			WeaponLogic.lob(game, game.player, 0.8, spot, 0.75, {"damage": _damage(game, id, level), "crit": ModuleStats.roll_crit(game.state, game.dice), "radius": radius, "visual": "grenade", "by": id})
			game.play_sfx(&"mortar", game.player, 1.5)
			game.world_3d.actor().throw_something()
		"knife":
			_cut(game, dir, ModuleStats.weapon_range(id, level) * reach, _damage(game, id, level), 0.2, id)
			game.world_3d.actor().slash()
		"tank_twin":
			WeaponLogic.launch(game, id, level, dir, 0.05, 720.0, {"visual": "cannon"}, target)
			game.play_sfx(&"autocannon", game.player, 1.1)
		"tank_howitzer":
			WeaponLogic.launch(game, id, level, dir, 0.0, 900.0, {"visual": "cannon"}, target)
			game.play_sfx(&"tank_gun", game.player)
			game.feedback("stomp")
		"tank_plasma":
			var splash := ModuleStats.blast_radius(id, level) * reach
			WeaponLogic.launch(game, id, level, dir, 0.16, 520.0, {"plasma": true, "splash_radius": splash, "rocket_radius": 0.0}, target)
			game.play_sfx(&"plasma", game.player)
		"coax":
			WeaponLogic.launch(game, id, level, dir.rotated(game.dice.randf_range(-0.05, 0.05)), 0.06, 700.0, {}, target)
			game.play_sfx(&"rifle", game.player, 0.85)
	return true


static func _damage(game, id: String, level: int) -> float:
	return game.definitions[id].values[level - 1] * game.progress.damage_multiplier()


## Lightning jumps from one enemy to the next.
static func _arc(game, level: int, target: Dictionary) -> void:
	var damage := _damage(game, "arc_pistol", level) * (ModuleStats.CRIT_DAMAGE if ModuleStats.roll_crit(game.state, game.dice) else 1.0)
	var reach := ModuleStats.weapon_range("arc_pistol", level) * ModuleStats.reach(game.state)
	var struck: Array = []
	var from: Vector2 = game.player
	var dir: Vector2 = (target.pos - from).normalized()
	var origin: Vector3 = game.world_3d.actor().weapon_muzzle_world("arc_pistol", game.player, dir)
	game.world_3d.actor().trigger_weapon_fire("arc_pistol", 1.0)
	game.play_sfx(&"zap", game.player, 1.25)
	if target.has("empty"):
		game.world_3d.bolts.strike(origin, Vector3(target.pos.x / 50.0, 0.6, target.pos.y / 50.0))
		return
	var next := target
	for i in ModuleStats.salvo("arc_pistol", level):
		struck.append(next)
		DamageReport.hit(game, next, damage * EnemyTraits.guard(next, from), "arc_pistol")
		next.flash = 0.15
		SwarmPhysics.knock(next, next.pos - from, 150.0)
		game.world_3d.bolts.strike(origin, Vector3(next.pos.x / 50.0, WeaponLogic.target_height(next), next.pos.y / 50.0))
		game.world_3d.effects_3d.hit(next.pos, (next.pos - from).normalized())
		if i < 3:
			game.world_3d.effects_3d.damage(next.pos, int(damage))
		from = next.pos
		origin = Vector3(from.x / 50.0, WeaponLogic.target_height(next), from.y / 50.0)
		var best := {}
		var near := reach * 0.6
		for enemy in game.enemies:
			var gap: float = enemy.pos.distance_to(from)
			if enemy.hp > 0.0 and gap < near and not struck.any(func(e): return is_same(e, enemy)):
				near = gap
				best = enemy
		if best.is_empty():
			return
		next = best


## A blade through everything in front of the player. `ahead` is the cosine of half its arc.
static func _cut(game, dir: Vector2, reach: float, damage: float, ahead: float, source := "legend") -> void:
	var crit := ModuleStats.roll_crit(game.state, game.dice)
	var shown := 0
	for enemy in game.enemies:
		var offset: Vector2 = enemy.pos - game.player
		if offset.length() > reach + SwarmPhysics.body_radius(enemy) or offset.normalized().dot(dir) < ahead:
			continue
		DamageReport.hit(game, enemy, damage * (ModuleStats.CRIT_DAMAGE if crit else 1.0), source)
		enemy.flash = 0.15
		SwarmPhysics.knock(enemy, offset, 260.0)
		if shown < 4:
			shown += 1
			game.world_3d.effects_3d.hit(enemy.pos, offset.normalized(), true)
			game.world_3d.effects_3d.damage(enemy.pos, int(damage), crit)
	game.city.beam(game, game.player, dir, reach, damage, 0.8)
	game.play_sfx(&"laser", game.player, 0.7)
	game.world_3d.bolts.sweep(game.player, dir, reach)


static func _ready_to(game, key: String, every: float, delta: float) -> bool:
	var clock: float = game.pilot.clocks.get(key, 0.3) - delta
	game.pilot.clocks[key] = clock
	if clock > 0.0 or game.enemies.is_empty():
		return false
	game.pilot.clocks[key] = every
	return true


static func _power(game) -> float:
	return game.progress.damage_multiplier() * (1.0 + game.level * 0.05)


static func _from(game, point: String) -> Vector3:
	return game.world_3d.robot.own_weapon(point)


static func _shot(game, at: Vector3, dir: Vector2, speed: float, damage: float, target: Dictionary, extra := {}) -> void:
	var pos := Vector2(at.x, at.z) * 50.0
	var way := WeaponLogic.aim(pos, target.pos, dir)
	var bullet := {"pos": pos, "y": at.y, "vel": way.rotated(extra.get("off", 0.0)) * speed, "from": game.player, "aimed": dir, "life": 1.8, "damage": damage, "crit": ModuleStats.roll_crit(game.state, game.dice), "pierce": 1, "by": "legend"}
	bullet.merge(extra, true)
	WeaponLogic.guide(bullet, target)
	game.bullets.append(bullet)


## Twin energy blades, a gatling that never stops and a box of missiles.
static func _prototype(game, delta: float) -> void:
	if game.enemies.is_empty():
		return
	var target := EnemyTraits.pick_target(game)
	var dir: Vector2 = (target.pos - game.player).normalized()
	if target.pos.distance_to(game.player) < BLADE_REACH and _ready_to(game, "blades", BLADE_EVERY, delta):
		_cut(game, dir, BLADE_REACH, BLADE_DAMAGE * _power(game), -0.1)
		game.world_3d.robot.kick(-9.0, 1.0 if game.pilot.clocks.get("side", 0) else -1.0)
		game.pilot.clocks["side"] = 0 if game.pilot.clocks.get("side", 0) else 1
	if _ready_to(game, "hyper", HYPER_EVERY, delta):
		var at := _from(game, "right")
		_shot(game, at, dir, 820.0, HYPER_DAMAGE * _power(game), target, {"off": game.dice.randf_range(-0.05, 0.05)})
		game.play_sfx(&"minigun", game.player, 1.25)
		game.world_3d.effects_3d.muzzle(Vector2(at.x, at.z) * 50.0, dir, "minigun", at, Vector3(game.move_vel.x, 0, game.move_vel.y) / 50.0)
	if _ready_to(game, "volley", 2.4, delta):
		_volley(game, "left", 6, dir, target)


## A railgun on the shoulder and nine missiles at once.
static func _titan(game, delta: float) -> void:
	if game.enemies.is_empty():
		return
	var target := EnemyTraits.pick_target(game)
	var dir: Vector2 = (target.pos - game.player).normalized()
	if _ready_to(game, "rail", RAIL_EVERY, delta):
		dir = game.weapons.best_line(game, dir, RAIL_LENGTH, 52.0)
		var hit := RAIL_DAMAGE * _power(game)
		game.city.beam(game, game.player, dir, RAIL_LENGTH, hit, 1.4)
		game.weapons.show_beam(game, dir, RAIL_LENGTH, Color("33f5ff"), false, _from(game, "right"), "cyan")
		var shown := 0
		for enemy in game.weapons.in_line(game, dir, RAIL_LENGTH, 52.0):
			DamageReport.hit(game, enemy, hit, "legend")
			enemy.flash = 0.15
			SwarmPhysics.knock(enemy, dir, 560.0)
			game.world_3d.effects_3d.hit(enemy.pos, dir, true)
			if shown < 5:
				shown += 1
				game.world_3d.effects_3d.damage(enemy.pos, int(hit), true)
		game.world_3d.robot.kick(26.0, -1.0)
		game.recoil(dir, 1.6)
		game.play_sfx(&"railgun", game.player, 0.8)
		game.feedback("stomp")
	if _ready_to(game, "volley", 2.9, delta):
		_volley(game, "left", 9, dir, target)


static func _volley(game, point: String, count: int, dir: Vector2, target: Dictionary) -> void:
	var at := _from(game, point)
	for i in count:
		var aside := (i % 3 - 1) * 7.0
		_shot(game, at + Vector3(-dir.y, 0, dir.x) * aside / 50.0 + Vector3(0, (i / 3) * 0.10, 0), dir, 500.0 + i * 22.0, VOLLEY_DAMAGE * _power(game), target, {"off": (i - (count - 1) * 0.5) * 0.13, "visual": "swarm", "rocket_radius": 80.0, "pierce": 0})
	game.play_sfx(&"rocket", game.player, 0.9)
	game.recoil(dir, 0.9)
	game.world_3d.robot.kick(12.0, 1.0)
