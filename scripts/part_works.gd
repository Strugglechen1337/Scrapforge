class_name PartWorks
extends RefCounted
## What the parts of MechParts do in a fight by themselves.

const RACK_EVERY := 5.5
const RACK_SHELLS := 4
const RACK_DAMAGE := 30.0
const RACK_RADIUS := 70.0
const WASPS := 2
const WASP_EVERY := 0.42
const WASP_SIGHT := 360.0
const WASP_DAMAGE := 7.0
const WASP_ORBIT := 74.0
const BLOCK_EVERY := 11.0
const BOLT_EVERY := 2.4
const BOLT_JUMPS := 7
const BOLT_DAMAGE := 26.0
const BOLT_SIGHT := 420.0
const BURST_EVERY := 3.2
const BURST_RADIUS := 155.0
const BURST_DAMAGE := 42.0
const RISE_HULL := 0.5

var clock := 1.5
var block_in := 0.0
var burst_in := 0.0
var turn := 0.0
var counted := 0
var risen := false


static func _power(game) -> float:
	return game.progress.damage_multiplier() * RunSimulation.threat(game) * (1.0 + game.elapsed / 240.0)


func update(game, delta: float) -> void:
	turn += delta * 1.7
	block_in = maxf(0.0, block_in - delta)
	burst_in = maxf(0.0, burst_in - delta)
	var progress: ProgressState = game.progress
	var fresh: int = game.kills - counted
	counted = game.kills
	if game.pilot.phase != PilotRun.SEATED or game.ride.riding():
		return
	var leech := progress.part_sum("leech")
	if fresh > 0 and leech > 0.0 and game.hp > 0.0 and not Mutations.has(game, "rust"):
		game.hp = minf(maxf(game.hp, game.max_hp()), game.hp + leech * fresh)
	clock -= delta
	if clock > 0.0 or game.enemies.is_empty():
		return
	match progress.part("shoulder"):
		"rockets":
			clock = RACK_EVERY
			_volley(game)
		"drones":
			clock = WASP_EVERY / WASPS
			_sting(game)
		"zeus":
			clock = BOLT_EVERY if _bolt(game) else 0.3


func wasp(i: int) -> Vector2:
	return Vector2.from_angle(turn + TAU * i / WASPS) * WASP_ORBIT


func _volley(game) -> void:
	var near: Array = game.enemies.filter(func(e): return e.pos.distance_to(game.player) < 520.0)
	if near.is_empty():
		clock = 0.4
		return
	for i in RACK_SHELLS:
		var prey: Dictionary = near[game.dice.randi() % near.size()]
		WeaponLogic.lob(game, game.player, 2.6, prey.pos, 0.55 + 0.09 * i, {"damage": RACK_DAMAGE * _power(game), "crit": false, "radius": RACK_RADIUS, "by": "rack"})
	game.play_sfx(&"rocket", game.player, 1.15)
	game.world_3d.actor().kick(0.5)


func _sting(game) -> void:
	var i := int(turn * 50.0) % WASPS
	var from: Vector2 = game.player + wasp(i)
	var prey: Dictionary = game.allies._nearest(game, from, WASP_SIGHT)
	if prey.is_empty():
		return
	var bullet := {"pos": from, "y": 1.9, "vel": (prey.pos - from).normalized() * 820.0, "life": 0.6, "damage": WASP_DAMAGE * _power(game), "by": "wasp", "crit": false, "visual": "spark"}
	WeaponLogic.guide(bullet, prey)
	game.bullets.append(bullet)
	game.play_sfx(&"smg", from, 1.3)


func _bolt(game) -> bool:
	var struck: Array = []
	var from := Vector3(game.player.x / 50.0, 2.7, game.player.y / 50.0)
	var at: Vector2 = game.player
	for i in BOLT_JUMPS:
		var next := SpecialWeapons._nearest(game, at, BOLT_SIGHT if i == 0 else 190.0, struck)
		if next.is_empty():
			break
		struck.append(next)
		DamageReport.hit(game, next, BOLT_DAMAGE * _power(game), "zeus")
		next.flash = 0.15
		var to := Vector3(next.pos.x / 50.0, WeaponLogic.target_height(next), next.pos.y / 50.0)
		game.world_3d.bolts.strike(from, to)
		from = to
		at = next.pos
	if struck.is_empty():
		return false
	game.play_sfx(&"zap", game.player, 0.8)
	return true


## The projector takes a whole hit now and then.
func blocks(game) -> bool:
	if block_in > 0.0 or game.pilot.phase != PilotRun.SEATED or game.progress.part("shoulder") != "shield":
		return false
	block_in = BLOCK_EVERY
	return true


## The plates blow outwards.
func was_hit(game) -> void:
	if burst_in > 0.0 or game.pilot.phase != PilotRun.SEATED or game.progress.part("armor") != "reactive":
		return
	burst_in = BURST_EVERY
	var hit := BURST_DAMAGE * _power(game)
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(game.player) < BURST_RADIUS:
			DamageReport.hit(game, enemy, hit, "reactive")
			enemy.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, game.player, BURST_RADIUS, 460.0)
	game.world_3d.effects_3d.shock_ring(game.player, BURST_RADIUS)
	game.play_sfx(&"explosion", game.player, 1.3)


## The phoenix core: once, the mech does not fall.
func rise(game) -> bool:
	if risen or game.pilot.phase != PilotRun.SEATED or game.progress.part("reactor") != "phoenix":
		return false
	risen = true
	game.hp = game.max_hp() * RISE_HULL
	game.pilot.safe = 2.4
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(game.player) < 280.0:
			DamageReport.hit(game, enemy, 160.0 * _power(game), "phoenix")
			enemy.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, game.player, 320.0, 620.0)
	game.world_3d.effects_3d.shell_impact(game.player, 220.0, "inferno")
	game.world_3d.effects_3d.shock_ring(game.player, 300.0)
	game.play_sfx(&"evolution", game.player)
	game.feedback("boss_death")
	RunBanner.say(game, "PHÖNIX!", "Dein Mech steht wieder auf", MechParts.GOLD, true, 2.0)
	return true
