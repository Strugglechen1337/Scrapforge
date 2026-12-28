class_name GameMenus
extends RefCounted

## Seconds before the buttons of the report listen when the fight has just ended.
const END_PAUSE := 1.5


const QUIT := "SPIEL BEENDEN"
const QUIT_SURE := "SICHER?  NOCHMAL DRÜCKEN"


## Leaves the game out of a run. The first press only asks; whoever moves on to another button takes it back.
static func _quit_button(game, min_size: Vector2) -> Button:
	var b := button(game, QUIT, func(): pass, ScrapUI.ORANGE, min_size)
	b.pressed.connect(func():
		if b.text == QUIT:
			b.text = QUIT_SURE
		else:
			game.leave_game()
	)
	b.focus_exited.connect(func(): b.text = QUIT)
	b.set_meta("quit", true)
	return b


static func button(game, text: String, action: Callable, accent: Color = ScrapUI.ORANGE, min_size := Vector2(380, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 20)
	ScrapUI.style_button(b, accent, min_size)
	b.pressed.connect(func():
		game.ui_confirmed.emit(b)
		action.call()
	)
	return b


static func heading(text: String, size := 36, color: Color = ScrapUI.ORANGE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


static func _mark_selected(b: Button, selected: bool) -> void:
	if selected:
		var style := ScrapUI.button_style(ScrapUI.CYAN, 1)
		style.content_margin_left = 6
		style.content_margin_right = 6
		b.add_theme_stylebox_override("normal", style)
		b.add_theme_color_override("font_color", Color.WHITE)


# Small tabs need less side padding than full buttons.
static func _tight(b: Button) -> void:
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		var style := b.get_theme_stylebox(state)
		style.content_margin_left = 6
		style.content_margin_right = 6


static func wire_vertical_focus(buttons: Array[Control]) -> void:
	var count := buttons.size()
	for i in range(count):
		buttons[i].focus_neighbor_top = buttons[(i - 1 + count) % count].get_path()
		buttons[i].focus_neighbor_bottom = buttons[(i + 1) % count].get_path()


static func wire_horizontal_focus(buttons: Array[Button]) -> void:
	var count := buttons.size()
	for i in range(count):
		buttons[i].focus_neighbor_left = buttons[(i - 1 + count) % count].get_path()
		buttons[i].focus_neighbor_right = buttons[(i + 1) % count].get_path()


static func show_menu(game) -> void:
	game.play_music("menu")
	game.mode = "menu"
	game.clear_ui()
	game.menu_buttons.clear()
	var plate := MenuPlate.new()
	game.panel.add_child(plate)
	ScrapUI.cover(plate)
	var corners := MenuPlate.Corners.new()
	game.panel.add_child(corners)
	corners.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := MenuPlate.Logo.new()
	logo.position = Vector2(44, 76)
	game.panel.add_child(logo)
	var box := VBoxContainer.new()
	box.position = Vector2(108, 336)
	box.add_theme_constant_override("separation", 11)
	game.panel.add_child(box)

	var open_settings := func():
		game.resume_mode = "menu"
		game.show_settings()
	var open_unlocks := func():
		game.show_unlocks()
		game.unlocks_back = "menu"
	var focus_controls: Array[Control] = []
	for entry in [[TranslationServer.translate("SPIELEN"), game.show_mutations], [TranslationServer.translate("TAGESEINSATZ"), game.show_daily], [TranslationServer.translate("HANGAR"), game.show_hangar], [TranslationServer.translate("FREISCHALTUNGEN"), open_unlocks], [TranslationServer.translate("EINSTELLUNGEN"), open_settings], [TranslationServer.translate(QUIT), game.leave_game]]:
		var b := button(game, entry[0], entry[1], ScrapUI.ORANGE, Vector2(318, 54))
		b.add_theme_font_size_override("font_size", 27)
		b.add_theme_font_override("font", ScrapUI.font(700, 1))
		b.add_theme_color_override("font_color", Color("dfe3e2"))
		(b.get_theme_stylebox("focus") as ForgeStyle).pointer = true
		box.add_child(b)
		game.menu_buttons.append(b)
		focus_controls.append(b)
	var small := HBoxContainer.new()
	small.position = Vector2(108, 722)
	small.add_theme_constant_override("separation", 10)
	game.panel.add_child(small)
	for entry in [["BOSS-RUSH", game.start_boss_rush], ["ZU FUSS", game.start_foot_mission], ["STATISTIK", func(): show_statistics(game)], ["BESTIARIUM", func(): show_bestiary(game)], [TranslationServer.translate("UPDATES"), func(): game.updater.check(true)], [TranslationServer.translate("MITWIRKENDE"), game.show_credits]]:
		var b := button(game, entry[0], entry[1], ScrapUI.ORANGE, Vector2(154, 48))
		b.add_theme_font_size_override("font_size", 15)
		_tight(b)
		small.add_child(b)
		game.menu_buttons.append(b)
		focus_controls.append(b)
	wire_vertical_focus(focus_controls)

	var version := "V" + str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	for entry in [[version, 54.0, HORIZONTAL_ALIGNMENT_LEFT], ["MOBILE EDITION" if OS.has_feature("mobile") else "PC EDITION", 126.0, HORIZONTAL_ALIGNMENT_LEFT], ["", 244.0, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var line := heading(entry[0], 14, ScrapUI.TEXT_MUTED, entry[2])
		if entry[0] == "":
			InputHints.follow(line, "[ENTER]  WÄHLEN", "[A]  WÄHLEN", "")
		line.custom_minimum_size = Vector2(200 if entry[1] > 200.0 else 90, 20)
		line.position = Vector2(entry[1], -27)
		game.panel.add_child(line)
		line.set_anchor(SIDE_TOP, 1.0, true)
		line.set_anchor(SIDE_BOTTOM, 1.0, true)

	if game.progress.rescued > 0:
		var note := heading("+%d SCHROTT NACHTRÄGLICH GESICHERT" % game.progress.rescued, 16, ScrapUI.CYAN)
		note.position = Vector2(112, 304)
		game.panel.add_child(note)
		game.progress.rescued = 0
		game.progress.save()

	if not game.menu_buttons.is_empty():
		game.menu_buttons[0].grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


## The credits file is written in Markdown; here it becomes headings, names and small print.
static func credits_text(source: String) -> String:
	var link := RegEx.create_from_string("\\[([^\\]]+)\\]\\((https?://[^)]+)\\)")
	var bold := RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	var address := RegEx.create_from_string("https?://[^\\s,;)]+")
	var out := PackedStringArray()
	for raw: String in source.split("\n"):
		var line := raw.strip_edges()
		if line.is_empty():
			if not out.is_empty() and out[-1] != "":
				out.append("")
			continue
		if line.begins_with("#"):
			out.append("[font_size=25][color=#33f5ff]%s[/color][/font_size]" % line.lstrip("# ").to_upper())
			continue
		line = link.sub(line, "$1 $2", true).replace("`", "")
		# Square brackets of the text itself are no tags.
		line = line.replace("[", "[lb]")
		line = address.sub(line, "[color=#6f8794][font_size=14]$0[/font_size][/color]", true)
		line = bold.sub(line, "[b][color=#ffc873]$1[/color][/b]", true)
		out.append(("•  " + line.substr(2)) if line.begins_with("- ") else line)
	return "\n".join(out)


static func show_credits(game) -> void:
	game.mode = "credits"
	game.clear_ui()
	var frame := PanelContainer.new()
	frame.position = Vector2(54, 34)
	frame.custom_minimum_size = Vector2(1100, 720)
	frame.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.96), ScrapUI.CYAN, 2, 12, 6))
	game.panel.add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)
	box.add_child(heading("MITWIRKENDE", 28, ScrapUI.CYAN))
	var credits := RichTextLabel.new()
	credits.custom_minimum_size = Vector2(1000, 560)
	credits.size_flags_vertical = Control.SIZE_EXPAND_FILL
	credits.scroll_active = true
	credits.bbcode_enabled = true
	credits.text = credits_text(FileAccess.get_file_as_string("res://CREDITS.md"))
	credits.add_theme_font_size_override("normal_font_size", 18)
	credits.add_theme_font_size_override("bold_font_size", 20)
	credits.add_theme_font_override("bold_font", ScrapUI.font(700, 1))
	credits.add_theme_constant_override("line_separation", 4)
	box.add_child(credits)
	var controls := HBoxContainer.new()
	box.add_child(controls)
	var up := button(game, "▲", func(): credits.get_v_scroll_bar().value -= 180, ScrapUI.CYAN, Vector2(90, 52))
	var down := button(game, "▼", func(): credits.get_v_scroll_bar().value += 180, ScrapUI.CYAN, Vector2(90, 52))
	var back := button(game, "", game.show_menu, ScrapUI.ORANGE, Vector2(300, 52))
	InputHints.follow(back, "ZURÜCK  [ESC]", "ZURÜCK  [B]", "ZURÜCK")
	for control in [up, down, back]:
		controls.add_child(control)
	wire_horizontal_focus([up, down, back])
	down.grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


