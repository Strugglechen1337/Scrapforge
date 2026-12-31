extends Node2D

signal ui_focus_changed(control: Control)
signal ui_confirmed(control: Control)

const IDS = ["minigun", "laser", "rocket", "shield", "saw", "thruster", "armor", "magnet", "cooldown", "radar", "flamethrower", "plasma", "turret", "sensor", "drone", "autocannon", "railgun", "mortar", "tesla", "cryo", "mines", "disc", "battery", "repair", "breaker", "spikes"]
const EVO_IDS = ["swarm", "vulcan", "prism_laser", "inferno", "singularity", "bastion", "hive_drone", "shredder", "titan_cannon", "gauss", "barrage", "storm", "blizzard", "minefield", "buzzstorm"]
const SKIN_IDS = ["standard", "red", "green", "yellow", "blue", "desert", "hazard", "arctic", "blackops"]
const SETTINGS_PATH = "user://settings.cfg"
const BG = Color("080f1c")
const CYAN = Color("33f5ff")
const ORANGE = Color("ff7a1a")
const PINK = Color("ff568d")

## How fast the mech reaches its speed, stops, and how a stolen machine does (per second).
const GRIP := 13.0
const BRAKE := 16.0
const RIDE_GRIP := 5.0
const RECOIL_PUSH := 120.0
## Share of its speed that a mech close to the end loses.
const LIMP_SLOWS := 0.10
const RECOIL_VIEW := 330.0

var weapons = preload("res://scripts/weapons_3d.gd").new()
var state = UpgradeState.new()
var progress := ProgressState.new()
var run_scrap_banked := false
var last_banked_scrap := 0
## Everything collected is kept, however the run ends. A victory puts this share on top.
const VICTORY_BONUS := 0.5
var victory_bonus := 0
var definitions: Dictionary = {}
var skins: Dictionary = {}
var selected_skin := "standard"
var language := "de"
var fullscreen_enabled := false
var graphics_quality := "hoch"

var player := Vector2.ZERO
var enemies: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var enemy_shots: Array[Dictionary] = []
## Burning floor and enemies that join after the current frame, both from bosses.
var fires: Array[Dictionary] = []
var reinforcements: Array[Dictionary] = []
## Which boss comes next; -1 draws one of the arena.
var next_boss := -1
## Until this moment (milliseconds) a screen that opened in the middle of the fight takes no input.
var hands_off := 0
const SECURE_EVERY := 60.0
var secured_at := 0.0
var crystals: Array[Vector2] = []
var crates: Array[Vector2] = []
## Repair kits on the floor.
var kits: Array[Vector2] = []
var motes := XpMotes.new()
var nuke := Nuke.new()
## Which weapon did how much damage in this run.
var report := DamageReport.new()
## Magnets on the floor: they call in everything that lies around.
var magnets: Array[Vector2] = []
## What the words across the screen say, see run_banner.gd.
var banner := {}
## The push of the swarm that runs or ran last: its number and where it comes from.
var surge := -1
var surge_side := 0.0
var next_magnet := WeaponLogic.MAGNET_FIRST
## Fades from 1 after a nuclear strike.
var white_flash := 0.0
var next_elite_at := 28.0
var events := RunEvents.new()
var allies := RunAllies.new()
var combo := ComboMeter.new()
var ride := WreckRide.new()
## What weapons do together, what the arena throws at everyone, what newcomers are told.
var combos := WeaponCombos.new()
var hazards := ArenaHazards.new()
## What this run is about, see RunMode.
var mission := RunMode.new()
var ability := RunAbility.new()
var field := FieldWork.new()
var works := PartWorks.new()
## Rule-changing finds of this run, and the leaders that carry them.
var finds := Prototypes.new()
var champions := Champions.new()
## Golden crates on the floor. Each offers one find out of three.
var golden: Array[Vector2] = []
## Parts this run brought home.
var new_parts: Array[String] = []
var parts_slot := "legs"
var tips := Tips.new()
## Decides about cards, waves and the boss. In the daily mission it rolls the same for everybody.
var dice := RandomNumberGenerator.new()
## The daily mission that runs right now, see DailyRun. Empty in ordinary runs.
var daily := {}
var daily_result := {}
## Who sits in what: the way out of a burning mech, life on foot, tanks and found mechs.
var pilot := PilotRun.new()
## Which side of the hangar is open: "mech" or "pilot".
var hangar_tab := "mech"
## When the next boss arrives.
var boss_at := RunSimulation.BOSS_AT
var bosses_down := 0
var boss_rush := false
## Order of the bosses in a rush. Empty: all of them.
var boss_order: Array = []
## Mission of the campaign that is being played, "" if none, see Campaign.
var campaign := ""
var campaign_pick := ""
var campaign_result := {}
## Ranks of weapons reached in this run, as [weapon, rank].
var new_mastery: Array = []
var radio := Campaign.Radio.new()
var foot_start := false
## Set when the player fights on after the victory.
var endless := false
var endless_from := 0.0
## What of this run already went into the saved progress.
var booked := {}
## Goals and ranks this run brought, for the end screen.
var new_goals: Array[String] = []
## Step of the hangar upgrades that this victory put on sale, 0 if none.
var opened_step := 0
var new_ranks := 0
var elapsed := 0.0
var spawn_clock := 0.0
var fire_clock := 0.0
var shot_index := 0
var hp := 100.0
var xp := 0
var total_scrap := 0
var level := 1
var kills := 0
var mode := "menu"
var panel: Control
## The gauges of the running fight. They wait behind cards and pause: building them anew would hang the picture.
var hud_panel: Control
var faded_mode := ""
var status: Label
var hp_bar: ForgeBar
var hp_value_label: Label
var xp_bar: ForgeBar
var xp_value_label: Label
var level_badge_label: Label
var time_label: Label
var scrap_label: Label
var kills_label: Label
var boss_panel: Control
var boss_bar: ForgeBar
var boss_label: Label
var combo_panel: HudParts.ComboGauge
var endless_label: Label
var event_panel: Control
var event_title: Label
var event_hint: Label
var event_bar: ForgeBar
var module_bar: HBoxContainer
var find_bar: Control
var dash_bar: Range
var shield_bar: ForgeBar
var shield_label: Label
var hud_module_sig := ""

