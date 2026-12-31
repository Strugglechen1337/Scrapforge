class_name ForgeTitle
extends Control
## Large cast metal lettering: bright worn face, hot rim, dark extrusion.

const LOOKS := {
	"steel": [Color("f4f5f2"), Color("7f888e"), Color("c4601c"), Color("4a2410")],
	"gold": [Color("fff3bd"), Color("f08c22"), Color("7a3410"), Color("2c1208")],
	"violet": [Color("f6e2ff"), Color("a44be6"), Color("4d1580"), Color("1e0838")],
	"red": [Color("ffd9c8"), Color("e2452a"), Color("7a1408"), Color("2a0806")],
}

var text := ""
var px := 64
var look := "steel"
var face: Control


func _init(what: String, size_px: int, style := "steel") -> void:
	text = English.say(what)
	px = size_px
	look = style
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(width(), px * 1.12)
	face = Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material_ := ShaderMaterial.new()
	material_.shader = preload("res://scripts/ui/metal_text.gdshader")
	material_.set_shader_parameter("top", LOOKS[look][0])
	material_.set_shader_parameter("low", LOOKS[look][1])
	material_.set_shader_parameter("from", px * 0.20)
	material_.set_shader_parameter("to", px * 0.95)
	material_.set_shader_parameter("grunge", load("res://assets/comic/grunge.png"))
	face.material = material_
	face.draw.connect(func(): face.draw_string(_font(), _base(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE))
	add_child(face)


static func _font() -> Font:
	return ScrapUI.font(700, 2)


func width() -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _base() -> Vector2:
	return Vector2((size.x - width()) * 0.5, px * 0.93)


func _draw() -> void:
	face.size = size
	face.queue_redraw()
	var at := _base()
	var rim: Color = LOOKS[look][2]
	var dark: Color = LOOKS[look][3]
	var deep := maxi(3, px / 14)
	if look != "steel":
		draw_string_outline(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, px / 2, Color(rim.lightened(0.2), 0.16))
		draw_string_outline(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, px / 3, Color(rim.lightened(0.2), 0.20))
	for i in range(deep, 0, -1):
		draw_string_outline(_font(), at + Vector2(i * 0.5, i), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, px / 7, ForgeDraw.INK)
	draw_string_outline(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, px / 7, ForgeDraw.INK)
	for i in range(deep, 0, -1):
		draw_string_outline(_font(), at + Vector2(i * 0.5, i), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, px / 18, dark.lerp(rim, 1.0 - float(i) / deep))
	draw_string_outline(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, px / 18, rim)
