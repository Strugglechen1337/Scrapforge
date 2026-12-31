class_name English
extends Translation
## The game speaks German; this turns what it says into English. Labels and buttons ask by themselves,
## whatever is drawn by hand goes through `say`. Many texts are put together from pieces and numbers
## ("WELLE 3 VON 6  ·  PAUSE"), so if the whole is not known, its pieces are looked up one by one.

const KEEP := 1500
const ARTICLES := ["DIE ", "DEN ", "DAS ", "DER "]

var plain := {}
## Texts with placeholders: [pattern, English, how much of it is fixed].
var shapes: Array = []
## Texts another one is hung onto, such as "BESTWERT: ".
var heads := {}
var cache := {}
var gap := RegEx.create_from_string("\\s*·\\s*|\\n|\\s{2,}")
var letter := RegEx.create_from_string("\\p{L}")
var frame := RegEx.create_from_string("^([^\\p{L}]*)(.*?)([^\\p{L}]*)$")
var figure := RegEx.create_from_string("(\\d),(\\d)")
var hole := RegEx.create_from_string("%[-+0-9.]*[sd]")

static var _here: English


static func install() -> void:
	if _here == null:
		_here = English.new()
		_here.locale = "en"
		TranslationServer.add_translation(_here)


## The engine keeps translations until after scripts are gone; one written in script has to leave before.
static func remove() -> void:
	if _here:
		TranslationServer.remove_translation(_here)
		_here = null


## For text that is drawn or measured by hand.
static func say(text: String) -> String:
	return TranslationServer.translate(text)


func _get_message(message: StringName, _context: StringName) -> StringName:
	var text := String(message)
	if cache.has(text):
		return cache[text]
	if plain.is_empty():
		_learn()
	if cache.size() > KEEP:
		cache.clear()
	var out := _whole(text)
	cache[text] = StringName(out)
	return cache[text]


func _learn() -> void:
	for german: String in EnglishText.TEXT:
		var english: String = EnglishText.TEXT[german]
		_add(german, english)
		var ours := _pieces(german)
		var theirs := _pieces(english)
		if ours.size() > 1 and ours.size() == theirs.size():
			for i in ours.size():
				if letter.search(ours[i]) and not plain.has(ours[i].to_lower()):
					_add(ours[i], theirs[i])
	shapes.sort_custom(func(a: Array, b: Array): return a[2] > b[2])


func _add(german: String, english: String) -> void:
	if hole.search(german):
		var fixed := hole.sub(german, "", true).replace("%%", "%")
		if letter.search(fixed) == null:
			return
		var pattern := ""
		var at := 0
		for found in hole.search_all(german):
			pattern += _literal(german.substr(at, found.get_start() - at))
			# A second text right behind the first may be empty, so the first takes it all.
			var close := not pattern.is_empty() and pattern.ends_with(")") and found.get_start() == at
			pattern += "([-+]?\\d+)" if not found.get_string().ends_with("s") else "(.*)" if close else "(.+)"
			at = found.get_end()
		pattern += _literal(german.substr(at))
		shapes.append([RegEx.create_from_string("(?i)^" + pattern + "$"), english, fixed.length()])
		return
	german = german.replace("%%", "%")
	english = english.replace("%%", "%")
	plain[german.to_lower()] = english
	if german.ends_with(" "):
		heads[german.strip_edges().to_lower()] = english.strip_edges()


static func _literal(text: String) -> String:
	var out := ""
	for c in text.replace("%%", "%"):
		out += "\\" + c if c in "\\^$.|?*+()[]{}/" else c
	return out


func _pieces(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var at := 0
	for found in gap.search_all(text):
		out.append(text.substr(at, found.get_start() - at))
		at = found.get_end()
	out.append(text.substr(at))
	return out


## Empty if nothing in it is known.
func _whole(text: String) -> String:
	if letter.search(text) == null or not text.contains(" ") and text.length() < 2:
		return figure.sub(text, "$1.$2", true) if figure.search(text) else ""
	var known := _known(text)
	if known != "":
		return known
	var out := ""
	var at := 0
	var any := false
	for found in gap.search_all(text):
		var piece := text.substr(at, found.get_start() - at)
		var turned := _piece(piece)
		any = any or turned != ""
		out += (turned if turned != "" else piece) + found.get_string()
		at = found.get_end()
	var rest := text.substr(at)
	var last := _piece(rest)
	if last == "" and not any:
		return ""
	return out + (last if last != "" else rest)


func _known(text: String) -> String:
	var low := text.to_lower()
	if not plain.has(low):
		return ""
	var english: String = plain[low]
	return english.to_upper() if text == text.to_upper() and text != low else english


func _piece(text: String) -> String:
	if letter.search(text) == null:
		return figure.sub(text, "$1.$2", true) if figure.search(text) else ""
	var known := _known(text)
	if known != "":
		return known
	for shape: Array in shapes:
		var found: RegExMatch = shape[0].search(text)
		if found:
			var filled := _fill(shape[1], found.strings)
			return filled.to_upper() if text == text.to_upper() else filled
	for i in range(1, text.length()):
		if text[i] == " " and heads.has(text.left(i).to_lower()):
			var tail := text.substr(i + 1)
			var turned := _piece(tail)
			return heads[text.left(i).to_lower()] + " " + (turned if turned != "" else tail)
	for article: String in ARTICLES:
		if text.begins_with(article):
			var bare := _known(text.trim_prefix(article))
			return "" if bare == "" else "THE " + bare
	# Numbers and signs around a word that is known: "+ KÜHLUNG 0/3".
	var parts := frame.search(text)
	if parts and parts.get_string(2) != text:
		var core := _known(parts.get_string(2))
		if core != "":
			return figure.sub(parts.get_string(1) + core + parts.get_string(3), "$1.$2", true)
	for between: String in [", ", " + "]:
		if not text.contains(between):
			continue
		var list := text.split(between)
		var any := false
		for i in list.size():
			var turned := _piece(list[i])
			any = any or turned != ""
			list[i] = turned if turned != "" else list[i]
		if any:
			return between.join(list)
	return figure.sub(text, "$1.$2", true) if figure.search(text) else ""


func _fill(english: String, found: PackedStringArray) -> String:
	var out := ""
	var at := 0
	var number := 1
	for spot in hole.search_all(english):
		out += english.substr(at, spot.get_start() - at).replace("%%", "%")
		var word := found[number] if number < found.size() else ""
		var turned := _whole(word)
		out += turned if turned != "" else word
		number += 1
		at = spot.get_end()
	return out + english.substr(at).replace("%%", "%")
