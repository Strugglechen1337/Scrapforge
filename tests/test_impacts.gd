extends SceneTree
# Shots and blasts meet the surroundings: walls wear down in stages, missed rounds end in the ground,
# walls give cover, and the three cards can be thrown back twice per run.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func shot(pos: Vector2, vel: Vector2, extra := {}) -> Dictionary:
	var bullet := {"pos": pos, "y": 1.2, "vel": vel, "life": 2.0, "damage": 20.0}
	bullet.merge(extra, true)
	return bullet

func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()
	seed(11)
	game.start_game()
	var city: CityBlocks = game.city
	var id := -1
	for i in city.houses.size():
		if city.houses[i].type in ["house_a", "house_b", "house_d"]:
			id = i
			break
	var house: Dictionary = city.houses[id]
	var left: Vector2 = house.pos - Vector2(house.half.x + 30.0, 0)

	# Somebody behind the wall: the round goes through and leaves a hole.
	var target: Dictionary = game.make_enemy(0, house.pos + Vector2(house.half.x + 160.0, 0))
	target.hp = 9999.0
	game.enemies.append(target)
	game.bullets.append(shot(left, Vector2(560, 0)))
	for i in 12:
		WeaponLogic.update_bullets(game, 0.016)
	check(game.bullets.size() == 1 and not game.bullets[0].stray, "mit Ziel dahinter fliegt der Schuss durch die Wand")
	check(house.wear > 0.0 and house.stage == 1, "und beschädigt sie einmal")
	var once: float = house.wear
	for i in 30:
		WeaponLogic.update_bullets(game, 0.016)
	check(is_equal_approx(house.wear, once) and target.hp < 9999.0, "der Gegner dahinter wird getroffen, die Wand nur einmal")

	# Nobody there: the round ends in the wall, or in the ground.
	game.enemies.clear()
	game.bullets.assign([shot(left, Vector2(560, 0)), shot(Vector2.ZERO, Vector2(0, 5), {"y": 0.3})])
	for i in 30:
		WeaponLogic.update_bullets(game, 0.016)
	check(game.bullets.is_empty(), "Fehlschüsse enden an Wand und Boden")
	check(house.wear > once, "auch der Fehlschuss beschädigt das Haus")

	# Damage shows in stages, then the house falls. That never slows the mech down.
	var stages := [house.stage]
	var steps := 0
	while house.standing and steps < 200:
		steps += 1
		city.hurt(game, id, left, 25.0)
		if house.standing and house.stage != stages[-1]:
			stages.append(house.stage)
	check(stages == [1, 2, 3, 4, 5], "Schäden wachsen Stufe für Stufe: %s" % [stages])
	check(not house.standing and city.near(house.pos) != id, "am Ende fällt das Haus")
	check(is_equal_approx(city.drag(0.0), 1.0), "ein zerschossenes Haus bremst nicht")
	game.world_3d.city_view.update(city, house.pos / 50.0, 0.1)
	check(city.crumbled.is_empty() and not game.world_3d.city_view.crumbling.has(id), "die Anzeige räumt auf")

	# Rockets that miss go off and take walls with them.
	var next := -1
	for i in city.houses.size():
		if city.houses[i].standing and city.houses[i].type in CityBlocks.HOUSES:
			next = i
			break
	var other: Dictionary = city.houses[next]
	var beside := other.pos - Vector2(other.half.x + 20.0, 0) as Vector2
	game.enemies.append(game.make_enemy(0, beside + Vector2(0, 30)))
	var hp: float = game.enemies[0].hp
	check(WeaponLogic.detonate(game, shot(beside, Vector2(10, 0), {"rocket_radius": 70.0})), "eine Rakete geht auch ohne Treffer hoch")
	check(other.wear > 0.0 and game.enemies[0].hp < hp, "und trifft Wände und Gegner daneben")
	check(not WeaponLogic.detonate(game, shot(beside, Vector2(10, 0))), "einfache Geschosse explodieren nicht")

	# Walls stop enemy fire.
	game.enemy_shots.assign([{"pos": beside, "vel": Vector2(240, 0), "life": 4.0}])
	var worn: float = other.wear
	for i in 20:
		WeaponLogic.update_enemy_shots(game, 0.016)
	check(game.enemy_shots.is_empty() and other.wear > worn, "Häuser geben Deckung, solange sie stehen")

	# The nuke tears down what is close and batters the rest.
	game.enemies.clear()
	game.nuke.launch(game)
	for i in 400:
		game.nuke.update(game, 0.016)
	var near_standing := 0
	var battered := 0
	for h in city.houses:
		var gap := CityBlocks.gap_to(h, game.nuke.target)
		near_standing += 1 if h.standing and gap < Nuke.CRUSH else 0
		battered += 1 if h.standing and h.stage > 1 and gap < Nuke.CRUSH + Nuke.BATTER else 0
	check(near_standing == 0 and battered > 0, "die Druckwelle fällt nahe Häuser (%d übrig) und beschädigt fernere (%d)" % [near_standing, battered])

	# Throwing the cards back.
	UpgradeScreen.choose(game)
	check(game.rerolls == 2 and game.upgrade_cards.size() == 3, "zwei Würfe je Lauf")
	UpgradeScreen.reroll(game)
	UpgradeScreen.reroll(game)
	UpgradeScreen.reroll(game)
	check(game.rerolls == 0 and game.upgrade_cards.size() == 3, "danach bleiben die Karten liegen")
	game.start_game()
	check(game.rerolls == 2, "ein neuer Lauf bringt neue Würfe")
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.3).timeout
	if not failed:
		print("Einschlag-Tests bestanden")
	quit(1 if failed else 0)
