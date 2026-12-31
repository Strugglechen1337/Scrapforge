class_name RadioPlate
extends Control
## Who speaks over the radio, with a picture, below the hull bar. Never takes a click.

const WIDE := 392.0
const HIGH := 104.0
const FACE := 84.0

var game: Node
var there := 0.0
var lines := PackedStringArray()
var last := ""
## Held here: a picture that only lives inside _draw is gone before it reaches the screen.
var picture: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(16, 204)
	size = Vector2(WIDE, HIGH)


static func face(who: String) -> Texture2D:
	return load("res://assets/ui/face_%s.webp" % who)


func _process(delta: float) -> void:
	if game == null or game.radio == null:
		return
	var radio: Campaign.Radio = game.radio
	if radio.text != "" and radio.text != last:
		last = radio.text
		picture = face(radio.who)
		lines = TipPlate.fold(English.say(radio.text), WIDE - FACE - 34.0, 16)
	var wanted := 1.0 if radio.text != "" else 0.0
	if there != wanted or wanted > 0.0:
		there = move_toward(there, wanted, delta / maxf(Engine.time_scale, 0.05) * 5.0)
		queue_redraw()


func _draw() -> void:
	if there <= 0.0 or game == null or game.radio == null or picture == null:
		return
	var who: Array = Campaign.WHO.get(game.radio.who, Campaign.WHO.nova)
	var tint: Color = who[1]
	var slide := (1.0 - ease(there, 0.3)) * -(WIDE + 30.0)
	draw_set_transform(Vector2(slide, 0))
	var tall := maxf(HIGH, 44.0 + lines.size() * 19.0)
	draw_style_box(ScrapUI.make_chamfer_style(Color(0.03, 0.045, 0.075, 0.90), tint, 2, 10), Rect2(0, 0, WIDE, tall))
	draw_texture_rect(picture, Rect2(10, 10, FACE, FACE), false)
	draw_rect(Rect2(10, 10, FACE, FACE), tint, false, 1.5)
	var x := FACE + 22.0
	draw_string(ScrapUI.font(700, 1), Vector2(x, 26), English.say(str(who[0])), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tint)
	# A level meter that moves while somebody speaks.
	for i in 9:
		var loud := absf(sin(game.radio.since * (7.0 + i * 1.7) + i)) * clampf(4.5 - game.radio.since, 0.15, 1.0)
		draw_rect(Rect2(WIDE - 72.0 + i * 6.0, 26.0 - loud * 12.0, 3.0, 2.0 + loud * 12.0), Color(tint, 0.8))
	for i in lines.size():
		draw_string(ScrapUI.font(600, 0), Vector2(x, 48.0 + i * 19.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("e4eaee"))
