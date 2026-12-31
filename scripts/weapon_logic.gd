class_name WeaponLogic
extends RefCounted

const PICKUP_RADIUS := 30.0
const PULL_SPEED_FAR := 340.0
const PULL_SPEED_NEAR := 900.0
## Top of a mortar shell's arc in metres.
const CRATE_RADIUS := 46.0
const MAX_KITS := 2
const KIT_HEAL := 15.0
const LOB_HEIGHT := 3.4
## A magnet only turns up when enough lies around to be worth the way.
const MAGNET_FIRST := 60.0
const MAGNET_EVERY := 48.0
const MAGNET_LITTER := 55
const MAGNET_CHANCE := 0.05
## A shot with nobody left in front of it sinks and hits the ground or a wall.
const LOOK_EVERY := 0.16
const LOOK_WIDTH := 48.0
const LOOK_FAR := 1000.0
const SINK := 1.7
## How hard a weapon throws the mech and the view back.
const RECOIL := {
	"minigun": 0.24, "rocket": 1.0, "swarm": 0.55, "laser": 0.35, "plasma": 0.75,
	"turret": 0.5, "autocannon": 1.0, "railgun": 1.7, "mortar": 1.25, "tesla": 0.2, "disc": 0.6,
	"smg": 0.05, "carbine": 0.1, "sniper": 0.8, "shotgun": 0.7, "launcher": 0.9, "arc_pistol": 0.2,
	"tank_twin": 0.45, "tank_howitzer": 1.8, "tank_plasma": 0.7,
}
## Sound and flash at the barrel that the guns of pilots and tanks share with those of a mech.
const FLASH_OF := {"vulcan": "minigun", "carbine": "minigun", "smg": "minigun", "coax": "minigun", "sniper": "railgun", "shotgun": "turret", "launcher": "rocket", "tank_twin": "autocannon", "tank_howitzer": "autocannon", "tank_plasma": "plasma"}
## How close a shot has to pass. Bosses are too large for a point.
const HIT_RADIUS := 26.0
const BOSS_HIT_RADIUS := 46.0
## Half the width of the space in front of the mech that a shot covers before it leaves the barrel.
const CLOSE_WIDTH := 28.0
## How far in front of the mech its muzzle blast is felt.
const BLAST_REACH := 105.0


static func update_player_fire(game, delta: float) -> void:
	game.progress.boost = ModuleStats.damage_boost(game.state) + game.finds.boost(game)
	PilotWeapons.update(game, delta)
	if game.pilot.phase != PilotRun.SEATED:
		return
	game.weapons.update(game, delta)
	game.special.update(game, delta * game.combo.rate() * (1.0 + game.progress.part_sum("fire")))
	game.fire_clock -= delta * game.combo.rate() * ChassisCatalog.factor(game.progress.body(), "fire") * (1.0 + game.progress.part_sum("fire"))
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
	var nearest := EnemyTraits.pick_target(game)
	var dir: Vector2 = (nearest.pos - game.player).normalized()
	game.shot_index += 1
	if rocket_lv > 0 and game.shot_index % ModuleStats.rocket_every(rocket_lv) == 0:
		launch(game, "rocket", rocket_lv, dir, 0.09, 540.0, {"rocket": true}, nearest)
		game.play_sfx(&"rocket", game.player)
	elif gun_lv > 0:
		game.play_sfx(&"minigun", game.player)
	if gun_lv > 0:
		launch(game, gun, gun_lv, dir, 0.10 if is_vulcan else 0.08, 680.0 if is_vulcan else 560.0, {}, nearest)
	if has_swarm:
		launch(game, "swarm", 1, dir, 0.125, 460.0, {"visual": "swarm"}, nearest)