var updater: ReleaseUpdater
var touch_controls: TouchControls
var autoplay := false
var shot_menu := false
var camera_shot_mode := ""
var demo_time := 0.0
var demo_stage := 0
var robot: RobotVisual
var world_3d: ScrapWorld3D
var boss_spawned := false
var won := false
var shake_enabled := true
var numbers_enabled := true
## The player points the weapons with the right stick, see Aiming.
var manual_aim := false
## Phones with fast screens: even sixty pictures look calmer than a rate that jumps around below 120.
var full_rate := false
var shake := 0.0
var shake_offset := Vector2.ZERO
var camera_feedback := CameraFeedback.new()
var hitstop_until_msec := 0
var hit_flash := 0.0
var _flash_drawn := false
var move_dir := Vector2.ZERO
## Speed of the mech in units per second. It takes a moment to get going and to stop.
var move_vel := Vector2.ZERO
## The enemy that the weapons aim at.
var focus := {}
## The view is thrown back by heavy shots, in units.
var kick := Vector2.ZERO
var kick_vel := Vector2.ZERO
var aim_dir := Vector2.DOWN
var rumble_until := 0
var rumble_strength := 0.0
var facing := Vector2.DOWN
var dash := PlayerDash.new()
var swarm_physics := SwarmPhysics.new()
var city := CityBlocks.new()
var pickup_combo := 0
var pickup_combo_until := 0.0
var shot_dir := ""
var shot_suffix := ""
var shot_frame := Vector2i.ZERO
var resume_mode := "menu"
var fps_samples := 0
var fps_seconds := 0.0
var fps_min := INF
var fps_peak_enemies := 0
var previous_frame_usec := 0
var fps_worst_at := 0.0
## Per-frame samples (demo time, frame seconds) for the 1 % low and the list of worst frames.
var fps_frames: Array[Vector2] = []
var screenshot_stats: Array[String] = []
var screenshot_tasks: Array[int] = []
var menu_buttons: Array[Button] = []
var unlocks_back := "hangar"
var mutation_buttons: Array[Button] = []
var difficulty_buttons: Array[Button] = []
var upgrade_cards: Array[Button] = []
var rerolls := UpgradeScreen.REROLLS
var banishes := UpgradeScreen.BANISHES
var banishing := false
var special := SpecialWeapons.new()
var xp_rest := 0.0
var hangar_buttons: Array[Button] = []


func _ready() -> void:
	if not UpdateInstall.target().is_empty():
		_apply_update()
		return
	randomize()
	for id in IDS:
		definitions[id] = load("res://data/" + id + ".tres")
	for evo_id in EVO_IDS:
		definitions[evo_id] = load("res://data/" + evo_id + ".tres")
	for gear_id in PilotCatalog.GEAR:
		definitions[gear_id] = load("res://data/" + gear_id + ".tres")
	for skin_id in SKIN_IDS:
		skins[skin_id] = load("res://data/skins/" + skin_id + ".tres")
	load_settings()
	English.install()
	TranslationServer.set_locale(language)
	apply_frame_rate()
	if DisplayServer.get_name() != "headless":
		progress.load_from()
		if not progress.is_livery_unlocked(selected_skin):
			selected_skin = "standard"
	if fullscreen_enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if "--showcase" in OS.get_cmdline_user_args():
		mode = "showcase"
		var showcase = load("res://scripts/showcase.gd").new()
		add_child(showcase)
		set_process(false)
		return
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)
	ui_focus_changed.connect(func(_control): AudioManager.play(&"menu_focus"))
	ui_confirmed.connect(func(_control): AudioManager.play(&"menu_confirm"))
	updater = ReleaseUpdater.new()
	touch_controls = TouchControls.new()
	touch_controls.game = self
	add_child(touch_controls)
	robot = RobotVisual.new()
	robot.visible = false
	add_child(robot)
	world_3d = ScrapWorld3D.new()
	world_3d.game = self
	add_child(world_3d)
	ModuleRender.warm_up(self, definitions)
	if world_3d.boot_until > 0:
		_boot_cover()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quality=") and not OS.has_feature("mobile"):
			var quality := arg.trim_prefix("--quality=")
			if quality in ["hoch", "mittel", "niedrig"]:
				graphics_quality = quality
				world_3d.apply_quality(quality)
		if arg.begins_with("--arena="):
			var arena_arg := arg.trim_prefix("--arena=")
			if arena_arg in ArenaCatalog.ARENA_IDS:
				progress.selected_arena = arena_arg
		if arg.begins_with("--shot-dir="):
			shot_dir = arg.trim_prefix("--shot-dir=")
		elif arg.begins_with("--shot-suffix="):
			shot_suffix = arg.trim_prefix("--shot-suffix=")
		elif arg.begins_with("--shot-frame="):
			var dimensions := arg.trim_prefix("--shot-frame=").split("x")
			if dimensions.size() == 2:
				shot_frame = Vector2i(int(dimensions[0]), int(dimensions[1]))
	for binding in [["ui_left", KEY_A], ["ui_right", KEY_D], ["ui_up", KEY_W], ["ui_down", KEY_S]]:
		var key := InputEventKey.new()
		key.physical_keycode = binding[1]
		InputMap.action_add_event(binding[0], key)
	for joy_bind in [
		["ui_left", JOY_BUTTON_DPAD_LEFT],
		["ui_right", JOY_BUTTON_DPAD_RIGHT],
		["ui_up", JOY_BUTTON_DPAD_UP],
		["ui_down", JOY_BUTTON_DPAD_DOWN],
		["ui_accept", JOY_BUTTON_A],
		["ui_cancel", JOY_BUTTON_B],
	]:
		var jb := InputEventJoypadButton.new()
		jb.button_index = joy_bind[1]
		InputMap.action_add_event(joy_bind[0], jb)
	setup_dash_action()
	setup_eject_action()
	setup_ability_action()
	autoplay = "--autoplay" in OS.get_cmdline_user_args()
	shot_menu = "--shot-menu" in OS.get_cmdline_user_args()
	if "--arena-overview" in OS.get_cmdline_user_args():
		call_deferred("run_arena_overview_shots")
	elif "--edge-shot" in OS.get_cmdline_user_args():
		call_deferred("run_edge_shot")
	elif "--vfx-demo" in OS.get_cmdline_user_args():
		start_game()
		var demo = preload("res://scripts/vfx_demo.gd").new()
		demo.game = self
		add_child(demo)
		set_process(false)
	elif autoplay:
		start_game()
	else:
		show_menu()
	add_child(updater)
	if shot_menu:
		call_deferred("run_menu_shots")
	get_viewport().size_changed.connect(_update_safe_layout)


