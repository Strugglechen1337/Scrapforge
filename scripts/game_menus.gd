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
	for entry in [["SPIELEN", game.show_mutations], ["TAGESEINSATZ", game.show_daily], ["HANGAR", game.show_hangar], ["FREISCHALTUNGEN", open_unlocks], ["EINSTELLUNGEN", open_settings], [QUIT, game.leave_game]]:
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
	for entry in [["UPDATES", func(): game.updater.check(true)], ["MITWIRKENDE", game.show_credits]]:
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


## What stays selected when the hangar is rebuilt after a purchase or a choice.
## Paints are left out: the chosen paint is where the selection starts anyway.
const HANGAR_KEYS: Array[StringName] = [&"progress_buy_id", &"pilot_buy_id", &"progress_reset", &"extend_base", &"hangar_tab", &"chassis_id", &"arena_id", &"pilot_id", &"outfit_id"]


static func _hangar_key(control: Control) -> Array:
	if control != null:
		for key in HANGAR_KEYS:
			if control.has_meta(key):
				return [key, control.get_meta(key)]
	return []


static func show_hangar(game) -> void:
	var kept: Array = _hangar_key(game.get_viewport().gui_get_focus_owner()) if game.mode == "hangar" else []
	game.mode = "hangar"
	game.clear_ui()
	game.hangar_buttons.clear()
	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.90), ScrapUI.CYAN, 2, 12, 6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	frame.add_theme_stylebox_override("panel", style)
	frame.position = Vector2(20, 36)
	frame.custom_minimum_size = Vector2(350, 0)
	game.panel.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)

	box.add_child(heading("DEIN HANGAR", 34, Color.WHITE))
	var focus_controls: Array[Control] = []
	var for_pilot: bool = game.hangar_tab == "pilot"
	var for_lab: bool = game.hangar_tab == "lab"
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for tab: Array in [["mech", "MECH"], ["pilot", "PILOT"], ["lab", "LABOR"]]:
		var is_open: bool = game.hangar_tab == tab[0]
		var tb := button(game, tab[1], func():
			game.hangar_tab = tab[0]
			game.show_hangar()
		, ScrapUI.CYAN if is_open else ScrapUI.ORANGE, Vector2(99, 44))
		_tight(tb)
		_mark_selected(tb, is_open)
		tb.set_meta("hangar_tab", tab[0])
		tabs.add_child(tb)
		focus_controls.append(tb)
	if for_pilot:
		_pilot_choice(game, box, focus_controls)
	else:
		_mech_choice(game, box, focus_controls)

	var unlocks_btn := button(game, "ZIELE & FREISCHALTUNGEN", game.show_unlocks, ScrapUI.CYAN, Vector2(310, 42))
	unlocks_btn.set_meta("open_unlocks", true)
	box.add_child(unlocks_btn)
	focus_controls.append(unlocks_btn)

	var back := button(game, "ZURÜCK ZUM HAUPTMENÜ", game.show_menu, ScrapUI.ORANGE, Vector2(310, 44))
	box.add_child(back)
	focus_controls.append(back)

	# Right panel: permanent Hangar upgrades
	var upg_frame := PanelContainer.new()
	var upg_style := ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.90), ScrapUI.ORANGE, 2, 12, 6)
	upg_style.content_margin_left = 14
	upg_style.content_margin_right = 14
	upg_style.content_margin_top = 16
	upg_style.content_margin_bottom = 16
	upg_frame.add_theme_stylebox_override("panel", upg_style)
	upg_frame.custom_minimum_size = Vector2(360, 0)
	upg_frame.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	game.panel.add_child(upg_frame)

	var ubox := VBoxContainer.new()
	ubox.add_theme_constant_override("separation", 7)
	upg_frame.add_child(ubox)
	ubox.add_child(heading("PILOTENTRAINING" if for_pilot else ("FORSCHUNGSLABOR" if for_lab else "DAUERHAFTE UPGRADES"), 26, Color.WHITE))
	ubox.add_child(heading("SCHROTT-KONTO: %d" % game.progress.scrap, 15, ScrapUI.CYAN))
	var rank: int = game.progress.rank
	if for_pilot:
		ubox.add_child(heading("GILT FÜR REX UND NOVA", 15, Color("ffc873")))
	elif for_lab:
		ubox.add_child(heading("GILT FÜR ALLE MECHS UND PILOTEN", 15, Color("ffc873")))
	else:
		ubox.add_child(heading("%s  ·  RANG %d  ·  +%d HÜLLE  ·  +%d %% SCHADEN" % [ChassisCatalog.get_def(game.progress.selected_chassis).title.get_slice(" ", 0), rank, roundi(rank * ProgressState.RANK_HULL), roundi(rank * ProgressState.RANK_DAMAGE * 100.0)], 15, Color("ffc873")))

	var usep := ColorRect.new()
	usep.custom_minimum_size = Vector2(0, 2)
	usep.color = Color(0.20, 0.96, 1.0, 0.45)
	ubox.add_child(usep)

	var any_bought := false
	for uid: String in (ProgressState.PILOT_UPGRADE_IDS if for_pilot else (ProgressState.LAB_IDS if for_lab else ProgressState.UPGRADE_IDS)):
		var cfg: Dictionary = ProgressState.PILOT_UPGRADES[uid] if for_pilot else ProgressState.upgrade_info(uid)
		var lv: int = game.progress.pilot_level(uid) if for_pilot else game.progress.level(uid)
		var max_lv: int = int(cfg["max_level"])
		if lv > 0:
			any_bought = true
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.048, 0.08, 0.92), ScrapUI.CYAN if lv > 0 else ScrapUI.BORDER_STEEL, 1, 8))
		ubox.add_child(row)
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row.add_child(hbox)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		var t_lbl := heading(cfg["title"], 17, Color.WHITE)
		t_lbl.custom_minimum_size = Vector2(152, 0)
		info.add_child(t_lbl)
		var d_lbl := heading(cfg["desc"], 14, ScrapUI.TEXT_MUTED)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.custom_minimum_size = Vector2(152, 0)
		info.add_child(d_lbl)
		var pips := ScrapUI.LevelPips.new(lv, 0, ScrapUI.CYAN, Vector2(152, 6), max_lv)
		pips.open = game.progress.step_limit(uid)
		info.add_child(pips)
		hbox.add_child(info)
		var can_buy: bool = game.progress.can_train(uid) if for_pilot else game.progress.can_buy(uid)
		var gate: int = game.progress.gate_of(uid)
		var btn_txt := "MAX" if lv >= max_lv else "SIEG AUF\n%s" % Difficulty.LEVELS[gate].title if gate >= 0 else str(game.progress.pilot_cost(uid) if for_pilot else game.progress.cost(uid))
		var buy_btn := button(game, btn_txt, func():
			if game.progress.train(uid) if for_pilot else game.progress.buy(uid):
				game.progress.save()
				game.play_sfx(&"upgrade")
				game.show_hangar()
		, ScrapUI.CYAN if can_buy else ScrapUI.BORDER_STEEL, Vector2(94, 44))
		buy_btn.disabled = not can_buy
		buy_btn.set_meta("pilot_buy_id" if for_pilot else "progress_buy_id", uid)
		if gate >= 0:
			_tight(buy_btn)
			buy_btn.add_theme_font_size_override("font_size", 13)
			buy_btn.add_theme_color_override("font_disabled_color", Color("ffc873"))
			buy_btn.set_meta("gate", gate)
		elif lv < max_lv:
			buy_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_tight(buy_btn)
			buy_btn.get_theme_stylebox("normal").content_margin_right = 16
			for state in ["hover", "focus", "pressed", "disabled"]:
				buy_btn.get_theme_stylebox(state).content_margin_right = 16
			var coin := ScrapUI.Glyph.new("scrap", ScrapUI.CYAN if can_buy else ScrapUI.BORDER_STEEL, 20)
			coin.position = Vector2(12, 12)
			buy_btn.add_child(coin)
		hbox.add_child(buy_btn)
		focus_controls.append(buy_btn)

	var uspacer := Control.new()
	uspacer.custom_minimum_size = Vector2(0, 8)
	ubox.add_child(uspacer)

	var reset_btn := button(game, "ALLE ZURÜCKSETZEN (100 %)", func():
		if (game.progress.reset_training() if for_pilot else game.progress.reset_upgrades(ProgressState.LAB_IDS if for_lab else ProgressState.UPGRADE_IDS)) > 0:
			game.progress.save()
			game.play_sfx(&"upgrade")
			game.show_hangar()
	, ScrapUI.ORANGE, Vector2(316, 40))
	reset_btn.disabled = not any_bought
	reset_btn.set_meta("progress_reset", true)
	ubox.add_child(reset_btn)
	focus_controls.append(reset_btn)

	upg_frame.position = Vector2(ScrapUI.DESIGN_SIZE.x - 20.0 - upg_frame.get_combined_minimum_size().x, 36.0)
	ScrapUI.anchor_horizontal(upg_frame, 1.0)

	if not for_pilot:
		_base_plate(game, focus_controls)
	wire_vertical_focus(focus_controls)

	var same := focus_controls.filter(func(c: Control) -> bool: return not kept.is_empty() and _hangar_key(c) == kept)
	if not same.is_empty():
		same[0].grab_focus()
	elif for_pilot:
		focus_controls[1].grab_focus()
	else:
		game.hangar_buttons[maxi(0, game.SKIN_IDS.find(game.selected_skin))].grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


