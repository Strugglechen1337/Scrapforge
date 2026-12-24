class_name MutationScreen
extends RefCounted
## Between menu and run: which handicaps the player takes on for more scrap.

const CARD := Vector2(278, 222)


static func show(game, focus_on := -1) -> void:
	game.mode = "mutations"
	game.clear_ui()
	game.mutation_buttons.clear()
	var active: Array[String] = game.progress.mutations
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.016, 0.024, 0.74)
	game.panel.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := ForgeTitle.new("MUTATIONEN", 84, "steel")
	head.position = Vector2(240, 22)
	head.size = Vector2(800, 96)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)
	var about: Label = game.heading("Erschwere dir den Einsatz und bring mehr Schrott nach Hause. Bis zu %d zugleich, keine ist auch in Ordnung." % Mutations.MAX_ACTIVE, 19, Color("c9d3dc"), HORIZONTAL_ALIGNMENT_CENTER)
	about.position = Vector2(140, 122)
	about.custom_minimum_size = Vector2(1000, 0)
	game.panel.add_child(about)
	ScrapUI.anchor_horizontal(about, 0.5)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.position = Vector2(60, 170)
	grid.custom_minimum_size = Vector2(1160, 0)
	game.panel.add_child(grid)
	ScrapUI.anchor_horizontal(grid, 0.5)
	for i in Mutations.IDS.size():
		var card := _card(game, i)
		grid.add_child(card)
		game.mutation_buttons.append(card)

	var bonus: Label = game.heading("SCHROTT-BONUS  +%d %%" % roundi(Mutations.scrap_bonus(active) * 100.0), 27, ScrapUI.CYAN if not active.is_empty() else ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	bonus.position = Vector2(440, 640)
	bonus.custom_minimum_size = Vector2(400, 0)
	bonus.add_theme_font_override("font", ScrapUI.font(700, 1))
	game.panel.add_child(bonus)
	ScrapUI.anchor_horizontal(bonus, 0.5)
	var start: Button = game.button("EINSATZ STARTEN", game.start_game, ScrapUI.ORANGE, Vector2(400, 64))
	start.set_meta("start", true)
	start.add_theme_font_size_override("font_size", 28)
	start.add_theme_font_override("font", ScrapUI.font(700, 1))
	start.position = Vector2(440, 692)
	game.panel.add_child(start)
	ScrapUI.anchor_horizontal(start, 0.5)
	var back: Button = game.button("ZURÜCK", game.show_menu, ScrapUI.CYAN, Vector2(200, 52))
	back.position = Vector2(60, 698)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	var row: Array[Button] = [back, start]
	game.wire_horizontal_focus(row)
	(start if focus_on < 0 else game.mutation_buttons[focus_on]).grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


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
	var glyph := ScrapUI.Glyph.new(info.icon, Color("ffc873") if chosen else Color("b9c6d0"), 46)
	glyph.position = Vector2(20, 18)
	glyph.size = Vector2(46, 46)
	body.add_child(glyph)
	GameHUD._on(body, "+%d %%" % roundi(info.scrap * 100.0), Vector2(w - 130, 14), 28, ScrapUI.CYAN, 110, HORIZONTAL_ALIGNMENT_RIGHT)
	GameHUD._on(body, "SCHROTT", Vector2(w - 130, 45), 13, ScrapUI.TEXT_MUTED, 110, HORIZONTAL_ALIGNMENT_RIGHT)
	GameHUD._on(body, info.title, Vector2(20, 80), 22, Color.WHITE)
	_line(body, info.bad, 112.0, Color("ffd9cf") if chosen else Color("ff8a72"))
	if not info.good.is_empty():
		_line(body, info.good, 154.0, Color("d6ffc9") if chosen else UpgradeScreen.GAIN)
	if chosen:
		GameHUD._on(body, "AKTIV", Vector2(w - 130, 192), 14, Color("ffc873"), 110, HORIZONTAL_ALIGNMENT_RIGHT)
	for node in card.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


static func _line(body: Control, text: String, y: float, color: Color) -> void:
	var label := GameHUD._on(body, text, Vector2(20, y), 17, color, CARD.x - 40)
	label.add_theme_font_override("font", ScrapUI.font(600, 0))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", -2)
	label.size.x = CARD.x - 40
