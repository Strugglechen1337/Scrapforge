extends SceneTree
# The kit in the hangar: finding, buying, fitting and saving parts, what they do, and how they hang on the mech.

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

func fit(id: String) -> void:
	game.progress.fitted = {MechParts.DEFS[id].slot: id}

func fresh() -> void:
	game.start_game()
	game.elapsed = 5.0
	game.enemies.clear()
	game.city.clear()

func enemy(at: Vector2) -> Dictionary:
	var out := RunSimulation.make_enemy(0, at)
	game.enemies.append(out)
	out.hp = 100000.0
	out.speed = 0.0
	return out

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.progress = ProgressState.new()
	var progress: ProgressState = game.progress

	for id: String in MechParts.DEFS:
		check(MechParts.DEFS[id].slot in MechParts.SLOTS and MechParts.picture(id) != null and ComicLook.mesh("kit_" + id) != null, id + " hat Platz, Bild und Modell")
		check(MechParts.legendary(id) != MechParts.DEFS[id].has("price"), id + ": entweder legendär oder zu kaufen")

	# Buying and saving.
	progress.scrap = 800
	check(not progress.buy_part("omega"), "Legendäres ist nicht zu kaufen")
	check(progress.buy_part("track") and progress.scrap == 300 and progress.fitted.legs == "track", "ein Kauf kostet und wird eingebaut")
	check(not progress.buy_part("track") and not progress.buy_part("jets"), "nichts doppelt und nichts ohne Schrott")
	var path := "user://parts_test.cfg"
	progress.save(path)
	var other := ProgressState.new()
	other.load_from(path)
	check(other.parts == progress.parts and other.fitted == progress.fitted, "Bauteile werden gespeichert")

	# Numbers.
	progress.fitted = {}
	var hull := progress.max_hp_bonus()
	var speed := progress.speed_multiplier()
	fit("track")
	check(progress.max_hp_bonus() == hull + 35.0 and progress.speed_multiplier() < speed, "Ketten: mehr Hülle, weniger Tempo")
	progress.worn = "salvaged"
	check(progress.max_hp_bonus() == hull and progress.part("legs") == "", "in fremden Maschinen zählen sie nicht")
	progress.worn = ""
	progress.borrow({"chassis": "colossus", "arena": "ruins", "pilot": "rex", "mutations": []})
	check(progress.part("legs") == "" and progress.part_sum("hull") == 0.0, "im Tageseinsatz auch nicht")
	progress.give_back()

	# In the fight.
	for entry: Array in [["rockets", "rack", 3.0], ["drones", "wasp", 3.0], ["zeus", "zeus", 3.0]]:
		fit(entry[0])
		fresh()
		enemy(game.player + Vector2(190, 0))
		seconds(entry[2])
		check(game.report.dealt.get(entry[1], 0.0) > 0.0, entry[0] + " schießt von selbst")
	fit("shield")
	fresh()
	var before: float = game.hp
	game.weapons.damage(game, 20.0)
	check(game.hp == before, "der Schildprojektor fängt den ersten Treffer")
	seconds(1.0)
	game.weapons.damage(game, 20.0)
	check(game.hp < before, "den nächsten nicht")
	fit("reactive")
	fresh()
	var foe := enemy(game.player + Vector2(80, 0))
	game.weapons.damage(game, 5.0)
	check(game.report.dealt.get("reactive", 0.0) > 0.0 and foe.has("knock"), "Reaktivpanzer sprengt zurück")
	fit("recovery")
	fresh()
	game.hp = 50.0
	game.kills += 10
	seconds(0.05)
	check(game.hp > 52.0, "Abschüsse reparieren")
	fit("phoenix")
	fresh()
	game.hp = 0.0
	seconds(0.05)
	check(game.pilot.phase == PilotRun.SEATED and game.hp > 0.0, "der Phönix-Reaktor richtet den Mech wieder auf")
	seconds(3.0)
	game.hp = 0.0
	seconds(0.05)
	check(game.pilot.falling(), "aber nur einmal")
	fit("emp")
	fresh()
	foe = enemy(game.player + Vector2(200, 0))
	check(RunAbility.kind(game) == "emp" and game.ability.try_use(game) and foe.chill > 0.0, "der Knopf löst das Spezialteil aus")
	fit("slowmo")
	fresh()
	check(game.ability.try_use(game) and game.ability.foe_pace() < 1.0, "Zeitlupe bremst den Schwarm")

	# On the mech.
	progress.fitted = {"legs": "track", "reactor": "cooling", "shoulder": "drones", "armor": "titan", "special": "emp"}
	fresh()
	for i in 3:
		await process_frame
		game._process(0.016)
	var robot: Robot3D = game.world_3d.robot
	check(robot.kit.nodes.size() == 2 + 1 + 2 + 2 + 4 + 1, "alle Teile hängen am Mech")
	check(not robot.chassis["thigh_l"].visible, "Ketten ersetzen die Beine")
	progress.fitted = {}
	game._process(0.016)
	check(robot.kit.nodes.is_empty() and robot.chassis["thigh_l"].visible, "und lassen sich wieder abbauen")
	for id: String in ChassisCatalog.CHASSIS_IDS:
		progress.selected_chassis = id
		progress.fitted = {"legs": "spider", "reactor": "phoenix", "shoulder": "zeus", "armor": "omega", "special": "artillery"}
		game._process(0.016)
		check(robot.kit.nodes.size() == 4 + 1 + 2 + 4 + 1, id + " trägt sie auch")
	progress.selected_chassis = "colossus"

	# Reward.
	progress.fitted = {}
	progress.parts.clear()
	fresh()
	game.show_end(true)
	check(progress.parts.size() == 1 and game.new_parts == progress.parts and progress.fitted.size() == 1, "ein Sieg bringt ein Bauteil, es sitzt gleich")
	game.show_menu()
	fresh()
	game.hp = 0.0
	game.show_end(false)
	check(progress.parts.size() == 1, "eine Niederlage keins")
	RunMode.start(game, "salvage")
	game.show_end(true)
	check(progress.parts.size() == 3, "eine Bergung gleich zwei")
	progress.parts.assign(MechParts.DEFS.keys())
	var scrap := progress.scrap
	fresh()
	game.show_end(true)
	check(progress.scrap >= scrap + MechParts.NOTHING_NEW, "wer alles hat, bekommt Schrott")

	game.hangar_tab = "parts"
	for slot: String in MechParts.SLOTS:
		game.parts_slot = slot
		game.show_hangar()
		check(game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("part_id")).size() == MechParts.of_slot(slot).size(), slot + " zeigt alle Teile")
	game.hangar_tab = "mech"

	game.queue_free()
	await process_frame
	print("BAUTEILE: ", "FEHLER" if failed else "OK")
	quit(1 if failed else 0)
