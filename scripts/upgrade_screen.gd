class_name UpgradeScreen
extends RefCounted

const CARD_SIZE := Vector2(336, 492)
const REROLLS := 2
const BANISHES := 2
const GAIN := Color("7be06a")


static func rerolls(progress: ProgressState) -> int:
	return REROLLS + int(progress.perk("rerolls")) + progress.level("reserve")


static func choose(game, force_show := false, keep_cards: Array = []) -> void:
	if game.autoplay and not force_show:
		var auto_candidates: Array = game.pilot.pool(game).filter(func(id): return game.state.can_upgrade(id) and not (game.state.level("swarm") > 0 and id in ["rocket", "radar"]))
		if not auto_candidates.is_empty():
			game.state.upgrade(auto_candidates.pick_random())
			game.play_sfx(&"upgrade")
		return
	var candidates: Array = game.pilot.pool(game).filter(func(id): return game.state.can_upgrade(id))
	if not keep_cards.is_empty():
		var kept := keep_cards.filter(func(id): return id in candidates or UpgradeState.EVOLUTIONS.has(id))
		if not kept.is_empty():
			candidates = kept + candidates.filter(func(id): return id not in kept)
	else:
		if not force_show:
			candidates = _draw_order(game.state, candidates, DailyRun.card_dice(game))
		for evo_id in game.state.available_evolutions():
			candidates.push_front(evo_id)
	if candidates.is_empty():
		game.banishing = false
		game.resume_game()
		return

	var shown_ids: Array = candidates.slice(0, 3)
	if keep_cards.is_empty():
		game.finds.lucky = []
		if not force_show:
			game.finds.roll_lucky(game.state, shown_ids)
	var subtitle := "WÄHLE EINE KARTE ZUM SPERREN" if game.banishing else "WÄHLE DEIN UPGRADE"
	var root_box := _begin(game, "SPERREN!" if game.banishing else "AUFSTIEG!", subtitle, "gold", "STUFE %d" % game.level)
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 42)
	root_box.add_child(cards_row)
	_footer(game)
	if candidates.size() > 3:
		_reroll_button(game, force_show)
		_banish_button(game, force_show, shown_ids)

	for id: String in shown_ids:
		var card := _card(game, id, CARD_SIZE)
		card.pressed.connect(func():
			game.ui_confirmed.emit(card)
			if game.banishing and not UpgradeState.EVOLUTIONS.has(id):
				banish_card(game, id, force_show)
				return
			game.banishing = false
			game.play_sfx(&"upgrade")
			if UpgradeState.EVOLUTIONS.has(id):
				game.state.evolve_id(id)
			else:
				var before: float = game.max_hp()
				game.state.upgrade(id)
				if id in game.finds.lucky:
					game.state.upgrade(id)
				# A thicker hull arrives in one piece.
				game.hp += maxf(0.0, game.max_hp() - before)
			game.resume_game()
		)
		cards_row.add_child(card)
		game.upgrade_cards.append(card)
		_enter(card, game.upgrade_cards.size() - 1)

	game.wire_horizontal_focus(game.upgrade_cards)
	if not game.upgrade_cards.is_empty():
		game.upgrade_cards[0].grab_focus()


## Random order in which parts of a build already started come up more often. With twenty-six
## modules and three cards a build would otherwise rarely come together before the boss.
static func _draw_order(state: UpgradeState, candidates: Array, dice: RandomNumberGenerator) -> Array:
	var keys := {}
	for id: String in candidates:
		keys[id] = pow(dice.randf(), 1.0 / draw_weight(state, id))
	var order := candidates.duplicate()
	order.sort_custom(func(a, b): return keys[a] > keys[b])
	return order


static func draw_weight(state: UpgradeState, id: String) -> float:
	if state.level(id) > 0:
		return 3.4
	for evo_id: String in UpgradeState.EVOLUTIONS:
		var recipe: Dictionary = UpgradeState.EVOLUTIONS[evo_id]
		if recipe["support"] == id and state.level(recipe["weapon"]) > 0:
			return 2.6
	# The other half of a combo.
	return 1.7 if not WeaponCombos.opened_by(state, id).is_empty() else 1.0


