extends SceneTree
## Finds from golden crates change the rules they promise to change, and leaders behave like leaders.

const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node, finds := []) -> void:
	game.start_game()
	game.state.levels = {}
	game.enemies.clear()
	game.elapsed = 100.0
	game.spawn_clock = 100000.0
	game.next_elite_at = 100000.0
	game.boss_at = 100000.0
	game.events.next_at = 100000.0
	for id: String in finds:
		game.finds.take(game, id)


func foe(game: Node, at: Vector2, hull := 1000.0, kind := 0) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(kind, at)
	enemy.max_hp = hull
	enemy.hp = hull
	enemy.speed = 0.0
	game.enemies.append(enemy)
	return enemy


func run_tests() -> void:
	seed(7)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()
	catalogue(game)
	offers(game)
	rules(game)
	moves(game)
	leaders(game)
	lucky(game)
	saved(game)
	print("test_prototypes: ", "OK" if failures == 0 else "%d Fehler" % failures)
	quit(1 if failures > 0 else 0)


func catalogue(game: Node) -> void:
	check(Prototypes.IDS.size() == Prototypes.DEFS.size(), "Jeder Prototyp steht in Liste und Verzeichnis")
	for id: String in Prototypes.IDS:
		check(Prototypes.DEFS.has(id) and Prototypes.KINDS.has(Prototypes.DEFS[id].kind) and Prototypes.DEFS[id].text.length() <= 74, "%s ist vollständig und kurz genug" % id)
	for tab in ["prototypen", "waffen", "ziele"]:
		ArchiveScreen.show(game, tab)
	ArchiveScreen.show(game, "prototypen")
	check(game.panel.find_children("*", "Panel", true, false).filter(func(p): return p.has_meta("find")).size() == Prototypes.IDS.size(), "Das Archiv zeigt alle")


func offers(game: Node) -> void:
	setup(game)
	game.golden.append(game.player)
	WeaponLogic.update_pickups(game, STEP)
	check(game.golden.is_empty() and game.mode == "upgrade" and game.upgrade_cards.size() == 3, "Eine Goldkiste bietet drei Prototypen")
	var before: Array = game.finds.offer.duplicate()
	PrototypeScreen.reroll(game)
	check(game.finds.offer.size() == 3 and game.finds.offer != before, "Neuwurf bringt andere")
	var picked: String = game.finds.offer[1]
	game.upgrade_cards[1].pressed.emit()
	check(game.finds.owned == [picked] and game.mode == "playing", "Gewählt ist gewählt, der Kampf geht weiter")
	check(picked in game.progress.finds, "Das Archiv merkt ihn sich")
	check(game.find_bar.find_children("*", "", true, false).filter(func(n): return n.has_meta("find") and not n.is_queued_for_deletion()).size() == 1, "Er hängt im HUD")
	# Nothing comes twice, and an empty shelf still pays.
	for i in 40:
		if game.finds.roll().is_empty():
			break
		check(game.finds.offer.all(func(id): return id not in game.finds.owned), "Kein Prototyp kommt doppelt")
		game.finds.take(game, game.finds.offer[0])
	check(game.finds.owned.size() == Prototypes.IDS.size(), "Alle lassen sich finden")
	var scrap: int = game.total_scrap
	game.open_golden()
	check(game.total_scrap == scrap + Prototypes.EMPTY_SCRAP and game.mode == "playing", "Danach gibt es Schrott")
	# The same run offers the same finds.
	var a := Prototypes.new(99)
	var b := Prototypes.new(99)
	check(a.roll() == b.roll(), "Der Tageseinsatz bietet allen dasselbe")
	# All of it fits the screens that list it.
	game.update_hud()
	game.show_pause()
	game.resume_game()


func hurt(game: Node, enemy: Dictionary, amount := 100.0) -> float:
	var before: float = enemy.hp
	DamageReport.hit(game, enemy, amount, "minigun")
	return before - enemy.hp


