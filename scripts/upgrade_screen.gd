class_name UpgradeScreen
extends RefCounted

const CARD_SIZE := Vector2(348, 488)


static func choose(game, force_show := false) -> void:
	if game.autoplay and not force_show:
		var auto_candidates: Array = game.IDS.filter(func(id): return game.state.can_upgrade(id) and not (game.state.level("swarm") > 0 and id in ["rocket", "radar"]))
		if not auto_candidates.is_empty():
			game.state.upgrade(auto_candidates.pick_random())
			game.play_sfx(&"upgrade")
		return
	var candidates: Array = game.IDS.filter(func(id): return game.state.can_upgrade(id))
	if not force_show:
		candidates = _draw_order(game.state, candidates)
	for evo_id in game.state.available_evolutions():
		candidates.push_front(evo_id)
	if candidates.is_empty():
		game.resume_game()
		return

	var root_box := _begin(game, "AUFSTIEG", "LEVEL %d  ·  WÄHLE EIN BAUTEIL" % game.level, ScrapUI.ORANGE)
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 26)
	root_box.add_child(cards_row)

	for id: String in candidates.slice(0, 3):
		var card := _card(game, id, CARD_SIZE)
		card.pressed.connect(func():
			game.ui_confirmed.emit(card)
			game.play_sfx(&"upgrade")
			if UpgradeState.EVOLUTIONS.has(id):
				game.state.evolve_id(id)
			else:
				game.state.upgrade(id)
			game.resume_game()
		)
		cards_row.add_child(card)
		game.upgrade_cards.append(card)
		_enter(card, game.upgrade_cards.size() - 1)

	game.wire_horizontal_focus(game.upgrade_cards)
	if not game.upgrade_cards.is_empty():
		game.upgrade_cards[0].grab_focus()


## Random order in which parts of a build already started come up more often. With eighteen
## modules and three cards a build would otherwise rarely come together before the boss.
static func _draw_order(state: UpgradeState, candidates: Array) -> Array:
	var keys := {}
	for id: String in candidates:
		keys[id] = pow(randf(), 1.0 / draw_weight(state, id))
	var order := candidates.duplicate()
	order.sort_custom(func(a, b): return keys[a] > keys[b])
	return order


static func draw_weight(state: UpgradeState, id: String) -> float:
	if state.level(id) > 0:
		return 2.2
	for evo_id: String in UpgradeState.EVOLUTIONS:
		var recipe: Dictionary = UpgradeState.EVOLUTIONS[evo_id]
		if recipe["support"] == id and state.level(recipe["weapon"]) > 0:
			return 1.8
	return 1.0


static func open_crate(game) -> void:
	var avail: Array[String] = game.state.available_evolutions()
	if avail.is_empty():
		game.total_scrap += 15
		game.hp = minf(game.max_hp(), game.hp + 20.0)
		game.world_3d.effects_3d.damage(game.player, 15, true)
		game.update_hud()
		return
	var evo_id: String = avail[0]
	if game.autoplay:
		game.state.evolve_id(evo_id)
		game.update_hud()
		return
	var recipe: Dictionary = UpgradeState.EVOLUTIONS[evo_id]
	var w_title: String = game.definitions[recipe["weapon"]].title.to_upper()
	var s_title: String = game.definitions[recipe["support"]].title.to_upper()
	var root_box := _begin(game, "EVOLUTION", "%s  +  %s" % [w_title, s_title], ScrapUI.VIOLET)
	var center := CenterContainer.new()
	root_box.add_child(center)
	var card := _card(game, evo_id, Vector2(420, 500))
	card.pressed.connect(func():
		game.ui_confirmed.emit(card)
		game.play_sfx(&"upgrade")
		game.state.evolve_id(evo_id)
		game.resume_game()
	)
	center.add_child(card)
	game.upgrade_cards.append(card)
	_enter(card, 0)
	card.grab_focus()


static func _begin(game, title: String, subtitle: String, accent: Color) -> VBoxContainer:
	game.mode = "upgrade"
	game.clear_ui()
	game.upgrade_cards.clear()
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.016, 0.024, 0.74)
	game.panel.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root_box := VBoxContainer.new()
	root_box.position = Vector2(60, 62)
	root_box.custom_minimum_size = Vector2(1160, 680)
	root_box.add_theme_constant_override("separation", 0)
	game.panel.add_child(root_box)
	ScrapUI.anchor_horizontal(root_box, 0.5)
	var head: Label = game.heading(title, 60, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	head.add_theme_font_override("font", ScrapUI.font(700, 4))
	root_box.add_child(head)
	root_box.add_child(game.heading(subtitle, 19, accent, HORIZONTAL_ALIGNMENT_CENTER))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 28)
	root_box.add_child(gap)
	return root_box


