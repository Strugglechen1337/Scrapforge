class_name RunAllies
extends RefCounted
## What the player wins in the field, see RunEvents: soldiers who fight along for a while, gun towers that
## change sides, and a building that repairs whoever stands beside it. Allies3D shows all of it.

const SOLDIERS := 3
## Seconds the soldiers stay once they are free.
const STAY := 45.0
const CAMP_REACH := 135.0
const SOLDIER_SIGHT := 390.0
## The besiegers turn on the player inside this distance, or when they are hit hard.
const ALARM := 290.0
const SIEGE_GAP := 128.0

const TOWERS := 3
const TOWER_REACH := 108.0
const TOWER_HOLD := 2.2
const TOWER_SIGHT := 440.0
const TOWER_BODY := 42.0
## Seconds between two salvos of a tower that is still against the player.
const TOWER_PAUSE := 2.3

## Buildings worth a flag, whatever arena they stand in.
const BUILDINGS := ["house_a", "house_b", "house_c", "house_d", "house_e", "cont_a", "cont_d", "crane", "generator", "stand", "barracks", "transformer", "reactor_pod", "ice_hut", "ice_dish", "press", "vat", "dead_torso"]
## How far the ring reaches beyond the walls, and the share of the hull repaired there per second.
const POST_ROOM := 105.0
const POST_HEAL := 0.03
const GUARDS_EVERY := 2.6

## Damage of one round at the start, and how it keeps up with the swarm.
const POWER := 6.0
const POWER_GROWTH := 0.04

## pos, vel, aim, state ("held", "with", "leaving"), time, wait, shots
var soldiers: Array[Dictionary] = []
var camp := Vector2.INF
## pos, aim, hold (0 to 1), ours, wait, shots, age
var towers: Array[Dictionary] = []
## id of the house, pos, reach, hold, ours. Empty if there is none.
var post := {}
var guards_in := 0.0


func update(game, delta: float) -> void:
	_update_soldiers(game, delta)
	_update_towers(game, delta)
	_update_post(game, delta)


## Whom an enemy is after: the player, or the camp it besieges.
func prey_of(game, enemy: Dictionary) -> Vector2:
	if not enemy.has("siege"):
		return game.player
	if camp == Vector2.INF or enemy.hp < enemy.max_hp * 0.6 or enemy.pos.distance_to(game.player) < ALARM:
		enemy.stop_dist = enemy.siege
		enemy.erase("siege")
		return game.player
	return camp


## Nobody walks through a tower or through the walls of a building that is worth something.
func outside(game, pos: Vector2, radius: float) -> Vector2:
	for tower in towers:
		var way: Vector2 = pos - tower.pos
		var gap := TOWER_BODY + radius - 30.0
		if way.length() < gap:
			pos = tower.pos + (way.normalized() if way.length() > 0.1 else Vector2.DOWN) * gap
	if not post.is_empty():
		pos = CityBlocks.push_out(game.city.houses[post.id], pos, radius)
	return pos


# -- soldiers ---------------------------------------------------------------------------------------

func pitch_camp(game, at: Vector2) -> void:
	camp = at
	soldiers.clear()
	for i in SOLDIERS:
		var way := Vector2.from_angle(TAU * i / SOLDIERS + 0.5)
		soldiers.append({"pos": at + way * 26.0, "vel": Vector2.ZERO, "aim": way, "state": "held", "time": 0.0, "wait": game.dice.randf(), "shots": 4})
	var count := 7 + int(game.elapsed / 24.0)
	for i in count:
		var spot: Vector2 = at + Vector2.from_angle(TAU * i / count) * game.dice.randf_range(190.0, 235.0)
		var enemy := RunSimulation.make_enemy(2 if i % 5 == 2 else 0, game.city.outside(spot, 16.0))
		enemy["siege"] = enemy.stop_dist
		enemy.stop_dist = SIEGE_GAP + game.dice.randf_range(-10.0, 24.0)
		RunSimulation.toughen(game, enemy)
		game.enemies.append(enemy)


func free_soldiers() -> void:
	for man in soldiers:
		man.state = "with"
		man.time = 0.0


func with_player() -> int:
	return soldiers.filter(func(man: Dictionary) -> bool: return man.state == "with").size()


func _send_away(man: Dictionary, from: Vector2) -> void:
	man.state = "leaving"
	man.time = 0.0
	var way: Vector2 = man.pos - from
	man["way"] = way.normalized() if way.length() > 1.0 else Vector2.DOWN


