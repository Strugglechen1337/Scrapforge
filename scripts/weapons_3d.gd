extends RefCounted

var clocks := {}
var shield_cooldown := 0.0
## While above zero the shield is up and swallows everything.
var shield_time := 0.0

func damage(game: Node, amount: float) -> void:
	if game.dash.active():
		if game.dash.reward_dodge():
			game.combo.add_heat(game, PlayerDash.DODGE_HEAT)
			game.finds.dodged()
			if is_instance_valid(game.world_3d):
				game.world_3d.effects_3d.shock_ring(game.player, 90.0, true)
			game.play_sfx(&"dash", game.player, 1.45)
			if not game.autoplay:
				RunBanner.say(game, "AUSGEWICHEN!", "Schub halb zurück  ·  +Hitze", ScrapUI.CYAN, false, 1.1)
		return
	if game.ride.riding() or game.pilot.untouchable():
		return
	amount *= (1.0 + (RunSimulation.threat(game) - 1.0) * 0.35) * Difficulty.bite(game)
	var level: int = game.state.level("shield")
	if shield_time > 0.0:
		return
	if game.works.blocks(game):
		shield_time = 0.6
		return
	if level > 0 and shield_cooldown <= 0:
		shield_cooldown = ModuleStats.shield_recharge(level)
		shield_time = ModuleStats.shield_time(level)
		return
	game.hp -= amount * (1.0 - ModuleStats.total_armor(game.state, ChassisCatalog.armor_bonus(game.progress.body()) + game.progress.part_sum("armor"))) * (1.0 - game.progress.level("plates") * 0.02)
	game.works.was_hit(game)
	AudioManager.play(&"player_hit", game.player)

func show_beam(game: Node, direction: Vector2, length: float, color: Color, hit := false, world_origin := Vector3.INF, tint := "orange") -> void:
	if not ComicLook.lite():
		var start: Vector2 = (Vector2(world_origin.x * 50.0, world_origin.z * 50.0) if world_origin != Vector3.INF else game.player + direction * 60)
		game.world_3d.effects_3d.beam(start, direction, maxf(length - 30.0, 10.0), hit, world_origin, tint)
		return
	var beam := MeshInstance3D.new()
	if ComicLook.lite(): beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.035
	mesh.height = length / 50.0
	beam.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0
	beam.material_override = material
	game.world_3d.add_child(beam)
	beam.position = Vector3((game.player.x + direction.x * length / 2) / 50.0, 0.8, (game.player.y + direction.y * length / 2) / 50.0)
	beam.rotation = Vector3(PI / 2, -atan2(direction.y, direction.x) + PI / 2, 0)
	game.get_tree().create_timer(0.12).timeout.connect(beam.queue_free)

func show_flames(game: Node, direction: Vector2, world_origin := Vector3.INF) -> void:
	if not ComicLook.lite():
		var start: Vector2 = (Vector2(world_origin.x * 50.0, world_origin.z * 50.0) if world_origin != Vector3.INF else game.player + direction * 60)
		game.world_3d.effects_3d.flame(start, direction, world_origin)
		return
	var particles := CPUParticles3D.new()
	if ComicLook.lite(): particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ff7b16")
	material.emission_enabled = true
	material.emission = Color("ff5700")
	mesh.material = material
	particles.mesh = mesh
	particles.amount = 10 if ComicLook.lite() else 20
	particles.lifetime = 0.35
	particles.one_shot = true
	particles.direction = Vector3(direction.x, 0, direction.y)
	particles.spread = 22.0
	particles.initial_velocity_min = 4.0
	particles.initial_velocity_max = 10.0
	particles.gravity = Vector3.ZERO
	game.world_3d.add_child(particles)
	particles.position = Vector3(game.player.x / 50.0, 0.7, game.player.y / 50.0)
	particles.emitting = true
	game.get_tree().create_timer(0.8).timeout.connect(particles.queue_free)