static func show_hangar(game) -> void:
	HangarScreen.show(game)


const BESTIARY := [
	["KRABBLER", "Kleine Maschinen greifen im Schwarm an."],
	["SCHWERER LÄUFER", "Ein robuster Gegner für den Nahkampf."],
	["GESCHÜTZLÄUFER", "Bleibt auf Abstand und feuert auf dich."],
	["APOCALYPSE", "Ein Koloss mit verheerendem Nahkampfangriff."],
	["DROHNE", "Eine schnelle fliegende Maschine."],
	["TITAN-GOLIATH", "Ein schwer gepanzerter Boss."],
	["RAMMER", "Kündigt seine geradlinige Attacke an."],
	["SPRENGLÄUFER", "Explodiert, sobald er nahe genug ist."],
	["SCHILDTRÄGER", "Sein Schild schützt die Vorderseite."],
	["SCHROTT-TRANSPORTER", "Flieht mit einer wertvollen Ladung."],
	["VOID REAPER", "Kündigt seinen Railgun-Schuss an."],
	["HELLBRINGER", "Setzt die Umgebung in Brand."],
	["IRON SWARM", "Startet Drohnen aus seinem Hangar."],
]


static func show_bestiary(game) -> void:
	game.mode = "bestiary"
	game.clear_ui()
	MutationScreen._backdrop(game)
	var title := ForgeTitle.new("BESTIARIUM", 54, "steel")
	title.position = Vector2(240, 14)
	title.size = Vector2(800, 64)
	game.panel.add_child(title)
	ScrapUI.anchor_horizontal(title, 0.5)
	for i in BESTIARY.size():
		var count: int = game.progress.stats.get("enemy_%d" % i, 0)
		var text: String = "%s  ·  %d BESIEGT\n%s" % [BESTIARY[i][0], count, BESTIARY[i][1]] if count > 0 else "UNBEKANNT\nBesiege diesen Gegner, um ihn freizuschalten."
		var line := heading(text, 18, ScrapUI.CYAN if count > 0 else ScrapUI.TEXT_MUTED)
		line.position = Vector2(110 + (i % 2) * 550, 93 + (i / 2) * 84)
		line.custom_minimum_size = Vector2(520, 65)
		game.panel.add_child(line)
		ScrapUI.anchor_horizontal(line, 0.5)
	var back := button(game, "ZURÜCK", game.show_menu, ScrapUI.ORANGE, Vector2(300, 58))
	back.position = Vector2(490, 690)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	back.grab_focus()
	game.queue_redraw()


