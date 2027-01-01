class_name GameHUD
extends RefCounted
## In-run HUD: riveted plates along the screen edges.

const HULL := Color("58b83c")
const HULL_TAIL := Color("f0b63a")
const HULL_LOW := Color("e2452a")
const SLOTS := 9


static func build(game) -> void:
	game.clear_ui()
	# Keep hidden legacy status label for any external script/test compatibility
	game.status = Label.new()
	game.status.visible = false
	game.panel.add_child(game.status)
	ScrapUI.edge_shade(game.panel, SIDE_TOP, 170.0, 0.42)
	ScrapUI.edge_shade(game.panel, SIDE_BOTTOM, 130.0, 0.42)
	_build_experience(game)
	_build_vitals(game)
	_build_clock(game)
	_build_counters(game)

	# Bottom left: equipped modules.
	game.module_bar = HBoxContainer.new()
	game.module_bar.position = Vector2(24, 688)
	game.module_bar.add_theme_constant_override("separation", 9)
	game.panel.add_child(game.module_bar)
	game.hud_module_sig = ""
	game.find_bar = Control.new()
	game.find_bar.position = Vector2(24, 640)
	game.find_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.panel.add_child(game.find_bar)
	var leaders := ChampionPlate.new()
	leaders.game = game
	game.panel.add_child(leaders)
	ScrapUI.cover(leaders)

	make_dash_panel(game)
	make_boss_bar(game)
	make_event_panel(game)
	_build_combo(game)
	var goal := MissionPanel.new()
	goal.game = game
	game.panel.add_child(goal)
	var words := RunBanner.new()
	words.game = game
	game.panel.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var voice := RadioPlate.new()
	voice.game = game
	game.panel.add_child(voice)
	var tip := TipPlate.new()
	tip.game = game
	game.panel.add_child(tip)
	ScrapUI.anchor_horizontal(tip, 0.5)
	if game.pilot.falling():
		var alarm := EjectAlarm.new()
		alarm.game = game
		game.panel.add_child(alarm)
		ScrapUI.cover(alarm)
	update(game)


static func _plates(game, at: Vector2, area: Vector2, side := 0.0) -> HudParts.Plates:
	var plates := HudParts.Plates.new()
	plates.position = at
	plates.size = area
	game.panel.add_child(plates)
	if side > 0.0:
		ScrapUI.anchor_horizontal(plates, side)
	return plates