func _update_soldiers(game, delta: float) -> void:
	for i in range(soldiers.size() - 1, -1, -1):
		var man := soldiers[i]
		man.time += delta
		var goal: Vector2 = man.pos
		match man.state:
			"with":
				goal = game.player + Vector2.from_angle(TAU * i / SOLDIERS + 0.25) * 108.0 * maxf(game.pilot.bulk(), 0.8)
				if man.time > STAY:
					_send_away(man, game.player)
			"leaving":
				goal = man.pos + man.way * 400.0
				if man.time > 3.6 or man.pos.distance_to(game.player) > 1100.0:
					soldiers.remove_at(i)
					continue
		var way: Vector2 = goal - man.pos
		var far: float = way.length()
		# Close enough is close enough: nobody shuffles on the spot.
		var pace := 0.0 if far < 16.0 else clampf(far * 3.4, 90.0, 560.0 if far > 420.0 else 340.0)
		# A wall in the way: along it for a moment, always round the same side.
		var detour: float = man.get("detour", 0.0)
		if detour > 0.0:
			man.detour = detour - delta
			way = way.rotated(1.35 if i % 2 == 0 else -1.35)
		man.vel = man.vel.lerp(way.normalized() * pace, 1.0 - exp(-9.0 * delta))
		if man.state != "held":
			var before: Vector2 = man.pos
			# Whoever has been left behind for too long climbs straight through the ruins.
			man["late"] = float(man.get("late", 0.0)) + delta if far > 170.0 else 0.0
			man.pos += man.vel * delta
			if man.late < 3.0:
				man.pos = game.city.outside(man.pos, 15.0)
			if far > 60.0 and before.distance_to(man.pos) < man.vel.length() * delta * 0.5:
				man["detour"] = 0.7
		if man.state == "leaving":
			man.aim = man.way
			continue
		man.wait -= delta
		if man.wait > 0.0:
			continue
		var prey := _nearest(game, man.pos, SOLDIER_SIGHT)
		if prey.is_empty():
			man.wait = 0.15
			if man.vel.length() > 60.0:
				man.aim = man.vel.normalized()
			continue
		# While they are trapped the shots only keep the swarm at bay.
		_shoot(game, "soldier", i, man, prey, 1.0 if man.state == "with" else 0.12)
		man.shots -= 1
		man.wait = 0.12
		if man.shots <= 0:
			man.shots = 4
			man.wait = game.dice.randf_range(0.6, 0.95)


# -- towers -----------------------------------------------------------------------------------------

func raise_towers(game, spots: Array[Vector2]) -> void:
	for spot in spots:
		towers.append({"pos": spot, "aim": Vector2.from_angle(game.dice.randf() * TAU), "hold": 0.0, "ours": false, "wait": 1.6 + game.dice.randf(), "shots": 2, "age": 0.0})


func open_towers() -> Array[Dictionary]:
	return towers.filter(func(tower: Dictionary) -> bool: return not tower.ours)


func _update_towers(game, delta: float) -> void:
	for i in towers.size():
		var tower := towers[i]
		tower.age += delta
		var way: Vector2 = game.player - tower.pos
		if not tower.ours:
			if way.length() < TOWER_REACH and not game.pilot.falling():
				tower.hold = minf(1.0, tower.hold + delta / TOWER_HOLD)
			else:
				tower.hold = maxf(0.0, tower.hold - delta * 0.12)
			if tower.hold >= 1.0:
				_turn_over(game, tower)
		for enemy: Dictionary in game.enemies:
			var off: Vector2 = enemy.pos - tower.pos
			if off.length_squared() < 2500.0 and enemy.kind not in CameraFeedback.BOSS_KINDS:
				enemy.pos = tower.pos + (off.normalized() if off.length_squared() > 0.01 else Vector2.RIGHT) * 50.0
		tower.wait -= delta
		if tower.get("down", false):
			continue
		if tower.ours:
			if tower.wait > 0.0:
				continue
			var prey := _nearest(game, tower.pos, TOWER_SIGHT)
			tower.wait = 0.2
			if not prey.is_empty():
				_shoot(game, "tower", i, tower, prey, 1.15)
		elif way.length() < TOWER_SIGHT and tower.age > 1.0 and not game.pilot.falling():
			tower.aim = way.normalized()
			# Whoever stands at its foot is below its barrels.
			if tower.wait <= 0.0 and way.length() > TOWER_REACH * 0.8:
				var tip := _tip(game, "tower", i, tower)
				RunSimulation.shoot_enemy(game, Vector2(tip.x, tip.z) * 50.0, way, 265.0)
				game.play_sfx(&"turret", tower.pos, 0.85)
				tower.shots -= 1
				tower.wait = 0.22 if tower.shots > 0 else TOWER_PAUSE
				if tower.shots <= 0:
					tower.shots = 2


