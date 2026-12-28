class_name ArenaHazards
extends RefCounted
## Every arena has a danger of its own that strikes friend and foe alike: a freight train in the yard,
## molten metal in the hall, a sandstorm in the ruins, a blizzard on the ice, bombs on the base, gas from the
## reactor, a cutting beam in the factory, and scrap that gets up again. All of them are announced first.

const KINDS := {"yard": "train", "hall": "metal", "ruins": "storm", "ice": "frost", "base": "strike", "reactor": "leak", "factory": "laser", "graveyard": "rise"}
## These two fill the air.
const WEATHER := ["storm", "frost"]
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

## In the blizzard the mech freezes too.
const FROST_SLOW := 0.60
const FROST_MECH := 0.80
## The mech slides on ice all the time: share of its usual grip.
const ICE_GRIP := 0.38

const BOMBS := 15
const BOMB_WARN := 1.5
const BOMB_GAP := 0.11
const BOMB_STEP := 118.0
const BOMB_RADIUS := 98.0
const BOMB_DAMAGE := 24.0
const BOMB_CRUSH := 190.0

const CLOUDS := 5
const GAS_WARN := 1.8
const GAS_TIME := 11.0
const GAS_RADIUS := 165.0
const GAS_DRIFT := 34.0
const GAS_DPS := 7.0
const GAS_ENEMY_DPS := 34.0

const BEAM_WARN := 2.2
const BEAM_FROM := 1000.0
const BEAM_SPEED := 330.0
const BEAM_WIDE := 24.0
const BEAM_DAMAGE := 24.0
const BEAM_CRUSH := 170.0

const GRAVES := 5
const GRAVE_WARN := 1.9
const GRAVE_RADIUS := 90.0
const RISEN := 5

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
## Cutting beam: x of the beam and of the middle of its path, how often it still turns.
var beam := 0.0
var beam_mid := 0.0
var beam_left := 0
var beam_hit := false


func kind() -> String:
	return KINDS[site]


func warned() -> bool:
	return not phase.is_empty()


func running() -> bool:
	return phase == "on"


func update(game, delta: float) -> void:
	site = ArenaCatalog.site(game.progress.selected_arena)
	haze = move_toward(haze, 1.0 if running() and kind() in WEATHER else 0.0, delta * 0.55)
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
		"storm", "frost":
			_step_storm(game, delta)
		"strike":
			_step_strike(game, delta)
		"leak":
			_step_leak(game, delta)
		"laser":
			_step_laser(game, delta)
		"rise":
			_step_rise(game, delta)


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
		"frost":
			wind = Vector2.from_angle(rng.randf_range(-0.35, 0.35)) * (1.0 if rng.randf() < 0.5 else -1.0)
			RunBanner.say(game, "BLIZZARD", "Die Kälte bremst alle, auch dich", Color("9fd8ff"), true)
			game.play_sfx(&"alarm", Vector2.INF, 0.75)
		"strike":
			# A line of bombs through the place the mech is running to.
			pools.clear()
			var along := Vector2.from_angle(rng.randf() * TAU)
			var middle: Vector2 = game.player + game.move_vel * 0.6
			for i in BOMBS:
				var spot := middle + along * (i - BOMBS / 2) * BOMB_STEP + along.orthogonal() * rng.randf_range(-42.0, 42.0)
				pools.append({"pos": spot, "age": -i * BOMB_GAP, "blown": false})
			RunBanner.say(game, "LUFTANGRIFF", "Raus aus der Schneise", RunBanner.RED, true)
			game.play_sfx(&"alarm", Vector2.INF, 0.9)
		"leak":
			pools.clear()
			wind = Vector2.from_angle(rng.randf() * TAU)
			for i in CLOUDS:
				var spot: Vector2 = game.player + game.move_vel * 0.4 if i == 0 else game.player + Vector2.from_angle(TAU * i / (CLOUDS - 1.0) + rng.randf_range(-0.4, 0.4)) * rng.randf_range(300.0, 560.0)
				pools.append({"pos": spot.clamp(Vector2(-1700, -1100), Vector2(1700, 1100)), "age": -i * 0.2})
			RunBanner.say(game, "STRAHLUNGSLECK", "Bleib aus den grünen Wolken", Color("9dff6a"), true)
			game.play_sfx(&"alarm", Vector2.INF, 0.6)
		"laser":
			way = 1.0 if rng.randf() < 0.5 else -1.0
			beam_mid = clampf(game.player.x, -1000.0, 1000.0)
			beam = beam_mid - way * BEAM_FROM
			beam_left = 1
			beam_hit = false
			RunBanner.say(game, "SCHNEIDELASER", "Mit dem Schub hindurch", RunBanner.RED, true)
			game.play_sfx(&"alarm", Vector2.INF, 1.1)
		"rise":
			pools.clear()
			for i in GRAVES:
				var spot: Vector2 = game.player + Vector2.from_angle(TAU * i / GRAVES + rng.randf_range(-0.4, 0.4)) * rng.randf_range(230.0, 390.0)
				pools.append({"pos": spot.clamp(Vector2(-1700, -1100), Vector2(1700, 1100)), "age": -i * 0.18, "blown": false})
			RunBanner.say(game, "DIE TOTEN ERWACHEN", "Aus dem Schrott steigen alte Maschinen", Color("ff9a5a"), true)
			game.play_sfx(&"alarm", Vector2.INF, 0.5)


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


