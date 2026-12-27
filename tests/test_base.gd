extends SceneTree
## The base in three stages, the mechs that come with it, and the stations of the upgrades.

var failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FEHLER: ", what)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var progress := ProgressState.new()
	game.progress = progress
	_stages(progress)
	_strengths(progress)
	_saving(progress)
	await _pictures(game)
	await _selection(game)
	print("test_base: ", "OK" if failed == 0 else "%d FEHLER" % failed)
	quit(1 if failed > 0 else 0)


func _stages(progress: ProgressState) -> void:
	check(progress.base_stage == 1, "Die Basis beginnt als Feldstützpunkt")
	for id: String in ["vanguard", "assault", "bastion_mech", "artillery"]:
		check(not progress.is_chassis_unlocked(id) and ProgressState.unlock_hint(id) != "", "%s ist am Anfang gesperrt und sagt, wie man ihn bekommt" % id)
	progress.scrap = 1199
	check(not progress.extend_base() and progress.scrap == 1199, "Ohne genug Schrott wächst nichts")
	progress.scrap = 7000
	var hull := progress.max_hp_bonus()
	check(progress.extend_base() and progress.scrap == 5800, "Stufe 2 kostet 1200")
	check(progress.is_chassis_unlocked("assault") and not progress.is_chassis_unlocked("artillery"), "Stufe 2 bringt den Assault")
	check(is_equal_approx(progress.max_hp_bonus(), hull + 15.0), "Stufe 2 bringt Hülle")
	check(not progress.extend_base(), "Stufe 3 braucht einen besiegten Boss")
	progress.stats["bosses_defeated"] = 1
	var power := progress.damage_multiplier()
	check(progress.extend_base() and progress.scrap == 800, "Stufe 3 kostet 5000")
	check(progress.is_chassis_unlocked("artillery") and progress.damage_multiplier() > power, "Stufe 3 bringt Artillery und Schaden")
	progress.scrap = 99999
	check(not progress.extend_base(), "Nach Stufe 3 ist Schluss")


func _strengths(progress: ProgressState) -> void:
	var plain := progress.damage_multiplier()
	progress.selected_chassis = "artillery"
	check(progress.damage_multiplier() > plain, "Artillery trifft härter")
	progress.selected_chassis = "colossus"
	check(ChassisCatalog.factor("vanguard", "dash") > 1.0 and ChassisCatalog.factor("assault", "fire") > 1.0, "Scout und Assault haben eigene Stärken")


func _saving(progress: ProgressState) -> void:
	progress.save("user://test_base.cfg")
	var loaded := ProgressState.new()
	loaded.load_from("user://test_base.cfg")
	check(loaded.base_stage == 3, "Die Ausbaustufe bleibt gespeichert")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_base.cfg"))


## Buying rebuilds the hangar. The selection has to stay where it was.
func _selection(game: Node) -> void:
	var fresh := ProgressState.new()
	fresh.scrap = 999999
	game.progress = fresh
	game.show_menu()
	for tab: Array in [["mech", "progress_buy_id", ProgressState.UPGRADE_IDS], ["lab", "progress_buy_id", ProgressState.LAB_IDS], ["pilot", "pilot_buy_id", ProgressState.PILOT_UPGRADE_IDS]]:
		game.hangar_tab = tab[0]
		game.show_hangar()
		await process_frame
		for id: String in tab[2]:
			_button(game, tab[1], id).grab_focus()
			# Up to the last level that can be bought, where the button turns grey.
			for i in 12:
				var buy := root.gui_get_focus_owner() as Button
				if buy == null or buy.disabled:
					break
				await _press()
				check(_selected(tab[1], id), "%s: nach Kauf %d bleibt %s ausgewählt" % [tab[0], i + 1, id])
			check((fresh.pilot_level(id) if tab[0] == "pilot" else fresh.level(id)) == fresh.step_limit(id), "%s lässt sich hintereinander bis zur Grenze kaufen" % id)
	var other := _button(game, "pilot_id", "nova")
	other.grab_focus()
	await _press()
	check(fresh.selected_pilot == "nova" and _selected("pilot_id", "nova"), "Der gewählte Pilot bleibt ausgewählt")
	var lab := _button(game, "hangar_tab", "lab")
	lab.grab_focus()
	await _press()
	check(game.hangar_tab == "lab" and _selected("hangar_tab", "lab"), "Der Reiter bleibt ausgewählt")
	game.show_menu()
	game.show_hangar()
	await process_frame
	check(_selected("skin_id", game.selected_skin), "Frisch geöffnet beginnt der Hangar bei der Lackierung")


func _press() -> void:
	for down in [true, false]:
		var key := InputEventAction.new()
		key.action = &"ui_accept"
		key.pressed = down
		root.push_input(key)
	await process_frame


func _button(game: Node, key: String, id: String) -> Button:
	return game.panel.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta(key) and b.get_meta(key) == id)[0]


func _selected(key: String, id: String) -> bool:
	var owner := root.gui_get_focus_owner()
	return owner != null and owner.has_meta(key) and owner.get_meta(key) == id


func _pictures(game: Node) -> void:
	var progress: ProgressState = game.progress
	progress.unlocked_goals.assign(UnlockCatalog.GOAL_IDS)
	for stage in [1, 2, 3]:
		progress.base_stage = stage
		for id: String in ProgressState.UPGRADE_IDS:
			progress.levels[id] = stage * 2 - 1
		game.show_hangar()
		await process_frame
		var base: Node3D = game.world_3d.base_set
		var units := base.find_child("StHullUnit", true, false) as MultiMeshInstance3D
		check(units != null and units.multimesh.instance_count == stage * 2 - 1, "Stufe %d: für jede Panzerungsstufe steht eine Platte da" % stage)
		var parked := base.get_children().filter(func(n: Node) -> bool: return n is Robot3D).size()
		check(parked == stage + 1, "Stufe %d: die anderen Mechs stehen in der Basis" % stage)
	for id: String in ChassisCatalog.CHASSIS_IDS:
		progress.selected_chassis = id
		game.show_hangar()
		await process_frame
		var robot: Robot3D = game.world_3d.hangar_robot
		check(robot.chassis_id == id and robot.chassis.size() == Robot3D.PARTS.size(), "%s hat alle beweglichen Teile" % id)
		game.start_game()
		check(game.state.level(ChassisCatalog.start_weapon(id)) == 1, "%s startet mit seiner Waffe" % id)
