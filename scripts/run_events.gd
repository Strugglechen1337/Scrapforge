class_name RunEvents
extends RefCounted
## Short tasks between the waves: hunt a scrap hauler, break out of a ring, hold a zone, free trapped
## soldiers, turn gun towers round, take a building. What stays afterwards lives in RunAllies.
## One at a time, never during the boss fight. Success always drops a crate.

const FIRST_AT := 45.0
const GAP := 42.0
## No new event this close to the boss.
const LAST_AT := 262.0
## None starts within this many seconds before a boss.
const BOSS_REST := RunSimulation.BOSS_AT - LAST_AT
const RESULT_TIME := 2.0
const TYPES := ["hauler", "ring", "zone", "rescue", "towers", "outpost"]
const INFO := {
	"hauler": {"title": "SCHROTT-TRANSPORTER", "hint": "Zerstöre ihn, bevor er entkommt", "time": 24.0, "won": "LADUNG GESICHERT", "lost": "TRANSPORTER ENTKOMMEN"},
	"ring": {"title": "EINGEKESSELT", "hint": "Zerschlage den Ring", "time": 22.0, "won": "RING ZERSCHLAGEN", "lost": "DER RING HÄLT"},
	"zone": {"title": "BERGUNGSZONE", "hint": "Halte die Zone, bis die Kiste frei ist", "time": 32.0, "won": "KISTE GEBORGEN", "lost": "BERGUNG GESCHEITERT"},
	"rescue": {"title": "SOLDATEN RETTEN", "hint": "Brich durch und hol sie aus der Stellung", "time": 36.0, "won": "SOLDATEN BEFREIT", "lost": "ZU SPÄT, SIE ZIEHEN SICH ZURÜCK", "after": "Sie kämpfen eine Weile an deiner Seite"},
	"towers": {"title": "TÜRME EINNEHMEN", "hint": "Stell dich an jeden der drei Türme", "time": 40.0, "won": "DIE TÜRME GEHÖREN DIR", "lost": "TÜRME GESPRENGT", "after": "Sie schießen jetzt auf den Schwarm"},
	"outpost": {"title": "GEBÄUDE EINNEHMEN", "hint": "Halte die Stellung im Kreis", "time": 38.0, "won": "STÜTZPUNKT EROBERT", "lost": "STÜTZPUNKT VERLOREN", "after": "Im grünen Kreis wirst du repariert"},
}
const ZONE_RADIUS := 140.0
const ZONE_HOLD := 8.0
const RESCUE_HOLD := 3.0
const POST_HOLD := 9.0
## Share of the ring that has to fall.
const RING_SHARE := 0.8

var next_at := FIRST_AT
var type := ""
var time_left := 0.0
var progress := 0.0
## Where to go, or Vector2.INF.
var target := Vector2.INF
var result := ""
## Second line under the result: what the player has from it.
var after := ""
## Title of its own, where the usual one would not fit.
var named := ""
var result_time := 0.0
var success := false
var ring_size := 0
var bag: Array = []


func active() -> bool:
	return not type.is_empty()


func visible() -> bool:
	return active() or result_time > 0.0


func title() -> String:
	return named if active() and not named.is_empty() else INFO[type].title if active() else result


func hint() -> String:
	return INFO[type].hint if active() else after


func update(game, delta: float) -> void:
	result_time = maxf(0.0, result_time - delta)
	if game.boss_spawned:
		if active():
			_clear(game)
		return
	if not active():
		if game.mission.quiet():
			return
		if game.elapsed >= next_at and game.elapsed <= game.boss_at - BOSS_REST:
			if bag.is_empty():
				bag = game.mission.tasks().duplicate()
				var rng: RandomNumberGenerator = game.dice
				for i in range(bag.size() - 1, 0, -1):
					var j := rng.randi_range(0, i)
					var tmp: Variant = bag[i]
					bag[i] = bag[j]
					bag[j] = tmp
			start(game, bag.pop_back())
		return
	time_left -= delta
	match type:
		"hauler":
			_update_hauler(game)
		"ring":
			var left: int = game.enemies.filter(func(e): return e.get("ring", false)).size()
			progress = clampf(float(ring_size - left) / (ring_size * RING_SHARE), 0.0, 1.0)
			if progress >= 1.0:
				finish(game, true, game.player + Vector2(0, -90))
		"zone":
			if game.player.distance_to(target) < ZONE_RADIUS:
				progress = minf(1.0, progress + delta / ZONE_HOLD)
			if progress >= 1.0:
				finish(game, true, target)
		"rescue":
			if game.player.distance_to(target) < RunAllies.CAMP_REACH:
				progress = minf(1.0, progress + delta / RESCUE_HOLD)
			if progress >= 1.0:
				game.allies.free_soldiers()
				finish(game, true, target)
		"towers":
			_update_towers(game)
		"outpost":
			_update_outpost(game, delta)
	if active() and time_left <= 0.0:
		finish(game, false, Vector2.INF)