func _hurt_player(game, damage: float, flash := 0.6) -> void:
	if game.pilot.falling():
		return
	var before: float = game.hp
	game.weapons.damage(game, damage)
	if game.hp < before:
		game.hit_flash = maxf(game.hit_flash, flash)


func _step_strike(game, delta: float) -> void:
	phase = "on" if time > BOMB_WARN else "warn"
	for bomb in pools:
		bomb.age += delta
		if bomb.blown or bomb.age < BOMB_WARN:
			continue
		bomb.blown = true
		game.world_3d.effects_3d.shell_impact(bomb.pos, BOMB_RADIUS)
		game.play_sfx(&"explosion", bomb.pos, 0.8)
		game.city.blast(game, bomb.pos, BOMB_RADIUS, 90.0, false)
		for enemy in game.enemies:
			if enemy.pos.distance_to(bomb.pos) < BOMB_RADIUS:
				DamageReport.hit(game, enemy, enemy.max_hp * 0.03 if enemy.kind in CameraFeedback.BOSS_KINDS else BOMB_CRUSH * RunSimulation.threat(game), "strike")
				enemy.flash = 0.2
		SwarmPhysics.knock_area(game.enemies, bomb.pos, BOMB_RADIUS * 1.3, 420.0)
		if bomb.pos.distance_to(game.player) < BOMB_RADIUS - 6.0:
			_hurt_player(game, BOMB_DAMAGE)
		if bomb.pos.distance_to(game.player) < 500.0:
			game.shake = maxf(game.shake, 3.0 if game.shake_enabled else 0.0)
	if pools.all(func(bomb): return bomb.blown):
		_finish(game)


## 0 to 1: how thick a cloud is.
static func gas(pool: Dictionary) -> float:
	var age: float = pool.age - GAS_WARN
	return smoothstep(0.0, 1.0, age) * (1.0 - smoothstep(GAS_TIME - 1.6, GAS_TIME, age))


func _step_leak(game, delta: float) -> void:
	phase = "on" if time > GAS_WARN else "warn"
	var inside := false
	for cloud in pools:
		cloud.age += delta
		var thick := gas(cloud)
		if thick <= 0.0:
			continue
		cloud.pos += wind * GAS_DRIFT * delta
		for enemy in game.enemies:
			if enemy.pos.distance_to(cloud.pos) < GAS_RADIUS:
				DamageReport.hit(game, enemy, GAS_ENEMY_DPS * RunSimulation.threat(game) * thick * delta, "gas")
		inside = inside or (thick > 0.3 and cloud.pos.distance_to(game.player) < GAS_RADIUS - 14.0)
	if inside:
		_hurt_player(game, GAS_DPS * delta, 0.3)
	if pools.all(func(cloud): return cloud.age > GAS_WARN + GAS_TIME):
		_finish(game)


