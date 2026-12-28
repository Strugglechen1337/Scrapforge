class_name PartsScreen
extends RefCounted
## The tab BAUTEILE of the hangar: left the five places of the mech, right what fits into the chosen one.


static func places(game, box: VBoxContainer, focus_controls: Array[Control]) -> void:
	var progress: ProgressState = game.progress
	box.add_child(GameMenus.heading("%d VON %d BAUTEILEN" % [progress.parts.size(), MechParts.DEFS.size()], 13, ScrapUI.CYAN))
	for slot: String in MechParts.SLOTS:
		var inside := str(progress.fitted.get(slot, ""))
		var open: bool = game.parts_slot == slot
		var b := GameMenus.button(game, "", func():
			game.parts_slot = slot
			game.show_hangar()
		, ScrapUI.CYAN if open else ScrapUI.ORANGE, Vector2(310, 66))
		GameMenus._mark_selected(b, open)
		b.set_meta("parts_slot", slot)
		var name_label := GameMenus.heading(MechParts.SLOT_TITLES[slot], 13, ScrapUI.CYAN)
		name_label.position = Vector2(80, 10)
		b.add_child(name_label)
		var part := GameMenus.heading(MechParts.DEFS[inside].title if inside != "" else "LEER", 19, _tint(inside) if inside != "" else ScrapUI.TEXT_MUTED)
		part.position = Vector2(80, 28)
		b.add_child(part)
		if inside != "":
			b.add_child(_image(inside, Vector2(14, 5), 56.0))
		box.add_child(b)
		focus_controls.append(b)


static func shelf(game, box: VBoxContainer, focus_controls: Array[Control]) -> void:
	var progress: ProgressState = game.progress
	for id: String in MechParts.of_slot(game.parts_slot):
		var def: Dictionary = MechParts.DEFS[id]
		var owned: bool = id in progress.parts
		var inside: bool = progress.fitted.get(def.slot, "") == id
		var hidden: bool = MechParts.legendary(id) and not owned
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.048, 0.08, 0.92), ScrapUI.CYAN if inside else (MechParts.GOLD if MechParts.legendary(id) else ScrapUI.BORDER_STEEL), 2 if inside else 1, 8))
		box.add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		row.add_child(line)
		var frame := Control.new()
		frame.custom_minimum_size = Vector2(72, 84)
		var image := _image(id, Vector2(0, 6), 72.0)
		if not owned:
			image.modulate = Color(0.0, 0.0, 0.0, 0.8) if hidden else Color(0.45, 0.5, 0.56)
		frame.add_child(image)
		line.add_child(frame)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		line.add_child(info)
		info.add_child(GameMenus.heading(def.title, 17, _tint(id) if owned else Color("b9c4cd")))
		var words := GameMenus.heading("Legendär. Gibt es nur als Beute aus gewonnenen Einsätzen." if hidden else def.desc, 14, ScrapUI.TEXT_MUTED)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(164, 0)
		info.add_child(words)
		var may_buy: bool = not owned and not hidden and progress.scrap >= int(def.price)
		var b := GameMenus.button(game, "AUSBAUEN" if inside else "EINBAUEN" if owned else "BEUTE" if hidden else "%d" % def.price, func():
			if owned:
				progress.fitted[def.slot] = "" if inside else id
			elif not progress.buy_part(id):
				return
			progress.save()
			game.play_sfx(&"upgrade")
			game.show_hangar()
		, ScrapUI.CYAN if owned or may_buy else ScrapUI.BORDER_STEEL, Vector2(94, 48))
		b.disabled = not owned and not may_buy
		b.set_meta("part_id", id)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 14)
		GameMenus._tight(b)
		line.add_child(b)
		focus_controls.append(b)
	var note := GameMenus.heading("Jeder Sieg bringt ein neues Bauteil, eine gewonnene Bergung sogar zwei.", 14, Color("ffc873"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(320, 0)
	box.add_child(note)


static func _tint(id: String) -> Color:
	return MechParts.GOLD if MechParts.legendary(id) else Color.WHITE


static func _image(id: String, at: Vector2, px: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = MechParts.picture(id)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position = at
	image.size = Vector2(px, px)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image
