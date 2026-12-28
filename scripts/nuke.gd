class_name Nuke
extends RefCounted
## The nuclear strike: a warhead on the floor, the missile that leaves the mech, and the blast that clears the field.

const CLIMB := 0.95
const DIVE := 0.55
## How long the cloud stands after the impact.
const CLOUD := 4.6
const WAVE_SPEED := 1500.0
const WAVE_REACH := 3600.0
const PICKUP_RADIUS := 52.0
## Houses, containers and machines within this distance fall.
const CRUSH := 330.0
## Buildings inside fall at once, the others when the front reaches them. Beyond CRUSH they are only battered.
const FIREBALL := 170.0
const BATTER := 420.0
const BOSS_SHARE := 0.12
## Every destroyed elite makes the next one more likely to carry a warhead.
const LUCK_STEP := 0.12
## Where it may land, seen from the mech: beside or behind it, so the cloud never hides the mech.
const AWAY := Vector2(-0.503, -0.864)
const DEPTH := Vector2(10.0, 60.0)
const ASIDE := Vector2(110.0, 230.0)

var pickups: Array[Vector2] = []
var luck := 0.0
## Seconds since launch, below zero when nothing flies.
var time := -1.0
var from := Vector2.ZERO
var target := Vector2.ZERO
var wave := 0.0
var houses_hit := {}
var bosses_hit: Array = []


func active() -> bool:
	return time >= 0.0


func landed() -> bool:
	return time >= CLIMB + DIVE


func since_impact() -> float:
	return time - CLIMB - DIVE


func elite_died(at: Vector2, rng: RandomNumberGenerator = null) -> void:
	luck += LUCK_STEP
	if pickups.is_empty() and (rng.randf() if rng != null else randf()) < luck:
		luck = 0.0
		pickups.append(at + Vector2(0, 46))


func launch(game) -> void:
	time = 0.0
	wave = 0.0
	bosses_hit.clear()
	from = game.player
	target = _aim(game)
	game.play_sfx(&"rocket", from, 0.62)
	game.feedback("nuke_launch")


## Towards the crowd, but fully on screen.
func _aim(game) -> Vector2:
	var middle := Vector2.ZERO
	var count := 0
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(game.player) < 520.0:
			middle += enemy.pos
			count += 1
	var way: Vector2 = middle / count - game.player if count > 0 else Vector2(0, -1)
	var side := AWAY.orthogonal()
	var across := way.dot(side)
	across = clampf(absf(across), ASIDE.x, ASIDE.y) * (1.0 if across >= 0.0 else -1.0)
	return (game.player + AWAY * clampf(way.dot(AWAY), DEPTH.x, DEPTH.y) + side * across).clamp(Vector2(-1760, -1160), Vector2(1760, 1160))


func update(game, delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		if not active() and game.player.distance_to(pickups[i]) < PICKUP_RADIUS:
			pickups.remove_at(i)
			launch(game)
	if not active():
		return
	var before := landed()
	time += delta
	if not landed():
		return
	if not before:
		_impact(game)
	if wave < WAVE_REACH:
		wave += WAVE_SPEED * delta
		_sweep(game)
	if since_impact() > CLOUD:
		time = -1.0


func _impact(game) -> void:
	game.play_sfx(&"nuke")
	game.feedback("nuke")
	game.white_flash = 1.0
	game.enemy_shots.clear()
	game.world_3d.effects_3d.scorch(target, 4.5)
	houses_hit.clear()
	_shatter(game)


## The front tears down what stands close and batters everything it passes after that.
func _shatter(game) -> void:
	for id in game.city.houses.size():
		var house: Dictionary = game.city.houses[id]
		if not house.standing or houses_hit.has(id):
			continue
		var gap := CityBlocks.gap_to(house, target)
		if gap > minf(maxf(wave, FIREBALL), CRUSH + BATTER):
			continue
		houses_hit[id] = true
		if gap < CRUSH:
			game.city.collapse(game, id, target, false)
		else:
			game.city.hurt(game, id, target, house.hp * lerpf(0.85, 0.25, (gap - CRUSH) / BATTER), false)
			if house.standing:
				game.world_3d.impacts.burn(house, target, CRUSH)


## Whatever the front has passed is gone. Bosses survive, badly dented.
func _sweep(game) -> void:
	_shatter(game)
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(target) > wave:
			continue
		if enemy.kind not in CameraFeedback.BOSS_KINDS:
			DamageReport.hit(game, enemy, maxf(enemy.hp, 0.0), "nuke")
			enemy.hp = 0
			enemy["nuked"] = true
		elif enemy not in bosses_hit:
			bosses_hit.append(enemy)
			DamageReport.hit(game, enemy, enemy.max_hp * BOSS_SHARE, "nuke")
			enemy.flash = 0.3
