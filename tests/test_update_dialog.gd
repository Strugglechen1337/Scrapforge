extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.updater.show_release({"tag_name": "v9.9.9", "body": "Test", "html_url": "https://github.com/Strugglechen1337/Scrapforge/releases/latest", "assets": []})
	await process_frame
	var focus := root.gui_get_focus_owner()
	assert(focus is Button and focus.text == "Herunterladen")
	game.updater.close()
	await process_frame
	assert(root.gui_get_focus_owner() is Button)
	# Back closes the window and does not leave the game.
	game.updater.notice("Test")
	game.updater.installing = true
	game._go_back()
	assert(is_instance_valid(game.updater.overlay))
	game.updater.installing = false
	game._go_back()
	assert(game.updater.overlay == null and game.mode == "menu")
	# A release found during a run waits for the menu.
	var found := {"tag_name": "v9.9.9", "html_url": "https://github.com/Strugglechen1337/Scrapforge/releases/latest", "assets": []}
	game.mode = "playing"
	game.updater._completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify(found).to_utf8_buffer())
	game.updater._process(0.0)
	assert(game.updater.overlay == null and not game.updater.waiting.is_empty())
	game.mode = "menu"
	game.updater._process(0.0)
	assert(is_instance_valid(game.updater.overlay) and game.updater.waiting.is_empty())
	game.updater.close()
	# Without a network the search at the start tries again a few times, then it gives up.
	game.updater.manual = false
	assert(game.updater.searches == 0)
	for i in 6:
		game.updater.searches = i
		game.updater._completed(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
		assert(game.updater.overlay == null)
	game.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(1.0).timeout
	print("Update-Dialog-Tests bestanden")
	quit()
