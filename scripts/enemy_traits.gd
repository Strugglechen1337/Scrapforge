class_name EnemyTraits
extends RefCounted
## Special behaviour of single enemy kinds. Every attack is announced on the floor first.

const RAMMER := 6
const BOMBER := 7
const BEARER := 8
const HAULER := 9

const RAM_RANGE := 330.0
const RAM_WINDUP := 0.85
## The lane stops following the player this long before the charge.
const RAM_LOCK := 0.5
const RAM_TIME := 0.7
const RAM_SPEED := 580.0
const RAM_REST := 1.3
const RAM_COOLDOWN := 3.0
const RAM_DAMAGE := 15.0
const RAM_WIDTH := 38.0

const FUSE_RANGE := 66.0
const FUSE_TIME := 0.75
const BLAST_RADIUS := 95.0
const BLAST_DAMAGE := 16.0
const BLAST_ENEMY_DAMAGE := 55.0

## Applied to the squared distance.
const HAULER_PRIORITY := 0.09
## Another enemy has to be this much closer before the weapons turn away from the one they aim at.
const FOCUS_STAYS := 0.62
## Whoever is closer than this is equally close, and turning around for a target has a price.
const AT_HAND := 80.0
const TURN_PRICE := 1.4

const SHIELD_FACTOR := 0.25
## Cosine of half the covered angle.
const SHIELD_COVER := 0.35
const SHIELD_TURN := 1.0


## What the weapons aim at: the nearest enemy, but the hauler counts as much closer.
## Otherwise the swarm in between would always shield it. The aim stays on one enemy for as long
## as that makes sense, so the mech does not twitch between two that are equally close.
static func pick_target(game) -> Dictionary:
	if game.manual_aim:
		return Aiming.target(game)
	var best: Dictionary = game.enemies[0]
	var best_distance := INF
	var kept_distance := INF
	for enemy in game.enemies:
		if enemy.hp <= 0.0:
			continue
		var way: Vector2 = enemy.pos - game.player
		var length := way.length()
		var distance := maxf(length, AT_HAND)
		distance *= distance
		if length > 1.0:
			distance *= 1.0 + TURN_PRICE * 0.5 * (1.0 - way.dot(game.aim_dir) / length)
		if enemy.kind == HAULER:
			distance *= HAULER_PRIORITY
		if is_same(enemy, game.focus):
			kept_distance = distance
		if distance < best_distance:
			best_distance = distance
			best = enemy
	if kept_distance * FOCUS_STAYS > best_distance:
		game.focus = best
	if game.focus.pos.distance_squared_to(game.player) > 1.0:
		game.aim_dir = (game.focus.pos - game.player).normalized()
	return game.focus


## Which special kind a wave enemy becomes, or -1.
static func roll(elapsed: float, rng: RandomNumberGenerator = null) -> int:
	var dice := rng.randf() if rng != null else randf()
	if elapsed >= 40.0 and dice < 0.07:
		return BOMBER
	if elapsed >= 75.0 and dice >= 0.07 and dice < 0.12:
		return RAMMER
	if elapsed >= 110.0 and dice >= 0.12 and dice < 0.16:
		return BEARER
	return -1


## Share of a direct hit that gets through. The bearer covers its front; explosions,
## and shots from the side or from behind, ignore the plate.
static func guard(enemy: Dictionary, from: Vector2) -> float:
	if enemy.kind != BEARER:
		return 1.0
	var heading: Vector2 = enemy.get("heading", Vector2.ZERO)
	return SHIELD_FACTOR if (from - enemy.pos).normalized().dot(heading) > SHIELD_COVER else 1.0


## Moves special kinds. Returns true when the ordinary walk must not run this frame.
static func step(game, enemy: Dictionary, diff: Vector2, walk: float, delta: float) -> bool:
	match enemy.kind:
		RAMMER:
			return _step_rammer(game, enemy, diff, delta)
		BOMBER:
			return _step_bomber(game, enemy, diff, delta)
		BEARER:
			var heading: Vector2 = enemy.get("heading", diff.normalized())
			var turn := clampf(heading.angle_to(diff), -SHIELD_TURN * delta, SHIELD_TURN * delta)
			enemy["heading"] = heading.rotated(turn)
		HAULER:
			_step_hauler(enemy, diff, walk, delta)
			return true
	return false