func rules(game: Node) -> void:
	setup(game, ["first", "mercy"])
	var target := foe(game, Vector2(300, 0))
	check(absf(hurt(game, target) - 160.0) < 0.1, "Erstschlag trifft Unversehrte härter")
	check(absf(hurt(game, target) - 100.0) < 0.1, "Danach gilt der normale Schaden")
	target.hp = 250.0
	hurt(game, target)
	check(target.hp == 0.0, "Gnadenschuss beendet es")
	var boss := foe(game, Vector2(600, 0), 1000.0, CameraFeedback.BOSS_KINDS[0])
	boss.hp = 250.0
	hurt(game, boss)
	check(boss.hp > 149.9 and boss.hp < 250.0, "Bosse halten durch")

	setup(game)
	var hull: float = game.max_hp()
	var strength: float = game.progress.damage_multiplier()
	game.finds.take(game, "glass")
	WeaponLogic.update_player_fire(game, STEP)
	check(absf(game.max_hp() - hull * 0.7) < 0.1 and game.hp <= game.max_hp() and game.progress.damage_multiplier() > strength * 1.4, "Glaskanone tauscht Hülle gegen Schaden")

	setup(game, ["emergency", "collector", "stance"])
	game.hp = game.max_hp()
	check(is_zero_approx(game.finds.boost(game)), "Ohne Grund kein Bonus")
	game.hp = game.max_hp() * 0.5
	game.state.upgrade("minigun")
	check(absf(game.finds.boost(game) - 0.34) < 0.001, "Notstrom und Waffennarr zählen zusammen")
	for i in 40:
		game.finds.update(game, STEP)
	check(absf(game.finds.boost(game) - 0.74) < 0.001, "Stellung lohnt das Stehenbleiben")
	game.move_dir = Vector2.RIGHT
	game.finds.update(game, STEP)
	check(absf(game.finds.boost(game) - 0.34) < 0.001, "Laufen beendet die Stellung")

	setup(game, ["wind"])
	game.finds.update(game, STEP)
	check(is_equal_approx(game.combo.rate(), 1.0), "Im Stehen kein Fahrtwind")
	game.move_dir = Vector2.RIGHT
	game.finds.update(game, STEP)
	check(is_equal_approx(game.combo.rate(), 1.25), "Fahrtwind beschleunigt")

	setup(game, ["eater"])
	game.hp = 50.0
	game.finds.update(game, STEP)
	game.kills += 25
	game.finds.update(game, STEP)
	check(absf(game.hp - 54.0) < 0.01, "25 Abschüsse heilen zweimal")
	game.progress.mutations.assign(["rust"])
	game.kills += 30
	game.finds.update(game, STEP)
	check(absf(game.hp - 54.0) < 0.01, "Rost verhindert Heilung")
	game.progress.mutations.clear()

	setup(game, ["shard"])
	var near := foe(game, Vector2(400, 0))
	for i in 60:
		game.finds.killed({"pos": Vector2(380, 0), "kind": 0})
	game.finds.update(game, STEP)
	check(near.hp < 1000.0 and near.hp > 0.0, "Splitterkern trifft Nachbarn")

	setup(game, ["rod"])
	var struck: Array = []
	for i in 6:
		struck.append(foe(game, Vector2(120 + i * 60, 0)))
	for i in 160:
		game.finds.update(game, STEP)
	check(struck.filter(func(e): return e.hp < 1000.0).size() == 4, "Der Blitz springt durch vier Gegner")

	setup(game, ["frost"])
	var cold := foe(game, Vector2(200, 0), 1e9)
	var frozen := 0
	for i in 400:
		game.elapsed += 0.4
		cold.erase("chill")
		hurt(game, cold)
		frozen += int(cold.has("chill"))
	check(frozen > 25 and frozen < 80, "Etwa jeder achte Treffer kühlt (%d von 400)" % frozen)

	setup(game, ["harvest"])
	var close := foe(game, Vector2(100, 0))
	game.finds.collected(game, 14)
	check(close.hp == 1000.0, "Noch nicht genug gesammelt")
	game.finds.collected(game, 1)
	check(close.hp < 1000.0, "Die Ernte schlägt aus")

	setup(game, ["heart"])
	game.hp = 0.0
	RunSimulation.update_boss_bar_and_end(game)
	check(game.hp > 0.0 and not game.pilot.falling() and game.finds.spent("heart"), "Das zweite Herz schlägt")
	game.pilot.safe = 0.0
	game.hp = 0.0
	RunSimulation.update_boss_bar_and_end(game)
	check(game.pilot.falling(), "Aber nur einmal")

	setup(game, ["heat"])
	game.combo.add_heat(game, 1.0)
	check(absf(game.combo.full - ComboMeter.OVERHEAT_TIME - 3.0) < 0.01, "Hitzestau hält länger")


func moves(game: Node) -> void:
	setup(game)
	check(game.dash.try_start(Vector2.RIGHT) and not game.dash.try_start(Vector2.RIGHT), "Ohne Fund nur ein Schub")
	setup(game, ["double"])
	game.dash.cooldown = 2.0
	check(game.dash.try_start(Vector2.RIGHT), "Erster Schub")
	check(not game.dash.try_start(Vector2.RIGHT), "Nicht mitten im Schub")
	for i in 20:
		game.dash.step(STEP)
	check(game.dash.charge() == 1.0 and game.dash.try_start(Vector2.LEFT), "Zweiter Schub sofort danach")
	for i in 20:
		game.dash.step(STEP)
	check(not game.dash.try_start(Vector2.LEFT), "Kein dritter")
	for i in 60 * 5:
		game.dash.step(STEP)
	check(game.dash.spare == 1 and game.dash.cooldown_left == 0.0, "Beide laden wieder auf")

	setup(game, ["trail", "warp", "anvil"])
	game.move_dir = Vector2.RIGHT
	check(game.try_dash() and game.special.mines.size() == 3, "Minen liegen hinter dem Schub")
	game.weapons.damage(game, 10.0)
	check(game.finds.foe_pace() < 0.5, "Knapp ausgewichen: die Gegner stehen fast")
	for i in 60 * 3:
		game.finds.update(game, STEP)
	check(game.finds.foe_pace() == 1.0, "Danach laufen sie wieder")
	game.special.mines.clear()
	var far := foe(game, game.player + Vector2(Stomp.RADIUS * 1.2, 0))
	Stomp.land(game)
	check(far.hp < 1000.0, "Der Amboss reicht weiter")


