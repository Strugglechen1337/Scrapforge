extends SceneTree
## Walking follows the screen, magnets call everything in, scattered experience gathers without loss,
## and the report knows which weapon did what.

const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node) -> void:
	game.start_game()
	game.state.levels = {}
	game.enemies.clear()
	game.elapsed = 100.0
	game.spawn_clock = 1000.0
	game.next_elite_at = 1000.0
	game.events.next_at = 1000.0


func worth(motes: XpMotes) -> int:
	var sum := motes.bank
	for value in motes.worth:
		sum += value
	return sum


func run_tests() -> void:
	seed(4)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# Up on the stick is up on the screen, whatever way the camera looks at the ground.
	var camera: Camera3D = game.world_3d.camera
	setup(game)
	for i in 30:
		game._process(STEP)
	for stick: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2(0.6, -0.8), Vector2(-0.3, 0.2)]:
		var way := Aiming.walk(stick)
		check(absf(way.length() - stick.length()) < 0.001, "Laufen behält das Tempo des Sticks")
		var from := camera.unproject_position(camera.global_position - camera.global_basis.z * 19.0)
		var at := camera.global_position - camera.global_basis.z * 19.0
		var seen := camera.unproject_position(at + Vector3(way.x, 0, way.y) * 0.5) - from
		check(absf(seen.angle_to(stick)) < 0.42, "Stick %s läuft auf dem Bildschirm in dieselbe Richtung (%.2f)" % [stick, seen.angle_to(stick)])
	check(absf(Aiming.walk(Vector2.UP).angle_to(Vector2(-ScrapWorld3D.VIEW.x, -ScrapWorld3D.VIEW.z))) < 0.01, "Hoch läuft genau von der Kamera weg")

	# Scattered pieces gather, the sum stays the same.
	var motes := XpMotes.new()
	for i in 40:
		motes.drop(Vector2(randf_range(-150, 150), 900 + randf_range(-150, 150)), i % 9 == 0, i % 13 == 0)
	var before := worth(motes)
	var many := motes.size()
	for i in 60 * 9:
		motes.update(Vector2.ZERO, 70.0, STEP)
	check(worth(motes) == before, "Zusammenlegen verliert keine Erfahrung")
	check(motes.size() < many / 2, "Aus vielen Stücken werden wenige (%d aus %d)" % [motes.size(), many])

	# A magnet brings in everything, however far away.
	setup(game)
	game.motes.reward(Vector2(1500, 400), 30)
	game.motes.reward(Vector2(-900, -700), 20)
	for i in 60:
		game._process(STEP)
	check(game.total_scrap == 0, "Weit weg bleibt liegen")
	game.magnets.append(game.player)
	for i in 60 * 4:
		if game.mode == "upgrade":
			game.resume_game()
		game._process(STEP)
	check(game.magnets.is_empty(), "Magnet ist aufgesammelt")
	check(game.total_scrap == 50, "Magnet holt alles (%d von 50)" % game.total_scrap)

	# Magnets only fall when there is something to fetch, and not all the time.
	setup(game)
	for i in 500:
		WeaponLogic.drop_magnet(game, Vector2.ZERO)
	check(game.magnets.is_empty(), "Ohne Beute kein Magnet")
	for i in 40:
		game.motes.drop(Vector2(2000, i * 90.0), false)
	for i in 500:
		WeaponLogic.drop_magnet(game, Vector2.ZERO)
	check(game.magnets.size() == 1, "Genau ein Magnet liegt da")
	game.magnets.clear()
	for i in 500:
		WeaponLogic.drop_magnet(game, Vector2.ZERO)
	check(game.magnets.is_empty(), "Der nächste braucht Zeit")

	# The report: what an enemy lost, never more than it had, evolutions under one name.
	setup(game)
	var enemy: Dictionary = game.make_enemy(0, Vector2(900, 0))
	enemy.hp = 100.0
	DamageReport.hit(game, enemy, 30.0, "minigun")
	DamageReport.hit(game, enemy, 500.0, "vulcan")
	check(is_equal_approx(game.report.total(), 100.0), "Mehr als die Hülle zählt nicht")
	game.state.levels = {"vulcan": 1}
	var rows: Array = game.report.rows(game)
	check(rows.size() == 1 and rows[0][0] == "vulcan" and is_equal_approx(rows[0][3], 1.0), "Waffe und Evolution stehen in einer Zeile")
	# In a real fight every weapon turns up.
	for id: String in ["minigun", "rocket", "laser", "flamethrower", "plasma", "turret", "drone", "autocannon", "railgun", "mortar", "tesla", "cryo", "mines", "disc", "saw", "spikes"]:
		setup(game)
		game.state.levels = {id: 3}
		for i in 12:
			var foe: Dictionary = game.make_enemy(0, Vector2.from_angle(i * 0.52) * (60.0 if id in ["mines", "spikes", "saw"] else 130.0))
			foe.hp = 400.0
			foe.max_hp = 400.0
			game.enemies.append(foe)
		for i in 60 * 4:
			if game.mode == "playing":
				game.hp = game.max_hp()
				game._process(STEP)
		check(game.report.dealt.get(id, 0.0) > 0.0, "%s steht im Bericht (%s)" % [id, game.report.dealt])
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Lauf-, Magnet- und Berichtstests bestanden")
	quit(1 if failures > 0 else 0)
