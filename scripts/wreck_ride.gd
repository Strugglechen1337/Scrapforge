class_name WreckRide
extends RefCounted
## A beaten boss leaves its machine behind. Whoever stands in it long enough drives it for twenty seconds:
## nothing can hurt it, it flattens what it walks over and fires the weapons of that boss.

## How long the wreck waits.
const WAIT := 25.0
const ENTER := 0.9
const TIME := 20.0
const REACH := 80.0
const SPEED := 175.0
const CRUSH_RADIUS := 84.0
const CRUSH_DPS := 320.0
const LEVEL_STEP := 0.05
const FINALE_RADIUS := 260.0
const FINALE_DAMAGE := 170.0
const RAIL_EVERY := 1.1
const FLAME_LENGTH := 340.0

var kind := -1
var at := Vector2.ZERO
var waiting := 0.0
## 0 to 1 while the mech climbs in.
var entering := 0.0
var left := 0.0
var full := TIME
var aim := Vector2.DOWN
var clocks := {}
var shot := 0


func offered() -> bool:
	return waiting > 0.0


func riding() -> bool:
	return left > 0.0


func title() -> String:
	return BossAttacks.NAMES[kind]


func leave_wreck(boss: Dictionary) -> void:
	if riding():
		return
	kind = boss.kind
	at = boss.pos
	waiting = WAIT
	entering = 0.0


func power(game) -> float:
	return game.progress.damage_multiplier() * (1.0 + game.level * LEVEL_STEP) * RunSimulation.threat(game)


func update(game, delta: float) -> void:
	if offered():
		waiting = maxf(0.0, waiting - delta)
		if game.player.distance_to(at) < REACH:
			entering += delta / ENTER
			if entering >= 1.0:
				board(game)
		else:
			entering = maxf(0.0, entering - delta * 2.0)
	if not riding():
		return
	left -= delta
	at = game.player
	_crush(game, delta)
	if not game.enemies.is_empty():
		aim = aim.slerp((EnemyTraits.pick_target(game).pos - game.player).normalized(), minf(1.0, delta * 7.0)).normalized()
		_fire(game, delta)
	if left <= 0.0:
		leave(game)


func board(game) -> void:
	waiting = 0.0
	entering = 0.0
	full = TIME + game.progress.perk("ride")
	left = full
	game.progress.stats["wrecks"] += 1
	clocks.clear()
	aim = game.facing
	game.player = at
	game.world_3d.effects_3d.shock_ring(at, 170.0)
	SwarmPhysics.knock_area(game.enemies, at, 230.0, 420.0)
	game.play_sfx(&"boss", at, 0.8)
	game.feedback("boss_slam")


## The machine gives up in one last explosion and the mech steps out of it unharmed.
func leave(game) -> void:
	left = 0.0
	var hit := FINALE_DAMAGE * power(game)
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(at) < FINALE_RADIUS:
			DamageReport.hit(game, enemy, hit, "wreck")
			enemy.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, at, FINALE_RADIUS, 420.0)
	game.city.blast(game, at, FINALE_RADIUS * 0.7, hit)
	game.weapons.shield_time = maxf(game.weapons.shield_time, 1.5)
	BossAttacks._slam(game, at, 2)
	game.world_3d.effects_3d.shock_ring(at, FINALE_RADIUS)
	game.world_3d.effects_3d.scorch(at, 3.0)


## What the display draws: the wreck, or the machine under the player. Same fields as an enemy.
func machine(game) -> Dictionary:
	var body := {"kind": kind, "pos": at, "heading": aim, "max_hp": 1.0, "attack": 0.4 if riding() else 3.0, "driven": riding(), "wreck": offered()}
	body["still"] = not riding() or game.move_dir.length_squared() < 0.01
	# Armour breaks off as the time runs out.
	body["hp"] = 0.5 * left / full + 0.36 if riding() else 0.2
	if riding() and kind == BossAttacks.REAPER:
		body["act"] = "rail"
		body["act_total"] = RAIL_EVERY
		body["act_time"] = maxf(0.0, clocks.get("rail", RAIL_EVERY))
	elif riding() and kind == BossAttacks.HELLBRINGER:
		body["act"] = "flame"
	elif riding() and kind == BossAttacks.IRON_SWARM:
		body["act"] = "volley"
	return body


func _crush(game, delta: float) -> void:
	var hit := CRUSH_DPS * power(game) * delta
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(at) < CRUSH_RADIUS:
			DamageReport.hit(game, enemy, hit, "wreck")
			if enemy.flash <= 0.0:
				enemy.flash = 0.14
				SwarmPhysics.knock(enemy, enemy.pos - at, 200.0)