## Chassis, arena and paint.
static func _mech_choice(game, box: VBoxContainer, focus_controls: Array[Control]) -> void:
	box.add_child(heading("CHASSIS", 13, ScrapUI.CYAN))
	var chassis_row := GridContainer.new()
	chassis_row.columns = 3
	chassis_row.add_theme_constant_override("h_separation", 6)
	chassis_row.add_theme_constant_override("v_separation", 6)
	box.add_child(chassis_row)
	for cid: String in ChassisCatalog.CHASSIS_IDS:
		var cdef: Dictionary = ChassisCatalog.get_def(cid)
		var unlocked: bool = game.progress.is_chassis_unlocked(cid)
		var is_sel: bool = (game.progress.selected_chassis == cid)
		var label_txt: String = cdef["title"].split(" ")[0]
		var cb := button(game, label_txt if unlocked else "%s\n%s" % [label_txt, game.progress.unlock_progress(cid)], func():
			if unlocked:
				game.progress.selected_chassis = cid
				game.progress.save()
				game.show_hangar()
		, ScrapUI.CYAN if is_sel else (ScrapUI.ORANGE if unlocked else ScrapUI.BORDER_STEEL), Vector2(99, 42))
		cb.add_theme_font_size_override("font_size", (10 if cid == "vanguard" else 11) if not unlocked else (14 if label_txt.length() < 10 else 12))
		_tight(cb)
		_mark_selected(cb, is_sel)
		cb.clip_text = true
		cb.disabled = not unlocked
		cb.add_theme_color_override("font_disabled_color", Color("d8b478"))
		cb.tooltip_text = "%s\n%s\nRang %d" % [cdef["role"], cdef["desc"], game.progress.rank_of(cid)] if unlocked else "Freischalten: " + ProgressState.unlock_hint(cid)
		cb.set_meta("chassis_id", cid)
		chassis_row.add_child(cb)
		focus_controls.append(cb)

	box.add_child(heading("ARENA", 13, ScrapUI.CYAN))
	var arena_row := HBoxContainer.new()
	arena_row.add_theme_constant_override("separation", 6)
	box.add_child(arena_row)
	var arena_w := (310 - 6 * (ArenaCatalog.ARENA_IDS.size() - 1)) / ArenaCatalog.ARENA_IDS.size()
	for aid: String in ArenaCatalog.ARENA_IDS:
		var adef: Dictionary = ArenaCatalog.get_def(aid)
		var unlocked_a: bool = game.progress.is_arena_unlocked(aid)
		var is_sel_a: bool = (game.progress.selected_arena == aid)
		var a_txt: String = adef["short"]
		var ab := button(game, a_txt, func():
			if unlocked_a:
				game.progress.selected_arena = aid
				game.progress.save()
				game.show_hangar()
		, ScrapUI.CYAN if is_sel_a else (ScrapUI.ORANGE if unlocked_a else ScrapUI.BORDER_STEEL), Vector2(arena_w, 38))
		ab.add_theme_font_size_override("font_size", 15)
		_tight(ab)
		_mark_selected(ab, is_sel_a)
		ab.clip_text = true
		ab.disabled = not unlocked_a
		ab.set_meta("arena_id", aid)
		arena_row.add_child(ab)
		focus_controls.append(ab)

	box.add_child(heading("LACKIERUNG", 13, ScrapUI.CYAN))
	var paints := _tile_grid(box)
	for skin_id: String in game.SKIN_IDS:
		var open: bool = game.progress.is_livery_unlocked(skin_id)
		var def: SkinDefinition = game.skins[skin_id]
		var tile := _paint_tile(game, def, def.title, skin_id == game.selected_skin, open, _livery_hint(skin_id), func():
			game.select_skin(skin_id)
			game.show_hangar())
		tile.set_meta("skin_id", skin_id)
		if open:
			tile.focus_entered.connect(func(): game.select_skin(skin_id))
		paints.add_child(tile)
		game.hangar_buttons.append(tile)
		focus_controls.append(tile)


