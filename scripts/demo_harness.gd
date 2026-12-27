class_name DemoHarness
extends RefCounted
## Autoplay benchmark, FPS report, and automated screenshot sequences used for visual verification.


static func save_image(game, path: String) -> void:
	await RenderingServer.frame_post_draw
	var before := Time.get_ticks_usec()
	var image: Image = game.get_viewport().get_texture().get_image()
	if game.shot_frame.x > 0 and game.shot_frame.y > 0:
		# Viewport readback excludes the keep-aspect letterbox. Reconstruct it
		# at the requested window dimensions, preserving the rendered aspect.
		var source_size := image.get_size()
		var factor := minf(float(game.shot_frame.x) / source_size.x, float(game.shot_frame.y) / source_size.y)
		var content_size := Vector2i(roundi(source_size.x * factor), roundi(source_size.y * factor))
		image.resize(content_size.x, content_size.y, Image.INTERPOLATE_LANCZOS)
		var framed := Image.create(game.shot_frame.x, game.shot_frame.y, false, Image.FORMAT_RGBA8)
		framed.fill(Color.BLACK)
		if image.get_format() != Image.FORMAT_RGBA8:
			image.convert(Image.FORMAT_RGBA8)
		framed.blit_rect(image, Rect2i(Vector2i.ZERO, content_size), (game.shot_frame - content_size) / 2)
		print("Screenshot viewport ", source_size, " framed to ", game.shot_frame)
		image = framed
	var readback := Time.get_ticks_usec()
	game.previous_frame_usec = readback
	game.screenshot_stats.append("%s at %.3fs: main-thread readback %.1fms; PNG encoded asynchronously" % [path.get_file(), game.demo_time, (readback - before) / 1000.0])
	var task := WorkerThreadPool.add_task(func():
		var result := image.save_png(path)
		print("Screenshot: ", path, " (", result, ")")
	)
	game.screenshot_tasks.append(task)


static func capture_demo(game, name: String) -> void:
	if not game.shot_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(game.shot_dir)
		save_image(game, game.shot_dir.path_join(name + game.shot_suffix + ".png"))


static func write_fps_report(game) -> void:
	if game.fps_samples == 0 or game.shot_dir.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(game.shot_dir)
	var file := FileAccess.open(game.shot_dir.path_join("fps.txt"), FileAccess.WRITE)
	if file:
		var result := "FPS min %.1f average %.1f samples %d peak_enemies %d (only frames with >=150 enemies)" % [game.fps_min, game.fps_samples / game.fps_seconds, game.fps_samples, game.fps_peak_enemies]
		file.store_line(result)
		file.store_line("worst_frame_at %.3fs" % game.fps_worst_at)
		# The single worst frame is a hitch metric; the 1 % low shows sustained smoothness.
		var sorted_frames: Array[Vector2] = game.fps_frames.duplicate()
		sorted_frames.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y)
		var low_count := maxi(1, sorted_frames.size() / 100)
		var low_seconds := 0.0
		for i in range(low_count):
			low_seconds += sorted_frames[i].y
		file.store_line("FPS 1%% low %.1f (slowest %d frames averaged)" % [low_count / low_seconds, low_count])
		var worst: PackedStringArray = []
		for i in range(mini(8, sorted_frames.size())):
			worst.append("%.1fms@%.2fs" % [sorted_frames[i].y * 1000.0, sorted_frames[i].x])
		file.store_line("worst_frames " + ", ".join(worst))
		for stat: String in game.screenshot_stats:
			file.store_line(stat)
		print(result)