## Also for the flames of a boss: scripts that load before the autoloads cannot name them.
func flame_sound() -> void:
	AudioManager.flame_active()

static func in_line(game: Node, direction: Vector2, reach: float, width: float) -> Array:
	return game.enemies.filter(func(enemy):
		var offset: Vector2 = enemy.pos - game.player
		var along := offset.dot(direction)
		return along > 0.0 and along < reach and absf(offset.cross(direction)) < width)

## Of the directions the arm can reach, the one with the most enemies in a row.
static func best_line(game: Node, direction: Vector2, reach: float, width: float) -> Vector2:
	var best := direction
	if game.manual_aim:
		return best
	var most := in_line(game, direction, reach, width).size()
	for i in range(7):
		var way: Vector2 = (game.enemies[game.dice.randi_range(0, game.enemies.size() - 1)].pos - game.player).normalized()
		if way.dot(direction) < 0.4:
			continue
		var count := in_line(game, way, reach, width).size()
		if count > most:
			most = count
			best = way
	return best

## Where a shell of this radius catches the most enemies. Bosses count for many.
static func densest_spot(game: Node, reach: float, radius: float) -> Vector2:
	var best: Vector2 = EnemyTraits.pick_target(game).pos
	var most := -1
	for i in range(10):
		var enemy: Dictionary = game.enemies[game.dice.randi_range(0, game.enemies.size() - 1)]
		if enemy.pos.distance_to(game.player) > reach or not Aiming.allows(game, enemy.pos):
			continue
		var count := 0
		for other in game.enemies:
			if other.pos.distance_squared_to(enemy.pos) < radius * radius:
				count += 12 if other.kind in CameraFeedback.BOSS_KINDS else 1
		if count > most:
			most = count
			# Lead a little, so walking enemies meet the shell.
			best = enemy.pos.move_toward(game.player, enemy.speed * 0.6)
	return best

