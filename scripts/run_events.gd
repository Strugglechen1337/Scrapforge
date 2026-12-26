class_name RunEvents
extends RefCounted
## Short tasks between the waves: hunt a scrap hauler, break out of a ring, hold a zone.
## One at a time, never during the boss fight. Success always drops a crate.

const FIRST_AT := 45.0
const GAP := 46.0
## No new event this close to the boss.
const LAST_AT := 262.0
## None starts within this many seconds before a boss.
const BOSS_REST := RunSimulation.BOSS_AT - LAST_AT
const RESULT_TIME := 2.0
const TYPES := ["hauler", "ring", "zone"]
const INFO := {
	"hauler": {"title": "SCHROTT-TRANSPORTER", "hint": "Zerstöre ihn, bevor er entkommt", "time": 24.0, "won": "LADUNG GESICHERT", "lost": "TRANSPORTER ENTKOMMEN"},
	"ring": {"title": "EINGEKESSELT", "hint": "Zerschlage den Ring", "time": 22.0, "won": "RING ZERSCHLAGEN", "lost": "DER RING HÄLT"},
	"zone": {"title": "BERGUNGSZONE", "hint": "Halte die Zone, bis die Kiste frei ist", "time": 32.0, "won": "KISTE GEBORGEN", "lost": "BERGUNG GESCHEITERT"},
}
const ZONE_RADIUS := 140.0
const ZONE_HOLD := 8.0
## Share of the ring that has to fall.
const RING_SHARE := 0.8

var next_at := FIRST_AT
var type := ""
var time_left := 0.0
var progress := 0.0
## Where to go, or Vector2.INF.
var target := Vector2.INF
var result := ""
var result_time := 0.0
var success := false
var ring_size := 0
var bag: Array = []


func active() -> bool:
	return not type.is_empty()


func visible() -> bool:
	return active() or result_time > 0.0


func title() -> String:
	return INFO[type].title if active() else result


func hint() -> String:
	return INFO[type].hint if active() else ""


func update(game, delta: float) -> void:
	result_time = maxf(0.0, result_time - delta)
	if game.boss_spawned:
		if active():
			_clear(game)
		return
	if not active():
		if game.elapsed >= next_at and game.elapsed <= game.boss_at - BOSS_REST:
			if bag.is_empty():
				bag = TYPES.duplicate()
				bag.shuffle()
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
	if active() and time_left <= 0.0:
		finish(game, false, Vector2.INF)


func start(game, which: String) -> void:
	type = which
	time_left = INFO[which].time
	progress = 0.0
	target = Vector2.INF
	result_time = 0.0
	next_at = game.elapsed + GAP
	game.play_sfx(&"boss", Vector2.INF, 1.35)
	match which:
		"hauler":
			var hauler := RunSimulation.make_enemy(EnemyTraits.HAULER, _spot(game, 330.0))
			hauler.max_hp = roundi(80.0 + game.elapsed * 1.6)
			hauler.hp = hauler.max_hp
			hauler["side"] = 1.0 if randf() < 0.5 else -1.0
			game.enemies.append(hauler)
			target = hauler.pos
		"ring":
			ring_size = 14 + int(game.elapsed / 12.0)
			for i in range(ring_size):
				var spot: Vector2 = game.player + Vector2.from_angle(TAU * i / ring_size) * 400.0
				var enemy := RunSimulation.make_enemy(EnemyTraits.BOMBER if i % 9 == 4 else 0, spot)
				enemy.speed = 78.0
				enemy["ring"] = true
				RunSimulation.toughen(game, enemy)
				game.enemies.append(enemy)
		"zone":
			target = _spot(game, 430.0)


func finish(game, won: bool, reward_at: Vector2) -> void:
	success = won
	result = INFO[type].won if won else INFO[type].lost
	result_time = RESULT_TIME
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


func _clear(game) -> void:
	type = ""
	target = Vector2.INF
	game.enemies = game.enemies.filter(func(e): return e.kind != EnemyTraits.HAULER)


# A free spot around the player that stays inside the arena.
func _spot(game, distance: float) -> Vector2:
	var angle := randf() * TAU
	for i in range(12):
		var spot: Vector2 = game.player + Vector2.from_angle(angle + TAU * i / 12.0) * distance
		if absf(spot.x) < 1550.0 and absf(spot.y) < 950.0:
			return spot
	return Vector2.ZERO
