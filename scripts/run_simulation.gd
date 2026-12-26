class_name RunSimulation
extends RefCounted

## A run ends after this many seconds. Only a boss kill counts as victory.
const TIME_LIMIT := 600.0
## Waves pause here. The renderer draws EnemySwarm3D.CAPACITY enemies; the gap keeps room
## for elites and the boss, so nothing invisible can ever deal damage.
const MAX_WAVE_ENEMIES := 560
const BOSS_SWARM := 0.5
## A boss flattens houses within this distance.
const BOSS_REACH := 60.0


static func make_enemy(kind: int, position: Vector2, elite := false) -> Dictionary:
	var initial_attack := randf_range(2.5, 6.5) if kind == 2 else (1.0 if kind in [3, 5] else 2.0)
	var stop_d := 72.0 if kind == 5 else (68.0 if kind == 3 else (220.0 if kind == 2 else (24.0 if kind == 4 else (92.0 if kind == EnemyTraits.BEARER else 30.0))))
	var max_hp: int = [24, 70, 34, 1800, 52, 2600, 84, 26, 120, 200][kind]
	var speed: float = [120.0, 50.0, 75.0, 45.0, 155.0, 52.0, 88.0, 138.0, 58.0, 135.0][kind]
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


static func spawn_boss(game) -> void:
	if game.boss_spawned:
		return
	game.boss_spawned = true
	game.play_sfx(&"boss")
	game.play_music("boss")
	var b_kind: int = 5 if (game.progress.selected_arena == "rainyard" or game.has_any_evolution()) else 3
	var boss := make_enemy(b_kind, game.player + Vector2(215, 25))
	boss["intro"] = 1.35
	game.enemies.append(boss)


static func shoot_enemy(game, origin: Vector2, direction: Vector2, speed := 240.0) -> void:
	if game.enemy_shots.size() >= 32:
		return
	game.enemy_shots.append({"pos": origin, "vel": direction.normalized() * speed, "life": 4.0})


## Enemies per second. Rises in one smooth curve up to the boss, without a sudden wall.
## During the boss fight the swarm thins out, so the boss stays the main threat.
static func spawn_rate(elapsed: float, boss_fight := false) -> float:
	var rate := lerpf(0.9, 8.8, pow(clampf(elapsed / 300.0, 0.0, 1.0), 2.0))
	return rate * BOSS_SWARM if boss_fight else rate


static func spawn_waves(game, delta: float) -> void:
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
	if game.elapsed >= game.next_elite_at:
		game.next_elite_at += 28.0
		var elite_angle := randf() * TAU
		var elite_kind := 1 if randi() % 2 == 0 else 2
		game.enemies.append(make_enemy(elite_kind, game.player + Vector2.from_angle(elite_angle) * 520.0, true))
	var wave_count := 2 if (game.elapsed < 2.0 or game.elapsed >= 180.0) else 1
	game.spawn_clock = wave_count / spawn_rate(game.elapsed, game.boss_spawned)
	for w in range(wave_count):
		var roll := randi() % 100
		var kind := 0
		if game.progress.selected_arena == "rainyard" and game.elapsed >= 15.0 and roll >= 75:
			kind = 4
		elif game.elapsed >= 60.0:
			kind = 0 if roll < 72 else (1 if roll < 92 else 2)
		elif game.elapsed >= 25.0:
			kind = 0 if roll < 80 else 1
		var special := EnemyTraits.roll(game.elapsed)
		if special >= 0:
			kind = special
		var angle := randf() * TAU
		var spawn_dist := 280.0 if game.elapsed < 5.0 else 580.0
		game.enemies.append(make_enemy(kind, game.player + Vector2.from_angle(angle) * spawn_dist))


