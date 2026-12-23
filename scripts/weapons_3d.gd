extends RefCounted

var clocks := {}
var shield_cooldown := 0.0
## While above zero the shield is up and swallows everything.
var shield_time := 0.0

func damage(game: Node, amount: float) -> void:
	if game.dash.active():
		return
	var level: int = game.state.level("shield")
	if shield_time > 0.0:
		return
	if level > 0 and shield_cooldown <= 0:
		shield_cooldown = ModuleStats.shield_recharge(level)
		shield_time = ModuleStats.shield_time(level)
		game.spark(game.player, game.CYAN, 14)
		return
	game.hp -= amount * (1.0 - ModuleStats.armor(game.state.level("armor"), ChassisCatalog.armor_bonus(game.progress.selected_chassis)))
	AudioManager.play(&"player_hit", game.player)

func show_beam(game: Node, direction: Vector2, length: float, color: Color, hit := false, world_origin := Vector3.INF) -> void:
	if not OS.has_feature("mobile"):
		var start: Vector2 = (Vector2(world_origin.x * 50.0, world_origin.z * 50.0) if world_origin != Vector3.INF else game.player + direction * 60)
		game.world_3d.effects_3d.beam(start, direction, maxf(length - 30.0, 10.0), hit, world_origin)
		return
	var beam := MeshInstance3D.new()
	if OS.has_feature("mobile"): beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	if not OS.has_feature("mobile"):
		var start: Vector2 = (Vector2(world_origin.x * 50.0, world_origin.z * 50.0) if world_origin != Vector3.INF else game.player + direction * 60)
		game.world_3d.effects_3d.flame(start, direction, world_origin)
		return
	var particles := CPUParticles3D.new()
	if OS.has_feature("mobile"): particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ff7b16")
	material.emission_enabled = true
	material.emission = Color("ff5700")
	mesh.material = material
	particles.mesh = mesh
	particles.amount = 10 if OS.has_feature("mobile") else 20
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

func update(game: Node, delta: float) -> void:
	shield_cooldown = maxf(0.0, shield_cooldown - delta)
	shield_time = maxf(0.0, shield_time - delta)
	var reach_scale := ModuleStats.reach(game.state)
	var weapon_pairs := [
		["laser", "prism_laser"],
		["flamethrower", "inferno"],
		["plasma", "singularity"],
		["turret", "bastion"],
		["drone", "hive_drone"],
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
		var nearest: Dictionary = game.enemies[0]
		for enemy in game.enemies:
			if game.player.distance_squared_to(enemy.pos) < game.player.distance_squared_to(nearest.pos):
				nearest = enemy
		var distance: float = game.player.distance_to(nearest.pos)
		if distance > 500.0 * reach_scale + (150.0 if is_evo else 0.0):
			continue
		var direction: Vector2 = (nearest.pos - game.player).normalized()
		var active_id: String = evo_id if is_evo else id
		clocks[clock_key] = ModuleStats.interval(active_id, game.state)
		var damage: float = game.definitions[active_id].values[level - 1] * game.progress.damage_multiplier()
		var weapon_range: float = ModuleStats.weapon_range(active_id, level) * reach_scale
		# Beams and flames roll once per shot, projectiles once each.
		var struck := damage * (ModuleStats.CRIT_DAMAGE if id in ["laser", "flamethrower"] and ModuleStats.roll_crit(game.state) else 1.0)
		var muzzle_world := Vector3(game.player.x / 50.0 + direction.x * 0.40, 0.85, game.player.y / 50.0 + direction.y * 0.40)
		if is_instance_valid(game.world_3d) and is_instance_valid(game.world_3d.robot):
			muzzle_world = game.world_3d.robot.weapon_muzzle_world(active_id, game.player, direction)
			var fire_str := 1.25 if id == "turret" else (1.05 if id == "laser" else (0.85 if id == "flamethrower" else 1.0))
			game.world_3d.robot.trigger_weapon_fire(active_id, fire_str)
		var muzzle_2d := Vector2(muzzle_world.x * 50.0, muzzle_world.z * 50.0)
		if not OS.has_feature("mobile"):
			game.world_3d.effects_3d.muzzle(muzzle_2d, direction, id, muzzle_world)
		if id == "laser":
			AudioManager.play(&"laser", game.player)
			var beam_range := weapon_range
			var beam_width: float = 54.0 if is_evo else (23.0 + (level - 1) * 4.5)
			var reach := 0.0
			for enemy in game.enemies:
				var offset: Vector2 = enemy.pos - game.player
				if offset.dot(direction) > 0 and offset.dot(direction) < beam_range and absf(offset.cross(direction)) < beam_width:
					reach = maxf(reach, offset.dot(direction))
			var beam_color := Color("c65cff") if (is_evo or OS.has_feature("mobile")) else Color("ff7a1a")
			show_beam(game, direction, reach if reach > 0.0 and not OS.has_feature("mobile") else beam_range, beam_color, reach > 0.0, muzzle_world)
			for enemy in game.enemies:
				var offset: Vector2 = enemy.pos - game.player
				if offset.dot(direction) > 0 and offset.dot(direction) < beam_range and absf(offset.cross(direction)) < beam_width:
					enemy.hp -= struck
					SwarmPhysics.knock(enemy, direction, 170.0)
					game.world_3d.effects_3d.hit(enemy.pos, direction)
					AudioManager.play(&"enemy_hit", enemy.pos)
					enemy.flash = 0.15
		elif id == "flamethrower":
			AudioManager.flame_active()
			show_flames(game, direction, muzzle_world)
			var flame_dot: float = 0.50 if is_evo else (0.86 - (level - 1) * 0.04)
			for enemy in game.enemies:
				var offset: Vector2 = enemy.pos - game.player
				if offset.length() < weapon_range and offset.normalized().dot(direction) > flame_dot:
					enemy.hp -= struck * 0.18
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
					"vel": direction.rotated((i - (orbs - 1) * 0.5) * 0.28) * 420,
					"life": 2.0,
					"damage": damage,
					"crit": ModuleStats.roll_crit(game.state),
					"plasma": true,
					"singularity": is_evo,
					"splash_radius": splash_r,
				})
		elif id == "turret":
			AudioManager.play(&"turret", game.player)
			var barrels := ModuleStats.salvo(active_id, level)
			for i in range(barrels):
				game.bullets.append({"pos": muzzle_2d, "y": muzzle_world.y, "vel": direction.rotated((i - (barrels - 1) * 0.5) * 0.1) * 580, "life": 2.0, "damage": damage, "crit": ModuleStats.roll_crit(game.state), "pierce": ModuleStats.pierce(active_id, level), "visual": "turret"})
		else:
			AudioManager.play(&"drone", game.player)
			var targets: Array = game.enemies.duplicate()
			targets.sort_custom(func(a, b): return game.player.distance_squared_to(a.pos) < game.player.distance_squared_to(b.pos))
			# Fewer enemies than shots: the drones focus their fire.
			for i in range(ModuleStats.salvo(active_id, level)):
				var tdir: Vector2 = (targets[i % targets.size()].pos - game.player).normalized()
				game.bullets.append({"pos": muzzle_2d, "y": muzzle_world.y, "vel": tdir.rotated((i / targets.size()) * 0.04) * 580, "life": 2.0, "damage": damage, "crit": ModuleStats.roll_crit(game.state), "visual": "drone"})