func update(game: Node, delta: float) -> void:
	shield_cooldown = maxf(0.0, shield_cooldown - delta)
	shield_time = maxf(0.0, shield_time - delta)
	delta *= game.combo.rate()
	var reach_scale := ModuleStats.reach(game.state)
	var weapon_pairs := [
		["laser", "prism_laser"],
		["flamethrower", "inferno"],
		["plasma", "singularity"],
		["turret", "bastion"],
		["drone", "hive_drone"],
		["autocannon", "titan_cannon"],
		["railgun", "gauss"],
		["mortar", "barrage"],
	]
	for pair in weapon_pairs:
		var id: String = pair[0]
		var evo_id: String = pair[1]
		var is_evo: bool = game.state.level(evo_id) > 0
		var level: int = 5 if is_evo else game.state.level(id)
		if level == 0:
			continue
		var clock_key: String = evo_id if is_evo else id
		clocks[clock_key] = float(clocks.get(clock_key, 0.0)) - delta
		if clocks[clock_key] > 0 or game.enemies.is_empty():
			continue
		var nearest := EnemyTraits.pick_target(game)
		var distance: float = game.player.distance_to(nearest.pos)
		if distance > 500.0 * reach_scale + (150.0 if is_evo else 0.0):
			continue
		var direction: Vector2 = (nearest.pos - game.player).normalized()
		var active_id: String = evo_id if is_evo else id
		if id == "railgun":
			direction = best_line(game, direction, ModuleStats.weapon_range(active_id, level) * reach_scale, ModuleStats.beam_width(active_id, level))
		clocks[clock_key] = ModuleStats.interval(active_id, game.state)
		var damage: float = game.definitions[active_id].values[level - 1] * game.progress.damage_multiplier()
		var weapon_range: float = ModuleStats.weapon_range(active_id, level) * reach_scale
		# Beams and flames roll once per shot, projectiles once each.
		var struck := damage * (ModuleStats.CRIT_DAMAGE if id in ["laser", "flamethrower", "railgun"] and ModuleStats.roll_crit(game.state, game.dice) else 1.0)
		var muzzle_world := Vector3(game.player.x / 50.0 + direction.x * 0.40, 0.85, game.player.y / 50.0 + direction.y * 0.40)
		if is_instance_valid(game.world_3d) and is_instance_valid(game.world_3d.robot):
			muzzle_world = game.world_3d.robot.weapon_muzzle_world(active_id, game.player, direction)
			var fire_str := 1.25 if id == "turret" else (1.05 if id == "laser" else (0.85 if id == "flamethrower" else 1.0))
			game.world_3d.robot.trigger_weapon_fire(active_id, fire_str)
		game.recoil(direction, WeaponLogic.RECOIL.get(id, 0.0))
		var muzzle_2d := Vector2(muzzle_world.x * 50.0, muzzle_world.z * 50.0)
		var way := WeaponLogic.aim(muzzle_2d, nearest.pos, direction)
		if not ComicLook.lite():
			game.world_3d.effects_3d.muzzle(muzzle_2d, way, id, muzzle_world, Vector3(game.move_vel.x, 0, game.move_vel.y) / 50.0)
		var first_shot: int = game.bullets.size()
		if id == "laser":
			AudioManager.play(&"laser", game.player)
			var beam_range := weapon_range
			var beam_width := ModuleStats.beam_width(active_id, level)
			var reach := 0.0
			for enemy in game.enemies:
				var offset: Vector2 = enemy.pos - game.player
				if offset.dot(direction) > 0 and offset.dot(direction) < beam_range and absf(offset.cross(direction)) < beam_width:
					reach = maxf(reach, offset.dot(direction))
			var beam_color := Color("c65cff") if (is_evo or ComicLook.lite()) else Color("ff7a1a")
			game.city.beam(game, game.player, direction, beam_range, struck, 0.9)
			show_beam(game, way, reach if reach > 0.0 and not ComicLook.lite() else beam_range, beam_color, reach > 0.0, muzzle_world)
			for enemy in game.enemies:
				var offset: Vector2 = enemy.pos - game.player
				if offset.dot(direction) > 0 and offset.dot(direction) < beam_range and absf(offset.cross(direction)) < beam_width:
					DamageReport.hit(game, enemy, struck * EnemyTraits.guard(enemy, game.player), id)
					SwarmPhysics.knock(enemy, direction, 170.0)
					game.world_3d.effects_3d.hit(enemy.pos, direction)
					AudioManager.play(&"enemy_hit", enemy.pos)
					enemy.flash = 0.15
		elif id == "railgun":
			AudioManager.play(&"railgun", game.player)
			game.city.beam(game, game.player, direction, weapon_range, struck, 0.9)
			show_beam(game, direction, weapon_range, Color("33f5ff"), false, muzzle_world, "cyan")
			var shown := 0
			# Nothing stops the slug: no line of bodies and no shield.
			for enemy in in_line(game, direction, weapon_range, ModuleStats.beam_width(active_id, level)):
				DamageReport.hit(game, enemy, struck, id)
				SwarmPhysics.knock(enemy, direction, 460.0)
				enemy.flash = 0.15
				game.world_3d.effects_3d.hit(enemy.pos, direction, true)
				if shown < 5:
					shown += 1
					game.world_3d.effects_3d.damage(enemy.pos, int(struck), true)
				if enemy.kind in CameraFeedback.BOSS_KINDS:
					game.feedback("boss_hit")
		elif id == "mortar":
			AudioManager.play(&"mortar", game.player)
			var radius := ModuleStats.blast_radius(active_id, level) * reach_scale
			var aim := densest_spot(game, 480.0 * reach_scale, radius)
			var shells := ModuleStats.salvo(active_id, level)
			for i in range(shells):
				var spot: Vector2 = aim if i == 0 else aim + Vector2.from_angle(game.dice.randf() * TAU) * radius * game.dice.randf_range(0.6, 1.25)
				WeaponLogic.lob(game, muzzle_2d, muzzle_world.y, spot, 0.85 + i * 0.11, {"damage": damage, "crit": ModuleStats.roll_crit(game.state, game.dice), "radius": radius, "by": id})
		elif id == "autocannon":
			AudioManager.play(&"autocannon", game.player)
			var rounds := ModuleStats.salvo(active_id, level)
			for i in range(rounds):
				game.bullets.append({"pos": muzzle_2d, "y": muzzle_world.y, "vel": way.rotated((i - (rounds - 1) * 0.5) * 0.09) * 620, "from": game.player, "aimed": direction, "life": 1.6, "damage": damage, "by": id, "crit": ModuleStats.roll_crit(game.state, game.dice), "rocket_radius": ModuleStats.blast_radius(active_id, level) * reach_scale, "visual": "cannon"})
		elif id == "flamethrower":
			AudioManager.flame_active()
			show_flames(game, way, muzzle_world)
			var flame_dot: float = 0.50 if is_evo else (0.86 - (level - 1) * 0.04)
			for enemy in game.enemies:
				var offset: Vector2 = enemy.pos - game.player
				if offset.length() < weapon_range and offset.normalized().dot(direction) > flame_dot:
					DamageReport.hit(game, enemy, struck * 0.18 * EnemyTraits.guard(enemy, game.player), id)
					SwarmPhysics.knock(enemy, direction, 40.0)
					AudioManager.play(&"enemy_hit", enemy.pos)
					enemy.flash = 0.15
		elif id == "plasma":
			AudioManager.play(&"plasma", game.player)
			var splash_r: float = ModuleStats.blast_radius(active_id, level) * reach_scale
			var orbs := ModuleStats.salvo(active_id, level)
			for i in range(orbs):
				game.bullets.append({
					"pos": muzzle_2d,
					"y": muzzle_world.y,
					"vel": way.rotated((i - (orbs - 1) * 0.5) * 0.28) * 420,
					"from": game.player,
					"aimed": direction,
					"life": 2.0,
					"damage": damage,
					"by": id,
					"crit": ModuleStats.roll_crit(game.state, game.dice),
					"plasma": true,
					"singularity": is_evo,
					"splash_radius": splash_r,
				})
		elif id == "turret":
			AudioManager.play(&"turret", game.player)
			var barrels := ModuleStats.salvo(active_id, level)
			for i in range(barrels):
				game.bullets.append({"pos": muzzle_2d, "y": muzzle_world.y, "vel": way.rotated((i - (barrels - 1) * 0.5) * 0.1) * 580, "from": game.player, "aimed": direction, "life": 2.0, "damage": damage, "by": id, "crit": ModuleStats.roll_crit(game.state, game.dice), "pierce": ModuleStats.pierce(active_id, level), "visual": "turret"})
		else:
			AudioManager.play(&"drone", game.player)
			var targets: Array = game.enemies.duplicate()
			targets.sort_custom(func(a, b): return game.player.distance_squared_to(a.pos) < game.player.distance_squared_to(b.pos))
			# Fewer enemies than shots: the drones focus their fire.
			for i in range(ModuleStats.salvo(active_id, level)):
				var prey: Vector2 = targets[i % targets.size()].pos
				var tdir: Vector2 = (prey - game.player).normalized()
				game.bullets.append({"pos": muzzle_2d, "y": muzzle_world.y, "vel": WeaponLogic.aim(muzzle_2d, prey, tdir).rotated((i / targets.size()) * 0.04) * 580, "from": game.player, "aimed": tdir, "life": 2.0, "damage": damage, "by": id, "crit": ModuleStats.roll_crit(game.state, game.dice), "visual": "drone"})
		if id in ["autocannon", "plasma", "turret"]:
			for i in range(first_shot, game.bullets.size()):
				WeaponLogic.guide(game.bullets[i], nearest)
