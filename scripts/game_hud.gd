class_name GameHUD
extends RefCounted
## In-run HUD: hugs the screen edges, no boxes around plain numbers.


static func build(game) -> void:
	game.clear_ui()
	# Keep hidden legacy status label for any external script/test compatibility
	game.status = Label.new()
	game.status.visible = false
	game.panel.add_child(game.status)
	ScrapUI.edge_shade(game.panel, SIDE_TOP, 150.0, 0.62)
	ScrapUI.edge_shade(game.panel, SIDE_BOTTOM, 120.0, 0.5)

	# XP runs along the whole top edge.
	game.xp_bar = ForgeBar.new(ScrapUI.CYAN, Vector2(0, 7))
	game.xp_bar.slant = 0.0
	game.xp_bar.trail = false
	game.panel.add_child(game.xp_bar)
	game.xp_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	game.xp_bar.offset_bottom = 7.0

	_build_vitals(game)

	game.time_label = game.heading("00:00", 42, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	game.time_label.position = Vector2(540, 18)
	game.time_label.custom_minimum_size = Vector2(200, 0)
	game.panel.add_child(game.time_label)
	ScrapUI.anchor_horizontal(game.time_label, 0.5)

	_build_counters(game)

	# Bottom-Left: equipped modules
	game.module_bar = HBoxContainer.new()
	game.module_bar.position = Vector2(26, 706)
	game.module_bar.add_theme_constant_override("separation", 7)
	game.panel.add_child(game.module_bar)
	game.hud_module_sig = ""

	make_dash_panel(game)
	make_boss_bar(game)
	make_event_panel(game)
	update(game)


static func _build_vitals(game) -> void:
	var badge := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(ScrapUI.PANEL_BG, ScrapUI.CYAN, 1, 12)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", style)
	badge.position = Vector2(26, 26)
	badge.custom_minimum_size = Vector2(62, 62)
	game.panel.add_child(badge)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", -4)
	badge.add_child(stack)
	stack.add_child(game.heading("LEVEL", 11, ScrapUI.CYAN, HORIZONTAL_ALIGNMENT_CENTER))
	game.level_badge_label = game.heading("1", 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(game.level_badge_label)

	var header := HBoxContainer.new()
	header.position = Vector2(104, 26)
	header.custom_minimum_size = Vector2(272, 0)
	game.panel.add_child(header)
	var title: Label = game.heading("HÜLLE", 15, ScrapUI.TEXT_MUTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_END
	header.add_child(title)
	game.hp_value_label = game.heading("100 / 100", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	header.add_child(game.hp_value_label)
	game.hp_bar = ForgeBar.new(ScrapUI.ORANGE, Vector2(278, 18), 10)
	game.hp_bar.position = Vector2(100, 51)
	game.panel.add_child(game.hp_bar)
	game.xp_value_label = game.heading("EP 0 / 5", 13, ScrapUI.TEXT_MUTED)
	game.xp_value_label.position = Vector2(102, 72)
	game.panel.add_child(game.xp_value_label)


static func _build_counters(game) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 9)
	row.position = Vector2(880, 26)
	row.custom_minimum_size = Vector2(302, 48)
	game.panel.add_child(row)
	ScrapUI.anchor_horizontal(row, 1.0)
	game.kills_label = _counter(game, row, "kills", ScrapUI.ORANGE)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(14, 0)
	row.add_child(gap)
	game.scrap_label = _counter(game, row, "scrap", ScrapUI.CYAN)

	var pause_btn: Button = game.button("", game.show_pause, ScrapUI.ORANGE, Vector2(52, 48))
	pause_btn.position = Vector2(1202, 26)
	pause_btn.focus_mode = Control.FOCUS_NONE
	game.panel.add_child(pause_btn)
	ScrapUI.anchor_horizontal(pause_btn, 1.0)
	var glyph := ScrapUI.Glyph.new("pause", ScrapUI.TEXT_LIGHT, 26)
	pause_btn.add_child(glyph)
	glyph.position = Vector2(13, 11)


static func _counter(game, row: HBoxContainer, kind: String, color: Color) -> Label:
	var glyph := ScrapUI.Glyph.new(kind, color, 24)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var label: Label = game.heading("0", 27, Color.WHITE)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return label


# Bottom-Right: dash charge. Touch devices show a dash button instead (TouchControls).
static func make_dash_panel(game) -> void:
	game.dash_bar = null
	if OS.has_feature("mobile"):
		return
	var header := HBoxContainer.new()
	header.position = Vector2(1056, 728)
	header.custom_minimum_size = Vector2(194, 0)
	game.panel.add_child(header)
	ScrapUI.anchor_horizontal(header, 1.0)
	var title: Label = game.heading("SCHUB", 17, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var hint: Label = game.heading("UMSCHALT / X", 12, ScrapUI.TEXT_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	hint.size_flags_vertical = Control.SIZE_SHRINK_END
	header.add_child(hint)
	game.dash_bar = ForgeBar.new(ScrapUI.CYAN, Vector2(200, 12))
	game.dash_bar.max_value = 1.0
	game.dash_bar.trail = false
	game.dash_bar.position = Vector2(1052, 756)
	game.panel.add_child(game.dash_bar)
	ScrapUI.anchor_horizontal(game.dash_bar, 1.0)


static func make_boss_bar(game) -> void:
	game.boss_panel = Control.new()
	game.boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.boss_panel.position = Vector2(340, 78)
	game.boss_panel.custom_minimum_size = Vector2(600, 52)
	game.boss_panel.visible = false
	game.panel.add_child(game.boss_panel)
	ScrapUI.anchor_horizontal(game.boss_panel, 0.5)

	game.boss_label = game.heading("SPINNEN-MECH", 20, Color("ffd9d2"), HORIZONTAL_ALIGNMENT_CENTER)
	game.boss_label.add_theme_font_override("font", ScrapUI.font(700, 4))
	game.boss_label.custom_minimum_size = Vector2(600, 0)
	game.boss_label.visible = false
	game.boss_panel.add_child(game.boss_label)

	game.boss_bar = ForgeBar.new(ScrapUI.DANGER, Vector2(600, 16), 4)
	game.boss_bar.position = Vector2(0, 28)
	game.boss_bar.max_value = 1800
	game.boss_bar.visible = false
	game.boss_panel.add_child(game.boss_bar)


# Same place as the boss bar; events never run during the boss fight.
static func make_event_panel(game) -> void:
	var pointer := EventPointer.new()
	pointer.game = game
	game.panel.add_child(pointer)
	pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	game.event_panel = Control.new()
	game.event_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.event_panel.position = Vector2(400, 74)
	game.event_panel.custom_minimum_size = Vector2(480, 70)
	game.event_panel.visible = false
	game.panel.add_child(game.event_panel)
	ScrapUI.anchor_horizontal(game.event_panel, 0.5)
	game.event_title = game.heading("", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	game.event_title.add_theme_font_override("font", ScrapUI.font(700, 3))
	game.event_title.custom_minimum_size = Vector2(480, 0)
	game.event_panel.add_child(game.event_title)
	game.event_bar = ForgeBar.new(ScrapUI.CYAN, Vector2(320, 10))
	game.event_bar.max_value = 1.0
	game.event_bar.trail = false
	game.event_bar.position = Vector2(80, 34)
	game.event_panel.add_child(game.event_bar)
	game.event_hint = game.heading("", 16, Color("c9d3dc"), HORIZONTAL_ALIGNMENT_CENTER)
	game.event_hint.position = Vector2(0, 48)
	game.event_hint.custom_minimum_size = Vector2(480, 0)
	game.event_panel.add_child(game.event_hint)


static func _update_event(game) -> void:
	var events: RunEvents = game.events
	game.event_panel.visible = events.visible()
	if not events.visible():
		return
	var running := events.active()
	game.event_title.text = events.title()
	var tint := Color.WHITE if running else (ScrapUI.CYAN if events.success else ScrapUI.TEXT_MUTED)
	game.event_title.add_theme_color_override("font_color", tint)
	game.event_bar.visible = running
	game.event_hint.visible = running
	if running:
		game.event_bar.value = events.progress
		game.event_hint.text = "%s  ·  %d S" % [events.hint(), ceili(events.time_left)]


static func update(game) -> void:
	if not is_instance_valid(game.hp_bar):
		return
	if is_instance_valid(game.event_panel):
		_update_event(game)
	var hull_int := maxi(0, int(round(game.hp)))
	var max_hull: float = game.max_hp()
	game.hp_bar.max_value = max_hull
	game.hp_bar.value = clampf(game.hp, 0.0, max_hull)
	game.hp_value_label.text = "%d / %d" % [hull_int, int(round(max_hull))]
	game.level_badge_label.text = str(game.level)
	var max_xp := maxi(1, game.level * 5)
	game.xp_bar.max_value = max_xp
	game.xp_bar.value = clampf(float(game.xp), 0.0, float(max_xp))
	game.xp_value_label.text = "EP %d / %d" % [game.xp, max_xp]
	game.time_label.text = "%02d:%02d" % [int(game.elapsed) / 60, int(game.elapsed) % 60]
	bump(game.scrap_label, str(game.total_scrap))
	bump(game.kills_label, str(game.kills))
	game.status.text = "HÜLLE %d   ·   LEVEL %d   ·   EP %d/%d   ·   %02d:%02d   ·   %d SCHROTT" % [hull_int, game.level, game.xp, max_xp, int(game.elapsed) / 60, int(game.elapsed) % 60, game.kills]

	if is_instance_valid(game.dash_bar):
		var charge: float = game.dash.charge()
		game.dash_bar.value = charge
		game.dash_bar.fill = ScrapUI.CYAN if charge >= 1.0 else Color("1c7f88")

	var sig := str(game.state.levels)
	if sig != game.hud_module_sig and is_instance_valid(game.module_bar):
		game.hud_module_sig = sig
		for child in game.module_bar.get_children():
			game.module_bar.remove_child(child)
			child.queue_free()
		for id: String in game.EVO_IDS + game.IDS:
			var lv: int = game.state.level(id)
			if lv > 0:
				game.module_bar.add_child(_module_slot(id, lv, id in game.EVO_IDS))


# Counters pop slightly when they change.
static func bump(label: Label, value: String) -> void:
	if label.text == value:
		return
	label.text = value
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 1.12


static func settle(game, delta: float) -> void:
	for label: Label in [game.scrap_label, game.kills_label]:
		if is_instance_valid(label) and label.scale.x > 1.0:
			label.scale = label.scale.move_toward(Vector2.ONE, delta * 1.1)


static func _module_slot(id: String, level: int, evolved: bool) -> PanelContainer:
	var accent: Color = ScrapUI.VIOLET if evolved else ScrapUI.module_accent(id)
	var slot := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(ScrapUI.PANEL_BG, ScrapUI.VIOLET if evolved else ScrapUI.BORDER_STEEL, 1, 9)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 5
	style.content_margin_bottom = 7
	slot.add_theme_stylebox_override("panel", style)
	slot.custom_minimum_size = Vector2(62, 64)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	slot.add_child(stack)
	stack.add_child(ScrapUI.ModuleIcon.new(id, true))
	stack.add_child(ScrapUI.LevelPips.new(5 if evolved else level, 0, accent))
	return slot
