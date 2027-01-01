extends SceneTree
## Cards, weapons and difficulty share one set of numbers. These tests keep it that way.

const SUPPORTS := ["shield", "thruster", "armor", "magnet", "cooldown", "radar", "sensor"]
const TIMED := ["minigun", "laser", "flamethrower", "plasma", "rocket", "turret", "drone", "autocannon", "railgun", "mortar"]
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node, levels: Dictionary) -> void:
	game.start_game()
	game.state.levels = levels.duplicate()
	game.enemies.clear()
	game.bullets.clear()
	game.fire_clock = 0.0
	game.spawn_clock = 1000.0


func target(game: Node, pos := Vector2(120, 0)) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(3, pos)
	# A boss by kind: its plate goes by the full hull.
	enemy.max_hp = 1000000.0
	enemy.hp = 1000000.0
	enemy.attack = 1000.0
	enemy.jump_clock = 1000.0
	game.enemies.append(enemy)
	return enemy


func dealt(game: Node, levels: Dictionary, seconds: float) -> float:
	setup(game, levels)
	seed(5)
	var enemy := target(game)
	for i in int(seconds * 60.0):
		WeaponLogic.update_player_fire(game, 1.0 / 60.0)
		WeaponLogic.update_bullets(game, 1.0 / 60.0)
	return 1000000.0 - enemy.hp


