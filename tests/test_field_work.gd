extends SceneTree
# What the pilot can do on foot: abilities, taking over machines, repairing the wreck, searching houses.

var failed := false
var game: Node

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func seconds(time: float) -> void:
	for i in int(time * 60.0):
		game.spawn_clock = 9.0
		game._process(1.0 / 60.0)

func fresh(pilot: String) -> void:
	game.progress.selected_pilot = pilot
	game.start_foot_mission()
	game.elapsed = 5.0
	game.enemies.clear()
	game.city.clear()

func enemy(kind: int, at: Vector2, life := 100000.0) -> Dictionary:
	var out := RunSimulation.make_enemy(kind, at)
	game.enemies.append(out)
	out.hp = life
	out.max_hp = life
	return out

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.progress = ProgressState.new()

	fresh("rex")
	var ability: RunAbility = game.ability
	check(RunAbility.kind(game) == "charge", "Rex hat die Sprengladung")
	var foe := enemy(0, game.player + Vector2(70, 60))
	foe.speed = 0.0
	check(ability.try_use(game) and not ability.try_use(game), "die Fähigkeit muss erst wieder laden")
	seconds(1.4)
	check(foe.hp < 100000.0 - 100.0 and game.report.dealt.has("charge"), "die Ladung geht hoch und trifft")
	check(ability.ready_share("charge") > 0.0 and ability.ready_share("charge") < 1.0, "sie lädt")

	fresh("nova")
	ability = game.ability
	foe = enemy(0, game.player + Vector2(300, 0))
	check(ability.try_use(game) and ability.cloaked(), "Nova tarnt sich")
	game.player += Vector2(0, 400)
	check(game.mission.prey_of(game, foe) == ability.last_seen, "getarnt suchen alle an der alten Stelle")
	check(game.pilot.safe > 0.0 or ability.left > 4.0, "getarnt trifft sie nichts")
	seconds(5.0)
	check(not ability.cloaked() and game.mission.prey_of(game, foe) == game.player, "das Tarnfeld hört wieder auf")

	# Taking over.
	fresh("rex")
	var field: FieldWork = game.field
	var brute := enemy(1, game.player + Vector2(60, 0))
	brute.speed = 0.0
	seconds(2.2)
	check(field.turned.size() == 1 and brute not in game.enemies, "eine schwere Maschine wird übernommen")
	foe = enemy(0, game.player + Vector2(230, 0))
	foe.speed = 0.0
	seconds(3.0)
	check(game.report.dealt.get("hacked", 0.0) > 0.0, "sie kämpft für den Piloten")
	seconds(FieldWork.SERVES)
	check(field.turned.is_empty(), "nach einer Weile brennt sie durch")

	# The own mech.
	game.start_game()
	game.elapsed = 5.0
	game.city.clear()
	game.state.upgrade("laser")
	game.hp = 0.0
	seconds(0.1)
	game.pilot.eject(game)
	seconds(3.0)
	game.enemies.clear()
	check(FieldWork.can_fix(game), "das Wrack lässt sich reparieren")
	game.player = game.pilot.wreck.pos + Vector2(70, 0)
	seconds(2.5)
	check(game.field.task == "fix" and game.pilot.on_foot(), "das dauert seine Zeit")
	seconds(3.2)
	check(game.pilot.phase == PilotRun.SEATED and game.state.level("laser") > 0, "der Mech läuft wieder und kann noch alles")
	check(absf(game.hp / game.max_hp() - FieldWork.FIX_HULL[0]) < 0.05, "mit halber Hülle")
	check(game.field.fixed == 1 and FieldWork.FIX_TIME[1] > FieldWork.FIX_TIME[0], "das nächste Mal dauert es länger")

	# Houses.
	game.start_foot_mission()
	game.elapsed = 5.0
	var id := -1
	for i in game.city.houses.size():
		if game.city.houses[i].type in CityBlocks.HOUSES and game.city.houses[i].standing:
			id = i
	if id >= 0:
		var house: Dictionary = game.city.houses[id]
		game.enemies.clear()
		game.player = house.pos + Vector2(house.half.x + 25.0, 0.0)
		seconds(2.6)
		check(game.field.searched.size() == 1, "ein Haus wird durchsucht")
		var done: Dictionary = game.field.searched.duplicate()
		seconds(1.0)
		check(done.keys()[0] in game.field.searched and game.field.goal != done.keys()[0], "aber nur einmal")
	else:
		check(false, "es gibt Häuser")

	# What a special part in the mech will do.
	game.start_game()
	game.elapsed = 5.0
	game.enemies.clear()
	foe = enemy(0, game.player + Vector2(200, 0))
	game.enemy_shots.append({"pos": game.player + Vector2(100, 0), "vel": Vector2.ZERO, "life": 4.0})
	game.ability._emp(game)
	check(foe.hp < 100000.0 and foe.chill > 3.0 and game.enemy_shots.is_empty(), "EMP lähmt alles und löscht Geschosse")
	game.ability._call_shells(game)
	check(game.bullets.filter(func(b): return b.get("by", "") == "artillery").size() == RunAbility.SHELLS, "Artillerie feuert ihre Granaten")
	seconds(2.5)
	check(game.report.dealt.get("artillery", 0.0) > 0.0, "und trifft")

	game.queue_free()
	await process_frame
	print("FELDARBEIT: ", "FEHLER" if failed else "OK")
	quit(1 if failed else 0)
