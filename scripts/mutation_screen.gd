class_name MutationScreen
extends RefCounted
## The briefing between menu and run: a picture of the mech, the pilot and the ground they go to, how
## hard it gets and which handicaps the player takes on for more scrap.

const CARD := Vector2(278, 84)
const TALL := 360.0
## Height of the pictures; below them stands what there is to know.
const PICTURE := 262.0
const NEXT_MECH := "NÄCHSTER: %s"

## Values of `focus_on` from here down mean the choice of mech, pilot and arena.
const CREW := -100


static func show(game, focus_on := -1) -> void:
	game.mode = "mutations"
	game.clear_ui()
	game.mutation_buttons.clear()
	var active: Array[String] = game.progress.mutations
	_backdrop(game)
	var head := ForgeTitle.new("EINSATZ PLANEN", 54, "steel")
	head.position = Vector2(240, 4)
	head.size = Vector2(800, 64)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)

	var kind: Button = game.button("", func(): ModeScreen.show(game), ScrapUI.CYAN, Vector2(300, 54))
	kind.set_meta("mode_choice", true)
	kind.position = Vector2(60, 12)
	game.panel.add_child(kind)
	ScrapUI.anchor_horizontal(kind, 0.5)
	GameHUD._on(kind, "EINSATZART", Vector2(18, 5), 12, ScrapUI.CYAN)
	GameHUD._on(kind, RunMode.info(game.progress.selected_mode).title, Vector2(18, 19), 22, Color.WHITE)
	GameHUD._on(kind, "WECHSELN  »", Vector2(160, 17), 15, Color("ffc873"), 122, HORIZONTAL_ALIGNMENT_RIGHT)
	for label in kind.get_children():
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	game.panel.add_child(_crew(game))
	ScrapUI.anchor_horizontal(game.panel.get_child(-1), 0.5)

	var stages := HBoxContainer.new()
	stages.position = Vector2(60, 450)
	stages.add_theme_constant_override("separation", 8)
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
		, ScrapUI.CYAN if chosen else ScrapUI.ORANGE, Vector2(188, 48))
		GameMenus._mark_selected(pick, chosen)
		pick.add_theme_font_size_override("font_size", 19)
		pick.set_meta("difficulty", i)
		stages.add_child(pick)
		game.difficulty_buttons.append(pick)
	var about: Label = game.heading("%s\nDazu bis zu %d Mutationen für mehr Schrott." % [Difficulty.of(game).hint, Mutations.MAX_ACTIVE], 16, Color("c9d3dc"))
	about.position = Vector2(662, 450)
	about.custom_minimum_size = Vector2(558, 48)
	about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	about.add_theme_constant_override("line_spacing", -1)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.panel.add_child(about)
	ScrapUI.anchor_horizontal(about, 0.5)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	grid.position = Vector2(60, 508)
	grid.custom_minimum_size = Vector2(1160, 0)
	game.panel.add_child(grid)
	ScrapUI.anchor_horizontal(grid, 0.5)
	for i in Mutations.IDS.size():
		var card := _card(game, i)
		grid.add_child(card)
		game.mutation_buttons.append(card)

	var back: Button = game.button("ZURÜCK", game.show_menu, ScrapUI.CYAN, Vector2(200, 60))
	back.position = Vector2(60, 704)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	var share := Mutations.scrap_bonus(active) + float(Difficulty.of(game).scrap)
	var bonus: Label = game.heading("SCHROTT-BONUS  +%d %%" % roundi(share * 100.0), 26, ScrapUI.CYAN if share > 0.0 else ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	bonus.position = Vector2(276, 716)
	bonus.custom_minimum_size = Vector2(500, 0)
	bonus.add_theme_font_override("font", ScrapUI.font(700, 1))
	game.panel.add_child(bonus)
	ScrapUI.anchor_horizontal(bonus, 0.5)
	var start: Button = game.button("EINSATZ STARTEN", func(): RunMode.start(game, game.progress.selected_mode), ScrapUI.ORANGE, Vector2(428, 66))
	start.set_meta("start", true)
	start.add_theme_font_size_override("font_size", 28)
	start.add_theme_font_override("font", ScrapUI.font(700, 1))
	start.position = Vector2(792, 701)
	game.panel.add_child(start)
	ScrapUI.anchor_horizontal(start, 0.5)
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


static func _photo(arena: String) -> Texture2D:
	return load("res://assets/ui/arena_%s.webp" % arena)


## The ground of the run, large and dim behind everything.
static func _backdrop(game) -> void:
	var picture := TextureRect.new()
	picture.texture = _photo(game.progress.selected_arena)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.modulate = Color(0.20, 0.22, 0.26)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.panel.add_child(picture)
	ScrapUI.cover(picture)


## Who goes in, and where: a press takes the next one that is unlocked. The hangar has the details.
static func _crew(game) -> HBoxContainer:
	var progress: ProgressState = game.progress
	var row := HBoxContainer.new()
	row.name = "Crew"
	row.position = Vector2(60, 78)
	row.add_theme_constant_override("separation", 16)
	var mech := ChassisCatalog.get_def(progress.selected_chassis)
	var pilot := PilotCatalog.get_def(progress.selected_pilot)
	var arena := ArenaCatalog.get_def(progress.selected_arena)
	var mechs: Array = ChassisCatalog.CHASSIS_IDS.filter(func(id): return progress.is_chassis_unlocked(id))
	var arenas: Array = ArenaCatalog.ARENA_IDS.filter(func(id): return progress.is_arena_unlocked(id))
	var portraits: Portraits3D = game.world_3d.portraits if is_instance_valid(game.world_3d) else null
	var entries := [
		{"what": "MECH", "wide": Portraits3D.MECH.x, "title": mech.title, "role": mech.role, "open": mechs, "all": ChassisCatalog.CHASSIS_IDS, "now": progress.selected_chassis,
			"take": func(id): progress.selected_chassis = id, "picture": portraits.mech.get_texture() if portraits else null},
		{"what": "PILOT", "wide": Portraits3D.PILOT.x, "title": pilot.title, "role": pilot.role, "open": PilotCatalog.IDS, "all": PilotCatalog.IDS, "now": progress.selected_pilot,
			"take": func(id): progress.selected_pilot = id, "picture": portraits.pilot.get_texture() if portraits else null, "text": pilot.desc},
		{"what": "ARENA", "wide": 452.0, "title": arena.title, "role": arena.subtitle, "open": arenas, "all": ArenaCatalog.ARENA_IDS, "now": progress.selected_arena,
			"take": func(id): progress.selected_arena = id, "picture": _photo(progress.selected_arena), "text": arena.desc},
	]
	for i in entries.size():
		row.add_child(_choice(game, entries[i], i))
	_strengths(game, row.get_child(0), mech)
	for node in row.find_children("*", "Control", true, false):
		if not node is Button:
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


## One of the three pictures with its name plate.
static func _choice(game, entry: Dictionary, index: int) -> Button:
	var open: Array = entry.open
	var w: float = entry.wide
	var pick: Button = game.button("", func():
		entry.take.call(open[(open.find(entry.now) + 1) % open.size()])
		game.progress.save()
		show(game, CREW - index)
	, ScrapUI.CYAN, Vector2(w, TALL))
	pick.set_meta("crew", entry.what)
	pick.disabled = open.size() < 2
	var picture := TextureRect.new()
	picture.texture = entry.picture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.position = Vector2(5, 5)
	picture.size = Vector2(w - 10, PICTURE - 5)
	pick.add_child(picture)
	var fade := TextureRect.new()
	fade.texture = _fade()
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.position = Vector2(5, PICTURE - 80)
	fade.size = Vector2(w - 10, 80)
	pick.add_child(fade)
	# Keeps the words readable when the frame lights up.
	var plate := ColorRect.new()
	plate.color = Color(0.03, 0.04, 0.055, 0.94)
	plate.position = Vector2(5, PICTURE)
	plate.size = Vector2(w - 10, TALL - PICTURE - 8)
	pick.add_child(plate)
	_tag(pick, entry.what, Vector2(14, 14), ScrapUI.CYAN)
	if open.size() < entry.all.size():
		var count := _tag(pick, "%d VON %d FREI" % [open.size(), entry.all.size()], Vector2.ZERO, Color("c9d3dc"))
		count.position = Vector2(w - 14 - count.size.x, 14)
	GameHUD._on(pick, entry.title, Vector2(18, PICTURE - 40), 29, Color.WHITE)
	GameHUD._on(pick, entry.role, Vector2(18, PICTURE - 3), 15, ScrapUI.CYAN)
	if open.size() > 1:
		GameHUD._on(pick, "WECHSELN  »", Vector2(w - 168, PICTURE - 4), 15, Color("ffc873"), 150, HORIZONTAL_ALIGNMENT_RIGHT)
	if entry.has("text"):
		var text := GameHUD._on(pick, entry.text, Vector2(18, PICTURE + 21), 16, Color("d5dde4"), w - 36)
		text.add_theme_font_override("font", ScrapUI.font(600, 0))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_constant_override("line_spacing", -2)
		# Only after this frame the label knows that it may break its lines.
		text.set_deferred("size", Vector2(w - 36, 44))
	return pick


## Small dark plate with a word on it, readable on every picture.
static func _tag(on: Control, text: String, at: Vector2, color: Color) -> PanelContainer:
	var plate := PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(0.02, 0.028, 0.04, 0.78)
	skin.set_corner_radius_all(3)
	skin.content_margin_left = 9
	skin.content_margin_right = 9
	skin.content_margin_top = 2
	skin.content_margin_bottom = 3
	plate.add_theme_stylebox_override("panel", skin)
	var label := GameMenus.heading(text, 14, color)
	label.add_theme_font_override("font", ScrapUI.font(700, 1))
	plate.add_child(label)
	plate.position = at
	on.add_child(plate)
	plate.size = plate.get_combined_minimum_size()
	return plate


static var _shade: GradientTexture2D


static func _fade() -> GradientTexture2D:
	if _shade == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.03, 0.04, 0.055, 0.0))
		ramp.set_color(1, Color(0.03, 0.04, 0.055, 0.94))
		_shade = GradientTexture2D.new()
		_shade.gradient = ramp
		_shade.fill_to = Vector2(0, 1)
		_shade.width = 4
		_shade.height = 64
	return _shade


