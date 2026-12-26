extends SceneTree
## Shots hit at every distance, a crowd does not add up without end, and the mech moves smoothly.

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: " + what)


func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)

	# Every barrel hits a single enemy, close or far, wherever it stands.
	for id: String in ["minigun", "rocket", "autocannon", "turret"]:
		var missed := 0
		for distance: float in [45.0, 70.0, 120.0, 260.0]:
			for i in 4:
				fresh(game)
				game.state.levels = {id: 1}
				var enemy: Dictionary = game.make_enemy(1, Vector2.from_angle(i * TAU / 4.0 + 0.4) * distance)
				enemy.speed = 0.0
				enemy.hp = 9000.0
				game.enemies.append(enemy)
				for n in 14:
					game.world_3d.robot._process(0.03)
				for n in 200:
					WeaponLogic.update_player_fire(game, 0.016)
					WeaponLogic.update_bullets(game, 0.016)
				if enemy.hp >= 9000.0:
					missed += 1
		check(missed == 0, "%s trifft auf jede Entfernung (%d Fehlschüsse)" % [id, missed])

	# A crowd hurts more than one enemy, but not without end.
	check(is_equal_approx(RunSimulation.crowd(1), 1.0), "ein Gegner zählt einfach")
	check(RunSimulation.crowd(3) > 1.5 and RunSimulation.crowd(3) < 2.0, "drei Gegner zählen nicht dreifach")
	check(RunSimulation.crowd(12) == RunSimulation.CROWD_MAX, "eine Menge hat eine Obergrenze")
	fresh(game)
	for i in 12:
		game.enemies.append(game.make_enemy(0, Vector2.from_angle(i * TAU / 12.0) * 42.0))
	for i in 50:
		RunSimulation.update_enemies(game, 0.02)
	check(game.hp > game.max_hp() - 24.0 and game.hp < game.max_hp() - 8.0, "eine Sekunde im Gedränge ist zu überleben (%.1f)" % game.hp)
	check(game.enemies.all(func(e): return e.pos.length() > 34.0), "niemand steht im Mech")

	# The muzzle blast pushes whoever stands in front, and nobody behind.
	fresh(game)
	var front: Dictionary = game.make_enemy(0, Vector2(50, 0))
	var behind: Dictionary = game.make_enemy(0, Vector2(-50, 0))
	game.enemies.append(front)
	game.enemies.append(behind)
	WeaponLogic.muzzle_blast(game, Vector2.RIGHT, 1.0)
	check(front.get("knock", Vector2.ZERO).x > 40.0 and not behind.has("knock"), "der Mündungsdruck stößt nur nach vorn")

	# Heavy guns throw the mech back, and it catches itself.
	fresh(game)
	var robot: Robot3D = game.world_3d.robot
	robot.kick(Robot3D.KICK["autocannon"])
	var furthest := 0.0
	for i in 90:
		robot._process(0.016)
		furthest = maxf(furthest, robot.body_recoil)
	check(furthest > 0.3 and absf(robot.body_recoil) < 0.02, "Rückstoß und Zurückfedern (%.2f)" % furthest)

	# Between two enemies that take turns being closest the aim stays calm.
	fresh(game)
	var left: Dictionary = game.make_enemy(0, Vector2(-100, 0))
	var right: Dictionary = game.make_enemy(0, Vector2(100, 0))
	game.enemies.append(left)
	game.enemies.append(right)
	var first := EnemyTraits.pick_target(game)
	var switches := 0
	for i in 20:
		left.pos.x = -100.0 - (4.0 if i % 2 else -4.0)
		right.pos.x = 100.0 + (-4.0 if i % 2 else 4.0)
		if not is_same(EnemyTraits.pick_target(game), first):
			switches += 1
	check(switches == 0, "das Ziel springt nicht hin und her")
	first.hp = 0.0
	check(not is_same(EnemyTraits.pick_target(game), first), "ein zerstörtes Ziel wird losgelassen")

	# The turn of the waist has no jumps, wherever the target goes.
	fresh(game)
	var prey: Dictionary = game.make_enemy(0, Vector2(150, 0))
	game.enemies.append(prey)
	var last := 0.0
	var jump := 0.0
	for i in 240:
		game.move_dir = Vector2.from_angle(floorf(i / 40.0) * 2.2)
		prey.pos = Vector2.from_angle(i * 0.05 + floorf(i / 60.0) * 2.8) * 150.0
		robot._process(0.016)
		var yaw := robot.rotation.y + robot.aim_yaw
		jump = maxf(jump, absf(wrapf(yaw - last, -PI, PI)) if i else 0.0)
		last = yaw
	check(jump < 0.5, "keine Sprünge beim Drehen (%.2f)" % jump)

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.4).timeout
	print("Nahkampf und Bewegung bestanden" if failures == 0 else "%d Fehler" % failures)
	quit(1 if failures else 0)


func fresh(game) -> void:
	game.start_game()
	game.player = Vector2.ZERO
	game.spawn_clock = 999.0
	game.fire_clock = 0.0
	game.weapons.clocks = {}
	game.city = CityBlocks.new()
	game.world_3d.robot.state = game.state
	game.world_3d.robot.position = Vector3.ZERO
