class_name ArchiveScreen
extends RefCounted
## Everything there is to look up: goals, numbers of all runs, and what the swarm is made of.

const TABS := [["ziele", "ZIELE"], ["statistik", "STATISTIK"], ["bestiarium", "BESTIARIUM"], ["waffen", "WAFFEN"], ["prototypen", "PROTOTYPEN"]]
const CARD := Vector2(220, 176)
const FOES := [
	["KRABBLER", "Kommt im Schwarm und beißt sich fest.", 0],
	["STURM-MECH", "Zäh und langsam. Lass ihn nicht heran.", 0],
	["GESCHÜTZLÄUFER", "Bleibt auf Abstand und feuert auf dich.", 0],
	["STURM-DROHNE", "Schnell und in der Luft. Mauern halten sie nicht auf.", 0],
	["RAMMER", "Zeigt seine Bahn an, dann stürmt er los.", 0],
	["SPRENGLÄUFER", "Zündet, sobald er nahe genug ist.", 0],
	["SCHILDTRÄGER", "Von vorn kaum zu verletzen. Geh außen herum.", 0],
	["TRANSPORTER", "Flieht mit seiner Ladung. Schnapp sie dir.", 0],
	["APOCALYPSE", "Springt und walzt alles nieder.", 1],
	["TITAN-GOLIATH", "Dicke Panzerung und schwere Fäuste.", 1],
	["VOID REAPER", "Seine Railgun trifft quer über den Platz.", 1],
	["HELLBRINGER", "Setzt den Boden in Brand.", 1],
	["IRON SWARM", "Schickt Drohnen aus seinem Hangar.", 1],
]
## The kinds of enemies in the order of FOES.
const KINDS := [0, 1, 2, 4, 6, 7, 8, 9, 3, 5, 10, 11, 12]


static func show(game, tab := "statistik") -> void:
	match tab:
		"ziele":
			goals(game)
		"bestiarium":
			bestiary(game)
		"waffen":
			arsenal(game)
		"prototypen":
			prototypes(game)
		_:
			statistics(game)


## Dark picture, title, the tabs and the way back. Returns the tab that is open.
static func frame(game, open: String) -> Button:
	game.clear_ui()
	MutationScreen._backdrop(game)
	var title := ForgeTitle.new("ARCHIV", 50, "steel")
	title.position = Vector2(60, 8)
	title.size = Vector2(330, 60)
	game.panel.add_child(title)
	ScrapUI.anchor_horizontal(title, 0.5)
	var row := HBoxContainer.new()
	row.position = Vector2(1220 - TABS.size() * 170 + 10, 14)
	row.add_theme_constant_override("separation", 10)
	game.panel.add_child(row)
	ScrapUI.anchor_horizontal(row, 0.5)
	var tabs: Array[Button] = []
	var chosen: Button
	for entry: Array in TABS:
		var pick := GameMenus.button(game, entry[1], func(): show(game, entry[0]), ScrapUI.CYAN if entry[0] == open else ScrapUI.ORANGE, Vector2(160, 50))
		pick.add_theme_font_size_override("font_size", 18)
		GameMenus._mark_selected(pick, entry[0] == open)
		pick.set_meta("tab", entry[0])
		row.add_child(pick)
		tabs.append(pick)
		if entry[0] == open:
			chosen = pick
	var back := GameMenus.button(game, "", game.show_menu, ScrapUI.ORANGE, Vector2(300, 56))
	InputHints.follow(back, "ZURÜCK  [ESC]", "ZURÜCK  [B]", "ZURÜCK")
	back.position = Vector2(490, 722)
	game.panel.add_child(back)
	ScrapUI.anchor_horizontal(back, 0.5)
	GameMenus.wire_horizontal_focus(tabs)
	for pick in tabs:
		pick.focus_neighbor_bottom = back.get_path()
	back.focus_neighbor_top = chosen.get_path()
	chosen.grab_focus()
	if is_instance_valid(game.world_3d):
		game.world_3d.update_view()
	game.queue_redraw()
	return chosen


static func plate(game, at: Vector2, area: Vector2, tint: Color, line := 1) -> Panel:
	var out := Panel.new()
	out.position = at
	out.size = area
	out.add_theme_stylebox_override("panel", ScrapUI.make_chamfer_style(Color(0.03, 0.045, 0.075, 0.94), tint, line, 10))
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.panel.add_child(out)
	ScrapUI.anchor_horizontal(out, 0.5)
	return out


