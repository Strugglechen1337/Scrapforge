class_name HangarScreen
extends RefCounted
## Hangar UI: chassis, arena, paints, pilot outfits, permanent upgrades, laboratory, and base expansion.

## What stays selected when the hangar is rebuilt after a purchase or a choice.
## Paints are left out: the chosen paint is where the selection starts anyway.
const HANGAR_KEYS: Array[StringName] = [&"progress_buy_id", &"pilot_buy_id", &"progress_reset", &"extend_base", &"hangar_tab", &"parts_slot", &"part_id", &"chassis_id", &"arena_id", &"pilot_id", &"outfit_id"]


static func _hangar_key(control: Control) -> Array:
	if control != null:
		for key in HANGAR_KEYS:
			if control.has_meta(key):
				return [key, control.get_meta(key)]
	return []


static func show(game) -> void:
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

	box.add_child(GameMenus.heading("DEIN HANGAR", 34, Color.WHITE))
	var focus_controls: Array[Control] = []
	var for_pilot: bool = game.hangar_tab == "pilot"
	var for_lab: bool = game.hangar_tab == "lab"
	var for_parts: bool = game.hangar_tab == "parts"
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for tab: Array in [["mech", "MECH"], ["parts", "TEILE"], ["pilot", "PILOT"], ["lab", "LABOR"]]:
		var is_open: bool = game.hangar_tab == tab[0]
		var tb := GameMenus.button(game, tab[1], func():
			game.hangar_tab = tab[0]
			game.show_hangar()
		, ScrapUI.CYAN if is_open else ScrapUI.ORANGE, Vector2(73, 44))
		GameMenus._tight(tb)
		tb.add_theme_font_size_override("font_size", 15)
		GameMenus._mark_selected(tb, is_open)
		tb.set_meta("hangar_tab", tab[0])
		tabs.add_child(tb)
		focus_controls.append(tb)
	if for_pilot:
		_pilot_choice(game, box, focus_controls)
	elif for_parts:
		PartsScreen.places(game, box, focus_controls)
	else:
		_mech_choice(game, box, focus_controls)

	var unlocks_btn := GameMenus.button(game, "ZIELE & FREISCHALTUNGEN", game.show_unlocks, ScrapUI.CYAN, Vector2(310, 42))
	unlocks_btn.set_meta("open_unlocks", true)
	box.add_child(unlocks_btn)
	focus_controls.append(unlocks_btn)

	var back := GameMenus.button(game, "ZURÜCK ZUM HAUPTMENÜ", game.show_menu, ScrapUI.ORANGE, Vector2(310, 44))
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
	ubox.add_child(GameMenus.heading("PILOTENTRAINING" if for_pilot else MechParts.SLOT_TITLES[game.parts_slot] if for_parts else ("FORSCHUNGSLABOR" if for_lab else "DAUERHAFTE UPGRADES"), 26, Color.WHITE))
	ubox.add_child(GameMenus.heading("SCHROTT-KONTO: %d" % game.progress.scrap, 15, ScrapUI.CYAN))
	var rank: int = game.progress.rank
	if for_pilot:
		ubox.add_child(GameMenus.heading("GILT FÜR REX UND NOVA", 15, Color("ffc873")))
	elif for_parts:
		ubox.add_child(GameMenus.heading("GILT FÜR JEDEN DEINER MECHS", 15, Color("ffc873")))
	elif for_lab:
		ubox.add_child(GameMenus.heading("GILT FÜR ALLE MECHS UND PILOTEN", 15, Color("ffc873")))
	else:
		ubox.add_child(GameMenus.heading("%s  ·  RANG %d  ·  +%d HÜLLE  ·  +%d %% SCHADEN" % [ChassisCatalog.get_def(game.progress.selected_chassis).title.get_slice(" ", 0), rank, roundi(rank * ProgressState.RANK_HULL), roundi(rank * ProgressState.RANK_DAMAGE * 100.0)], 15, Color("ffc873")))

	var usep := ColorRect.new()
	usep.custom_minimum_size = Vector2(0, 2)
	usep.color = Color(0.20, 0.96, 1.0, 0.45)
	ubox.add_child(usep)

	var any_bought := false
	for uid: String in ([] if for_parts else ProgressState.PILOT_UPGRADE_IDS if for_pilot else (ProgressState.LAB_IDS if for_lab else ProgressState.UPGRADE_IDS)):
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
		var t_lbl := GameMenus.heading(cfg["title"], 17, Color.WHITE)
		t_lbl.custom_minimum_size = Vector2(152, 0)
		info.add_child(t_lbl)
		var d_lbl := GameMenus.heading(cfg["desc"], 14, ScrapUI.TEXT_MUTED)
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
		var buy_btn := GameMenus.button(game, btn_txt, func():
			if game.progress.train(uid) if for_pilot else game.progress.buy(uid):
				game.progress.save()
				game.play_sfx(&"upgrade")
				game.show_hangar()
		, ScrapUI.CYAN if can_buy else ScrapUI.BORDER_STEEL, Vector2(94, 44))
		buy_btn.disabled = not can_buy
		buy_btn.set_meta("pilot_buy_id" if for_pilot else "progress_buy_id", uid)
		if gate >= 0:
			GameMenus._tight(buy_btn)
			buy_btn.add_theme_font_size_override("font_size", 13)
			buy_btn.add_theme_color_override("font_disabled_color", Color("ffc873"))
			buy_btn.set_meta("gate", gate)
		elif lv < max_lv:
			buy_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			GameMenus._tight(buy_btn)
			buy_btn.get_theme_stylebox("normal").content_margin_right = 16
			for state in ["hover", "focus", "pressed", "disabled"]:
				buy_btn.get_theme_stylebox(state).content_margin_right = 16
			var coin := ScrapUI.Glyph.new("scrap", ScrapUI.CYAN if can_buy else ScrapUI.BORDER_STEEL, 20)
			coin.position = Vector2(12, 12)
			buy_btn.add_child(coin)
		hbox.add_child(buy_btn)
		focus_controls.append(buy_btn)

	if for_parts:
		PartsScreen.shelf(game, ubox, focus_controls)
	var uspacer := Control.new()
	uspacer.custom_minimum_size = Vector2(0, 8)
	ubox.add_child(uspacer)

	var reset_btn := GameMenus.button(game, "ALLE ZURÜCKSETZEN (100 %)", func():
		if (game.progress.reset_training() if for_pilot else game.progress.reset_upgrades(ProgressState.LAB_IDS if for_lab else ProgressState.UPGRADE_IDS)) > 0:
			game.progress.save()
			game.play_sfx(&"upgrade")
			game.show_hangar()
	, ScrapUI.ORANGE, Vector2(316, 40))
	reset_btn.disabled = not any_bought
	reset_btn.set_meta("progress_reset", true)
	if for_parts:
		reset_btn.free()
	else:
		ubox.add_child(reset_btn)
		focus_controls.append(reset_btn)

	upg_frame.position = Vector2(ScrapUI.DESIGN_SIZE.x - 20.0 - upg_frame.get_combined_minimum_size().x, 36.0)
	ScrapUI.anchor_horizontal(upg_frame, 1.0)

	if not for_pilot:
		_base_plate(game, focus_controls)
	GameMenus.wire_vertical_focus(focus_controls)

	var same := focus_controls.filter(func(c: Control) -> bool: return not kept.is_empty() and _hangar_key(c) == kept)
	if not same.is_empty():
		same[0].grab_focus()
	elif for_pilot or for_parts:
		focus_controls[1].grab_focus()
	else:
		game.hangar_buttons[maxi(0, game.SKIN_IDS.find(game.selected_skin))].grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


