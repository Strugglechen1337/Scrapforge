extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.progress = ProgressState.new()
	game.graphics_quality = "mittel"
	game.save_settings("user://test_graphics_settings.cfg")
	game.graphics_quality = "hoch"
	game.load_settings("user://test_graphics_settings.cfg")
	assert(game.graphics_quality == "mittel")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_graphics_settings.cfg"))
	game.show_settings()
	assert(game.panel.find_children("*", "HSlider", true, false).size() == 3)
	game.start_game()
	assert(game.state.level("minigun") == 1 and game.state.level("laser") == 0)

	# Small runners, mid-size gunners, big walkers; bosses tower over everything.
	var swarm: EnemySwarm3D = game.world_3d.swarm
	assert(swarm.enemy_scale(0) < swarm.enemy_scale(2) and swarm.enemy_scale(2) < swarm.enemy_scale(1))
	assert(EnemySwarm3D.BOSS_SIZE > swarm.enemy_scale(1))

	for kind in range(3):
		var variant: Dictionary = game.make_enemy(kind, Vector2(300, 0))
		assert(variant.kind == kind and variant.hp > 0 and variant.speed > 0)
	var shooter: Dictionary = game.make_enemy(2, Vector2(300,0))
	shooter.attack = 0.0
	game.enemies.append(shooter)
	game._process(0.01)
	assert(not game.enemy_shots.is_empty())
	game.next_boss = BossAttacks.APOCALYPSE
	game.start_game()
	game.spawn_boss()
	var boss_attack: Dictionary = game.enemies[0]
	boss_attack.intro = 0.0
	boss_attack.attack = 0.0
	boss_attack.jump_clock = 0.0
	game._process(0.01)
	assert(game.enemy_shots.size() >= 5)
	assert(boss_attack.jump_warning > 0)
	assert(game.boss_bar.visible)
	assert(game.world_3d.swarm.boss_rig.visible)
	assert(game.world_3d.swarm.boss_leg_pivots.size() == 4)
	var target: Vector2 = boss_attack.jump_target
	game._process(1.2)
	assert(boss_attack.pos.distance_to(target) < 0.01)
	game.start_game()
	game.elapsed = 300.0
	game._process(0.01)
	assert(game.boss_spawned)
	var boss = game.enemies.filter(func(e): return e.kind == 3)[0]
	boss.hp = 0
	game._process(0.01)
	assert(game.mode == "end" and game.won)
	# A part found in the first run could save the second one.
	game.progress.fitted.clear()
	game.start_game()
	game.hp = 0
	game._process(0.01)
	# There is time to bail out; whoever lets it pass is thrown out at the last moment.
	assert(game.mode == "playing" and game.pilot.falling())
	for frame in range(40): game._process(0.1)
	assert(game.mode == "playing" and game.pilot.on_foot())
	game.hp = 0
	game._process(0.01)
	assert(game.mode == "end" and not game.won)
	game.start_game()
	for frame in range(80): game._process(0.1)
	assert(game.enemies.size() < 10)
	var fx: CombatEffects3D = game.world_3d.effects_3d
	for i in range(30): fx.burst(Vector2.ZERO,"explosion")
	assert(fx.burst_pool.size() == 20 and fx.light_count <= 8)
	fx._process(1.0)
	assert(fx.light_count == 0)
	game.enemy_shots.clear()
	for i in range(50): game.shoot_enemy(Vector2.ZERO,Vector2.RIGHT)
	assert(game.enemy_shots.size() == 32)
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(1.0).timeout
	print("Boss-, Gegnergrößen- und Rundenende-Tests bestanden")
	quit()