## Draws one card and the title behind the start cover. Letters are painted when they are first needed,
## and with the first level-up that would be all of them at once.
static func rehearse(game) -> Control:
	var stage := Control.new()
	stage.theme = ScrapUI.get_theme()
	game.add_child(stage)
	for look in ["AUFSTIEG!", "EVOLUTION!"]:
		stage.add_child(ForgeTitle.new(look, 92, "gold"))
	for i in 3:
		var card := _card(game, ["minigun", "rocket", "armor"][i], CARD_SIZE)
		card.position.x = i * 380.0
		card.focus_mode = Control.FOCUS_NONE
		stage.add_child(card)
	for px in [13, 14, 15, 16, 17, 18, 19, 20, 22, 24, 27, 30]:
		var letters := GameMenus.heading("ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜabcdefghijklmnopqrstuvwxyzäöüß0123456789+-%.,:·/", px, Color.WHITE)
		letters.position.y = px * 20.0
		letters.add_theme_font_override("font", ScrapUI.font(700, 0))
		stage.add_child(letters)
	return stage


static func open_crate(game) -> void:
	var avail: Array[String] = game.state.available_evolutions()
	if avail.is_empty():
		_crate_part(game)
		game.total_scrap += 15
		if not Mutations.has(game, "rust"):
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
	var root_box := _begin(game, "EVOLUTION!", "%s  +  %s" % [w_title, s_title], "violet")
	_footer(game)
	var center := CenterContainer.new()
	root_box.add_child(center)
	var card := _card(game, evo_id, Vector2(370, 492))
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


## A crate without an evolution improves one part that is already mounted.
static func _crate_part(game) -> void:
	var parts: Array = game.state.levels.keys().filter(func(id): return game.state.level(id) > 0 and game.state.can_upgrade(id) and not UpgradeState.EVOLUTIONS.has(id))
	if parts.is_empty():
		return
	var id: String = parts[game.finds.rng.randi() % parts.size()]
	var before: float = game.max_hp()
	game.state.upgrade(id)
	game.hp += maxf(0.0, game.max_hp() - before)
	if not game.autoplay:
		game.play_sfx(&"upgrade")
		RunBanner.say(game, game.definitions[id].title.to_upper(), "Aus der Kiste: Level %d  ·  +15 Schrott" % game.state.level(id), ScrapUI.CYAN, false, 1.7)


