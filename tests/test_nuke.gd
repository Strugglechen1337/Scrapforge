extends SceneTree
# The nuclear strike and the experience points enemies leave behind.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func run() -> void:
	# Points: hop out, lie still, fly in, and are worth one piece of scrap per enemy.
	var motes := XpMotes.new()
	motes.drop(Vector2(300, 0), false)
	check(motes.size() == XpMotes.SHARDS, "kleiner Gegner lässt wenige Punkte fallen")
	for i in 60:
		check(motes.update(Vector2.ZERO, 80.0, 0.016) == 0, "ferne Punkte bleiben liegen")
	check(motes.size() == XpMotes.SHARDS and motes.pos[0].distance_to(Vector2(300, 0)) > 15.0, "Punkte springen heraus und bleiben liegen")
	var gained := 0
	for i in 120:
		gained += motes.update(Vector2(300, 0), 120.0, 0.016)
	check(gained == 1 and motes.size() == 0 and motes.bank == 0, "alle Punkte eines Gegners sind ein Schrott wert")
	motes.drop(Vector2.ZERO, true)
	check(motes.size() == XpMotes.ORBS and motes.kind[0] == XpMotes.ORB, "schwerer Gegner lässt Energiekugeln fallen")
	motes.clear()
	motes.drop(Vector2.ZERO, true, true)
	check(motes.size() == 1 and motes.kind[0] == XpMotes.CORE and motes.worth[0] == XpMotes.WHOLE, "Elite-Gegner lässt einen Kristallkern fallen")
	motes.clear()
	motes.reward(Vector2.ZERO, 13)
	var paid := 0
	for value in motes.worth:
		paid += value
	check(paid == 13 * XpMotes.WHOLE and motes.kind[0] == XpMotes.RING, "Belohnungen kommen als Ringkerne")
	motes.clear()
	for i in 300:
		motes.drop(Vector2(500, 0), false)
	check(motes.size() <= XpMotes.CAPACITY, "die Zahl der Punkte ist begrenzt")
	var total := 0
	for value in motes.worth:
		total += value
	check(total == 300 * XpMotes.WHOLE, "dabei geht keine Erfahrung verloren")

	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()
	seed(11)
	game.start_game()
	game.level = 90
	for i in 40:
		game.enemies.append(game.make_enemy(i % 3, Vector2.from_angle(i * 2.4) * (250.0 + i * 30.0)))
	var boss: Dictionary = game.make_enemy(3, Vector2(0, -400))
	game.enemies.append(boss)
	game.enemy_shots.append({"pos": Vector2(100, 0), "vel": Vector2.ZERO, "life": 3.0})
	game.nuke.pickups.assign([Vector2(20, 0)])
	var hp: float = game.hp
	game.nuke.update(game, 0.016)
	check(game.nuke.active() and game.nuke.pickups.is_empty(), "Einsammeln startet die Rakete")
	var way: Vector2 = game.nuke.target - game.player
	check(way.dot(Nuke.AWAY) > 5.0 and way.length() < 260.0, "sie zielt hinter oder neben den Mech, aber ins Bild")
	check(game.enemies.size() == 41, "vor dem Einschlag stirbt niemand")
	for i in 100:
		game.nuke.update(game, 0.016)
	check(game.enemies.any(func(e: Dictionary) -> bool: return e.hp > 0 and e.kind != 3) == false or game.nuke.wave < 1500.0, "die Druckwelle läuft")
	check(game.enemy_shots.is_empty(), "feindliche Schüsse verschwinden")
	for i in 150:
		game.nuke.update(game, 0.016)
	RunSimulation.process_deaths(game)
	check(game.enemies.size() == 1 and game.enemies[0].kind == 3, "nur der Boss steht noch")
	check(is_equal_approx(boss.hp, boss.max_hp * (1.0 - Nuke.BOSS_SHARE)), "der Boss verliert ein Viertel, genau einmal")
	check(is_equal_approx(game.hp, hp), "der eigene Mech bleibt heil")
	check(game.motes.size() > 100, "alle lassen ihre Punkte fallen")
	for i in 250:
		game.nuke.update(game, 0.016)
	check(not game.nuke.active(), "danach ist die nächste Rakete möglich")

	# Elites carry warheads, sooner or later, and only one lies around at a time.
	var needed := 0
	while game.nuke.pickups.is_empty() and needed < 20:
		game.nuke.elite_died(Vector2.ZERO)
		needed += 1
	check(needed <= 9, "spätestens der neunte Elite-Gegner hat einen Sprengkopf")
	for i in 20:
		game.nuke.elite_died(Vector2.ZERO)
	check(game.nuke.pickups.size() == 1, "höchstens ein Sprengkopf liegt herum")
	game.start_game()
	check(game.nuke.pickups.is_empty() and game.motes.size() == 0, "ein neuer Lauf beginnt leer")
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	if not failed:
		print("Atomraketen-Tests bestanden")
	quit(1 if failed else 0)
