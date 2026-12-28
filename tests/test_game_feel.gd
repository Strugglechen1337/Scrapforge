extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_tests")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)

func pushed_distance(kind: int, elite: bool, frame: float) -> float:
	var enemy := RunSimulation.make_enemy(kind, Vector2.ZERO, elite)
	SwarmPhysics.knock(enemy, Vector2.RIGHT, 300.0)
	for i in range(int(round(1.0 / frame))):
		SwarmPhysics.step(enemy, frame)
	return enemy.pos.x

func run_tests() -> void:
	# Knockback: heavier enemies move less, bosses not at all, independent of the frame rate.
	check(pushed_distance(0, false, 0.01) > 25.0, "Schwarmgegner wird zurückgestoßen")
	check(pushed_distance(1, false, 0.01) < pushed_distance(0, false, 0.01) * 0.5, "Brute wird weniger gestoßen")
	check(pushed_distance(1, true, 0.01) < pushed_distance(1, false, 0.01), "Elite wird weniger gestoßen")
	check(pushed_distance(3, false, 0.01) == 0.0 and pushed_distance(5, false, 0.01) == 0.0, "Bosse bleiben stehen")
	check(absf(pushed_distance(0, false, 0.05) - pushed_distance(0, false, 0.005)) < 1.0, "Rückstoß hängt nicht von der Bildrate ab")
	var stacked := RunSimulation.make_enemy(0, Vector2.ZERO)
	for i in range(50):
		SwarmPhysics.knock(stacked, Vector2.RIGHT, 300.0)
	check(stacked.knock.length() <= SwarmPhysics.MAX_KNOCK + 0.1, "Rückstoß ist begrenzt")

	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# Separation: enemies on the same spot spread out around the player.
	game.start_game()
	game.fire_clock = 1000.0
	game.spawn_clock = 1000.0
	for i in range(40):
		game.enemies.append(game.make_enemy(0, Vector2(200, 0)))
	for i in range(90):
		game.hp = 100.0
		game._process(1.0 / 60.0)
	var overlaps := 0
	for i in range(game.enemies.size()):
		for j in range(i):
			if game.enemies[i].pos.distance_to(game.enemies[j].pos) < 13.0:
				overlaps += 1
	check(overlaps <= 4, "Gegner halten Abstand (%d Überlappungen)" % overlaps)

	# A bullet pushes its target.
	game.start_game()
	game.enemies.append(game.make_enemy(1, Vector2(300, 0)))
	game.bullets.append({"pos": Vector2(300, 0), "vel": Vector2.RIGHT * 500.0, "life": 1.0, "damage": 1})
	WeaponLogic.update_bullets(game, 0.001)
	check(game.enemies[0].get("knock", Vector2.ZERO).x > 0.0, "Kugel stößt den Gegner in Flugrichtung")

	# Dash: distance, invulnerability, shield untouched, cooldown.
	game.start_game()
	game.spawn_clock = 1000.0
	game.fire_clock = 1000.0
	game.state.upgrade("shield")
	game.enemies.append(game.make_enemy(0, Vector2(70, 5)))
	game.move_dir = Vector2.RIGHT
	check(game.try_dash(), "Schub startet")
	check(not game.try_dash(), "Schub hat eine Abklingzeit")
	var cd_before: float = game.dash.cooldown_left
	var heat_before: float = game.combo.heat
	game.weapons.damage(game, 50.0)
	check(game.hp == game.max_hp() and game.weapons.shield_cooldown == 0.0, "Schub schützt, ohne den Schild zu verbrauchen")
	check(game.dash.cooldown_left < cd_before and game.combo.heat > heat_before, "Perfektes Ausweichen erstattet Schub-Zeit und bringt Hitze")
	var cd_after_first: float = game.dash.cooldown_left
	game.weapons.damage(game, 50.0)
	check(is_equal_approx(game.dash.cooldown_left, cd_after_first), "Ausweich-Bonus gilt nur einmal pro Schub")
	for i in range(30):
		game._process(0.01)
	var leap: float = game.player.x - PlayerDash.SPEED * PlayerDash.DURATION
	check(leap > -1.0 and leap < 25.0, "Schub legt die volle Strecke zurück (%.1f)" % game.player.x)
	check(game.enemies[0].pos.y > 30.0, "Schub räumt Gegner aus dem Weg")
	check(not game.dash.active(), "Schub endet")
	game.weapons.shield_cooldown = 5.0
	game.weapons.damage(game, 10.0)
	check(game.hp < game.max_hp(), "Nach dem Schub ist der Mech wieder verwundbar")
	game.enemies.clear()
	for i in range(30):
		game._process(0.1)
		game.enemies.clear()
	check(game.dash.charge() == 1.0 and game.try_dash(), "Schub lädt wieder auf")
	game.show_pause()
	game.dash = PlayerDash.new()
	check(not game.try_dash(), "Kein Schub in der Pause")

	# The dash key works through the input map.
	game.start_game()
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.keycode = KEY_SHIFT
	event.pressed = true
	game._unhandled_input(event)
	check(game.dash.active(), "Umschalttaste löst den Schub aus")

	# Touch: the button triggers the dash and does not move the stick.
	game.start_game()
	check(game.touch_controls.size.is_equal_approx(game.get_viewport_rect().size), "Touch-Bedienung füllt den Bildschirm")
	var thumb := InputEventScreenTouch.new()
	thumb.index = 4
	thumb.pressed = true
	thumb.position = game.touch_controls.rest_center()
	game.touch_controls._input(thumb)
	check(game.touch_controls.active_id == 4, "Berührung links greift den Stick")
	thumb.pressed = false
	game.touch_controls._input(thumb)
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	touch.position = game.touch_controls.dash_center()
	game.touch_controls._input(touch)
	check(game.dash.active() and game.touch_controls.active_id == -1, "Touch-Schaltfläche löst den Schub aus")

	# Scrap flies in faster than the mech walks and gets faster on the way.
	game.start_game()
	game.crystals.append(Vector2(65, 0))
	WeaponLogic.update_pickups(game, 0.01)
	var first: float = 65.0 - game.crystals[0].x
	WeaponLogic.update_pickups(game, 0.01)
	var second: float = 65.0 - first - game.crystals[0].x
	check(first > 3.0 and second > first, "Schrott beschleunigt")
	for i in range(20):
		WeaponLogic.update_pickups(game, 0.01)
	check(game.crystals.is_empty() and game.total_scrap == 1, "Schrott wird eingesammelt")
	game.crystals.append(Vector2(200, 0))
	WeaponLogic.update_pickups(game, 0.01)
	check(game.crystals[0] == Vector2(200, 0), "Ferner Schrott bleibt liegen")

	# Pickup pitch rises within a series and falls back afterwards.
	game.start_game()
	check(is_equal_approx(WeaponLogic.next_pickup_pitch(game), 1.0), "Serie beginnt mit Grundton")
	var pitch := 0.0
	for i in range(20):
		pitch = WeaponLogic.next_pickup_pitch(game)
	check(is_equal_approx(pitch, 2.0), "Tonhöhe steigt bis zu einer Oktave")
	game.elapsed += 2.0
	check(is_equal_approx(WeaponLogic.next_pickup_pitch(game), 1.0), "Pause setzt die Serie zurück")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	if failures == 0:
		print("Spielgefühl-Tests für Rückstoß, Abstand, Schub und Schrott-Sog bestanden")
	quit(1 if failures > 0 else 0)