static func show_statistics(game) -> void:
	game.mode = "statistics"
	game.clear_ui()
	MutationScreen._backdrop(game)
	var title := ForgeTitle.new("EINSATZSTATISTIK", 54, "steel")
	title.position = Vector2(240, 24)
	title.size = Vector2(800, 70)
	game.panel.add_child(title)
	ScrapUI.anchor_horizontal(title, 0.5)
	var stats: Dictionary = game.progress.stats
	var rows := [
		["EINSÄTZE", stats.runs_completed], ["ABSCHÜSSE", stats.total_kills],
		["BOSSE BESIEGT", stats.bosses_defeated], ["EVOLUTIONEN", stats.evolutions_unlocked],
		["BESTE KOMBO", stats.best_combo], ["ENDLOSKAMPF (SEKUNDEN)", stats.best_endless],
		["MUTATIONS-SIEGE", stats.mutation_wins], ["AUSSTIEGE", stats.ejections],
		["FAHRZEUGE GEFUNDEN", stats.hulls], ["LEGENDÄRE FAHRZEUGE", stats.legends],
	]
	for i in rows.size():
		var line := heading("%s    %s" % [rows[i][0], DailyRun.grouped(int(rows[i][1]))], 24, ScrapUI.CYAN if i % 2 == 0 else ScrapUI.TEXT_MUTED)
		line.position = Vector2(190 + (i % 2) * 500, 140 + (i / 2) * 94)
		line.custom_minimum_size = Vector2(460, 42)
		game.panel.add_child(line)
		ScrapUI.anchor_horizontal(line, 0.5)
	var back := button(game, "ZURÜCK", game.show_menu, ScrapUI.ORANGE, Vector2(300, 60))
	back.position = Vector2(490, 690)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	back.grab_focus()
	game.queue_redraw()


