class_name ForgeStyle
extends StyleBox
## Forged steel plate: two cut corners, a soft gradient, a hairline edge and an optional
## accent mark. Replaces flat boxes with thick outlines everywhere in the UI.

var start_color := Color(0.09, 0.105, 0.13, 0.94)
var end_color := Color(0.035, 0.043, 0.058, 0.94)
var horizontal := false # Gradient direction: top to bottom, or left to right.
var line_color := Color(0.62, 0.74, 0.86, 0.17)
var line_width := 1.0
var accent := Color(0, 0, 0, 0) # Mark along the cut top left corner.
var accent_length := 34.0
var bar_width := 0.0 # Solid accent bar on the left edge.
var cut := 12.0
var glow := Color(0, 0, 0, 0)
var glow_size := 0.0


func _outline(rect: Rect2, c: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([
		Vector2(a.x + c, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + c)])


func _draw(ci: RID, rect: Rect2) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.45)
	var pts := _outline(rect, c)
	if glow_size > 0.0 and glow.a > 0.0:
		var outer := _outline(rect.grow(glow_size), c + glow_size * 0.6)
		var faded := Color(glow, 0.0)
		for i in range(6):
			var j := (i + 1) % 6
			RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([pts[i], pts[j], outer[j], outer[i]]), PackedColorArray([glow, glow, faded, faded]))
	var colors := PackedColorArray()
	for p in pts:
		var t := (p.x - rect.position.x) / rect.size.x if horizontal else (p.y - rect.position.y) / rect.size.y
		colors.append(start_color.lerp(end_color, clampf(t, 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(ci, pts, colors)
	if bar_width > 0.0:
		var a := rect.position
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([
			Vector2(a.x, a.y + c), Vector2(a.x + minf(bar_width, c), a.y + maxf(c - bar_width, 0.0)),
			Vector2(a.x + bar_width, rect.end.y), Vector2(a.x, rect.end.y)]), PackedColorArray([accent]))
	if line_width > 0.0 and line_color.a > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		RenderingServer.canvas_item_add_polyline(ci, closed, PackedColorArray([line_color]), line_width, true)
	if accent.a > 0.0 and bar_width <= 0.0 and accent_length > 0.0:
		var mark := PackedVector2Array([
			Vector2(rect.position.x, rect.position.y + c + accent_length * 0.35), pts[5], pts[0],
			Vector2(minf(pts[0].x + accent_length, rect.end.x), rect.position.y)])
		RenderingServer.canvas_item_add_polyline(ci, mark, PackedColorArray([accent]), 2.0, true)
