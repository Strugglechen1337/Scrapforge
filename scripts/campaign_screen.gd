class_name CampaignScreen
extends RefCounted
## The map of the campaign and the briefing below it.

const MAP := Rect2(60, 74, 1160, 420)
const PIN := Vector2(74, 48)


static func show(game, chosen := "") -> void:
	var progress: ProgressState = game.progress
	DailyRun.leave(game)
	game.mode = "campaign"
	game.clear_ui()
	if chosen == "" or not Campaign.open(progress, chosen):
		chosen = Campaign.next(progress)
	game.campaign_pick = chosen
	MutationScreen._backdrop(game)
	var head := ForgeTitle.new("KAMPAGNE", 52, "steel")
	head.position = Vector2(60, 6)
	head.size = Vector2(420, 62)
	game.panel.add_child(head)
	ScrapUI.anchor_horizontal(head, 0.5)
	var count := GameHUD._on(game.panel, "%d VON %d EINSÄTZEN GEWONNEN" % [progress.campaign_done.size(), Campaign.NODES.size()], Vector2(720, 26), 20, UpgradeScreen.GAIN if Campaign.finished(progress) else Color("ffc873"), 500, HORIZONTAL_ALIGNMENT_RIGHT)
	ScrapUI.anchor_horizontal(count, 0.5)

	var map := Panel.new()
	map.position = MAP.position
	map.size = MAP.size
	map.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.02, 0.03, 0.05), ScrapUI.BORDER_STEEL, 2, 10))
	game.panel.add_child(map)
	ScrapUI.anchor_horizontal(map, 0.5)
	var land := ColorRect.new()
	land.position = Vector2(6, 6)
	land.size = MAP.size - Vector2(12, 12)
	land.material = ComicLook.shader_material("world_map", {"wide": MAP.size.x / MAP.size.y})
	land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(land)
	var roads := Roads.new()
	roads.progress = progress
	roads.size = MAP.size
	map.add_child(roads)

	var pins := {}
	for id: String in Campaign.NODES:
		var pin := _pin(game, id, id == chosen)
		map.add_child(pin)
		pins[id] = pin
	_brief(game, chosen)

	var back: Button = game.button("", game.show_menu, ScrapUI.CYAN, Vector2(200, 58))
	InputHints.follow(back, "ZURÜCK  [ESC]", "ZURÜCK  [B]", "ZURÜCK")
	back.position = Vector2(60, 716)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	var hangar: Button = game.button("HANGAR", game.show_hangar, ScrapUI.CYAN, Vector2(200, 58))
	hangar.position = Vector2(276, 716)
	game.panel.add_child(hangar)
	ScrapUI.anchor_horizontal(hangar, 0.5)
	var start: Button = game.button("EINSATZ STARTEN", func(): Campaign.launch(game, chosen), ScrapUI.ORANGE, Vector2(428, 64))
	start.set_meta("start", true)
	start.add_theme_font_size_override("font_size", 28)
	start.add_theme_font_override("font", ScrapUI.font(700, 1))
	start.position = Vector2(792, 712)
	game.panel.add_child(start)
	ScrapUI.anchor_horizontal(start, 0.5)

	# Sticks and arrow keys go to the nearest open mission in that direction, down to the buttons.
	for id: String in pins:
		var pin: Button = pins[id]
		for side: Array in [[Vector2.LEFT, "focus_neighbor_left"], [Vector2.RIGHT, "focus_neighbor_right"], [Vector2.UP, "focus_neighbor_top"], [Vector2.DOWN, "focus_neighbor_bottom"]]:
			var best := ""
			var least := INF
			for other: String in pins:
				var way: Vector2 = (Campaign.NODES[other].at - Campaign.NODES[id].at) * MAP.size
				if other == id or pins[other].disabled or way.normalized().dot(side[0]) < 0.5:
					continue
				var far := way.length() * (2.0 - way.normalized().dot(side[0]))
				if far < least:
					least = far
					best = other
			pin.set(side[1], pins[best].get_path() if best != "" else (start.get_path() if side[0] == Vector2.DOWN else pin.get_path()))
	for b: Button in [back, hangar, start]:
		b.focus_neighbor_top = pins[chosen].get_path()
		b.focus_neighbor_bottom = b.get_path()
	var row: Array[Button] = [back, hangar, start]
	game.wire_horizontal_focus(row)
	start.grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()


