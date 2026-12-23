class_name WeaponLogic
extends RefCounted

const PICKUP_RADIUS := 30.0
const PULL_SPEED_FAR := 340.0
const PULL_SPEED_NEAR := 900.0


static func update_player_fire(game, delta: float) -> void:
	game.weapons.update(game, delta)
	game.fire_clock -= delta
	if game.fire_clock > 0 or game.enemies.is_empty():
		return
	var state: UpgradeState = game.state
	var is_vulcan: bool = state.level("vulcan") > 0
	var gun := "vulcan" if is_vulcan else "minigun"
	var gun_lv: int = state.level(gun)
	var rocket_lv: int = state.level("rocket")
	var has_swarm: bool = state.level("swarm") > 0
	if gun_lv == 0 and rocket_lv == 0 and not has_swarm:
		return
	game.fire_clock = ModuleStats.interval(gun, state)
	var nearest: Dictionary = game.enemies[0]
	for enemy in game.enemies:
		if game.player.distance_squared_to(enemy.pos) < game.player.distance_squared_to(nearest.pos):
			nearest = enemy
	var dir: Vector2 = (nearest.pos - game.player).normalized()
	game.shot_index += 1
	if rocket_lv > 0 and game.shot_index % ModuleStats.rocket_every(rocket_lv) == 0:
		launch(game, "rocket", rocket_lv, dir, 0.09, 540.0, {"rocket": true})
		game.play_sfx(&"rocket", game.player)
	elif gun_lv > 0:
		game.play_sfx(&"minigun", game.player)
	if gun_lv > 0:
		var muzzle := launch(game, gun, gun_lv, dir, 0.10 if is_vulcan else 0.08, 680.0 if is_vulcan else 560.0, {})
		game.spark(muzzle, game.CYAN, 4)
	if has_swarm:
		launch(game, "swarm", 1, dir, 0.125, 460.0, {"visual": "swarm"})


## Fires one salvo of a mounted weapon. Returns the muzzle position.
static func launch(game, id: String, level: int, dir: Vector2, spread: float, speed: float, extra: Dictionary) -> Vector2:
	var world := Vector3(game.player.x / 50.0 + dir.x * 0.40, 0.85, game.player.y / 50.0 + dir.y * 0.40)
	if is_instance_valid(game.world_3d) and is_instance_valid(game.world_3d.robot):
		if id != "swarm":
			game.world_3d.robot.trigger_weapon_fire(id, 1.15 if id == "rocket" else 0.75)
		world = game.world_3d.robot.weapon_muzzle_world(id, game.player, dir)
	var pos := Vector2(world.x * 50.0, world.z * 50.0)
	if OS.has_feature("mobile"):
		game.world_3d.effects_3d.burst(pos, "muzzle")
	else:
		game.world_3d.effects_3d.muzzle(pos, dir, "minigun" if id == "vulcan" else id, world)
	var damage := int(round(game.definitions[id].values[level - 1] * game.progress.damage_multiplier()))
	var count := ModuleStats.salvo(id, level)
	for i in range(count):
		var bullet := {
			"pos": pos,
			"y": world.y,
			"vel": dir.rotated((i - (count - 1) * 0.5) * spread) * speed,
			"life": 2.0,
			"damage": damage,
			"crit": ModuleStats.roll_crit(game.state),
			"pierce": ModuleStats.pierce(id, level),
			"rocket_radius": ModuleStats.blast_radius(id, level) * ModuleStats.reach(game.state),
		}
		bullet.merge(extra)
		game.bullets.append(bullet)
	return pos


static func update_bullets(game, delta: float) -> void:
	for bullet in game.bullets:
		bullet.pos += bullet.vel * delta
		bullet.life -= delta
		for enemy in game.enemies:
			if bullet.pos.distance_to(enemy.pos) >= 22:
				continue
			var passed: Array = bullet.get("passed", [])
			if passed.any(func(e): return is_same(e, enemy)):
				continue
			hit_enemy(game, bullet, enemy)
			if int(bullet.get("pierce", 0)) > 0:
				bullet["pierce"] -= 1
				passed.append(enemy)
				bullet["passed"] = passed
			else:
				bullet.life = 0
			break
	game.bullets = game.bullets.filter(func(b): return b.life > 0)


