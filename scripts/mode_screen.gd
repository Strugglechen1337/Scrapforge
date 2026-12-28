class_name ModeScreen
extends RefCounted
## Choice of the mission: one picture per kind of run. Leads back to the briefing.

const CARD := Vector2(278, 292)
const PICTURE := 158.0


static func show(game) -> void:
	game.mode = "modes"
	game.clear_ui()
	MutationScreen._backdrop(game)
	var head := ForgeTitle.new("EINSATZART", 54, "steel")
	head.position = Vector2(240, 4)
	head.size = Vector2(800, 64)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)
	var cards: Array[Button] = []
	for i in RunMode.IDS.size():
		var id: String = RunMode.IDS[i]
		var card := _card(game, id)
		var row := i / 4
		var in_row := 4 if row == 0 else RunMode.IDS.size() - 4
		card.position = Vector2(640 - (in_row * 294 - 16) * 0.5 + (i % 4) * 294, 80 + row * 308)
		game.panel.add_child(card)
		ScrapUI.anchor_horizontal(card, 0.5)
		cards.append(card)
	var back: Button = game.button("", game.show_mutations, ScrapUI.CYAN, Vector2(300, 52))
	InputHints.follow(back, "ZURÜCK  [ESC]", "ZURÜCK  [B]", "ZURÜCK")
	back.position = Vector2(490, 706)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	for i in cards.size():
		var low := i >= 4
		cards[i].focus_neighbor_left = cards[posmod(i - 1, cards.size())].get_path()
		cards[i].focus_neighbor_right = cards[(i + 1) % cards.size()].get_path()
		cards[i].focus_neighbor_bottom = back.get_path() if low else cards[mini(i + 4, cards.size() - 1)].get_path()
		cards[i].focus_neighbor_top = cards[i - 4].get_path() if low else back.get_path()
	back.focus_neighbor_top = cards[5].get_path()
	cards[maxi(0, RunMode.IDS.find(game.progress.selected_mode))].grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


static func picture(id: String) -> Texture2D:
	return load("res://assets/ui/mode_%s.webp" % (id if not id.is_empty() else "survive"))


static func _card(game, id: String) -> Button:
	var info := RunMode.info(id)
	var chosen: bool = game.progress.selected_mode == id
	var pick: Button = game.button("", func():
		game.progress.selected_mode = id
		game.progress.save()
		game.show_mutations()
	, ScrapUI.CYAN if chosen else ScrapUI.ORANGE, CARD)
	pick.size = CARD
	pick.set_meta("run_mode", id)
	var photo := TextureRect.new()
	photo.texture = picture(id)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.position = Vector2(5, 5)
	photo.size = Vector2(CARD.x - 10, PICTURE)
	pick.add_child(photo)
	var plate := ColorRect.new()
	plate.color = Color(0.03, 0.04, 0.055, 0.94)
	plate.position = Vector2(5, PICTURE + 5)
	plate.size = Vector2(CARD.x - 10, CARD.y - PICTURE - 13)
	pick.add_child(plate)
	GameHUD._on(pick, info.title, Vector2(18, PICTURE + 10), 26, Color.WHITE)
	var text := GameHUD._on(pick, info.text, Vector2(18, PICTURE + 45), 16, Color("d5dde4"), CARD.x - 36)
	text.add_theme_font_override("font", ScrapUI.font(600, 0))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing", -2)
	text.set_deferred("size", Vector2(CARD.x - 36, 80))
	if chosen:
		MutationScreen._tag(pick, "GEWÄHLT", Vector2(14, 14), ScrapUI.CYAN)
	var wins := int(game.progress.stats.get("mode_" + id, 0))
	if wins > 0:
		var tag := MutationScreen._tag(pick, "%d× GESCHAFFT" % wins, Vector2.ZERO, UpgradeScreen.GAIN)
		tag.position = Vector2(CARD.x - 14 - tag.size.x, 14)
	for node in pick.find_children("*", "Control", true, false):
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pick
