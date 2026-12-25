extends SceneTree
# Coil, cryo thrower, mines and discs, the modules beside them, the laboratory, the difficulty and aiming by hand.

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game, levels: Dictionary) -> void:
	seed(3)
	game.start_game()
	game.state.levels = levels.duplicate()
	game.enemies.clear()
	game.bullets.clear()


func target(game, pos: Vector2, kind := 1) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(kind, pos)
	enemy.hp = 10000.0
	enemy.max_hp = 10000
	enemy.speed = 0.0
	game.enemies.append(enemy)
	return enemy


func fire(game, seconds: float) -> void:
	for i in int(seconds * 60.0):
		WeaponLogic.update_player_fire(game, 1.0 / 60.0)
		game.special.step(game, 1.0 / 60.0)
		WeaponLogic.update_bullets(game, 1.0 / 60.0)


func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# Coil: jumps on from enemy to enemy, as many as the card says, never twice to the same one.
	setup(game, {"tesla": 1})
	var chain := []
	for i in 6:
		chain.append(target(game, Vector2(150 + i * 100, 0)))
	fire(game, 0.4)
	check(chain.filter(func(e): return e.hp < 10000.0).size() == ModuleStats.jumps("tesla", 1), "Blitz springt so oft wie angegeben")
	check(chain.all(func(e): return e.hp >= 10000.0 - 14.0 * 1.01), "Blitz trifft jeden nur einmal")
	setup(game, {"storm": 1})
	for i in 30:
		target(game, Vector2.from_angle(i) * (120 + i * 8))
	fire(game, 0.4)
	var hits: int = game.enemies.filter(func(e): return e.hp < 10000.0).size()
	check(hits > 8 and hits <= 18, "Gewitterfront trifft viele Ziele (%d)" % hits)

	# Cryo thrower: slows what stands in the cone, not what is behind the mech, and never a boss.
	setup(game, {"cryo": 5})
	var ahead := target(game, Vector2(130, 0))
	var behind := target(game, Vector2(-140, 0))
	var boss := target(game, Vector2(150, 10), 3)
	fire(game, 0.4)
	check(ahead.get("chill", 0.0) > 0.0 and ahead.hp < 10000.0, "Kälte trifft vorn")
	check(behind.get("chill", 0.0) <= 0.0 and behind.hp == 10000.0, "Kälte trifft nicht hinten")
	check(boss.get("chill", 0.0) <= 0.0 and boss.hp < 10000.0, "Bosse werden verletzt, aber nicht gebremst")
	check(is_equal_approx(SpecialWeapons.thaw(ahead, 0.0), 1.0 - ModuleStats.slow("cryo", 5)), "Karte und Bremse stimmen überein")
	check(is_equal_approx(SpecialWeapons.thaw(ahead, 9.0), 1.0 - ModuleStats.slow("cryo", 5)) and SpecialWeapons.thaw(ahead, 0.1) == 1.0, "Der Gegner taut wieder auf")

	# Mines: wait, then go off under the first enemy and hurt its neighbours.
	setup(game, {"mines": 1})
	target(game, Vector2(400, 0))
	fire(game, 1.2)
	check(game.special.mines.size() == 1, "Eine Mine liegt")
	game.state.levels = {}
	var victim := target(game, Vector2(20, 0))
	var next := target(game, Vector2(70, 0))
	fire(game, 0.1)
	check(game.special.mines.is_empty() and victim.hp < 10000.0 and next.hp < 10000.0, "Die Mine reißt den Nachbarn mit")
	setup(game, {"minefield": 1})
	target(game, Vector2(900, 0))
	fire(game, 60.0)
	check(game.special.mines.size() <= SpecialWeapons.MOST_MINES, "Es liegen nie zu viele Minen")

	# Disc: cuts on the way out and on the way back, then it is gone.
	setup(game, {"disc": 1})
	var row := target(game, Vector2(150, 0))
	fire(game, 0.35)
	check(game.special.discs.size() == 1, "Eine Scheibe fliegt")
	game.state.levels = {}
	fire(game, 3.0)
	check(row.hp < 10000.0 - 16.0 * 1.5, "Die Scheibe trifft auf dem Rückweg noch einmal")
	check(game.special.discs.is_empty(), "Die Scheibe kommt zurück")

	# Modules.
	setup(game, {"minigun": 1, "battery": 5})
	target(game, Vector2(200, 0))
	WeaponLogic.update_player_fire(game, 0.01)
	check(game.bullets[0].damage == roundi(24 * 1.3), "Energiezelle verstärkt andere Waffen")
	setup(game, {"breaker": 5})
	var big := target(game, Vector2(300, 0), 3)
	var small := target(game, Vector2(300, 90))
	big.hp -= 100.0
	small.hp -= 100.0
	RunSimulation.break_armor(game)
	check(is_equal_approx(big.hp, 9850.0) and is_equal_approx(small.hp, 9900.0), "Panzerbrecher wirkt nur gegen Bosse und Elite")
	RunSimulation.break_armor(game)
	check(is_equal_approx(big.hp, 9850.0), "Der Aufschlag zählt nur einmal")
	setup(game, {"spikes": 1})
	var toucher := target(game, Vector2(35, 0))
	RunSimulation.update_enemies(game, 0.1)
	check(toucher.hp < 10000.0, "Stacheln verletzen Angreifer")
	setup(game, {"repair": 5})
	check(is_equal_approx(ModuleStats.repair_rate(game), 5 * ModuleStats.REPAIR_STEP), "Nanowerkstatt repariert")
	game.progress.mutations.assign(["rust"])
	check(ModuleStats.repair_rate(game) == 0.0, "Rost verhindert die Reparatur")
	game.progress.mutations.clear()

	# Laboratory: bought, paid back in full, saved.
	var lab := ProgressState.new()
	# The last steps want a victory on the hardest level.
	lab.scrap = 60000
	lab.stats["wins_2"] = 1
	for id: String in ProgressState.LAB_IDS:
		while lab.can_buy(id):
			lab.buy(id)
		check(lab.level(id) == int(ProgressState.LAB[id].max_level), "%s lässt sich ausbauen" % id)
	check(UpgradeScreen.rerolls(lab) == UpgradeScreen.REROLLS + 3, "Mehr neu würfeln")
	lab.difficulty = 2
	lab.save("user://labor.cfg")
	var again := ProgressState.new()
	again.load_from("user://labor.cfg")
	check(again.level("nanobots") == 5 and again.difficulty == 2, "Labor und Schwierigkeit werden gespeichert")
	lab.reset_upgrades(ProgressState.LAB_IDS)
	check(lab.scrap == 60000 and lab.level("plates") == 0, "Zurücksetzen erstattet alles")

	# Difficulty: every level is harder than the one before, and pays more.
	setup(game, {})
	var last := [0.0, 0.0, 0.0, -1.0]
	for i in Difficulty.LEVELS.size():
		game.progress.difficulty = i
		game.elapsed = 240.0
		var now := [Difficulty.toughness(game, false), Difficulty.toughness(game, true), Difficulty.bite(game), float(Difficulty.LEVELS[i].scrap)]
		for k in 4:
			check(now[k] > last[k], "Stufe %d ist in Punkt %d schwerer" % [i, k])
		last = now
	game.progress.difficulty = 0

	# Aiming by hand: the enemy in the line counts, not the nearest one. Without one the shot goes where the stick points.
	setup(game, {"minigun": 1})
	var close := target(game, Vector2(0, 80))
	var far := target(game, Vector2(300, 10))
	check(is_same(EnemyTraits.pick_target(game), close), "Automatisch zählt der nächste Gegner")
	game.manual_aim = true
	game.aim_dir = Vector2.RIGHT
	check(is_same(EnemyTraits.pick_target(game), far), "Von Hand zählt, worauf der Stick zeigt")
	game.aim_dir = Vector2.UP
	var spot := EnemyTraits.pick_target(game)
	check(spot.has("empty") and spot.pos.normalized().dot(Vector2.UP) > 0.99, "Ohne Gegner schießt er dorthin, wohin der Stick zeigt")
	WeaponLogic.update_player_fire(game, 0.01)
	check(not game.bullets.is_empty() and game.bullets[0].vel.normalized().dot(Vector2.UP) > 0.9, "Der Schuss folgt dem Stick")
	for id: String in ["laser", "railgun", "mortar", "plasma", "flamethrower", "cryo", "disc", "tesla", "mines"]:
		setup(game, {id: 3})
		game.manual_aim = true
		game.aim_dir = Vector2.UP
		target(game, Vector2(0, 90))
		fire(game, 0.6)
	game.manual_aim = false

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Tests der neuen Waffen bestanden")
	quit(1 if failures > 0 else 0)
