class_name ForgeDraw
extends RefCounted
## Draws the metal of the interface: riveted steel frames round dark plates, hazard stripes, light strips.
## Everything works on a canvas item, so style boxes and controls share it.

const INK := Color(0.018, 0.020, 0.026)
const STEEL := Color("77828c")
const FILL_TOP := Color(0.125, 0.150, 0.180, 0.96)
const FILL_LOW := Color(0.055, 0.068, 0.088, 0.96)
const HAZARD := Color("e59a1c")

static var _wear: NoiseTexture2D


## Dark scratches and stains on a transparent ground.
static func wear() -> Texture2D:
	if _wear == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.014
		noise.fractal_octaves = 5
		noise.fractal_gain = 0.62
		noise.domain_warp_enabled = true
		noise.domain_warp_amplitude = 40.0
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.42, 0.50, 0.62, 0.66, 1.0])
		ramp.colors = PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.16), Color(0, 0, 0, 0), Color(1, 1, 1, 0), Color(1, 0.96, 0.9, 0.10), Color(1, 0.95, 0.88, 0.16)])
		_wear = NoiseTexture2D.new()
		_wear.width = 512
		_wear.height = 512
		_wear.noise = noise
		_wear.color_ramp = ramp
	return _wear


## Moves every edge of a clockwise outline outwards (or inwards) by the same distance.
static func grow(points: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := points.size()
	for i in count:
		var a := (points[i] - points[(i - 1 + count) % count]).normalized()
		var b := (points[(i + 1) % count] - points[i]).normalized()
		var n := Vector2(a.y, -a.x) + Vector2(b.y, -b.x)
		out.append(points[i] + n / maxf(1.0 + a.dot(b), 0.35) * by)
	return out


static func octagon(rect: Rect2, c: float) -> PackedVector2Array:
	# Corners that meet in the middle would cross and leave the shape undrawn.
	c = minf(c, minf(rect.size.x, rect.size.y) * 0.49)
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([
		Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])


static func fill(ci: RID, points: PackedVector2Array, top: Color, low: Color) -> void:
	var y0 := INF
	var y1 := -INF
	for p in points:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var colors := PackedColorArray()
	for p in points:
		colors.append(top.lerp(low, (p.y - y0) / maxf(y1 - y0, 0.001)))
	RenderingServer.canvas_item_add_polygon(ci, points, colors)


static func stain(ci: RID, points: PackedVector2Array, strength := 1.0) -> void:
	var uvs := PackedVector2Array()
	for p in points:
		uvs.append(Vector2(p.x / 1450.0 + 0.1, p.y / 1450.0 + 0.1).clamp(Vector2.ZERO, Vector2.ONE))
	RenderingServer.canvas_item_add_polygon(ci, points, PackedColorArray([Color(1, 1, 1, strength)]), uvs, wear().get_rid())


static func outline(ci: RID, points: PackedVector2Array, color: Color, width := 1.0) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	RenderingServer.canvas_item_add_polyline(ci, closed, PackedColorArray([color]), width, true)


static func halo(ci: RID, points: PackedVector2Array, color: Color, size: float) -> void:
	var near := points
	for step: Array in [[0.35, 1.0, 0.45], [1.0, 0.45, 0.0]]:
		var far := grow(points, size * step[0])
		var a := Color(color, color.a * step[1])
		var b := Color(color, color.a * step[2])
		for i in points.size():
			var j := (i + 1) % points.size()
			RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([near[i], near[j], far[j], far[i]]), PackedColorArray([a, a, b, b]))
		near = far


## A framed plate. `line` lights the inner edge of the frame. Returns the outline of the inside.
static func plate(ci: RID, points: PackedVector2Array, frame: float, steel := STEEL, top := FILL_TOP, low := FILL_LOW, line := Color(0, 0, 0, 0)) -> PackedVector2Array:
	fill(ci, grow(points, 2.0), INK, INK)
	fill(ci, points, steel.lightened(0.16), steel.darkened(0.42))
	stain(ci, points, 1.0)
	outline(ci, grow(points, -1.0), Color(1, 1, 1, 0.20), 1.0)
	var inner := grow(points, -frame)
	fill(ci, grow(inner, 1.5), INK, INK)
	fill(ci, inner, top, low)
	stain(ci, inner, 0.55)
	if line.a > 0.0:
		outline(ci, grow(inner, -2.0), line, 1.5)
	return inner


