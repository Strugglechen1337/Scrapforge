class_name SettingsScreen
extends RefCounted
## Audio, display, controls, and graphics quality settings screen.


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


static func show(game) -> void:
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

	box.add_child(GameMenus.heading(_t("EINSTELLUNGEN"), 38, Color.WHITE))
	box.add_child(GameMenus.heading(_t("AUDIO · ANZEIGE · SYSTEM"), 15, ScrapUI.CYAN))

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.2, 0.96, 1.0, 0.55)
	box.add_child(sep)

	var focus_controls: Array[Control] = []

	var am = game.get_node_or_null("/root/AudioManager")
	var slider_defs := [
		[_t("GESAMTLAUTSTÄRKE"), am.get_volume("Master") if am else 0.85, func(v: float): if am: am.set_volume("Master", v)],
		[_t("MUSIKLAUTSTÄRKE"), am.get_volume("Musik") if am else 0.75, func(v: float): if am: am.set_volume("Musik", v)],
		[_t("EFFEKTLAUTSTÄRKE"), am.get_volume("Effekte") if am else 0.85, func(v: float): if am: am.set_volume("Effekte", v)],
	]
	for sdef in slider_defs:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var top_row := HBoxContainer.new()
		var title_lbl := GameMenus.heading(sdef[0], 17, ScrapUI.TEXT_LIGHT)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val_lbl := GameMenus.heading("%d %%" % int(round(float(sdef[1]) * 100.0)), 17, ScrapUI.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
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
	aim_button.text = _t("SELBST ZIELEN (RECHTER STICK)") if TouchControls.phone() else _t("SELBST ZIELEN (RECHTER STICK / MAUS)")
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
	shake_button.text = _t("BILDSCHIRMWACKELN UND TREFFERSTOPP")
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
	numbers.text = _t("SCHADENSZAHLEN")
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
	fullscreen.text = _t("VOLLBILDMODUS")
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
		var rate := CheckButton.new()
		rate.text = _t("120 BILDER PRO SEKUNDE (SONST RUHIGE 60)")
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
	for label in ([_t("GRAFIK: HOCH"), _t("GRAFIK: OHNE LEUCHTEN"), _t("GRAFIK: OHNE LEUCHTEN UND SCHATTEN")] if on_phone else [_t("GRAFIK: HOCH"), _t("GRAFIK: MITTEL"), _t("GRAFIK: NIEDRIG")]):
		quality_button.add_item(label)
	quality_button.select(["hoch", "mittel", "niedrig"].find(game.graphics_quality))
	quality_button.item_selected.connect(func(index: int):
		game.graphics_quality = ["hoch", "mittel", "niedrig"][index]
		game.world_3d.apply_quality(game.graphics_quality)
		game.save_settings()
	)
	box.add_child(quality_button)
	focus_controls.append(quality_button)

	var lang_button := OptionButton.new()
	lang_button.custom_minimum_size = Vector2(480, 44)
	lang_button.set_meta("language", true)
	lang_button.add_item("SPRACHE: DEUTSCH")
	lang_button.add_item("LANGUAGE: ENGLISH")
	lang_button.select(1 if game.language == "en" else 0)
	lang_button.item_selected.connect(func(index: int):
		game.language = "en" if index == 1 else "de"
		TranslationServer.set_locale(game.language)
		game.save_settings()
		game.show_settings()
	)
	box.add_child(lang_button)
	focus_controls.append(lang_button)

	var back_target := func():
		if game.resume_mode == "pause":
			game.show_pause()
		else:
			game.show_menu()
	var back := GameMenus.button(game, "", back_target, ScrapUI.ORANGE, Vector2(480, 54))
	InputHints.follow(back, _t("ZURÜCK  [ESC]"), _t("ZURÜCK  [B]"), _t("ZURÜCK"))
	box.add_child(back)
	focus_controls.append(back)

	GameMenus.wire_vertical_focus(focus_controls)
	focus_controls[0].grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()
