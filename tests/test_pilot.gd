extends SceneTree
# Bailing out of the burning mech, life on foot, hulls and tanks on the map, and what the hangar adds.

var failed := false
var game: Node

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func steps(count: int, delta := 0.016) -> void:
	for i in count:
		game._process(delta)

func fresh() -> void:
	game.start_game()
	game.elapsed = 1.0

func enemy(at: Vector2, life := 100000.0) -> Dictionary:
	var out := RunSimulation.make_enemy(0, at)
	game.enemies.append(out)
	out.hp = life
	return out

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.progress = ProgressState.new()
	var progress: ProgressState = game.progress
	var run: PilotRun
	game.start_foot_mission()
	check(game.foot_start and game.pilot.on_foot() and game.progress.worn == "pilot", "Fußeinsatz beginnt als Pilot")
	check(game.state.level(PilotCatalog.get_def(game.progress.selected_pilot).start_weapon) > 0 and game.hp == game.max_hp(), "Pilot startet mit Waffe und voller Gesundheit")
	check(game.pilot.next_hull == PilotRun.FIRST_HULL, "Ein Fahrzeug erscheint nach kurzer Zeit")
	game.show_menu()
	check(not game.foot_start, "Fußeinsatz endet beim Verlassen")

	# Nobody presses the button: the run is over.
	fresh()
	run = game.pilot
	game.hp = 0.0
	steps(1)
	check(run.falling() and game.mode == "playing", "ein zerstörter Mech beendet den Einsatz nicht sofort")
	var elapsed: float = game.elapsed
	steps(30)
	check(game.elapsed - elapsed < 0.2, "während des Notausstiegs läuft die Welt in Zeitlupe")
	check(game.hp <= 0.0 and run.falling(), "nichts passiert von allein")
	for i in 300:
		if run.falling():
			steps(1)
	check(game.mode == "playing" and run.on_foot(), "ohne Tastendruck schleudert der Sitz den Piloten hinaus")
	check(game.hp < game.max_hp() * 0.4, "wer zu spät kommt, ist angeschlagen")
	game.hp = 0.0
	steps(1)
	check(game.mode == "end", "erst mit dem Piloten ist der Einsatz vorbei")

	# In time: the pilot goes on alone.
	fresh()
	run = game.pilot
	game.state.upgrade("minigun")
	game.level = 9
	var mech_state: UpgradeState = game.state
	var press := InputEventKey.new()
	press.physical_keycode = KEY_SPACE
	press.pressed = true
	game.hp = 0.0
	steps(1)
	game._unhandled_input(press)
	check(run.falling(), "ein Druck im selben Augenblick zählt noch nicht")
	steps(20)
	game._unhandled_input(press)
	check(run.on_foot() and game.hp > 0.0, "die Leertaste rettet den Piloten")
	check(game.state != mech_state and game.state.level("carbine") >= 1 and game.level == 1, "der Pilot hat eigene Waffen und eine eigene Stufe")
	check(progress.body() == "pilot" and progress.selected_chassis == "colossus", "der gewählte Mech bleibt gewählt")
	check(run.leap > 0.0 and run.untouchable(), "im Sprung ist der Pilot unverwundbar")
	steps(60)
	check(run.leap <= 0.0 and game.world_3d.stage.pilot.visible and game.world_3d.robot.destroyed, "der Pilot steht, das Wrack brennt")
	check(game.world_3d.actor() == game.world_3d.stage.pilot, "die Waffen hängen am Piloten")
	check(progress.stats["ejections"] == 2, "jeder Ausstieg wird gezählt, auch der verspätete")
	run.next_hull = 1000.0

	# He shoots, learns and never gets modules of a mech.
	game.enemies.clear()
	var prey := enemy(game.player + Vector2(200, 0))
	var life: float = prey.hp
	steps(80)
	check(prey.hp < life, "der Karabiner trifft")
	check(game.pilot.pool(game) == PilotCatalog.FOOT_POOL and not game.state.can_upgrade("rocket"), "zu Fuß gibt es keine Mech-Module")
	for gun in PilotCatalog.GUNS:
		if game.state.can_upgrade(gun):
			game.state.upgrade(gun)
	check(PilotCatalog.GUNS.filter(func(gun): return game.state.level(gun) > 0).size() == PilotCatalog.MAX_GUNS, "mehr als drei Waffen trägt niemand")
	# Every weapon hurts something.
	for gun: String in PilotCatalog.GUNS + ["grenade", "knife"]:
		game.state = UpgradeState.new()
		game.state.pool = PilotCatalog.FOOT_POOL
		game.state.upgrade(gun)
		run.foot.state = game.state
		game.bullets.clear()
		game.enemies.clear()
		run.clocks.clear()
		run.busy = 0.0
		var near := enemy(game.player + Vector2(55 if gun == "knife" else 150, 0))
		var was: float = near.hp
		for i in 220:
			run.safe = 1.0
			near.pos = game.player + Vector2(55 if gun == "knife" else 150, 0)
			steps(1)
			if near.hp < was:
				break
		check(near.hp < was, "%s trifft" % gun)
	# Vest: more life, and walls stop somebody on foot.
	var bare: float = game.max_hp()
	game.state.upgrade("vest")
	check(game.max_hp() > bare, "die Weste bringt Leben")
	if not game.city.houses.is_empty():
		var house: Dictionary = game.city.houses[0]
		var out: Vector2 = game.city.outside(house.pos, 17.0)
		check(out.distance_to(house.pos) > minf(house.half.x, house.half.y), "durch Häuser geht niemand zu Fuß")

	# Every tank: gets boarded, drives, turns slowly, leaves tracks, shoots.
	for id: String in PilotCatalog.TANKS:
		game.enemies.clear()
		game.bullets.clear()
		run.hulls.clear()
		var hull: Dictionary = run.place(game, id, game.player)
		check(run.beacon(game) == hull, "der Pfeil zeigt auf das Fundstück")
		steps(int(PilotRun.ENTER / 0.016) + 6)
		check(run.driving() and progress.body() == id, "%s lässt sich besteigen" % id)
		check(game.state.level(PilotCatalog.TANK_GUNS[id]) >= 1 and game.hp >= game.max_hp() - 0.1, "%s kommt mit Kanone und voller Hülle" % id)
		check(game.world_3d.stage.tank != null and game.world_3d.actor() == game.world_3d.stage, "%s ist zu sehen" % id)
		var facing: Vector2 = run.drive.heading
		var from: Vector2 = game.player
		for i in 90:
			run.next_hull = 1000.0
			game.move_dir = facing
			game.player += run.roll(game, 0.016)
			game.world_3d.update_view()
		check(game.player.distance_to(from) > 60.0, "%s fährt" % id)
		game.move_dir = -facing.rotated(0.4)
		run.roll(game, 0.016)
		check(run.drive.heading.dot(facing) > 0.9, "%s dreht nicht auf der Stelle um" % id)
		if id != "tank_hover":
			check(game.world_3d.stage.marks.count() > 6, "%s zieht Kettenspuren" % id)
		# Nobody else is at the wheel: it stands still until the player pushes, and goes where he pushes.
		game.enemies.clear()
		game.player = Vector2.ZERO
		game.city.grid.fill(-1)
		run.drive.start(Vector2.RIGHT)
		steps(60)
		game.enemies.clear()
		check(game.player.length() < 4.0, "%s fährt nicht von allein" % id)
		game.player = Vector2.ZERO
		Input.action_press("ui_down")
		for i in 110:
			game.enemies.clear()
			steps(1)
		Input.action_release("ui_down")
		check(game.player.y > 60.0 and game.player.y > absf(game.player.x), "%s fährt, wohin der Spieler steuert" % id)
		game.player = Vector2.ZERO
		var target := enemy(Vector2(230, 0))
		var was: float = target.hp
		for i in 260:
			target.pos = game.player + Vector2(230, 0)
			steps(1)
			if target.hp < was:
				break
		check(target.hp < was, "%s trifft" % id)
		check(game.pilot.pool(game).all(func(card): return game.definitions.has(card)), "alle Karten für %s gibt es" % id)
	check(progress.stats["hulls"] == 3, "Fundstücke werden gezählt")
	# A tank that burns out lets the pilot go again.
	var foot_state: UpgradeState = run.foot.state
	game.hp = 0.0
	run.safe = 0.0
	steps(1)
	check(run.falling(), "auch aus dem Panzer kann man aussteigen")
	run.eject(game)
	check(run.on_foot() and game.state == foot_state, "der Pilot behält, was er gelernt hat")
	steps(60)
	check(game.world_3d.stage.tank_wreck != null and game.world_3d.stage.tank == null, "der Panzer bleibt als Wrack stehen")

	# Another mech: the old modules come back.
	for id: String in ["salvaged", "prototype", "titan"]:
		if not run.on_foot():
			game.hp = 0.0
			run.fall(game)
			run.eject(game)
			steps(60)
		game.enemies.clear()
		run.hulls.clear()
		run.place(game, id, game.player)
		steps(int(PilotRun.ENTER / 0.016) + 6)
		check(run.phase == PilotRun.SEATED and progress.body() == id, "%s lässt sich besteigen" % id)
		check(game.state == mech_state, "die Module des alten Mechs kommen mit")
		check(game.world_3d.robot.visible and game.world_3d.robot.chassis_id == id and not game.world_3d.robot.destroyed, "%s ist zu sehen" % id)
	check(progress.stats["legends"] == 2, "legendäre Mechs werden gezählt")
	game.show_end(false)
	check(progress.worn == "" and progress.body() == "colossus", "nach dem Einsatz steht wieder der eigene Mech da")

	# Only on the map, never in the hangar.
	for id: String in PilotCatalog.TANKS + PilotCatalog.LEGENDARY + ["salvaged", "pilot"]:
		check(id not in ChassisCatalog.CHASSIS_IDS, "%s steht nicht im Hangar" % id)

	var legends := 0
	for i in 4000:
		legends += 1 if PilotCatalog.draw_hull(0.0) in PilotCatalog.LEGENDARY else 0
	check(legends > 80 and legends < 400, "legendäre Mechs sind selten, aber es gibt sie")

	# Hangar: pilots, outfits and training.
	progress.unlocked_goals.clear()
	check(not progress.is_livery_unlocked("arctic") and progress.is_livery_unlocked("standard"), "Outfits muss man freischalten")
	progress.outfits["nova"] = "arctic"
	check(progress.outfit("nova") == "standard", "ein gesperrtes Outfit trägt niemand")
	progress.unlocked_goals.append("livery_arctic")
	check(progress.outfit("nova") == "arctic", "freigeschaltet schon")
	progress.scrap = 500
	game.hangar_tab = "pilot"
	game.show_hangar()
	var buttons: Array = game.panel.find_children("*", "Button", true, false)
	check(buttons.filter(func(b): return b.has_meta("pilot_id")).size() == 2, "zwei Piloten zur Wahl")
	check(buttons.filter(func(b): return b.has_meta("outfit_id") and not b.disabled).size() == 2, "nur freigeschaltete Outfits sind wählbar")
	var courses: Array = buttons.filter(func(b): return b.has_meta("pilot_buy_id"))
	check(courses.size() == 4, "vier Aufrüstungen für Piloten")
	courses[0].pressed.emit()
	check(progress.pilot_level("suit") == 1 and progress.scrap < 500, "Training kostet Schrott")
	progress.selected_pilot = "nova"
	check(progress.reset_training() > 0 and progress.scrap == 500, "Training lässt sich voll zurücksetzen")
	progress.train("aim")
	var path := "user://pilot_test.cfg"
	progress.save(path)
	var again := ProgressState.new()
	again.load_from(path)
	check(again.selected_pilot == "nova" and again.pilot_level("aim") == 1 and again.outfit("nova") == "arctic", "Pilot, Outfit und Training werden gespeichert")
	game.hangar_tab = "mech"
	game.show_hangar()
	check(game.hangar_buttons.size() == game.SKIN_IDS.size(), "alle Lackierungen im Hangar")
	for who: String in ["m", "f"]:
		var figure := Pilot3D.new()
		figure.showing = true
		figure.helmeted = false
		root.add_child(figure)
		figure.dress(who, "standard")
		for i in 3:
			await process_frame
		var hand: Vector3 = (figure.posed["hand_l"] as Transform3D).origin
		check(figure.face.visible and figure.helmet.visible, "im Hangar sieht man Gesicht und Helm (%s)" % who)
		check(hand.distance_to(figure.helmet.position) < 0.30, "der Helm liegt im linken Arm (%s)" % who)
		figure.showing = false
		figure.set_helmet(true)
		check(figure.helmet == figure.worn and figure.worn.visible and not figure.face.visible and (figure.bare == figure.worn or not figure.bare.visible), "im Einsatz sitzt der Helm auf dem Kopf (%s)" % who)
		figure.down = 1.0
		figure._pose(0.0)
		check(figure.face.visible and figure.helmet == figure.bare and figure.helmet.visible, "liegend rollt der Helm weg (%s)" % who)
		figure.rest()
		figure._pose(0.0)
		check(figure.worn.visible and not figure.face.visible, "im nächsten Einsatz sitzt der Helm wieder (%s)" % who)
		figure.queue_free()
	print("PILOT OK" if not failed else "PILOT FAILED")
	quit(1 if failed else 0)
