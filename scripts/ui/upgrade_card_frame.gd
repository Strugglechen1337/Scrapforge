class_name UpgradeCardFrame
extends Control
## Frame of an upgrade card: corner plates, side clamps, header and name band. Selected cards glow,
## evolutions and last levels also throw sparks.

var accent := Color.WHITE
var charged := false
var lit := false
var sparks: Control
var clock := 0.0


func _init(color: Color, electric: bool) -> void:
	accent = color
	charged = electric
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sparks = Control.new()
	sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sparks.draw.connect(_draw_sparks)
	add_child(sparks)


func set_lit(on: bool) -> void:
	lit = on
	queue_redraw()
	sparks.queue_redraw()


func _process(delta: float) -> void:
	if not (charged or lit):
		return
	clock += delta
	if clock > 0.07:
		clock = 0.0
		sparks.queue_redraw()


func _draw() -> void:
	var ci := get_canvas_item()
	var w := size.x
	var h := size.y
	var hot := lit or charged
	var metal := accent.lerp(Color("6d7466"), 0.12) if hot else Color("6a7168").lerp(accent, 0.10)
	var body := ForgeDraw.octagon(Rect2(8, 8, w - 16, h - 16), 24.0)
	if hot:
		ForgeDraw.halo(ci, body, Color(accent, 0.62 if lit else 0.34), 34.0 if lit else 24.0)
	else:
		ForgeDraw.halo(ci, body, Color(0, 0, 0, 0.55), 18.0)
	var top := Color(0.115, 0.140, 0.155, 0.98).lerp(accent.darkened(0.55), 0.55 if hot else 0.12)
	var low := Color(0.050, 0.060, 0.075, 0.98).lerp(accent.darkened(0.82), 0.5 if hot else 0.1)
	ForgeDraw.plate(ci, body, 13.0, Color("59626a").lerp(metal, 0.35), top, low, Color(accent.lightened(0.2), 0.85 if hot else 0.30))
	# Clamps half way down, strips of light beside them.
	for side: float in [-1.0, 1.0]:
		var x := 9.0 if side < 0.0 else w - 9.0
		ForgeDraw.strip(ci, Rect2(x - 2.0, 142, 4, 62), accent)
		var clamp_ := HudParts.points([0, 0, 15, 16, 15, 92, 0, 108, -5, 100, -5, 8] if side < 0.0 else [0, 0, 5, 8, 5, 100, 0, 108, -15, 92, -15, 16])
		for i in clamp_.size():
			clamp_[i] += Vector2(x, 216)
		ForgeDraw.plate(ci, clamp_, 2.5, metal, Color("454d54"), Color("2a3036"))
		ForgeDraw.rivet(ci, Vector2(x + side * -5.0, 238), 2.2, metal)
		ForgeDraw.rivet(ci, Vector2(x + side * -5.0, 302), 2.2, metal)
	for corner in 4:
		ForgeDraw.bracket(ci, Rect2(3, 3, w - 6, h - 6), corner, 26.0, 76.0, 19.0, metal.lightened(0.05))
	# Band with the name.
	var band := HudParts.points([18, 264, 34, 258, w - 34, 258, w - 18, 264, w - 18, 310, w - 34, 316, 34, 316, 18, 310])
	ForgeDraw.plate(ci, band, 5.0, metal, Color(0.10, 0.12, 0.135).lerp(accent.darkened(0.6), 0.4), Color(0.06, 0.07, 0.085).lerp(accent.darkened(0.75), 0.4))
	for at: Vector2 in [Vector2(27, 267), Vector2(w - 27, 267), Vector2(27, 307), Vector2(w - 27, 307)]:
		ForgeDraw.rivet(ci, at, 2.6, metal)
	# Header and foot.
	ForgeDraw.plate(ci, HudParts.points([72, 0, w - 72, 0, w - 90, 36, 90, 36]), 3.0, metal, Color(0.10, 0.12, 0.13).lerp(accent.darkened(0.6), 0.45), Color(0.06, 0.07, 0.08).lerp(accent.darkened(0.7), 0.4))
	ForgeDraw.plate(ci, HudParts.points([116, h - 24, w - 116, h - 24, w - 100, h - 4, 100, h - 4]), 2.5, Color("59626a").lerp(metal, 0.3), Color("434b52"), Color("2c3238"))


func _draw_sparks() -> void:
	if not (charged or lit):
		return
	var ci := sparks.get_canvas_item()
	var w := size.x
	var h := size.y
	for i in (5 if charged else 2):
		var x := -1.0 if randf() < 0.5 else w + 1.0
		var y := randf_range(30.0, h - 130.0)
		if randf() < 0.75:
			ForgeDraw.bolt(ci, Vector2(x, y), Vector2(x, y + randf_range(50.0, 110.0)), 9.0, accent)
		else:
			var a := randf_range(30.0, w - 130.0)
			var edge := 0.0 if randf() < 0.5 else h
			ForgeDraw.bolt(ci, Vector2(a, edge), Vector2(a + randf_range(50.0, 100.0), edge), 7.0, accent)
