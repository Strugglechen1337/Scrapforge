extends SceneTree
## What keeps a run going: stomp, combo and overheating, mutations, the boss wreck and the endless fight.

const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node, active: Array[String] = []) -> void:
	game.progress = ProgressState.new()
	game.progress.mutations = active
	game.start_game()
	game.state.levels = {}
	game.city.clear()
	game.enemies.clear()
	game.spawn_clock = 1000.0
	game.next_elite_at = 1000.0
	game.events.next_at = 1000.0


func add(game: Node, kind: int, pos: Vector2) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(kind, pos)
	game.enemies.append(enemy)
	return enemy


func advance(game: Node, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		if game.mode == "playing":
			game._process(STEP)


func beat_boss(game: Node, kind: int) -> void:
	game.next_boss = kind
	game.spawn_boss()
	for enemy in game.enemies:
		if enemy.kind == kind:
			enemy.hp = 0
	game._process(STEP)
	# A victory hands out a random part; a phoenix reactor would undo the next death.
	game.progress.fitted.clear()


func button_with(game: Node, meta: String) -> Button:
	for node in game.panel.find_children("*", "Button", true, false):
		if node.has_meta(meta):
			return node
	return null


func press_cancel(game: Node) -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	game._unhandled_input(event)


func run_tests() -> void:
	seed(5)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)

	_stomp(game)
	_combo(game)
	_mutations(game)
	_mutation_screen(game)
	_wreck(game)
	_endless(game)
	_kept(game)
	_growth(game)

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Tests für Stampfen, Kombo, Mutationen, Boss-Wrack und Endloskampf bestanden")
	quit(1 if failures > 0 else 0)


func _stomp(game: Node) -> void:
	setup(game)
	game.facing = Vector2.RIGHT
	var landing := PlayerDash.SPEED * PlayerDash.DURATION
	var near := add(game, 1, Vector2(landing + 80.0, 0))
	var far := add(game, 1, Vector2(landing + Stomp.RADIUS + 130.0, 0))
	var full: float = near.hp
	check(game.try_dash(), "Schub startet")
	advance(game, PlayerDash.DURATION * 0.5)
	check(near.hp == full, "Während des Schubs stampft noch nichts")
	advance(game, PlayerDash.DURATION * 0.5 + STEP * 2)
	check(is_equal_approx(near.hp, full - Stomp.DAMAGE), "Landung trifft genau einmal: %s" % near.hp)
	check(near.get("knock", Vector2.ZERO).x > 0.0, "Landung schleudert Gegner weg")
	check(far.hp == full, "Weit entfernte Gegner bleiben unberührt")
	game.level = 11
	check(Stomp.damage(game) > Stomp.DAMAGE * 1.5, "Stampfen wächst mit der Stufe")


func _combo(game: Node) -> void:
	setup(game)
	var combo: ComboMeter = game.combo
	for i in 10:
		add(game, 0, Vector2(600, i * 10)).hp = 0
	game._process(STEP)
	check(combo.count == 10 and combo.best == 10, "Zehn Abschüsse zählen zehn")
	check(combo.heat > 0.05 and not combo.hot(), "Abschüsse heizen die Waffen auf")
	check(game.combo_panel.visible, "Kombo ist zu sehen")
	advance(game, ComboMeter.WINDOW + 0.1)
	check(combo.count == 0 and combo.best == 10, "Pause beendet die Kombo, der Bestwert bleibt")
	combo.count = 24
	combo.time_left = 1.0
	var lying: int = game.motes.size()
	combo.kill(game)
	check(game.motes.size() > lying, "Jede Etappe bringt Erfahrung")
	var before: float = combo.heat
	combo.kill(game, false)
	check(combo.heat == before, "Die Atomrakete heizt nicht auf")
	var nova_foe := add(game, 1, Vector2(90, 0))
	var nova_hp: float = nova_foe.hp
	while not combo.hot():
		combo.kill(game)
	check(nova_foe.hp < nova_hp and nova_foe.get("knock", Vector2.ZERO).x > 0.0, "Überhitzen zündet eine Druckwelle")
	check(combo.rate() == ComboMeter.FIRE_RATE, "Überhitzte Waffen feuern schneller")
	# While overheated, the dash cools down twice as fast.
	game.dash.cooldown_left = 2.0
	game._process(0.5)
	check(game.dash.cooldown_left <= 1.05, "Überhitzung beschleunigt die Schub-Abklingzeit")
	# HUD displays a boss countdown within the last 30 seconds before the boss.
	game.elapsed = game.boss_at - 15.0
	game.update_hud()
	check(game.endless_label.text.contains("BOSS IN"), "HUD zeigt Boss-Countdown an")
	# The rate really reaches the weapons.
	game.state.levels = {"minigun": 1}
	add(game, 1, Vector2(300, 0)).hp = 1e9
	game.fire_clock = 1.0
	WeaponLogic.update_player_fire(game, 0.1)
	check(is_equal_approx(game.fire_clock, 1.0 - 0.1 * ComboMeter.FIRE_RATE), "Feuerrate gilt für das Geschütz")
	combo.update(ComboMeter.OVERHEAT_TIME + 0.1)
	check(not combo.hot() and combo.rate() == 1.0 and combo.heat == 0.0, "Danach sind die Waffen kalt")


