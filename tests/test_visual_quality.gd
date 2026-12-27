extends SceneTree
# Guards the rendering and UI foundation: nothing invisible may fight, the authored boss
# materials stay, and the HUD gauges follow their values.

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		push_error("FAILED: " + what)
		quit(1)

func run() -> void:
	check(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") > 0, "anti-aliasing is on")
	check(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d.mobile") == 0, "mobile keeps its old path")
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_game()

	# Waves stop below the draw capacity, elites and boss still fit.
	check(RunSimulation.MAX_WAVE_ENEMIES + 20 < EnemySwarm3D.CAPACITY, "head room for elites and boss")
	while game.enemies.size() < RunSimulation.MAX_WAVE_ENEMIES:
		game.enemies.append(RunSimulation.make_enemy(0, Vector2(4000, 0)))
	game.elapsed = 300.0
	game.next_elite_at = 0.0
	for i in range(200):
		game.spawn_clock = 0.0
		RunSimulation.spawn_waves(game, 0.1)
	check(game.enemies.size() == RunSimulation.MAX_WAVE_ENEMIES, "waves pause at the cap")
	RunSimulation.spawn_boss(game)
	game.world_3d.swarm.update_swarm(game.enemies, game.player, 0.016)
	check(game.world_3d.swarm.boss_rig.visible, "the boss is drawn at full swarm size")
	check(game.world_3d.swarm.contact_shadows.multimesh.visible_instance_count == game.enemies.size(), "every enemy has a contact shadow")

	for node in game.world_3d.swarm.boss_rig.find_children("*", "MeshInstance3D", true, false):
		var paint := node.material_override as ShaderMaterial
		var skin: Variant = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		check(paint != null and skin != null and skin.size() > 0, "boss is unwrapped for its textures")
		for layer: String in ["colour", "relief", "mask", "zones"]:
			check(paint != null and paint.get_shader_parameter(layer) is Texture2D, "boss carries its texture " + layer)
	for part: MeshInstance3D in game.world_3d.swarm.rigs[3].parts.values():
		var twin: Node = game.world_3d.swarm.twins.get(part)
		check(twin != null and twin.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "boss casts a shadow although it is painted after the ink")

	# Muzzle light must not burn out the mech (render layer 2).
	for lamp in game.world_3d.effects_3d.light_pool:
		check(lamp.light_cull_mask & 2 == 0, "muzzle light skips the mech")

	game.enemies.clear()
	game.hp = 40.0
	game.update_hud()
	check(is_equal_approx(game.hp_bar.value, 40.0), "hull gauge follows the hull")
	for i in range(60):
		game.hp_bar._process(0.05)
	check(absf(game.hp_bar.shown - game.hp_bar.ratio) < 0.01, "the gauge settles")
	print("Visual quality tests passed")
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	quit()
