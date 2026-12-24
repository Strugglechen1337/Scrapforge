extends SceneTree
# Autocannon, railgun and mortar: what makes each of them different.

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game, levels: Dictionary) -> void:
	seed(3)
	game.start_game()
	game.state.levels = levels.duplicate()
	game.enemies.clear()
	game.bullets.clear()


func target(game, pos: Vector2, kind := 1) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(kind, pos)
	enemy.hp = 10000.0
	enemy.speed = 0.0
	game.enemies.append(enemy)
	return enemy


func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# Railgun: everyone in the line, nobody beside it, shields do not help.
	setup(game, {"railgun": 1})
	var row := []
	for i in 6:
		row.append(target(game, Vector2(120 + i * 90, 0)))
	var beside := target(game, Vector2(300, 90))
	var guarded := target(game, Vector2(200, 5), EnemyTraits.BEARER)
	guarded["heading"] = Vector2.LEFT
	game.weapons.update(game, 0.01)
	check(row.all(func(e): return is_equal_approx(e.hp, 9940.0)), "Railgun trifft die ganze Reihe")
	check(beside.hp == 10000.0, "Railgun trifft nichts daneben")
	check(is_equal_approx(guarded.hp, 9940.0), "Schilde halten die Railgun nicht auf")
	# It turns towards the longer row, but never behind the mech.
	setup(game, {"railgun": 1})
	target(game, Vector2(90, 0))
	for i in 9:
		target(game, Vector2.from_angle(0.6) * (150 + i * 40))
		target(game, Vector2(-150 - i * 40, 0))
	check(WeaponsProbe.angle(game) > 0.5 and WeaponsProbe.angle(game) < 0.7, "Railgun wählt die längere Reihe")

	# Mortar: flies over the first enemy and lands in the pack.
	setup(game, {"mortar": 1})
	var close := target(game, Vector2(100, 0))
	var pack := []
	for i in 8:
		pack.append(target(game, Vector2(330, 0) + Vector2.from_angle(i) * 30))
	game.weapons.update(game, 0.01)
	check(game.bullets.size() == 1 and game.bullets[0].has("flight"), "Mörser wirft eine Granate")
	var top := 0.0
	for i in 60:
		if not game.bullets.is_empty():
			top = maxf(top, game.bullets[0].y)
		WeaponLogic.update_bullets(game, 1.0 / 60.0)
	check(top > 3.0, "Granate fliegt im Bogen (%.1f m)" % top)
	check(game.bullets.is_empty() and close.hp == 10000.0, "Granate fliegt über den vorderen Gegner")
	check(pack.all(func(e): return e.hp < 10000.0), "Granate trifft den Pulk")

	# Autocannon: the shell bursts and hurts the neighbours less.
	setup(game, {"autocannon": 1})
	var first := target(game, Vector2(150, 0))
	var near := target(game, Vector2(180, 20))
	var far := target(game, Vector2(150, 160))
	game.weapons.update(game, 0.01)
	for i in 60:
		WeaponLogic.update_bullets(game, 1.0 / 60.0)
	check(is_equal_approx(first.hp, 9968.0), "Autokanone trifft voll")
	check(is_equal_approx(near.hp, 10000.0 - 32.0 * ModuleStats.SPLASH_SHARE) and far.hp == 10000.0, "Splitter treffen nur Nachbarn")

	# All of them draw without errors, evolved as well.
	setup(game, {"titan_cannon": 1, "gauss": 1, "barrage": 1})
	for i in 5:
		target(game, Vector2(200 + i * 20, 40))
	for i in 40:
		game.weapons.update(game, 1.0 / 30.0)
		WeaponLogic.update_bullets(game, 1.0 / 30.0)
		game.world_3d.update_view()
	game.world_3d.robot.refresh()
	check(game.world_3d.robot.parts.get_child_count() == 3, "Drei Waffen am Mech")
	for id in ["titan_cannon", "gauss", "barrage"]:
		var at: Vector3 = game.world_3d.robot.weapon_muzzle_world(id, Vector2(9999, 0), Vector2.RIGHT)
		check(at.length() < 5.0, "%s hat eine Mündung" % id)

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Arsenal-Tests bestanden")
	quit(1 if failures > 0 else 0)


class WeaponsProbe:
	static func angle(game) -> float:
		var best := 0.0
		for i in 12:
			best = maxf(best, game.weapons.best_line(game, Vector2.RIGHT, 800.0, 24.0).angle())
		return best