func _due(clock: String, interval: float, delta: float) -> bool:
	clocks[clock] = float(clocks.get(clock, interval * 0.5)) - delta
	if clocks[clock] > 0.0:
		return false
	clocks[clock] = interval
	return true


func _round(game, way: Vector2, from: Vector2, damage: float, extra := {}) -> void:
	var bullet := {"pos": from, "y": 1.25, "vel": way * 640.0, "life": 1.8, "damage": roundi(damage * power(game)), "crit": false, "by": "wreck"}
	bullet.merge(extra)
	game.bullets.append(bullet)


func _fire(game, delta: float) -> void:
	var side := aim.orthogonal()
	match kind:
		BossAttacks.APOCALYPSE:
			if _due("gun", 0.10, delta):
				shot += 1
				var arm := side * (42.0 if shot % 2 == 0 else -42.0)
				for spread: float in [-0.10, 0.0, 0.10]:
					_round(game, aim.rotated(spread), at + aim * 62.0 + arm, 16.0, {"pierce": 2})
				game.play_sfx(&"minigun", at, 0.8)
		BossAttacks.GOLIATH:
			if _due("gun", 0.12, delta):
				_round(game, aim.rotated(game.dice.randf_range(-0.07, 0.07)), at + aim * 62.0, 26.0, {"pierce": 2})
				game.play_sfx(&"minigun", at, 0.7)
			if _due("ring", 1.5, delta):
				for i in range(8):
					_round(game, aim.rotated(TAU * i / 8.0), at, 40.0, {"rocket_radius": 80.0, "visual": "cannon"})
				game.play_sfx(&"autocannon", at, 0.7)
		BossAttacks.REAPER:
			if _due("rail", RAIL_EVERY, delta):
				_rail(game)
			if _due("lob", 2.4, delta):
				_shells(game, 4, 60.0)
		BossAttacks.HELLBRINGER:
			_flames(game, delta)
			if _due("lob", 1.6, delta):
				_shells(game, 3, 70.0)
		BossAttacks.IRON_SWARM:
			if _due("gun", 0.16, delta):
				shot += 1
				for i in range(4):
					_round(game, Vector2.from_angle(shot * 0.17 + TAU * i / 4.0), at, 22.0, {"pierce": 1, "visual": "turret"})
				_round(game, aim, at + aim * 50.0, 30.0, {"visual": "turret"})
				game.play_sfx(&"turret", at, 0.85)


func _shells(game, count: int, damage: float) -> void:
	for i in range(count):
		var spot: Vector2 = game.enemies[game.dice.randi_range(0, game.enemies.size() - 1)].pos
		if spot.distance_to(at) > 520.0:
			spot = at + (spot - at).normalized() * game.dice.randf_range(240.0, 480.0)
		WeaponLogic.lob(game, at, 3.4, spot, 0.8 + i * 0.12, {"damage": damage * power(game), "crit": false, "radius": 95.0, "by": "wreck"})
	game.play_sfx(&"mortar", at, 0.75)


func _rail(game) -> void:
	var hit := 210.0 * power(game)
	for enemy: Dictionary in game.enemies:
		var offset: Vector2 = enemy.pos - at
		if offset.dot(aim) > 0.0 and offset.dot(aim) < BossAttacks.RAIL_LENGTH and absf(offset.cross(aim)) < 46.0:
			DamageReport.hit(game, enemy, hit, "wreck")
			enemy.flash = 0.15
			SwarmPhysics.knock(enemy, aim, 380.0)
	game.city.beam(game, at, aim, BossAttacks.RAIL_LENGTH, hit, 0.9)
	game.world_3d.effects_3d.rail(at, aim, BossAttacks.RAIL_LENGTH, game.world_3d.swarm.boss_point(kind, "rail", BossAttacks.RAIL_MUZZLE), "cyan")
	game.play_sfx(&"railgun", at, 0.72)
	game.feedback("stomp")


func _flames(game, delta: float) -> void:
	var swarm: EnemySwarm3D = game.world_3d.swarm
	var muzzles: Array[Vector3] = [swarm.boss_point(kind, "arm_l", BossAttacks.ARM_MUZZLE), swarm.boss_point(kind, "arm_r", BossAttacks.ARM_MUZZLE * Vector3(-1, 1, 1))]
	game.world_3d.effects_3d.boss_flames(muzzles, aim)
	game.weapons.flame_sound()
	var hit := 170.0 * power(game) * delta
	for enemy: Dictionary in game.enemies:
		var offset: Vector2 = enemy.pos - at
		if offset.length() < FLAME_LENGTH and offset.normalized().dot(aim) > 0.72:
			DamageReport.hit(game, enemy, hit, "wreck")
			enemy.flash = maxf(enemy.flash, 0.05)
