class_name EndScreen
extends RefCounted
## Post-run report: mech showcase, statistics, weapon damage report, daily share, and endless mode entry.


static func show(game, victory: bool) -> void:
	var fought: bool = game.mode == "playing" and not game.autoplay
	game.play_sfx(&"victory" if victory else &"game_over")
	game.play_music("menu")
	game.mode = "end"
	game.clear_ui()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()

	ScrapUI.edge_shade(game.panel, SIDE_LEFT, 420.0, 0.35)
	# Left side: showcase header above the rotating 3D Mech on the platform
	var lb_box := VBoxContainer.new()
	lb_box.position = Vector2(56, 44)
	lb_box.add_theme_constant_override("separation", 0)
	game.panel.add_child(lb_box)
	if not victory and game.hp <= 0.0 and game.pilot.on_foot():
		var who: Dictionary = PilotCatalog.PILOTS[game.progress.selected_pilot]
		lb_box.add_child(GameMenus.heading(who.title, 30, Color.WHITE))
		lb_box.add_child(GameMenus.heading(who.role, 15, ScrapUI.TEXT_MUTED))
	else:
		lb_box.add_child(GameMenus.heading(("WOCHENEINSATZ" if game.daily.has("week") else "TAGESEINSATZ") if game.progress.on_loan() else "DEIN MECH  ·  RANG %d" % game.progress.rank, 30, Color.WHITE))
		var skin_res: SkinDefinition = game.get_selected_skin_resource()
		lb_box.add_child(GameMenus.heading("LACKIERUNG  " + (skin_res.title.to_upper() if skin_res else "STANDARD"), 15, ScrapUI.TEXT_MUTED))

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
	if not game.endless and not game.mission.title(victory).is_empty():
		title = game.mission.title(victory)
	var kicker := "SIEG" if victory else "EINSATZ BEENDET"
	if game.endless:
		var lasted := int(game.elapsed - game.endless_from)
		kicker = "%d BOSSE BESIEGT  ·  %02d:%02d NACH DEM SIEG" % [game.bosses_down, lasted / 60, lasted % 60]
	if not game.progress.nickname.is_empty():
		kicker += "  ·  " + game.progress.nickname
	box.add_child(GameMenus.heading(kicker, 17, ScrapUI.CYAN if victory else ScrapUI.ORANGE))
	var banner := GameMenus.heading(title, 46, Color.WHITE)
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
		cell.add_child(GameMenus.heading(pair[0], 13, ScrapUI.TEXT_MUTED))
		cell.add_child(GameMenus.heading(pair[1], 30, pair[2]))
		stats_grid.add_child(cell)

	var today: Dictionary = game.daily_result
	if not today.is_empty():
		var words := ("WOCHENEINSATZ  ·  %s PUNKTE" if game.daily.has("week") else "TAGESEINSATZ  ·  %s PUNKTE") % DailyRun.grouped(today.points)
		words += "  ·  NEUER BESTWERT" if today.record else "  ·  BESTWERT %s" % DailyRun.grouped(today.best)
		box.add_child(GameMenus.heading(words, 21, Color("ffc873")))
		if today.reward > 0:
			box.add_child(GameMenus.heading(("+%d SCHROTT FÜR DEN EINSATZ DER WOCHE" if game.daily.has("week") else "+%d SCHROTT FÜR DEN EINSATZ DES TAGES") % today.reward, 15, ScrapUI.CYAN))
	var chapter := Campaign.node(game.campaign)
	if not chapter.is_empty() and victory:
		var first: bool = game.campaign_result.get("first", false)
		box.add_child(GameMenus.heading("KAMPAGNE  ·  %s%s" % [chapter.title, "  ·  +%d SCHROTT" % chapter.pay if first else ""], 21, Color("ffc873")))
		var words := GameMenus.heading("%s:  „%s“" % [Campaign.WHO[chapter.won[0]][0], chapter.won[1]], 16, Campaign.WHO[chapter.won[0]][1])
		words.add_theme_font_override("font", ScrapUI.font(600, 0))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(610, 0)
		box.add_child(words)
		if game.campaign_result.get("arena", "") != "":
			box.add_child(GameMenus.heading("ARENA FREIGESCHALTET: %s" % game.campaign_result.arena, 17, UpgradeScreen.GAIN))
	if game.last_banked_scrap > 0:
		var bonus: float = Mutations.scrap_bonus(game.progress.mutations)
		var gained := "+%d SCHROTT AUFS KONTO" % game.last_banked_scrap
		if game.victory_bonus > 0:
			gained += "  ·  DAVON %d SIEGPRÄMIE" % game.victory_bonus
		elif bonus > 0.0:
			gained += "  ·  DAVON +%d %% DURCH MUTATIONEN" % roundi(bonus * 100.0)
		box.add_child(GameMenus.heading(gained, 15, ScrapUI.CYAN))
	if game.new_ranks > 0:
		box.add_child(GameMenus.heading("MECH-RANG %d ERREICHT  ·  DAUERHAFT +%d HÜLLE, +%d %% SCHADEN" % [game.progress.rank, roundi(game.new_ranks * ProgressState.RANK_HULL), roundi(game.new_ranks * ProgressState.RANK_DAMAGE * 100.0)], 17, Color("ffc873")))
	for id: String in game.new_parts:
		box.add_child(GameMenus.heading("BAUTEIL GEFUNDEN: %s%s" % [MechParts.DEFS[id].title, "  ·  EINGEBAUT" if game.progress.fitted.get(MechParts.DEFS[id].slot, "") == id else "  ·  IM HANGAR EINBAUEN"], 17, MechParts.GOLD))
	for got: Array in game.new_mastery.slice(0, 2):
		var step: Dictionary = WeaponMastery.RANKS[got[1] - 1]
		box.add_child(GameMenus.heading("%s: MEISTERSCHAFT %s  ·  +%d %% SCHADEN  ·  NEUE LACKIERUNG" % [game.definitions[got[0]].title.to_upper(), step.title, roundi(got[1] * WeaponMastery.PER_RANK * 100.0)], 16, step.tint))
	if game.opened_step > 0:
		box.add_child(GameMenus.heading("STUFE %d IST JETZT IM HANGAR ZU HABEN" % game.opened_step, 17, UpgradeScreen.GAIN))
	for gid: String in game.new_goals.slice(0, 2):
		var goal: Dictionary = UnlockCatalog.GOALS[gid]
		box.add_child(GameMenus.heading("FREIGESCHALTET: %s  ·  DAUERHAFT %s" % [goal.title, str(goal.perk_text).to_upper()], 16, UpgradeScreen.GAIN))
	if game.new_goals.size() > 2:
		box.add_child(GameMenus.heading("UND %d WEITERE ZIELE  ·  SIEHE FREISCHALTUNGEN" % (game.new_goals.size() - 2), 15, UpgradeScreen.GAIN))

	if not game.finds.owned.is_empty():
		# On the free side, under the name of the mech. Seven in a row.
		lb_box.add_child(GameMenus.heading("PROTOTYPEN", 16, PrototypeIcon.GOLD))
		var shelf := GridContainer.new()
		shelf.columns = 7
		for id: String in game.finds.owned:
			shelf.add_child(PrototypeIcon.new(id, 46.0, true, game.finds.spent(id)))
		lb_box.add_child(shelf)

	var other := BuildList.others(game)
	var caption := HBoxContainer.new()
	box.add_child(caption)
	var what := GameMenus.heading("SCHADEN JE WAFFE", 16, ScrapUI.CYAN)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_child(what)
	if not other.is_empty():
		caption.add_child(GameMenus.heading(other, 14, ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))

	var module_scroll := ScrollContainer.new()
	var may_go_on: bool = victory and not game.endless and today.is_empty() and game.campaign.is_empty() and game.mission.may_go_on()
	var news: int = mini(3, game.new_goals.size()) + (1 if game.new_ranks > 0 else 0) + (1 if game.last_banked_scrap > 0 else 0) + (1 if game.opened_step > 0 else 0) + game.new_parts.size() + mini(2, game.new_mastery.size()) + (0 if chapter.is_empty() or not victory else 3) + (0 if today.is_empty() else 2 if today.reward > 0 else 1)
	module_scroll.custom_minimum_size = Vector2(0, maxf(124.0, (262 if may_go_on else 326) - news * 33))
	module_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	module_scroll.add_child(BuildList.grid(game, levels, 2, 298.0, false))
	box.add_child(module_scroll)

	var saved := GameMenus.heading("", 14, ScrapUI.CYAN)
	var small := HBoxContainer.new()
	small.add_theme_constant_override("separation", 10)
	var btn_save := GameMenus.button(game, "BILD SPEICHERN", func():
		var path := "user://scrapforge-%d.png" % int(Time.get_unix_time_from_system())
		game.save_image(path)
		saved.text = "GESPEICHERT: " + ProjectSettings.globalize_path(path)
	, ScrapUI.CYAN, Vector2(302, 50))
	if not today.is_empty():
		btn_save = GameMenus.button(game, "ERGEBNIS KOPIEREN", func():
			DailyRun.copy(game.daily, today)
			saved.text = DailyRun.COPIED
		, ScrapUI.CYAN, Vector2(302, 50))
		btn_save.set_meta("copy", true)
	var retry: Callable = RunMode.start.bind(game, game.mission.id)
	var again := "NOCHMAL SPIELEN"
	if not chapter.is_empty():
		retry = CampaignScreen.show.bind(game) if victory else Campaign.launch.bind(game, game.campaign)
		again = "WEITER ZUR KARTE" if victory else again
	var btn_retry := GameMenus.button(game, again, retry, ScrapUI.ORANGE, Vector2(614, 54))
	var btn_menu := GameMenus.button(game, "HAUPTMENÜ", game.show_menu, ScrapUI.CYAN, Vector2(302, 50))
	var btn_leave := GameMenus.button(game, GameMenus.QUIT, game.leave_game, ScrapUI.ORANGE, Vector2(198, 50))
	btn_leave.set_meta("quit", true)
	for b: Button in [btn_menu, btn_save, btn_leave]:
		b.custom_minimum_size.x = 198
		b.add_theme_font_size_override("font_size", 18)
		GameMenus._tight(b)
	var choices: Array[Control] = [btn_retry, btn_menu]
	var fade_rows: Array[Control] = [btn_retry, small]
	if may_go_on:
		var btn_on := GameMenus.button(game, "WEITERKÄMPFEN  ·  ÜBERNIMM DAS WRACK", game.go_endless, ScrapUI.ORANGE, Vector2(614, 54))
		btn_on.set_meta("go_endless", true)
		choices.push_front(btn_on)
		fade_rows.push_front(btn_on)
		box.add_child(btn_on)
	box.add_child(btn_retry)
	small.add_child(btn_menu)
	small.add_child(btn_save)
	small.add_child(btn_leave)
	box.add_child(small)
	box.add_child(saved)
	GameMenus.wire_horizontal_focus([btn_menu, btn_save, btn_leave])
	for b: Button in [btn_save, btn_leave]:
		b.focus_neighbor_top = btn_retry.get_path()
		b.focus_neighbor_bottom = choices[0].get_path()
	GameMenus.wire_vertical_focus(choices)
	choices[0].grab_focus()
	if fought:
		game.wait_for_hands(GameMenus.END_PAUSE)
		# The buttons light up when they listen, see main.wait_for_hands().
		for row: Control in fade_rows:
			row.modulate.a = 0.25
			row.create_tween().tween_property(row, "modulate:a", 1.0, 0.25).set_delay(GameMenus.END_PAUSE - 0.25)
