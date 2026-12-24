extends SceneTree
# The ruined city: layout, trampling, enemies walking around houses, bosses walking through.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func houses_of(city: CityBlocks) -> int:
	return city.houses.filter(func(h): return not h.type.begins_with("car")).size()

func run() -> void:
	# The footprints in the simulation are those of the models.
	for type: String in CityBlocks.TYPES:
		var box := ComicLook.mesh(type).get_aabb()
		var size: Vector2 = CityBlocks.TYPES[type]
		# Loose bricks may lie around the walls, up to 65 cm on each side.
		var extra := Vector2(box.size.x, box.size.z) - size
		check(minf(extra.x, extra.y) > -0.1 and maxf(extra.x, extra.y) < 1.3, "Grundfläche passt zum Modell: %s %s" % [type, box.size])
	check(CityBlocks.HOUSES.size() == 5, "fünf Haustypen")

	# Many layouts, always playable.
	for s in 25:
		var city := CityBlocks.new()
		city.build(s)
		check(houses_of(city) >= 30, "genug Häuser bei Seed %d: %d" % [s, houses_of(city)])
		check(city.near(Vector2.ZERO) < 0, "Start ist frei")
		var per_type := {}
		for i in city.houses.size():
			var a: Dictionary = city.houses[i]
			per_type[a.type] = per_type.get(a.type, 0) + 1
			check(absf(a.pos.x) + a.half.x <= 1760 and absf(a.pos.y) + a.half.y <= 1160, "Haus liegt im Spielfeld")
			for j in i:
				check(not a.rect_m.intersects(city.houses[j].rect_m), "Häuser überschneiden sich nicht")
		for type in per_type:
			check(per_type[type] <= 40, "Zeichenvorrat reicht: " + type)
	var again := CityBlocks.new()
	again.build(3)
	var twin := CityBlocks.new()
	twin.build(3)
	check(again.houses == twin.houses, "gleicher Seed, gleiche Stadt")

	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()
	check(game.progress.selected_arena == "ruins", "die Ruinenstadt ist die Standardarena")
	game.start_game()
	check(game.city.active() and game.world_3d.applied_arena_id == "ruins", "Stadt steht")
	check(not game.world_3d.get_node("ArenaFloor").visible and game.world_3d.city_view.visible, "Halle weicht der Stadt")

	# The mech runs over a house.
	var id := 0
	while game.city.houses[id].type.begins_with("car"):
		id += 1
	var house: Dictionary = game.city.houses[id]
	var beside: Vector2 = house.pos + Vector2(house.half.x + 50.0, 0)
	var victim: Dictionary = game.make_enemy(0, beside)
	var hp: float = victim.hp
	game.enemies.append(victim)
	check(game.city.trample(game, house.pos + Vector2(house.half.x + 45.0, 0), CityBlocks.MECH_REACH, true) == 0 and house.standing, "vorbeilaufen schadet nicht")
	game.city.trample(game, house.pos + Vector2(house.half.x + 20.0, 0), CityBlocks.MECH_REACH, true)
	check(not house.standing and game.city.destroyed == 1, "Berühren reißt das Haus ein")
	check(game.crystals.size() == 2, "im Haus lagen zwei Kristalle")
	check(victim.hp < hp, "Trümmer treffen Gegner daneben")
	check(game.city.near(house.pos) < 0, "der Weg ist danach frei")
	check(game.city.drag(0.01) < 1.0, "der Durchbruch bremst")
	check(is_equal_approx(game.city.drag(1.0), 1.0) or is_equal_approx(game.city.drag(0.0), 1.0), "aber nur kurz")
	game.city.trample(game, house.pos, CityBlocks.MECH_REACH, true)
	check(game.city.destroyed == 1, "ein Haus fällt nur einmal")
	game.world_3d.camera_center = Vector3(house.pos.x / 50.0, 0, house.pos.y / 50.0)
	game.world_3d.city_view.update(game.city, house.pos / 50.0, 0.5)
	check(game.world_3d.city_view.falling == [id] and game.city.fallen.is_empty(), "der Einsturz wird gezeigt")
	for i in 10:
		game.world_3d.city_view.update(game.city, house.pos / 50.0, 0.5)
	check(game.world_3d.city_view.falling.is_empty() and game.world_3d.city_view.clocks[id] == CityRuins3D.SETTLED, "der Schutt bleibt liegen")

	# The swarm walks around, never through and never gets stuck.
	id += 1
	while game.city.houses[id].type.begins_with("car"):
		id += 1
	house = game.city.houses[id]
	for angle in 16:
		var out := Vector2.from_angle(TAU * angle / 16.0)
		var walker: Dictionary = game.make_enemy(0, house.pos + out * 170.0)
		var goal: Vector2 = house.pos - out * 170.0
		var inside := false
		var arrived := false
		for step in 900:
			walker.pos += (goal - walker.pos).normalized() * walker.speed * 0.016
			game.city.steer(walker, goal, 0.016)
			if CityBlocks.gap_to(house, walker.pos) <= 0.0:
				inside = true
			if walker.pos.distance_to(goal) < 45.0:
				arrived = true
				break
		check(arrived, "Gegner findet um das Haus herum (Richtung %d)" % angle)
		check(not inside, "Gegner läuft nicht durch Wände (Richtung %d)" % angle)

	# The hauler flees around a house, not back to the player.
	for angle in 8:
		var out := Vector2.from_angle(TAU * angle / 8.0)
		var hauler: Dictionary = game.make_enemy(EnemyTraits.HAULER, house.pos + out * 120.0)
		game.player = house.pos + out * 230.0
		game.enemies.assign([hauler])
		for step in 150:
			RunSimulation.update_enemies(game, 0.016)
		check(hauler.pos.distance_to(game.player) > 200.0, "Transporter flieht um das Haus (Richtung %d): %d" % [angle, hauler.pos.distance_to(game.player)])

	# A boss does not walk around.
	game.enemies.clear()
	var boss: Dictionary = game.make_enemy(3, house.pos)
	boss.erase("intro")
	boss.attack = 99.0
	game.enemies.append(boss)
	game.player = house.pos + Vector2(600, 0)
	var before: int = game.city.destroyed
	RunSimulation.update_enemies(game, 0.016)
	check(not house.standing and game.city.destroyed == before, "der Boss walzt Häuser nieder, ohne Beute für den Spieler")

	# Other arenas have no houses.
	game.progress.selected_arena = "foundry"
	game.start_game()
	check(not game.city.active() and game.world_3d.get_node("ArenaFloor").visible and not game.world_3d.city_view.visible, "in der Halle steht keine Stadt")
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	if not failed:
		print("Stadt-Tests bestanden")
	quit(1 if failed else 0)