## Chassis, arena and paint.
static func _mech_choice(game, box: VBoxContainer, focus_controls: Array[Control]) -> void:
	box.add_child(GameMenus.heading("CHASSIS", 13, ScrapUI.CYAN))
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
		var cb := GameMenus.button(game, label_txt if unlocked else "%s\n%s" % [label_txt, game.progress.unlock_progress(cid)], func():
			if unlocked:
				game.progress.selected_chassis = cid
				game.progress.save()
				game.show_hangar()
		, ScrapUI.CYAN if is_sel else (ScrapUI.ORANGE if unlocked else ScrapUI.BORDER_STEEL), Vector2(99, 42))
		cb.add_theme_font_size_override("font_size", (10 if cid == "vanguard" else 11) if not unlocked else (14 if label_txt.length() < 10 else 12))
		GameMenus._tight(cb)
		GameMenus._mark_selected(cb, is_sel)
		cb.clip_text = true
		cb.disabled = not unlocked
		cb.add_theme_color_override("font_disabled_color", Color("d8b478"))
		cb.tooltip_text = "%s\n%s\nRang %d" % [cdef["role"], cdef["desc"], game.progress.rank_of(cid)] if unlocked else "Freischalten: " + ProgressState.unlock_hint(cid)
		cb.set_meta("chassis_id", cid)
		chassis_row.add_child(cb)
		focus_controls.append(cb)

	box.add_child(GameMenus.heading("ARENA", 13, ScrapUI.CYAN))
	var arena_row := GridContainer.new()
	arena_row.columns = 4
	arena_row.add_theme_constant_override("h_separation", 6)
	arena_row.add_theme_constant_override("v_separation", 6)
	box.add_child(arena_row)
	var arena_w := (310 - 6 * 3) / 4
	for aid: String in ArenaCatalog.ARENA_IDS:
		var adef: Dictionary = ArenaCatalog.get_def(aid)
		var unlocked_a: bool = game.progress.is_arena_unlocked(aid)
		var is_sel_a: bool = (game.progress.selected_arena == aid)
		var a_txt: String = adef["short"]
		var ab := GameMenus.button(game, a_txt, func():
			if unlocked_a:
				game.progress.selected_arena = aid
				game.progress.save()
				game.show_hangar()
		, ScrapUI.CYAN if is_sel_a else (ScrapUI.ORANGE if unlocked_a else ScrapUI.BORDER_STEEL), Vector2(arena_w, 38))
		ab.add_theme_font_size_override("font_size", 12)
		GameMenus._tight(ab)
		GameMenus._mark_selected(ab, is_sel_a)
		ab.clip_text = true
		ab.disabled = not unlocked_a
		ab.set_meta("arena_id", aid)
		arena_row.add_child(ab)
		focus_controls.append(ab)

	box.add_child(GameMenus.heading("LACKIERUNG", 13, ScrapUI.CYAN))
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
	box.add_child(GameMenus.heading("PILOT", 13, ScrapUI.CYAN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for id: String in PilotCatalog.IDS:
		var chosen: bool = progress.selected_pilot == id
		var b := GameMenus.button(game, PilotCatalog.get_def(id).title, func():
			progress.selected_pilot = id
			progress.save()
			game.show_hangar()
		, ScrapUI.CYAN if chosen else ScrapUI.ORANGE, Vector2(152, 48))
		GameMenus._mark_selected(b, chosen)
		b.set_meta("pilot_id", id)
		row.add_child(b)
		focus_controls.append(b)
	var about := GameMenus.heading(PilotCatalog.get_def(progress.selected_pilot).desc, 14, Color("c9d3dc"))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(310, 0)
	box.add_child(about)
	box.add_child(GameMenus.heading("OUTFIT", 13, ScrapUI.CYAN))
	var grid := _tile_grid(box)
	for id: String in PilotCatalog.OUTFITS:
		var tile := _paint_tile(game, game.skins[id], PilotCatalog.OUTFIT_TITLES[id], progress.outfit() == id, progress.is_livery_unlocked(id), _livery_hint(id), func():
			progress.outfits[progress.selected_pilot] = id
			progress.save()
			game.show_hangar())
		tile.set_meta("outfit_id", id)
		grid.add_child(tile)
		focus_controls.append(tile)
	var note := GameMenus.heading("Outfits und Lackierungen schaltest du zusammen über Ziele frei. Im Einsatz trägt der Pilot immer Helm.", 13, ScrapUI.TEXT_MUTED)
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
	var b := GameMenus.button(game, "", pressed, ScrapUI.CYAN if active else (ScrapUI.ORANGE if open else ScrapUI.BORDER_STEEL), Vector2(99, 58))
	GameMenus._mark_selected(b, active)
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
	var text := GameMenus.heading(title.to_upper() if open else "GESPERRT", 12, Color.WHITE if open else ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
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
	info.add_child(GameMenus.heading("BASIS STUFE %d  ·  %s" % [stage, ProgressState.BASE[stage].title], 20, Color.WHITE))
	if stage < ProgressState.BASE_MAX:
		var next: Dictionary = ProgressState.BASE[stage + 1]
		info.add_child(GameMenus.heading("NÄCHSTE STUFE: " + next.title, 14, ScrapUI.CYAN))
		var need := ""
		if int(game.progress.stats["bosses_defeated"]) < next.bosses:
			need = "  ·  ERST EINEN BOSS BESIEGEN"
		info.add_child(GameMenus.heading(next.text + need, 14, Color("ffc873")))
		var build := GameMenus.button(game, "AUSBAUEN  %d" % next.cost, func():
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
		info.add_child(GameMenus.heading("VOLL AUSGEBAUT", 14, Color("ffc873")))
	frame.position = Vector2((ScrapUI.DESIGN_SIZE.x - 540.0) * 0.5 - 14.0, ScrapUI.DESIGN_SIZE.y - 24.0 - frame.get_combined_minimum_size().y)
	ScrapUI.anchor_horizontal(frame, 0.5)
