extends SceneTree
# The campaign: every mission can be reached, started, won and lost, and leaves the own choice alone.

var failed := false
var game: Node

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.progress = ProgressState.new()
	var progress: ProgressState = game.progress
	progress.difficulty = 2
	progress.selected_pilot = "nova"
	progress.selected_arena = "foundry"
	progress.mutations = ["parade"] as Array[String]

	for id: String in Campaign.NODES:
		var plan := Campaign.node(id)
		check(plan.arena in ArenaCatalog.ARENA_IDS and (plan.mode in RunMode.IDS or plan.mode == "finale"), id + ": Ort und Auftrag gibt es")
		check(plan.needs.all(func(n): return Campaign.NODES.has(n)), id + ": Vorgänger gibt es")
		for who: String in [plan.text[0], plan.won[0], plan.boss_says[0]] + plan.radio.map(func(line): return line[1]):
			check(Campaign.WHO.has(who) and RadioPlate.face(who) != null, id + ": Sprecher gibt es")
	check(Campaign.next(progress) == "landing", "es beginnt mit der Notlandung")

	# From start to end, always the one the game offers.
	var order: Array[String] = []
	for i in Campaign.NODES.size():
		var id := Campaign.next(progress)
		order.append(id)
		var plan := Campaign.node(id)
		var before := progress.scrap
		game.show_campaign()
		check(game.mode == "campaign" and game.campaign == "", "die Karte öffnet sich")
		check(game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("node")).size() == Campaign.NODES.size(), "alle Einsätze stehen auf der Karte")
		Campaign.launch(game, id)
		check(game.mode == "playing" and progress.selected_arena == plan.arena and progress.difficulty == plan.hard and progress.selected_pilot == "rex", id + ": Ort und Härte stimmen")
		check(not progress.on_loan(), id + ": die eigenen Upgrades zählen")
		check(progress.mutations.is_empty(), id + ": keine Mutationen")
		game.elapsed = 20.0
		game.radio.update(game, 0.1)
		check(game.radio.text != "", id + ": jemand meldet sich über Funk")
		progress.save("user://campaign_test.cfg")
		var other := ProgressState.new()
		other.load_from("user://campaign_test.cfg")
		check(other.difficulty == 2 and other.selected_pilot == "nova" and other.selected_arena == "foundry", "gespeichert wird die eigene Wahl")
		game.show_end(true)
		check(Campaign.done(progress, id) and progress.scrap >= before + plan.pay, id + ": Sieg zählt und bringt Schrott")
		check(progress.is_arena_unlocked(plan.arena), id + ": die Arena ist danach frei")
	check(order.size() == Campaign.NODES.size() and Campaign.finished(progress), "alle Einsätze sind erreichbar")
	game.show_menu()
	check(progress.difficulty == 2 and progress.selected_pilot == "nova" and progress.selected_arena == "foundry" and progress.mutations == (["parade"] as Array[String]), "danach gilt wieder die eigene Wahl")
	check(game.campaign == "" and game.next_boss == -1, "und die Kampagne ist verlassen")

	# Winning again pays nothing extra, losing nothing at all.
	Campaign.launch(game, "landing")
	check(is_equal_approx(game.boss_at, 180.0) and game.next_boss == 3, "drei Minuten bis zum ersten Boss")
	game.show_end(true)
	check(not game.campaign_result.first, "zweimal gewonnen zahlt einmal")
	progress.campaign_done.clear()
	Campaign.launch(game, "landing")
	game.hp = 0.0
	game.show_end(false)
	check(progress.campaign_done.is_empty(), "verloren zählt nicht")

	# The last fight has three bodies.
	Campaign.launch(game, "prometheus")
	for body in Campaign.BODIES.size():
		check(game.next_boss == Campaign.BODIES[body] and not game.won, "Körper %d ist an der Reihe" % (body + 1))
		game.elapsed = game.boss_at
		RunSimulation.spawn_boss(game)
		check("KÖRPER %d" % (body + 1) in Campaign.boss_name(game, 3), "er nennt sich Körper %d" % (body + 1))
		for enemy: Dictionary in game.enemies:
			enemy.hp = 0.0
		RunSimulation.process_deaths(game)
	check(game.won, "nach dem dritten ist Schluss")
	game.show_menu()
	Campaign.launch(game, "landing")
	check(game.boss_order.is_empty(), "danach gilt wieder die normale Reihe")
	game.show_menu()
	progress.save("user://campaign_test.cfg")

	game.queue_free()
	await process_frame
	print("KAMPAGNE: ", "FEHLER" if failed else "OK")
	quit(1 if failed else 0)