## Fires one salvo of a mounted weapon. Returns the muzzle position.
static func launch(game, id: String, level: int, dir: Vector2, spread: float, speed: float, extra: Dictionary, target := {}) -> Vector2:
	var world := Vector3(game.player.x / 50.0 + dir.x * 0.40, 0.85, game.player.y / 50.0 + dir.y * 0.40)
	var quiet: bool = extra.get("quiet", false)
	if is_instance_valid(game.world_3d) and is_instance_valid(game.world_3d.robot):
		var actor: Node3D = game.world_3d.actor()
		world = actor.weapon_muzzle_world(id, game.player, dir)
		if id != "swarm" and not quiet:
			actor.trigger_weapon_fire(id, 1.15 if id == "rocket" else (0.75 if game.pilot.phase == PilotRun.SEATED else 1.0))
	var pos := Vector2(world.x * 50.0, world.z * 50.0)
	if not quiet:
		if ComicLook.lite():
			game.world_3d.effects_3d.burst(pos, "muzzle")
		else:
			game.world_3d.effects_3d.muzzle(pos, dir, FLASH_OF.get(id, id), world, Vector3(game.move_vel.x, 0, game.move_vel.y) / 50.0)
		game.recoil(dir, RECOIL.get(UpgradeState.base_of(id), 0.0))
	var damage := int(round(game.definitions[id].values[level - 1] * game.progress.damage_multiplier()))
	var count := 1 if extra.get("one", false) else ModuleStats.salvo(id, level)
	var way := aim(pos, target.pos if not target.is_empty() else Vector2.INF, dir)
	for i in range(count):
		var bullet := {
			# A salvo leaves through barrels side by side.
			"pos": pos + way.orthogonal() * (i - (count - 1) * 0.5) * 7.0,
			"y": world.y,
			"vel": way.rotated((i - (count - 1) * 0.5) * spread) * speed,
			"from": game.player,
			"aimed": dir,
			"life": 2.0,
			"damage": damage,
			"by": id,
			"crit": ModuleStats.roll_crit(game.state, game.dice),
			"pierce": ModuleStats.pierce(id, level),
			"rocket_radius": ModuleStats.blast_radius(id, level) * ModuleStats.reach(game.state),
		}
		bullet.merge(extra, true)
		if not target.is_empty():
			guide(bullet, target)
		game.bullets.append(bullet)
	return pos


## The barrels sit beside and in front of the mech, so a shot parallel to its view misses.
## Returns the way from the barrel to the target, or `dir` if the target is behind the barrel.
static func aim(muzzle: Vector2, target: Vector2, dir: Vector2) -> Vector2:
	if not target.is_finite():
		return dir
	var way := (target - muzzle).normalized()
	return way if way.dot(dir) > 0.3 else dir


## The blast at the barrel shoves whoever stands right in front of the mech, even without a hit.
static func muzzle_blast(game, dir: Vector2, strength: float) -> void:
	if strength <= 0.0:
		return
	var reach_sq := BLAST_REACH * BLAST_REACH
	for enemy in game.enemies:
		var offset: Vector2 = enemy.pos - game.player
		var dist_sq := offset.length_squared()
		if dist_sq < reach_sq:
			var distance := sqrt(dist_sq)
			if offset.dot(dir) > distance * 0.45:
				SwarmPhysics.knock(enemy, offset, (45.0 + 170.0 * strength) * (1.0 - 0.6 * distance / BLAST_REACH))


## Height of the middle of an enemy in metres. Shots sink or rise from the barrel to it.
static func target_height(enemy: Dictionary) -> float:
	return 1.9 if enemy.kind in CameraFeedback.BOSS_KINDS else (0.85 if enemy.kind == 4 else 0.6)


## Lets a new shot leave the barrel exactly where it points: sinks from the muzzle to the target.
static func guide(bullet: Dictionary, target: Dictionary) -> void:
	var flight: float = maxf(bullet.pos.distance_to(target.pos) / maxf(bullet.vel.length(), 1.0), 0.05)
	bullet["to_y"] = target_height(target)
	bullet["fall"] = (bullet.to_y - bullet.y) / flight


static func hit_radius(enemy: Dictionary) -> float:
	return BOSS_HIT_RADIUS if enemy.kind in CameraFeedback.BOSS_KINDS or enemy.has("champion") else HIT_RADIUS


