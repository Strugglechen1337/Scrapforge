extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

## Scrap alone brings everything to step 3; the last two want a victory on HART and on ALBTRAUM.
func _test_gates() -> void:
	var p := ProgressState.new()
	p.scrap = 1000000
	var everything: Array = ProgressState.UPGRADE_IDS + ProgressState.LAB_IDS + ProgressState.PILOT_UPGRADE_IDS
	for wins in [[-1, 3], [0, 3], [1, 4], [2, 5]]:
		if wins[0] >= 0:
			p.difficulty = wins[0]
			p.record_run(0, true, 0)
		for id: String in everything:
			var pilots: bool = ProgressState.PILOT_UPGRADES.has(id)
			while p.train(id) if pilots else p.buy(id):
				pass
			var top := int((ProgressState.PILOT_UPGRADES[id] if pilots else ProgressState.upgrade_info(id)).max_level)
			var owned := p.pilot_level(id) if pilots else p.level(id)
			assert(owned == top - 5 + int(wins[1]), "%s steht auf %d nach Sieg %d" % [id, owned, wins[0]])
			assert(p.gate_of(id) == [1, 1, 2, -1][int(wins[0]) + 1])
	var spent := 0
	for id: String in everything:
		spent += int(p.paid[id])
	var left := p.scrap
	# At 1700 to 4500 scrap a run this keeps a player busy for about twenty of them.
	assert(spent > 45000 and spent < 80000, "Alles zusammen kostet %d" % spent)
	assert(p.reset_upgrades() + p.reset_upgrades(ProgressState.LAB_IDS) + p.reset_training() == spent and p.scrap == left + spent)
	print("Alles zusammen kostet ", spent)
	# A victory on the hardest level counts for the one below as well.
	var bold := ProgressState.new()
	bold.difficulty = 2
	bold.record_run(0, true, 0)
	assert(bold.step_limit("hull") == 5 and bold.has_won(1) and not ProgressState.new().has_won(0))


## Whoever bought steps when they were cheap keeps them, and gets back what they cost then.
func _test_old_save() -> void:
	var path := "user://test_progress_old.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "scrap", 70)
	cfg.set_value("upgrades", "hull", 5)
	cfg.set_value("upgrades", "reserve", 2)
	cfg.set_value("training", "suit", 1)
	cfg.save(path)
	var p := ProgressState.new()
	p.load_from(path)
	assert(p.level("hull") == 5 and p.step_limit("hull") == 5 and p.step_limit("damage") == 3)
	assert(p.level("reserve") == 2 and p.gate_of("reserve") == 2)
	assert(p.reset_upgrades() == 20 + 35 + 50 + 65 + 80 and p.scrap == 320)
	p.save(path)
	p = ProgressState.new()
	p.load_from(path)
	assert(p.level("hull") == 0 and p.step_limit("hull") == 5 and p.reset_upgrades() == 0)
	assert(p.reset_training() == 15 and p.reset_upgrades(ProgressState.LAB_IDS) == 90 + 180)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func run_tests() -> void:
	var p := ProgressState.new()
	assert(p.scrap == 0)
	assert(is_equal_approx(p.max_hp_bonus(), 0.0))
	assert(is_equal_approx(p.damage_multiplier(), 1.0))
	assert(is_equal_approx(p.speed_multiplier(), 1.0))
	assert(is_equal_approx(p.scrap_multiplier(), 1.0))
	assert(is_equal_approx(p.magnet_bonus(), 0.0))

	# Buying, max level, and 100% refund reset
	p.add_run_scrap(200)
	assert(p.scrap == 200)
	assert(p.can_buy("hull"))
	assert(p.buy("hull"))
	assert(p.level("hull") == 1 and p.scrap == 140)
	assert(is_equal_approx(p.max_hp_bonus(), 15.0))
	assert(p.buy("damage"))
	assert(p.level("damage") == 1 and p.scrap == 80)
	assert(is_equal_approx(p.damage_multiplier(), 1.08))
	var refunded := p.reset_upgrades()
	assert(refunded == 120 and p.scrap == 200)
	assert(p.level("hull") == 0 and p.level("damage") == 0)
	_test_gates()
	_test_old_save()

	# Persistence save/load
	var test_path := "user://test_progress_phase9b.cfg"
	p.buy("scrap")
	p.stats.enemy_7 = 3
	p.save(test_path)
	var loaded := ProgressState.new()
	loaded.load_from(test_path)
	assert(loaded.scrap == p.scrap and loaded.level("scrap") == 1)
	assert(is_equal_approx(loaded.scrap_multiplier(), 1.20))
	assert(loaded.stats.enemy_7 == 3 and loaded.stats.enemy_8 == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	# Integration with main scene: scrap banking on run end, max_hp on start, hangar UI
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.progress = ProgressState.new()
	scene.progress.scrap = 100
	scene.progress.buy("hull")
	scene.start_game()
	assert(is_equal_approx(scene.hp, 115.0))
	assert(is_equal_approx(scene.max_hp(), 115.0))
	scene.total_scrap = 30
	var before_scrap: int = scene.progress.scrap
	# Prevent test from overwriting user://progress.cfg by checking banked amount and restoring
	var orig_path := ProjectSettings.globalize_path(ProgressState.PROGRESS_PATH)
	var had_orig := FileAccess.file_exists(ProgressState.PROGRESS_PATH)
	var orig_bytes := FileAccess.get_file_as_bytes(ProgressState.PROGRESS_PATH) if had_orig else PackedByteArray()
	scene.show_end(false)
	assert(scene.progress.scrap == before_scrap + 30)
	scene.show_hangar()
	var buy_btns: Array = scene.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("progress_buy_id"))
	assert(buy_btns.size() == ProgressState.UPGRADE_IDS.size())
	var reset_btns: Array = scene.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("progress_reset"))
	assert(reset_btns.size() == 1 and not reset_btns[0].disabled)
	if had_orig:
		var f := FileAccess.open(ProgressState.PROGRESS_PATH, FileAccess.WRITE)
		f.store_buffer(orig_bytes)
	else:
		DirAccess.remove_absolute(orig_path)

	# Hidden chassis/arena saved in config must fall back to visible default
	var fb_path := "user://test_progress_fallback.cfg"
	var fb := ProgressState.new()
	fb.selected_chassis = "unknown_chassis"
	fb.selected_arena = "rainyard"
	fb.save(fb_path)
	var fb_loaded := ProgressState.new()
	fb_loaded.load_from(fb_path)
	assert(fb_loaded.selected_chassis == "colossus")
	assert(fb_loaded.selected_arena == "rainyard")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fb_path))

	# A save from before the ruined city opens there once.
	var old := ConfigFile.new()
	old.set_value("progress", "arena", "foundry")
	old.save(fb_path)
	var migrated := ProgressState.new()
	migrated.load_from(fb_path)
	assert(migrated.selected_arena == "ruins")
	migrated.selected_arena = "foundry"
	migrated.save(fb_path)
	migrated = ProgressState.new()
	migrated.load_from(fb_path)
	assert(migrated.selected_arena == "foundry")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fb_path))

	print("Fortschritts- und Hangar-Upgrade-Tests bestanden")
	quit()
