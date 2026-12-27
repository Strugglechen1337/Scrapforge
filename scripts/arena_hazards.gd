class_name ArenaHazards
extends RefCounted
## Every arena has a danger of its own that strikes friend and foe alike: a freight train in the yard,
## molten metal in the hall, a sandstorm in the ruins. All of them are announced first.

const KINDS := {"yard": "train", "hall": "metal", "ruins": "storm"}
const FIRST := 58.0
const EVERY := Vector2(46.0, 62.0)

const TRAIN_WARN := 2.6
const TRAIN_SPEED := 1500.0
const TRAIN_WAGONS := 7
const WAGON := 330.0
const TRAIN_HALF := 74.0
const TRAIN_DAMAGE := 30.0
const TRAIN_CRUSH := 420.0
## Where trains start and end, in units from the middle.
const TRAIN_FROM := 2600.0

const POUR_WARN := 1.7
const POUR_TIME := 6.5
const POUR_RADIUS := 105.0
const POURS := 6
const POUR_DPS := 13.0
const POUR_ENEMY_DPS := 85.0

const STORM_WARN := 2.2
const STORM_TIME := 15.0
const STORM_PUSH := 46.0
## How fast the swarm still walks in the storm.
const STORM_SLOW := 0.72

## Seconds of play until the next one. Counts only while nothing is going on.
var wait := FIRST
## "", "warn" or "on"
var phase := ""
var time := 0.0
var site := "ruins"
## Train: the track (y), its direction and the position of its head (x).
var track := 0.0
var way := 1.0
var head := 0.0
var train_hit := false
## Molten metal: pos, age.
var pools: Array[Dictionary] = []
var wind := Vector2.RIGHT
## 0 to 1: how thick the sand in the air is.
var haze := 0.0


func kind() -> String:
	return KINDS[site]


func warned() -> bool:
	return not phase.is_empty()


func running() -> bool:
	return phase == "on"


func update(game, delta: float) -> void:
	site = ArenaCatalog.site(game.progress.selected_arena)
	haze = move_toward(haze, 1.0 if running() and kind() == "storm" else 0.0, delta * 0.55)
	if phase.is_empty():
		wait -= delta * Mutations.factor(game.progress.mutations, "hazard")
		# Not on top of another announcement, and the boss gets his entrance.
		if wait <= 0.0 and not RunBanner.showing(game):
			start(game)
		return
	time += delta
	match kind():
		"train":
			_step_train(game, delta)
		"metal":
			_step_metal(game, delta)
		"storm":
			_step_storm(game, delta)


func start(game) -> void:
	phase = "warn"
	time = 0.0
	var rng: RandomNumberGenerator = game.dice
	match kind():
		"train":
			# The track that is closer to the mech, so it matters.
			track = SiteLayouts.TRACKS[0] * 50.0
			for other: float in SiteLayouts.TRACKS:
				if absf(other * 50.0 - game.player.y) < absf(track - game.player.y):
					track = other * 50.0
			way = 1.0 if rng.randf() < 0.5 else -1.0
			head = -way * TRAIN_FROM
			train_hit = false
			RunBanner.say(game, "GÜTERZUG", "Runter von den Gleisen", RunBanner.RED, true)
			game.play_sfx(&"alarm", Vector2.INF, 0.62)
		"metal":
			pools.clear()
			for i in POURS:
				# One where the mech stands, the others around it.
				var spot: Vector2 = game.player + game.move_vel * 0.5 if i == 0 else game.player + Vector2.from_angle(TAU * i / (POURS - 1.0) + rng.randf_range(-0.4, 0.4)) * rng.randf_range(220.0, 430.0)
				pools.append({"pos": spot.clamp(Vector2(-1700, -1100), Vector2(1700, 1100)), "age": -i * 0.16})
			RunBanner.say(game, "GUSSPFANNE KIPPT", "Flüssiges Metall fällt herab", RunBanner.RED, true)
			game.play_sfx(&"alarm", Vector2.INF, 0.8)
		"storm":
			wind = Vector2.from_angle(rng.randf_range(-0.35, 0.35)) * (1.0 if rng.randf() < 0.5 else -1.0)
			RunBanner.say(game, "SANDSTURM", "Der Wind schiebt alles vor sich her", Color("ffc873"), true)
			game.play_sfx(&"alarm", Vector2.INF, 0.7)


func _finish(game) -> void:
	phase = ""
	pools.clear()
	wait = game.dice.randf_range(EVERY.x, EVERY.y)


## Where the last wagon ends.
func tail() -> float:
	return head - way * WAGON * TRAIN_WAGONS


