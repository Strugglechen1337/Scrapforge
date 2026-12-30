extends SceneTree
# Mission of the day: the same for everybody, on a borrowed machine, with a result to compare.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func run() -> void:
	var first := DailyRun.mission("2026-12-31")
	check(first == DailyRun.mission("2026-12-31"), "derselbe Tag ergibt denselben Einsatz")
	var arenas := {}
	var combos := {}
	for i in 60:
		var day := Time.get_date_string_from_unix_time(1798675200 + i * 86400)
		var mission := DailyRun.mission(day)
		arenas[mission.arena] = true
		combos[mission.combo] = true
		check(mission.boss in ArenaCatalog.bosses(mission.arena), day + ": Boss passt zur Arena")
		check(mission.weapons.size() == 2 and mission.mutations.size() == 2 and mission.mutations[0] != mission.mutations[1], day + ": zwei Waffen, zwei Regeln")
		var state := UpgradeState.new()
		DailyRun.equip(state, mission)
		check(WeaponCombos.complete(state, mission.combo), day + ": Startwaffen ergeben die Kombo")
	check(arenas.size() == ArenaCatalog.ARENA_IDS.size() and combos.size() >= 5, "die Tage unterscheiden sich")
	check(DailyRun.written("2026-12-31") == "31.12.2026" and DailyRun.grouped(1234567) == "1.234.567" and DailyRun.grouped(12) == "12", "Datum und Zahlen lesbar")

	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	var progress := ProgressState.new()
	game.progress = progress
	progress.scrap = 9000
	while progress.buy("damage"):
		pass
	progress.difficulty = 2
	progress.mutations.assign(["glass"])
	var own := [progress.selected_chassis, progress.selected_arena, progress.selected_pilot]
	var strong: float = progress.damage_multiplier()
	check(strong > 1.0, "eigener Hangar ist ausgebaut")

	game.show_daily()
	check(game.mode == "daily", "Bildschirm öffnet sich")
	var starts: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("start"))
	check(starts.size() == 1, "es gibt einen Startknopf")
	game.show_menu()
	check([progress.selected_chassis, progress.selected_arena, progress.selected_pilot] == own and not progress.on_loan(), "Zurück gibt die eigene Auswahl wieder")

	DailyRun.launch(game)
	var mission: Dictionary = game.daily
	check(progress.on_loan() and progress.selected_arena == mission.arena and progress.selected_chassis == mission.chassis and progress.selected_pilot == mission.pilot, "Einsatz spielt mit der Vorgabe")
	check(is_equal_approx(progress.damage_multiplier(), ChassisCatalog.factor(mission.chassis, "damage") * Mutations.factor(progress.mutations, "damage")) and progress.level("damage") == 0, "Hangar-Upgrades zählen nicht")
	check(game.next_boss == mission.boss, "Boss steht fest")
	check(game.state.level(mission.weapons[0]) == DailyRun.WEAPON_LEVEL and game.state.level(mission.weapons[1]) == DailyRun.WEAPON_LEVEL, "Startwaffen sind montiert")
	game.level = 3
	check(DailyRun.card_dice(game).randi() == DailyRun.card_dice(game).randi(), "Karten sind für alle gleich")
	var early := DailyRun.card_dice(game).randi()
	game.level = 4
	check(DailyRun.card_dice(game).randi() != early, "jede Stufe würfelt neu")

	# Two runs of the same daily seed spawn identical waves and hazard wind/tracks.
	game.daily = DailyRun.mission("2026-12-31")
	game.progress.borrow(game.daily)
	game.start_game()
	game.enemies.clear()
	game.spawn_clock = 0.0
	game.elapsed = 120.0
	RunSimulation.spawn_waves(game, 0.1)
	var first_spawn: Array = [game.enemies[0].kind, game.enemies[0].pos]
	game.hazards.start(game)
	var first_hazard: Array = [game.hazards.way, game.hazards.wind, game.hazards.pools.size()]
	game.start_game()
	game.enemies.clear()
	game.spawn_clock = 0.0
	game.elapsed = 120.0
	RunSimulation.spawn_waves(game, 0.1)
	var second_spawn: Array = [game.enemies[0].kind, game.enemies[0].pos]
	game.hazards.start(game)
	var second_hazard: Array = [game.hazards.way, game.hazards.wind, game.hazards.pools.size()]
	check(first_spawn == second_spawn and first_hazard == second_hazard, "Wellen und Gefahren folgen im Tageseinsatz demselben Seed")
	game.start_game()
	game.pilot.hulls.clear()
	game.pilot.next_hull = 0.0
	game.pilot._scatter(game, 0.1)
	var first_hull: Dictionary = game.pilot.hulls[0].duplicate()
	var first_wait: float = game.pilot.next_hull
	seed(12345)
	game.start_game()
	game.pilot.hulls.clear()
	game.pilot.next_hull = 0.0
	game.pilot._scatter(game, 0.1)
	check(first_hull == game.pilot.hulls[0] and first_wait == game.pilot.next_hull, "Ersatzfahrzeuge folgen dem Einsatz-Seed")
	DailyRun.leave(game)
	DailyRun.launch(game)
	mission = game.daily

	# Whoever closes the game in the middle keeps their own hangar.
	progress.save()
	var saved := ProgressState.new()
	saved.load_from()
	check([saved.selected_chassis, saved.selected_arena, saved.selected_pilot] == own and saved.difficulty == 2 and saved.mutations == ["glass"] and saved.level("damage") > 0, "Speichern während des Einsatzes verliert nichts")

	game.elapsed = 200.0
	game.kills = 100
	var scrap: int = progress.scrap
	game.show_end(false)
	check(game.daily_result.points > 0 and progress.daily_log.tries == 1 and progress.daily_log.best == game.daily_result.points, "Ergebnis wird notiert")
	check(progress.scrap >= scrap + DailyRun.REWARD and progress.daily_log.paid, "Belohnung am ersten Versuch")
	var copies: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("copy"))
	check(copies.size() == 1, "Ergebnis lässt sich kopieren")
	var words := DailyRun.share_text(mission, game.daily_result)
	check(DailyRun.grouped(game.daily_result.points) in words and DailyRun.written(mission.day) in words, "Text nennt Tag und Punkte")
	check(progress.record_daily(mission.day, 10, false, true).reward == 0 and progress.daily_log.best > 10, "Belohnung nur einmal, Bestwert bleibt")
	check(DailyRun.points(100, 300.0, 1, 20, true) > DailyRun.points(100, 300.0, 1, 20, false), "ein schneller Sieg lohnt sich")
	check(DailyRun.points(100, 300.0, 1, 20, true) > DailyRun.points(100, 500.0, 1, 20, true), "ein früherer Sieg bringt mehr Punkte")

	game.show_menu()
	check(not progress.on_loan() and game.daily.is_empty() and is_equal_approx(progress.damage_multiplier(), strong), "danach zählt der eigene Hangar")
	check(game.next_boss == -1, "Boss ist wieder offen")
	saved.load_from()
	check(saved.daily_log.best == progress.daily_log.best and saved.daily_log.day == mission.day, "Bestwert ist gespeichert")
	quit(1 if failed else 0)
