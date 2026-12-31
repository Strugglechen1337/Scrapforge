class_name TipPlate
extends Control
## Shows what Tips has to say, in the free place above the module bar. Slides in, never takes a click.

const WIDE := 560.0
const HIGH := 78.0
const PAD := 22.0

var game: Node
var shown := ""
var there := 0.0
var title := ""
var lines := PackedStringArray()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDE, HIGH)
	position = Vector2(640.0 - WIDE * 0.5, 592.0)


func _process(delta: float) -> void:
	if game == null:
		return
	var tips: Tips = game.tips
	if tips.visible() and tips.now != shown and there <= 0.0:
		shown = tips.now
		title = English.say(Tips.TITLES[shown])
		lines = broken(English.say(Tips.text(game, shown)))
	var wanted := 1.0 if tips.visible() and tips.now == shown else 0.0
	if wanted != there or wanted > 0.0:
		there = move_toward(there, wanted, delta / maxf(Engine.time_scale, 0.05) * 5.0)
		queue_redraw()


## Splits a text so that every line fits on the plate.
static func broken(text: String) -> PackedStringArray:
	var out := _wrapped(text, WIDE - PAD * 2.0)
	# As narrow as it goes with the same number of lines, so that no word is left alone.
	var wide := WIDE - PAD * 2.0
	while wide > 200.0:
		var closer := _wrapped(text, wide - 20.0)
		if closer.size() > out.size():
			break
		out = closer
		wide -= 20.0
	return out


static func fold(text: String, wide: float, px: int) -> PackedStringArray:
	return _wrapped(text, wide, px)


static func _wrapped(text: String, wide: float, px := 19) -> PackedStringArray:
	var face := ScrapUI.font(600, 0)
	var out := PackedStringArray([""])
	for word in text.split(" "):
		var longer := word if out[-1].is_empty() else out[-1] + " " + word
		if face.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide and not out[-1].is_empty():
			out.append(word)
		else:
			out[-1] = longer
	return out


func _draw() -> void:
	if there <= 0.0:
		return
	var up := (1.0 - ease(there, 0.4)) * 16.0
	var tall := 34.0 + lines.size() * 23.0
	var top := HIGH - tall + up
	modulate.a = there
	var body := PackedVector2Array([Vector2(14, top), Vector2(WIDE - 14, top), Vector2(WIDE, top + 14), Vector2(WIDE, top + tall - 14), Vector2(WIDE - 14, top + tall), Vector2(14, top + tall), Vector2(0, top + tall - 14), Vector2(0, top + 14)])
	draw_colored_polygon(body, Color(0.022, 0.034, 0.052, 0.90))
	body.append(body[0])
	draw_polyline(body, Color(ScrapUI.CYAN, 0.75), 2.0, true)
	var bold := ScrapUI.font(700, 1)
	draw_string(bold, Vector2(PAD, top + 23), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffc873"))
	var face := ScrapUI.font(600, 0)
	for i in lines.size():
		draw_string(face, Vector2(PAD, top + 45 + i * 23), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