## The first step of a shot also covers the space between the mech and the end of the barrel.
static func _point_blank(game, bullet: Dictionary) -> void:
	var from: Vector2 = bullet.from
	var dir: Vector2 = bullet.aimed
	bullet.erase("from")
	var reach := maxf((bullet.pos - from).dot(dir), 0.0) + HIT_RADIUS
	var victim := {}
	var nearest := INF
	for enemy in game.enemies:
		if enemy.hp <= 0.0:
			continue
		var offset: Vector2 = enemy.pos - from
		var along := offset.dot(dir)
		var extra := hit_radius(enemy) - HIT_RADIUS
		if along > -10.0 and along < reach + extra and absf(offset.cross(dir)) < CLOSE_WIDTH + extra and along < nearest:
			nearest = along
			victim = enemy
	if victim.is_empty():
		return
	bullet.pos = victim.pos - dir * 12.0
	_strike(game, bullet, victim)


static func _strike(game, bullet: Dictionary, enemy: Dictionary) -> void:
	hit_enemy(game, bullet, enemy)
	if int(bullet.get("pierce", 0)) > 0:
		bullet["pierce"] -= 1
		var passed: Array = bullet.get("passed", [])
		passed.append(enemy)
		bullet["passed"] = passed
	else:
		bullet.life = 0


## Throws a shell that flies over everything and blows up at `to`.
static func lob(game, from: Vector2, height: float, to: Vector2, flight: float, extra: Dictionary) -> void:
	var shell := {"pos": from, "y": height, "start_y": height, "vel": (to - from) / flight, "life": flight, "flight": flight, "visual": "shell"}
	shell.merge(extra)
	game.bullets.append(shell)


static func land(game, shell: Dictionary) -> void:
	game.world_3d.impacts.crater(shell.pos, shell.radius)
	game.city.blast(game, shell.pos, shell.radius, 60.0 if shell.get("hostile", false) else float(shell.damage), not shell.get("hostile", false))
	if shell.get("hostile", false):
		if shell.pos.distance_to(game.player) < shell.radius:
			game.weapons.damage(game, shell.damage)
			game.hit_flash = 0.5
			game.feedback("player_shot")
		game.play_sfx(&"explosion", shell.pos)
		game.world_3d.effects_3d.shell_impact(shell.pos, shell.radius, "inferno" if shell.get("burns", false) else "ground")
		if shell.get("burns", false):
			BossAttacks.ignite(game, shell.pos)
		return
	var damage: float = shell.damage * (ModuleStats.CRIT_DAMAGE if shell.crit else 1.0)
	var shown := 0
	var r_sq: float = shell.radius * shell.radius
	for victim in game.swarm_physics.query(game.enemies, shell.pos, shell.radius):
		if victim.pos.distance_squared_to(shell.pos) >= r_sq:
			continue
		DamageReport.hit(game, victim, damage, shell.get("by", "city"))
		victim.flash = 0.15
		if shown < 4:
			shown += 1
			game.world_3d.effects_3d.damage(victim.pos, int(damage), true)
		if victim.kind in CameraFeedback.BOSS_KINDS:
			game.feedback("boss_hit")
	game.feedback("heavy_hit")
	SwarmPhysics.knock_area(game.enemies, shell.pos, shell.radius, 440.0)
	game.play_sfx(&"explosion", shell.pos)
	if shell.get("by", "") == "mines":
		game.combos.mine(game, shell.pos)
	elif shell.get("by", "") == "mortar":
		game.combos.explosion(game, shell.pos)
	game.world_3d.effects_3d.shell_impact(shell.pos, shell.radius, "shrapnel" if shell.get("by", "") == "mines" else "ground")


