class_name ForgeStyle
extends StyleBox
## Riveted steel frame round a dark plate, for panels and buttons. The drawing itself is in ForgeDraw.

var start_color := ForgeDraw.FILL_TOP
var end_color := ForgeDraw.FILL_LOW
var steel := ForgeDraw.STEEL
var frame := 5.0
var cut := 12.0
## Length of the angle plates on the corners; 0 leaves them out.
var bracket := 0.0
var line_color := Color(0, 0, 0, 0)
var glow := Color(0, 0, 0, 0)
var glow_size := 0.0
## Arrow beside the selected entry.
var pointer := false


func _draw(ci: RID, rect: Rect2) -> void:
	if rect.size.x < 8.0 or rect.size.y < 8.0:
		return
	var low := minf(rect.size.x, rect.size.y)
	var c := minf(cut, low * 0.3)
	var pts := ForgeDraw.octagon(rect, c)
	if glow_size > 0.0 and glow.a > 0.0:
		ForgeDraw.halo(ci, pts, glow, glow_size)
	ForgeDraw.plate(ci, pts, frame, steel, start_color, end_color, line_color)
	if bracket > 0.0:
		var length := minf(bracket, low * 0.42)
		var thick := frame + minf(5.0, low * 0.06)
		for corner in 4:
			ForgeDraw.bracket(ci, rect.grow(1.5), corner, c, length, thick, steel.lightened(0.06))
	if pointer:
		var at := Vector2(rect.position.x - 13.0, rect.get_center().y)
		var tip := PackedVector2Array([at + Vector2(0, 0), at + Vector2(-15, 13), at + Vector2(-15, -13)])
		ForgeDraw.halo(ci, tip, Color(steel, 0.5), 9.0)
		ForgeDraw.fill(ci, tip, steel.lightened(0.45), steel.lightened(0.2))
