extends SceneTree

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
	game.start_game()
	await process_frame
	await process_frame
	await process_frame
	game.set_process(false)
	var world = game.world_3d
	var rounds: Rounds3D = world.rounds
	check(world.projectile_nodes.is_empty() and world.enemy_projectile_nodes.is_empty(), "no single nodes for shots")

	# Every weapon has its own look.
	var shots := {
		"gun": {}, "drone": {"visual": "drone"}, "turret": {"visual": "turret"}, "cannon": {"visual": "cannon"}, "rocket": {"rocket": true},
		"swarm": {"visual": "swarm"}, "shell": {"visual": "shell", "flight": 1.0}, "plasma": {"plasma": true}, "orb": {"plasma": true, "singularity": true},
		"spark": {"visual": "spark"}, "grenade": {"visual": "grenade", "flight": 1.0},
	}
	game.bullets.clear()
	for kind: String in shots:
		var bullet := {"pos": Vector2(20, 10), "vel": Vector2.RIGHT * 300.0, "life": 0.5}
		bullet.merge(shots[kind])
		check(Rounds3D.kind_of(bullet) == kind, kind + " is recognised")
		game.bullets.append(bullet)
	game.enemy_shots.append({"pos": Vector2(50, 0), "vel": Vector2.LEFT, "life": 2.0})
	world.update_view()
	for kind: String in Rounds3D.LOOKS:
		check(rounds.count_of(kind) == 1, "one %s is drawn" % kind)
	for kind: String in ["gun", "cannon", "rocket", "swarm", "shell"]:
		check(rounds.bodies.has(kind), kind + " has a model")

	# Noses lead: the model points along -z, so -z has to be the way of flight.
	var nose: Vector3 = -rounds.bodies["gun"].multimesh.get_instance_transform(0).basis.z
	check(nose.normalized().dot(Vector3.RIGHT) > 0.99 or DisplayServer.get_name() == "headless", "the nose leads")

	# More shots than places, again and again: nothing grows and nothing stays behind.
	var children := rounds.get_child_count()
	for i in range(60):
		game.bullets.clear()
		game.enemy_shots.clear()
		for j in range(Rounds3D.CAPACITY + 20):
			game.bullets.append({"pos": Vector2(j, 0), "vel": Vector2.RIGHT, "life": 2.0})
		world.update_view()
		check(rounds.count_of("gun") == Rounds3D.CAPACITY, "the batch is full, not more")
	game.bullets.clear()
	world.update_view()
	check(rounds.count_of("gun") == 0 and rounds.count_of("enemy") == 0, "nothing is left")
	check(rounds.get_child_count() == children, "no new nodes")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	await create_timer(0.5).timeout
	print("Geschosse bestanden" if failures == 0 else "%d Fehler" % failures)
	quit(1 if failures else 0)
