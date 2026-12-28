extends SceneTree
# The attacks of the five bosses: announced first, avoidable, and drawn by the matching rig.

var failures := 0
var game: Node


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(kind: int, at: Vector2) -> Dictionary:
	seed(4)
	game.progress.selected_arena = "foundry"
	game.start_game()
	game.state.levels.clear()
	game.spawn_clock = 1000.0
	game.next_elite_at = 1000.0
	game.events.next_at = 1000.0
	game.next_boss = kind
	game.spawn_boss()
	game.enemies[0].pos = at
	game.enemies[0].intro = 0.0
	return game.enemies[0]


## Runs until the boss does `act` or the time is up.
func wait_for(boss: Dictionary, act: String, seconds := 12.0) -> bool:
	for i in int(seconds * 30.0):
		if boss.get("act", "") == act:
			return true
		game.hp = 100.0
		game._process(1.0 / 30.0)
	return false


func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()

	# Every arena has bosses, every boss a name, a rig and a place in some arena.
	var placed := {}
	for arena: String in ArenaCatalog.ARENA_IDS:
		for kind: int in ArenaCatalog.bosses(arena):
			placed[kind] = true
	for kind: int in CameraFeedback.BOSS_KINDS:
		check(placed.has(kind) and BossAttacks.NAMES.has(kind) and EnemySwarm3D.BOSS_LOOKS.has(kind), "Boss %d ist vollständig" % kind)
		var boss := setup(kind, Vector2(320, 0))
		for i in 300:
			game.hp = 100.0
			game._process(1.0 / 30.0)
		check(game.world_3d.swarm.boss_rig == game.world_3d.swarm.rigs[kind].root and game.world_3d.swarm.boss_rig.visible, "Boss %d zeigt sein Modell" % kind)
		check(game.boss_label.text == BossAttacks.NAMES[kind], "Boss %d steht in der Leiste" % kind)
		check(boss.pos.is_finite(), "Boss %d bleibt in der Welt" % kind)

	# Void Reaper: the lane is locked before the shot, stepping aside is enough.
	for dodge in [false, true]:
		var boss := setup(BossAttacks.REAPER, Vector2(320, 0))
		check(wait_for(boss, "rail"), "Void Reaper lädt die Railgun")
		game.enemy_shots.clear()
		game.bullets.clear()
		boss.attack = 99.0
		boss.missile_clock = 99.0
		game.hp = 100.0
		while boss.act == "rail":
			if dodge and boss.act_time < BossAttacks.RAIL_LOCK:
				game.player.y += 190.0 / 30.0
			game._process(1.0 / 30.0)
		check((game.hp < 100.0) != dodge, "Railgun-Strahl trifft %s" % ("nicht nach Ausweichen" if dodge else "den stehenden Mech"))

	# Hellbringer: only the cone burns, fire mortars leave burning floor.
	var hell := setup(BossAttacks.HELLBRINGER, Vector2(180, 0))
	hell["ember_clock"] = 99.0
	check(wait_for(hell, "flame"), "Hellbringer spuckt Feuer")
	game.hp = 100.0
	game._process(0.1)
	check(game.hp < 100.0, "Flammen verbrennen den Mech")
	game.player = hell.pos - hell.heading * 120.0
	game.hp = 100.0
	game._process(0.1)
	check(game.hp == 100.0, "Hinter dem Hellbringer ist man sicher")
	hell["ember_clock"] = 0.0
	game._process(0.01)
	var shells: Array = game.bullets.filter(func(b): return b.get("hostile", false))
	check(shells.size() == 5 and shells.all(func(b): return b.flight > 1.2), "Fünf Brandgranaten mit Vorwarnung")
	game.world_3d.markers.update(game)
	check(game.world_3d.markers.used >= 5, "Einschläge sind auf dem Boden markiert")
	for i in 60:
		game._process(1.0 / 30.0)
	check(game.fires.size() == 5, "Der Boden brennt an fünf Stellen")

	# Iron Swarm: drones come out of the bay, but never without limit.
	var carrier := setup(BossAttacks.IRON_SWARM, Vector2(260, 0))
	check(wait_for(carrier, "launch"), "Iron Swarm öffnet den Hangar")
	wait_for(carrier, "volley")
	check(game.enemies.any(func(e): return e.kind == 4), "Drohnen starten")
	for i in 30 * 70:
		game.hp = 100.0
		game._process(1.0 / 30.0)
	check(game.enemies.size() <= BossAttacks.MAX_DRONES + 1, "Höchstens %d Drohnen" % BossAttacks.MAX_DRONES)

	# A new run starts without leftovers.
	game.fires.append({"pos": Vector2.ZERO, "left": 5.0})
	game.start_game()
	check(game.fires.is_empty() and game.bullets.is_empty(), "Neue Runde ohne Feuer und Granaten")

	game.start_boss_rush()
	check(game.boss_rush and game.boss_at == 30.0, "Boss-Rush beginnt nach kurzer Vorbereitung")
	check(game.state.level(ChassisCatalog.start_weapon(game.progress.selected_chassis)) == 4 and game.state.level("armor") == 2 and is_equal_approx(game.hp, game.max_hp()), "Boss-Rush startet kampfbereit")
	for i in CameraFeedback.BOSS_KINDS.size():
		game.enemies.clear()
		game.boss_spawned = false
		RunSimulation.spawn_boss(game)
		check(game.enemies[0].kind == CameraFeedback.BOSS_KINDS[i], "Boss-Rush zeigt jeden Boss in Reihenfolge")
		var stat_key := "enemy_%d" % CameraFeedback.BOSS_KINDS[i]
		var before: int = game.progress.stats[stat_key]
		game.enemies[0].hp = 0
		RunSimulation.process_deaths(game)
		check(game.progress.stats[stat_key] == before + 1, "Boss wird im Bestiarium gezählt")
		check(game.won == (i == CameraFeedback.BOSS_KINDS.size() - 1), "Sieg erst nach dem letzten Boss")
	game.show_menu()
	check(not game.boss_rush and game.next_boss == -1, "Boss-Rush hinterlässt keine Bossvorgabe")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Boss-Tests bestanden")
	quit(1 if failures > 0 else 0)