static func step_autoplay(game, delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if game.previous_frame_usec > 0 and game.mode == "playing" and game.enemies.size() >= 150:
		var frame_time := float(now - game.previous_frame_usec) / 1000000.0
		if frame_time > 0:
			game.fps_samples += 1
			game.fps_seconds += frame_time
			game.fps_frames.append(Vector2(game.demo_time, frame_time))
			if 1.0 / frame_time < game.fps_min:
				game.fps_min = 1.0 / frame_time
				game.fps_worst_at = game.demo_time
			game.fps_peak_enemies = maxi(game.fps_peak_enemies, game.enemies.size())
	game.previous_frame_usec = now
	game.demo_time += delta
	if game.demo_stage == 0 and game.demo_time >= 2:
		capture_demo(game, "spiel-start")
		game.demo_stage = 1
	elif game.demo_stage == 1 and game.demo_time >= 5.5 and game.level == 1:
		for id in ["minigun", "rocket", "turret", "shield", "saw", "thruster", "radar", "armor"]:
			for n in range(3):
				game.state.upgrade(id)
		game.level = 9
		game.update_hud()
	elif game.demo_stage == 1 and game.demo_time >= 6:
		for i in range(175):
			var angle := PI * 0.32 + TAU * 0.78 * (float(i) / 175.0) + float(i % 5) * 0.03
			var ring := i % 12
			var distance := 230.0 + ring * 32.0
			var kind := 2 if i % 14 == 0 else (1 if i % 5 == 0 else (6 + (i / 9) % 3 if i % 9 == 0 else 0))
			var e: Dictionary = game.make_enemy(kind, game.player + Vector2.from_angle(angle) * distance)
			if kind != 2:
				var hold_r := 65.0 + float(ring) * 24.0 + float(i % 4) * 8.0
				e["slot"] = Vector2.from_angle(angle) * hold_r
			game.enemies.append(e)
		game.world_3d.swarm.update_swarm(game.enemies, game.player, 0.0)
		game.previous_frame_usec = Time.get_ticks_usec()
		game.demo_stage = 2
	elif game.demo_stage == 2 and game.demo_time >= 8:
		var has_explosion: bool = game.world_3d.effects_3d.effects.any(func(e): return e.get("kind", "") == "explosion") or game.world_3d.effects_3d.active_blasts() > 0
		var has_damage: bool = game.world_3d.effects_3d.effects.any(func(e): return e.get("label", false))
		if (has_explosion and has_damage) or game.demo_time >= 11:
			capture_demo(game, "spiel-spaet")
			capture_demo(game, "spiel-hud")
			game.demo_stage = 3
	elif game.demo_stage == 3 and game.demo_time >= 18:
		game.spawn_boss()
		game.demo_stage = 4
	elif game.demo_stage == 4 and game.demo_time >= 19.4:
		capture_demo(game, "boss")
		game.demo_stage = 5
	elif game.demo_stage == 5 and game.demo_time >= 57:
		game.show_end(false)
		game.demo_stage = 6
	elif game.demo_stage == 6 and game.demo_time >= 58:
		capture_demo(game, "ende")
		game.demo_stage = 7
	elif game.demo_stage == 7 and game.demo_time >= 60:
		for task in game.screenshot_tasks:
			WorkerThreadPool.wait_for_task_completion(task)
		write_fps_report(game)
		game.get_tree().quit()
		return true
	return false


static func run_edge_shot(game) -> void:
	game.start_game()
	game.player = Vector2(-750, -1000)
	game.world_3d.update_view()
	await game.get_tree().create_timer(2.0).timeout
	capture_demo(game, "rand-spielkamera")
	await game.get_tree().create_timer(0.5).timeout
	for task in game.screenshot_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	game.get_tree().quit()


static func run_arena_overview_shots(game) -> void:
	game.start_game()
	game.clear_ui()
	game.camera_shot_mode = "overview"
	game.world_3d.update_view()
	await game.get_tree().create_timer(0.6).timeout
	capture_demo(game, "arena-uebersicht")
	await game.get_tree().create_timer(0.4).timeout
	game.camera_shot_mode = "boundary_north"
	game.world_3d.update_view()
	await game.get_tree().create_timer(0.4).timeout
	capture_demo(game, "rand-nord")
	await game.get_tree().create_timer(0.4).timeout
	game.camera_shot_mode = "boundary_south"
	game.world_3d.update_view()
	await game.get_tree().create_timer(0.4).timeout
	capture_demo(game, "rand-sued")
	await game.get_tree().create_timer(0.4).timeout
	for task in game.screenshot_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	game.get_tree().quit()


static func run_menu_shots(game) -> void:
	var original_skin: String = game.selected_skin
	game.show_menu()
	await game.get_tree().create_timer(1.2).timeout
	capture_demo(game, "menue")
	await game.get_tree().create_timer(0.4).timeout

	game.show_hangar()
	game.select_skin("red")
	game.show_hangar()
	await game.get_tree().create_timer(0.8).timeout
	capture_demo(game, "hangar")
	await game.get_tree().create_timer(0.4).timeout
	var saved_levels: Dictionary = game.world_3d.menu_state.levels.duplicate()
	for id in ["minigun", "laser", "rocket", "turret", "drone", "shield", "saw", "thruster", "armor", "magnet", "cooldown", "radar", "sensor"]:
		game.world_3d.menu_state.levels[id] = 5
	game.world_3d.hangar_robot.refresh()
	await game.get_tree().create_timer(0.8).timeout
	capture_demo(game, "hangar-max")
	await game.get_tree().create_timer(0.4).timeout
	game.world_3d.menu_state.levels = saved_levels
	game.world_3d.hangar_robot.refresh()
	game.select_skin(original_skin)

	game.show_settings()
	await game.get_tree().create_timer(0.6).timeout
	capture_demo(game, "einstellungen")
	await game.get_tree().create_timer(0.4).timeout

	game.start_game()
	for id in ["minigun", "rocket", "turret", "shield", "saw", "thruster"]:
		for n in range(2):
			game.state.upgrade(id)
	game.level = 6
	game.xp = 18
	game.total_scrap = 42
	game.kills = 38
	game.elapsed = 74.0
	for i in range(28):
		var a := TAU * float(i) / 28.0
		game.enemies.append(game.make_enemy(i % 3, game.player + Vector2.from_angle(a) * (150.0 + (i % 4) * 45.0)))
	game.update_hud()
	game.world_3d.update_view()
	await game.get_tree().create_timer(0.6).timeout
	capture_demo(game, "spiel-hud")
	await game.get_tree().create_timer(0.4).timeout

	game.choose_upgrade(true)
	await game.get_tree().create_timer(0.6).timeout
	capture_demo(game, "level-up")
	await game.get_tree().create_timer(0.4).timeout

	game.show_pause()
	await game.get_tree().create_timer(0.6).timeout
	capture_demo(game, "pause")
	await game.get_tree().create_timer(0.4).timeout

	game.show_end(true)
	await game.get_tree().create_timer(0.8).timeout
	capture_demo(game, "ende")
	await game.get_tree().create_timer(0.6).timeout

	for task in game.screenshot_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	game.get_tree().quit()