static func show_unlocks(game) -> void:
	game.mode = "unlocks"
	game.clear_ui()
	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.94), ScrapUI.CYAN, 2, 12, 6)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	frame.add_theme_stylebox_override("panel", style)
	# The type of Android runs taller, so the list needs the height.
	frame.position = Vector2(50, 22)
	frame.custom_minimum_size = Vector2(1180, 0)
	game.panel.add_child(frame)
	ScrapUI.anchor_horizontal(frame, 0.5)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)
	box.add_child(heading("FREISCHALT-ZIELE", 38, Color.WHITE))
	box.add_child(heading("JEDES ZIEL GIBT DEINEM MECH EIN DAUERHAFTES UPGRADE", 15, ScrapUI.CYAN))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)

	for gid: String in UnlockCatalog.GOAL_IDS:
		var cfg: Dictionary = UnlockCatalog.GOALS[gid]
		var done: bool = gid in game.progress.unlocked_goals
		var cur: int = int(game.progress.stats.get(cfg["stat"], 0))
		var target: int = int(cfg["target"])
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.048, 0.08, 0.92), ScrapUI.CYAN if done else ScrapUI.BORDER_STEEL, 2 if done else 1, 8))
		row.set_meta("unlock_goal_id", gid)
		row.custom_minimum_size = Vector2(366, 0)
		grid.add_child(row)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 2)
		row.add_child(left)
		var top := HBoxContainer.new()
		left.add_child(top)
		var title := heading(cfg["title"], 18, Color.WHITE)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		var status_txt := "ERREICHT" if done else ("%d / %d" % [mini(cur, target), target])
		top.add_child(heading(status_txt, 16, ScrapUI.CYAN if done else ScrapUI.ORANGE, HORIZONTAL_ALIGNMENT_RIGHT))
		var task := heading(cfg["desc"], 14, Color("c9d3dc"))
		task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		task.custom_minimum_size = Vector2(330, 0)
		left.add_child(task)
		left.add_child(heading("DAUERHAFT: " + cfg["perk_text"], 15, UpgradeScreen.GAIN if done else Color("ffc873")))
		if cfg["reward"] != "":
			left.add_child(heading(cfg["reward"], 13, ScrapUI.CYAN if done else ScrapUI.TEXT_MUTED))

	game.unlocks_back = "hangar"
	var back := button(game, "ZURÜCK", game.leave_unlocks, ScrapUI.ORANGE, Vector2(360, 52))
	box.add_child(back)
	back.grab_focus()
	game.queue_redraw()


static func show_settings(game) -> void:
	SettingsScreen.show(game)


