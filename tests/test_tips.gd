extends SceneTree
# Tips for the first runs: once each, at the right moment, and they fit on their plate.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.progress = ProgressState.new()
	game.start_game()
	for id: String in Tips.IDS:
		check(Tips.TITLES.has(id) and not Tips.text(game, id).is_empty(), id + " hat Titel und Text")
		var lines := TipPlate.broken(Tips.text(game, id))
		check(lines.size() <= 2, "%s passt in zwei Zeilen" % id)
		check(" ".join(lines) == Tips.text(game, id), id + " bleibt beim Umbrechen vollständig")

	var tips: Tips = game.tips
	game.banner = {}
	game.enemies.clear()
	for i in 20:
		tips.update(game, 0.5)
	check(not tips.visible(), "ohne Anlass kein Tipp")
	game.elapsed = 10.0
	for i in 6:
		game.enemies.append(game.make_enemy(0, game.player + Vector2.from_angle(i) * 60.0))
	tips.update(game, 0.1)
	check(tips.now == "surrounded" and "surrounded" in game.progress.tips, "umzingelt: Tipp zum Schub")
	tips.update(game, Tips.TIME + 0.1)
	check(not tips.visible(), "Tipp verschwindet wieder")
	for i in 60:
		tips.update(game, 0.5)
	check(not tips.visible(), "derselbe Tipp kommt nicht noch einmal")

	# What was read stays read.
	game.progress.save()
	var again := ProgressState.new()
	again.load_from()
	check(again.tips == game.progress.tips, "gelesene Tipps werden gespeichert")

	game.progress.tips.assign(Tips.IDS)
	game.start_game()
	game.elapsed = 100.0
	game.hp = 1.0
	for i in 60:
		game.tips.update(game, 0.5)
	check(not game.tips.visible(), "wer alles kennt, sieht nichts mehr")
	quit(1 if failed else 0)