## Who climbs in, and what they wear.
static func _pilot_choice(game, box: VBoxContainer, focus_controls: Array[Control]) -> void:
	var progress: ProgressState = game.progress
	box.add_child(heading("PILOT", 13, ScrapUI.CYAN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for id: String in PilotCatalog.IDS:
		var chosen: bool = progress.selected_pilot == id
		var b := button(game, PilotCatalog.get_def(id).title, func():
			progress.selected_pilot = id
			progress.save()
			game.show_hangar()
		, ScrapUI.CYAN if chosen else ScrapUI.ORANGE, Vector2(152, 48))
		_mark_selected(b, chosen)
		b.set_meta("pilot_id", id)
		row.add_child(b)
		focus_controls.append(b)
	var about := heading(PilotCatalog.get_def(progress.selected_pilot).desc, 14, Color("c9d3dc"))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(310, 0)
	box.add_child(about)
	box.add_child(heading("OUTFIT", 13, ScrapUI.CYAN))
	var grid := _tile_grid(box)
	for id: String in PilotCatalog.OUTFITS:
		var tile := _paint_tile(game, game.skins[id], PilotCatalog.OUTFIT_TITLES[id], progress.outfit() == id, progress.is_livery_unlocked(id), _livery_hint(id), func():
			progress.outfits[progress.selected_pilot] = id
			progress.save()
			game.show_hangar())
		tile.set_meta("outfit_id", id)
		grid.add_child(tile)
		focus_controls.append(tile)
	var note := heading("Outfits und Lackierungen schaltest du zusammen über Ziele frei. Im Einsatz trägt der Pilot immer Helm.", 13, ScrapUI.TEXT_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(310, 0)
	box.add_child(note)


static func _tile_grid(box: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	return grid


static func _livery_hint(id: String) -> String:
	return UnlockCatalog.GOALS[UnlockCatalog.LIVERIES[id]].desc if UnlockCatalog.LIVERIES.has(id) else ""


## A tile with the colours of a paint. Locked ones say what they cost.
static func _paint_tile(game, def: SkinDefinition, title: String, active: bool, open: bool, hint: String, pressed: Callable) -> Button:
	var b := button(game, "", pressed, ScrapUI.CYAN if active else (ScrapUI.ORANGE if open else ScrapUI.BORDER_STEEL), Vector2(99, 58))
	_mark_selected(b, active)
	b.disabled = not open
	b.tooltip_text = title if open else "%s\nFreischalten: %s" % [title, hint]
	var colors := [def.armor_color, def.second_color if def.second_color.a > 0.0 else def.armor_color.darkened(0.45), def.accent_color]
	for i in 3:
		var swatch := ColorRect.new()
		swatch.color = colors[i] if open else (colors[i] as Color).darkened(0.62)
		swatch.position = Vector2(15 + i * 24, 10)
		swatch.size = Vector2(22, 17)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(swatch)
	var text := heading(title.to_upper() if open else "GESPERRT", 12, Color.WHITE if open else ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	text.position = Vector2(3, 32)
	text.size = Vector2(93, 18)
	text.clip_text = true
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(text)
	return b


## Bottom of the hangar: the stage of the base and the next extension.
static func _base_plate(game, focus_controls: Array[Control]) -> void:
	var stage: int = game.progress.base_stage
	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.90), ScrapUI.CYAN, 2, 12, 6)
	style.content_margin_left = 18
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	frame.add_theme_stylebox_override("panel", style)
	frame.custom_minimum_size = Vector2(540, 0)
	game.panel.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	frame.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	info.add_child(heading("BASIS STUFE %d  ·  %s" % [stage, ProgressState.BASE[stage].title], 20, Color.WHITE))
	if stage < ProgressState.BASE_MAX:
		var next: Dictionary = ProgressState.BASE[stage + 1]
		info.add_child(heading("NÄCHSTE STUFE: " + next.title, 14, ScrapUI.CYAN))
		var need := ""
		if int(game.progress.stats["bosses_defeated"]) < next.bosses:
			need = "  ·  ERST EINEN BOSS BESIEGEN"
		info.add_child(heading(next.text + need, 14, Color("ffc873")))
		var build := button(game, "AUSBAUEN  %d" % next.cost, func():
			if game.progress.extend_base():
				game.progress.save()
				game.play_sfx(&"evolution")
				game.show_hangar()
		, ScrapUI.ORANGE if game.progress.can_extend_base() else ScrapUI.BORDER_STEEL, Vector2(170, 48))
		build.disabled = not game.progress.can_extend_base()
		build.set_meta("extend_base", true)
		build.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(build)
		focus_controls.append(build)
	else:
		info.add_child(heading("VOLL AUSGEBAUT", 14, Color("ffc873")))
	frame.position = Vector2((ScrapUI.DESIGN_SIZE.x - 540.0) * 0.5 - 14.0, ScrapUI.DESIGN_SIZE.y - 24.0 - frame.get_combined_minimum_size().y)
	ScrapUI.anchor_horizontal(frame, 0.5)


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
	game.mode = "settings"
	game.clear_ui()
	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.92), ScrapUI.ORANGE, 2, 12, 6)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	frame.add_theme_stylebox_override("panel", style)
	frame.position = Vector2(54, 38)
	frame.custom_minimum_size = Vector2(550, 0)
	game.panel.add_child(frame)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)

	box.add_child(heading("EINSTELLUNGEN", 38, Color.WHITE))
	box.add_child(heading("AUDIO · ANZEIGE · SYSTEM", 15, ScrapUI.CYAN))

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.2, 0.96, 1.0, 0.55)
	box.add_child(sep)

	var focus_controls: Array[Control] = []

	var am = game.get_node_or_null("/root/AudioManager")
	var slider_defs := [
		["GESAMTLAUTSTÄRKE", am.get_volume("Master") if am else 0.85, func(v: float): if am: am.set_volume("Master", v)],
		["MUSIKLAUTSTÄRKE", am.get_volume("Musik") if am else 0.75, func(v: float): if am: am.set_volume("Musik", v)],
		["EFFEKTLAUTSTÄRKE", am.get_volume("Effekte") if am else 0.85, func(v: float): if am: am.set_volume("Effekte", v)],
	]
	for sdef in slider_defs:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var top_row := HBoxContainer.new()
		var title_lbl := heading(sdef[0], 17, ScrapUI.TEXT_LIGHT)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val_lbl := heading("%d %%" % int(round(float(sdef[1]) * 100.0)), 17, ScrapUI.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
		top_row.add_child(title_lbl)
		top_row.add_child(val_lbl)
		row.add_child(top_row)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(sdef[1])
		slider.custom_minimum_size = Vector2(480, 38)
		var cb: Callable = sdef[2]
		slider.value_changed.connect(func(v: float):
			val_lbl.text = "%d %%" % int(round(v * 100.0))
			cb.call(v)
		)
		row.add_child(slider)
		box.add_child(row)
		focus_controls.append(slider)

	var aim_button := CheckButton.new()
	aim_button.text = "SELBST ZIELEN (RECHTER STICK)" if TouchControls.phone() else "SELBST ZIELEN (RECHTER STICK / MAUS)"
	aim_button.button_pressed = game.manual_aim
	aim_button.custom_minimum_size = Vector2(480, 52)
	aim_button.set_meta("manual_aim", true)
	aim_button.toggled.connect(func(v: bool):
		game.ui_confirmed.emit(aim_button)
		game.manual_aim = v
		game.save_settings()
	)
	box.add_child(aim_button)
	focus_controls.append(aim_button)

	var shake_button := CheckButton.new()
	shake_button.text = "BILDSCHIRMWACKELN UND TREFFERSTOPP"
	shake_button.button_pressed = game.shake_enabled
	shake_button.custom_minimum_size = Vector2(480, 52)
	shake_button.toggled.connect(func(v: bool):
		game.ui_confirmed.emit(shake_button)
		game.shake_enabled = v
		game.save_settings()
	)
	box.add_child(shake_button)
	focus_controls.append(shake_button)

	var numbers := CheckButton.new()
	numbers.text = "SCHADENSZAHLEN"
	numbers.button_pressed = game.numbers_enabled
	numbers.custom_minimum_size = Vector2(480, 52)
	numbers.set_meta("numbers", true)
	numbers.toggled.connect(func(v: bool):
		game.ui_confirmed.emit(numbers)
		game.numbers_enabled = v
		CombatEffects3D.numbers = v
		game.save_settings()
	)
	box.add_child(numbers)
	focus_controls.append(numbers)

	var fullscreen := CheckButton.new()
	fullscreen.text = "VOLLBILDMODUS"
	fullscreen.button_pressed = game.fullscreen_enabled
	fullscreen.custom_minimum_size = Vector2(480, 52)
	fullscreen.toggled.connect(func(v: bool):
		game.ui_confirmed.emit(fullscreen)
		game.fullscreen_enabled = v
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
		game.save_settings()
	)
	box.add_child(fullscreen)
	focus_controls.append(fullscreen)

	var on_phone := OS.has_feature("mobile")
	fullscreen.visible = not on_phone
	if on_phone:
		focus_controls.erase(fullscreen)
	if on_phone:
		var rate := CheckButton.new()
		rate.text = "120 BILDER PRO SEKUNDE (SONST RUHIGE 60)"
		rate.button_pressed = game.full_rate
		rate.custom_minimum_size = Vector2(480, 52)
		rate.set_meta("full_rate", true)
		rate.toggled.connect(func(v: bool):
			game.ui_confirmed.emit(rate)
			game.full_rate = v
			game.apply_frame_rate()
			game.save_settings()
		)
		box.add_child(rate)
		focus_controls.append(rate)
	var quality_button := OptionButton.new()
	quality_button.custom_minimum_size = Vector2(480, 48)
	for label in (["GRAFIK: HOCH", "GRAFIK: OHNE LEUCHTEN", "GRAFIK: OHNE LEUCHTEN UND SCHATTEN"] if on_phone else ["GRAFIK: HOCH", "GRAFIK: MITTEL", "GRAFIK: NIEDRIG"]):
		quality_button.add_item(label)
	quality_button.select(["hoch", "mittel", "niedrig"].find(game.graphics_quality))
	quality_button.item_selected.connect(func(index: int):
		game.graphics_quality = ["hoch", "mittel", "niedrig"][index]
		game.world_3d.apply_quality(game.graphics_quality)
		game.save_settings()
	)
	box.add_child(quality_button)
	focus_controls.append(quality_button)

	var back_target := func():
		if game.resume_mode == "pause":
			game.show_pause()
		else:
			game.show_menu()
	var back := button(game, "", back_target, ScrapUI.ORANGE, Vector2(480, 54))
	InputHints.follow(back, "ZURÜCK  [ESC]", "ZURÜCK  [B]", "ZURÜCK")
	box.add_child(back)
	focus_controls.append(back)

	wire_vertical_focus(focus_controls)
	focus_controls[0].grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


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

	var pause_title := heading("PAUSE", 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	pause_title.add_theme_font_override("font", ScrapUI.font(700, 6))
	box.add_child(pause_title)

	var b_resume := button(game, "WEITER", game.resume_game, ScrapUI.ORANGE, Vector2(390, 54))
	var b_settings := button(game, "EINSTELLUNGEN", func():
		game.resume_mode = "pause"
		game.show_settings()
	, ScrapUI.CYAN, Vector2(390, 54))
	var b_quit := button(game, "AUFGEBEN", func(): game.show_end(false), ScrapUI.ORANGE, Vector2(390, 54))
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
	var fought: bool = game.mode == "playing" and not game.autoplay
	game.play_sfx(&"victory" if victory else &"game_over")
	game.play_music("menu")
	game.mode = "end"
	game.clear_ui()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()

	ScrapUI.edge_shade(game.panel, SIDE_LEFT, 420.0, 0.35)
	# Left side: "DEIN ROBOTER" showcase header above the rotating 3D Mech on the platform
	var lb_box := VBoxContainer.new()
	lb_box.position = Vector2(56, 44)
	lb_box.add_theme_constant_override("separation", 0)
	game.panel.add_child(lb_box)
	if not victory and game.hp <= 0.0 and game.pilot.on_foot():
		var who: Dictionary = PilotCatalog.PILOTS[game.progress.selected_pilot]
		lb_box.add_child(heading(who.title, 30, Color.WHITE))
		lb_box.add_child(heading(who.role, 15, ScrapUI.TEXT_MUTED))
	else:
		lb_box.add_child(heading("TAGESEINSATZ" if game.progress.on_loan() else "DEIN MECH  ·  RANG %d" % game.progress.rank, 30, Color.WHITE))
		var skin_res: SkinDefinition = game.get_selected_skin_resource()
		lb_box.add_child(heading("LACKIERUNG  " + (skin_res.title.to_upper() if skin_res else "STANDARD"), 15, ScrapUI.TEXT_MUTED))

	# Right side: Victory/Game-Over Banner, Statistics, Equipped Modules List, and Action Buttons
	var right_frame := PanelContainer.new()
	var rstyle := ScrapUI.make_chamfer_style(Color(0.045, 0.068, 0.105, 0.92), ScrapUI.CYAN if victory else ScrapUI.ORANGE, 2, 12, 6)
	rstyle.content_margin_left = 26
	rstyle.content_margin_right = 26
	rstyle.content_margin_top = 20
	rstyle.content_margin_bottom = 20
	right_frame.add_theme_stylebox_override("panel", rstyle)
	right_frame.position = Vector2(560, 36)
	right_frame.custom_minimum_size = Vector2(666, 0)
	game.panel.add_child(right_frame)
	ScrapUI.anchor_horizontal(right_frame, 1.0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	right_frame.add_child(box)

	var gave_up: bool = not victory and game.hp > 0
	var title := "ENDLOSKAMPF BEENDET" if game.endless else "ARENA GESICHERT" if victory else ("EINSATZ ABGEBROCHEN" if gave_up else "PILOT GEFALLEN")
	var kicker := "SIEG" if victory else "EINSATZ BEENDET"
	if game.endless:
		var lasted := int(game.elapsed - game.endless_from)
		kicker = "%d BOSSE BESIEGT  ·  %02d:%02d NACH DEM SIEG" % [game.bosses_down, lasted / 60, lasted % 60]
	box.add_child(heading(kicker, 17, ScrapUI.CYAN if victory else ScrapUI.ORANGE))
	var banner := heading(title, 46, Color.WHITE)
	banner.add_theme_font_override("font", ScrapUI.font(700, 2))
	box.add_child(banner)

	# Stats Grid
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.045, 0.075, 0.92), ScrapUI.BORDER_STEEL, 1, 8))
	box.add_child(stats_panel)

	var stats_grid := GridContainer.new()
	stats_grid.columns = 5
	stats_grid.add_theme_constant_override("h_separation", 24)
	stats_grid.add_theme_constant_override("v_separation", 6)
	stats_panel.add_child(stats_grid)

	var mech_state: UpgradeState = game.pilot.mech_state(game)
	var levels := mech_state.levels.duplicate()
	levels.merge(game.state.levels)
	for pair in [
		["ZEIT", "%02d:%02d" % [int(game.elapsed) / 60, int(game.elapsed) % 60], ScrapUI.TEXT_LIGHT],
		["ABSCHÜSSE", str(game.kills), ScrapUI.ORANGE],
		["SCHROTT", str(game.total_scrap), ScrapUI.CYAN],
		["STUFE", str(game.level), ScrapUI.TEXT_LIGHT],
		["BESTE KOMBO", "×%d" % game.combo.best, ScrapUI.ORANGE],
	]:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(heading(pair[0], 13, ScrapUI.TEXT_MUTED))
		cell.add_child(heading(pair[1], 30, pair[2]))
		stats_grid.add_child(cell)

	var today: Dictionary = game.daily_result
	if not today.is_empty():
		var words := "TAGESEINSATZ  ·  %s PUNKTE" % DailyRun.grouped(today.points)
		words += "  ·  NEUER BESTWERT" if today.record else "  ·  BESTWERT %s" % DailyRun.grouped(today.best)
		box.add_child(heading(words, 21, Color("ffc873")))
		if today.reward > 0:
			box.add_child(heading("+%d SCHROTT FÜR DEN EINSATZ DES TAGES" % today.reward, 15, ScrapUI.CYAN))
	if game.last_banked_scrap > 0:
		var bonus: float = Mutations.scrap_bonus(game.progress.mutations)
		var gained := "+%d SCHROTT AUFS KONTO" % game.last_banked_scrap
		if game.victory_bonus > 0:
			gained += "  ·  DAVON %d SIEGPRÄMIE" % game.victory_bonus
		elif bonus > 0.0:
			gained += "  ·  DAVON +%d %% DURCH MUTATIONEN" % roundi(bonus * 100.0)
		box.add_child(heading(gained, 15, ScrapUI.CYAN))
	if game.new_ranks > 0:
		box.add_child(heading("MECH-RANG %d ERREICHT  ·  DAUERHAFT +%d HÜLLE, +%d %% SCHADEN" % [game.progress.rank, roundi(game.new_ranks * ProgressState.RANK_HULL), roundi(game.new_ranks * ProgressState.RANK_DAMAGE * 100.0)], 17, Color("ffc873")))
	if game.opened_step > 0:
		box.add_child(heading("STUFE %d IST JETZT IM HANGAR ZU HABEN" % game.opened_step, 17, UpgradeScreen.GAIN))
	for gid: String in game.new_goals.slice(0, 2):
		var goal: Dictionary = UnlockCatalog.GOALS[gid]
		box.add_child(heading("FREIGESCHALTET: %s  ·  DAUERHAFT %s" % [goal.title, str(goal.perk_text).to_upper()], 16, UpgradeScreen.GAIN))
	if game.new_goals.size() > 2:
		box.add_child(heading("UND %d WEITERE ZIELE  ·  SIEHE FREISCHALTUNGEN" % (game.new_goals.size() - 2), 15, UpgradeScreen.GAIN))

	var other := BuildList.others(game)
	var caption := HBoxContainer.new()
	box.add_child(caption)
	var what := heading("SCHADEN JE WAFFE", 16, ScrapUI.CYAN)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_child(what)
	if not other.is_empty():
		caption.add_child(heading(other, 14, ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))

	var module_scroll := ScrollContainer.new()
	var may_go_on: bool = victory and not game.endless and today.is_empty()
	var news := mini(3, game.new_goals.size()) + (1 if game.new_ranks > 0 else 0) + (1 if game.last_banked_scrap > 0 else 0) + (1 if game.opened_step > 0 else 0) + (0 if today.is_empty() else 2 if today.reward > 0 else 1)
	module_scroll.custom_minimum_size = Vector2(0, maxf(124.0, (262 if may_go_on else 326) - news * 33))
	module_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	module_scroll.add_child(BuildList.grid(game, levels, 2, 298.0, false))
	box.add_child(module_scroll)

	var saved := heading("", 14, ScrapUI.CYAN)
	var small := HBoxContainer.new()
	small.add_theme_constant_override("separation", 10)
	var btn_save := button(game, "BILD SPEICHERN", func():
		var path := "user://scrapforge-%d.png" % int(Time.get_unix_time_from_system())
		game.save_image(path)
		saved.text = "GESPEICHERT: " + ProjectSettings.globalize_path(path)
	, ScrapUI.CYAN, Vector2(302, 50))
	if not today.is_empty():
		btn_save = button(game, "ERGEBNIS KOPIEREN", func():
			DailyRun.copy(game.daily, today)
			saved.text = DailyRun.COPIED
		, ScrapUI.CYAN, Vector2(302, 50))
		btn_save.set_meta("copy", true)
	var btn_retry := button(game, "NOCHMAL SPIELEN", game.start_game, ScrapUI.ORANGE, Vector2(614, 54))
	var btn_menu := button(game, "HAUPTMENÜ", game.show_menu, ScrapUI.CYAN, Vector2(302, 50))
	var btn_leave := button(game, QUIT, game.leave_game, ScrapUI.ORANGE, Vector2(198, 50))
	btn_leave.set_meta("quit", true)
	for b: Button in [btn_menu, btn_save, btn_leave]:
		b.custom_minimum_size.x = 198
		b.add_theme_font_size_override("font_size", 18)
		_tight(b)
	var choices: Array[Control] = [btn_retry, btn_menu]
	if may_go_on:
		var btn_on := button(game, "WEITERKÄMPFEN  ·  ÜBERNIMM DAS WRACK", game.go_endless, ScrapUI.ORANGE, Vector2(614, 54))
		btn_on.set_meta("go_endless", true)
		choices.push_front(btn_on)
		box.add_child(btn_on)
	box.add_child(btn_retry)
	small.add_child(btn_menu)
	small.add_child(btn_save)
	small.add_child(btn_leave)
	box.add_child(small)
	box.add_child(saved)
	wire_horizontal_focus([btn_menu, btn_save, btn_leave])
	for b: Button in [btn_save, btn_leave]:
		b.focus_neighbor_top = btn_retry.get_path()
		b.focus_neighbor_bottom = choices[0].get_path()
	wire_vertical_focus(choices)
	choices[0].grab_focus()
	if fought:
		game.wait_for_hands(END_PAUSE)
		# The buttons light up when they listen, see main.wait_for_hands().
		for row: Control in [choices[0], btn_retry, small]:
			row.modulate.a = 0.25
			row.create_tween().tween_property(row, "modulate:a", 1.0, 0.25).set_delay(END_PAUSE - 0.25)
