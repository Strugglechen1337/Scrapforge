class_name RunSimulation
extends RefCounted

## A run only ends with the pilot dead or the boss beaten. Whoever takes longer than this meets
## an ever tougher swarm.
const PATIENCE := 600.0
const BOSS_AT := 300.0
## Endless: seconds between the death of a boss and the next one.
const ENDLESS_GAP := 90.0
const ELITE_GAP := 28.0
## Waves pause here. The renderer draws EnemySwarm3D.CAPACITY enemies; the gap keeps room
## for elites and the boss, so nothing invisible can ever deal damage.
const MAX_WAVE_ENEMIES := 560
## Between two events the swarm comes in one push from one side, with a breather after it.
const SURGE_FIRST := 76.0
const SURGE_EVERY := RunEvents.GAP
const SURGE_TIME := 8.0
const SURGE_PUSH := 2.7
const SURGE_WIDTH := 0.55
const LULL_TIME := 7.0
const LULL := 0.35
## Seconds a hit takes to fade, and how far below zero it runs before the next one shows.
const SHINE_TIME := 0.12
const SHINE_REST := -0.8
const BOSS_SWARM := 0.5
## A boss flattens houses within this distance.
const BOSS_REACH := 60.0
## Damage per second from one enemy that touches the mech. Every further one adds a share,
## and beyond CROWD_MAX the crowd no longer matters: there is only so much mech to bite.
const TOUCH_DPS := 8.0
const CROWD_SHARE := 0.35
const CROWD_MAX := 2.5
const TOUCH_RANGE := 47.0
## Nobody stands inside the mech.
const BODY_RANGE := 40.0
## How close the bosses that shoot want to get.
const BOSS_STOP := {BossAttacks.REAPER: 290.0, BossAttacks.HELLBRINGER: 110.0, BossAttacks.IRON_SWARM: 210.0}


static func make_enemy(kind: int, position: Vector2, elite := false, rng: RandomNumberGenerator = null) -> Dictionary:
	var initial_attack := (rng.randf_range(2.5, 6.5) if rng != null else randf_range(2.5, 6.5)) if kind == 2 else (1.0 if kind in CameraFeedback.BOSS_KINDS else 2.0)
	var stop_d: float = BOSS_STOP[kind] if BOSS_STOP.has(kind) else 72.0 if kind == 5 else (68.0 if kind == 3 else (220.0 if kind == 2 else (24.0 if kind == 4 else (92.0 if kind == EnemyTraits.BEARER else 42.0))))
	var max_hp: int = [24, 70, 34, 1800, 52, 2600, 84, 26, 120, 200, 2100, 2500, 2700][kind]
	var speed: float = [120.0, 50.0, 75.0, 45.0, 155.0, 52.0, 88.0, 138.0, 58.0, 135.0, 50.0, 60.0, 40.0][kind]
	if elite:
		max_hp = int(round(max_hp * 3.5))
		speed *= 1.15
	return {
		"pos": position,
		"hp": max_hp,
		"max_hp": max_hp,
		"kind": kind,
		"elite": elite,
		"speed": speed,
		"attack": initial_attack,
		"jump_clock": 6.0,
		"jump_warning": 0.0,
		"jump_target": position,
		"flash": 0.0,
		"stop_dist": stop_d,
		"fresh": true,
		"intro": 0.0,
		"stage_lost": 0,
	}


## How much tougher the swarm is than before the first boss. Rises without end once the player fights on.
static func threat(game) -> float:
	var over: float = game.elapsed - (game.endless_from if game.endless else PATIENCE)
	return 1.0 + 0.45 * pow(maxf(0.0, over) / 60.0, 1.25)


## The swarm answers to what the player has found: so much more hull for every prototype.
const FIND_ANSWER := 0.08


## Applies the endless curve and the mutations of the run to a new enemy.
static func toughen(game, enemy: Dictionary) -> Dictionary:
	var danger := threat(game)
	var is_boss: bool = enemy.kind in CameraFeedback.BOSS_KINDS
	var scale := danger * Difficulty.toughness(game, is_boss)
	if is_boss:
		scale *= Mutations.factor(game.progress.mutations, "boss_hp") * game.mission.boss_hull()
	else:
		scale *= Mutations.factor(game.progress.mutations, "enemy_hp") * (1.0 + FIND_ANSWER * game.finds.owned.size())
	if scale != 1.0:
		enemy.max_hp = maxi(1, roundi(enemy.max_hp * scale))
		enemy.hp = enemy.max_hp
	enemy.speed *= Mutations.factor(game.progress.mutations, "speed") * minf(1.35, 1.0 + (danger - 1.0) * 0.06)
	return enemy