static func show_pause(game) -> void:
	game.mode = "pause"
	game.clear_ui()
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.03, 0.055, 0.78)
	game.panel.add_child(shade)
	ScrapUI.cover(shade)

	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.panel.add_child(middle)
	var center := HBoxContainer.new()
	center.add_theme_constant_override("separation", 26)
	middle.add_child(center)

	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.05, 0.075, 0.118, 0.95), ScrapUI.ORANGE, 2, 14)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	frame.add_theme_stylebox_override("panel", style)
	frame.custom_minimum_size = Vector2(460, 0)
	center.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	frame.add_child(box)

	var pause_title := heading(TranslationServer.translate("PAUSE"), 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	pause_title.add_theme_font_override("font", ScrapUI.font(700, 6))
	box.add_child(pause_title)

	var b_resume := button(game, TranslationServer.translate("WEITER"), game.resume_game, ScrapUI.ORANGE, Vector2(390, 54))
	var b_settings := button(game, TranslationServer.translate("EINSTELLUNGEN"), func():
		game.resume_mode = "pause"
		game.show_settings()
	, ScrapUI.CYAN, Vector2(390, 54))
	var b_quit := button(game, TranslationServer.translate("AUFGEBEN"), func(): game.show_end(false), ScrapUI.ORANGE, Vector2(390, 54))
	box.add_child(b_resume)
	box.add_child(b_settings)
	box.add_child(b_quit)
	var b_leave := _quit_button(game, Vector2(390, 54))
	box.add_child(b_leave)
	var kept := heading("DEINEN SCHROTT BEHÄLTST DU  ·  EIN SIEG BRINGT 50 % MEHR", 14, ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	kept.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(kept)
	wire_vertical_focus([b_resume, b_settings, b_quit, b_leave])
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center.add_child(_build_panel(game))
	b_resume.grab_focus()


## Next to the pause menu: what is mounted, what it adds up to and how far the evolutions are.
static func _build_panel(game) -> PanelContainer:
	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.05, 0.075, 0.118, 0.95), ScrapUI.CYAN, 2, 14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 22
	frame.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)
	box.add_child(heading("DEIN AUFBAU", 26, Color.WHITE))
	var sums := HBoxContainer.new()
	sums.add_theme_constant_override("separation", 8)
	box.add_child(sums)
	var state: UpgradeState = game.state
	var body: String = game.progress.body()
	for entry: Array in [
		["HÜLLE", "%d / %d" % [maxi(0, roundi(game.hp)), roundi(game.max_hp())], _hull_colour(game)],
		["SCHADEN", "%+d %%" % roundi((game.progress.damage_multiplier() - 1.0) * 100.0), Color("ffc873")],
		["FEUERRATE", "+%d %%" % roundi((ModuleStats.fire_rate(state) - 1.0) * 100.0), Color("ffc873")],
		["KRITISCH", "%d %%" % roundi(ModuleStats.crit_chance(state) * 100.0), Color("ffc873")],
		["PANZERUNG", "%d %%" % roundi(ModuleStats.total_armor(state, ChassisCatalog.armor_bonus(body)) * 100.0), ScrapUI.CYAN],
	]:
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(118, 0)
		cell.add_theme_constant_override("separation", 0)
		cell.add_child(heading(entry[0], 13, ScrapUI.TEXT_MUTED))
		cell.add_child(heading(entry[1], 23, entry[2]))
		sums.add_child(cell)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := BuildList.grid(game, state.levels, 2, 310.0, true)
	var lines := ceili(list.get_child_count() / 2.0)
	scroll.custom_minimum_size = Vector2(642, minf(lines * (BuildList.HIGH + 8.0) - 8.0, 460.0))
	scroll.add_child(list)
	box.add_child(scroll)
	var combos: Array[String] = game.combos.active
	if not combos.is_empty():
		# What the weapons do for each other, two in a row.
		box.add_child(heading("KOMBOS", 16, ScrapUI.VIOLET.lightened(0.35)))
		scroll.custom_minimum_size.y = minf(scroll.custom_minimum_size.y, 400.0 - ceili(combos.size() / 2.0) * 44.0)
		var both := GridContainer.new()
		both.columns = 2
		both.add_theme_constant_override("h_separation", 12)
		both.add_theme_constant_override("v_separation", 6)
		box.add_child(both)
		for id in combos:
			var cell := VBoxContainer.new()
			cell.custom_minimum_size = Vector2(315, 0)
			cell.add_theme_constant_override("separation", -2)
			cell.add_child(heading(WeaponCombos.DEFS[id].title, 16, Color("f0d5ff")))
			cell.add_child(heading(WeaponCombos.DEFS[id].text, 13, Color("c9d3dc")))
			both.add_child(cell)
	return frame


static func _hull_colour(game) -> Color:
	return GameHUD.HULL.lightened(0.2) if game.hp > game.max_hp() * 0.35 else GameHUD.HULL_LOW.lightened(0.15)


static func show_end(game, victory: bool) -> void:
	EndScreen.show(game, victory)
