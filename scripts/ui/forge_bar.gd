class_name ForgeBar
extends Range
## Slanted gauge. The fill glides to its value and losses leave a short bright trail.

var fill := Color("ff7a1a")
## Colour at the tip; left transparent the bar keeps one colour.
var tail := Color(0, 0, 0, 0)
## Straight on the left, slanted only on the right.
var square := false
var segments := 0
## Shares at which something happens, drawn as bright notches.
var notches: Array = []
var slant := 7.0
var trail := true
var shown := -1.0
var ghost := -1.0


func _init(color := Color("ff7a1a"), min_size := Vector2(200, 14), segment_count := 0) -> void:
	fill = color
	segments = segment_count
	custom_minimum_size = min_size
	step = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	var target := ratio
	if shown < 0.0:
		shown = target
		ghost = target
	elif is_equal_approx(shown, target) and is_equal_approx(ghost, target):
		return
	# A refill to zero (level up) must not sweep backwards.
	shown = target if target < shown - 0.6 else lerpf(shown, target, 1.0 - exp(-18.0 * delta))
	ghost = maxf(shown, move_toward(ghost, target, delta * 0.45)) if trail else shown
	if absf(shown - target) < 0.001:
		shown = target
	queue_redraw()


func _slab(from: float, to: float) -> PackedVector2Array:
	var w := size.x - slant
	if square:
		return PackedVector2Array([Vector2(size.x * from, 0), Vector2(size.x * to, 0), Vector2(maxf(size.x * to - slant, size.x * from), size.y), Vector2(size.x * from - (slant if from > 0.0 else 0.0), size.y)])
	return PackedVector2Array([
		Vector2(slant + w * from, 0), Vector2(slant + w * to, 0),
		Vector2(w * to, size.y), Vector2(w * from, size.y)])


func _draw() -> void:
	var amount := ratio if shown < 0.0 else shown
	draw_colored_polygon(_slab(0, 1), Color(0.02, 0.026, 0.036, 0.88))
	if trail and ghost > amount + 0.002:
		draw_colored_polygon(_slab(amount, ghost), Color(1.0, 0.93, 0.85, 0.75))
	if amount > 0.002:
		var top := fill.lightened(0.22)
		var low := fill.darkened(0.28)
		var end := top if tail.a <= 0.0 else tail.lightened(0.15)
		var end_low := low if tail.a <= 0.0 else tail.darkened(0.2)
		if tail.a > 0.0 and amount > 0.25 and not square:
			draw_polygon(_slab(0, amount), PackedColorArray([top, end, end_low, low]))
		elif tail.a > 0.0 and amount > 0.25:
			# Only the last fifth of a square bar changes colour.
			draw_polygon(_slab(0, amount), PackedColorArray([top, top, low, low]))
			var tip := _slab(amount * 0.78, amount)
			draw_polygon(tip, PackedColorArray([Color(tail, 0.0), end, end_low, Color(tail, 0.0)]))
		else:
			draw_polygon(_slab(0, amount), PackedColorArray([top, top, low, low]))
		if size.y >= 10.0:
			var w := size.x - slant
			draw_line(Vector2(slant, 1.5), Vector2(slant + w * amount, 1.5), Color(1, 1, 1, 0.35), 1.0)
	for i in range(1, segments):
		var w := size.x - slant
		var x := w * float(i) / segments
		draw_line(Vector2(x + slant, 0), Vector2(x, size.y), Color(0.02, 0.026, 0.036, 0.85), 2.0)
	for share: float in notches:
		var x := (size.x - slant) * share
		draw_line(Vector2(x + slant, 0), Vector2(x, size.y), Color(0.02, 0.026, 0.036, 0.95), 5.0)
		draw_line(Vector2(x + slant, 0), Vector2(x, size.y), Color(1.0, 0.82, 0.68, 0.9), 1.5)
	var edge := _slab(0, 1)
	edge.append(edge[0])
	draw_polyline(edge, Color(0.62, 0.74, 0.86, 0.22), 1.0, true)
