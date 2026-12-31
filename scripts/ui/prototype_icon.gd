class_name PrototypeIcon
extends Control
## Emblem of a find: a brass hexagon with a pictogram, all drawn. Small in the HUD, large on the card.

const GOLD := Color("ffc24a")

var id := ""
## Unknown finds in the archive stay dark, used ones in the HUD go out.
var known := true
var spent := false
var c := Vector2.ZERO
var r := 1.0
var ink := Color("ffe7ae")


func _init(what: String, px := 44.0, is_known := true, is_spent := false) -> void:
	id = what
	known = is_known
	spent = is_spent
	custom_minimum_size = Vector2(px, px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _hex(radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 6:
		out.append(c + Vector2.from_angle(TAU * i / 6.0 - PI / 2.0) * radius)
	return out


func _draw() -> void:
	var ci := get_canvas_item()
	c = size * 0.5
	var full := custom_minimum_size.x * 0.5
	var lit := known and not spent
	var brass := GOLD.lerp(Color("7a5a24"), 0.35) if lit else Color("4b535b")
	if lit and full > 40.0:
		ForgeDraw.halo(ci, _hex(full * 0.9), Color(GOLD, 0.35), full * 0.3)
	ForgeDraw.fill(ci, _hex(full), ForgeDraw.INK, ForgeDraw.INK)
	ForgeDraw.fill(ci, _hex(full * 0.95), brass.lightened(0.28), brass.darkened(0.35))
	ForgeDraw.fill(ci, _hex(full * 0.80), ForgeDraw.INK, ForgeDraw.INK)
	ForgeDraw.fill(ci, _hex(full * 0.77), Color(0.20, 0.14, 0.05) if lit else Color(0.09, 0.10, 0.12), Color(0.08, 0.055, 0.03) if lit else Color(0.05, 0.055, 0.065))
	r = full * 0.50
	ink = Color("ffe7ae") if lit else Color(0.55, 0.60, 0.66, 0.55)
	if not known:
		_word("?")
		return
	match id:
		"shard":
			_dot(0, 0, 0.26)
			for i in 6:
				var way := Vector2.from_angle(TAU * i / 6.0 + 0.3)
				var side := way.orthogonal() * 0.2
				_poly([way * 1.08, way * 0.46 + side, way * 0.46 - side])
		"first":
			_ring(0.0, 0.1, 0.72, 0.16)
			_dot(0, 0.1, 0.22)
			_line([Vector2(0.98, -0.95), Vector2(0.3, -0.2)], 0.2)
			_poly([Vector2(0.12, -0.04), Vector2(0.56, -0.18), Vector2(0.26, -0.46)])
		"mercy":
			_dot(0, -0.2, 0.74)
			_box(-0.42, 0.25, 0.84, 0.62)
			for x: float in [-0.3, 0.3]:
				draw_circle(c + Vector2(x, -0.12) * r, r * 0.21, ForgeDraw.INK, true, -1.0, true)
			for x: float in [-0.2, 0.0, 0.2]:
				draw_line(c + Vector2(x, 0.52) * r, c + Vector2(x, 0.88) * r, ForgeDraw.INK, r * 0.09)
		"glass":
			_box(-1.0, -0.34, 1.5, 0.68)
			_box(0.5, -0.5, 0.42, 1.0)
			draw_polyline(PackedVector2Array([c + Vector2(-0.35, -0.4) * r, c + Vector2(-0.12, -0.08) * r, c + Vector2(-0.42, 0.08) * r, c + Vector2(-0.12, 0.4) * r]), ForgeDraw.INK, r * 0.16, true)
		"stance":
			_dot(0, -0.62, 0.3)
			_line([Vector2(0, -0.5), Vector2(0, 0.2)], 0.26)
			_line([Vector2(-0.72, 0.86), Vector2(0, 0.1), Vector2(0.72, 0.86)], 0.24)
			_line([Vector2(-0.95, 0.92), Vector2(0.95, 0.92)], 0.16)
		"wind":
			for i in 3:
				_line([Vector2(-1.0 + 0.18 * absf(i - 1), -0.52 + 0.52 * i), Vector2(0.1, -0.52 + 0.52 * i)], 0.18)
			_line([Vector2(0.18, -0.72), Vector2(0.9, 0), Vector2(0.18, 0.72)], 0.28)
		"rod":
			_poly([Vector2(0.28, -1.05), Vector2(-0.58, 0.14), Vector2(-0.06, 0.14), Vector2(-0.3, 1.05), Vector2(0.6, -0.2), Vector2(0.08, -0.2)])
		"collector":
			for at: Vector2 in [Vector2(-0.86, -0.86), Vector2(0.1, -0.86), Vector2(-0.86, 0.1)]:
				_box(at.x, at.y, 0.74, 0.74)
			_line([Vector2(0.48, 0.12), Vector2(0.48, 0.86)], 0.22)
			_line([Vector2(0.11, 0.49), Vector2(0.85, 0.49)], 0.22)
		"eater":
			for i in 4:
				var x := -0.78 + 0.52 * i
				_poly([Vector2(x - 0.26, -0.78), Vector2(x + 0.26, -0.78), Vector2(x, -0.06)])
				_poly([Vector2(x - 0.26, 0.78), Vector2(x, 0.06), Vector2(x + 0.26, 0.78)])
		"heart":
			_dot(-0.4, -0.3, 0.45)
			_dot(0.4, -0.3, 0.45)
			_poly([Vector2(-0.8, -0.1), Vector2(0.8, -0.1), Vector2(0, 0.92)])
			draw_polyline(PackedVector2Array([c + Vector2(-0.62, -0.04) * r, c + Vector2(-0.2, -0.04) * r, c + Vector2(-0.04, -0.36) * r, c + Vector2(0.14, 0.26) * r, c + Vector2(0.28, -0.04) * r, c + Vector2(0.62, -0.04) * r]), ForgeDraw.INK, r * 0.14, true)
		"emergency":
			_line([Vector2(-0.95, -0.5), Vector2(0.72, -0.5), Vector2(0.72, 0.5), Vector2(-0.95, 0.5), Vector2(-0.95, -0.5)], 0.16)
			_box(0.8, -0.22, 0.2, 0.44)
			_box(-0.76, -0.31, 0.36, 0.62)
			_poly([Vector2(0.24, -0.3), Vector2(-0.14, 0.06), Vector2(0.08, 0.06), Vector2(-0.02, 0.32), Vector2(0.38, -0.06), Vector2(0.14, -0.06)])
		"frost":
			for i in 3:
				var way := Vector2.from_angle(PI * i / 3.0 + PI / 2.0)
				_line([way * -1.0, way], 0.15)
				for end: float in [-1.0, 1.0]:
					var tip := way * end * 0.62
					for turn: float in [-0.9, 0.9]:
						_line([tip, tip + (way * end).rotated(turn) * 0.34], 0.12)
		"double":
			for x: float in [-0.75, 0.02]:
				_line([Vector2(x, -0.72), Vector2(x + 0.7, 0), Vector2(x, 0.72)], 0.28)
		"trail":
			for i in 3:
				var at := Vector2(-0.72 + 0.68 * i, 0.5 - 0.5 * i)
				var big := 0.22 + 0.07 * i
				_dot(at.x, at.y, big)
				for k in 4:
					var way := Vector2.from_angle(TAU * k / 4.0 + PI / 4.0)
					_line([at + way * big, at + way * (big + 0.14)], 0.12)
		"warp":
			_ring(0, 0, 0.84, 0.17)
			_line([Vector2(0, -0.52), Vector2(0, 0.04), Vector2(0.4, 0.26)], 0.17)
		"anvil":
			_poly([Vector2(-1.05, -0.5), Vector2(0.9, -0.5), Vector2(0.9, -0.12), Vector2(0.36, 0.1), Vector2(-0.3, 0.1), Vector2(-0.6, -0.16)])
			_box(-0.22, 0.08, 0.5, 0.4)
			_box(-0.62, 0.46, 1.3, 0.3)
		"harvest":
			_dot(0, 0, 0.24)
			_ring(0, 0, 0.56, 0.13)
			for i in 6:
				var from := TAU * i / 6.0
				draw_arc(c, r * 0.94, from, from + 0.66, 8, ink, r * 0.15, true)
		"luck":
			_box(-0.8, -0.8, 1.6, 1.6)
			for at: Vector2 in [Vector2(-0.42, -0.42), Vector2(0.42, -0.42), Vector2.ZERO, Vector2(-0.42, 0.42), Vector2(0.42, 0.42)]:
				draw_circle(c + at * r, r * 0.17, ForgeDraw.INK, true, -1.0, true)
		"bounty":
			_poly([Vector2(-0.95, -0.55), Vector2(-0.45, 0.02), Vector2(0, -0.8), Vector2(0.45, 0.02), Vector2(0.95, -0.55), Vector2(0.72, 0.52), Vector2(-0.72, 0.52)])
			_box(-0.72, 0.64, 1.44, 0.2)
		"heat":
			_poly([Vector2(0.06, -1.05), Vector2(0.44, -0.4), Vector2(0.56, -0.62), Vector2(0.78, 0.12), Vector2(0.62, 0.66), Vector2(0.22, 0.98), Vector2(-0.22, 0.98), Vector2(-0.62, 0.64), Vector2(-0.74, 0.12), Vector2(-0.44, -0.32), Vector2(-0.28, -0.02)])
			draw_circle(c + Vector2(0, 0.48) * r, r * 0.26, ForgeDraw.INK, true, -1.0, true)


func _poly(points: Array) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(c + p * r)
	draw_colored_polygon(out, ink)


func _line(points: Array, width: float) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(c + p * r)
	draw_polyline(out, ink, width * r, true)


func _dot(x: float, y: float, radius: float) -> void:
	draw_circle(c + Vector2(x, y) * r, radius * r, ink, true, -1.0, true)


func _ring(x: float, y: float, radius: float, width: float) -> void:
	draw_arc(c + Vector2(x, y) * r, radius * r, 0.0, TAU, 36, ink, width * r, true)


func _box(x: float, y: float, w: float, h: float) -> void:
	draw_rect(Rect2(c + Vector2(x, y) * r, Vector2(w, h) * r), ink)


func _word(text: String) -> void:
	var face := ScrapUI.font(700, 0)
	var px := int(r * 1.7)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(face, c + Vector2(-wide * 0.5, px * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## A row of small emblems, for the HUD and the end screen.
static func row(game, px: float, gap := 5) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", gap)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in game.finds.owned:
		var icon := PrototypeIcon.new(id, px, true, game.finds.spent(id))
		icon.set_meta("find", id)
		out.add_child(icon)
	return out