func start(game, which: String) -> void:
	type = which
	time_left = INFO[which].time
	progress = 0.0
	target = Vector2.INF
	named = ""
	result_time = 0.0
	next_at = game.elapsed + GAP
	game.play_sfx(&"alarm")
	match which:
		"hauler":
			var hauler := RunSimulation.make_enemy(EnemyTraits.HAULER, _spot(game, 330.0), false, game.dice)
			hauler.max_hp = roundi(80.0 + game.elapsed * 1.6)
			hauler.hp = hauler.max_hp
			hauler["side"] = 1.0 if game.dice.randf() < 0.5 else -1.0
			game.enemies.append(hauler)
			target = hauler.pos
		"ring":
			ring_size = 14 + int(game.elapsed / 12.0)
			for i in range(ring_size):
				var spot: Vector2 = game.player + Vector2.from_angle(TAU * i / ring_size) * 400.0
				var enemy := RunSimulation.make_enemy(EnemyTraits.BOMBER if i % 9 == 4 else 0, spot, false, game.dice)
				enemy.speed = 78.0
				enemy["ring"] = true
				RunSimulation.toughen(game, enemy)
				game.enemies.append(enemy)
		"zone":
			target = _spot(game, 430.0)
		"rescue":
			target = _spot(game, 540.0, 120.0)
			game.allies.pitch_camp(game, target)
		"towers":
			var middle := _spot(game, 520.0, 60.0)
			var spots: Array[Vector2] = []
			for i in RunAllies.TOWERS:
				var spot := middle + Vector2.from_angle(TAU * i / RunAllies.TOWERS + 0.4) * 235.0
				spots.append(_clearing(game, spot, 85.0))
			game.allies.raise_towers(game, spots)
			target = middle
		"outpost":
			var id: int = game.allies.pick_house(game)
			if id < 0:
				# Nothing left standing around here: the zone does instead.
				start(game, "zone")
				return
			game.allies.claim(game, id)
			target = game.allies.post.pos
			if not str(game.city.houses[id].type).begins_with("house"):
				named = "STELLUNG EINNEHMEN"


func finish(game, won: bool, reward_at: Vector2) -> void:
	success = won
	result = INFO[type].won if won else INFO[type].lost
	after = str(INFO[type].get("after", "")) if won else ""
	result_time = RESULT_TIME + (1.2 if not after.is_empty() else 0.0)
	if won:
		game.crates.append(reward_at)
		game.motes.reward(reward_at, 6 + int(game.elapsed / 40.0))
		game.play_sfx(&"level_up")
	_clear(game)


func _update_hauler(game) -> void:
	for enemy in game.enemies:
		if enemy.kind == EnemyTraits.HAULER:
			target = enemy.pos
			progress = 1.0 - clampf(float(enemy.hp) / enemy.max_hp, 0.0, 1.0)
			return
	finish(game, true, target)


func _update_towers(game) -> void:
	var open: Array[Dictionary] = game.allies.open_towers()
	if open.is_empty():
		finish(game, true, game.player + Vector2(0, -90))
		return
	var held := 0.0
	var best := INF
	for tower in open:
		held += tower.hold
		var far: float = tower.pos.distance_to(game.player)
		if far < best:
			best = far
			target = tower.pos
	progress = (RunAllies.TOWERS - open.size() + held) / RunAllies.TOWERS


func _update_outpost(game, delta: float) -> void:
	var allies: RunAllies = game.allies
	if allies.post.is_empty():
		finish(game, false, Vector2.INF)
		return
	if allies.at_post(game.player) and not game.pilot.falling():
		progress = minf(1.0, progress + delta / POST_HOLD)
	allies.post.hold = progress
	if progress >= 1.0:
		allies.post.ours = true
		finish(game, true, game.player + Vector2(0, -90))


func _clear(game) -> void:
	if game.allies:
		game.allies.give_up(game, type)
	type = ""
	target = Vector2.INF
	game.enemies = game.enemies.filter(func(e): return e.kind != EnemyTraits.HAULER)


# A free spot around the player that stays inside the arena. `room`: no walls within this distance.
## The place closest to `spot` with `room` to every wall.
func _clearing(game, spot: Vector2, room: float) -> Vector2:
	for ring in 7:
		for i in (1 if ring == 0 else 10):
			var at: Vector2 = spot + Vector2.from_angle(TAU * i / 10.0 + ring) * ring * 26.0
			if absf(at.x) < 1600.0 and absf(at.y) < 1000.0 and not game.city.houses.any(func(house: Dictionary) -> bool: return house.standing and CityBlocks.gap_to(house, at) < room):
				return at
	return game.city.outside(spot, 60.0)


func _spot(game, distance: float, room := 0.0) -> Vector2:
	var angle: float = game.dice.randf() * TAU
	var second := Vector2.INF
	for i in range(36):
		var spot: Vector2 = game.player + Vector2.from_angle(angle + TAU * i / 12.0) * (distance + 60.0 * int(i / 12.0))
		if absf(spot.x) < 1550.0 and absf(spot.y) < 950.0:
			if room <= 0.0 or not game.city.houses.any(func(house: Dictionary) -> bool: return house.standing and CityBlocks.gap_to(house, spot) < room):
				return spot
			second = spot
	return second if second != Vector2.INF else Vector2.ZERO