static func _pick(game, from: Array) -> Variant:
	return from[game.dice.randi() % from.size()]


static func _order(game) -> Array:
	return CameraFeedback.BOSS_KINDS if game.boss_order.is_empty() else game.boss_order


static func spawn_boss(game) -> void:
	if game.boss_spawned:
		return
	game.boss_spawned = true
	game.play_sfx(&"boss")
	game.play_music("boss")
	var b_kind: int = game.next_boss if game.next_boss >= 0 else _pick(game, ArenaCatalog.bosses(game.progress.selected_arena))
	if game.endless and game.next_boss < 0:
		# Every machine turns up now, never the same one twice in a row.
		b_kind = _pick(game, CameraFeedback.BOSS_KINDS.filter(func(kind): return kind != game.ride.kind))
	var boss := toughen(game, make_enemy(b_kind, game.player + Vector2(215, 25)))
	boss["intro"] = 1.35
	RunBanner.say(game, Campaign.boss_name(game, b_kind), "ZERSTÖRE DEN KOLOSS", RunBanner.RED, true, 2.8)
	game.enemies.append(boss)


static func shoot_enemy(game, origin: Vector2, direction: Vector2, speed := 240.0) -> void:
	if game.enemy_shots.size() >= 32:
		return
	game.enemy_shots.append({"pos": origin, "vel": direction.normalized() * speed, "life": 4.0})


## Enemies per second. Rises in one smooth curve up to the boss, without a sudden wall.
## During the boss fight the swarm thins out, so the boss stays the main threat.
static func spawn_rate(elapsed: float, boss_fight := false) -> float:
	var rate := lerpf(1.35, 8.8, pow(clampf(elapsed / 300.0, 0.0, 1.0), 1.8))
	return rate * BOSS_SWARM if boss_fight else rate


## Seconds since the last push began, or -1 when there is none.
static func surge_age(game) -> float:
	if game.elapsed < SURGE_FIRST or game.boss_spawned or not game.mission.surges():
		return -1.0
	return fmod(game.elapsed - SURGE_FIRST, SURGE_EVERY)


static func surging(game) -> bool:
	var age := surge_age(game)
	return age >= 0.0 and age < SURGE_TIME


## How much faster or slower than usual enemies arrive right now.
static func pace(game) -> float:
	var age := surge_age(game)
	if age < 0.0 or age >= SURGE_TIME + LULL_TIME:
		return 1.0
	return SURGE_PUSH if age < SURGE_TIME else LULL


static func _announce_surge(game) -> void:
	var number := int((game.elapsed - SURGE_FIRST) / SURGE_EVERY)
	if not surging(game) or game.surge == number:
		return
	game.surge = number
	game.surge_side = game.dice.randf() * TAU
	RunBanner.say(game, "SCHWARMWELLE", "Sie kommen von einer Seite", RunBanner.RED, true)
	game.play_sfx(&"alarm")


static func spawn_waves(game, delta: float) -> void:
	if not game.autoplay:
		_announce_surge(game)
	game.spawn_clock -= delta
	if game.spawn_clock > 0:
		return
	if game.autoplay and game.demo_stage >= 2:
		game.spawn_clock = 0.22 if game.enemies.size() < 168 else 0.85
		var roll_auto := randi() % 12
		var kind_auto := 0 if roll_auto < 9 else (1 if roll_auto < 11 else 2)
		var a_auto := PI * 0.32 + randf() * TAU * 0.78
		var e_auto := make_enemy(kind_auto, game.player + Vector2.from_angle(a_auto) * 460)
		if kind_auto != 2:
			e_auto["slot"] = Vector2.from_angle(a_auto) * randf_range(65.0, 280.0)
		game.enemies.append(e_auto)
		return
	if game.enemies.size() >= MAX_WAVE_ENEMIES:
		game.spawn_clock = 0.3
		return
	var rng: RandomNumberGenerator = game.dice
	if game.elapsed >= game.next_elite_at:
		game.next_elite_at += ELITE_GAP * Mutations.factor(game.progress.mutations, "elite_gap") * (Prototypes.BOUNTY_GAP if game.finds.has("bounty") else 1.0)
		var elite_angle := rng.randf() * TAU
		var elite_kind := 1 if rng.randi() % 2 == 0 else 2
		var elite_at: Vector2 = game.player + Vector2.from_angle(elite_angle) * 520.0
		var leader: String = game.champions.next()
		if leader.is_empty():
			game.enemies.append(toughen(game, make_enemy(elite_kind, elite_at, true, rng)))
		else:
			game.enemies.append(Champions.make(game, leader, elite_at))
			Champions.announce(game, leader)
	var wave_count := 2 if (game.elapsed < 2.0 or game.elapsed >= 180.0) else 1
	game.spawn_clock = wave_count / (spawn_rate(game.elapsed, game.boss_spawned) * pace(game) * game.mission.pace() * Mutations.factor(game.progress.mutations, "spawns") * Difficulty.of(game).spawns)
	for w in range(wave_count):
		var roll := rng.randi() % 100
		var kind := 0
		if game.progress.selected_arena == "rainyard" and game.elapsed >= 15.0 and roll >= 75:
			kind = 4
		elif game.elapsed >= 60.0:
			kind = 0 if roll < 72 else (1 if roll < 92 else 2)
		elif game.elapsed >= 25.0:
			kind = 0 if roll < 80 else 1
		var special := EnemyTraits.roll(game.elapsed, rng)
		if special >= 0:
			kind = special
		if Mutations.has(game, "mines") and game.elapsed >= 15.0 and rng.randf() < Mutations.DEFS.mines.bombers:
			kind = EnemyTraits.BOMBER
		var angle: float = game.surge_side + rng.randf_range(-SURGE_WIDTH, SURGE_WIDTH) if surging(game) else rng.randf() * TAU
		var spawn_dist := 280.0 if game.elapsed < 5.0 else 580.0
		game.enemies.append(toughen(game, make_enemy(kind, game.player + Vector2.from_angle(angle) * spawn_dist, false, rng)))


