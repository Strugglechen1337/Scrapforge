extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var swarm := EnemySwarm3D.new()
	root.add_child(swarm)
	# Every kind has a machine of its own, and none of them is bare geometry.
	for model in EnemySwarm3D.LOOKS:
		var arrays := ComicLook.mesh(model).surface_get_arrays(0)
		assert(arrays[Mesh.ARRAY_COLOR].size() > 0 and arrays[Mesh.ARRAY_TEX_UV].size() > 0, "Unpainted model: " + model)
		# There is only ever one hauler on the field.
		assert(arrays[Mesh.ARRAY_INDEX].size() / 3 < (5200 if model == "hauler" else 3600), "Too heavy for a swarm: " + model)
	for kind in range(10):
		assert(kind in EnemySwarm3D.BOSSES or EnemySwarm3D.LOOKS.has(EnemySwarm3D.model_of(kind, 0.9)), "No model for kind %d" % kind)
	assert(swarm.enemy_scale(0) < swarm.enemy_scale(2) and swarm.enemy_scale(2) < swarm.enemy_scale(1))

	var enemies := [
		{"pos": Vector2(100, 0), "kind": 0, "flash": 0.0},
		{"pos": Vector2(200, 0), "kind": 1, "flash": 0.0},
		{"pos": Vector2(300, 0), "kind": 2, "flash": 0.0},
		{"pos": Vector2(400, 0), "kind": 3, "flash": 0.0}
	]
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	# The start draws one copy of everything, afterwards only what is really there.
	assert(swarm.visible_count("quadcannon") == 1)
	for i in range(3):
		swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	var runners := func() -> int: return swarm.visible_count("crawler") + swarm.visible_count("hopper")
	assert(runners.call() == 1 and swarm.visible_count("scorcher") == 1 and swarm.visible_count("quadcannon") == 1)
	assert(swarm.visible_count("mortar") == 0)
	enemies[0].flash = 1.0
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	# In the game an enemy never turns into another; what was worked out for it has to go.
	enemies[0].kind = 1
	enemies[0].erase("shape")
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	assert(runners.call() == 0 and swarm.visible_count("scorcher") == 2)
	enemies[0].kind = 0
	enemies[0].erase("shape")
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	assert(runners.call() == 1 and swarm.visible_count("scorcher") == 1)
	# Nobody skips a step when an earlier enemy disappears.
	var gait: float = enemies[1].gait
	swarm.update_swarm(enemies.slice(1), Vector2.ZERO, 0.016)
	assert(enemies[1].gait == gait)
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	assert(swarm.boss_rig.visible)
	assert(swarm.boss_leg_pivots.size() == 4)
	# Ranged charge-up telegraph returns 0 normally and > 0.5 when attack <= 0.75.
	assert(swarm.ranged_charge(enemies[2]) == 0.0)
	enemies[2]["attack"] = 0.10
	assert(swarm.ranged_charge(enemies[2]) > 0.5)
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	# Boss intro elevation and damage states (detached armor + smoke/sparks).
	enemies[3]["max_hp"] = 1800
	enemies[3]["hp"] = 1800
	enemies[3]["intro"] = 1.0
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	assert(swarm.boss_rig.position.y > 1.0)
	assert(swarm.boss_armor_l.visible and swarm.boss_armor_r.visible)
	assert(not swarm.boss_smoke_l.emitting and not swarm.boss_smoke_r.emitting)
	enemies[3]["intro"] = 0.0
	enemies[3]["hp"] = 1100
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	assert(not swarm.boss_armor_l.visible and swarm.boss_armor_r.visible)
	assert(swarm.boss_smoke_l.emitting and not swarm.boss_smoke_r.emitting)
	enemies[3]["hp"] = 500
	swarm.update_swarm(enemies, Vector2.ZERO, 0.016)
	assert(not swarm.boss_armor_l.visible and not swarm.boss_armor_r.visible)
	assert(swarm.boss_smoke_l.emitting and swarm.boss_smoke_r.emitting)

	swarm.queue_free()
	print("Gegnergrößen- und Typen-Tests bestanden")
	quit()