func _step_laser(game, delta: float) -> void:
	if phase == "warn":
		if time >= BEAM_WARN:
			phase = "on"
			game.play_sfx(&"laser", Vector2.INF, 0.5)
		return
	var before := beam
	beam += way * BEAM_SPEED * delta
	var from := minf(before, beam) - BEAM_WIDE
	var to := maxf(before, beam) + BEAM_WIDE
	for enemy in game.enemies:
		if enemy.pos.x > from and enemy.pos.x < to and enemy.get("cut", 0) != beam_left + 1:
			enemy["cut"] = beam_left + 1
			DamageReport.hit(game, enemy, enemy.max_hp * 0.04 if enemy.kind in CameraFeedback.BOSS_KINDS else BEAM_CRUSH * RunSimulation.threat(game), "beam")
			enemy.flash = 0.2
	if not beam_hit and game.player.x > from and game.player.x < to and not game.dash.active():
		beam_hit = true
		_hurt_player(game, BEAM_DAMAGE)
		game.feedback("boss_slam")
	if absf(beam - beam_mid) > BEAM_FROM and (beam - beam_mid) * way > 0.0:
		if beam_left > 0:
			# Back once more.
			beam_left -= 1
			way = -way
			beam_hit = false
			return
		for enemy in game.enemies:
			enemy.erase("cut")
		_finish(game)


func _step_rise(game, delta: float) -> void:
	phase = "on" if time > GRAVE_WARN else "warn"
	for grave in pools:
		grave.age += delta
		if grave.blown or grave.age < GRAVE_WARN:
			continue
		grave.blown = true
		game.world_3d.effects_3d.shell_impact(grave.pos, GRAVE_RADIUS)
		game.play_sfx(&"explosion", grave.pos, 0.6)
		if grave.pos.distance_to(game.player) < GRAVE_RADIUS:
			_hurt_player(game, 10.0)
		for i in RISEN:
			if game.enemies.size() >= RunSimulation.MAX_WAVE_ENEMIES:
				break
			var kind_of := 2 if i == 0 and game.elapsed > 120.0 else (1 if i < 2 and game.elapsed > 45.0 else 0)
			var foe: Dictionary = RunSimulation.toughen(game, RunSimulation.make_enemy(kind_of, grave.pos + Vector2.from_angle(TAU * i / RISEN) * 46.0, false, game.dice))
			# Half rusted away already.
			foe.hp *= 0.7
			foe.flash = 0.4
			game.enemies.append(foe)
	if pools.all(func(grave): return grave.blown):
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
	var push := wind * STORM_PUSH * haze * delta * (0.45 if kind() == "frost" else 1.0)
	for enemy in game.enemies:
		if enemy.kind not in CameraFeedback.BOSS_KINDS and enemy.get("phase", "") != "charge":
			enemy.pos += push * (1.6 if enemy.kind == 4 else 1.0)
	if not game.pilot.falling() and game.pilot.leap <= 0.0:
		game.player = (game.player + push * (1.25 if game.pilot.on_foot() else 0.8)).clamp(Vector2(-1800, -1200), Vector2(1800, 1200))
		if game.pilot.on_foot() and not game.ride.riding():
			game.player = game.city.outside(game.player, 17.0)


## Share of its speed that the swarm keeps.
func drag() -> float:
	return lerpf(1.0, FROST_SLOW if kind() == "frost" else STORM_SLOW, haze)


## Share of its speed that the mech keeps.
func mech_drag() -> float:
	return lerpf(1.0, FROST_MECH, haze) if kind() == "frost" else 1.0


func grip() -> float:
	return ICE_GRIP if site == "ice" else 1.0


## 0 to 1: how far a pool has come from the warning to the pour, and how hot it still is.
static func pool_heat(pool: Dictionary) -> float:
	var age: float = pool.age - POUR_WARN
	return smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(POUR_TIME - 0.6, POUR_TIME + 0.7, age))