## The circling blades: how many, how far out, how fast, and how wide each one cuts.
static func saw_orbit(game) -> Dictionary:
	if game.ride.riding():
		return {"count": 0, "radius": 0.0, "speed": 0.0, "reach": 0.0}
	var level: int = game.state.level("shredder")
	if level > 0:
		return {"count": ModuleStats.salvo("shredder", level), "radius": 108.0, "speed": 2.6, "reach": 30.0}
	return {"count": ModuleStats.salvo("saw", game.state.level("saw")), "radius": 78.0, "speed": 1.8, "reach": 23.0}


static func update_enemies(game, delta: float) -> void:
	var is_shredder: bool = game.state.level("shredder") > 0
	var saw_id := "shredder" if is_shredder else "saw"
	var saws := saw_orbit(game)
	var saw_dps: float = game.definitions[saw_id].values[maxi(0, game.state.level(saw_id) - 1)] * game.progress.damage_multiplier()
	var saw_crit := 1.0 + ModuleStats.crit_chance(game.state) * (ModuleStats.CRIT_DAMAGE - 1.0)
	var city: bool = game.city.active()
	game.swarm_physics.separate(game.enemies, game.player, delta)
	var touching := 0
	var spike_level: int = game.state.level("spikes")
	var spikes: float = game.definitions["spikes"].values[spike_level - 1] * game.progress.damage_multiplier() if spike_level > 0 else 0.0
	# A pilot is smaller than a mech, a tank larger.
	var bulk: float = game.pilot.bulk()
	var body_range := BODY_RANGE * bulk
	var touch_range_sq := (TOUCH_RANGE * bulk) * (TOUCH_RANGE * bulk)
	var saw_blades: Array[Vector2] = []
	for i in range(saws.count):
		saw_blades.append(game.player + Vector2.from_angle(game.elapsed * saws.speed + TAU * i / saws.count) * saws.radius)
	var saw_reach_sq: float = saws.reach * saws.reach
	# Nobody beyond this can meet a blade.
	var saw_far := pow(saws.radius + saws.reach + 60.0, 2.0) if saws.count > 0 else 0.0
	var flying: bool = game.pilot.leap > 0.0
	var weather: float = game.hazards.drag()
	# This loop runs for every machine of the swarm in every frame: whatever holds for all of them is
	# worked out once, and ordinary enemies skip what only special ones need.
	var player: Vector2 = game.player
	var elsewhere: bool = game.mission.distracts(game)
	var touch_far := maxf(touch_range_sq, body_range * body_range)
	var fade := delta / SHINE_TIME
	var driven: bool = not game.champions.drives.is_empty()
	for enemy: Dictionary in game.enemies:
		var kind: int = enemy.kind
		var boss := kind in CameraFeedback.BOSS_KINDS
		var walk := weather
		if enemy.has("push") or enemy.has("knock"):
			walk *= SwarmPhysics.step(enemy, delta)
		if enemy.has("chill"):
			walk *= SpecialWeapons.thaw(enemy, delta)
		if driven and not boss:
			walk *= game.champions.haste(enemy.pos)
		if enemy.has("warn"):
			walk = 0.0
		var prey: Vector2 = game.mission.prey_of(game, enemy) if elsewhere or enemy.has("siege") else player
		var at: Vector2 = enemy.pos
		var diff := prey - at
		# A hit lights up and fades. Steady fire blinks instead of bleaching the target.
		var flash: float = enemy.flash
		if flash > 0.0:
			flash = maxf(0.0, flash - delta)
			enemy.flash = flash
		var shine: float = enemy.get("shine", SHINE_REST)
		if flash > 0.0 or shine > SHINE_REST:
			shine -= fade
			enemy["shine"] = (1.0 if flash > 0.0 else SHINE_REST) if shine <= SHINE_REST else shine
		var goal: Vector2 = prey + enemy.slot if enemy.has("slot") else prey
		var stop_dist: float = enemy.get("stop_dist", 32.0)
		if stop_dist < 60.0:
			stop_dist *= bulk
		var charging: bool = kind == EnemyTraits.RAMMER and enemy.get("phase", "") == "charge"
		if city:
			if boss:
				if enemy.get("intro", 0.0) <= 0.0:
					game.city.trample(game, at, BOSS_REACH)
			elif charging:
				game.city.trample(game, at, CityBlocks.MECH_REACH)
			elif kind != 4 and game.city.near(at) >= 0:
				# The hauler runs away, so it looks for the way round in the other direction.
				var way: Vector2 = goal
				if kind == EnemyTraits.HAULER:
					way = at + enemy.get("heading", at - player).normalized() * 400.0
				game.city.steer(enemy, way, delta)
		if boss:
			if not BossAttacks.step(game, enemy, diff, delta) and diff.length_squared() > stop_dist * stop_dist:
				enemy.pos += diff.normalized() * enemy.speed * delta
		elif kind >= EnemyTraits.RAMMER and EnemyTraits.step(game, enemy, diff, walk, delta):
			pass
		elif enemy.has("slot"):
			var to_goal := goal - at
			if to_goal.length_squared() > 144.0:
				enemy.pos += to_goal.normalized() * enemy.speed * walk * delta
		elif diff.length_squared() > stop_dist * stop_dist:
			enemy.pos += diff.normalized() * enemy.speed * walk * delta
		at = enemy.pos
		var gap_sq := at.distance_squared_to(player)
		if gap_sq < touch_far:
			charging = kind == EnemyTraits.RAMMER and enemy.get("phase", "") == "charge"
			if gap_sq < body_range * body_range and gap_sq > 0.01 and not flying and not boss and not charging:
				var gap := sqrt(gap_sq)
				enemy.pos += (at - player) / gap * (body_range - gap) * minf(12.0 * delta, 1.0)
		if kind == 2:
			enemy.attack = enemy.get("attack", 2.0) - delta
			if enemy.attack <= 0:
				enemy.attack = game.dice.randf_range(5.8, 8.5)
				shoot_enemy(game, enemy.pos, diff)
		if gap_sq < saw_far:
			for blade in saw_blades:
				if enemy.pos.distance_squared_to(blade) < saw_reach_sq:
					DamageReport.hit(game, enemy, delta * saw_dps * saw_crit * EnemyTraits.guard(enemy, player), "saw")
					if is_instance_valid(game.world_3d) and is_instance_valid(game.world_3d.robot):
						game.world_3d.robot.trigger_weapon_fire("shredder" if is_shredder else "saw", 1.0)
						game.play_sfx(&"saw", enemy.pos)
					if enemy.flash <= 0.0:
						enemy.flash = 0.14
						SwarmPhysics.knock(enemy, enemy.pos - player, 210.0 if is_shredder else 130.0)
						game.world_3d.effects_3d.hit(enemy.pos, (enemy.pos - blade).normalized())
		# Bombers, haulers and a charging rammer have their own rules instead of contact damage.
		if (diff.length_squared() if prey == player else gap_sq) < touch_range_sq and kind != EnemyTraits.BOMBER and kind != EnemyTraits.HAULER and not (kind == EnemyTraits.RAMMER and enemy.get("phase", "") == "charge"):
			touching += 1
			if spikes > 0.0:
				DamageReport.hit(game, enemy, spikes * delta, "spikes")
				if enemy.flash <= 0.0:
					enemy.flash = 0.14
					SwarmPhysics.knock(enemy, enemy.pos - player, 120.0)
	if touching > 0:
		game.weapons.damage(game, delta * TOUCH_DPS * crowd(touching))
		game.hit_flash = 0.4
	game.enemies.append_array(game.reinforcements)
	game.reinforcements.clear()