static func update_bullets(game, delta: float) -> void:
	if not game.bullets.is_empty():
		game.swarm_physics.index(game.enemies)
	for bullet in game.bullets:
		if bullet.has("from"):
			_point_blank(game, bullet)
			if bullet.life <= 0:
				continue
		bullet.pos += bullet.vel * delta
		bullet.life -= delta
		if bullet.has("fall"):
			bullet.y = move_toward(bullet.y, bullet.to_y, absf(bullet.fall) * delta)
		if bullet.has("flight"):
			var t := clampf(1.0 - bullet.life / bullet.flight, 0.0, 1.0)
			bullet.y = lerpf(bullet.start_y, 0.1, t) + LOB_HEIGHT * 4.0 * t * (1.0 - t)
			if bullet.life <= 0.0:
				land(game, bullet)
			continue
		var b_pos: Vector2 = bullet.pos
		for enemy in game.swarm_physics.query(game.enemies, b_pos, BOSS_HIT_RADIUS):
			var r := hit_radius(enemy)
			if b_pos.distance_squared_to(enemy.pos) >= r * r:
				continue
			var passed: Array = bullet.get("passed", [])
			if passed.any(func(e): return is_same(e, enemy)):
				continue
			_strike(game, bullet, enemy)
			break
		if bullet.life > 0:
			_meet_surroundings(game, bullet, delta)
	game.bullets = game.bullets.filter(func(b): return b.life > 0)


## Shots with a target ahead punch through walls and leave a hole. Shots that missed end in the next wall
## or in the ground, and what carries a charge goes off there.
static func _meet_surroundings(game, bullet: Dictionary, delta: float) -> void:
	bullet["look"] = float(bullet.get("look", 0.0)) - delta
	if bullet.look <= 0.0:
		bullet["look"] = LOOK_EVERY
		bullet["stray"] = not _target_ahead(game, bullet)
	var y: float = bullet.get("y", 0.5)
	if bullet.stray:
		y -= SINK * delta
		bullet["y"] = y
		if y < 0.08:
			bullet.life = 0
			if not detonate(game, bullet):
				game.world_3d.impacts.ground(bullet.pos, bullet.vel.normalized())
			return
	var id: int = game.city.struck(bullet.pos, y)
	if id < 0 or id == int(bullet.get("wall", -1)):
		return
	bullet["wall"] = id
	var spot := CityBlocks.entry(game.city.houses[id], bullet.pos - bullet.vel * delta * 1.5, bullet.pos)
	game.world_3d.impacts.wall(id, spot[0], spot[1], y)
	game.city.hurt(game, id, spot[0], float(bullet.get("damage", 0.0)))
	if bullet.stray:
		bullet.life = 0
		detonate(game, bullet)


static func _target_ahead(game, bullet: Dictionary) -> bool:
	var dir: Vector2 = bullet.vel.normalized()
	for enemy in game.enemies:
		var offset: Vector2 = enemy.pos - bullet.pos
		var along := offset.dot(dir)
		if along > -20.0 and along < LOOK_FAR and absf(offset.cross(dir)) < LOOK_WIDTH:
			return true
	return false


## Rockets, shells and plasma that hit no enemy. Returns false for plain rounds.
static func detonate(game, bullet: Dictionary) -> bool:
	var radius: float = maxf(bullet.get("rocket_radius", 0.0), bullet.get("splash_radius", 0.0))
	if radius <= 0.0:
		return false
	var damage: float = bullet.get("damage", 0.0)
	var r_sq := radius * radius
	for victim in game.swarm_physics.query(game.enemies, bullet.pos, radius):
		if victim.pos.distance_squared_to(bullet.pos) < r_sq:
			DamageReport.hit(game, victim, damage * ModuleStats.SPLASH_SHARE, bullet.get("by", "city"))
			victim.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, bullet.pos, radius, 240.0)
	game.play_sfx(&"explosion", bullet.pos)
	if bullet.has("splash_radius"):
		game.world_3d.effects_3d.plasma_impact(bullet.pos, radius)
	else:
		game.world_3d.effects_3d.burst(bullet.pos, "explosion")
	if bullet.get("by", "") in ["rocket", "swarm"]:
		game.combos.explosion(game, bullet.pos)
	game.world_3d.impacts.crater(bullet.pos, radius)
	game.city.blast(game, bullet.pos, radius, damage)
	return true