static func _card(game, id: String, card_size: Vector2) -> Button:
	var definition: UpgradeDefinition = game.definitions[id]
	var is_evo: bool = UpgradeState.EVOLUTIONS.has(id)
	var level: int = game.state.level(id)
	var accent: Color = ScrapUI.VIOLET if is_evo else ScrapUI.module_accent(id)
	if accent == ScrapUI.VIOLET and not is_evo:
		accent = ScrapUI.ORANGE # Violet stays reserved for evolutions.
	var card := Button.new()
	card.custom_minimum_size = card_size
	card.focus_mode = Control.FOCUS_ALL
	card.text = ""
	card.set_meta("upgrade_id", id)
	card.add_theme_stylebox_override("normal", _card_style(accent, false, is_evo))
	for state in ["hover", "focus", "pressed"]:
		card.add_theme_stylebox_override(state, _card_style(accent, true, is_evo))

	# Stage with the real part under a soft accent light.
	var stage_height := card_size.y * 0.42
	var halo := TextureRect.new()
	halo.texture = CombatEffects3D.soft_texture()
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.modulate = Color(accent, 0.30)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.position = Vector2(card_size.x * 0.08, stage_height * 0.08)
	halo.size = Vector2(card_size.x * 0.84, stage_height * 0.98)
	card.add_child(halo)
	var icon := ScrapUI.ModuleIcon.new(id, false)
	icon.custom_minimum_size = Vector2(card_size.x - 28, stage_height - 34)
	icon.position = Vector2(14, 34)
	icon.size = icon.custom_minimum_size
	card.add_child(icon)

	var tag: Label = game.heading(ScrapUI.socket_label(id, definition.socket), 14, ScrapUI.TEXT_MUTED)
	tag.position = Vector2(24, 16)
	card.add_child(tag)
	if is_evo or level == 0:
		var fresh: Label = game.heading("EVOLUTION" if is_evo else "NEU", 14, accent, HORIZONTAL_ALIGNMENT_RIGHT)
		if is_evo:
			tag.text = "EINZIGARTIG"
		fresh.position = Vector2(card_size.x - 144, 16)
		fresh.custom_minimum_size = Vector2(120, 0)
		card.add_child(fresh)

	var info := VBoxContainer.new()
	info.position = Vector2(26, stage_height + 6)
	info.custom_minimum_size = Vector2(card_size.x - 52, card_size.y - stage_height - 30)
	info.add_theme_constant_override("separation", 8)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(info)
	var title: Label = game.heading(definition.title.to_upper(), 30, Color.WHITE)
	title.add_theme_font_override("font", ScrapUI.font(700, 1))
	info.add_child(title)
	info.add_child(ScrapUI.LevelPips.new(5 if is_evo else level, 0 if is_evo else level + 1, accent, Vector2(card_size.x - 52, 8)))
	var body := Label.new()
	body.text = definition.description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(card_size.x - 52, 52)
	body.add_theme_font_override("font", ScrapUI.font(400, 0))
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color("c9d3dc"))
	info.add_child(body)
	_add_stats(game, info, id, level, accent)
	if not is_evo:
		_add_evolution(game, card, id)
	for node in card.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	card.focus_entered.connect(func(): ScrapUI.glide(card, 1.035))
	card.focus_exited.connect(func(): ScrapUI.glide(card, 1.0))
	card.mouse_entered.connect(func(): card.grab_focus())
	return card


## One line per effect with the numbers the simulation really uses.
static func _add_stats(game, info: VBoxContainer, id: String, level: int, accent: Color) -> void:
	var definition: UpgradeDefinition = game.definitions[id]
	var speed: float = ChassisCatalog.base_speed(game.progress.selected_chassis)
	var scale: float = game.progress.damage_multiplier()
	var before := ModuleStats.rows(id, level, definition, speed, scale)
	var after := ModuleStats.rows(id, level + 1, definition, speed, scale)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	info.add_child(list)
	for label: String in after:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		list.add_child(row)
		var caption: Label = game.heading(label.to_upper(), 17, ScrapUI.TEXT_MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var old: String = before.get(label, "")
		var changed: bool = old != after[label]
		if changed and not old.is_empty():
			row.add_child(game.heading(old + "  »", 18, ScrapUI.TEXT_MUTED))
		row.add_child(game.heading(after[label], 21, accent if changed else Color("c9d3dc")))


## Bottom strip: which evolution this part leads to and how far its partner is.
static func _add_evolution(game, card: Button, id: String) -> void:
	var evo_id := ModuleStats.evolution_for(id, game.state)
	if evo_id.is_empty():
		return
	var recipe: Dictionary = UpgradeState.EVOLUTIONS[evo_id]
	var is_weapon: bool = recipe["weapon"] == id
	var partner: String = recipe["support"] if is_weapon else recipe["weapon"]
	var needed := UpgradeState.EVOLUTION_SUPPORT_LEVEL if is_weapon else 5
	var owned: int = mini(game.state.level(partner), needed)
	var width := card.custom_minimum_size.x - 52
	var line := ColorRect.new()
	line.color = Color(ScrapUI.VIOLET, 0.35)
	line.position = Vector2(26, card.custom_minimum_size.y - 42)
	line.size = Vector2(width, 1)
	card.add_child(line)
	var row := HBoxContainer.new()
	row.position = Vector2(26, card.custom_minimum_size.y - 36)
	row.custom_minimum_size = Vector2(width, 0)
	card.add_child(row)
	var goal: Label = game.heading(game.definitions[evo_id].title.to_upper(), 15, ScrapUI.VIOLET)
	goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(goal)
	var with: Label = game.heading("+ %s %d/%d" % [game.definitions[partner].title.to_upper(), owned, needed], 15, Color.WHITE if owned > 0 else ScrapUI.TEXT_MUTED)
	row.add_child(with)


static func _card_style(accent: Color, active: bool, is_evo: bool) -> ForgeStyle:
	var style := ScrapUI.make_chamfer_style(Color(0.085, 0.098, 0.12, 0.97), accent if active or is_evo else ScrapUI.BORDER_STEEL, 1, 20)
	if active:
		style.start_color = Color(0.105, 0.12, 0.148, 0.99).lerp(accent, 0.07)
		style.line_color = Color(accent.lightened(0.15), 0.85)
		style.line_width = 1.5
		style.accent_length = 90.0
		style.glow = Color(accent, 0.24)
		style.glow_size = 26.0
	return style


# Cards rise into place one after another, each well under a quarter second.
static func _enter(card: Control, index: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	card.modulate.a = 0.0
	var tween := card.create_tween().set_ignore_time_scale(true)
	tween.tween_interval(0.05 * index)
	tween.tween_property(card, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)
