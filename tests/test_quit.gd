extends SceneTree
## [SPIEL BEENDEN] in the menu, in the pause and at the end; leaving a run loses nothing.

func _initialize() -> void:
	call_deferred("run")


func quit_button(game) -> Button:
	for b: Button in game.panel.find_children("*", "Button", true, false):
		if b.text == GameMenus.QUIT and not b.is_queued_for_deletion():
			return b
	return null


func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.progress = ProgressState.new()
	game.show_menu()
	assert(quit_button(game) != null)

	# The end screen offers it as well.
	game.start_game()
	game.show_end(false)
	await process_frame
	assert(quit_button(game) != null)

	# In the pause the first press only asks, and moving on takes the question back.
	game.start_game()
	game.total_scrap = 80
	game.kills = 25
	game.show_pause()
	await process_frame
	var leave := quit_button(game)
	assert(leave != null)
	var scrap: int = game.progress.scrap
	var kills: int = game.progress.stats["total_kills"]
	leave.grab_focus()
	leave.pressed.emit()
	assert(leave.text == GameMenus.QUIT_SURE and game.mode == "pause")
	assert(game.progress.scrap == scrap)
	leave.find_valid_focus_neighbor(SIDE_TOP).grab_focus()
	assert(leave.text == GameMenus.QUIT)

	# Leaving settles the run like giving up, once and on disk.
	game.settle_run()
	var banked: int = game.progress.scrap
	assert(banked > scrap and game.progress.stats["total_kills"] == kills + 25)
	game.settle_run()
	game.secure_run()
	assert(game.progress.scrap == banked and game.progress.unfinished == 0)
	var again := ProgressState.new()
	again.load_from()
	assert(again.scrap == banked)

	# The second press really ends the game.
	root.get_node("AudioManager").stop_all()
	await create_timer(1.0).timeout
	print("Beenden-Tests bestanden")
	leave.grab_focus()
	leave.pressed.emit()
	leave.pressed.emit()
	await create_timer(5.0).timeout
	print("FEHLER: das Spiel laeuft weiter")
	quit(1)
