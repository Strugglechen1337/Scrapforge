class_name EjectAlarm
extends Control
## The seconds in the burning mech: a red pulse, the button to press and the time that is left.

var game: Node
var beat := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	beat += delta
	if game == null or not game.pilot.falling():
		queue_free()
		return
	queue_redraw()


static func button_name(touch: bool) -> String:
	if touch:
		return "TIPPEN"
	return "A  DRÜCKEN" if not Input.get_connected_joypads().is_empty() else "LEERTASTE"


func _draw() -> void:
	var left: float = clampf(game.pilot.window / PilotRun.WINDOW, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(beat * (9.0 + 9.0 * (1.0 - left)))
	var red := Color(0.95, 0.10, 0.05)
	# Red creeps in from the edges.
	var far := 150.0 + 40.0 * pulse
	var none := Color(red, 0.0)
	var tint := Color(red, 0.30 + 0.25 * pulse)
	for side in 4:
		var a := Vector2.ZERO if side in [0, 3] else size
		var strip: PackedVector2Array
		match side:
			0: strip = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, far), Vector2(0, far)])
			1: strip = PackedVector2Array([size, Vector2(0, size.y), Vector2(0, size.y - far), Vector2(size.x, size.y - far)])
			2: strip = PackedVector2Array([Vector2(size.x, size.y), Vector2(size.x, 0), Vector2(size.x - far, 0), Vector2(size.x - far, size.y)])
			_: strip = PackedVector2Array([a, Vector2(0, size.y), Vector2(far, size.y), Vector2(far, 0)])
		draw_polygon(strip, PackedColorArray([tint, tint, none, none]))
	var mid := Vector2(size.x * 0.5, size.y * 0.165)
	var bold := ScrapUI.font(700, 4)
	_line(bold, "NOTAUSSTIEG", mid, 58 + int(5.0 * pulse), Color(1.0, 0.86, 0.78))
	var plate := Rect2(mid + Vector2(-190, 26), Vector2(380, 62))
	var steel := PackedVector2Array([plate.position + Vector2(18, 0), Vector2(plate.end.x - 18, plate.position.y), Vector2(plate.end.x, plate.get_center().y), Vector2(plate.end.x - 18, plate.end.y), Vector2(plate.position.x + 18, plate.end.y), Vector2(plate.position.x, plate.get_center().y)])
	draw_colored_polygon(steel, Color(0.10, 0.035, 0.03, 0.92))
	steel.append(steel[0])
	draw_polyline(steel, Color(1.0, 0.45, 0.22).lerp(Color.WHITE, pulse * 0.5), 4.0, true)
	_line(bold, button_name(game.touch_controls != null and game.touch_controls.shown), plate.get_center() + Vector2(0, 11), 32, Color.WHITE)
	# The bar shrinks from both ends.
	var bar := Rect2(mid + Vector2(-190.0 * left, 100), Vector2(380.0 * left, 9))
	draw_rect(Rect2(mid + Vector2(-192, 98), Vector2(384, 13)), Color(0, 0, 0, 0.6), true)
	draw_rect(bar, red.lerp(Color(1.0, 0.75, 0.25), left), true)


func _line(face: Font, text: String, at: Vector2, px: int, tint: Color) -> void:
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var from := at - Vector2(wide * 0.5, 0)
	draw_string_outline(face, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, Color(0.03, 0.01, 0.01, 0.9))
	draw_string(face, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