static func update_enemies(game, delta: float) -> void:
	var is_shredder: bool = game.state.level("shredder") > 0
	var saw_id := "shredder" if is_shredder else "saw"
	var saw_count: int = ModuleStats.salvo(saw_id, game.state.level(saw_id))
	var saw_radius: float = 108.0 if is_shredder else 78.0
	var saw_speed: float = 2.6 if is_shredder else 1.8
	var saw_hit_r: float = 30.0 if is_shredder else 23.0
	var saw_dps: float = game.definitions[saw_id].values[maxi(0, game.state.level(saw_id) - 1)] * game.progress.damage_multiplier()
	var saw_crit := 1.0 + ModuleStats.crit_chance(game.state) * (ModuleStats.CRIT_DAMAGE - 1.0)
	var city: bool = game.city.active()
	game.swarm_physics.separate(game.enemies, game.player, delta)
	for enemy in game.enemies:
		var walk: float = SwarmPhysics.step(enemy, delta)
		var diff: Vector2 = game.player - enemy.pos
		enemy.flash = maxf(0.0, enemy.get("flash", 0.0) - delta)
		var goal: Vector2 = game.player + enemy.get("slot", Vector2.ZERO)
		var to_goal: Vector2 = goal - enemy.pos
		var stop_dist: float = enemy.get("stop_dist", 32.0)
		if city:
			if enemy.kind in [3, 5]:
				if enemy.get("intro", 0.0) <= 0.0:
					game.city.trample(game, enemy.pos, BOSS_REACH)
			elif enemy.get("phase", "") == "charge":
				game.city.trample(game, enemy.pos, CityBlocks.MECH_REACH)
			elif enemy.kind != 4:
				# The hauler runs away, so it looks for the way round in the other direction.
				var way: Vector2 = goal
				if enemy.kind == EnemyTraits.HAULER:
					way = enemy.pos + enemy.get("heading", enemy.pos - game.player).normalized() * 400.0
				game.city.steer(enemy, way, delta)
		if EnemyTraits.step(game, enemy, diff, walk, delta):
			pass
		elif enemy.has("slot"):
			if to_goal.length() > 12.0:
				enemy.pos += to_goal.normalized() * enemy.speed * walk * delta
		elif diff.length() > stop_dist:
			enemy.pos += diff.normalized() * enemy.speed * walk * delta
		if enemy.kind in [2, 3, 5]:
			enemy.attack = enemy.get("attack", 2.0) - delta
			if enemy.attack <= 0:
				enemy.attack = randf_range(5.8, 8.5) if enemy.kind == 2 else (2.6 if enemy.kind == 5 else 3.2)
				if enemy.kind == 2:
					shoot_enemy(game, enemy.pos, diff)
				elif enemy.kind == 5:
					for k in range(8):
						shoot_enemy(game, enemy.pos, Vector2.from_angle(TAU * float(k) / 8.0), 260.0)
				else:
					for spread in [-0.5, -0.25, 0.0, 0.25, 0.5]:
						shoot_enemy(game, enemy.pos, diff.rotated(spread), 280.0)
			if enemy.kind in [3, 5]:
				update_boss(game, enemy, delta)
		for i in range(saw_count):
			var blade: Vector2 = game.player + Vector2.from_angle(game.elapsed * saw_speed + TAU * i / saw_count) * saw_radius
			if enemy.pos.distance_to(blade) < saw_hit_r:
				enemy.hp -= delta * saw_dps * saw_crit * EnemyTraits.guard(enemy, game.player)
				if is_instance_valid(game.world_3d) and is_instance_valid(game.world_3d.robot):
					game.world_3d.robot.trigger_weapon_fire("shredder" if is_shredder else "saw", 1.0)
				if enemy.flash <= 0.0:
					enemy.flash = 0.14
					SwarmPhysics.knock(enemy, enemy.pos - game.player, 210.0 if is_shredder else 130.0)
					game.world_3d.effects_3d.hit(enemy.pos, (enemy.pos - blade).normalized())
		# Bombers, haulers and a charging rammer have their own rules instead of contact damage.
		if diff.length() < 36 and enemy.kind not in [EnemyTraits.BOMBER, EnemyTraits.HAULER] and enemy.get("phase", "") != "charge":
			game.weapons.damage(game, delta * 8.0)
			game.hit_flash = 0.4