func _turn_over(game, tower: Dictionary) -> void:
	tower.ours = true
	tower.wait = 0.4
	game.play_sfx(&"upgrade", tower.pos)
	game.world_3d.effects_3d.shock_ring(tower.pos, 190.0, true)
	SwarmPhysics.knock_area(game.enemies, tower.pos, 190.0, 380.0)


# -- building ---------------------------------------------------------------------------------------

## The building for the task: near enough to reach, still in good shape. -1 if none fits.
func pick_house(game) -> int:
	var best := -1
	var least := INF
	for id: int in game.city.houses.size():
		var house: Dictionary = game.city.houses[id]
		if not house.standing or house.type not in BUILDINGS or absf(house.pos.x) > 1450.0 or absf(house.pos.y) > 850.0:
			continue
		var far: float = house.pos.distance_to(game.player)
		if far < 300.0 or far > 1150.0:
			continue
		var price: float = absf(far - 480.0) + house.stage * 130.0
		if price < least:
			least = price
			best = id
	return best


func claim(game, id: int) -> void:
	drop_post(game)
	var house: Dictionary = game.city.houses[id]
	house["guarded"] = true
	post = {"id": id, "pos": house.pos, "reach": maxf(house.half.x, house.half.y) + POST_ROOM, "hold": 0.0, "ours": false}
	guards_in = 0.5
	_guards(game, 5 + int(game.elapsed / 40.0), post.reach + 60.0)


func at_post(pos: Vector2) -> bool:
	return not post.is_empty() and pos.distance_to(post.pos) < post.reach


func drop_post(game) -> void:
	if not post.is_empty():
		game.city.houses[post.id].erase("guarded")
		post = {}


func _guards(game, count: int, far: float) -> void:
	var side: float = game.dice.randf() * TAU
	for i in count:
		var spot: Vector2 = post.pos + Vector2.from_angle(side + game.dice.randf_range(-0.7, 0.7) + (TAU * i / count if far < 400.0 else 0.0)) * far
		var enemy := RunSimulation.make_enemy(2 if i % 4 == 3 else 0, game.city.outside(spot.clamp(Vector2(-1750, -1150), Vector2(1750, 1150)), 16.0))
		RunSimulation.toughen(game, enemy)
		game.enemies.append(enemy)


func _update_post(game, delta: float) -> void:
	if post.is_empty():
		return
	if not game.city.houses[post.id].standing:
		post = {}
		return
	if post.ours:
		if at_post(game.player) and not game.pilot.falling() and game.hp > 0.0 and not Mutations.has(game, "rust"):
			game.hp = minf(maxf(game.hp, game.max_hp()), game.hp + game.max_hp() * POST_HEAL * delta)
		return
	guards_in -= delta
	if guards_in <= 0.0 and at_post(game.player):
		guards_in = GUARDS_EVERY
		_guards(game, 2 + int(game.elapsed / 110.0), 540.0)


# -- shared -----------------------------------------------------------------------------------------

## The task `type` ended without success: what was not won is gone.
func give_up(game, type: String) -> void:
	match type:
		"rescue":
			for man in soldiers:
				if man.state == "held":
					_send_away(man, game.player)
			camp = Vector2.INF
		"towers":
			for tower in open_towers():
				game.world_3d.effects_3d.explode(tower.pos, 1)
				game.play_sfx(&"explosion", tower.pos)
			towers = towers.filter(func(tower: Dictionary) -> bool: return tower.ours)
		"outpost":
			if not post.is_empty() and not post.ours:
				drop_post(game)


func _nearest(game, from: Vector2, sight: float) -> Dictionary:
	var best := {}
	var least := sight * sight
	for enemy: Dictionary in game.enemies:
		var far: float = from.distance_squared_to(enemy.pos)
		if far < least and enemy.hp > 0.0:
			least = far
			best = enemy
	return best


func _tip(game, what: String, index: int, who: Dictionary) -> Vector3:
	return game.world_3d.allies_view.fire(what, index, who.aim)


func _shoot(game, what: String, index: int, who: Dictionary, prey: Dictionary, share: float) -> void:
	who.aim = (prey.pos - who.pos).normalized()
	var tip := _tip(game, what, index, who)
	var at := Vector2(tip.x, tip.z) * 50.0
	var power: float = (POWER + POWER_GROWTH * game.elapsed) * game.progress.damage_multiplier() * Difficulty.of(game).hp
	var bullet := {
		"pos": at, "y": tip.y, "vel": (prey.pos - at).normalized() * 820.0, "life": 0.7, "damage": power * share,
		"by": what, "crit": false, "visual": "spark" if what == "soldier" else "turret",
	}
	WeaponLogic.guide(bullet, prey)
	game.bullets.append(bullet)
	game.play_sfx(&"rifle" if what == "soldier" else &"turret", who.pos, 0.8)
