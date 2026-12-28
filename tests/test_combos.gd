extends SceneTree
# Weapon combos: which weapons belong together and what each pair does.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

var game: Node

## A run with exactly these modules and nobody around.
func build(ids: Array) -> void:
	game.start_game()
	game.enemies.clear()
	game.state.levels = {}
	for id: String in ids:
		game.state.levels[id] = 1
	game.combos.refresh(game)

func foe(at: Vector2, hp := 1000.0) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(0, at)
	enemy.hp = hp
	enemy.max_hp = hp
	game.enemies.append(enemy)
	return enemy

func taken(enemy: Dictionary, weapon: String, amount := 10.0) -> float:
	var before: float = enemy.hp
	DamageReport.hit(game, enemy, amount, weapon)
	return before - enemy.hp

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.progress = ProgressState.new()

	for combo: String in WeaponCombos.IDS:
		var info: Dictionary = WeaponCombos.DEFS[combo]
		for id: String in info.a + info.b:
			check(game.definitions.has(id), "%s: Waffe %s gibt es" % [combo, id])
	var state := UpgradeState.new()
	state.levels = {"cryo": 1}
	check(WeaponCombos.opened_by(state, "flamethrower") == "thermo", "Flammenwerfer ergänzt Kälte")
	check(WeaponCombos.opened_by(state, "saw") == "", "Säge ergänzt Kälte nicht")
	check(WeaponCombos.partner_of(state, "thermo", "flamethrower") == "cryo", "Partner wird genannt")
	state.levels = {"cryo": 1, "flamethrower": 1}
	check(WeaponCombos.opened_by(state, "flamethrower") == "", "vollständige Kombo wird nicht erneut angeboten")
	for evo: String in UpgradeState.EVOLUTIONS:
		state.levels = {evo: 1}
		check(WeaponCombos.has_part(state, UpgradeState.EVOLUTIONS[evo]["weapon"]), evo + " zählt als seine Waffe")

	build(["minigun"])
	check(is_equal_approx(taken(foe(Vector2(300, 0)), "minigun"), 10.0), "ohne Kombo normaler Schaden")

	build(["plasma", "minigun"])
	check(game.combos.active == ["ion"] and "ion" in game.combos.known, "Kombo wird erkannt")
	var enemy := foe(Vector2(300, 0))
	check(is_equal_approx(taken(enemy, "minigun"), 10.0), "ohne Plasma kein Bonus")
	taken(enemy, "plasma")
	check(is_equal_approx(taken(enemy, "minigun"), 10.0 * WeaponCombos.ION), "ionisiert: mehr Schaden")
	game.elapsed += WeaponCombos.LASTS + 0.1
	check(is_equal_approx(taken(enemy, "minigun"), 10.0), "Ionisierung endet")

	build(["laser", "drone"])
	enemy = foe(Vector2(300, 0))
	taken(enemy, "laser")
	check(is_equal_approx(taken(enemy, "drone"), 10.0 * WeaponCombos.MARKED), "markiert: Drohne trifft härter")

	build(["cryo", "railgun"])
	enemy = foe(Vector2(300, 0), 12.0)
	var near := foe(Vector2(340, 0))
	enemy["chill"] = 1.0
	taken(enemy, "railgun")
	check(enemy.hp <= 0.0 and near.hp < 1000.0, "zersplitterter Gegner verletzt den Nachbarn")
	check(near.died_of == "ice", "Splitter gelten als Eis")

	build(["cryo", "flamethrower"])
	enemy = foe(Vector2(300, 0))
	near = foe(Vector2(340, 0))
	enemy["chill"] = 1.0
	taken(enemy, "flamethrower")
	check(near.hp < 1000.0 and enemy.chill == 0.0, "Thermoschock trifft ringsum und taut auf")

	build(["tesla", "saw"])
	enemy = foe(Vector2(300, 0))
	near = foe(Vector2(340, 0))
	taken(enemy, "saw")
	check(near.hp < 1000.0, "Klinge verschießt Blitze")
	var once: float = near.hp
	taken(enemy, "saw")
	check(near.hp == once, "Blitze brauchen eine Pause")

	build(["tesla", "mines"])
	for i in 6:
		foe(Vector2(300 + i * 20, 0))
	game.combos.mine(game, Vector2(300, 0))
	check(game.enemies.filter(func(e): return e.hp < 1000.0).size() == WeaponCombos.GRID_BOLTS, "Mine trifft vier Gegner")

	build(["flamethrower", "rocket"])
	enemy = foe(Vector2(300, 0))
	game.combos.explosion(game, Vector2(300, 0))
	check(game.combos.fires.size() == 1, "Rakete setzt den Boden in Brand")
	game.combos.update(game, 0.5)
	check(enemy.hp < 1000.0 and enemy.died_of == "napalm", "brennender Boden verletzt Gegner")
	for i in 10:
		game.combos.update(game, 0.5)
	check(game.combos.fires.is_empty(), "Feuer geht aus")

	build(["plasma", "railgun"])
	check(game.combos.active == ["overcharge"], "Überladung-Kombo erkannt")
	enemy = foe(Vector2(300, 0))
	near = foe(Vector2(340, 0))
	taken(enemy, "plasma")
	check(is_equal_approx(taken(enemy, "railgun"), 10.0 * WeaponCombos.OVERCHARGE), "Überladung verstärkt Railgun")
	check(near.hp < 1000.0 and near.died_of == "plasma", "Überladung trifft Nachbarn mit Plasma")

	build(["flamethrower", "laser"])
	check(game.combos.active == ["burnbeam"], "Brennstrahl-Kombo erkannt")
	enemy = foe(Vector2(300, 0))
	taken(enemy, "flamethrower")
	check(is_equal_approx(taken(enemy, "laser"), 10.0 * WeaponCombos.BURNBEAM), "Brennstrahl verstärkt Laser auf brennende Gegner")

	build(["autocannon", "disc"])
	check(game.combos.active == ["shrapnel"], "Schrapnell-Sturm-Kombo erkannt")
	enemy = foe(Vector2(300, 0))
	near = foe(Vector2(340, 0))
	taken(enemy, "autocannon")
	taken(enemy, "disc")
	check(near.hp < 1000.0, "Schrapnell-Sturm sprengt erschütterte Gegner ringsum")

	quit(1 if failed else 0)
