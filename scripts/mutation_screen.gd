class_name MutationScreen
extends RefCounted
## Between menu and run: how hard it gets and which handicaps the player takes on for more scrap.

const CARD := Vector2(278, 170)


## Values of `focus_on` from here down mean the choice of mech, pilot and arena.
const CREW := -100


static func show(game, focus_on := -1) -> void:
	game.mode = "mutations"
	game.clear_ui()
	game.mutation_buttons.clear()
	var active: Array[String] = game.progress.mutations
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.016, 0.024, 0.74)
	game.panel.add_child(shade)
	ScrapUI.cover(shade)
	var head := ForgeTitle.new("EINSATZ PLANEN", 62, "steel")
	head.position = Vector2(240, 6)
	head.size = Vector2(800, 70)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)
	var about: Label = game.heading("%s  Dazu bis zu %d Mutationen für mehr Schrott." % [Difficulty.of(game).hint, Mutations.MAX_ACTIVE], 18, Color("c9d3dc"), HORIZONTAL_ALIGNMENT_CENTER)
	about.position = Vector2(140, 130)
	about.custom_minimum_size = Vector2(1000, 0)
	game.panel.add_child(about)
	ScrapUI.anchor_horizontal(about, 0.5)

	var stages := HBoxContainer.new()
	stages.position = Vector2(330, 78)
	stages.add_theme_constant_override("separation", 10)
	game.panel.add_child(stages)
	ScrapUI.anchor_horizontal(stages, 0.5)
	game.difficulty_buttons.clear()
	for i in Difficulty.LEVELS.size():
		var stage: Dictionary = Difficulty.LEVELS[i]
		var chosen: bool = game.progress.difficulty == i
		var pick: Button = game.button(stage.title + ("" if stage.scrap == 0.0 else "  +%d %%" % roundi(stage.scrap * 100.0)), func():
			game.progress.difficulty = i
			game.progress.save()
			show(game, -2 - i)
		, ScrapUI.CYAN if chosen else ScrapUI.ORANGE, Vector2(200, 46))
		GameMenus._mark_selected(pick, chosen)
		pick.add_theme_font_size_override("font_size", 19)
		pick.set_meta("difficulty", i)
		stages.add_child(pick)
		game.difficulty_buttons.append(pick)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	grid.position = Vector2(60, 166)
	grid.custom_minimum_size = Vector2(1160, 0)
	game.panel.add_child(grid)
	ScrapUI.anchor_horizontal(grid, 0.5)
	for i in Mutations.IDS.size():
		var card := _card(game, i)
		grid.add_child(card)
		game.mutation_buttons.append(card)

	game.panel.add_child(_crew(game))
	ScrapUI.anchor_horizontal(game.panel.get_child(-1), 0.5)

	var bonus: Label = game.heading("SCHROTT-BONUS  +%d %%" % roundi((Mutations.scrap_bonus(active) + Difficulty.of(game).scrap) * 100.0), 27, ScrapUI.CYAN if not active.is_empty() or game.progress.difficulty > 0 else ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	bonus.position = Vector2(440, 622)
	bonus.custom_minimum_size = Vector2(400, 0)
	bonus.add_theme_font_override("font", ScrapUI.font(700, 1))
	game.panel.add_child(bonus)
	ScrapUI.anchor_horizontal(bonus, 0.5)
	var start: Button = game.button("EINSATZ STARTEN", game.start_game, ScrapUI.ORANGE, Vector2(400, 64))
	start.set_meta("start", true)
	start.add_theme_font_size_override("font_size", 28)
	start.add_theme_font_override("font", ScrapUI.font(700, 1))
	start.position = Vector2(440, 676)
	game.panel.add_child(start)
	ScrapUI.anchor_horizontal(start, 0.5)
	var back: Button = game.button("ZURÜCK", game.show_menu, ScrapUI.CYAN, Vector2(200, 52))
	back.position = Vector2(60, 682)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	var row: Array[Button] = [back, start]
	game.wire_horizontal_focus(row)
	var chosen_one: Button = start
	if focus_on <= CREW:
		chosen_one = game.panel.get_node("Crew").get_child(CREW - focus_on)
	elif focus_on < -1:
		chosen_one = game.difficulty_buttons[-2 - focus_on]
	elif focus_on >= 0:
		chosen_one = game.mutation_buttons[focus_on]
	chosen_one.grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


## Who goes in, and where: a press takes the next one that is unlocked. The hangar has the details.
static func _crew(game) -> HBoxContainer:
	var progress: ProgressState = game.progress
	var row := HBoxContainer.new()
	row.name = "Crew"
	row.position = Vector2(60, 536)
	row.add_theme_constant_override("separation", 16)
	var mechs: Array = ChassisCatalog.CHASSIS_IDS.filter(func(id): return progress.is_chassis_unlocked(id))
	var arenas: Array = ArenaCatalog.ARENA_IDS.filter(func(id): return progress.is_arena_unlocked(id))
	var entries := [
		["MECH", str(ChassisCatalog.get_def(progress.selected_chassis).title).get_slice(" ", 0), mechs, ChassisCatalog.CHASSIS_IDS.size(), progress.selected_chassis, func(id): progress.selected_chassis = id],
		["PILOT", PilotCatalog.get_def(progress.selected_pilot).title, PilotCatalog.IDS, PilotCatalog.IDS.size(), progress.selected_pilot, func(id): progress.selected_pilot = id],
		["ARENA", ArenaCatalog.get_def(progress.selected_arena).title, arenas, ArenaCatalog.ARENA_IDS.size(), progress.selected_arena, func(id): progress.selected_arena = id],
	]
	for i in entries.size():
		var entry: Array = entries[i]
		var open: Array = entry[2]
		var pick: Button = game.button("", func():
			entry[5].call(open[(open.find(entry[4]) + 1) % open.size()])
			progress.save()
			show(game, CREW - i)
		, ScrapUI.CYAN, Vector2(376, 70))
		pick.set_meta("crew", entry[0])
		pick.disabled = open.size() < 2
		GameHUD._on(pick, entry[0], Vector2(22, 9), 14, ScrapUI.CYAN)
		GameHUD._on(pick, entry[1], Vector2(22, 27), 25, Color.WHITE)
		GameHUD._on(pick, "%d VON %d FREI" % [open.size(), entry[3]], Vector2(200, 9), 13, ScrapUI.TEXT_MUTED, 154, HORIZONTAL_ALIGNMENT_RIGHT)
		if open.size() > 1:
			GameHUD._on(pick, "WECHSELN  »", Vector2(200, 34), 16, Color("c9d3dc"), 154, HORIZONTAL_ALIGNMENT_RIGHT)
		for node in pick.find_children("*", "Control", true, false):
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pick)
	return row


