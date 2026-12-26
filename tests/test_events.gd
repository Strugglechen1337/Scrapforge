extends SceneTree
## New enemy kinds and run events: rules, warnings, rewards.

const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node, at := 100.0) -> void:
	game.start_game()
	game.state.levels = {}
	game.enemies.clear()
	game.elapsed = at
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


func run_tests() -> void:
	seed(11)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# The tables know every kind.
	for kind in range(10):
		check(SwarmPhysics.KNOCK_SCALE.size() > kind and SwarmPhysics.BODY_RADIUS.size() > kind and EnemySwarm3D.SIZES.size() > kind and EnemySwarm3D.MODEL.size() > kind, "Gegnerart %d ist vollständig" % kind)

	# Rammer: announces the lane, hits whoever stays, misses whoever steps aside.
	setup(game)
	var rammer := add(game, EnemyTraits.RAMMER, Vector2(250, 0))
	advance(game, 0.1)
	check(rammer.get("phase", "") == "windup", "Rammer kündigt an")
	check(game.world_3d.markers.used >= 1, "Rammbahn ist am Boden zu sehen")
	check(game.hp == game.max_hp(), "Ankündigung schadet nicht")
	advance(game, 1.2)
	check(absf(game.hp - game.max_hp() + EnemyTraits.RAM_DAMAGE * Difficulty.bite(game)) < 0.2, "Rammstoß trifft genau einmal")
	setup(game)
	add(game, EnemyTraits.RAMMER, Vector2(250, 0))
	advance(game, EnemyTraits.RAM_WINDUP - 0.2)
	game.player += Vector2(0, 90)
	advance(game, 0.9)
	check(game.hp == game.max_hp(), "Zur Seite treten rettet vor dem Rammstoß")

	# Bomber: the fuse hurts the player, an early kill only hurts the swarm and chains.
	setup(game)
	add(game, EnemyTraits.BOMBER, Vector2(60, 0))
	advance(game, EnemyTraits.FUSE_TIME + 0.1)
	check(absf(game.hp - game.max_hp() + EnemyTraits.BLAST_DAMAGE * Difficulty.bite(game)) < 0.2, "Zündung trifft den Spieler")
	check(game.enemies.is_empty() and game.kills == 1, "Sprengläufer ist nach der Zündung weg")
	setup(game)
	var first := add(game, EnemyTraits.BOMBER, Vector2(200, 0))
	add(game, EnemyTraits.BOMBER, Vector2(270, 0))
	add(game, 0, Vector2(340, 0))
	var far := add(game, 0, Vector2(600, 0))
	first.hp = 0.0
	game.kills = 0
	RunSimulation.process_deaths(game)
	check(game.kills == 3 and game.enemies.size() == 1 and is_same(game.enemies[0], far), "Kettenreaktion räumt genau die Nachbarn ab")
	check(game.hp == game.max_hp(), "Früh zerstörte Sprengläufer schaden dem Spieler nicht")

	# Bearer: the plate stops frontal hits, not explosions or hits from behind.
	setup(game)
	var bearer := add(game, EnemyTraits.BEARER, Vector2(200, 0))
	bearer["heading"] = Vector2.LEFT
	check(is_equal_approx(EnemyTraits.guard(bearer, Vector2.ZERO), EnemyTraits.SHIELD_FACTOR), "Schild deckt die Front")
	check(EnemyTraits.guard(bearer, Vector2(400, 0)) == 1.0 and EnemyTraits.guard(bearer, Vector2(200, 200)) == 1.0, "Seite und Rücken sind offen")
	var full: float = bearer.hp
	WeaponLogic.hit_enemy(game, {"pos": Vector2(180, 0), "vel": Vector2.RIGHT * 500.0, "damage": 20}, bearer)
	check(is_equal_approx(bearer.hp, full - 5.0), "Frontaler Treffer wird geviertelt")
	WeaponLogic.hit_enemy(game, {"pos": Vector2(180, 0), "vel": Vector2.RIGHT * 420.0, "damage": 20, "plasma": true, "splash_radius": 80.0}, bearer)
	check(is_equal_approx(bearer.hp, full - 25.0), "Explosion umgeht den Schild")

	# Special kinds appear one after another, not from the start.
	for i in 400:
		check(EnemyTraits.roll(20.0) == -1, "Keine Spezialgegner am Anfang")
	var seen := {}
	for i in 2000:
		seen[EnemyTraits.roll(200.0)] = true
	check(seen.size() == 4, "Später kommen alle drei Arten: %s" % [seen.keys()])

	setup(game)
	add(game, 0, Vector2(150, 0))
	var prey := add(game, EnemyTraits.HAULER, Vector2(0, 400))
	check(is_same(EnemyTraits.pick_target(game), prey), "Waffen zielen bevorzugt auf den Transporter")

	# Hauler: runs, stays inside, is announced, drops a crate; gone when time runs out.
	setup(game)
	game.events.start(game, "hauler")
	var hauler: Dictionary = game.enemies[0]
	var distance: float = hauler.pos.length()
	advance(game, 3.0)
	check(hauler.pos.length() > distance + 100.0, "Transporter flieht")
	check(game.event_panel.visible and game.event_title.text == "SCHROTT-TRANSPORTER", "Anzeige nennt das Ereignis")
	advance(game, 12.0)
	check(absf(hauler.pos.x) <= 1760.0 and absf(hauler.pos.y) <= 1160.0, "Transporter bleibt in der Arena")
	hauler.hp = 0.0
	advance(game, STEP * 2)
	check(game.events.success and game.crates.size() == 1 and Array(game.motes.kind).has(XpMotes.RING), "Zerstörter Transporter lässt Beute fallen")
	setup(game)
	game.events.start(game, "hauler")
	advance(game, RunEvents.INFO.hauler.time + 0.2)
	check(not game.events.active() and not game.events.success and game.enemies.is_empty() and game.crates.is_empty(), "Entkommener Transporter gibt nichts")

	# Ring: closes around the player, most of it has to fall.
	setup(game)
	game.events.start(game, "ring")
	var size: int = game.events.ring_size
	check(game.enemies.size() == size and size >= 14, "Ring umstellt den Spieler")
	game.enemies = game.enemies.slice(0, size - ceili(size * RunEvents.RING_SHARE))
	advance(game, STEP)
	check(game.events.success and game.crates.size() == 1, "Zerschlagener Ring gibt eine Kiste")

	# Zone: progress only inside.
	setup(game)
	game.events.start(game, "zone")
	advance(game, 1.0)
	check(game.events.progress == 0.0, "Außerhalb der Zone passiert nichts")
	game.player = game.events.target
	game.hp = 50.0
	advance(game, RunEvents.ZONE_HOLD * 0.5)
	check(absf(game.events.progress - 0.5) < 0.03, "Zone füllt sich gleichmäßig")
	check(game.world_3d.markers.cargo.visible, "Kiste steht in der Zone")
	advance(game, RunEvents.ZONE_HOLD * 0.5 + 0.1)
	check(game.events.success, "Gehaltene Zone gibt die Kiste frei")

	# Schedule: all three types before one repeats, nothing during the boss.
	setup(game, 0.0)
	game.events = RunEvents.new()
	var order := []
	for i in 6:
		game.elapsed = game.events.next_at
		game.events.update(game, STEP)
		order.append(game.events.type)
		game.events.finish(game, false, Vector2.INF)
		if game.elapsed + RunEvents.GAP > RunEvents.LAST_AT:
			break
	check(order.size() == 5, "Fünf Ereignisse vor dem Boss: %s" % [order])
	check(order.slice(0, 3).all(func(t): return order.slice(0, 3).count(t) == 1), "Kein Ereignis doppelt, bevor alle dran waren")
	game.events.start(game, "hauler")
	game.boss_spawned = true
	game.events.update(game, STEP)
	check(not game.events.active() and game.enemies.all(func(e): return e.kind != EnemyTraits.HAULER), "Der Boss beendet laufende Ereignisse")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Ereignis- und Gegner-Tests bestanden")
	quit(1 if failures > 0 else 0)
