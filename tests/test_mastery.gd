extends SceneTree
# Mastery of the weapons with their paints, and the mission of the week.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.progress = ProgressState.new()
	var progress: ProgressState = game.progress

	check(WeaponMastery.RANKS.size() == WeaponMastery.PAINTS.size(), "jeder Rang hat eine Lackierung")
	for id: String in WeaponMastery.WEAPONS:
		check(game.definitions.has(id), id + " gibt es")
	for evo: String in UpgradeState.EVOLUTIONS:
		check(UpgradeState.EVOLUTIONS[evo].weapon in WeaponMastery.WEAPONS, evo + " zählt für eine Waffe")

	game.start_game()
	check(game.report.skill.is_empty(), "ohne Rang kein Vorteil")
	var need: float = WeaponMastery.RANKS[0].need
	game.report.dealt = {"minigun": need - 1.0, "swarm": 5.0, "nuke": 99999.0}
	game.show_end(true)
	check(WeaponMastery.rank(progress, "minigun") == 0 and is_equal_approx(progress.mastery.minigun, need - 1.0), "Schaden wird gutgeschrieben")
	check(not progress.mastery.has("nuke"), "nur Waffen zählen")
	game.go_endless()
	game.report.dealt.minigun += 5.0
	game.show_end(true)
	check(is_equal_approx(progress.mastery.minigun, need + 4.0) and game.new_mastery == [["minigun", 1]], "im Endloskampf zählt nur, was dazukommt")
	check(game.panel.find_children("*", "Label", true, false).any(func(l): return "MEISTERSCHAFT BRONZE" in l.text), "der neue Rang wird gemeldet")

	game.start_game()
	check(is_equal_approx(game.report.skill.minigun, 1.02), "Rang 1 gibt 2 %")
	var foe := RunSimulation.make_enemy(0, Vector2(50, 0))
	foe.hp = 1000.0
	DamageReport.hit(game, foe, 100.0, "vulcan")
	check(is_equal_approx(foe.hp, 898.0), "auch die Evolution trifft härter")
	check(WeaponMastery.paint(progress, "minigun") == 1, "die neue Lackierung sitzt sofort")
	game.world_3d.update_view()
	check(game.world_3d.robot.paints == {"minigun": 1} and game.world_3d.robot.gear_of("vulcan") != game.world_3d.robot.evolved_gear, "der Mech trägt sie")
	check(game.world_3d.robot.gear_of("laser") == game.world_3d.robot.gear, "andere Waffen bleiben wie der Mech")

	progress.mastery.minigun = 9999999.0
	check(WeaponMastery.rank(progress, "minigun") == 5 and WeaponMastery.way(progress, "minigun") == 1.0, "beim höchsten Rang ist Schluss")
	var seen := []
	for i in 6:
		seen.append(WeaponMastery.paint(progress, "minigun"))
		WeaponMastery.next_paint(progress, "minigun")
	seen.sort()
	check(seen == [0, 1, 2, 3, 4, 5], "alle Lackierungen lassen sich wählen")
	progress.weapon_paint.minigun = 3
	progress.record_weekly("2026-12-28", 777, false)
	progress.save("user://mastery_test.cfg")
	var other := ProgressState.new()
	other.load_from("user://mastery_test.cfg")
	check(WeaponMastery.paint(other, "minigun") == 3 and WeaponMastery.rank(other, "minigun") == 5 and other.weekly_log.best == 777, "alles wird gespeichert")

	ArchiveScreen.show(game, "waffen")
	var cards: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("weapon"))
	check(game.mode == "arsenal" and cards.size() == WeaponMastery.WEAPONS.size(), "das Archiv zeigt alle Waffen")
	cards[0].pressed.emit()
	check(WeaponMastery.paint(progress, "minigun") == 4, "Drücken wechselt die Lackierung")
	await process_frame
	check(root.gui_get_focus_owner() != null and root.gui_get_focus_owner().get_meta("weapon", "") == "minigun", "die Auswahl bleibt auf der Waffe")
	game.show_menu()

	# The week.
	var monday := DailyRun.this_week()
	check(Time.get_datetime_dict_from_datetime_string(monday, true).weekday == Time.WEEKDAY_MONDAY, "die Woche beginnt am Montag")
	var week := DailyRun.week_mission("2026-12-28")
	check(week.hash() == DailyRun.week_mission("2026-12-28").hash() and week.mutations.size() == 3, "für alle gleich, drei Regeln")
	check(week.seed != DailyRun.mission("2026-12-28").seed, "anders als der Einsatz des Tages")
	for i in 60:
		var rules: Array = DailyRun.week_mission("week %d" % i).mutations
		check(rules[0] != rules[1] and rules[1] != rules[2] and rules[0] != rules[2], "keine Regel doppelt")
	DailyScreen.show(game, true)
	check(game.daily.has("week") and progress.on_loan(), "Bildschirm der Woche")
	DailyScreen.show(game)
	check(not game.daily.has("week"), "und zurück zum Tag")
	DailyScreen.show(game, true)
	DailyRun.launch(game)
	check(game.report.skill.is_empty(), "Meisterschaft zählt dort nicht")
	game.elapsed = 300.0
	var parts := progress.parts.size()
	game.show_end(true)
	check(progress.weekly_log.paid and game.daily_result.reward == DailyRun.WEEK_REWARD and progress.parts.size() == parts + 1, "Sieg zahlt Schrott und ein Bauteil")
	check("Wocheneinsatz" in DailyRun.share_text(game.daily, game.daily_result), "der Text nennt die Woche")
	check(progress.daily_log.tries == 0, "der Tag bleibt unberührt")
	check(progress.record_weekly(game.daily.day, 1, true).reward == 0, "nur einmal je Woche")
	game.show_menu()
	check(game.daily.is_empty() and not progress.on_loan(), "danach gilt der eigene Hangar")

	game.queue_free()
	await process_frame
	print("MEISTERSCHAFT: ", "FEHLER" if failed else "OK")
	quit(1 if failed else 0)