static func _begin(game, title: String, subtitle: String, look: String, badge := "") -> VBoxContainer:
	if game.mode == "playing" and not game.autoplay:
		game.wait_for_hands(0.3)
	game.mode = "upgrade"
	game.clear_ui()
	game.upgrade_cards.clear()
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.016, 0.024, 0.66)
	game.panel.add_child(shade)
	ScrapUI.cover(shade)
	var head := ForgeTitle.new(title, 92, look)
	head.position = Vector2(240, 26)
	head.size = Vector2(800, 104)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)
	# Banner: a bracket line below the title, the plate with the task and the level.
	var banner := HudParts.Plates.new()
	banner.position = Vector2(340, 84)
	banner.size = Vector2(600, 100)
	game.panel.add_child(banner)
	ScrapUI.anchor_horizontal(banner, 0.5)
	var face := ScrapUI.font(700, 0)
	var half := maxf(140.0, face.get_string_size(English.say(subtitle), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5 + 30.0)
	var shift := -50.0 if not badge.is_empty() else 0.0
	var mid := 300.0 + shift
	var steel := Color("5f7c88")
	banner.add(HudParts.points([0, 4, 26, 48, 574, 48, 600, 4, 580, 53, 20, 53]), 1.0, Color(0, 0, 0, 0), {"steel": steel, "top": steel, "low": steel})
	if not badge.is_empty():
		banner.add(HudParts.points([mid + half + 6, 56, mid + half + 128, 56, mid + half + 110, 88, mid + half - 12, 88]), 2.0, Color(ScrapUI.CYAN, 0.7), {"steel": Color("3fb5cc"), "top": Color(0.05, 0.30, 0.37), "low": Color(0.03, 0.17, 0.23), "glow": Color(ScrapUI.CYAN, 0.30)})
	banner.add(HudParts.points([mid - half, 50, mid + half, 50, mid + half - 22, 90, mid - half + 22, 90]), 3.0, Color(0, 0, 0, 0), {"steel": steel})
	var task := GameHUD._on(banner, subtitle, Vector2(mid - half, 54), 24, Color("e9eeee"), half * 2.0, HORIZONTAL_ALIGNMENT_CENTER)
	task.clip_text = false
	if not badge.is_empty():
		GameHUD._on(banner, badge, Vector2(mid + half, 58), 19, Color("d9f8ff"), 116, HORIZONTAL_ALIGNMENT_CENTER)
	var root_box := VBoxContainer.new()
	root_box.position = Vector2(60, 206)
	root_box.custom_minimum_size = Vector2(1160, CARD_SIZE.y)
	game.panel.add_child(root_box)
	ScrapUI.anchor_horizontal(root_box, 0.5)
	return root_box


static func _footer(game) -> void:
	var bar := HudParts.Plates.new()
	bar.position = Vector2(410, 758)
	bar.size = Vector2(460, 60)
	game.panel.add_child(bar)
	ScrapUI.anchor_horizontal(bar, 0.5)
	bar.add(HudParts.points([-26, 24, 0, 0, 460, 0, 486, 24, 506, 60, -46, 60]), 3.0, Color(0, 0, 0, 0), {"steel": Color("565f57")})
	bar.add(HudParts.points([24, -2, 436, -2, 462, 60, -2, 60]), 3.0)
	InputHints.follow(GameHUD._on(bar, "", Vector2(0, 9), 19, Color("d3dbe0"), 460, HORIZONTAL_ALIGNMENT_CENTER), "KLICKEN  ODER  [ENTER]", "[A]  AUSWÄHLEN", "TIPPE AUF EINE KARTE")


## Twice per run the three cards can be thrown back.
static func _reroll_button(game, force_show: bool, action := Callable()) -> void:
	var words := "      NEU WÜRFELN (%d/%d)" % [game.rerolls, rerolls(game.progress)]
	var button: Button = game.button(words, action if action.is_valid() else reroll.bind(game, force_show), ScrapUI.CYAN, Vector2(252, 50))
	InputHints.follow(button, words + "  [R]", words + "  [Y]", words)
	button.set_meta("reroll", true)
	button.add_theme_font_size_override("font_size", 16)
	button.disabled = game.rerolls <= 0
	button.position = Vector2(1008, 736)
	game.panel.add_child(button)
	ScrapUI.anchor_horizontal(button, 1.0)
	var dice := ScrapUI.Glyph.new("dice", Color("e6edf0") if game.rerolls > 0 else Color("5d666e"), 24)
	dice.position = Vector2(16, 13)
	dice.size = Vector2(24, 24)
	button.add_child(dice)
	var shortcut := Shortcut.new()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	shortcut.events = [key, pad]
	button.shortcut = shortcut
	button.shortcut_in_tooltip = false


static func reroll(game, force_show := false) -> void:
	if game.rerolls <= 0:
		return
	game.banishing = false
	game.rerolls -= 1
	game.play_sfx(&"upgrade")
	choose(game, force_show)


## Lets the player permanently banish unwanted modules from the current run's pool.
static func _banish_button(game, force_show: bool, shown_ids: Array) -> void:
	var words := "ABBRECHEN" if game.banishing else "SPERREN (%d/%d)" % [game.banishes, BANISHES]
	var accent: Color = ScrapUI.DANGER if game.banishing else ScrapUI.ORANGE
	var button: Button = game.button(words, func():
		if game.banishes <= 0 and not game.banishing:
			return
		game.banishing = not game.banishing
		choose(game, force_show, shown_ids)
	, accent, Vector2(240, 50))
	InputHints.follow(button, words + "  [X]", words + "  [LB]", words)
	button.set_meta("banish", true)
	button.add_theme_font_size_override("font_size", 16)
	button.disabled = game.banishes <= 0 and not game.banishing
	button.position = Vector2(20, 736)
	game.panel.add_child(button)
	ScrapUI.anchor_horizontal(button, 0.0)
	var shortcut := Shortcut.new()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_X
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	shortcut.events = [key, pad]
	button.shortcut = shortcut
	button.shortcut_in_tooltip = false


static func banish_card(game, id: String, force_show := false) -> void:
	if game.banishes <= 0 or not game.state.banish(id):
		game.banishing = false
		return
	game.banishes -= 1
	game.banishing = false
	game.play_sfx(&"menu_confirm")
	choose(game, force_show)


static func _card(game, id: String, card_size: Vector2) -> Button:
	var definition: UpgradeDefinition = game.definitions[id]
	var is_evo: bool = UpgradeState.EVOLUTIONS.has(id)
	var level: int = game.state.level(id)
	var weapon: bool = ModuleStats.INTERVALS.has(id) or id in WeaponMastery.WEAPONS
	# A stroke of luck: this card brings two levels at once.
	var lucky: bool = not is_evo and level <= 3 and id in game.finds.lucky
	var next := level + (2 if lucky else 1)
	var last := not is_evo and next == 5
	var accent: Color = ScrapUI.VIOLET if is_evo else PrototypeIcon.GOLD if lucky else (ScrapUI.ORANGE if weapon or last else ScrapUI.CYAN)
	var kind := "SELTENE EVOLUTION" if is_evo else "GLÜCKSTREFFER" if lucky else ("MEISTERSTUFE" if last else ("WAFFE" if weapon else "AUSRÜSTUNG"))
	var card := Button.new()
	card.custom_minimum_size = card_size
	card.focus_mode = Control.FOCUS_ALL
	card.text = ""
	card.set_meta("upgrade_id", id)
	for state in ["normal", "hover", "focus", "pressed"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var w := card_size.x
	var frame := UpgradeCardFrame.new(accent, is_evo or last or lucky)
	frame.size = card_size
	card.add_child(frame)

	# The real part in front of a coloured light.
	var halo := TextureRect.new()
	halo.texture = CombatEffects3D.soft_texture()
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.modulate = Color(accent, 0.46)
	halo.position = Vector2(30, 40)
	halo.size = Vector2(w - 60, 220)
	card.add_child(halo)
	var icon := ScrapUI.ModuleIcon.new(id, false)
	icon.custom_minimum_size = Vector2(w - 50, 216)
	icon.position = Vector2(25, 44)
	icon.size = icon.custom_minimum_size
	card.add_child(icon)

	GameHUD._on(card, kind, Vector2(0, 7), 18, accent.lightened(0.35), w, HORIZONTAL_ALIGNMENT_CENTER)
	var name_text := definition.title.to_upper()
	var px := 27
	while px > 17 and ScrapUI.font(700, 0).get_string_size(English.say(name_text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w - 74:
		px -= 1
	GameHUD._on(card, name_text, Vector2(0, 289 - px * 0.62), px, Color.WHITE, w, HORIZONTAL_ALIGNMENT_CENTER)

	var rank := HBoxContainer.new()
	rank.alignment = BoxContainer.ALIGNMENT_CENTER
	rank.add_theme_constant_override("separation", 10)
	rank.position = Vector2(34, 324)
	rank.custom_minimum_size = Vector2(w - 68, 24)
	card.add_child(rank)
	rank.add_child(game.heading("LEVEL %d" % (5 if is_evo else next), 17, accent.lightened(0.45)))
	var pips := ScrapUI.LevelPips.new(5 if is_evo else next, 0, accent.lightened(0.15), Vector2(148, 17))
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank.add_child(pips)
	if is_evo or level == 0 or last:
		rank.add_child(game.heading("NEU" if level == 0 and not is_evo else "MAX", 17, accent.lightened(0.45)))
	var line := ColorRect.new()
	line.color = Color(accent.lightened(0.2), 0.35)
	line.position = Vector2(42, 355)
	line.size = Vector2(w - 84, 1)
	card.add_child(line)

	var info := VBoxContainer.new()
	info.position = Vector2(30, 360)
	info.custom_minimum_size = Vector2(w - 60, 70)
	info.add_theme_constant_override("separation", 0)
	card.add_child(info)
	_add_stats(game, info, id, level, definition.description, next)
	if lucky:
		card.set_meta("lucky", true)
		MutationScreen._tag(card, "+2 STUFEN", Vector2(28, 50), PrototypeIcon.GOLD)
	if not is_evo:
		_add_evolution(game, card, id)
		_add_combo(game, card, id)
	for node in card.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	card.focus_entered.connect(func():
		frame.set_lit(true)
		ScrapUI.glide(card, 1.035))
	card.focus_exited.connect(func():
		frame.set_lit(false)
		ScrapUI.glide(card, 1.0))
	card.mouse_entered.connect(func(): card.grab_focus())
	return card


## One centred line per effect with the numbers the simulation really uses, improvements in green.
static func _add_stats(game, info: VBoxContainer, id: String, level: int, about: String, next: int) -> void:
	var definition: UpgradeDefinition = game.definitions[id]
	var speed: float = ChassisCatalog.base_speed(game.progress.body())
	var scale: float = game.progress.damage_multiplier()
	var before := ModuleStats.rows(id, level, definition, speed, scale)
	var after := ModuleStats.rows(id, next, definition, speed, scale)
	var rows := 0
	for changed: bool in [true, false]:
		for label: String in after:
			var old: String = before.get(label, "")
			if (old != after[label]) != changed or rows >= 4:
				continue
			rows += 1
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 7)
			info.add_child(row)
			if changed and not old.is_empty():
				row.add_child(game.heading(old + "  »", 16, ScrapUI.TEXT_MUTED))
			row.add_child(game.heading(after[label], 19, GAIN if changed else Color("e4e9ea")))
			row.add_child(game.heading(label.to_upper(), 17, Color("e4e9ea")))
	if rows <= 2:
		var body := Label.new()
		body.text = about
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.max_lines_visible = 2 if rows == 2 else 3
		body.custom_minimum_size = Vector2(info.custom_minimum_size.x, 0)
		body.add_theme_font_override("font", ScrapUI.font(500, 0))
		body.add_theme_font_size_override("font_size", 17)
		body.add_theme_color_override("font_color", Color("c3cdd3"))
		info.add_child(body)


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
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.position = Vector2(20, card.custom_minimum_size.y - 50)
	row.custom_minimum_size = Vector2(card.custom_minimum_size.x - 40, 0)
	card.add_child(row)
	row.add_child(game.heading(game.definitions[evo_id].title.to_upper(), 15, ScrapUI.VIOLET.lightened(0.3)))
	row.add_child(game.heading("+ %s %d/%d" % [game.definitions[partner].title.to_upper(), owned, needed], 15, Color.WHITE if owned > 0 else Color("a9b4bb")))


## Across the picture: this part completes a combo with a weapon that is already mounted.
static func _add_combo(game, card: Button, id: String) -> void:
	var combo := WeaponCombos.opened_by(game.state, id)
	if combo.is_empty():
		return
	card.set_meta("combo", combo)
	var w := card.custom_minimum_size.x
	var tint := ScrapUI.VIOLET
	var plate := HudParts.Plates.new()
	plate.position = Vector2(18, 210)
	plate.size = Vector2(w - 36, 50)
	card.add_child(plate)
	plate.add(HudParts.points([10, 0, w - 46, 0, w - 36, 25, w - 46, 50, 10, 50, 0, 25]), 2.5, Color(tint, 0.8), {"steel": tint.darkened(0.2), "top": Color(0.23, 0.10, 0.32), "low": Color(0.12, 0.05, 0.18), "glow": Color(tint, 0.35)})
	var partner := WeaponCombos.partner_of(game.state, combo, id)
	GameHUD._on(plate, "KOMBO MIT %s" % game.definitions[partner].title.to_upper(), Vector2(0, 3), 16, Color("f0d5ff"), w - 36, HORIZONTAL_ALIGNMENT_CENTER)
	var line := GameHUD._on(plate, WeaponCombos.DEFS[combo].text, Vector2(0, 25), 14, Color.WHITE, w - 36, HORIZONTAL_ALIGNMENT_CENTER)
	line.add_theme_font_override("font", ScrapUI.font(600, 0))


# Cards rise into place one after another, each well under a quarter second.
static func _enter(card: Control, index: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	card.modulate.a = 0.0
	var tween := card.create_tween().set_ignore_time_scale(true)
	tween.tween_interval(0.05 * index)
	tween.tween_property(card, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)