func _mutations(game: Node) -> void:
	for id: String in Mutations.IDS:
		var info: Dictionary = Mutations.DEFS[id]
		check(info.scrap > 0.0 and not info.title.is_empty() and not info.bad.is_empty(), "Mutation %s ist vollständig" % id)
	var progress := ProgressState.new()
	for id: String in Mutations.IDS:
		progress.toggle_mutation(id)
	check(progress.mutations.size() == Mutations.MAX_ACTIVE, "Höchstens drei Mutationen zugleich")
	progress.toggle_mutation(progress.mutations[0])
	check(progress.mutations.size() == Mutations.MAX_ACTIVE - 1, "Abwählen geht")
	progress.save("user://test_mutations.cfg")
	var loaded := ProgressState.new()
	loaded.load_from("user://test_mutations.cfg")
	check(loaded.mutations == progress.mutations, "Auswahl wird gespeichert")

	setup(game)
	var hull: float = game.max_hp()
	var damage: float = game.progress.damage_multiplier()
	setup(game, ["glass"])
	check(is_equal_approx(game.max_hp(), hull * 0.6) and game.hp == game.max_hp(), "Glaskanone nimmt Hülle")
	check(is_equal_approx(game.progress.damage_multiplier(), damage * 1.35), "Glaskanone gibt Schaden")
	check(game.progress.add_run_scrap(100) == 120, "Mutation zahlt mehr Schrott")

	setup(game, ["titan"])
	check(is_equal_approx(game.boss_at, 180.0), "Titanenjagd zieht den Boss vor")
	game.elapsed = 179.99
	game.next_boss = BossAttacks.GOLIATH
	advance(game, 0.05)
	check(game.boss_spawned and game.enemies.back().max_hp == roundi(2600 * 0.75 * Difficulty.toughness(game, true)), "Der frühe Boss ist schwächer")

	setup(game, ["swift"])
	check(is_equal_approx(RunSimulation.toughen(game, game.make_enemy(0, Vector2.ZERO)).speed, 144.0), "Hetzjagd macht Gegner schneller")
	setup(game, ["horde"])
	game.elapsed = 100.0
	game.spawn_clock = 0.0
	RunSimulation.spawn_waves(game, 0.0)
	check(is_equal_approx(game.spawn_clock, 1.0 / (RunSimulation.spawn_rate(100.0) * 1.5)), "Schwarmflut bringt mehr Gegner")
	setup(game, ["rust"])
	game.hp = 10.0
	WeaponLogic.drop_kit(game, Vector2.ZERO, 1.0)
	check(game.kits.is_empty(), "Ohne Ersatzteile keine Reparatur")
	setup(game, ["reactor"])
	var full: float = game.hp
	while not game.combo.hot():
		game.combo.kill(game)
	check(is_equal_approx(game.hp, full - ComboMeter.REACTOR_DAMAGE), "Heißer Reaktor kostet Hülle")
	check(game.combo.count <= 51, "Heißer Reaktor heizt doppelt so schnell")


func _mutation_screen(game: Node) -> void:
	game.progress = ProgressState.new()
	game.show_menu()
	game.menu_buttons[0].pressed.emit()
	check(game.mode == "mutations" and game.mutation_buttons.size() == Mutations.IDS.size(), "SPIELEN führt zur Auswahl")
	check(root.gui_get_focus_owner() == button_with(game, "start"), "Bestätigen startet sofort")
	game.mutation_buttons[2].pressed.emit()
	check(game.progress.mutations == ["swift"], "Karte schaltet die Mutation ein")
	check(root.gui_get_focus_owner() == game.mutation_buttons[2], "Die Auswahl bleibt, wo sie war")
	press_cancel(game)
	check(game.mode == "menu", "Abbrechen führt zurück ins Hauptmenü")
	game.show_mutations()
	button_with(game, "start").pressed.emit()
	check(game.mode == "playing" and Mutations.has(game, "swift"), "Einsatz startet mit der Mutation")