static func _pin(game, id: String, chosen: bool) -> Button:
	var progress: ProgressState = game.progress
	var plan := Campaign.node(id)
	var won := Campaign.done(progress, id)
	var open := Campaign.open(progress, id)
	var tint := ScrapUI.CYAN if chosen else UpgradeScreen.GAIN if won else ScrapUI.ORANGE if open else ScrapUI.BORDER_STEEL
	var pin: Button = game.button("", func():
		show(game, id)
		var again: Array = game.panel.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("node", "") == id)
		if not again.is_empty():
			again[0].grab_focus()
	, tint, PIN)
	pin.size = PIN
	pin.position = plan.at * MAP.size - PIN * 0.5
	pin.position = pin.position.clamp(Vector2(12, 12), MAP.size - PIN - Vector2(12, 30))
	pin.disabled = not open
	pin.set_meta("node", id)
	GameMenus._mark_selected(pin, chosen)
	var photo := TextureRect.new()
	photo.texture = load("res://assets/ui/arena_%s.webp" % plan.arena)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.position = Vector2(5, 5)
	photo.size = PIN - Vector2(10, 10)
	photo.modulate = Color.WHITE if open else Color(0.22, 0.24, 0.28)
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(photo)
	if won or not open or plan.has("legend"):
		var word := Label.new()
		word.text = "✓" if won else "" if open else "?"
		word.add_theme_font_size_override("font_size", 26)
		word.add_theme_color_override("font_color", UpgradeScreen.GAIN if won else Color("8b97a2"))
		word.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04))
		word.add_theme_constant_override("outline_size", 8)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.size = PIN
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin.add_child(word)
	var tag := GameHUD._on(pin, plan.title if open else "???", Vector2(PIN.x * 0.5 - 100, PIN.y - 1), 13, tint if open else Color("6c7780"), 200, HORIZONTAL_ALIGNMENT_CENTER)
	tag.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04))
	tag.add_theme_constant_override("outline_size", 6)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pin


static func _brief(game, id: String) -> void:
	var plan := Campaign.node(id)
	var won := Campaign.done(game.progress, id)
	var who: Array = Campaign.WHO[plan.text[0]]
	var plate := Panel.new()
	plate.position = Vector2(60, 506)
	plate.size = Vector2(1160, 190)
	plate.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.045, 0.075, 0.95), who[1], 2, 10))
	game.panel.add_child(plate)
	ScrapUI.anchor_horizontal(plate, 0.5)
	var face := TextureRect.new()
	face.texture = RadioPlate.face(plan.text[0])
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.position = Vector2(14, 14)
	face.size = Vector2(162, 162)
	plate.add_child(face)
	GameHUD._on(plate, who[0], Vector2(196, 12), 16, who[1])
	GameHUD._on(plate, plan.title, Vector2(196, 32), 30, Color.WHITE)
	var words := GameHUD._on(plate, plan.won[1] if won and plan.won[0] == plan.text[0] else plan.text[1], Vector2(196, 74), 19, Color("d9e1e7"), 540)
	words.add_theme_font_override("font", ScrapUI.font(600, 0))
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.set_deferred("size", Vector2(540, 108))
	var mode: String = "ENDKAMPF" if plan.mode == "finale" else RunMode.info(plan.mode).title
	var pay := "%d Schrott" % plan.pay
	if plan.get("legend", false):
		pay += "  ·  legendäres Bauteil"
	elif plan.get("part", false):
		pay += "  ·  Bauteil"
	var y := 16.0
	for entry: Array in [["ORT", ArenaCatalog.get_def(plan.arena).title, Color.WHITE], ["AUFTRAG", mode, Color.WHITE], ["HÄRTE", Difficulty.LEVELS[plan.hard].title, ScrapUI.ORANGE if plan.hard > 0 else Color.WHITE],
			["BELOHNUNG", "Schon abgeholt" if won else pay, UpgradeScreen.GAIN if won else Color("ffc873")]]:
		GameHUD._on(plate, entry[0], Vector2(764, y + 4), 14, ScrapUI.TEXT_MUTED)
		GameHUD._on(plate, entry[1], Vector2(872, y), 18, entry[2], 280)
		y += 40.0


## Lines from mission to mission, drawn below the pins.
class Roads:
	extends Control
	var progress: ProgressState

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for id: String in Campaign.NODES:
			var plan := Campaign.node(id)
			for before: String in plan.needs:
				var from: Vector2 = Campaign.NODES[before].at * size
				var to: Vector2 = plan.at * size
				var gone := before in progress.campaign_done
				draw_line(from, to, Color(0.02, 0.03, 0.04, 0.8), 8.0, true)
				if gone:
					draw_line(from, to, Color("57d16a") if id in progress.campaign_done else Color("ffb347"), 3.5, true)
				else:
					draw_dashed_line(from, to, Color("5b6670"), 2.5, 9.0)