static func hit_enemy(game, bullet: Dictionary, enemy: Dictionary) -> void:
	var crit: bool = bullet.get("crit", false)
	var damage: float = bullet.damage * (ModuleStats.CRIT_DAMAGE if crit else 1.0)
	var blast_damage := damage * ModuleStats.SPLASH_SHARE
	var source: String = bullet.get("by", "city")
	var is_plasma: bool = bullet.get("plasma", false) or bullet.get("singularity", false)
	var is_rocket: bool = bullet.get("rocket", false)
	var is_swarm: bool = bullet.get("visual", "") == "swarm"
	var is_cannon: bool = bullet.get("visual", "") == "cannon"
	if is_plasma:
		var splash_r: float = bullet.get("splash_radius", 100.0)
		var splash_sq := splash_r * splash_r
		var is_singularity: bool = bullet.get("singularity", false)
		for victim in game.swarm_physics.query(game.enemies, enemy.pos, splash_r):
			if victim.pos.distance_squared_to(enemy.pos) < splash_sq:
				DamageReport.hit(game, victim, damage, source)
				if is_singularity and victim.kind not in CameraFeedback.BOSS_KINDS:
					victim.pos = victim.pos.move_toward(enemy.pos, 95.0)
		if not is_singularity:
			SwarmPhysics.knock_area(game.enemies, bullet.pos, splash_r, 340.0)
		if ComicLook.lite():
			game.world_3d.effects_3d.burst(bullet.pos, "explosion")
		else:
			game.world_3d.effects_3d.plasma_impact(bullet.pos, splash_r)
	else:
		damage *= EnemyTraits.guard(enemy, bullet.pos - bullet.vel.normalized() * 60.0)
		DamageReport.hit(game, enemy, damage, source)
		SwarmPhysics.knock(enemy, bullet.vel, 430.0 if is_rocket or is_swarm or is_cannon else 230.0)
		var blast: float = bullet.get("rocket_radius", 0.0)
		if blast > 0.0:
			var blast_sq := blast * blast
			for victim in game.swarm_physics.query(game.enemies, enemy.pos, blast):
				if not is_same(victim, enemy) and victim.pos.distance_squared_to(enemy.pos) < blast_sq:
					DamageReport.hit(game, victim, blast_damage, source)
			SwarmPhysics.knock_area(game.enemies, enemy.pos, blast, 360.0, enemy)
	var reach: float = maxf(bullet.get("rocket_radius", 0.0), bullet.get("splash_radius", 0.0))
	if reach > 0.0:
		game.world_3d.impacts.crater(bullet.pos, reach)
		game.city.blast(game, bullet.pos, reach, bullet.damage)
	enemy.flash = 0.15
	game.play_sfx(&"enemy_hit", enemy.pos)
	if is_rocket or is_plasma or is_swarm or is_cannon:
		game.play_sfx(&"explosion", bullet.pos)
		game.feedback("heavy_hit")
	if is_rocket or is_swarm:
		game.combos.explosion(game, bullet.pos)
	if is_cannon and not ComicLook.lite():
		game.world_3d.effects_3d.explode(bullet.pos, 0)
	elif is_rocket or is_swarm or is_cannon:
		game.world_3d.effects_3d.burst(bullet.pos, "explosion")
	if enemy.kind in CameraFeedback.BOSS_KINDS:
		game.feedback("boss_hit")
	var strong := crit or is_rocket or is_plasma or is_cannon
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
			continue
		# Walls give cover until they are shot to pieces.
		var id: int = game.city.struck(shot.pos, 0.5)
		if id >= 0:
			var spot := CityBlocks.entry(game.city.houses[id], shot.pos - shot.vel * delta * 1.5, shot.pos)
			game.world_3d.impacts.wall(id, spot[0], spot[1], 0.55)
			game.city.hurt(game, id, spot[0], 14.0, false)
			shot.life = 0
	game.enemy_shots = game.enemy_shots.filter(func(b): return b.life > 0)


