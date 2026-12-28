extends SceneTree
## New enemy kinds and run events: rules, warnings, rewards.

const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node, at := 100.0) -> void:
	game.start_game()
	game.state.levels = {}
	game.enemies.clear()
	game.elapsed = at
	game.spawn_clock = 1000.0
	game.next_elite_at = 1000.0
	game.events.next_at = 1000.0
	# No level-up in the middle of a check.
	game.level = 60


func add(game: Node, kind: int, pos: Vector2) -> Dictionary:
	var enemy: Dictionary = game.make_enemy(kind, pos)
	game.enemies.append(enemy)
	return enemy


func advance(game: Node, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		if game.mode == "playing":
			game._process(STEP)


## Soldiers: besieged until the player comes, then they fight along for a while and leave.
func _test_rescue(game: Node) -> void:
	setup(game)
	game.events.start(game, "rescue")
	var allies: RunAllies = game.allies
	check(allies.soldiers.size() == 3 and game.enemies.size() >= 7, "Drei Soldaten sind umstellt")
	check(game.city.houses.all(func(house): return not house.standing or CityBlocks.gap_to(house, allies.camp) > 60.0), "Die Stellung liegt im Freien")
	var foe: Dictionary = game.enemies[0]
	game.player = allies.camp + Vector2(1000, 0)
	advance(game, 0.5)
	check(foe.has("siege") and foe.pos.distance_to(allies.camp) > 90.0, "Die Belagerer bleiben an der Stellung")
	check(game.events.progress == 0.0, "Aus der Ferne wird niemand gerettet")
	game.player = allies.camp + Vector2(60, 0)
	game.hp = 100.0
	advance(game, 0.1)
	check(game.enemies.all(func(e): return not e.has("siege")), "Aus der Nähe greifen sie den Spieler an")
	game.enemies.clear()
	advance(game, RunEvents.RESCUE_HOLD + 0.1)
	check(game.events.success and allies.with_player() == 3 and game.crates.size() == 1, "Die Soldaten sind frei")
	check(game.event_hint.visible and "Seite" in game.event_hint.text, "Die Anzeige sagt, was man davon hat")
	game.crates.clear()
	game.player = game.city.outside(game.player + Vector2(500, 0), 30.0)
	advance(game, 7.0)
	check(allies.soldiers.all(func(man): return man.pos.distance_to(game.player) < 190.0), "Sie bleiben beim Spieler")
	add(game, 1, game.player + Vector2(250, 0))
	game.report.dealt.clear()
	advance(game, 1.5)
	check(float(game.report.dealt.get("soldier", 0.0)) > 0.0, "Sie schießen auf den Schwarm")
	check(game.report.rows(game).any(func(row): return row[1] == "SOLDATEN"), "Der Bericht nennt sie beim Namen")
	check(game.world_3d.allies_view.men.all(func(man): return man.visible), "Man sieht sie")
	game.enemies.clear()
	game.events.next_at = 1000.0
	for i in roundi(RunAllies.STAY + 6.0):
		game.enemies.clear()
		game.hp = game.max_hp()
		advance(game, 1.0)
	check(allies.soldiers.is_empty(), "Nach einer Weile ziehen sie ab")
	setup(game)
	game.events.start(game, "rescue")
	game.enemies.clear()
	game.player = -game.allies.camp
	game.player = game.player.limit_length(400.0)
	advance(game, RunEvents.INFO.rescue.time + 4.5)
	check(not game.events.success and game.allies.soldiers.is_empty() and game.crates.is_empty(), "Wer zu spät kommt, bekommt nichts")


## Towers: shoot at the player until he has stood beside them, then at the swarm, for the whole run.
func _test_towers(game: Node) -> void:
	setup(game)
	game.events.start(game, "towers")
	var allies: RunAllies = game.allies
	check(allies.towers.size() == 3 and allies.open_towers().size() == 3, "Drei Türme stehen gegen den Spieler")
	var first: Dictionary = allies.towers[0]
	game.player = first.pos + Vector2(0, 300)
	var fired := false
	for i in roundi(4.0 / STEP):
		advance(game, STEP)
		fired = fired or not game.enemy_shots.is_empty()
	check(fired, "Ein feindlicher Turm schießt")
	for tower in allies.towers.duplicate():
		game.player = tower.pos + Vector2(0, 20)
		game.hp = game.max_hp()
		advance(game, 0.1)
		check(game.player.distance_to(tower.pos) >= RunAllies.TOWER_BODY - 1.0, "Durch einen Turm läuft niemand")
		advance(game, RunAllies.TOWER_HOLD)
		check(tower.ours, "Wer daneben steht, nimmt ihn ein")
	check(game.events.success and game.crates.size() + game.kills > 0, "Alle drei bringen eine Kiste")
	game.events.next_at = 1000.0
	# No level-up in the middle of a check.
	game.level = 60
	add(game, 1, first.pos + Vector2(200, 0))
	game.report.dealt.clear()
	advance(game, 1.5)
	check(float(game.report.dealt.get("tower", 0.0)) > 0.0, "Eingenommene Türme schießen auf den Schwarm")
	check(allies.towers.size() == 3, "Sie bleiben stehen")
	setup(game)
	game.events.start(game, "towers")
	game.allies.towers[0].ours = true
	game.boss_spawned = true
	game.events.update(game, STEP)
	check(game.allies.towers.size() == 1, "Kommt der Boss, bleiben nur die eigenen")


## Building: holds out while it is fought over, repairs afterwards, falls only to a boss.
func _test_outpost(game: Node) -> void:
	for arena: String in ArenaCatalog.ARENA_IDS:
		game.progress.unlocked_goals.assign(UnlockCatalog.GOAL_IDS)
		game.progress.selected_arena = arena
		setup(game)
		game.events.start(game, "outpost")
		check(game.events.type == "outpost" and not game.allies.post.is_empty(), "%s hat ein Gebäude zum Einnehmen" % arena)
	game.progress.selected_arena = "ruins"
	setup(game)
	game.events.start(game, "outpost")
	var post: Dictionary = game.allies.post
	var house: Dictionary = game.city.houses[post.id]
	game.enemies.clear()
	advance(game, 1.0)
	check(game.events.progress == 0.0 and game.event_title.text == "GEBÄUDE EINNEHMEN", "Von weitem gehört es niemandem")
	game.player = post.pos + Vector2(house.half.x + 4.0, 0.0)
	game.city.hurt(game, post.id, post.pos, 99999.0)
	game.city.trample(game, post.pos, CityBlocks.MECH_REACH)
	advance(game, 0.3)
	check(house.standing and CityBlocks.gap_to(house, game.player) >= 17.0, "Es hält stand, und der Mech bleibt draußen")
	for i in roundi(RunEvents.POST_HOLD + 1.0):
		game.enemies.clear()
		game.hp = game.max_hp()
		advance(game, 1.0)
	check(game.events.success and game.allies.post.ours, "Gehaltenes Gebäude gehört dem Spieler")
	game.enemies.clear()
	game.crates.clear()
	game.enemy_shots.clear()
	game.hp = 20.0
	advance(game, 2.0)
	check(game.hp > 20.0 + game.max_hp() * RunAllies.POST_HEAL * 1.8, "Es repariert den Mech: %.1f" % game.hp)
	game.progress.mutations.append("rust")
	game.hp = 20.0
	game.allies._update_post(game, 2.0)
	check(game.hp == 20.0, "Ersatzteilmangel verhindert Reparatur am Stützpunkt")
	game.progress.mutations.erase("rust")
	game.player = Vector2.ZERO
	game.hp = 20.0
	advance(game, 1.0)
	check(game.hp < 21.0, "Aber nur in der Nähe")
	game.city.trample(game, post.pos, RunSimulation.BOSS_REACH)
	advance(game, STEP)
	check(not house.standing and game.allies.post.is_empty(), "Ein Boss walzt es nieder")


func run_tests() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	# Main._ready() randomizes the global generator; seed after adding the scene.
	seed(11)
	game.set_process(false)
	game.progress = ProgressState.new()

	# The tables know every kind.
	for kind in range(10):
		check(SwarmPhysics.KNOCK_SCALE.size() > kind and SwarmPhysics.BODY_RADIUS.size() > kind and EnemySwarm3D.SIZES.size() > kind and EnemySwarm3D.MODEL.size() > kind, "Gegnerart %d ist vollständig" % kind)

	# Rammer: announces the lane, hits whoever stays, misses whoever steps aside.
	setup(game)
	var rammer := add(game, EnemyTraits.RAMMER, Vector2(250, 0))
	advance(game, 0.1)
	check(rammer.get("phase", "") == "windup", "Rammer kündigt an")
	check(game.world_3d.markers.used >= 1, "Rammbahn ist am Boden zu sehen")
	check(game.hp == game.max_hp(), "Ankündigung schadet nicht")
	advance(game, 1.2)
	check(absf(game.hp - game.max_hp() + EnemyTraits.RAM_DAMAGE * Difficulty.bite(game)) < 0.2, "Rammstoß trifft genau einmal")
	setup(game)
	add(game, EnemyTraits.RAMMER, Vector2(250, 0))
	advance(game, EnemyTraits.RAM_WINDUP - 0.2)
	game.player += Vector2(0, 90)
	advance(game, 0.9)
	check(game.hp == game.max_hp(), "Zur Seite treten rettet vor dem Rammstoß")

	# Bomber: the fuse hurts the player, an early kill only hurts the swarm and chains.
	setup(game)
	add(game, EnemyTraits.BOMBER, Vector2(60, 0))
	advance(game, EnemyTraits.FUSE_TIME + 0.1)
	check(absf(game.hp - game.max_hp() + EnemyTraits.BLAST_DAMAGE * Difficulty.bite(game)) < 0.2, "Zündung trifft den Spieler")
	check(game.enemies.is_empty() and game.kills == 1, "Sprengläufer ist nach der Zündung weg")
	setup(game)
	var first := add(game, EnemyTraits.BOMBER, Vector2(200, 0))
	add(game, EnemyTraits.BOMBER, Vector2(270, 0))
	add(game, 0, Vector2(340, 0))
	var far := add(game, 0, Vector2(600, 0))
	first.hp = 0.0
	game.kills = 0
	RunSimulation.process_deaths(game)
	check(game.kills == 3 and game.enemies.size() == 1 and is_same(game.enemies[0], far), "Kettenreaktion räumt genau die Nachbarn ab")
	check(game.hp == game.max_hp(), "Früh zerstörte Sprengläufer schaden dem Spieler nicht")

	# Bearer: the plate stops frontal hits, not explosions or hits from behind.
	setup(game)
	var bearer := add(game, EnemyTraits.BEARER, Vector2(200, 0))
	bearer["heading"] = Vector2.LEFT
	check(is_equal_approx(EnemyTraits.guard(bearer, Vector2.ZERO), EnemyTraits.SHIELD_FACTOR), "Schild deckt die Front")
	check(EnemyTraits.guard(bearer, Vector2(400, 0)) == 1.0 and EnemyTraits.guard(bearer, Vector2(200, 200)) == 1.0, "Seite und Rücken sind offen")
	var full: float = bearer.hp
	WeaponLogic.hit_enemy(game, {"pos": Vector2(180, 0), "vel": Vector2.RIGHT * 500.0, "damage": 20}, bearer)
	check(is_equal_approx(bearer.hp, full - 5.0), "Frontaler Treffer wird geviertelt")
	WeaponLogic.hit_enemy(game, {"pos": Vector2(180, 0), "vel": Vector2.RIGHT * 420.0, "damage": 20, "plasma": true, "splash_radius": 80.0}, bearer)
	check(is_equal_approx(bearer.hp, full - 25.0), "Explosion umgeht den Schild")

	# Special kinds appear one after another, not from the start.
	for i in 400:
		check(EnemyTraits.roll(20.0) == -1, "Keine Spezialgegner am Anfang")
	var seen := {}
	for i in 2000:
		seen[EnemyTraits.roll(200.0)] = true
	check(seen.size() == 4, "Später kommen alle drei Arten: %s" % [seen.keys()])

	setup(game)
	add(game, 0, Vector2(150, 0))
	var prey := add(game, EnemyTraits.HAULER, Vector2(0, 400))
	check(is_same(EnemyTraits.pick_target(game), prey), "Waffen zielen bevorzugt auf den Transporter")

	# Hauler: runs, stays inside, is announced, drops a crate; gone when time runs out.
	setup(game)
	game.events.start(game, "hauler")
	var hauler: Dictionary = game.enemies[0]
	var distance: float = hauler.pos.length()
	advance(game, 3.0)
	check(hauler.pos.length() > distance + 100.0, "Transporter flieht")
	check(game.event_panel.visible and game.event_title.text == "SCHROTT-TRANSPORTER", "Anzeige nennt das Ereignis")
	advance(game, 12.0)
	check(absf(hauler.pos.x) <= 1760.0 and absf(hauler.pos.y) <= 1160.0, "Transporter bleibt in der Arena")
	hauler.hp = 0.0
	advance(game, STEP * 2)
	check(game.events.success and game.crates.size() == 1 and Array(game.motes.kind).has(XpMotes.RING), "Zerstörter Transporter lässt Beute fallen")
	setup(game)
	game.events.start(game, "hauler")
	advance(game, RunEvents.INFO.hauler.time + 0.2)
	check(not game.events.active() and not game.events.success and game.enemies.is_empty() and game.crates.is_empty(), "Entkommener Transporter gibt nichts")

	# Ring: closes around the player, most of it has to fall.
	setup(game)
	game.events.start(game, "ring")
	var size: int = game.events.ring_size
	check(game.enemies.size() == size and size >= 14, "Ring umstellt den Spieler")
	game.enemies = game.enemies.slice(0, size - ceili(size * RunEvents.RING_SHARE))
	advance(game, STEP)
	check(game.events.success and game.crates.size() == 1, "Zerschlagener Ring gibt eine Kiste")

	# Zone: progress only inside.
	setup(game)
	game.events.start(game, "zone")
	advance(game, 1.0)
	check(game.events.progress == 0.0, "Außerhalb der Zone passiert nichts")
	game.player = game.events.target
	game.hp = 50.0
	advance(game, RunEvents.ZONE_HOLD * 0.5)
	check(absf(game.events.progress - 0.5) < 0.03, "Zone füllt sich gleichmäßig")
	check(game.world_3d.markers.cargo.visible, "Kiste steht in der Zone")
	advance(game, RunEvents.ZONE_HOLD * 0.5 + 0.1)
	check(game.events.success, "Gehaltene Zone gibt die Kiste frei")

	_test_rescue(game)
	_test_towers(game)
	_test_outpost(game)

	# Schedule: every type once before the boss, nothing during the fight against him.
	setup(game, 0.0)
	game.events = RunEvents.new()
	var order := []
	for i in 8:
		game.elapsed = game.events.next_at
		game.events.update(game, STEP)
		order.append(game.events.type)
		game.events.finish(game, false, Vector2.INF)
		if game.elapsed + RunEvents.GAP > RunEvents.LAST_AT:
			break
	check(order.size() == RunEvents.TYPES.size(), "Sechs Ereignisse vor dem Boss: %s" % [order])
	check(RunEvents.TYPES.all(func(t): return order.count(t) == 1), "Jedes Ereignis kommt genau einmal: %s" % [order])
	game.events.start(game, "hauler")
	game.boss_spawned = true
	game.events.update(game, STEP)
	check(not game.events.active() and game.enemies.all(func(e): return e.kind != EnemyTraits.HAULER), "Der Boss beendet laufende Ereignisse")

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	if failures == 0:
		print("Ereignis- und Gegner-Tests bestanden")
	quit(1 if failures > 0 else 0)
