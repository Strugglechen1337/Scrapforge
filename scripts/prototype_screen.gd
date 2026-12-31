class_name PrototypeScreen
extends RefCounted
## What a golden crate holds: one find out of three, on the same large cards as an upgrade.

const GOLD := PrototypeIcon.GOLD


static func open(game) -> void:
	var finds: Prototypes = game.finds
	if finds.roll().is_empty():
		game.total_scrap += Prototypes.EMPTY_SCRAP
		if not Mutations.has(game, "rust"):
			game.hp = minf(maxf(game.hp, game.max_hp()), game.hp + 40.0)
		RunBanner.say(game, "GOLDKISTE", "+%d Schrott" % Prototypes.EMPTY_SCRAP, GOLD, false, 1.6)
		return
	if game.autoplay:
		finds.take(game, finds.offer[0])
		return
	show(game)


static func show(game) -> void:
	var finds: Prototypes = game.finds
	var box := UpgradeScreen._begin(game, "PROTOTYP!", "WÄHLE DEIN FUNDSTÜCK", "gold", "FUND %d" % (finds.owned.size() + 1))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 42)
	box.add_child(row)
	UpgradeScreen._footer(game)
	if Prototypes.IDS.size() - finds.owned.size() > Prototypes.CHOICES:
		UpgradeScreen._reroll_button(game, false, reroll.bind(game))
	for id: String in finds.offer:
		var card := _card(game, id)
		card.pressed.connect(func():
			game.ui_confirmed.emit(card)
			game.play_sfx(&"upgrade")
			finds.take(game, id)
			game.resume_game()
			RunBanner.say(game, Prototypes.DEFS[id].title, "Wirkt bis zum Ende des Einsatzes", GOLD, false, 1.6))
		row.add_child(card)
		game.upgrade_cards.append(card)
		UpgradeScreen._enter(card, game.upgrade_cards.size() - 1)
	game.wire_horizontal_focus(game.upgrade_cards)
	game.upgrade_cards[0].grab_focus()


static func reroll(game) -> void:
	if game.rerolls <= 0:
		return
	game.rerolls -= 1
	game.play_sfx(&"upgrade")
	game.finds.roll()
	show(game)


static func _card(game, id: String) -> Button:
	var def: Dictionary = Prototypes.DEFS[id]
	var kind: Array = Prototypes.KINDS[def.kind]
	var w := UpgradeScreen.CARD_SIZE.x
	var card := Button.new()
	card.custom_minimum_size = UpgradeScreen.CARD_SIZE
	card.focus_mode = Control.FOCUS_ALL
	card.set_meta("find", id)
	for state in ["normal", "hover", "focus", "pressed"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var frame := UpgradeCardFrame.new(GOLD, true)
	frame.size = UpgradeScreen.CARD_SIZE
	card.add_child(frame)
	var halo := TextureRect.new()
	halo.texture = CombatEffects3D.soft_texture()
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.modulate = Color(GOLD, 0.5)
	halo.position = Vector2(24, 34)
	halo.size = Vector2(w - 48, 236)
	card.add_child(halo)
	var icon := PrototypeIcon.new(id, 172.0)
	icon.position = Vector2(w * 0.5 - 86.0, 62)
	card.add_child(icon)
	GameHUD._on(card, "PROTOTYP", Vector2(0, 7), 18, GOLD.lightened(0.3), w, HORIZONTAL_ALIGNMENT_CENTER)
	GameHUD._on(card, def.title, Vector2(0, 272), 27, Color.WHITE, w, HORIZONTAL_ALIGNMENT_CENTER)
	GameHUD._on(card, kind[0], Vector2(0, 326), 17, kind[1], w, HORIZONTAL_ALIGNMENT_CENTER)
	var line := ColorRect.new()
	line.color = Color(GOLD, 0.35)
	line.position = Vector2(42, 355)
	line.size = Vector2(w - 84, 1)
	card.add_child(line)
	var words := Label.new()
	words.text = def.text
	words.position = Vector2(34, 362)
	words.custom_minimum_size = Vector2(w - 68, 92)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", ScrapUI.font(600, 0))
	words.add_theme_font_size_override("font_size", 20)
	words.add_theme_color_override("font_color", Color("e9edee"))
	card.add_child(words)
	words.set_deferred("size", words.custom_minimum_size)
	if id not in game.progress.finds:
		MutationScreen._tag(card, "NEU", Vector2(28, 52), UpgradeScreen.GAIN)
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
