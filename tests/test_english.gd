extends SceneTree
## Goes through the game in English and looks for German that is left over.

var game
var german := {}
var word := RegEx.create_from_string("[A-Za-zÄÖÜäöüß]{3,}")
var left := {}


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	_translator()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	TranslationServer.set_locale("en")
	_words()
	game.progress.finds.assign(Prototypes.IDS)
	game.progress.stats["runs_completed"] = 9
	for kind in 14:
		game.progress.stats["enemy_%d" % kind] = 1
	game.show_menu()
	await look("Menü")
	game.show_settings()
	await look("Einstellungen")
	game.show_credits()
	await look("")
	for tab in ["mech", "pilot", "lab", "parts"]:
		game.hangar_tab = tab
		game.show_hangar()
		await look("Hangar " + tab)
	for tab in ["ziele", "statistik", "bestiarium", "waffen", "prototypen"]:
		ArchiveScreen.show(game, tab)
		await look("Archiv " + tab)
	game.show_campaign()
	await look("Kampagne")
	game.show_mutations()
	await look("Mutationen")
	ModeScreen.show(game)
	await look("Einsatzart")
	DailyScreen.show(game)
	await look("Tageseinsatz")
	DailyScreen.show(game, true)
	await look("Wocheneinsatz")
	game.start_game()
	game.boss_at = 9999.0
	for id in ["minigun", "rocket", "turret", "shield", "radar"]:
		game.state.upgrade(id)
	game.enemies.append(Champions.make(game, "warden", game.player + Vector2(300, 0)))
	await look("Einsatz")
	for id in ["shard", "heart", "wind"]:
		game.finds.take(game, id)
	for cards in [["minigun", "laser", "rocket"], ["shield", "sensor", "mortar"], ["tesla", "cryo", "radar"]]:
		UpgradeScreen.choose(game, true, cards)
		await look("Karten")
	game.resume_game()
	game.open_golden()
	await look("Prototyp")
	game.resume_game()
	game.open_crate()
	await look("Kiste")
	game.show_pause()
	await look("Pause")
	game.show_end(true)
	await look("Sieg")
	game.show_end(false)
	await look("Niederlage")
	TranslationServer.set_locale("de")
	for text in left:
		print("NOCH DEUTSCH (%s): %s" % [left[text], text])
	assert(left.is_empty())
	print("OK")
	quit(0 if left.is_empty() else 1)


## Assembled texts, and nothing of it while the game speaks German.
func _translator() -> void:
	English.install()
	TranslationServer.set_locale("en")
	for pair in [
		["WELLE 3 VON 6", "WAVE 3 OF 6"],
		["Minigun", "Minigun"],
		["RAKETENWERFER", "ROCKET LAUNCHER"],
		["ENDLOS  ·  BOSS IN 12 S", "ENDLESS  ·  BOSS IN 12 S"],
		["KOMBO: NAPALM", "COMBO: NAPALM"],
		["+ KÜHLUNG 0/3", "+ COOLING 0/3"],
		["BRING DIE BEINE ZUM MONTAGESTAND", "BRING THE LEGS TO THE ASSEMBLY STAND"],
		["DAUERHAFT: +4 % Tempo", "PERMANENT: +4 % speed"],
		["13,7 m", "13.7 m"],
		["Boss: TITAN-GOLIATH.  Versuche: 3.  Belohnung schon abgeholt.", "Boss: TITAN GOLIATH.  Attempts: 3.  Reward already claimed."],
	]:
		assert(English.say(pair[0]) == pair[1], "%s -> %s" % [pair[0], English.say(pair[0])])
	TranslationServer.set_locale("de")
	assert(English.say("WELLE 3 VON 6") == "WELLE 3 VON 6")
	assert(English.say("RAKETENWERFER") == "RAKETENWERFER")
	# The same holes in the same order, or a number lands in the wrong place.
	var hole := RegEx.create_from_string("%[-+0-9.]*[sd]")
	for text: String in EnglishText.TEXT:
		var a := hole.search_all(text).map(func(m): return m.get_string())
		var b := hole.search_all(EnglishText.TEXT[text]).map(func(m): return m.get_string())
		assert(a == b, text)


## German is every word that only the German side uses.
func _words() -> void:
	var english := {}
	for text: String in EnglishText.TEXT.values():
		for found in word.search_all(text):
			english[found.get_string().to_lower()] = true
	for text: String in EnglishText.TEXT:
		for found in word.search_all(text):
			var low := found.get_string().to_lower()
			if not english.has(low):
				german[low] = true


func look(where: String) -> void:
	await process_frame
	await process_frame
	if where == "":
		return
	for node in game.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree() or not ("text" in node) or node is LineEdit:
			continue
		var said: String = node.atr(node.text)
		if said.contains("SPRACHE:"):
			continue
		for found in word.search_all(said):
			if german.has(found.get_string().to_lower()) or RegEx.create_from_string("[ÄÖÜäöüß]").search(found.get_string()):
				left[said] = where
				break
