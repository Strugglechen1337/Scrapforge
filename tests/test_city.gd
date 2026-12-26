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
	for s in 45:
		var city := CityBlocks.new()
		city.build(s, ["ruins", "yard", "hall"][s % 3])
		check(houses_of(city) >= 30, "genug Hindernisse bei Seed %d: %d" % [s, houses_of(city)])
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
	seed(11)  # start_game() draws the city from the global generator
	game.start_game()
	check(game.city.active() and game.world_3d.applied_arena_id == "ruins", "Stadt steht")
	check(game.world_3d.city_view.visible and game.world_3d.city_view.site == "ruins", "die Stadt wird gezeigt")

	# The mech runs over a house.
	var id := lone_house(game.city)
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

	# The swarm walks around, never through and never gets stuck. Narrow gaps between
	# two houses are the hard part, so this walks through whole cities.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lost := 0
	var walls := 0
	for number in 30:
		var city := CityBlocks.new()
		city.build(2070 + number, ["ruins", "yard", "hall"][number % 3])
		for walk in 40:
			var goal := free_spot(city, rng)
			var walker := {"pos": free_spot(city, rng), "speed": 90.0}
			var arrived := false
			for step in roundi(walker.pos.distance_to(goal) * 2.0 / 1.8) + 200:
				walker.pos += (goal - walker.pos).normalized() * 1.8
				city.steer(walker, goal, 0.02)
				if walker.pos.distance_to(goal) < 45.0:
					arrived = true
					break
			lost += 0 if arrived else 1
			walls += 1 if city.houses.any(func(h: Dictionary) -> bool: return CityBlocks.gap_to(h, walker.pos) <= 0.0) else 0
	# Spots between two houses where enemies once stood still for good.
	for spot: Array in [[4022, Vector2(-325, -368), Vector2(-178, -5)], [2090, Vector2(921, -211), Vector2(1091, -273)], [3058, Vector2(926, -258), Vector2(852, -77)], [4043, Vector2(-926, -750), Vector2(-1140, -834)]]:
		var narrow := CityBlocks.new()
		narrow.build(spot[0])
		var walker := {"pos": spot[1], "speed": 90.0}
		for step in 600:
			walker.pos += (spot[2] - walker.pos).normalized() * 1.8
			narrow.steer(walker, spot[2], 0.02)
			if walker.pos.distance_to(spot[2]) < 45.0:
				break
		check(walker.pos.distance_to(spot[2]) < 45.0, "Engstelle in Stadt %d ist passierbar" % spot[0])
	check(lost == 0, "Gegner finden um Häuser herum (%d hängen fest)" % lost)
	check(walls == 0, "Gegner stehen nicht in Wänden (%d)" % walls)

	# Two houses share the cells between them; when one falls, the other keeps its wall.
	var pair := CityBlocks.new()
	pair.build(4022)
	pair.collapse(game, 14, pair.houses[14].pos, false)
	var edge: Vector2 = pair.houses[13].pos - Vector2(pair.houses[13].half.x + 5.0, 0)
	check(pair.near(edge) == 13, "das Nachbarhaus bleibt ein Hindernis")

	id = lone_house(game.city)
	house = game.city.houses[id]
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

	# Yard and hall bring their own obstacles; they fall the same way.
	for site: Array in [["foundry", "hall", "robot_arm"], ["rainyard", "yard", "crane"]]:
		game.progress.selected_arena = site[0]
		game.start_game()
		var view = game.world_3d.city_view
		check(view.site == site[1] and game.city.count(site[2]) > 0, "eigene Aufbauten: " + site[0])
		var first: int = range(game.city.houses.size()).filter(func(i: int) -> bool: return game.city.houses[i].type == site[2])[0]
		game.city.trample(game, game.city.houses[first].pos, CityBlocks.MECH_REACH, true)
		view.update(game.city, game.city.houses[first].pos / 50.0, 0.1)
		check(not game.city.houses[first].standing and first in view.falling, "auch hier geht alles kaputt: " + site[0])
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	if not failed:
		print("Stadt-Tests bestanden")
	quit(1 if failed else 0)


func free_spot(city: CityBlocks, rng: RandomNumberGenerator) -> Vector2:
	while true:
		var spot := Vector2(rng.randf_range(-1500.0, 1500.0), rng.randf_range(-1000.0, 1000.0))
		if city.houses.all(func(h: Dictionary) -> bool: return CityBlocks.gap_to(h, spot) > 30.0):
			return spot
	return Vector2.ZERO


## The standing house with the most room around it.
func lone_house(city: CityBlocks) -> int:
	var best := -1
	var best_room := -1.0
	for i in city.houses.size():
		var house: Dictionary = city.houses[i]
		if house.type.begins_with("car") or not house.standing:
			continue
		var room := INF
		for j in city.houses.size():
			if j != i and city.houses[j].standing:
				var gap: Vector2 = (city.houses[j].pos - house.pos).abs() - city.houses[j].half - house.half
				room = minf(room, gap.max(Vector2.ZERO).length())
		if room > best_room:
			best_room = room
			best = i
	return best