static func rivet(ci: RID, at: Vector2, r := 2.4, steel := STEEL) -> void:
	RenderingServer.canvas_item_add_circle(ci, at, r + 1.1, INK)
	RenderingServer.canvas_item_add_circle(ci, at, r, steel.darkened(0.1))
	RenderingServer.canvas_item_add_circle(ci, at - Vector2(0.3, 0.4) * r, r * 0.45, steel.lightened(0.45))


## Thick angle plate on one corner of a cut rectangle. Corners run clockwise from the top left.
static func bracket(ci: RID, rect: Rect2, corner: int, c: float, length: float, thick: float, steel: Color) -> void:
	# On small plates the arms would be shorter than the bend is wide, and the outline would cross itself.
	thick = minf(thick, maxf(length - c, 1.0) / 1.3)
	var at: Vector2 = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)][corner]
	var sx := 1.0 if corner in [0, 3] else -1.0
	var sy := 1.0 if corner in [0, 1] else -1.0
	var pts := PackedVector2Array()
	for p: Vector2 in [Vector2(0, c), Vector2(c, 0), Vector2(length, 0), Vector2(length - thick * 0.7, thick), Vector2(c + thick * 0.42, thick), Vector2(thick, c + thick * 0.42), Vector2(thick, length - thick * 0.7), Vector2(0, length)]:
		pts.append(at + Vector2(p.x * sx, p.y * sy))
	if sx * sy < 0.0:
		pts.reverse()
	fill(ci, grow(pts, 1.6), INK, INK)
	fill(ci, pts, steel.lightened(0.22), steel.darkened(0.22))
	stain(ci, pts, 1.0)
	outline(ci, grow(pts, -0.8), Color(1, 1, 1, 0.18), 1.0)
	if thick >= 9.0:
		rivet(ci, at + Vector2(c * 0.5 + thick * 0.55, c * 0.5 + thick * 0.55) * Vector2(sx, sy), minf(thick * 0.2, 3.0), steel)


## Slanted warning stripes inside a rectangle.
static func hazard(ci: RID, rect: Rect2, color := HAZARD, step := 22.0, dark := Color(0.05, 0.05, 0.055)) -> void:
	RenderingServer.canvas_item_add_rect(ci, rect, dark)
	var box := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var x := rect.position.x - rect.size.y
	while x < rect.end.x:
		var band := PackedVector2Array([Vector2(x + rect.size.y, rect.position.y), Vector2(x + rect.size.y + step * 0.5, rect.position.y), Vector2(x + step * 0.5, rect.end.y), Vector2(x, rect.end.y)])
		for part in Geometry2D.intersect_polygons(band, box):
			RenderingServer.canvas_item_add_polygon(ci, part, PackedColorArray([color]))
		x += step
	stain(ci, box, 1.0)


## Glowing strip light in a dark slot.
static func strip(ci: RID, rect: Rect2, color: Color) -> void:
	var slot := octagon(rect.grow(4.0), 4.0)
	fill(ci, slot, INK, INK)
	var light := octagon(rect, minf(rect.size.x, rect.size.y) * 0.35)
	halo(ci, light, Color(color, 0.42), 20.0)
	fill(ci, light, color.lightened(0.25), color)
	fill(ci, octagon(rect.grow(-minf(rect.size.x, rect.size.y) * 0.28), 1.0), Color(1.0, 0.92, 0.75, 0.75), Color(1.0, 0.85, 0.6, 0.6))


## Jagged line of a discharge along a path.
static func bolt(ci: RID, from: Vector2, to: Vector2, wild: float, color: Color) -> void:
	var way := to - from
	var count := maxi(3, int(way.length() / 11.0))
	var side := way.normalized().orthogonal()
	var pts := PackedVector2Array()
	for i in count + 1:
		var k := float(i) / count
		pts.append(from + way * k + side * randf_range(-wild, wild) * sin(k * PI))
	RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([Color(color, 0.35)]), 5.0, true)
	RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([color.lightened(0.55)]), 1.5, true)
