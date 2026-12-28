extends SceneTree
# The danger of each arena: announced first, hurts both sides, and ends.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

var game: Node

func begin(arena: String) -> ArenaHazards:
	game.progress.selected_arena = arena
	game.start_game()
	game.enemies.clear()
	game.banner = {}
	game.hazards.wait = 0.0
	game.hazards.update(game, 0.01)
	return game.hazards

func foe(at: Vector2, hp := 40.0) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(0, at)
	enemy.hp = hp
	enemy.max_hp = hp
	game.enemies.append(enemy)
	return enemy

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.progress = ProgressState.new()
	for arena: String in ArenaCatalog.ARENA_IDS:
		check(ArenaHazards.KINDS.has(ArenaCatalog.site(arena)), arena + " hat eine Gefahr")

	# Freight train
	var hazards := begin("rainyard")
	check(hazards.kind() == "train" and hazards.warned() and not hazards.running(), "Zug wird angekündigt")
	var on_track := foe(Vector2(400, hazards.track))
	var aside := foe(Vector2(400, hazards.track + ArenaHazards.TRAIN_HALF + 150.0))
	game.player = Vector2(0, hazards.track)
	var full: float = game.hp
	hazards.update(game, 1.0)
	check(on_track.hp == 40.0 and game.hp == full, "während der Warnung passiert nichts")
	var lowest := full
	for i in 1200:
		hazards.update(game, 0.016)
		game.world_3d.hazards_view.update(game, 0.016)
		lowest = minf(lowest, game.hp)
		if not hazards.warned():
			break
	check(on_track.hp <= 0.0 and aside.hp == 40.0, "Zug trifft nur die Gleise")
	check(lowest < full and lowest >= full - ArenaHazards.TRAIN_DAMAGE - 0.1, "Zug trifft den Mech genau einmal")
	check(absf(game.player.y - hazards.track) >= ArenaHazards.TRAIN_HALF, "Mech wird von den Gleisen geworfen")
	check(not hazards.warned() and hazards.wait > 30.0, "danach ist Ruhe")

	# Molten metal
	hazards = begin("foundry")
	check(hazards.kind() == "metal" and hazards.pools.size() == ArenaHazards.POURS, "Metall fällt an sechs Stellen")
	var spot: Vector2 = hazards.pools[1].pos
	var burning := foe(spot, 4000.0)
	game.player = Vector2(-1500, -1000) if spot.x > -1000.0 else Vector2(1500, 1000)
	full = game.hp
	for i in 1200:
		hazards.update(game, 0.016)
		game.world_3d.hazards_view.update(game, 0.016)
		if hazards.time < ArenaHazards.POUR_WARN - 0.05:
			check(burning.hp == 4000.0, "Metall wird vorher angezeigt")
		if not hazards.warned():
			break
	check(burning.hp < 4000.0 and burning.died_of == "burn", "Metall verbrennt Gegner")
	check(game.hp == full, "wer draußen steht, bleibt heil")
	check(hazards.pools.is_empty(), "Metall erkaltet")

	# Sandstorm
	hazards = begin("ruins")
	var blown := foe(Vector2(300, 0))
	game.player = Vector2.ZERO
	var slowest := 1.0
	for i in 1500:
		hazards.update(game, 0.016)
		game.world_3d.hazards_view.update(game, 0.016)
		slowest = minf(slowest, hazards.drag())
		if not hazards.warned():
			break
	check((blown.pos - Vector2(300, 0)).dot(hazards.wind) > 200.0, "Wind schiebt den Schwarm")
	check(game.player.dot(hazards.wind) > 100.0, "Wind schiebt den Mech")
	check(is_equal_approx(slowest, ArenaHazards.STORM_SLOW), "Schwarm wird langsamer")
	for i in 200:
		hazards.update(game, 0.016)
	check(hazards.haze == 0.0 and is_equal_approx(hazards.drag(), 1.0), "Sand legt sich wieder")

	# Blizzard
	hazards = begin("icewaste")
	var frozen := foe(Vector2(300, 0))
	slowest = 1.0
	var mech_slowest := 1.0
	for i in 1500:
		hazards.update(game, 0.016)
		game.world_3d.hazards_view.update(game, 0.016)
		slowest = minf(slowest, hazards.drag())
		mech_slowest = minf(mech_slowest, hazards.mech_drag())
		if not hazards.warned():
			break
	check(slowest < mech_slowest and mech_slowest < 1.0 and frozen.hp == 40.0, "Kälte bremst beide, den Schwarm mehr")
	check(hazards.grip() < 1.0, "auf dem Eis rutscht der Mech")
	begin("ruins")
	check(game.hazards.grip() == 1.0, "anderswo nicht")

	# Bombs
	hazards = begin("base")
	check(hazards.pools.size() == ArenaHazards.BOMBS and not hazards.running(), "Bomben werden angekündigt")
	var below := foe(hazards.pools[7].pos)
	game.player = hazards.pools[7].pos
	full = game.hp
	for i in 80:
		hazards.update(game, 0.016)
	check(game.hp == full, "erst die Warnung")
	for i in 400:
		if not hazards.warned():
			break
		hazards.update(game, 0.016)
	check(below.hp <= 0.0 and game.hp < full and not hazards.warned(), "Bomben treffen beide Seiten")

	# Gas
	hazards = begin("reactor")
	var choking := foe(hazards.pools[1].pos, 4000.0)
	game.player = hazards.pools[0].pos
	full = game.hp
	for i in 320:
		hazards.update(game, 0.016)
		game.world_3d.hazards_view.update(game, 0.016)
	check(choking.hp < 4000.0 and game.hp < full, "Strahlung schadet beiden")
	for i in 900:
		if not hazards.warned():
			break
		hazards.update(game, 0.016)
	check(not hazards.warned(), "die Wolken verziehen sich")

	# Cutting beam: the dash goes through it.
	for jump: bool in [false, true]:
		hazards = begin("factory")
		game.player = Vector2.ZERO
		hazards.beam_mid = 0.0
		hazards.beam = -hazards.way * ArenaHazards.BEAM_FROM
		var cut := foe(Vector2(100, 0), 4000.0)
		full = game.hp
		var hits := 0
		for i in 1300:
			game.dash.time_left = 0.2 if jump else 0.0
			var was: float = cut.hp
			hazards.update(game, 0.016)
			game.world_3d.hazards_view.update(game, 0.016)
			if cut.hp < was:
				hits += 1
			if not hazards.warned():
				break
		check(hits == 2 and not hazards.warned(), "der Strahl fährt hin und zurück")
		check((game.hp == full) == jump, "mit Schub unversehrt, ohne nicht")

	# Scrap that gets up again
	hazards = begin("graveyard")
	game.elapsed = 130.0
	for i in 300:
		if not hazards.warned():
			break
		hazards.update(game, 0.016)
	check(game.enemies.size() == ArenaHazards.GRAVES * ArenaHazards.RISEN and not hazards.warned(), "aus jedem Haufen steigen Gegner")

	for arena: String in ArenaCatalog.ARENA_IDS:
		game.progress.selected_arena = arena
		game.start_game()
		check(game.city.houses.size() > 25, arena + " ist gefüllt: %d" % game.city.houses.size())
		check(game.city.houses.all(func(h): return ComicLook.mesh(h.type) != null), arena + " hat alle Modelle")
		check(load("res://assets/ui/arena_%s.webp" % arena) != null, arena + " hat ein Bild")

	# On-foot pilot pushed by sandstorm must never end up inside a standing house.
	hazards = begin("ruins")
	var house: Dictionary = game.city.houses.filter(func(h): return h.standing)[0]
	game.pilot.phase = PilotRun.FOOT
	game.player = house.pos - Vector2(house.half.x + 19.0, 0.0)
	hazards.phase = "on"
	hazards.time = 0.0
	hazards.haze = 1.0
	hazards.wind = Vector2.RIGHT
	for i in 120:
		hazards.update(game, 0.016)
	check(CityBlocks.gap_to(house, game.player) >= 16.5, "Sandsturm drückt Pilot zu Fuß nicht in Häuser")
	quit(1 if failed else 0)