func _wreck(game: Node) -> void:
	for kind: int in CameraFeedback.BOSS_KINDS:
		setup(game)
		beat_boss(game, kind)
		check(game.mode == "end" and game.won and game.ride.offered(), "Boss %d hinterlässt ein Wrack" % kind)
		button_with(game, "go_endless").pressed.emit()
		check(game.mode == "playing" and game.endless, "Weiterkämpfen setzt den Einsatz fort")
		# No level up in between: the cards would stop the clock.
		game.xp = -100000
		game._process(STEP)
		check(game.world_3d.swarm.rigs[kind].root.visible, "Das Wrack %d ist zu sehen" % kind)
		game.player = game.ride.at
		advance(game, WreckRide.ENTER + 0.1)
		check(game.ride.riding(), "Wer im Wrack steht, übernimmt es")
		check(not game.world_3d.robot.visible or not game.ride.riding(), "Der Mech sitzt in der Maschine")
		var crushed := add(game, 1, game.player + Vector2(40, 0))
		crushed.hp = 1e7
		var target := add(game, 1, game.player + Vector2(250, 0))
		target.hp = 1e7
		target.speed = 0.0
		var hull: float = game.hp
		advance(game, 4.0)
		check(crushed.hp < 1e7, "Boss %d walzt Gegner nieder" % kind)
		check(target.hp < 1e7, "Boss %d trifft auf Abstand" % kind)
		game.weapons.damage(game, 50.0)
		# A repairing plate may have added some.
		check(game.hp >= hull and game.hit_flash == 0.0, "In der Maschine ist man unverwundbar")
		var ring := add(game, 0, game.player + Vector2(WreckRide.FINALE_RADIUS - 30.0, 0))
		ring.hp = 1e7
		ring.speed = 0.0
		game.ride.left = STEP * 0.5
		game._process(STEP)
		check(not game.ride.riding() and ring.hp < 1e7, "Am Ende explodiert die Maschine")
		check(game.weapons.shield_time > 0.0, "Der Ausstieg ist geschützt")
	setup(game)
	beat_boss(game, BossAttacks.GOLIATH)
	game.go_endless()
	game.player = game.ride.at + Vector2(600, 0)
	# Long enough to be overrun, and the wreck is what counts here.
	game.hp = 1e6
	advance(game, WreckRide.WAIT + 0.1)
	check(not game.ride.offered() and not game.ride.riding(), "Ein liegengelassenes Wrack verschwindet (Modus %s, noch %.1f s)" % [game.mode, game.ride.waiting])


## Scrap survives giving up, dying and closing the app, and is never paid twice.
func _kept(game: Node) -> void:
	setup(game)
	game.total_scrap = 30
	var before: int = game.progress.scrap
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var later := ProgressState.new()
	later.load_from()
	check(later.scrap == before + 30 and later.rescued == 30, "Beim Schließen mitten im Einsatz bleibt der Schrott erhalten")
	check(game.progress.scrap == before, "Der laufende Einsatz ist noch nicht gebucht")
	game.show_end(false)
	check(game.progress.scrap == before + 30 and game.victory_bonus == 0, "Aufgeben behält allen Schrott, ohne Siegprämie")
	later = ProgressState.new()
	later.load_from()
	check(later.scrap == before + 30 and later.rescued == 0, "Nichts wird doppelt gutgeschrieben")


func _endless(game: Node) -> void:
	setup(game)
	game.total_scrap = 40
	game.kills = 100
	beat_boss(game, BossAttacks.GOLIATH)
	var progress: ProgressState = game.progress
	# The first victory also pays its goal, so only compare from here on.
	var banked: int = progress.scrap
	check(progress.stats["bosses_defeated"] == 1 and progress.stats["runs_completed"] == 1, "Sieg wird sofort gebucht")
	check(game.last_banked_scrap == 60 and game.victory_bonus == 20, "Schrott wird sofort gutgeschrieben, der Sieg bringt die Hälfte obendrauf")
	game.go_endless()
	check(RunSimulation.threat(game) == 1.0, "Der Endloskampf beginnt ohne Sprung")
	game.elapsed = game.endless_from + 180.0
	check(RunSimulation.threat(game) > 2.5, "Der Schwarm wird immer zäher")
	check(RunSimulation.toughen(game, game.make_enemy(0, Vector2.ZERO)).max_hp > 24 * 2, "Zähigkeit gilt für neue Gegner")
	game.elapsed = RunSimulation.PATIENCE + 50.0
	game.boss_at = game.elapsed + 0.01
	game._process(STEP)
	check(game.mode == "playing", "Im Endloskampf gibt es kein Zeitlimit")
	game._process(STEP)
	check(game.boss_spawned, "Der nächste Boss kommt")
	var boss: Dictionary = game.enemies.filter(func(e): return e.kind in CameraFeedback.BOSS_KINDS)[0]
	check(boss.kind != BossAttacks.GOLIATH or game.next_boss >= 0, "Nicht zweimal derselbe Boss")
	boss.hp = 0
	game._process(STEP)
	check(game.mode == "playing" and not game.boss_spawned and game.ride.offered(), "Weitere Bosse beenden nichts und lassen wieder ein Wrack")
	check(is_equal_approx(game.boss_at, game.elapsed + RunSimulation.ENDLESS_GAP), "Der übernächste Boss ist geplant")
	game.total_scrap = 65
	_lose(game)
	check(game.mode == "end", "Der Tod beendet den Endloskampf")
	check(progress.scrap == banked + 25, "Nur neuer Schrott kommt dazu: %d statt %d" % [progress.scrap, banked + 25])
	check(progress.stats["bosses_defeated"] == 2 and progress.stats["runs_completed"] == 1, "Ein Einsatz, zwei Bosse")
	check(progress.stats["best_endless"] > 0 and progress.stats["best_combo"] > 0, "Bestwerte werden gespeichert")
	check(button_with(game, "go_endless") == null, "Danach geht es nicht noch einmal weiter")
	# A lost run offers nothing.
	setup(game)
	_lose(game)
	check(game.mode == "end" and button_with(game, "go_endless") == null, "Nach einer Niederlage kein Endloskampf")