static func update_boss(game, enemy: Dictionary, delta: float) -> void:
	if enemy.get("intro", 0.0) > 0.0:
		enemy.intro -= delta
		if enemy.intro <= 0.0:
			enemy.intro = 0.0
			if OS.has_feature("mobile"):
				game.world_3d.effects_3d.burst(enemy.pos, "explosion")
			else:
				game.world_3d.effects_3d.explode(enemy.pos, 2)
			game.play_sfx(&"explosion", enemy.pos)
			game.feedback("boss_slam")
	var hp_ratio: float = float(enemy.hp) / maxf(float(enemy.get("max_hp", 1800)), 1.0)
	var lost: int = int(enemy.get("stage_lost", 0))
	if (lost == 0 and hp_ratio < 0.70) or (lost == 1 and hp_ratio < 0.35):
		enemy["stage_lost"] = lost + 1
		if OS.has_feature("mobile"):
			game.world_3d.effects_3d.burst(enemy.pos, "explosion")
		else:
			game.world_3d.effects_3d.explode(enemy.pos, 1)
		game.play_sfx(&"explosion", enemy.pos)
		game.feedback("boss_slam")
	enemy.jump_clock = enemy.get("jump_clock", 6.0) - delta
	if enemy.jump_clock <= 0 and enemy.get("jump_warning", 0.0) <= 0:
		enemy.jump_target = game.player
		enemy.jump_warning = 1.1
		enemy.jump_clock = 8.0
	if enemy.get("jump_warning", 0.0) > 0:
		enemy.jump_warning -= delta
		if enemy.jump_warning <= 0:
			enemy.pos = enemy.jump_target
			game.world_3d.effects_3d.burst(enemy.pos, "explosion")
			game.play_sfx(&"explosion", enemy.pos)
			game.feedback("boss_slam")
			if enemy.pos.distance_to(game.player) < 100:
				game.weapons.damage(game, 25)


static func process_deaths(game) -> void:
	EnemyTraits.detonate(game)
	for enemy in game.enemies:
		if enemy.hp <= 0:
			game.crystals.append(enemy.pos)
			if enemy.get("elite", false):
				game.crates.append(enemy.pos)
				game.spark(enemy.pos, Color("c65cff"), 24)
			game.kills += 1
			game.spark(enemy.pos, game.PINK, 16)
			game.world_3d.effects_3d.enemy_death(enemy.pos, enemy.kind)
			game.play_sfx(&"explosion", enemy.pos)
			if enemy.kind in CameraFeedback.BOSS_KINDS:
				game.won = true
				game.feedback("boss_death")
			elif enemy.kind == CameraFeedback.KIND_BRUTE:
				game.feedback("brute_death")
	game.enemies = game.enemies.filter(func(e): return e.hp > 0)


static func update_boss_bar_and_end(game) -> void:
	if is_instance_valid(game.boss_bar):
		var bosses: Array = game.enemies.filter(func(e): return e.kind in [3, 5])
		game.boss_bar.visible = not bosses.is_empty()
		game.boss_label.visible = game.boss_bar.visible
		if is_instance_valid(game.boss_panel):
			game.boss_panel.visible = game.boss_bar.visible
		if not bosses.is_empty():
			game.boss_bar.max_value = float(bosses[0].get("max_hp", 1800))
			game.boss_bar.value = maxf(0.0, bosses[0].hp)
			game.boss_label.text = "TITAN-GOLIATH" if bosses[0].kind == 5 else "APOCALYPSE"
	if game.hp <= 0 or game.won or game.elapsed >= TIME_LIMIT:
		game.show_end(game.won)
