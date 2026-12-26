class_name EventPointer
extends Control
## Arrow at the screen edge that shows where the event target is while it is out of view.

const MARGIN := Vector2(76, 128)

var game: Node
var shown := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var wanted: bool = game != null and game.mode == "playing" and (game.ride.offered() or (game.events.active() and game.events.target != Vector2.INF))
	if wanted or shown:
		shown = wanted
		queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var target: Vector2 = game.ride.at if game.ride.offered() else game.events.target
	var camera: Camera3D = game.world_3d.camera
	var world := Vector3(target.x / 50.0, 0.4, target.y / 50.0)
	if camera.is_position_behind(world):
		return
	var spot := get_global_transform_with_canvas().affine_inverse() * camera.unproject_position(world)
	if Rect2(MARGIN * 0.6, size - MARGIN * 1.2).has_point(spot):
		return
	var center := size * 0.5
	var direction := (spot - center).normalized()
	var room := center - MARGIN
	var reach := minf(room.x / maxf(absf(direction.x), 0.001), room.y / maxf(absf(direction.y), 0.001))
	var tip := center + direction * reach
	var side := direction.orthogonal()
	var arrow := PackedVector2Array([tip + direction * 17.0, tip - direction * 10.0 + side * 15.0, tip - direction * 4.0, tip - direction * 10.0 - side * 15.0])
	draw_colored_polygon(arrow, ScrapUI.CYAN)
	arrow.append(arrow[0])
	draw_polyline(arrow, Color(0.02, 0.04, 0.05, 0.9), 2.0, true)
	var metres := "%d M" % roundi(game.player.distance_to(target) / 50.0)
	var face := ScrapUI.font(600, 0)
	var width := face.get_string_size(metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var at := tip - direction * 34.0 + Vector2(-width * 0.5, 6.0)
	draw_string_outline(face, at, metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.02, 0.04, 0.05, 0.85))
	draw_string(face, at, metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