static func _on(plates: Control, text: String, at: Vector2, px: int, color: Color, wide := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := GameMenus.heading(text, px, color, align)
	label.add_theme_font_override("font", ScrapUI.font(700, 0))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.035, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.position = at
	label.custom_minimum_size = Vector2(wide, 0)
	plates.add_child(label)
	return label


# Top left: level and experience.
static func _build_experience(game) -> void:
	var plates := _plates(game, Vector2(16, 16), Vector2(462, 64))
	plates.add(HudParts.points([110, 6, 186, 6, 196, 12, 452, 12, 460, 20, 446, 50, 438, 54, 186, 54, 178, 60, 100, 60]), 4.0)
	plates.add(HudParts.points([12, 4, 40, 4, 46, 0, 112, 0, 128, 14, 108, 56, 98, 62, 12, 62, 0, 50, 0, 16]), 4.5)
	plates.rivets = PackedVector2Array([Vector2(11, 14), Vector2(11, 51), Vector2(448, 20)])
	plates.stripes.assign([Rect2(126, 47, 48, 7)])
	plates.tint = Color("7d8a96")
	_on(plates, "LVL", Vector2(18, 21), 19, Color("8fe9ff"))
	game.level_badge_label = _on(plates, "1", Vector2(54, 13), 29, Color("d8f7ff"))
	game.xp_bar = ForgeBar.new(HudParts.BLUE, Vector2(320, 20))
	game.xp_bar.tail = Color("58dcff")
	game.xp_bar.trail = false
	game.xp_bar.slant = 10.0
	game.xp_bar.position = Vector2(118, 23)
	plates.add_child(game.xp_bar)
	game.xp_value_label = _on(plates, "EP 0 / 5", Vector2(296, 21), 16, Color.WHITE, 124, HORIZONTAL_ALIGNMENT_RIGHT)
	game.xp_value_label.add_theme_constant_override("outline_size", 7)


# Below: portrait, hull and shield.
static func _build_vitals(game) -> void:
	var plates := _plates(game, Vector2(16, 88), Vector2(356, 102))
	plates.add(HudParts.points([60, 6, 340, 6, 350, 14, 350, 22, 314, 80, 304, 86, 60, 86]), 4.0)
	plates.add(HudParts.points([12, 2, 86, 2, 98, 14, 98, 88, 86, 100, 12, 100, 0, 88, 0, 14]), 5.5, Color(0, 0, 0, 0), {"top": Color(0.13, 0.27, 0.36), "low": Color(0.06, 0.13, 0.19)})
	plates.rivets = PackedVector2Array([Vector2(12, 14), Vector2(86, 14), Vector2(12, 88), Vector2(86, 88)])
	plates.stripes.assign([Rect2(104, 88, 62, 7)])
	var portrait := TextureRect.new()
	portrait.texture = ModuleRender.portrait(game, game.progress.body(), game.get_selected_skin_resource(), game.progress)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(8, 10)
	portrait.size = Vector2(82, 82)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plates.add_child(portrait)
	game.hp_bar = ForgeBar.new(HULL, Vector2(236, 26))
	game.hp_bar.slant = 16.0
	game.hp_bar.square = true
	game.hp_bar.position = Vector2(104, 14)
	plates.add_child(game.hp_bar)
	_on(plates, "LEBEN" if game.pilot.on_foot() else "HÜLLE", Vector2(110, 17), 15, Color.WHITE)
	game.hp_value_label = _on(plates, "100 / 100", Vector2(164, 15), 18, Color.WHITE, 110, HORIZONTAL_ALIGNMENT_CENTER)
	game.shield_bar = ForgeBar.new(Color("38c9e8"), Vector2(212, 26))
	game.shield_bar.slant = 16.0
	game.shield_bar.square = true
	game.shield_bar.trail = false
	game.shield_bar.max_value = 1.0
	game.shield_bar.position = Vector2(104, 48)
	plates.add_child(game.shield_bar)
	_on(plates, "SCHILD" if game.pilot.phase == PilotRun.SEATED or (game.pilot.falling() and not PilotCatalog.is_tank(game.progress.body())) else str(ChassisCatalog.get_def(game.progress.body()).title) if PilotCatalog.is_tank(game.progress.body()) else str(PilotCatalog.get_def(game.progress.selected_pilot).title), Vector2(110, 51), 15, Color.WHITE)
	game.shield_label = _on(plates, "", Vector2(164, 50), 16, Color.WHITE, 110, HORIZONTAL_ALIGNMENT_CENTER)


static func _build_clock(game) -> void:
	var plates := _plates(game, Vector2(510, 0), Vector2(260, 62), 0.5)
	plates.add(HudParts.points([0, -10, 40, -10, 78, 40, 44, 40]), 3.5)
	plates.add(HudParts.points([220, -10, 260, -10, 216, 40, 182, 40]), 3.5)
	plates.add(HudParts.points([28, -10, 232, -10, 196, 50, 188, 56, 72, 56, 64, 50]), 4.5)
	for y: float in [6.0, 14.0, 22.0]:
		plates.stripes.append(Rect2(22 + y * 0.8, y, 12, 4))
		plates.stripes.append(Rect2(226 - y * 0.8, y, 12, 4))
	game.time_label = _on(plates, "00:00", Vector2(60, 3), 38, Color("ffc873"), 140, HORIZONTAL_ALIGNMENT_CENTER)
	game.endless_label = _on(plates, "", Vector2(-20, 57), 14, Color("ffc873"), 300, HORIZONTAL_ALIGNMENT_CENTER)


static func _build_counters(game) -> void:
	var plates := _plates(game, Vector2(1034, 18), Vector2(230, 190), 1.0)
	plates.add(HudParts.points([14, 6, 130, 6, 138, 0, 218, 0, 230, 12, 230, 48, 220, 58, 150, 58, 144, 54, 14, 54, 2, 42, 2, 18]), 4.0)
	plates.add(HudParts.points([28, 74, 130, 74, 138, 68, 218, 68, 230, 80, 230, 116, 220, 126, 150, 126, 144, 122, 28, 122, 16, 110, 16, 86]), 4.0)
	plates.rivets = PackedVector2Array([Vector2(220, 11), Vector2(220, 47), Vector2(220, 79), Vector2(220, 115)])
	game.scrap_label = _counter(plates, "crystal", "SCHROTT", Color("66d7f2"), 30.0, 12.0)
	game.kills_label = _counter(plates, "skull", "ABSCHÜSSE", Color("f2c79a"), 98.0, 26.0)

	# A thumb needs a larger target than a mouse pointer.
	var phone := TouchControls.phone()
	var pause_btn: Button = game.button("", game.show_pause, ScrapUI.ORANGE, Vector2(76, 70) if phone else Vector2(46, 42))
	pause_btn.position = Vector2(1188, 152) if phone else Vector2(1218, 154)
	pause_btn.focus_mode = Control.FOCUS_NONE
	game.panel.add_child(pause_btn)
	ScrapUI.anchor_horizontal(pause_btn, 1.0)
	var glyph := ScrapUI.Glyph.new("pause", ScrapUI.TEXT_LIGHT, 34 if phone else 22)
	pause_btn.add_child(glyph)
	glyph.position = Vector2(21, 18) if phone else Vector2(12, 10)


# Below the counters: the combo and how hot the weapons are.
static func _build_combo(game) -> void:
	game.combo_panel = HudParts.ComboGauge.new()
	game.combo_panel.position = Vector2(1000 if TouchControls.phone() else 1034, 150)
	game.panel.add_child(game.combo_panel)
	ScrapUI.anchor_horizontal(game.combo_panel, 1.0)


static func _counter(plates: Control, kind: String, title: String, color: Color, y: float, x: float) -> Label:
	var glyph := ScrapUI.Glyph.new(kind, color, 32)
	glyph.position = Vector2(x + 2, y - 16)
	glyph.size = Vector2(32, 32)
	plates.add_child(glyph)
	_on(plates, title, Vector2(x + 42, y - 10), 15, color)
	return _on(plates, "0", Vector2(112, y - 16), 25, Color.WHITE, 104, HORIZONTAL_ALIGNMENT_RIGHT)


# Bottom right: thruster gauge. Gives way to the button while TouchControls are shown.
static func dash_word(game) -> String:
	return "ROLLE" if game.pilot.on_foot() else "SCHUB"


static func make_dash_panel(game) -> void:
	game.dash_bar = HudParts.DashGauge.new()
	game.dash_bar.position = Vector2(982, 624)
	game.panel.add_child(game.dash_bar)
	var gauge := RunAbility.Gauge.new(game)
	gauge.position = Vector2(1010, 540)
	game.panel.add_child(gauge)
	ScrapUI.anchor_horizontal(gauge, 1.0)
	game.panel.add_child(FieldWork.Hint.new(game))
	ScrapUI.anchor_horizontal(game.dash_bar, 1.0)
	_on(game.dash_bar, dash_word(game), Vector2(42, 41), 22, Color("ffc873"), 84, HORIZONTAL_ALIGNMENT_CENTER)
	var runner := ScrapUI.Glyph.new("run", Color("ffb45c"), 32)
	runner.position = Vector2(18, 113)
	runner.size = Vector2(32, 32)
	game.dash_bar.add_child(runner)
	InputHints.follow(_on(game.dash_bar, "", Vector2(50, 116), 17, Color.WHITE, 72, HORIZONTAL_ALIGNMENT_CENTER), "UMSCHALT", "[X]", "")


const BOSS_RED := [Color("d92a1c"), Color("ff7a4a")]
## While the core lies open.
const BOSS_OPEN := [Color("ff9a1a"), Color("ffe08a")]


static func make_boss_bar(game) -> void:
	game.boss_panel = HudParts.BossFrame.new()
	game.boss_panel.position = Vector2(400, 74)
	game.boss_panel.size = Vector2(480, 82)
	game.boss_panel.visible = false
	game.panel.add_child(game.boss_panel)
	ScrapUI.anchor_horizontal(game.boss_panel, 0.5)
	var skull := ScrapUI.Glyph.new("skull", Color("ffb59c"), 32)
	skull.position = Vector2(20, 37)
	skull.size = Vector2(32, 32)
	game.boss_panel.add_child(skull)
	game.boss_label = _on(game.boss_panel, "", Vector2(84, 4), 21, Color("ff8a72"), 312, HORIZONTAL_ALIGNMENT_CENTER)
	game.boss_label.visible = false
	game.boss_bar = ForgeBar.new(BOSS_RED[0], Vector2(404, 20))
	game.boss_bar.notches = BossAttacks.STAGES
	game.boss_bar.tail = BOSS_RED[1]
	game.boss_bar.slant = 0.0
	game.boss_bar.position = Vector2(60, 43)
	game.boss_bar.max_value = 1800
	game.boss_bar.visible = false
	game.boss_panel.add_child(game.boss_bar)


# Same place as the boss bar; events never run during the boss fight.
static func make_event_panel(game) -> void:
	var pointer := EventPointer.new()
	pointer.game = game
	game.panel.add_child(pointer)
	pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	game.event_panel = HudParts.Plates.new()
	game.event_panel.add(HudParts.points([40, -4, 440, -4, 456, 12, 456, 58, 440, 74, 40, 74, 24, 58, 24, 12]), 4.0, Color(ScrapUI.CYAN, 0.35))
	game.event_panel.position = Vector2(400, 78)
	game.event_panel.custom_minimum_size = Vector2(480, 70)
	game.event_panel.visible = false
	game.panel.add_child(game.event_panel)
	ScrapUI.anchor_horizontal(game.event_panel, 0.5)
	game.event_title = game.heading("", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	game.event_title.add_theme_font_override("font", ScrapUI.font(700, 3))
	game.event_title.custom_minimum_size = Vector2(480, 0)
	game.event_panel.add_child(game.event_title)
	game.event_bar = ForgeBar.new(ScrapUI.CYAN, Vector2(340, 13))
	game.event_bar.max_value = 1.0
	game.event_bar.trail = false
	game.event_bar.position = Vector2(70, 32)
	game.event_panel.add_child(game.event_bar)
	game.event_hint = game.heading("", 17, Color("e2e9ee"), HORIZONTAL_ALIGNMENT_CENTER)
	game.event_hint.position = Vector2(0, 47)
	game.event_hint.custom_minimum_size = Vector2(480, 0)
	game.event_panel.add_child(game.event_hint)


static func _update_event(game) -> void:
	var events: RunEvents = game.events
	var ride: WreckRide = game.ride
	if ride.offered() or ride.riding():
		game.event_panel.visible = true
		game.event_title.text = ("WRACK: %s" if ride.offered() else "DU STEUERST: %s") % ride.title()
		game.event_title.add_theme_color_override("font_color", Color.WHITE)
		game.event_bar.visible = true
		game.event_hint.visible = true
		game.event_bar.value = ride.entering if ride.offered() else ride.left / ride.full
		game.event_hint.text = "Stell dich hinein und übernimm es  ·  %d S" % ceili(ride.waiting) if ride.offered() else "Unverwundbar  ·  walze alles nieder  ·  %d S" % ceili(ride.left)
		return
	var near := {}
	for hull in game.pilot.hulls:
		if hull.pos.distance_to(game.player) < 260.0:
			near = hull
	if not near.is_empty():
		var legend: bool = near.id in PilotCatalog.LEGENDARY
		var about := ChassisCatalog.get_def(near.id)
		game.event_panel.visible = true
		game.event_title.text = ("LEGENDÄR: %s" if legend else "%s GEFUNDEN") % about.title
		game.event_title.add_theme_color_override("font_color", BodyStage3D.GOLD if legend else Color.WHITE)
		game.event_bar.visible = true
		game.event_bar.value = near.entering
		game.event_hint.visible = true
		game.event_hint.text = "Stell dich daneben und steig ein" if legend else "Stell dich daneben und steig ein  ·  %s" % about.role
		return
	game.event_panel.visible = events.visible()
	if not events.visible():
		return
	var running := events.active()
	game.event_title.text = events.title()
	var tint := Color.WHITE if running else (ScrapUI.CYAN if events.success else ScrapUI.TEXT_MUTED)
	game.event_title.add_theme_color_override("font_color", tint)
	game.event_bar.visible = running
	game.event_hint.visible = running or not events.hint().is_empty()
	if running:
		game.event_bar.value = events.progress
		game.event_hint.text = "%s  ·  %d S" % [events.hint(), ceili(events.time_left)]
	else:
		game.event_hint.text = events.hint()


static func update(game) -> void:
	if not is_instance_valid(game.hp_bar):
		return
	if is_instance_valid(game.event_panel):
		_update_event(game)
	var hull_int := maxi(0, int(round(game.hp)))
	var max_hull: float = game.max_hp()
	game.hp_bar.max_value = max_hull
	game.hp_bar.value = clampf(game.hp, 0.0, max_hull)
	var share: float = game.hp / max_hull
	game.hp_bar.fill = HULL if share > 0.35 else HULL_LOW
	game.hp_bar.tail = HULL_TAIL if share > 0.35 else Color("ff8a4a")
	game.hp_value_label.text = "%d / %d" % [hull_int, int(round(max_hull))]
	var shield: int = game.state.level("shield")
	var ready_share: float = 1.0 - clampf(game.weapons.shield_cooldown / ModuleStats.shield_recharge(shield), 0.0, 1.0) if shield > 0 else 0.0
	game.shield_bar.value = ready_share
	game.shield_label.text = "" if game.pilot.phase != PilotRun.SEATED else "—" if shield == 0 else ("BEREIT" if ready_share >= 1.0 else "%d %%" % int(ready_share * 100.0))
	game.level_badge_label.text = str(game.level)
	var max_xp := maxi(1, game.level * 5)
	game.xp_bar.max_value = max_xp
	game.xp_bar.value = clampf(float(game.xp), 0.0, float(max_xp))
	game.xp_value_label.text = "EP %d / %d" % [game.xp, max_xp]
	game.time_label.text = "%02d:%02d" % [int(game.elapsed) / 60, int(game.elapsed) % 60]
	if game.endless:
		var left := ceili(game.boss_at - game.elapsed)
		game.endless_label.add_theme_color_override("font_color", Color("ffc873"))
		game.endless_label.text = "ENDLOS  ·  BOSS KÄMPFT" if game.boss_spawned else "ENDLOS  ·  BOSS IN %d S" % maxi(0, left)
	elif not game.boss_spawned and game.boss_at - game.elapsed <= 30.0:
		var left := maxi(1, ceili(game.boss_at - game.elapsed))
		game.endless_label.add_theme_color_override("font_color", Color("ff5a36") if left <= 10 else Color("ffc873"))
		game.endless_label.text = "BOSS IN %d S" % left
	elif not game.combos.active.is_empty():
		game.endless_label.add_theme_color_override("font_color", ScrapUI.VIOLET.lightened(0.35))
		game.endless_label.text = "%d %s AKTIV" % [game.combos.active.size(), "KOMBO" if game.combos.active.size() == 1 else "KOMBOS"]
	else:
		game.endless_label.text = ""
	game.combo_panel.show_combo(game.combo)
	bump(game.scrap_label, thousands(game.total_scrap))
	bump(game.kills_label, thousands(game.kills))
	game.status.text = "HÜLLE %d   ·   LEVEL %d   ·   EP %d/%d   ·   %02d:%02d   ·   %d SCHROTT" % [hull_int, game.level, game.xp, max_xp, int(game.elapsed) / 60, int(game.elapsed) % 60, game.kills]

	if is_instance_valid(game.dash_bar):
		var charge: float = game.dash.charge()
		game.dash_bar.value = charge
		game.dash_bar.visible = not game.touch_controls.shown

	var sig := str(game.state.levels)
	if sig != game.hud_module_sig and is_instance_valid(game.module_bar):
		game.hud_module_sig = sig
		for child in game.module_bar.get_children():
			game.module_bar.remove_child(child)
			child.queue_free()
		for id: String in game.EVO_IDS + game.IDS + PilotCatalog.GEAR:
			var lv: int = game.state.level(id)
			if lv > 0:
				game.module_bar.add_child(_module_slot(id, lv, id in game.EVO_IDS))
		# A long row shrinks instead of running into the thruster gauge.
		var fit := minf(1.0, float(SLOTS) / maxi(game.module_bar.get_child_count(), 1))
		game.module_bar.scale = Vector2.ONE * fit
		game.module_bar.position.y = 688.0 + 92.0 * (1.0 - fit)
		for child in game.find_bar.get_children():
			game.find_bar.remove_child(child)
			child.queue_free()
		game.find_bar.add_child(PrototypeIcon.row(game, 42.0))
		game.find_bar.position.y = game.module_bar.position.y - 48.0


## 14820 -> 14.820
static func thousands(value: int) -> String:
	var text := str(value)
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ".")
		at -= 3
	return text


# Counters pop slightly when they change.
static func bump(label: Label, value: String) -> void:
	if label.text == value:
		return
	label.text = value
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 1.12


static func settle(game, delta: float) -> void:
	for label in [game.scrap_label, game.kills_label]:
		if is_instance_valid(label) and label.scale.x > 1.0:
			label.scale = label.scale.move_toward(Vector2.ONE, delta * 1.1)


static func _module_slot(id: String, level: int, evolved: bool) -> Control:
	var full := level >= 5 and not evolved
	var accent: Color = ScrapUI.VIOLET if evolved else (ScrapUI.ORANGE if full else ScrapUI.CYAN)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(78, 92)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := ForgeStyle.new()
	style.cut = 9.0
	style.frame = 4.5
	style.bracket = 22.0
	style.line_color = Color(accent, 0.75 if full or evolved else 0.45)
	style.start_color = Color(0.10, 0.19, 0.25, 0.96) if not (full or evolved) else Color(accent.darkened(0.72), 0.96)
	style.end_color = Color(0.05, 0.085, 0.12, 0.96)
	style.glow = Color(accent, 0.40) if full or evolved else Color(0, 0, 0, 0.4)
	style.glow_size = 12.0 if full or evolved else 6.0
	if full or evolved:
		style.steel = accent.lerp(ForgeDraw.STEEL, 0.25)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", style)
	box.size = Vector2(78, 80)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(box)
	var icon := ScrapUI.ModuleIcon.new(id, true)
	icon.position = Vector2(8, 5)
	icon.custom_minimum_size = Vector2(62, 62)
	icon.size = Vector2(62, 62)
	slot.add_child(icon)
	var tag := Panel.new()
	var plate := ScrapUI.make_chamfer_style(Color(0.05, 0.06, 0.08, 1.0), ScrapUI.BORDER_STEEL, 1, 5)
	plate.steel = style.steel
	tag.add_theme_stylebox_override("panel", plate)
	tag.position = Vector2(14, 68)
	tag.size = Vector2(50, 23)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(tag)
	_on(tag, "EVO" if evolved else "LVL %d" % level, Vector2(0, 2), 14, Color.WHITE if not full else Color("ffd28a"), 50, HORIZONTAL_ALIGNMENT_CENTER)
	return slot