static func _card(game, index: int) -> Button:
	var id: String = Mutations.IDS[index]
	var info: Dictionary = Mutations.DEFS[id]
	var active: Array[String] = game.progress.mutations
	var chosen := id in active
	var full := active.size() >= Mutations.MAX_ACTIVE and not chosen
	var card: Button = game.button("", func():
		game.progress.toggle_mutation(id)
		game.progress.save()
		show(game, index)
	, ScrapUI.ORANGE, CARD)
	card.set_meta("mutation_id", id)
	if chosen:
		var lit := ScrapUI.button_style(ScrapUI.ORANGE, 2)
		card.add_theme_stylebox_override("normal", lit)
		card.add_theme_stylebox_override("hover", lit)
	var body := Control.new()
	body.size = CARD
	body.modulate.a = 0.45 if full else 1.0
	card.add_child(body)
	var w := CARD.x
	var glyph := ScrapUI.Glyph.new(info.icon, Color("ffc873") if chosen else Color("b9c6d0"), 42)
	glyph.position = Vector2(20, 14)
	glyph.size = Vector2(42, 42)
	body.add_child(glyph)
	GameHUD._on(body, "+%d %%" % roundi(info.scrap * 100.0), Vector2(w - 130, 14), 28, ScrapUI.CYAN, 110, HORIZONTAL_ALIGNMENT_RIGHT)
	GameHUD._on(body, "SCHROTT", Vector2(w - 130, 45), 13, ScrapUI.TEXT_MUTED, 110, HORIZONTAL_ALIGNMENT_RIGHT)
	GameHUD._on(body, info.title, Vector2(20, 60), 22, Color.WHITE)
	_line(body, info.bad, 89.0, Color("ffd9cf") if chosen else Color("ff8a72"))
	if not info.good.is_empty():
		_line(body, info.good, 128.0, Color("d6ffc9") if chosen else UpgradeScreen.GAIN)
	if chosen:
		GameHUD._on(body, "AKTIV", Vector2(w - 130, 62), 15, Color("ffc873"), 110, HORIZONTAL_ALIGNMENT_RIGHT)
	for node in card.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


static func _line(body: Control, text: String, y: float, color: Color) -> void:
	var label := GameHUD._on(body, text, Vector2(20, y), 17, color, CARD.x - 40)
	label.add_theme_font_override("font", ScrapUI.font(600, 0))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", -2)
	label.size.x = CARD.x - 40
