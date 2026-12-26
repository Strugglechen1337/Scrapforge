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


## Anvil and gear behind a plate with the name of the game.
class Logo extends Control:
	const AREA := Vector2(500, 218)

	func _init() -> void:
		custom_minimum_size = AREA
		size = AREA
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title := ForgeTitle.new("SCRAPFORGE", 84, "steel")
		title.position = Vector2(0, 56)
		title.size = Vector2(AREA.x, 104)
		add_child(title)

	func _draw() -> void:
		var ci := get_canvas_item()
		var c := Vector2(AREA.x * 0.5, 108)
		var steel := Color("8a949c")
		var hot := Color("d8741f")
		# Gear.
		var gear := PackedVector2Array()
		var teeth := 10
		for i in teeth:
			for part: Array in [[-0.30, 82.0], [-0.20, 105.0], [0.20, 105.0], [0.30, 82.0]]:
				gear.append(c + Vector2.from_angle(TAU * (i + part[0]) / teeth + PI * 0.5) * part[1])
		ForgeDraw.fill(ci, ForgeDraw.grow(gear, 5.0), ForgeDraw.INK, ForgeDraw.INK)
		ForgeDraw.fill(ci, ForgeDraw.grow(gear, 2.5), hot, hot.darkened(0.3))
		ForgeDraw.fill(ci, gear, steel.lightened(0.2), steel.darkened(0.35))
		ForgeDraw.stain(ci, gear, 1.0)
		RenderingServer.canvas_item_add_circle(ci, c, 66.0, ForgeDraw.INK)
		RenderingServer.canvas_item_add_circle(ci, c, 62.0, hot)
		RenderingServer.canvas_item_add_circle(ci, c, 57.0, Color(0.075, 0.085, 0.10))
		# Anvil above the plate.
		var anvil := PackedVector2Array()
		for p: Vector2 in [Vector2(-15, -110), Vector2(15, -110), Vector2(20, -88), Vector2(52, -88), Vector2(38, -72), Vector2(20, -68), Vector2(17, -56), Vector2(30, -44), Vector2(-30, -44), Vector2(-17, -56), Vector2(-20, -68), Vector2(-38, -72), Vector2(-52, -88), Vector2(-20, -88)]:
			anvil.append(c + p)
		ForgeDraw.fill(ci, ForgeDraw.grow(anvil, 3.5), ForgeDraw.INK, ForgeDraw.INK)
		ForgeDraw.fill(ci, anvil, steel.lightened(0.45), steel)
		ForgeDraw.stain(ci, anvil, 1.0)
		# Speed marks above and below.
		for side: float in [-1.0, 1.0]:
			for i in 4:
				for y: float in [45.0, 168.0]:
					var x := c.x + side * (122.0 + i * 11.0)
					var lean := 9.0 * (1.0 if y < 100.0 else -1.0) * side
					draw_line(Vector2(x, y + 8.0), Vector2(x + lean, y - 1.0), Color(hot, 0.95), 4.0, true)
		var plate_box := PackedVector2Array()
		var w := AREA.x
		for p: Vector2 in [Vector2(14, 54), Vector2(w - 14, 54), Vector2(w, 66), Vector2(w, 88), Vector2(w - 7, 96), Vector2(w - 7, 122), Vector2(w, 130), Vector2(w, 152), Vector2(w - 14, 166), Vector2(14, 166), Vector2(0, 152), Vector2(0, 130), Vector2(7, 122), Vector2(7, 96), Vector2(0, 88), Vector2(0, 66)]:
			plate_box.append(p)
		ForgeDraw.plate(ci, plate_box, 5.0, Color("7d8790"), Color(0.115, 0.130, 0.150), Color(0.060, 0.068, 0.082), Color(hot, 0.35))
