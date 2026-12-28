extends SceneTree
## The missions: fortress, salvage, convoy and scrapyard, their goals, their ends and the choice between them.

const STEP := 1.0 / 30.0
var failures := 0
var game: Node


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(which: String) -> RunMode:
	seed(7)
	game.progress = ProgressState.new()
	RunMode.start(game, which)
	calm()
	return game.mission


func calm() -> void:
	game.spawn_clock = 10000.0
	game.next_elite_at = 10000.0
	game.enemies.clear()
	game.enemy_shots.clear()


func advance(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		if game.mode == "upgrade":
			game.resume_game()
		if game.mode == "playing":
			game.hp = maxf(game.hp, game.max_hp())
			game._process(STEP)


func stand(at: Vector2, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		game.player = at
		game.enemies.clear()
		advance(STEP)


func run_tests() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	_fortress()
	_salvage()
	_convoy()
	_scrapyard()
	_others()
	_choice()
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Tests für die Spielmodi bestanden")
	quit(1 if failures > 0 else 0)


func _fortress() -> void:
	var m := setup("fortress")
	check(m.id == "fortress" and not m.core.is_empty(), "Der Reaktor steht")
	check(game.allies.towers.size() == 4 and game.allies.open_towers().is_empty(), "Vier eigene Türme")
	check(game.city.houses.all(func(h): return not h.standing or CityBlocks.gap_to(h, m.core.pos) >= 300.0), "Um den Reaktor ist Platz")
	advance(4.5)
	check(m.count == 1, "Die erste Welle beginnt")
	calm()
	# A crowd at the wall gnaws at it, and nobody stands inside.
	for i in 8:
		var foe: Dictionary = game.make_enemy(0, m.core.pos + Vector2.from_angle(i) * 40.0)
		foe["raid"] = true
		foe.hp = 99999.0
		game.enemies.append(foe)
	game.player = m.core.pos + Vector2(900, 700)
	var before: float = m.core.hp
	advance(2.0)
	check(m.core.hp < before, "Der Schwarm beschädigt den Reaktor")
	check(game.enemies.all(func(e): return m._to_core(e.pos).length() > m.core.radius * 0.8), "Niemand steht im Reaktor")
	calm()
	before = m.core.hp
	stand(m.core.pos + Vector2(0, 120), 2.0)
	check(m.core.hp > before, "Danebenstehen repariert ihn")
	var tower: Dictionary = game.allies.towers[0]
	tower.hp = 0.01
	var foe: Dictionary = game.make_enemy(0, tower.pos + Vector2(40, 0))
	foe.hp = 99999.0
	game.enemies.append(foe)
	advance(0.2)
	check(tower.get("down", false), "Ein Turm kann ausfallen")
	stand(tower.pos + Vector2(0, 70), RunMode.TOWER_FIX + 0.3)
	check(not tower.down and tower.hp > 0.0, "Der Spieler richtet ihn wieder auf")
	m.core.hp = 0.0
	advance(0.2)
	check(game.mode == "end" and m.failed and m.title(false) == "REAKTOR ZERSTÖRT", "Ohne Reaktor ist der Einsatz vorbei")
	m = setup("fortress")
	check(not m.failed and m.core.hp == m.core.max_hp, "Ein neuer Versuch beginnt von vorn")


func _salvage() -> void:
	var m := setup("salvage")
	for i in RunMode.PARTS:
		m.clock = RunMode.BEARING_TIME
		advance(STEP * 2)
		check(m._open().size() == 1, "Bauteil %d wird angepeilt" % (i + 1))
		stand(m._open()[0].pos, RunMode.PART_HOLD + 0.4)
		check(m.count == i + 1, "Bauteil %d ist geborgen" % (i + 1))
	advance(STEP * 3)
	check(m.stage == 1 and m.spots[-1].what == "pad", "Das Schiff kommt")
	advance(5.4)
	check(game.boss_spawned, "Der Boss bewacht die Landezone")
	for enemy in game.enemies:
		enemy.hp = 0
	advance(STEP * 2)
	check(game.mode == "playing" and not game.won, "Der tote Boss beendet die Bergung nicht")
	stand(m.spots[-1].pos, RunMode.PAD_HOLD + 0.5)
	check(m.stage == 2, "Alles ist an Bord")
	advance(2.5)
	check(game.mode == "end" and game.won, "Der Abflug ist der Sieg")
	check(game.progress.stats["mode_salvage"] == 1, "Der Sieg zählt für den Modus")
	check(not game.panel.find_children("*", "Button", true, false).any(func(b): return b.has_meta("go_endless")), "Nach dem Abflug geht es nicht weiter")


func _convoy() -> void:
	var m := setup("convoy")
	check(m.path[0].x < -1400.0 and m.path[-1].x > 1400.0 and m.length > 2900.0, "Der Weg führt quer über die Karte")
	stand(m.core.pos + Vector2(0, 150), 2.0)
	check(m.gone > 30.0, "Der Transporter fährt")
	var was: float = m.gone
	stand(m.core.pos + Vector2(900, 0), 1.0)
	check(m.gone == was, "Allein fährt er nicht")
	for i in RunMode.BLOCKS.size():
		m.gone = RunMode.BLOCKS[i] * m.length - 150.0
		m.core.pos = m._along(m.gone)
		stand(m._along(m.gone) + Vector2(0, 120), 0.3)
		was = m.gone
		stand(m.core.pos + Vector2(0, 160), 0.6)
		check(m.gone == was, "Sperre %d hält ihn auf" % i)
		if i == 3:
			check(game.boss_spawned, "An der letzten Sperre wartet der Boss")
		stand(m.spots[i].pos, RunMode.BLOCK_HOLD + 0.5)
		check(m.spots[i].done, "Sperre %d ist geräumt" % i)
	m.gone = m.length - 5.0
	m.core.pos = m._along(m.gone)
	stand(m._along(m.gone) + Vector2(0, 120), 1.0)
	check(game.mode == "end" and game.won, "Die Ankunft ist der Sieg")
	m = setup("convoy")
	m.core.hp = -60.0
	advance(0.2)
	check(game.mode == "end" and not game.won, "Ohne Transporter verloren")


func _scrapyard() -> void:
	var m := setup("scrapyard")
	check(game.pilot.on_foot() and m.spots.size() == 6, "Zu Fuß, sechs Fundstellen")
	for piece: String in ["legs", "reactor", "cockpit", "gun"]:
		var spot: Dictionary = m._open().filter(func(s): return s.what == piece)[0]
		stand(spot.pos, RunMode.FIND_HOLD + 0.3)
		check(m.carrying == piece, "%s aufgenommen" % piece)
		stand(m.frame + Vector2(0, 80), RunMode.WELD_TIME + 0.3)
	check(m.stage == 1 and game.pilot.phase == PilotRun.SEATED, "Der Mech ist fertig und besetzt")
	check(game.state.level(m.gun) == 3, "Er trägt die gefundene Waffe")
	check(game.boss_at > game.elapsed + 100.0 and is_finite(game.boss_at), "Jetzt läuft die Zeit bis zum Boss")
	advance(1.0)
	check(game.progress.worn.is_empty(), "Es ist der eigene Mech")


func _others() -> void:
	setup("")
	check(not game.mission.active() and game.boss_at == RunSimulation.BOSS_AT, "Der klassische Einsatz bleibt, wie er war")
	setup("boss_rush")
	check(game.boss_rush and game.mission.id == "boss_rush", "Boss-Rush über die Auswahl")
	setup("foot")
	check(game.foot_start and game.pilot.on_foot(), "Einsatz zu Fuß über die Auswahl")
	for id: String in RunMode.IDS:
		check(not RunMode.info(id).text.is_empty() and ModeScreen.picture(id) != null, "%s hat Text und Bild" % id)


func _choice() -> void:
	game.show_mutations()
	var opener: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("mode_choice"))
	opener[0].pressed.emit()
	check(game.mode == "modes", "Die Auswahl öffnet sich")
	var cards: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("run_mode"))
	check(cards.size() == RunMode.IDS.size(), "Eine Karte je Einsatzart")
	cards[3].pressed.emit()
	check(game.mode == "mutations" and game.progress.selected_mode == "convoy", "Die Wahl gilt")
	game.progress.save("user://test_mode.cfg")
	var loaded := ProgressState.new()
	loaded.load_from("user://test_mode.cfg")
	check(loaded.selected_mode == "convoy", "Die Wahl wird gespeichert")
	var start: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("start"))
	start[0].pressed.emit()
	check(game.mode == "playing" and game.mission.id == "convoy", "Der Start führt in den gewählten Einsatz")