func _step_train(game, delta: float) -> void:
	if phase == "warn":
		if time >= TRAIN_WARN:
			phase = "on"
			game.play_sfx(&"boss", Vector2.INF, 1.25)
		return
	var before := head
	head += way * TRAIN_SPEED * delta
	# Whatever stands on the rails is swept away.
	if game.city.active():
		var x := before
		while (head - x) * way > 0.0:
			if absf(x) < 1900.0:
				game.city.trample(game, Vector2(x, track), RunSimulation.BOSS_REACH)
			x += way * 40.0
	var middle := (head + tail()) * 0.5
	var half := absf(head - tail()) * 0.5
	for enemy in game.enemies:
		if absf(enemy.pos.y - track) > TRAIN_HALF or absf(enemy.pos.x - middle) > half + 30.0 or enemy.hp <= 0.0:
			continue
		if enemy.kind in CameraFeedback.BOSS_KINDS:
			if not enemy.get("train_hit", false):
				enemy["train_hit"] = true
				DamageReport.hit(game, enemy, enemy.max_hp * 0.08, "train")
				enemy.flash = 0.3
			continue
		DamageReport.hit(game, enemy, TRAIN_CRUSH * RunSimulation.threat(game), "train")
		enemy["knock"] = Vector2(way * 420.0, signf(enemy.pos.y - track) * 330.0)
	var bulk: float = game.pilot.bulk()
	if not game.pilot.falling() and absf(game.player.y - track) < TRAIN_HALF + 14.0 * bulk and absf(game.player.x - middle) < half + 24.0:
		# Thrown clear of the rails, and hurt once.
		var side := 1.0 if game.player.y >= track else -1.0
		game.player.y = track + side * (TRAIN_HALF + 16.0 * bulk)
		game.move_vel = Vector2(way * 260.0, side * 420.0)
		if not train_hit:
			train_hit = true
			game.weapons.damage(game, TRAIN_DAMAGE)
			game.hit_flash = 0.6
			game.feedback("boss_slam")
	if absf(head - game.player.x) < 700.0:
		game.shake = maxf(game.shake, 1.6 if game.shake_enabled else 0.0)
	if tail() * way > TRAIN_FROM:
		for enemy in game.enemies:
			enemy.erase("train_hit")
		_finish(game)


func _step_metal(game, delta: float) -> void:
	phase = "on" if time > POUR_WARN else "warn"
	var player_hurt := false
	for pool in pools:
		var before: float = pool.age
		pool.age += delta
		if before < POUR_WARN and pool.age >= POUR_WARN:
			game.play_sfx(&"mortar", pool.pos, 0.6)
			game.world_3d.effects_3d.blow(pool.pos, "inferno", 1.7)
			game.city.blast(game, pool.pos, POUR_RADIUS, 40.0, false)
		if pool.age < POUR_WARN or pool.age > POUR_WARN + POUR_TIME:
			continue
		for enemy in game.enemies:
			if enemy.pos.distance_to(pool.pos) < POUR_RADIUS and enemy.kind != 4:
				DamageReport.hit(game, enemy, POUR_ENEMY_DPS * RunSimulation.threat(game) * delta, "metal")
		player_hurt = player_hurt or pool.pos.distance_to(game.player) < POUR_RADIUS - 8.0
	if player_hurt and not game.pilot.falling():
		game.weapons.damage(game, POUR_DPS * delta)
		game.hit_flash = maxf(game.hit_flash, 0.35)
	if pools.all(func(pool): return pool.age > POUR_WARN + POUR_TIME + 0.8):
		_finish(game)


func _step_storm(game, delta: float) -> void:
	if phase == "warn":
		if time >= STORM_WARN:
			phase = "on"
			time = 0.0
		return
	if time >= STORM_TIME:
		_finish(game)
		return
	var push := wind * STORM_PUSH * haze * delta
	for enemy in game.enemies:
		if enemy.kind not in CameraFeedback.BOSS_KINDS and enemy.get("phase", "") != "charge":
			enemy.pos += push * (1.6 if enemy.kind == 4 else 1.0)
	if not game.pilot.falling() and game.pilot.leap <= 0.0:
		game.player = (game.player + push * (1.25 if game.pilot.on_foot() else 0.8)).clamp(Vector2(-1800, -1200), Vector2(1800, 1200))
		if game.pilot.on_foot() and not game.ride.riding():
			game.player = game.city.outside(game.player, 17.0)


## Share of its speed that the swarm keeps.
func drag() -> float:
	return lerpf(1.0, STORM_SLOW, haze)


## 0 to 1: how far a pool has come from the warning to the pour, and how hot it still is.
static func pool_heat(pool: Dictionary) -> float:
	var age: float = pool.age - POUR_WARN
	return smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(POUR_TIME - 0.6, POUR_TIME + 0.7, age))
