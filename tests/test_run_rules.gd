extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_tests")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)

func press_cancel(game: Node) -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	game._unhandled_input(event)

func run_tests() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.progress = ProgressState.new()

	# Running out of time with a living boss is no victory and no boss kill.
	game.start_game()
	game.spawn_boss()
	game.elapsed = 600.0
	RunSimulation.update_boss_bar_and_end(game)
	check(game.mode == "end" and not game.won, "Zeitablauf beendet den Einsatz")
	check(game.progress.stats["bosses_defeated"] == 0, "Zeitablauf zählt nicht als Boss-Sieg")
	check("boss_slayer" not in game.progress.unlocked_goals, "Zeitablauf schaltet KOLOSS-BEZWINGER nicht frei")
	var titles: Array = game.panel.find_children("*", "Label", true, false).map(func(l): return l.text)
	check("ZEIT ABGELAUFEN" in titles, "Endbildschirm nennt den Zeitablauf")

	# Killing the boss still counts, even in the last frame.
	game.start_game()
	game.spawn_boss()
	game.elapsed = 600.0
	game.enemies[0].hp = 0
	RunSimulation.process_deaths(game)
	RunSimulation.update_boss_bar_and_end(game)
	check(game.won and game.progress.stats["bosses_defeated"] == 1, "Boss-Kill zählt als Sieg")

	# The swarm launcher uses the permanent damage upgrade.
	for damage_level in [0, 5]:
		game.start_game()
		game.progress.levels["damage"] = damage_level
		game.state = UpgradeState.new()
		for i in range(5):
			game.state.upgrade("rocket")
			game.state.upgrade("radar")
		check(game.state.evolve_id("swarm"), "Schwarm-Werfer entsteht")
		game.enemies.append(game.make_enemy(0, Vector2(300, 0)))
		game.fire_clock = 0.0
		WeaponLogic.update_player_fire(game, 0.01)
		var shots: Array = game.bullets.filter(func(b): return b.get("visual", "") == "swarm")
		var expected := int(round(36.0 * game.progress.damage_multiplier()))
		check(shots.size() == 5 and shots.all(func(b): return b.damage == expected), "Schwarm-Schaden auf Stufe %d ist %d" % [damage_level, expected])
	game.progress.levels["damage"] = 0

	# Bullet hits on both bosses trigger the boss hit-stop.
	for kind in CameraFeedback.BOSS_KINDS:
		game.start_game()
		game.camera_feedback = CameraFeedback.new()
		game.shake_enabled = true
		Engine.time_scale = 1.0
		game.enemies.append(game.make_enemy(kind, Vector2(300, 0)))
		game.bullets.append({"pos": Vector2(300, 0), "vel": Vector2.RIGHT, "life": 1.0, "damage": 1})
		WeaponLogic.update_bullets(game, 0.001)
		check(Engine.time_scale < 1.0, "Hit-Stop bei Boss-Typ %d" % kind)
		Engine.time_scale = 1.0

	# Cancel leads from the unlock screen back to the hangar, then to the menu.
	game.show_unlocks()
	press_cancel(game)
	check(game.mode == "hangar", "Abbrechen führt von den Zielen in den Hangar")
	press_cancel(game)
	check(game.mode == "menu", "Abbrechen führt vom Hangar ins Hauptmenü")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	if failures == 0:
		print("Regel-Tests für Zeitablauf, Schwarm-Schaden, Boss-Treffer und Abbrechen bestanden")
	quit(1 if failures > 0 else 0)