## How many enemies' worth of damage a crowd of this size does.
static func crowd(touching: int) -> float:
	return minf(1.0 + CROWD_SHARE * (touching - 1), CROWD_MAX) if touching > 0 else 0.0


## Adds the bonus against bosses and elites to whatever they lost in this frame, no matter how.
static func break_armor(game) -> void:
	var bonus := ModuleStats.boss_bonus(game.state, game.progress)
	if bonus <= 0.0:
		return
	for enemy in game.enemies:
		if enemy.get("elite", false) or enemy.kind in CameraFeedback.BOSS_KINDS:
			enemy.hp -= maxf(0.0, float(enemy.get("seen_hp", enemy.max_hp)) - enemy.hp) * bonus
			enemy["seen_hp"] = enemy.hp


static func process_deaths(game) -> void:
	EnemyTraits.detonate(game)
	break_armor(game)
	for enemy in game.enemies:
		if enemy.hp <= 0:
			if not game.autoplay:
				var stat_key := "enemy_%d" % enemy.kind
				game.progress.stats[stat_key] = int(game.progress.stats.get(stat_key, 0)) + 1
			game.motes.drop(enemy.pos, enemy.kind == CameraFeedback.KIND_BRUTE, enemy.get("elite", false))
			game.finds.killed(enemy)
			if enemy.has("champion"):
				Champions.fell(game, enemy)
				game.nuke.elite_died(enemy.pos, game.dice)
			elif enemy.get("elite", false):
				game.crates.append(enemy.pos)
				game.nuke.elite_died(enemy.pos, game.dice)
			WeaponLogic.drop_magnet(game, enemy.pos)
			game.kills += 1
			game.combo.kill(game, not enemy.get("nuked", false))
			game.world_3d.wrecks.fell(enemy, game.player)
			game.play_sfx(&"explosion", enemy.pos)
			if enemy.kind in CameraFeedback.BOSS_KINDS:
				game.bosses_down += 1
				game.ride.leave_wreck(enemy)
				game.feedback("boss_death")
				if game.mission.boss_down(game):
					pass
				elif game.boss_rush and game.bosses_down < _order(game).size():
					game.boss_spawned = false
					game.boss_at = game.elapsed + 20.0
					game.next_boss = _order(game)[game.bosses_down]
					game.crates.append(enemy.pos + Vector2(110, 60))
					game.golden.append(enemy.pos + Vector2(-110, 60))
					game.motes.reward(enemy.pos, 50)
					game.play_music("combat")
				elif game.endless:
					game.boss_spawned = false
					game.boss_at = game.elapsed + ENDLESS_GAP
					game.crates.append(enemy.pos + Vector2(110, 60))
					game.golden.append(enemy.pos + Vector2(-110, 60))
					game.motes.reward(enemy.pos, 50)
					game.play_music("combat")
				else:
					game.won = true
			elif enemy.kind == CameraFeedback.KIND_BRUTE:
				game.feedback("brute_death")
				WeaponLogic.drop_kit(game, enemy.pos, 0.05)
	game.enemies = game.enemies.filter(func(e): return e.hp > 0)