static func _step_rammer(game, enemy: Dictionary, diff: Vector2, delta: float) -> bool:
	var phase: String = enemy.get("phase", "")
	enemy["phase_time"] = enemy.get("phase_time", 0.0) - delta
	match phase:
		"windup":
			if enemy.phase_time > RAM_LOCK:
				enemy["heading"] = diff.normalized()
			if enemy.phase_time <= 0.0:
				enemy["phase"] = "charge"
				enemy["phase_time"] = RAM_TIME
				enemy["ram_hit"] = false
				game.play_sfx(&"dash", enemy.pos, 0.7)
			return true
		"charge":
			enemy["knock"] = Vector2.ZERO
			enemy.pos += enemy.heading * RAM_SPEED * delta
			if not enemy.ram_hit and enemy.pos.distance_to(game.player) < RAM_WIDTH + 6.0:
				enemy["ram_hit"] = true
				game.weapons.damage(game, RAM_DAMAGE)
				game.hit_flash = 0.5
				game.feedback("brute_death")
			if enemy.phase_time <= 0.0:
				enemy["phase"] = "rest"
				enemy["phase_time"] = RAM_REST
			return true
		"rest":
			if enemy.phase_time <= 0.0:
				enemy["phase"] = ""
				enemy["phase_time"] = RAM_COOLDOWN
				enemy.erase("heading")
			return true
	if enemy.phase_time <= 0.0 and diff.length() < RAM_RANGE:
		enemy["phase"] = "windup"
		enemy["phase_time"] = RAM_WINDUP
		enemy["heading"] = diff.normalized()
		return true
	return false


static func _step_bomber(game, enemy: Dictionary, diff: Vector2, delta: float) -> bool:
	if enemy.has("fuse"):
		enemy.fuse -= delta
		if enemy.fuse <= 0.0:
			enemy.hp = 0.0
			if diff.length() < BLAST_RADIUS:
				game.weapons.damage(game, BLAST_DAMAGE)
				game.hit_flash = 0.5
				game.feedback("player_shot")
		return true
	if diff.length() < FUSE_RANGE:
		enemy["fuse"] = FUSE_TIME
		return true
	return false


# Runs away from the player and turns along the arena edge.
static func _step_hauler(enemy: Dictionary, diff: Vector2, walk: float, delta: float) -> void:
	var away := -diff.normalized()
	var inward := Vector2(-enemy.pos.x / 1700.0, -enemy.pos.y / 1100.0)
	var push := Vector2(signf(inward.x) * pow(absf(inward.x), 6.0), signf(inward.y) * pow(absf(inward.y), 6.0))
	var wanted := (away * clampf(520.0 / maxf(diff.length(), 1.0), 0.35, 1.0) + push * 2.2 + away.orthogonal() * float(enemy.get("side", 1.0)) * 0.45).normalized()
	var heading: Vector2 = enemy.get("heading", wanted)
	enemy["heading"] = heading.slerp(wanted, minf(1.0, delta * 3.5)).normalized()
	enemy.pos = (enemy.pos + enemy.heading * enemy.speed * walk * delta).clamp(Vector2(-1760, -1160), Vector2(1760, 1160))


## Bombers blow up when they die, too, and may set each other off. Only the lit fuse hurts
## the player, so shooting them early is always right.
static func detonate(game) -> void:
	var again := true
	while again:
		again = false
		for enemy in game.enemies:
			if enemy.kind != BOMBER or enemy.hp > 0 or enemy.get("spent", false):
				continue
			enemy["spent"] = true
			again = true
			for victim in game.enemies:
				if victim.hp > 0 and victim.kind != HAULER and victim.pos.distance_to(enemy.pos) < BLAST_RADIUS:
					DamageReport.hit(game, victim, BLAST_ENEMY_DAMAGE, "bomb")
					victim.flash = 0.15
			SwarmPhysics.knock_area(game.enemies, enemy.pos, BLAST_RADIUS, 320.0, enemy)