## First the mech, then the pilot who was thrown out of it.
func _lose(game: Node) -> void:
	for hull in 2:
		game.pilot.safe = 0.0
		game.hp = 0.0
		game._process(STEP)
		for i in 40:
			if game.pilot.falling():
				game._process(0.1)


## Every run leaves the mech a little stronger.
func _growth(game: Node) -> void:
	for gid: String in UnlockCatalog.GOAL_IDS:
		var goal: Dictionary = UnlockCatalog.GOALS[gid]
		check(not goal.perk.is_empty() and not goal.perk_text.is_empty(), "Ziel %s gibt ein dauerhaftes Upgrade" % gid)
		check(game.progress.stats.has(goal.stat), "Ziel %s zählt etwas, das es gibt" % gid)
	setup(game)
	var progress: ProgressState = game.progress
	var hull: float = game.max_hp()
	game.elapsed = 30.0
	game.show_end(false)
	check(progress.rank == 0, "Ein sofort abgebrochener Einsatz bringt keinen Rang")
	var power: float = progress.damage_multiplier()
	for i in 3:
		game.start_game()
		game.elapsed = 90.0
		game.show_end(false)
		check(progress.rank == i + 1 and progress.damage_multiplier() > power, "Einsatz %d macht stärker" % (i + 1))
		power = progress.damage_multiplier()
	check(game.max_hp() > hull, "Auch die Hülle wächst")
	setup(game)
	game.elapsed = 200.0
	beat_boss(game, BossAttacks.GOLIATH)
	check(game.progress.rank == 2 and game.new_ranks == 2, "Ein Sieg bringt zwei Ränge")
	check("boss_slayer" in game.new_goals, "Der Endbildschirm nennt das neue Ziel")
	game.start_game()
	check(game.new_goals.is_empty() and game.new_ranks == 0, "Der nächste Einsatz fängt leer an")
	game.progress.selected_chassis = "vanguard"
	check(game.progress.rank == 0, "Jeder Mech levelt für sich")
	game.progress.selected_chassis = "colossus"
	check(game.progress.rank == 2, "Der Rang des ersten Mechs bleibt")
	game.progress.rank = ProgressState.MAX_RANK
	check(game.progress.raise_rank(3) == 0 and game.progress.rank == ProgressState.MAX_RANK, "Beim höchsten Rang ist Schluss")
	game.progress.unlocked_goals.assign(UnlockCatalog.GOAL_IDS)
	game.start_game()
	check(game.rerolls == UpgradeScreen.REROLLS + 1, "Waffenschmied gibt einen Neuwurf mehr")
	game.progress.save("user://test_mutations.cfg")
	var loaded := ProgressState.new()
	loaded.load_from("user://test_mutations.cfg")
	check(loaded.rank == game.progress.rank and is_equal_approx(loaded.damage_multiplier(), game.progress.damage_multiplier()), "Rang und Upgrades bleiben gespeichert")
	# A save from before the ranks gets credit for its runs.
	var old := ConfigFile.new()
	old.set_value("stats", "runs_completed", 7)
	old.save("user://test_mutations.cfg")
	loaded = ProgressState.new()
	loaded.load_from("user://test_mutations.cfg")
	check(loaded.rank == 7 and loaded.rank_of("vanguard") == 0, "Alte Spielstände bekommen Ränge für gespielte Einsätze")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_mutations.cfg"))