static func goals(game) -> void:
	game.mode = "unlocks"
	game.unlocks_back = "menu"
	frame(game, "ziele")
	var note := GameHUD._on(game.panel, "JEDES ZIEL GIBT DEINEM MECH EIN DAUERHAFTES UPGRADE", Vector2(74, 74), 16, ScrapUI.CYAN)
	ScrapUI.anchor_horizontal(note, 0.5)
	var grid := GameMenus.goal_grid(game)
	grid.position = Vector2(77, 104)
	game.panel.add_child(grid)
	ScrapUI.anchor_horizontal(grid, 0.5)


static func statistics(game) -> void:
	game.mode = "statistics"
	frame(game, "statistik")
	var stats: Dictionary = game.progress.stats
	var played := int(stats.runs_completed)
	var wins := int(stats.wins_0) + int(stats.wins_1) + int(stats.wins_2)
	var endless := int(stats.best_endless)
	# Four large numbers, then everything else in groups.
	var top := [
		["EINSÄTZE", DailyRun.grouped(played), "run", ScrapUI.CYAN], ["SIEGE", DailyRun.grouped(wins), "check", UpgradeScreen.GAIN],
		["ABSCHÜSSE", DailyRun.grouped(int(stats.total_kills)), "skull", ScrapUI.ORANGE], ["BESTE KOMBO", "×%s" % DailyRun.grouped(int(stats.best_combo)), "burst", Color("ffc873")]]
	for i in top.size():
		var card := plate(game, Vector2(60 + i * 294, 88), Vector2(278, 134), top[i][3], 2)
		var glyph := ScrapUI.Glyph.new(top[i][2], top[i][3], 32)
		glyph.position = Vector2(20, 20)
		glyph.size = Vector2(32, 32)
		card.add_child(glyph)
		GameHUD._on(card, top[i][0], Vector2(62, 26), 17, top[i][3])
		GameHUD._on(card, top[i][1], Vector2(20, 60), 50, Color.WHITE)
	var hardest := 2 if int(stats.wins_2) > 0 else 1 if int(stats.wins_1) > 0 else 0 if int(stats.wins_0) > 0 else -1
	var groups := [
		["KAMPF", [["BOSSE BESIEGT", stats.bosses_defeated], ["WAFFEN-EVOLUTIONEN", stats.evolutions_unlocked], ["BOSS-WRACKS ÜBERNOMMEN", stats.wrecks], ["ABSCHÜSSE JE EINSATZ", int(stats.total_kills) / maxi(played, 1)]]],
		["PILOT", [["NOTAUSSTIEGE", stats.ejections], ["FUNDSTÜCKE ÜBERNOMMEN", stats.hulls], ["LEGENDÄRE MECHS", stats.legends], ["MECH-RANG", game.progress.rank]]],
		["BESTLEISTUNG", [["ENDLOSKAMPF", "%02d:%02d" % [endless / 60, endless % 60]], ["SIEGE MIT MUTATION", stats.mutation_wins], ["HÄRTESTER SIEG", Difficulty.LEVELS[hardest].title if hardest >= 0 else "—"], ["ZIELE ERREICHT", "%d / %d" % [game.progress.unlocked_goals.size(), UnlockCatalog.GOAL_IDS.size()]]]],
	]
	for i in groups.size():
		var card := plate(game, Vector2(60 + i * 392, 242), Vector2(376, 300), ScrapUI.BORDER_STEEL)
		GameHUD._on(card, groups[i][0], Vector2(22, 16), 22, ScrapUI.CYAN)
		for k in groups[i][1].size():
			var entry: Array = groups[i][1][k]
			var y: float = 66.0 + k * 56.0
			var line := ColorRect.new()
			line.color = Color(ScrapUI.BORDER_STEEL, 0.35)
			line.position = Vector2(22, y - 8)
			line.size = Vector2(332, 1)
			card.add_child(line)
			GameHUD._on(card, entry[0], Vector2(22, y + 8), 16, Color("c9d3dc"))
			GameHUD._on(card, entry[1] if entry[1] is String else DailyRun.grouped(int(entry[1])), Vector2(204, y), 25, Color.WHITE, 150, HORIZONTAL_ALIGNMENT_RIGHT)
	# What fell most often, as bars.
	var wide := plate(game, Vector2(60, 560), Vector2(1160, 146), ScrapUI.BORDER_STEEL)
	GameHUD._on(wide, "HÄUFIGSTE GEGNER", Vector2(22, 12), 18, ScrapUI.CYAN)
	var order := range(FOES.size())
	order.sort_custom(func(a, b): return felled(game, a) > felled(game, b))
	var most := maxi(felled(game, order[0]), 1)
	for i in 6:
		var foe: int = order[i]
		var at := Vector2(22 + (i % 3) * 380, 46 + (i / 3) * 48)
		var known := felled(game, foe) > 0
		GameHUD._on(wide, FOES[foe][0] if known else "NOCH UNBEKANNT", at, 15, Color.WHITE if known else ScrapUI.TEXT_MUTED)
		GameHUD._on(wide, DailyRun.grouped(felled(game, foe)) if known else "", at + Vector2(206, -2), 17, Color("ffc873"), 146, HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := ForgeBar.new(ScrapUI.ORANGE, Vector2(352, 9))
		bar.position = at + Vector2(0, 25)
		bar.size = Vector2(352, 9)
		bar.max_value = 1.0
		bar.value = float(felled(game, foe)) / most
		bar.shown = bar.value
		bar.ghost = bar.value
		wide.add_child(bar)


## Mastery of every weapon. Pressing one changes its paint.
static func arsenal(game, held := "") -> void:
	game.mode = "arsenal"
	var chosen := frame(game, "waffen")
	var progress: ProgressState = game.progress
	var note := GameHUD._on(game.panel, "SCHADEN MIT EINER WAFFE BRINGT IHR RÄNGE: JE +2 % SCHADEN UND EINE LACKIERUNG  ·  DRÜCKEN WECHSELT SIE", Vector2(74, 74), 16, ScrapUI.CYAN)
	ScrapUI.anchor_horizontal(note, 0.5)
	var back: Button = game.panel.find_children("*", "Button", true, false).filter(func(b): return not b.has_meta("tab"))[0]
	var cards: Array[Button] = []
	for i in WeaponMastery.WEAPONS.size():
		var id: String = WeaponMastery.WEAPONS[i]
		var rank := WeaponMastery.rank(progress, id)
		var paint := WeaponMastery.paint(progress, id)
		var tint: Color = WeaponMastery.RANKS[rank - 1].tint if rank > 0 else ScrapUI.BORDER_STEEL
		var card: Button = game.button("", func():
			if rank > 0:
				WeaponMastery.next_paint(progress, id)
				progress.save()
			arsenal(game, id)
		, tint, Vector2(220, 196))
		card.position = Vector2(60 + (i % 5) * 235, 102 + (i / 5) * 204)
		card.set_meta("weapon", id)
		game.panel.add_child(card)
		ScrapUI.anchor_horizontal(card, 0.5)
		cards.append(card)
		var photo := TextureRect.new()
		photo.texture = ModuleRender.painted(game, id, game.definitions[id], paint)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.position = Vector2(12, 8)
		photo.size = Vector2(196, 104)
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(photo)
		GameHUD._on(card, game.definitions[id].title.to_upper(), Vector2(14, 112), 18, Color.WHITE)
		GameHUD._on(card, WeaponMastery.RANKS[rank - 1].title if rank > 0 else "OHNE RANG", Vector2(14, 136), 15, tint if rank > 0 else ScrapUI.TEXT_MUTED)
		if rank > 0:
			GameHUD._on(card, "LACK: %s" % (WeaponMastery.RANKS[paint - 1].title if paint > 0 else "MECH"), Vector2(96, 138), 13, Color("c9d3dc"), 110, HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := ForgeBar.new(tint if rank > 0 else ScrapUI.ORANGE, Vector2(192, 9))
		bar.position = Vector2(14, 160)
		bar.size = Vector2(192, 9)
		bar.max_value = 1.0
		bar.value = WeaponMastery.way(progress, id)
		bar.shown = bar.value
		bar.ghost = bar.value
		card.add_child(bar)
		var damage := int(progress.mastery.get(id, 0.0))
		GameHUD._on(card, "MEISTER" if rank == WeaponMastery.RANKS.size() else "%s / %s" % [DailyRun.grouped(damage), DailyRun.grouped(WeaponMastery.RANKS[rank].need)], Vector2(14, 171), 13, ScrapUI.TEXT_MUTED, 192, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in cards.size():
		cards[i].focus_neighbor_left = cards[maxi(i - 1, i / 5 * 5)].get_path()
		cards[i].focus_neighbor_right = cards[mini(i + 1, i / 5 * 5 + 4)].get_path()
		cards[i].focus_neighbor_top = chosen.get_path() if i < 5 else cards[i - 5].get_path()
		cards[i].focus_neighbor_bottom = back.get_path() if i >= 10 else cards[i + 5].get_path()
	for tab: Button in game.panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("tab")):
		tab.focus_neighbor_bottom = cards[2].get_path()
	back.focus_neighbor_top = cards[12].get_path()
	(cards[WeaponMastery.WEAPONS.find(held)] if held != "" else chosen).grab_focus()


## Every find there is. What was never on board stays a dark hexagon.
static func prototypes(game) -> void:
	game.mode = "statistics"
	var chosen := frame(game, "prototypen")
	var known: Array[String] = game.progress.finds
	var note := GameHUD._on(game.panel, "ANFÜHRER DES SCHWARMS TRAGEN GOLDENE KISTEN: DARIN WARTET EIN PROTOTYP  ·  ENTDECKT %d / %d" % [known.size(), Prototypes.IDS.size()], Vector2(74, 74), 16, PrototypeIcon.GOLD)
	ScrapUI.anchor_horizontal(note, 0.5)
	for i in Prototypes.IDS.size():
		var id: String = Prototypes.IDS[i]
		var def: Dictionary = Prototypes.DEFS[id]
		var has: bool = id in known
		var card := plate(game, Vector2(60 + (i % 5) * 235, 102 + (i / 5) * 153), Vector2(220, 145), PrototypeIcon.GOLD if has else ScrapUI.BORDER_STEEL, 1)
		card.set_meta("find", id)
		var icon := PrototypeIcon.new(id, 60.0, has)
		icon.position = Vector2(10, 10)
		card.add_child(icon)
		GameHUD._on(card, def.title if has else "UNBEKANNT", Vector2(76, 18), 16, Color.WHITE if has else ScrapUI.TEXT_MUTED, 140)
		GameHUD._on(card, Prototypes.KINDS[def.kind][0], Vector2(76, 40), 13, Prototypes.KINDS[def.kind][1] if has else ScrapUI.TEXT_MUTED, 140)
		var words := GameHUD._on(card, def.text if has else "Noch nicht gefunden.", Vector2(12, 74), 14, Color("c9d3dc") if has else ScrapUI.TEXT_MUTED, 198)
		words.add_theme_font_override("font", ScrapUI.font(600, 0))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_theme_constant_override("line_spacing", 0)
		words.set_deferred("size", Vector2(198, 64))
	chosen.grab_focus()


## How many of this entry of FOES the player has destroyed.
static func felled(game, entry: int) -> int:
	return int(game.progress.stats.get("enemy_%d" % KINDS[entry], 0))


static func bestiary(game) -> void:
	game.mode = "bestiary"
	var chosen := frame(game, "bestiarium")
	var seen := range(FOES.size()).filter(func(i): return felled(game, i) > 0).size()
	for i in FOES.size():
		var boss: bool = FOES[i][2] == 1
		var row: int = i / 5
		var in_row := 5 if row < 2 else FOES.size() - 10
		var count := felled(game, i)
		var tint: Color = ScrapUI.BORDER_STEEL if count == 0 else (RunBanner.RED if boss else ScrapUI.CYAN)
		var at := Vector2(60 + (i % 5) * 235 + (5 - in_row) * 0.0, 84 + row * 208)
		var card := plate(game, at, Vector2(220, 196), tint, 2 if count > 0 else 1)
		var photo := TextureRect.new()
		photo.texture = load("res://assets/ui/foe_%d.webp" % KINDS[i])
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.position = Vector2(4, 4)
		photo.size = Vector2(212, 118)
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Only a dark shape until the first one is down.
		photo.modulate = Color.WHITE if count > 0 else Color(0.10, 0.12, 0.15)
		card.add_child(photo)
		if boss:
			MutationScreen._tag(card, "BOSS", Vector2(12, 12), Color("ff8a72"))
		if count > 0:
			var tag := MutationScreen._tag(card, "%s×" % DailyRun.grouped(count), Vector2.ZERO, Color("ffc873"))
			tag.position = Vector2(208 - tag.size.x, 12)
		GameHUD._on(card, FOES[i][0] if count > 0 else "UNBEKANNT", Vector2(12, 122), 18, Color.WHITE if count > 0 else ScrapUI.TEXT_MUTED)
		var words := GameHUD._on(card, FOES[i][1] if count > 0 else "Zerstöre einen davon, um mehr zu erfahren.", Vector2(12, 145), 14, Color("c9d3dc") if count > 0 else ScrapUI.TEXT_MUTED, 196)
		words.add_theme_font_override("font", ScrapUI.font(600, 0))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_theme_constant_override("line_spacing", -3)
		words.set_deferred("size", Vector2(196, 40))
	var sum := plate(game, Vector2(765, 500), Vector2(455, 196), ScrapUI.BORDER_STEEL)
	GameHUD._on(sum, "ERFASST", Vector2(24, 24), 18, ScrapUI.CYAN)
	GameHUD._on(sum, "%d / %d" % [seen, FOES.size()], Vector2(24, 48), 56, Color.WHITE)
	var hint := GameHUD._on(sum, "Alle Maschinen des Schwarms sind erfasst." if seen == FOES.size() else "Bosse wechseln je nach Arena. Im Boss-Rush triffst du sie alle.", Vector2(24, 126), 17, Color("c9d3dc"), 407)
	hint.add_theme_font_override("font", ScrapUI.font(600, 0))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chosen.grab_focus()
