extends SceneTree

var focus_events := 0
var confirm_events := 0

func send_joy_button(button_index: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.device = 0
	press.button_index = button_index
	press.pressed = true
	root.push_input(press)
	var release := InputEventJoypadButton.new()
	release.device = 0
	release.button_index = button_index
	release.pressed = false
	root.push_input(release)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var theme_res := load("res://ui/theme.tres") as Theme
	assert(theme_res != null)
	# Linux has none of the system faces: the shipped one must hold the letters and stay narrow.
	assert(ScrapUI.has_face(["DejaVu Sans", "arial narrow"]) and not ScrapUI.has_face(["DejaVu Sans"]))
	var shipped := ScrapUI._shipped(700, 1)
	for letter in "AZazÄÖÜäöüß0189%×·–—„“":
		assert(shipped.base_font.has_char(letter.unicode_at(0)), letter)
	assert(shipped.get_string_size("FREISCHALTUNGEN", 0, -1, 40).x < 330.0)
	# Expanded canvases occupy the full window; a notch must be excluded.
	var normal := ScrapUI.safe_layout(Vector2(1920, 1080), Rect2(0, 0, 1920, 1080))
	assert(normal.is_equal_approx(Rect2(0, 0, 1920.0 / 1.35, 800)))
	var notched := ScrapUI.safe_layout(Vector2(2400, 1080), Rect2(400, 0, 2000, 1080))
	var physical_scale := 1080.0 / 800.0
	var physical := Rect2(notched.position * physical_scale, notched.size * physical_scale)
	assert(physical.position.x >= 400.0 - 0.01 and physical.end.x <= 2400.01)
	assert(physical.position.y >= 0 and physical.end.y <= 1080.01)

	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.ui_focus_changed.connect(func(_c): focus_events += 1)
	game.ui_confirmed.connect(func(_c): confirm_events += 1)
	await process_frame

	# 1. Main menu initial focus & gamepad D-Pad navigation
	assert(game.mode == "menu")
	assert(game.panel.theme == theme_res)
	assert(game.menu_buttons.size() == 8)
	assert(game.menu_buttons.any(func(button): return button.text == "ARCHIV"))
	game.progress.stats.total_kills = 1234
	ArchiveScreen.show(game, "statistik")
	assert(game.mode == "statistics")
	assert(game.panel.find_children("*", "Label", true, false).any(func(label): return "1.234" in label.text))
	game.show_menu()
	await process_frame
	game.progress.stats.enemy_7 = 1
	ArchiveScreen.show(game, "bestiarium")
	assert(game.mode == "bestiary")
	assert(game.panel.find_children("*", "Label", true, false).any(func(label): return "SPRENGLÄUFER" in label.text))
	assert(game.panel.find_children("*", "Label", true, false).any(func(label): return "UNBEKANNT" in label.text))
	game.show_menu()
	await process_frame
	assert(game.menu_buttons[0].text == "SPIELEN")
	TranslationServer.set_locale("en")
	game.show_menu()
	await process_frame
	assert(game.menu_buttons[0].text == "PLAY")
	TranslationServer.set_locale("de")
	game.show_menu()
	await process_frame
	assert(game.menu_buttons[0].text == "SPIELEN")
	for b in game.menu_buttons:
		assert(b.custom_minimum_size.y >= 48)
	assert(root.gui_get_focus_owner() == game.menu_buttons[0])

	send_joy_button(JOY_BUTTON_DPAD_DOWN)
	await process_frame
	assert(root.gui_get_focus_owner() == game.menu_buttons[1])
	assert(focus_events > 0)

	send_joy_button(JOY_BUTTON_DPAD_DOWN)
	await process_frame
	assert(root.gui_get_focus_owner() == game.menu_buttons[2])

	send_joy_button(JOY_BUTTON_DPAD_UP)
	await process_frame
	assert(root.gui_get_focus_owner() == game.menu_buttons[1])

	# Credits are available in the menu and contain the actual attribution file.
	game.show_credits()
	await process_frame
	assert(game.mode == "credits")
	var credits_labels: Array[Node] = game.panel.find_children("*", "RichTextLabel", true, false)
	assert(credits_labels.size() == 1)
	# Headings and links are set in type, but no name and no address may get lost.
	var shown: String = credits_labels[0].get_parsed_text()
	var source := FileAccess.get_file_as_string("res://CREDITS.md")
	for sought in ["https?://[^\\s,;)]+", "\\*\\*(.+?)\\*\\*"]:
		for found in RegEx.create_from_string(sought).search_all(source):
			assert(shown.contains(found.get_string(found.get_group_count())))
	assert(not shown.contains("**") and not shown.contains("\n#") and not shown.contains("[lb]"))
	assert(root.gui_get_focus_owner() != null)
	game.show_menu()
	await process_frame

	# 2. Hangar & saving/loading skin in user://settings.cfg
	var test_cfg := "user://test_ui_settings.cfg"
	game.select_skin("blue", test_cfg)
	assert(game.selected_skin == "blue")
	assert(FileAccess.file_exists(test_cfg))
	assert(game.world_3d.robot.skin == game.skins["blue"])
	var audio = root.get_node("AudioManager")
	var previous_music: float = audio.get_volume("Musik")
	audio.set_volume("Musik", 0.35, false)
	assert(audio.save_settings(test_cfg) == OK)
	game.save_settings(test_cfg)
	var combined := ConfigFile.new()
	assert(combined.load(test_cfg) == OK)
	assert(combined.get_value("player", "skin") == "blue")
	assert(is_equal_approx(float(combined.get_value("audio", "Musik")), 0.35))
	audio.set_volume("Musik", previous_music, false)

	game.selected_skin = "standard"
	game.load_settings(test_cfg)
	assert(game.selected_skin == "blue")
	game.fullscreen_enabled = true
	game.save_settings(test_cfg)
	game.fullscreen_enabled = false
	game.load_settings(test_cfg)
	assert(game.fullscreen_enabled)
	game.fullscreen_enabled = false

	# Restore default skin in settings
	game.select_skin("standard", test_cfg)
	assert(game.selected_skin == "standard")

	# 3. Upgrade selection (Aufstiegs-Auswahl) gamepad focus navigation, banish & confirmation
	game.start_game()
	game.choose_upgrade(true)
	await process_frame
	assert(game.mode == "upgrade")
	assert(game.upgrade_cards.size() == 3)
	var banish_btn: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("banish"))
	assert(banish_btn.size() == 1)
	var to_banish: String = game.upgrade_cards[0].get_meta("upgrade_id")
	banish_btn[0].pressed.emit()
	await process_frame
	assert(game.banishing and game.upgrade_cards[0].get_meta("upgrade_id") == to_banish)
	game.upgrade_cards[0].pressed.emit()
	await process_frame
	assert(not game.banishing and game.mode == "upgrade" and to_banish in game.state.banned and game.banishes == UpgradeScreen.BANISHES - 1)
	assert(game.upgrade_cards.all(func(c): return c.get_meta("upgrade_id") != to_banish))
	for card in game.upgrade_cards:
		assert(card.custom_minimum_size.y >= 48 and card.custom_minimum_size.x >= 48)
	assert(root.gui_get_focus_owner() == game.upgrade_cards[0])
	# Whoever is still hammering on a button takes no card by accident.
	assert(game.hands_off > 0)
	game.wait_for_hands(30.0)
	send_joy_button(JOY_BUTTON_A)
	await process_frame
	assert(game.mode == "upgrade")
	game.hands_off = 0

	send_joy_button(JOY_BUTTON_DPAD_RIGHT)
	await process_frame
	assert(root.gui_get_focus_owner() == game.upgrade_cards[1])

	send_joy_button(JOY_BUTTON_DPAD_RIGHT)
	await process_frame
	assert(root.gui_get_focus_owner() == game.upgrade_cards[2])

	send_joy_button(JOY_BUTTON_DPAD_LEFT)
	await process_frame
	assert(root.gui_get_focus_owner() == game.upgrade_cards[1])

	var chosen_id: String = game.upgrade_cards[1].get_meta("upgrade_id")
	var prev_lv: int = game.state.level(chosen_id)
	send_joy_button(JOY_BUTTON_A)
	await process_frame
	assert(game.mode == "playing")
	assert(game.state.level(chosen_id) == prev_lv + 1)
	assert(confirm_events > 0)

	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(1.0).timeout
	print("UI-, Controller-Fokus- und Skin-Tests bestanden")
	quit()

