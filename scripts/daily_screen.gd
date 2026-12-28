class_name DailyScreen
extends RefCounted
## The mission of the day: what everybody plays today, and the own best result so far.


static func show(game, week := false) -> void:
	var progress: ProgressState = game.progress
	if game.daily.is_empty() or game.daily.has("week") != week:
		game.daily = DailyRun.week_mission(DailyRun.this_week()) if week else DailyRun.mission(DailyRun.today())
	var daily: Dictionary = game.daily
	# The pictures show the machine of the mission. show_menu() gives everything back.
	progress.borrow(daily)
	game.mode = "daily"
	game.clear_ui()
	MutationScreen._backdrop(game)
	var head := ForgeTitle.new("WOCHENEINSATZ" if week else "TAGESEINSATZ", 60, "steel")
	head.position = Vector2(240, 4)
	head.size = Vector2(800, 68)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)
	var date := GameHUD._on(game.panel, ("AB %s  ·  DIESE WOCHE FÜR ALLE GLEICH, DREI REGELN" if week else "%s  ·  HEUTE FÜR ALLE GLEICH, OHNE HANGAR-UPGRADES") % DailyRun.written(daily.day), Vector2(240, 70), 19, Color("ffc873"), 800, HORIZONTAL_ALIGNMENT_CENTER)
	ScrapUI.anchor_horizontal(date, 0.5)

	var row := MutationScreen._crew(game)
	row.position.y = 106
	game.panel.add_child(row)
	ScrapUI.anchor_horizontal(row, 0.5)
	for card: Button in row.get_children():
		card.disabled = true
		card.focus_mode = Control.FOCUS_NONE
		# Nothing can be changed here.
		for label in card.find_children("*", "Label", true, false):
			if label.text.begins_with("WECHSELN") or label.text.begins_with("NÄCHSTER") or label.text.begins_with("WAFFE") or label.text.ends_with("FREI"):
				(label.get_parent() if label.get_parent() is PanelContainer else label).visible = false

	var facts := HBoxContainer.new()
	facts.position = Vector2(60, 482)
	facts.add_theme_constant_override("separation", 16)
	game.panel.add_child(facts)
	ScrapUI.anchor_horizontal(facts, 0.5)
	var combo: Dictionary = WeaponCombos.DEFS[daily.combo]
	var guns := " + ".join(daily.weapons.map(func(id): return game.definitions[id].title.to_upper()))
	_fact(facts, "STARTWAFFEN  ·  KOMBO %s" % combo.title, guns, combo.text, "", ScrapUI.VIOLET.lightened(0.25), daily.mutations.size())
	for id: String in daily.mutations:
		var rule: Dictionary = Mutations.DEFS[id]
		_fact(facts, "REGEL", rule.title, rule.bad, rule.good, ScrapUI.ORANGE, daily.mutations.size())

	var note: Dictionary = progress.weekly_log if week else progress.daily_log
	var played: bool = note.day == daily.day and note.tries > 0
	var best := GameHUD._on(game.panel, ("DEIN BESTWERT DER WOCHE   %s" if week else "DEIN BESTWERT HEUTE   %s") % (DailyRun.grouped(note.best) + " PUNKTE" if played else "NOCH KEINER"), Vector2(60, 640), 26, ScrapUI.CYAN if played else Color("c9d3dc"), 640)
	ScrapUI.anchor_horizontal(best, 0.5)
	var more := "Boss: %s.  " % BossAttacks.NAMES[daily.boss].capitalize()
	more += "Versuche: %d.  " % note.tries if played else ""
	more += "Belohnung schon abgeholt." if played and note.paid else "Ein Sieg bringt %d Schrott und ein Bauteil." % DailyRun.WEEK_REWARD if week else "Eine Runde über 1 Minute bringt %d Schrott." % DailyRun.REWARD
	var about := GameHUD._on(game.panel, more, Vector2(60, 672), 17, Color("d5dde4"), 700)
	about.add_theme_font_override("font", ScrapUI.font(600, 0))
	ScrapUI.anchor_horizontal(about, 0.5)

	var back: Button = game.button("ZURÜCK", game.show_menu, ScrapUI.CYAN, Vector2(200, 60))
	back.position = Vector2(60, 712)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	var other: Button = game.button("ZUM TAGESEINSATZ" if week else "ZUM WOCHENEINSATZ", func(): show(game, not week), ScrapUI.CYAN, Vector2(330, 60))
	other.set_meta("week", true)
	other.position = Vector2(276, 712)
	game.panel.add_child(other)
	ScrapUI.anchor_horizontal(other, 0.5)
	var start: Button = game.button("EINSATZ STARTEN", func(): DailyRun.launch(game), ScrapUI.ORANGE, Vector2(428, 66))
	start.set_meta("start", true)
	start.add_theme_font_size_override("font_size", 28)
	start.add_theme_font_override("font", ScrapUI.font(700, 1))
	start.position = Vector2(792, 706)
	game.panel.add_child(start)
	ScrapUI.anchor_horizontal(start, 0.5)
	var both: Array[Button] = [back, other, start]
	game.wire_horizontal_focus(both)
	start.grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


static func _fact(row: HBoxContainer, what: String, title: String, first: String, second: String, tint: Color, rules: int) -> void:
	var wide := 440.0 if row.get_child_count() == 0 else 344.0
	if DailyRun.WEEK_RULES == rules:
		wide = 344.0 if row.get_child_count() == 0 else 256.0
	var plate := Panel.new()
	plate.custom_minimum_size = Vector2(wide, 140)
	plate.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.045, 0.075, 0.94), tint, 2, 10))
	row.add_child(plate)
	GameHUD._on(plate, what, Vector2(18, 12), 15, tint)
	GameHUD._on(plate, title, Vector2(18, 34), 24, Color.WHITE)
	var y := 72.0
	for text: String in [first, second]:
		if text.is_empty():
			continue
		var line := GameHUD._on(plate, text, Vector2(18, y), 17, Color("d5dde4") if y < 80.0 else UpgradeScreen.GAIN)
		line.add_theme_font_override("font", ScrapUI.font(600, 0))
		if wide < 300.0:
			line.add_theme_font_size_override("font_size", 14)
		elif rules == DailyRun.WEEK_RULES:
			line.add_theme_font_size_override("font_size", 15)
		y += 26.0
