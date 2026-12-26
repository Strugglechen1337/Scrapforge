class_name BuildList
extends RefCounted
## What is mounted: in the pause menu with the way to the next evolution, at the end of a run with the
## share of the damage that each weapon did.

const HIGH := 58.0


static func grid(game, levels: Dictionary, columns: int, wide: float, plan: bool) -> GridContainer:
	var out := GridContainer.new()
	out.columns = columns
	out.add_theme_constant_override("h_separation", 10)
	out.add_theme_constant_override("v_separation", 8)
	var shares := {}
	for row: Array in game.report.rows(game):
		shares[row[0]] = row[3]
	var ids: Array = (game.EVO_IDS + game.IDS + PilotCatalog.GEAR).filter(func(id): return int(levels.get(id, 0)) > 0)
	if not plan:
		# What went down with an earlier mech did its share too.
		for id: String in shares:
			if id not in ids and game.definitions.has(id):
				ids.append(id)
	# The weapons that did the most come first.
	var order := {}
	for i in ids.size():
		order[ids[i]] = float(shares.get(ids[i], 0.0)) * 1000.0 - i
	ids.sort_custom(func(a, b): return order[a] > order[b])
	for id: String in ids:
		out.add_child(card(game, id, int(levels.get(id, 0)), wide, plan, shares.get(id, 0.0)))
	return out


static func card(game, id: String, level: int, wide: float, plan: bool, share: float) -> PanelContainer:
	var definition: UpgradeDefinition = game.definitions[id]
	var accent := ScrapUI.module_accent(id)
	var evolved := UpgradeState.EVOLUTIONS.has(id)
	var frame := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.035, 0.055, 0.088, 0.92), accent, 1, 6, 3)
	style.content_margin_left = 8
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", style)
	frame.custom_minimum_size = Vector2(wide, HIGH)
	frame.set_meta("module", id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	frame.add_child(row)
	var icon := ScrapUI.ModuleIcon.new(id, true)
	icon.custom_minimum_size = Vector2(46, 46)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var top := HBoxContainer.new()
	words.add_child(top)
	var title := GameMenus.heading(definition.title.to_upper(), 17, ScrapUI.TEXT_LIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(title)
	top.add_child(GameMenus.heading("VERLOREN" if level <= 0 else ("EVO" if evolved else ("MAX" if level >= 5 else "LVL %d" % level)), 15, accent.lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT))
	if plan:
		words.add_child(_next(game, id, level, evolved))
	elif share > 0.0:
		words.add_child(_share(share, accent, wide - 74.0))
	else:
		words.add_child(GameMenus.heading(ScrapUI.socket_label(id, definition.socket), 13, ScrapUI.TEXT_MUTED))
	return frame


static func _share(share: float, accent: Color, wide: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var bar := ForgeBar.new(accent, Vector2(wide - 62.0, 10))
	bar.slant = 4.0
	bar.max_value = 1.0
	bar.trail = false
	bar.value = share
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var text := GameMenus.heading("%d %%" % maxi(1, roundi(share * 100.0)), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return row


## The evolution this part leads to, and what is still missing.
static func _next(game, id: String, level: int, evolved: bool) -> Control:
	if evolved:
		return GameMenus.heading("EVOLUTION ERREICHT", 13, ScrapUI.VIOLET.lightened(0.25))
	var target := ModuleStats.evolution_for(id, game.state)
	if target.is_empty():
		return GameMenus.heading(ScrapUI.socket_label(id, game.definitions[id].socket), 13, ScrapUI.TEXT_MUTED)
	var recipe: Dictionary = UpgradeState.EVOLUTIONS[target]
	var is_weapon: bool = recipe["weapon"] == id
	var partner: String = recipe["support"] if is_weapon else recipe["weapon"]
	var needed := UpgradeState.EVOLUTION_SUPPORT_LEVEL if is_weapon else 5
	var owned := mini(game.state.level(partner), needed)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(GameMenus.heading(game.definitions[target].title.to_upper(), 13, ScrapUI.VIOLET.lightened(0.25)))
	var rest := GameMenus.heading("+ %s %d/%d" % [game.definitions[partner].title.to_upper(), owned, needed], 13, UpgradeScreen.GAIN if owned >= needed else (Color.WHITE if owned > 0 else ScrapUI.TEXT_MUTED))
	rest.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rest)
	return row


## Damage from everything that is no module, in one line.
static func others(game) -> String:
	var parts := PackedStringArray()
	for row: Array in game.report.rows(game):
		if DamageReport.OTHER.has(row[0]) and row[3] >= 0.01:
			parts.append("%s %d %%" % [row[1], roundi(row[3] * 100.0)])
	return "  ·  ".join(parts.slice(0, 3))