func setup_eject_action() -> void:
	if InputMap.has_action("eject"):
		return
	InputMap.add_action("eject")
	for code in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_SHIFT]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		InputMap.action_add_event("eject", key)
	for joy_button in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]:
		var jb := InputEventJoypadButton.new()
		jb.button_index = joy_button
		InputMap.action_add_event("eject", jb)


func setup_ability_action() -> void:
	if InputMap.has_action("ability"):
		return
	InputMap.add_action("ability")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	InputMap.action_add_event("ability", key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	InputMap.action_add_event("ability", pad)


## Out of the burning mech. Returns whether there was anything to get out of.
func try_eject() -> bool:
	return mode == "playing" and pilot.eject(self)


func setup_dash_action() -> void:
	if InputMap.has_action("dash"):
		return
	InputMap.add_action("dash")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SHIFT
	InputMap.action_add_event("dash", key)
	for joy_button in [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER]:
		var jb := InputEventJoypadButton.new()
		jb.button_index = joy_button
		InputMap.action_add_event("dash", jb)


## Dashes in the movement direction, or straight ahead when the mech stands still.
func try_dash() -> bool:
	if mode != "playing" or pilot.falling() or pilot.leap > 0.0:
		return false
	var way := move_dir if move_dir.length_squared() > 0.01 else facing
	if pilot.driving() and not ride.riding() and not ChassisCatalog.get_def(progress.body()).get("hover", false):
		# Tracks only roll along the hull.
		way = pilot.drive.heading * (-1.0 if pilot.drive.heading.dot(way) < -0.3 else 1.0)
	if not dash.try_start(way):
		return false
	play_sfx(&"dash", player)
	world_3d.effects_3d.dash(player, dash.direction)
	finds.dashed(self)
	return true


func _on_gui_focus_changed(control: Control) -> void:
	if is_instance_valid(control):
		ui_focus_changed.emit(control)


func save_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("player", "skin", selected_skin)
	cfg.set_value("display", "shake_enabled", shake_enabled)
	cfg.set_value("display", "numbers", numbers_enabled)
	cfg.set_value("controls", "manual_aim", manual_aim)
	cfg.set_value("display", "full_rate", full_rate)
	cfg.set_value("display", "language", language)
	cfg.set_value("display", "fullscreen", fullscreen_enabled)
	cfg.set_value("display", "graphics_quality", graphics_quality)
	cfg.save(path)


func load_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		var loaded_skin := str(cfg.get_value("player", "skin", "standard"))
		if loaded_skin in SKIN_IDS:
			selected_skin = loaded_skin
		shake_enabled = bool(cfg.get_value("display", "shake_enabled", true))
		numbers_enabled = bool(cfg.get_value("display", "numbers", true))
		CombatEffects3D.numbers = numbers_enabled
		manual_aim = bool(cfg.get_value("controls", "manual_aim", false))
		full_rate = bool(cfg.get_value("display", "full_rate", false))
		language = str(cfg.get_value("display", "language", "de"))
		if language not in ["de", "en"]:
			language = "de"
		TranslationServer.set_locale(language)
		fullscreen_enabled = bool(cfg.get_value("display", "fullscreen", false))
		var quality := str(cfg.get_value("display", "graphics_quality", "hoch"))
		if quality in ["hoch", "mittel", "niedrig"]:
			graphics_quality = quality


## Only phones get a limit. On a PC the screen itself sets the pace.
func apply_frame_rate() -> void:
	Engine.max_fps = 60 if OS.has_feature("mobile") and not full_rate else 0


func select_skin(skin_id: String, path: String = SETTINGS_PATH) -> void:
	if skin_id not in SKIN_IDS or not progress.is_livery_unlocked(skin_id):
		return
	selected_skin = skin_id
	save_settings(path)
	if is_instance_valid(world_3d):
		world_3d.update_view()


func get_selected_skin_resource() -> Resource:
	return skins.get(selected_skin, skins.get("standard"))


# Black start cover while world_3d draws everything once, then a short fade.
func _boot_cover() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var cover := ColorRect.new()
	cover.color = Color(0.012, 0.016, 0.024)
	layer.add_child(cover)
	add_child(layer)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rehearsal := UpgradeScreen.rehearse(self)
	while is_instance_valid(world_3d) and Engine.get_frames_drawn() < world_3d.boot_until + 2:
		await get_tree().process_frame
	rehearsal.queue_free()
	var tween := cover.create_tween().set_ignore_time_scale(true)
	tween.tween_property(cover, "color:a", 0.0, 0.24)
	tween.tween_callback(layer.queue_free)


func clear_ui() -> void:
	if is_instance_valid(panel):
		if panel == hud_panel and mode in ["upgrade", "pause", "settings"]:
			panel.visible = false
			panel.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			panel.queue_free()
	if mode not in ["upgrade", "pause", "settings"] and is_instance_valid(hud_panel) and hud_panel != panel:
		hud_panel.queue_free()
	panel = Control.new()
	panel.theme = ScrapUI.get_theme()
	add_child(panel)
	_update_safe_layout()
	# New screens fade in; rebuilding the same screen (e.g. buying an upgrade) does not flicker.
	if mode != faded_mode and mode != "playing" and DisplayServer.get_name() != "headless":
		panel.modulate.a = 0.0
		panel.create_tween().set_ignore_time_scale(true).tween_property(panel, "modulate:a", 1.0, 0.18)
	faded_mode = mode


func _update_safe_layout() -> void:
	if is_instance_valid(panel):
		ScrapUI.apply_safe_layout(panel)


func button(text: String, action: Callable, accent: Color = ScrapUI.ORANGE, min_size := Vector2(380, 54)) -> Button:
	return GameMenus.button(self, text, action, accent, min_size)


func heading(text: String, size := 36, color: Color = ScrapUI.ORANGE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return GameMenus.heading(text, size, color, align)


func wire_vertical_focus(buttons: Array[Control]) -> void:
	GameMenus.wire_vertical_focus(buttons)


func wire_horizontal_focus(buttons: Array[Button]) -> void:
	GameMenus.wire_horizontal_focus(buttons)


func show_menu() -> void:
	if boss_rush:
		next_boss = -1
		boss_rush = false
	foot_start = false
	DailyRun.leave(self)
	GameMenus.show_menu(self)


func show_campaign() -> void:
	CampaignScreen.show(self)


func show_credits() -> void:
	GameMenus.show_credits(self)


func show_hangar() -> void:
	GameMenus.show_hangar(self)


func show_settings() -> void:
	GameMenus.show_settings(self)


func show_pause() -> void:
	secure_run()
	GameMenus.show_pause(self)


func max_hp() -> float:
	return (ChassisCatalog.base_hp(progress.body()) + progress.body_bonus() + ModuleStats.extra_hull(state)) * Mutations.factor(progress.mutations, "hull") * finds.hull()


func show_daily() -> void:
	DailyScreen.show(self)


func show_mutations() -> void:
	MutationScreen.show(self)


func has_any_evolution() -> bool:
	for evo_id: String in EVO_IDS:
		if pilot.mech_state(self).level(evo_id) > 0:
			return true
	return false


func show_unlocks() -> void:
	GameMenus.show_unlocks(self)


func leave_unlocks() -> void:
	if unlocks_back == "menu":
		show_menu()
	else:
		show_hangar()


func show_end(victory: bool) -> void:
	# Whoever fights on after the victory cannot lose it any more.
	victory = victory or endless
	if not run_scrap_banked and not autoplay:
		run_scrap_banked = true
		_bank_run(victory)
	# In the hangar the chosen mech counts again. The body of this run may still go on after a victory.
	if not progress.worn.is_empty():
		pilot.body = progress.worn
		progress.worn = ""
	GameMenus.show_end(self, victory)


## Saves scrap and records. After an endless run only what came on top of the victory.
func _bank_run(victory: bool) -> void:
	var evo_count := 0
	for evo_id: String in EVO_IDS:
		if pilot.mech_state(self).level(evo_id) > 0:
			evo_count += 1
	var gained := progress.add_run_scrap(total_scrap - int(booked.get("scrap", 0)))
	if victory and booked.is_empty():
		victory_bonus = roundi(gained * VICTORY_BONUS)
		progress.scrap += victory_bonus
	last_banked_scrap += gained + victory_bonus * int(booked.is_empty())
	progress.unfinished = 0
	if victory and booked.is_empty():
		progress.stats["mode_" + mission.id] += 1
		if daily.is_empty():
			new_parts = MechParts.reward(self)
		if not campaign.is_empty():
			campaign_result = Campaign.win(self)
	progress.record_best("best_combo", combo.best)
	if endless:
		progress.record_best("best_endless", int(elapsed - endless_from))
	elif victory and not progress.mutations.is_empty():
		progress.stats["mutation_wins"] += 1
	var ranks: int = bosses_down - int(booked.get("bosses", 0))
	if booked.is_empty():
		ranks += 1 if elapsed >= ProgressState.RANK_TIME else 0
		var open_before := progress.step_limit("hull")
		new_goals.append_array(progress.record_run(kills, victory, evo_count))
		opened_step = progress.step_limit("hull") if progress.step_limit("hull") > open_before else 0
	else:
		new_goals.append_array(progress.record_more(kills - booked.kills, bosses_down - booked.bosses, evo_count - booked.evos))
	new_ranks += progress.raise_rank(ranks)
	if not daily.is_empty() and daily_result.is_empty():
		DailyRun.finish(self, victory)
	new_mastery.append_array(WeaponMastery.earn(progress, report.dealt, booked.get("dealt", {})))
	booked = {"dealt": report.dealt.duplicate(), "scrap": total_scrap, "kills": kills, "bosses": bosses_down, "evos": evo_count}
	progress.save()


func in_run() -> bool:
	return mode in ["playing", "upgrade", "pause"] or (mode == "settings" and resume_mode == "pause")


## [SPIEL BEENDEN]: a run that is still going is settled first, exactly as if it had been given up.
func leave_game() -> void:
	settle_run()
	get_tree().quit()


func settle_run() -> void:
	if in_run() and not run_scrap_banked and not autoplay:
		run_scrap_banked = true
		_bank_run(endless)


## The app may be closed at any moment: writes down what this run is worth so far. If the run goes on and
## ends the usual way, _bank_run() takes the note back.
func secure_run() -> void:
	if autoplay or run_scrap_banked or not in_run():
		return
	progress.unfinished = progress.scrap_worth(total_scrap - int(booked.get("scrap", 0)))
	progress.save()


## Started by an older version to take its place, see update_install.gd. Nothing of the game is loaded.
func _apply_update() -> void:
	mode = "update"
	set_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	var install := UpdateInstall.new()
	add_child(install)
	install.apply(UpdateInstall.target())


func _notification(what: int) -> void:
	if mode == "update":
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			secure_run()
		NOTIFICATION_APPLICATION_PAUSED:
			secure_run()
			# Whoever comes back finds the pause menu, not a mech in the middle of a swarm.
			if mode == "playing" and not autoplay and not pilot.falling():
				show_pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()


## The back gesture of a phone does what [ESC] does and only leaves the game from the title picture.
func _go_back() -> void:
	if is_instance_valid(updater) and is_instance_valid(updater.overlay):
		updater.go_back()
		return
	if mode == "menu":
		leave_game()
		return
	var press := InputEventAction.new()
	press.action = "ui_cancel"
	press.pressed = true
	Input.parse_input_event(press)


## The victory is banked; the same run goes on until the mech falls.
func go_endless() -> void:
	if boss_rush:
		boss_rush = false
		next_boss = -1
	progress.worn = pilot.body
	won = false
	endless = true
	endless_from = elapsed
	boss_spawned = false
	boss_at = elapsed + RunSimulation.ENDLESS_GAP
	events.next_at = elapsed + 50.0
	next_elite_at = elapsed + 15.0
	run_scrap_banked = false
	hp = maxf(hp, max_hp() * 0.5)
	enemy_shots.clear()
	fires.clear()
	bullets = bullets.filter(func(b): return not b.get("hostile", false))
	play_music("combat")
	resume_game()


func build_hud() -> void:
	GameHUD.build(self)
	hud_panel = panel


## Brings the waiting gauges back. Returns false if there are none.
func _wake_hud() -> bool:
	if not is_instance_valid(hud_panel) or hud_panel.is_queued_for_deletion() or hud_panel == panel:
		return false
	if is_instance_valid(panel):
		panel.queue_free()
	panel = hud_panel
	panel.visible = true
	panel.process_mode = Node.PROCESS_MODE_INHERIT
	faded_mode = mode
	_update_safe_layout()
	update_hud()
	return true


func make_boss_bar() -> void:
	GameHUD.make_boss_bar(self)


func update_hud() -> void:
	GameHUD.update(self)


func choose_upgrade(force_show := false) -> void:
	UpgradeScreen.choose(self, force_show)


func open_crate() -> void:
	UpgradeScreen.open_crate(self)


func open_golden() -> void:
	PrototypeScreen.open(self)


func make_enemy(kind: int, position: Vector2, elite := false) -> Dictionary:
	return RunSimulation.make_enemy(kind, position, elite)


func spawn_boss() -> void:
	RunSimulation.spawn_boss(self)


func shoot_enemy(origin: Vector2, direction: Vector2, speed := 240.0) -> void:
	RunSimulation.shoot_enemy(self, origin, direction, speed)


func play_sfx(id: StringName, pos := Vector2.INF, pitch := 0.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play(id, pos, pitch)


## How hot the fight is, from 0 to 1: many enemies, an event running or little hull left.
func tension() -> float:
	var crowd := clampf((enemies.size() - 12) / 30.0, 0.0, 1.0)
	var danger := 1.0 if hp < max_hp() * 0.35 else 0.0
	return maxf(crowd, maxf(danger, 0.8 if events.type != "" else 0.0))


func play_music(which: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_music(which)


## Whoever still hammers on a button when the screen changes must not choose something unseen.
func wait_for_hands(seconds: float) -> void:
	hands_off = Time.get_ticks_msec() + int(seconds * 1000.0)


func _input(event: InputEvent) -> void:
	if Time.get_ticks_msec() >= hands_off or not mode in ["end", "upgrade"]:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag or event is InputEventJoypadMotion or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(updater) and is_instance_valid(updater.overlay):
		return
	if mode == "playing" and pilot.falling() and pilot.window < PilotRun.WINDOW - 0.25:
		if event.is_action_pressed("eject") or (event is InputEventMouseButton and event.pressed):
			try_eject()
			get_viewport().set_input_as_handled()
			return
	if mode == "playing" and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK:
		manual_aim = not manual_aim
		save_settings()
		play_sfx(&"menu_confirm")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ability") and mode == "playing":
		ability.try_use(self)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("dash") and mode == "playing":
		try_dash()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
		if mode == "playing":
			show_pause()
			get_viewport().set_input_as_handled()
		elif mode == "pause":
			resume_game()
			get_viewport().set_input_as_handled()
		elif mode == "settings":
			if resume_mode == "pause":
				show_pause()
			else:
				show_menu()
			get_viewport().set_input_as_handled()
		elif mode == "unlocks":
			leave_unlocks()
			get_viewport().set_input_as_handled()
		elif mode == "modes":
			show_mutations()
			get_viewport().set_input_as_handled()
		elif mode in ["hangar", "credits", "mutations", "daily", "statistics", "bestiary", "arsenal", "campaign"]:
			show_menu()
			get_viewport().set_input_as_handled()


func save_image(path: String) -> void:
	DemoHarness.save_image(self, path)


func capture_demo(name: String) -> void:
	DemoHarness.capture_demo(self, name)


func start_foot_mission() -> void:
	start_game()
	foot_start = true
	mission.id = "foot"
	pilot.start_on_foot(self)
	world_3d.update_view()


func start_boss_rush() -> void:
	start_game()
	boss_rush = true
	mission.id = "boss_rush"
	var weapon := ChassisCatalog.start_weapon(progress.selected_chassis)
	for i in 3:
		state.upgrade(weapon)
	for i in 2:
		state.upgrade("armor")
	hp = max_hp()
	update_hud()
	boss_at = 30.0
	boss_order = []
	next_boss = CameraFeedback.BOSS_KINDS[0]


func start_game() -> void:
	if boss_rush:
		next_boss = -1
	boss_rush = false
	foot_start = false
	secured_at = 0.0
	daily_result = {}
	campaign_result = {}
	radio = Campaign.Radio.new()
	dice = RandomNumberGenerator.new()
	if daily.is_empty():
		# From the global generator, so that seed() in a test fixes the whole run.
		dice.seed = randi()
	else:
		dice.seed = daily.seed
	AudioManager.play_music("combat")
	weapons = preload("res://scripts/weapons_3d.gd").new()
	special = SpecialWeapons.new()
	pilot = PilotRun.new()
	progress.worn = ""
	progress.boost = 0.0
	state = UpgradeState.new()
	if daily.is_empty():
		state.upgrade(ChassisCatalog.start_weapon(progress.selected_chassis))
	else:
		DailyRun.equip(state, daily)
	player = Vector2.ZERO
	enemies.clear()
	bullets.clear()
	enemy_shots.clear()
	fires.clear()
	reinforcements.clear()
	crystals.clear()
	crates.clear()
	kits.clear()
	motes.clear()
	nuke = Nuke.new()
	report = DamageReport.new()
	report.skill = WeaponMastery.skill(progress)
	new_mastery.clear()
	magnets.clear()
	surge = -1
	next_magnet = WeaponLogic.MAGNET_FIRST
	white_flash = 0.0
	rerolls = UpgradeScreen.rerolls(progress)
	banishes = UpgradeScreen.BANISHES
	banishing = false
	next_elite_at = 28.0
	events = RunEvents.new()
	allies = RunAllies.new()
	combo = ComboMeter.new()
	ride = WreckRide.new()
	combos = WeaponCombos.new()
	hazards = ArenaHazards.new()
	mission = RunMode.new()
	ability = RunAbility.new()
	field = FieldWork.new()
	works = PartWorks.new()
	finds = Prototypes.new(dice.seed)
	champions = Champions.new(dice.seed)
	golden.clear()
	new_parts.clear()
	tips = Tips.new()
	if not daily.is_empty():
		next_boss = int(daily.boss)
	boss_at = RunSimulation.BOSS_AT * Mutations.factor(progress.mutations, "boss_at")
	bosses_down = 0
	endless = false
	endless_from = 0.0
	booked = {}
	new_goals.clear()
	opened_step = 0
	new_ranks = 0
	elapsed = 0.0
	RunBanner.opening(self)
	spawn_clock = 0.85
	fire_clock = 0.0
	shot_index = 0
	hp = max_hp()
	run_scrap_banked = false
	last_banked_scrap = 0
	victory_bonus = 0
	xp = 0
	xp_rest = 0.0
	total_scrap = 0
	level = 1
	kills = 0
	mode = "playing"
	boss_spawned = false
	won = false
	move_dir = Vector2.ZERO
	move_vel = Vector2.ZERO
	focus = {}
	kick = Vector2.ZERO
	kick_vel = Vector2.ZERO
	facing = Vector2.DOWN
	dash = PlayerDash.new()
	swarm_physics = SwarmPhysics.new()
	city = CityBlocks.new()
	city.build(4711 if autoplay else dice.randi(), ArenaCatalog.site(progress.selected_arena))
	pickup_combo = 0
	pickup_combo_until = 0.0
	hud_module_sig = ""
	robot.state = state
	robot.visible = false
	build_hud()
	if is_instance_valid(world_3d):
		if is_instance_valid(world_3d.robot):
			world_3d.robot.rest()
		world_3d.stage.reset()
		world_3d.wrecks.clear()
		world_3d.update_view()


func resume_game() -> void:
	mode = "playing"
	if not _wake_hud():
		build_hud()


## A heavy shot pushes the mech and the view back. `strength` is 1 for a rocket.
func recoil(direction: Vector2, strength: float) -> void:
	if strength >= 0.5 and not dash.active():
		move_vel -= direction * strength * RECOIL_PUSH
	WeaponLogic.muzzle_blast(self, direction, strength)
	if shake_enabled:
		if strength >= 0.7:
			rumble(strength * 0.3)
		kick_vel = (kick_vel - direction * strength * RECOIL_VIEW).limit_length(RECOIL_VIEW * 1.6)


## Camera shake and hit-stop for heavy events only (see CameraFeedback).
## All of it follows the "screen shake" setting. A frozen picture feels like a stutter on a phone,
## so only the death of something large stops the game there.
func feedback(event_name: String) -> void:
	var result := camera_feedback.event(event_name, Time.get_ticks_msec() / 1000.0, shake_enabled)
	shake = maxf(shake, result.shake)
	if result.shake > 0.0:
		rumble(0.12 + result.shake * 0.14)
	if result.hitstop > (0.04 if OS.has_feature("mobile") else 0.0):
		Engine.time_scale = CameraFeedback.HITSTOP_SCALE
		hitstop_until_msec = Time.get_ticks_msec() + int(result.hitstop * 1000.0)


## 0 to 1: how badly the hull slows the mech down.
func limp() -> float:
	return clampf((0.5 - hp / maxf(max_hp(), 1.0)) / 0.4, 0.0, 1.0)


## Vibration of the phone and of a controller, `strength` from 0 to 1. Never a constant buzz.
func rumble(strength: float) -> void:
	var now := Time.get_ticks_msec()
	if not shake_enabled or autoplay or (now < rumble_until and strength <= rumble_strength):
		return
	strength = clampf(strength, 0.0, 1.0)
	rumble_strength = strength
	rumble_until = now + 110
	if TouchControls.phone():
		Input.vibrate_handheld(int(12.0 + strength * 45.0), 0.25 + strength * 0.75)
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, strength * 0.5, strength, 0.06 + strength * 0.12)


func release_hitstop() -> void:
	if Engine.time_scale != 1.0 and Time.get_ticks_msec() >= hitstop_until_msec:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	English.remove()


func write_fps_report() -> void:
	DemoHarness.write_fps_report(self)


func _step_autoplay(delta: float) -> bool:
	return DemoHarness.step_autoplay(self, delta)


func _process(delta: float) -> void:
	release_hitstop()
	if autoplay and _step_autoplay(delta):
		return
	robot.visible = false
	world_3d.update_view()
	AudioManager.muffled = AudioManager.current_music != "menu" and (mode != "playing" or pilot.falling())
	if mode != "playing":
		_refresh_flash()
		return
	tips.update(self, delta)
	if pilot.falling():
		pilot.count_down(self, delta)
		if mode != "playing":
			return
		delta *= PilotRun.SLOWED
	elapsed += delta
	AudioManager.tension = tension()
	hit_flash = maxf(0.0, hit_flash - delta * 3)
	white_flash = maxf(0.0, white_flash - delta * 1.7)
	GameHUD.settle(self, delta)
	shake = maxf(0.0, shake - delta * 15)
	shake_offset = Vector2.ZERO
	if shake_enabled and shake > 0:
		# Waves instead of random numbers: a shake, not a flicker.
		var beat := Time.get_ticks_msec() * 0.001
		shake_offset = Vector2(sin(beat * 71.0) + 0.6 * sin(beat * 43.0 + 1.3), sin(beat * 63.0 + 2.1) + 0.6 * sin(beat * 37.0)) * shake * 0.65
	kick_vel += (-kick * 260.0 - kick_vel * 24.0) * minf(delta, 0.03)
	kick += kick_vel * minf(delta, 0.03)
	if elapsed >= boss_at and not boss_spawned:
		spawn_boss()
		secured_at = -INF
	# If the app dies in the middle of a run the scrap must not be gone.
	if elapsed - secured_at >= SECURE_EVERY:
		secured_at = elapsed
		secure_run()
	var direction := Aiming.left_stick()
	if direction == Vector2.ZERO:
		direction = Vector2(Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"), Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up"))
	direction += Vector2(Input.get_action_strength("touch_right") - Input.get_action_strength("touch_left"), Input.get_action_strength("touch_down") - Input.get_action_strength("touch_up"))
	direction = Aiming.walk(direction.limit_length(1.0))
	if autoplay:
		direction = Vector2(cos(elapsed * 0.4), sin(elapsed * 0.4))
		if demo_stage in [2, 4]:
			direction = Vector2.ZERO
	var body := progress.body()
	var base_spd: float = ChassisCatalog.base_speed(body)
	move_dir = direction.limit_length(1.0) if not pilot.falling() and pilot.leap <= 0.0 else Vector2.ZERO
	if move_dir.length_squared() > 0.01:
		facing = move_dir.normalized()
	Aiming.read(self)
	dash.cooldown = ModuleStats.dash_cooldown(state.level("thruster") + state.level("boots")) / (ChassisCatalog.factor(body, "dash") + progress.part_sum("dash"))
	var dash_rate := ComboMeter.DASH_RECHARGE if combo.hot() else 1.0
	if dash.active():
		player += dash.step(delta, dash_rate)
		move_vel = dash.direction * base_spd
		SwarmPhysics.plough(enemies, player, dash.direction, PlayerDash.SHOVE_RADIUS, PlayerDash.SHOVE_STRENGTH)
		if not dash.active() and (ride.riding() or pilot.phase == PilotRun.SEATED):
			Stomp.land(self, 1.5 if ride.riding() else 1.0)
	elif pilot.driving() and not ride.riding():
		dash.step(delta, dash_rate)
		player += pilot.roll(self, delta)
		move_vel = pilot.drive.velocity
	else:
		dash.step(delta, dash_rate)
		var speed: float = WreckRide.SPEED if ride.riding() else (base_spd + ModuleStats.speed_bonus(state)) * progress.speed_multiplier() * (maxf(city.drag(delta), progress.part_sum("surefoot"))) * (1.0 - LIMP_SLOWS * limp()) * hazards.mech_drag()
		var wanted := move_dir * speed
		var grip := RIDE_GRIP if ride.riding() else (GRIP if move_dir != Vector2.ZERO else BRAKE) * (hazards.grip() if progress.part_sum("surefoot") <= 0.0 else 1.0)
		var fade := exp(-grip * delta)
		player += wanted * delta + (move_vel - wanted) * (1.0 - fade) / grip
		move_vel = wanted + (move_vel - wanted) * fade
	player = player.clamp(Vector2(-1800, -1200), Vector2(1800, 1200))
	if pilot.on_foot() and not ride.riding():
		if pilot.leap <= 0.0:
			player = city.outside(player, 17.0)
	elif not pilot.falling():
		city.trample(self, player, RunSimulation.BOSS_REACH if ride.riding() else CityBlocks.MECH_REACH, true)
	if not pilot.falling() and pilot.leap <= 0.0 and not ride.riding():
		player = allies.outside(self, player, 17.0 if pilot.on_foot() else CityBlocks.MECH_REACH)
		player = mission.outside(player, 17.0 if pilot.on_foot() else CityBlocks.MECH_REACH)
	pilot.update(self, delta)
	if pilot.driving() and not ride.riding():
		pilot.crush(self, delta)
	RunSimulation.spawn_waves(self, delta)
	if not autoplay:
		events.update(self, delta)
		hazards.update(self, delta)
	mission.update(self, delta)
	ability.update(self, delta)
	field.update(self, delta)
	works.update(self, delta)
	finds.update(self, delta)
	radio.update(self, delta)
	if mode != "playing":
		return
	var foes := delta * ability.foe_pace() * finds.foe_pace()
	champions.update(self, foes)
	combos.update(self, delta)
	allies.update(self, delta)
	AudioManager.set_listener(player)
	combo.update(delta)
	ride.update(self, delta)
	if not ride.riding() and not pilot.falling():
		WeaponLogic.update_player_fire(self, delta)
	RunSimulation.update_enemies(self, foes)
	WeaponLogic.update_bullets(self, delta)
	special.step(self, delta)
	WeaponLogic.update_enemy_shots(self, foes)
	BossAttacks.update_fires(self, delta)
	nuke.update(self, delta)
	if ride.riding():
		hit_flash = 0.0
	if not pilot.falling():
		hp = minf(maxf(hp, max_hp()), hp + ModuleStats.repair_rate(self) * delta)
	RunSimulation.process_deaths(self)
	if not pilot.falling():
		WeaponLogic.update_pickups(self, delta)
	if autoplay:
		hp = max_hp()
	update_hud()
	RunSimulation.update_boss_bar_and_end(self)
	_refresh_flash()


func _refresh_flash() -> void:
	var flash_on := white_flash > 0.0 or (hit_flash > 0.0 and mode == "playing")
	if flash_on or _flash_drawn:
		queue_redraw()
		_flash_drawn = flash_on


func run_edge_shot() -> void:
	DemoHarness.run_edge_shot(self)


func run_arena_overview_shots() -> void:
	DemoHarness.run_arena_overview_shots(self)


func run_menu_shots() -> void:
	DemoHarness.run_menu_shots(self)


func _draw() -> void:
	if white_flash > 0.0:
		draw_rect(get_viewport_rect(), Color(1.0, 0.97, 0.88, white_flash * white_flash * 0.9))
	if hit_flash > 0 and mode == "playing":
		# Damage glows in from the screen edges and leaves the fight itself readable.
		var view := get_viewport_rect().size
		var depth := minf(view.x, view.y) * 0.17
		var red := Color(ScrapUI.DANGER, minf(hit_flash, 0.4) * 0.38)
		var clear := Color(ScrapUI.DANGER, 0.0)
		var outer := [Vector2.ZERO, Vector2(view.x, 0), view, Vector2(0, view.y)]
		var inner := [Vector2(depth, depth), Vector2(view.x - depth, depth), view - Vector2(depth, depth), Vector2(depth, view.y - depth)]
		for i in range(4):
			var j := (i + 1) % 4
			draw_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), PackedColorArray([red, red, clear, clear]))