static func hit_enemy(game, bullet: Dictionary, enemy: Dictionary) -> void:
	var crit: bool = bullet.get("crit", false)
	var damage: float = bullet.damage * (ModuleStats.CRIT_DAMAGE if crit else 1.0)
	var is_plasma: bool = bullet.get("plasma", false) or bullet.get("singularity", false)
	var is_rocket: bool = bullet.get("rocket", false)
	var is_swarm: bool = bullet.get("visual", "") == "swarm"
	if is_plasma:
		var splash_r: float = bullet.get("splash_radius", 100.0)
		var is_singularity: bool = bullet.get("singularity", false)
		for victim in game.enemies:
			if victim.pos.distance_to(enemy.pos) < splash_r:
				victim.hp -= damage
				if is_singularity and victim.kind not in CameraFeedback.BOSS_KINDS:
					victim.pos = victim.pos.move_toward(enemy.pos, 95.0)
		if not is_singularity:
			SwarmPhysics.knock_area(game.enemies, bullet.pos, splash_r, 260.0)
		if OS.has_feature("mobile"):
			game.world_3d.effects_3d.burst(bullet.pos, "explosion")
		else:
			game.world_3d.effects_3d.plasma_impact(bullet.pos, splash_r)
	else:
		enemy.hp -= damage
		SwarmPhysics.knock(enemy, bullet.vel, 300.0 if is_rocket or is_swarm else 150.0)
		var blast: float = bullet.get("rocket_radius", 0.0)
		if blast > 0.0:
			for victim in game.enemies:
				if not is_same(victim, enemy) and victim.pos.distance_to(enemy.pos) < blast:
					victim.hp -= damage * ModuleStats.SPLASH_SHARE
			SwarmPhysics.knock_area(game.enemies, enemy.pos, blast, 280.0, enemy)
	enemy.flash = 0.15
	game.play_sfx(&"enemy_hit", enemy.pos)
	if is_rocket or is_plasma or is_swarm:
		game.play_sfx(&"explosion", bullet.pos)
	if is_rocket or is_swarm:
		game.world_3d.effects_3d.burst(bullet.pos, "explosion")
	game.hit_flash = 0.15
	if enemy.kind in CameraFeedback.BOSS_KINDS:
		game.feedback("boss_hit")
	game.spark(bullet.pos, game.CYAN, 5)
	var strong := crit or is_rocket or is_plasma
	game.damage_texts.append({"pos": enemy.pos, "value": int(damage), "life": 0.7})
	game.world_3d.effects_3d.damage(enemy.pos, int(damage), strong)
	game.world_3d.effects_3d.hit(bullet.pos, bullet.vel.normalized(), strong)


static func update_enemy_shots(game, delta: float) -> void:
	for shot in game.enemy_shots:
		shot.pos += shot.vel * delta
		shot.life -= delta
		if shot.pos.distance_to(game.player) < 25:
			game.weapons.damage(game, 8)
			game.feedback("player_shot")
			shot.life = 0
	game.enemy_shots = game.enemy_shots.filter(func(b): return b.life > 0)


## Scrap collected in quick succession climbs one semitone per piece, up to an octave.
static func next_pickup_pitch(game) -> float:
	game.pickup_combo = mini(game.pickup_combo + 1, 12) if game.elapsed < game.pickup_combo_until else 0
	game.pickup_combo_until = game.elapsed + 0.7
	return pow(2.0, game.pickup_combo / 12.0)


static func update_pickups(game, delta: float) -> void:
	for i in range(game.crates.size() - 1, -1, -1):
		if game.player.distance_to(game.crates[i]) < 46.0:
			var crate_pos: Vector2 = game.crates[i]
			game.world_3d.effects_3d.burst(crate_pos, "pickup")
			game.play_sfx(&"level_up", crate_pos)
			game.crates.remove_at(i)
			game.open_crate()
			return
	for i in range(game.crystals.size() - 1, -1, -1):
		var distance: float = game.player.distance_to(game.crystals[i])
		var pull_range: float = ModuleStats.pickup_range(game.state, game.progress.magnet_bonus())
		if distance < pull_range:
			# Scrap speeds up on its way in and is always faster than the mech.
			var pull := lerpf(PULL_SPEED_NEAR, PULL_SPEED_FAR, distance / pull_range)
			game.crystals[i] = game.crystals[i].move_toward(game.player, pull * delta)
		if game.player.distance_to(game.crystals[i]) < PICKUP_RADIUS:
			game.world_3d.effects_3d.burst(game.crystals[i], "pickup")
			game.play_sfx(&"pickup", game.crystals[i], next_pickup_pitch(game))
			game.crystals.remove_at(i)
			game.xp += 1
			game.total_scrap += 1
			if game.xp >= game.level * 5:
				game.xp = 0
				game.level += 1
				game.play_sfx(&"level_up")
				game.choose_upgrade()
				break