static func update_boss_bar_and_end(game) -> void:
	if is_instance_valid(game.boss_bar):
		var bosses: Array = game.enemies.filter(func(e): return e.kind in CameraFeedback.BOSS_KINDS)
		game.boss_bar.visible = not bosses.is_empty()
		game.boss_label.visible = game.boss_bar.visible
		if is_instance_valid(game.boss_panel):
			game.boss_panel.visible = game.boss_bar.visible
		if not bosses.is_empty():
			game.boss_bar.max_value = float(bosses[0].get("max_hp", 1800))
			game.boss_bar.value = maxf(0.0, bosses[0].hp)
			var open := BossAttacks.open(bosses[0])
			game.boss_label.text = "KERN OFFEN" if open else Campaign.boss_name(game, bosses[0].kind)
			var look: Array = GameHUD.BOSS_OPEN if open else GameHUD.BOSS_RED
			if game.boss_bar.fill != look[0]:
				game.boss_bar.fill = look[0]
				game.boss_bar.tail = look[1]
				game.boss_bar.queue_redraw()
	if game.mission.failed and not game.won:
		game.show_end(false)
		return
	if game.hp <= 0 and not game.won and not game.pilot.falling():
		# Not over yet: somebody still sits in there.
		game.pilot.fall(game)
		return
	if game.won:
		game.show_end(true)
