class_name MenuPlate
extends Control
## Left side of the main menu: a wall of bolted plates with warning stripes and strip lights.

const WIDTH := 500.0
const LAMP := Color("ff8a2a")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ci := get_canvas_item()
	var h := size.y
	var top := Color(0.135, 0.158, 0.188)
	var low := Color(0.070, 0.082, 0.102)
	# Back plate, behind it the shadow on the workshop.
	var back := PackedVector2Array([Vector2(-20, -20), Vector2(WIDTH, -20), Vector2(WIDTH, 292), Vector2(WIDTH - 24, 318), Vector2(WIDTH - 24, 632), Vector2(WIDTH, 658), Vector2(WIDTH, h + 20), Vector2(-20, h + 20)])
	ForgeDraw.halo(ci, back, Color(0, 0, 0, 0.75), 46.0)
	ForgeDraw.plate(ci, back, 6.0, Color("5c666f"), top.darkened(0.25), low.darkened(0.25))
	# Raised plate that carries logo and buttons.
	var front := PackedVector2Array([Vector2(92, -20), Vector2(WIDTH - 12, -20), Vector2(WIDTH - 12, 286), Vector2(WIDTH - 40, 314), Vector2(WIDTH - 40, 640), Vector2(WIDTH - 12, 668), Vector2(WIDTH - 12, h + 20), Vector2(116, h + 20), Vector2(116, h - 62), Vector2(74, h - 104), Vector2(74, 330), Vector2(92, 312)])
	ForgeDraw.plate(ci, front, 3.0, Color("69747e"), top, low)
	# Rust that ran down from the seams.
	for spot: Array in [[Rect2(96, 0, 70, 130), 0.30], [Rect2(WIDTH - 90, 676, 76, h - 676), 0.34], [Rect2(0, 560, 72, 240), 0.22]]:
		var r: Rect2 = spot[0]
		var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		RenderingServer.canvas_item_add_polygon(ci, box, PackedColorArray([Color(0.42, 0.20, 0.09, spot[1]), Color(0.42, 0.20, 0.09, 0.0), Color(0.42, 0.20, 0.09, 0.0), Color(0.42, 0.20, 0.09, spot[1])]))
		ForgeDraw.stain(ci, box, 1.0)
	ForgeDraw.hazard(ci, Rect2(-2, 128, 26, 152), ForgeDraw.HAZARD.darkened(0.25), 34.0)
	ForgeDraw.hazard(ci, Rect2(-2, 366, 40, 254), ForgeDraw.HAZARD.darkened(0.25), 34.0)
	ForgeDraw.hazard(ci, Rect2(348, -2, 118, 24), ForgeDraw.HAZARD.darkened(0.2), 26.0)
	ForgeDraw.hazard(ci, Rect2(WIDTH - 32, 684, 18, h - 704), ForgeDraw.HAZARD.darkened(0.2), 26.0)
	for rect: Rect2 in [Rect2(-2, 128, 26, 152), Rect2(-2, 366, 40, 254), Rect2(348, -2, 118, 24), Rect2(WIDTH - 32, 684, 18, h - 704)]:
		ForgeDraw.outline(ci, ForgeDraw.octagon(rect.grow(2.0), 3.0), ForgeDraw.INK, 4.0)
		ForgeDraw.outline(ci, ForgeDraw.octagon(rect.grow(4.0), 4.0), Color("69747e"), 1.5)
	ForgeDraw.strip(ci, Rect2(46, 424, 7, 146), LAMP)
	ForgeDraw.strip(ci, Rect2(WIDTH - 24, 360, 7, 256), LAMP)
	for at: Vector2 in [Vector2(106, 90), Vector2(108, 306), Vector2(WIDTH - 24, 14), Vector2(WIDTH - 24, 112), Vector2(WIDTH - 24, 282), Vector2(56, 366), Vector2(56, 626), Vector2(90, h - 112), Vector2(106, h - 52), Vector2(WIDTH - 26, 672), Vector2(90, 344), Vector2(WIDTH - 52, 330), Vector2(WIDTH - 52, 626)]:
		ForgeDraw.rivet(ci, at, 3.4, Color("69747e"))


## Fine angle marks in the corners of the screen, like the edges of a viewfinder.
class Corners extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tint := Color(0.78, 0.83, 0.88, 0.55)
		for corner in 4:
			var sx := 1.0 if corner % 2 == 0 else -1.0
			var sy := 1.0 if corner < 2 else -1.0
			var at := Vector2(20.0 if sx > 0 else size.x - 20.0, 20.0 if sy > 0 else size.y - 20.0)
			for part: Array in [[Vector2(0, 0), Vector2(22, 0), 4.0], [Vector2(0, 0), Vector2(0, 26), 4.0], [Vector2(27, 0), Vector2(35, 0), 2.0], [Vector2(40, 0), Vector2(52, 0), 2.0], [Vector2(0, 32), Vector2(0, 48), 2.0]]:
				draw_line(at + part[0] * Vector2(sx, sy), at + part[1] * Vector2(sx, sy), tint, part[2])


## The logo of the game.
class Logo extends Control:
	const AREA := Vector2(500, 236)

	func _init() -> void:
		custom_minimum_size = AREA
		size = AREA
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art := TextureRect.new()
		art.texture = load("res://assets/ui/logo.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.custom_minimum_size = Vector2(500, 236)
		art.size = AREA
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