func leaders(game: Node) -> void:
	setup(game)
	var kinds := {}
	var champions := Champions.new(3)
	var turns := []
	for i in 40:
		var id := champions.next()
		turns.append(id != "")
		if id != "":
			kinds[id] = true
	check(turns[0] == false and turns[1] == true and turns.count(true) == 20, "Jede zweite Elite ist ein Anführer")
	check(kinds.size() == Champions.IDS.size(), "Alle Arten kommen vor")

	# From the clock to the crate.
	setup(game)
	game.champions.seen = 1
	game.next_elite_at = game.elapsed
	game.spawn_clock = 0.0
	RunSimulation.spawn_waves(game, STEP)
	game.champions.update(game, STEP)
	check(game.champions.alive.size() == 1 and RunBanner.showing(game), "Der Anführer kommt mit Ansage")
	var leader: Dictionary = game.champions.alive[0]
	leader.hp = 0.0
	RunSimulation.process_deaths(game)
	check(game.golden.size() == 1 and game.crates.is_empty(), "Er trägt eine Goldkiste")

	setup(game)
	var warden := Champions.make(game, "warden", Vector2(400, 0))
	game.enemies.append(warden)
	var kept := foe(game, Vector2(450, 0))
	var free := foe(game, Vector2(900, 0))
	game.champions.update(game, STEP)
	check(absf(hurt(game, kept) - 40.0) < 0.1 and absf(hurt(game, free) - 100.0) < 0.1 and hurt(game, warden, 10.0) > 9.9, "Der Schildherr schützt die anderen, nicht sich")

	setup(game)
	game.enemies.append(Champions.make(game, "driver", Vector2(400, 0)))
	game.champions.update(game, STEP)
	check(game.champions.haste(Vector2(500, 0)) > 1.3 and game.champions.haste(Vector2(900, 0)) == 1.0, "Der Einpeitscher treibt nur seine Umgebung")

	setup(game)
	var patcher := Champions.make(game, "patcher", Vector2(400, 0))
	game.enemies.append(patcher)
	patcher.hp = patcher.max_hp * 0.5
	for i in 60:
		game.champions.update(game, STEP)
	check(patcher.hp > patcher.max_hp * 0.52, "Das Flickwerk heilt in Ruhe")
	hurt(game, patcher, 5.0)
	var held: float = patcher.hp
	for i in 60:
		game.champions.update(game, STEP)
	check(absf(patcher.hp - held) < 0.01, "Unter Beschuss heilt es nicht")

	setup(game)
	var quaker := Champions.make(game, "quaker", Vector2(120, 0))
	game.enemies.append(quaker)
	game.hp = game.max_hp()
	var warned := false
	for i in 60 * 4:
		game.champions.update(game, STEP)
		warned = warned or quaker.has("warn")
		if quaker.has("warn"):
			check(game.hp == game.max_hp(), "Erst die Warnung, dann der Schlag")
	check(warned and game.hp < game.max_hp(), "Der Bebenläufer trifft nach der Warnung")

	setup(game)
	var splitter := Champions.make(game, "splitter", Vector2(400, 0))
	splitter.hp = 0.0
	game.enemies.append(splitter)
	RunSimulation.process_deaths(game)
	RunSimulation.update_enemies(game, STEP)
	check(game.enemies.size() == Champions.PIECES, "Der Spalter zerfällt")


func lucky(game: Node) -> void:
	setup(game)
	game.state.upgrade("minigun")
	var hits := 0
	for i in 500:
		game.finds.roll_lucky(game.state, ["minigun", "rocket", "armor"])
		hits += game.finds.lucky.size()
	check(hits > 110 and hits < 250, "Glückstreffer bleiben selten (%d von 1500)" % hits)
	game.state.levels["minigun"] = 4
	for i in 50:
		game.finds.roll_lucky(game.state, ["minigun"])
		check(game.finds.lucky.is_empty(), "Über Stufe 5 hinaus gibt es nichts")
	# A crate improves something that is mounted.
	setup(game)
	game.state.levels = {"minigun": 2}
	game.open_crate()
	check(game.state.level("minigun") == 3 and game.total_scrap == 15, "Eine Kiste verbessert ein Modul")
	for id: String in ["rocket", "minigun", "saw", "mortar"]:
		var card := UpgradeScreen._card(game, id, UpgradeScreen.CARD_SIZE)
		check(card.find_children("*", "Label", true, false).any(func(l): return l.text == "WAFFE"), "%s steht als Waffe auf der Karte" % id)
		card.free()


func saved(game: Node) -> void:
	var path := "user://test_prototypes.cfg"
	var out := ProgressState.new()
	out.finds.assign(["heart", "luck"])
	out.stats["champions"] = 7
	out.save(path)
	var back := ProgressState.new()
	back.load_from(path)
	check(Array(back.finds) == ["heart", "luck"] and int(back.stats.champions) == 7, "Funde bleiben gespeichert")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