func run_tests() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# A boss lasts, however strong the mech is, and a weak one is not held back.
	for blow: Array in [[0.3, 90.0, 110.0], [1.0, 34.0, 45.0], [10.0, 12.0, 30.0]]:
		setup(game, {})
		var boss: Dictionary = game.make_enemy(CameraFeedback.BOSS_KINDS[0], Vector2(300, 0))
		game.elapsed = 300.0
		while boss.hp > 0.0 and game.elapsed < 500.0:
			DamageReport.hit(game, boss, boss.max_hp / 30.0 * blow[0] * 0.1, "minigun")
			game.elapsed += 0.1
		var lasted: float = game.elapsed - 300.0
		check(lasted > blow[1] and lasted < blow[2], "Boss hält bei %.1f-facher Kraft %.0f s" % [blow[0], lasted])

	# Every module says what it does, and every level changes at least one number.
	for id: String in game.IDS:
		var last := {}
		for level in range(1, 6):
			var rows := ModuleStats.rows(id, level, game.definitions[id])
			check(not rows.is_empty() and rows != last, "%s Stufe %d zeigt eine Verbesserung" % [id, level])
			last = rows
	for evo_id: String in UpgradeState.EVOLUTIONS:
		check(not ModuleStats.rows(evo_id, 1, game.definitions[evo_id]).is_empty(), "%s zeigt Werte" % evo_id)

	# Projectiles carry exactly the damage and count printed on the card, hangar bonus included.
	for hangar in [0, 5]:
		game.progress.levels["damage"] = hangar
		for id: String in ["minigun", "vulcan", "plasma", "turret", "drone", "swarm", "bastion", "hive_drone", "singularity", "autocannon", "titan_cannon", "mortar", "barrage"]:
			for level in ([1] if UpgradeState.EVOLUTIONS.has(id) else [1, 3, 5]):
				setup(game, {id: level})
				target(game, Vector2(300, 0))
				WeaponLogic.update_player_fire(game, 0.01)
				var count: int = game.bullets.size()
				var damage := roundi(game.bullets[0].damage) if count > 0 else 0
				var text: String = str(damage) if count == 1 else "%d × %d" % [count, damage]
				var card: String = ModuleStats.rows(id, level, game.definitions[id], 190.0, game.progress.damage_multiplier())["Schaden"]
				check(text == card, "%s Stufe %d: Karte %s, Waffe %s" % [id, level, card, text])
	game.progress.levels["damage"] = 0

	# Cooling and radar help every weapon on their own.
	for id: String in TIMED:
		# Slow weapons need more time until the critical hits even out.
		var seconds := 60.0 if ModuleStats.INTERVALS.get(id, 0.0) > 0.6 else 20.0
		var plain := dealt(game, {id: 3}, seconds)
		check(dealt(game, {id: 3, "cooldown": 5}, seconds) > plain * 1.3, "Kühlung beschleunigt %s" % id)
		check(dealt(game, {id: 3, "radar": 5}, seconds) > plain * 1.08, "Radar verstärkt %s" % id)
	# The sensor widens blasts and range.
	setup(game, {"plasma": 3, "sensor": 5})
	target(game)
	WeaponLogic.update_player_fire(game, 0.01)
	check(is_equal_approx(game.bullets[0].splash_radius, ModuleStats.blast_radius("plasma", 3) * 1.3), "Sensor vergrößert Explosionen")
	# Armour works against shots too, thrusters recharge the dash.
	setup(game, {"armor": 5})
	game.weapons.damage(game, 10.0)
	check(is_equal_approx(game.hp, game.max_hp() - 7.0), "Panzerung schützt vor jedem Schaden")
	check(ModuleStats.dash_cooldown(5) < PlayerDash.COOLDOWN * 0.65, "Schubdüsen laden den Schub schneller")

	# A piercing bullet hits each enemy once.
	setup(game, {})
	var first := target(game, Vector2(100, 0))
	var second := target(game, Vector2(150, 0))
	game.bullets.append({"pos": Vector2(60, 0), "vel": Vector2.RIGHT * 300.0, "life": 2.0, "damage": 10, "pierce": 1})
	for i in 60:
		WeaponLogic.update_bullets(game, 1.0 / 60.0)
	check(first.hp == 999990.0 and second.hp == 999990.0, "Durchschlag trifft jeden Gegner genau einmal")
	check(game.bullets.is_empty(), "Geschoss endet nach dem letzten Durchschlag")

	# Evolutions need the full weapon but only level 3 of its partner.
	var state := UpgradeState.new()
	state.levels = {"minigun": 5, "cooldown": 2}
	check(not state.can_evolve(), "Partner auf Stufe 2 reicht nicht")
	state.levels["cooldown"] = 3
	check("vulcan" in state.available_evolutions(), "Partner auf Stufe 3 reicht")
	state.levels = {"drone": 1}
	check(ModuleStats.evolution_for("cooldown", state) == "hive_drone", "Kühlung nennt die Waffe, die man trägt")
	check(UpgradeScreen.draw_weight(state, "drone") > UpgradeScreen.draw_weight(state, "cooldown"), "Eigene Bauteile kommen öfter")
	check(UpgradeScreen.draw_weight(state, "cooldown") > UpgradeScreen.draw_weight(state, "armor"), "Passende Partner kommen öfter")

	# Card shows old and new value plus the evolution partner.
	setup(game, {"minigun": 1, "cooldown": 2})
	var card := UpgradeScreen._card(game, "minigun", UpgradeScreen.CARD_SIZE)
	var texts: Array = card.find_children("*", "Label", true, false).map(func(l): return l.text)
	check("24  »" in texts and "28" in texts, "Karte zeigt 24 » 28: %s" % [texts])
	check("+ %s 2/3" % game.definitions["cooldown"].title.to_upper() in texts, "Karte nennt den Evolutionspartner")
	card.free()

	# The swarm grows steadily: no sudden wall, a breather for the boss.
	for t in range(0, 300, 10):
		var now := RunSimulation.spawn_rate(t)
		var next := RunSimulation.spawn_rate(t + 10)
		check(next > now and next < now * 1.25, "Gleichmäßiger Anstieg bei %d s" % t)
	check(RunSimulation.spawn_rate(310, true) < RunSimulation.spawn_rate(290), "Während des Bosskampfs kommen weniger Gegner")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Balance-Tests bestanden")
	quit(1 if failures > 0 else 0)