## What the mech can do, next to the others, and how to get the next one.
static func _strengths(game, on: Button, mech: Dictionary) -> void:
	var values := [
		["HÜLLE", "%d" % roundi(mech.base_hp), (mech.base_hp - 60.0) / 65.0, Color("7fe07a")],
		["TEMPO", "%d" % roundi(mech.base_speed), (mech.base_speed - 130.0) / 100.0, ScrapUI.CYAN],
		["SCHUTZ", "%d %%" % roundi(mech.armor_bonus * 100.0), mech.armor_bonus / 0.12, ScrapUI.ORANGE],
	]
	var wide := (Portraits3D.MECH.x - 36.0 - 28.0) / 3.0
	for i in values.size():
		var x := 18.0 + i * (wide + 14.0)
		GameHUD._on(on, values[i][0], Vector2(x, PICTURE + 22), 13, ScrapUI.TEXT_MUTED)
		GameHUD._on(on, values[i][1], Vector2(x, PICTURE + 20), 15, Color.WHITE, wide, HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := ForgeBar.new(values[i][3], Vector2(wide, 8))
		bar.position = Vector2(x, PICTURE + 43)
		bar.size = Vector2(wide, 8)
		bar.max_value = 1.0
		bar.value = clampf(values[i][2], 0.04, 1.0)
		bar.shown = bar.value
		bar.ghost = bar.value
		on.add_child(bar)
	GameHUD._on(on, "WAFFE  %s" % game.definitions[mech.start_weapon].title.to_upper(), Vector2(18, PICTURE + 60), 15, Color("ffc873"))
	for id: String in ChassisCatalog.CHASSIS_IDS:
		if not game.progress.is_chassis_unlocked(id):
			GameHUD._on(on, NEXT_MECH % ProgressState.unlock_hint(id).to_upper(), Vector2(150, PICTURE + 61), 13, ScrapUI.TEXT_MUTED, Portraits3D.MECH.x - 168, HORIZONTAL_ALIGNMENT_RIGHT)
			break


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
	var glyph := ScrapUI.Glyph.new(info.icon, Color("ffc873") if chosen else Color("b9c6d0"), 32)
	glyph.position = Vector2(12, 8 if info.good.is_empty() else 6)
	glyph.size = Vector2(32, 32)
	body.add_child(glyph)
	GameHUD._on(body, info.title, Vector2(52, 7), 19, Color.WHITE)
	GameHUD._on(body, "+%d %%" % roundi(info.scrap * 100.0), Vector2(CARD.x - 92, 5), 21, ScrapUI.CYAN, 78, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(body, info.bad, 36.0, Color("ffd9cf") if chosen else Color("ff8a72"))
	if not info.good.is_empty():
		_line(body, info.good, 57.0, Color("d6ffc9") if chosen else UpgradeScreen.GAIN)
	for node in card.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


static func _line(body: Control, text: String, y: float, color: Color) -> void:
	var label := GameHUD._on(body, text, Vector2(14, y), 16, color)
	label.add_theme_font_override("font", ScrapUI.font(600, 0))