## Scrap collected in quick succession climbs one semitone per piece, up to an octave.
static func next_pickup_pitch(game) -> float:
	game.pickup_combo = mini(game.pickup_combo + 1, 12) if game.elapsed < game.pickup_combo_until else 0
	game.pickup_combo_until = game.elapsed + 0.7
	return pow(2.0, game.pickup_combo / 12.0)


## Leaves a repair kit behind with the given chance, if the mech has use for it.
static func drop_kit(game, at: Vector2, chance: float) -> void:
	if Mutations.has(game, "rust"):
		return
	if game.kits.size() < MAX_KITS and game.hp < game.max_hp() and game.dice.randf() < chance:
		game.kits.append(at)


static func drop_magnet(game, at: Vector2) -> void:
	if game.elapsed < game.next_magnet or not game.magnets.is_empty() or game.motes.size() < MAGNET_LITTER or game.dice.randf() > MAGNET_CHANCE:
		return
	game.magnets.append(at)
	game.next_magnet = game.elapsed + MAGNET_EVERY


static func update_pickups(game, delta: float) -> void:
	for i in range(game.magnets.size() - 1, -1, -1):
		if game.player.distance_to(game.magnets[i]) < CRATE_RADIUS:
			game.motes.call_in()
			RunBanner.say(game, "MAGNET", "Alle Erfahrung kommt zu dir", ScrapUI.CYAN, false, 1.5)
			game.world_3d.effects_3d.shock_ring(game.magnets[i], 210.0, true)
			game.play_sfx(&"upgrade", game.magnets[i])
			game.magnets.remove_at(i)
	for i in range(game.kits.size() - 1, -1, -1):
		if game.player.distance_to(game.kits[i]) < CRATE_RADIUS and game.hp < game.max_hp():
			game.hp = minf(game.max_hp(), game.hp + KIT_HEAL)
			game.world_3d.effects_3d.burst(game.kits[i], "pickup")
			game.play_sfx(&"level_up", game.kits[i], 1.25)
			game.kits.remove_at(i)
	for i in range(game.golden.size() - 1, -1, -1):
		if game.player.distance_to(game.golden[i]) < CRATE_RADIUS:
			var spot: Vector2 = game.golden[i]
			game.golden.remove_at(i)
			game.world_3d.effects_3d.burst(spot, "pickup")
			game.world_3d.effects_3d.shock_ring(spot, 150.0)
			game.world_3d.pickups.open_at(spot, true)
			game.play_sfx(&"evolution", spot)
			game.open_golden()
			return
	for i in range(game.crates.size() - 1, -1, -1):
		if game.player.distance_to(game.crates[i]) < CRATE_RADIUS:
			var crate_pos: Vector2 = game.crates[i]
			game.world_3d.effects_3d.burst(crate_pos, "pickup")
			game.play_sfx(&"level_up", crate_pos)
			game.crates.remove_at(i)
			game.world_3d.pickups.open_at(crate_pos)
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
			if gain(game, 1):
				return
	var lying: int = game.motes.size()
	var whole: int = game.motes.update(game.player, ModuleStats.pickup_range(game.state, game.progress.magnet_bonus()), delta)
	if game.motes.size() < lying:
		game.play_sfx(&"pickup", game.player, next_pickup_pitch(game))
	gain(game, whole)


## Adds scrap and experience. Returns whether the mech reached the next level.
static func gain(game, amount: int) -> bool:
	# The laboratory adds a share; what is left of a whole point waits for the next piece.
	game.xp_rest += amount * game.progress.xp_bonus()
	var more := int(game.xp_rest)
	game.xp_rest -= more
	game.xp += amount + more
	game.total_scrap += amount
	game.finds.collected(game, amount)
	if game.xp < game.level * 5:
		return false
	game.xp -= game.level * 5
	game.level += 1
	game.play_sfx(&"level_up")
	game.choose_upgrade()
	return true
