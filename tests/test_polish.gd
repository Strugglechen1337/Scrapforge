extends SceneTree
## Swarm waves, the words across the screen, button hints per device, build overview, picks before the start.

const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FEHLER: ", message)


func setup(game: Node, at: float) -> void:
	game.start_game()
	game.state.levels = {}
	game.enemies.clear()
	game.elapsed = at
	game.spawn_clock = 0.0
	game.next_elite_at = 1000.0
	game.next_magnet = 1000.0
	game.events.next_at = 1000.0


## Enemies that arrive within `seconds`, without moving anything.
func arrivals(game: Node, at: float, seconds: float) -> Array:
	setup(game, at)
	var came := []
	for i in roundi(seconds / STEP):
		game.elapsed += STEP
		RunSimulation.spawn_waves(game, STEP)
		came.append_array(game.enemies)
		game.enemies.clear()
	return came


func press(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)


func words(node: Node) -> String:
	var out := PackedStringArray()
	for child in node.find_children("*", "", true, false):
		if child is Label or child is Button or child is RichTextLabel:
			out.append(child.text)
	return "\n".join(out)


func run_tests() -> void:
	seed(5)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.progress = ProgressState.new()
	await process_frame

	# A wave comes from one side, faster than usual, and leaves a breather.
	var first := RunSimulation.SURGE_FIRST
	var calm := arrivals(game, first - 9.0, 8.0).size()
	var push := arrivals(game, first, 8.0)
	check(push.size() > calm * 1.8, "Die Welle ist dichter: %d gegen %d" % [push.size(), calm])
	var side := Vector2.from_angle(game.surge_side)
	check(push.all(func(e): return (e.pos - game.player).normalized().dot(side) > 0.6), "Die Welle kommt von einer Seite")
	check(game.banner.get("text", "") == "SCHWARMWELLE", "Die Welle wird angesagt")
	var rest := arrivals(game, first + RunSimulation.SURGE_TIME + 0.1, 6.0).size()
	check(rest * 1.6 < calm, "Danach ist Luft: %d" % rest)
	setup(game, first + 1.0)
	game.boss_spawned = true
	check(RunSimulation.pace(game) == 1.0 and not RunSimulation.surging(game), "Keine Welle neben dem Boss")

	# The boss is named.
	setup(game, 200.0)
	game.enemies.clear()
	RunSimulation.spawn_boss(game)
	check(game.banner.text in BossAttacks.NAMES.values() and game.banner.danger, "Der Boss wird mit Namen angesagt")
	game.start_game()
	check(game.banner.from == 0.0 and game.banner.hint.contains("Laufen"), "Der erste Einsatz erklärt die Steuerung")
	game.progress.stats["runs_completed"] = RunBanner.LESSONS
	game.start_game()
	check(game.banner.text == ArenaCatalog.get_def(game.progress.selected_arena).title, "Später genügt der Ort")

	# Hints follow what the player holds.
	game.progress.selected_chassis = "striker"
	game.show_settings()
	await process_frame
	press(JOY_BUTTON_DPAD_DOWN)
	await process_frame
	await process_frame
	check(InputHints.now() == InputHints.PAD and words(game.panel).contains("[B]"), "Controller: Taste B")
	key(KEY_DOWN)
	await process_frame
	await process_frame
	check(InputHints.now() == InputHints.KEYS and words(game.panel).contains("[ESC]"), "Tastatur: ESC")

	# Damage numbers can be switched off.
	var numbers: Array = game.panel.find_children("*", "CheckButton", true, false).filter(func(b): return b.has_meta("numbers"))
	check(numbers.size() == 1, "Schalter für Schadenszahlen")
	CombatEffects3D.numbers = false
	setup(game, 50.0)
	var before: int = game.world_3d.effects_3d.effects.size()
	game.world_3d.effects_3d.damage(Vector2.ZERO, 40)
	check(game.world_3d.effects_3d.effects.size() == before, "Ohne Zahlen bleibt das Bild frei")
	CombatEffects3D.numbers = true

	# Pause shows the build, the end shows who did the work.
	game.state.levels = {"minigun": 5, "rocket": 2}
	var foe: Dictionary = game.make_enemy(0, Vector2(200, 0))
	foe.hp = 500.0
	foe.max_hp = 500.0
	DamageReport.hit(game, foe, 90.0, "minigun")
	DamageReport.hit(game, foe, 10.0, "rocket")
	game.show_pause()
	await process_frame
	var built: Array = game.panel.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("module"))
	check(built.size() == 2 and built[0].get_meta("module") == "minigun", "Pause zeigt den Aufbau")
	game.show_end(false)
	await process_frame
	check(words(game.panel).contains("90 %") and words(game.panel).contains("10 %"), "Das Ende zeigt den Schaden je Waffe")

	# Mech, pilot and arena can be changed before the start; locked ones are skipped.
	game.show_mutations()
	await process_frame
	var crew: Array = game.panel.get_node("Crew").get_children()
	check(crew.size() == 3, "Drei Wahlen vor dem Start")
	var pilot: String = game.progress.selected_pilot
	crew[1].pressed.emit()
	await process_frame
	check(game.progress.selected_pilot != pilot and PilotCatalog.IDS.has(game.progress.selected_pilot), "Pilot gewechselt")
	check(root.gui_get_focus_owner() == game.panel.get_node("Crew").get_child(1), "Die Auswahl bleibt stehen")
	for i in 6:
		var mech: Button = game.panel.get_node("Crew").get_child(0)
		if not mech.disabled:
			mech.pressed.emit()
			await process_frame
		check(game.progress.is_chassis_unlocked(game.progress.selected_chassis), "Nur freigeschaltete Mechs")
	# The two small pictures replace the big one, and only here.
	var lenses: Portraits3D = game.world_3d.portraits
	check(lenses.running and root.disable_3d and lenses.pilot.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "Mech und Pilot sind im Bild")
	for arena: String in ArenaCatalog.ARENA_IDS:
		check(MutationScreen._photo(arena) != null, "Bild der Arena %s" % arena)
	game.start_game()
	game.world_3d.update_view()
	check(not lenses.running and not root.disable_3d and lenses.mech.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Im Einsatz zeichnet wieder die große Kamera")

	print("test_polish: %d Fehler" % failures)
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await process_frame
	quit(1 if failures else 0)
