class_name EventPointer
extends Control
## Arrow at the screen edge that shows where the event target is while it is out of view.

const MARGIN := Vector2(76, 128)
## With buttons on the glass the arrows stay between the thumbs.
const THUMBS := 215.0

var game: Node
var shown := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var wanted: bool = game != null and game.mode == "playing" and not _targets().is_empty()
	if wanted or shown:
		shown = wanted
		queue_redraw()


## Where to go, and in which colour.
func _targets() -> Array:
	var out := []
	if game.ride.offered():
		out.append([game.ride.at, ScrapUI.CYAN])
	elif game.events.active() and game.events.target != Vector2.INF:
		out.append([game.events.target, ScrapUI.CYAN])
	out.append_array(game.mission.targets(game))
	var hull: Dictionary = game.pilot.beacon(game) if not game.pilot.hulls.is_empty() else {}
	if not hull.is_empty():
		out.append([hull.pos, BodyStage3D.GOLD if hull.id in PilotCatalog.LEGENDARY else Color("ff9a4a")])
	if FieldWork.can_fix(game):
		out.append([game.pilot.wreck.pos, RunMode.REPAIR_GREEN])
	if not game.magnets.is_empty():
		out.append([game.magnets[0], ScrapUI.CYAN])
	for spot: Vector2 in game.golden:
		out.append([spot, BodyStage3D.GOLD])
	for leader: Dictionary in game.champions.alive:
		out.append([leader.pos, RunBanner.RED])
	if RunSimulation.surging(game):
		out.append([game.player + Vector2.from_angle(game.surge_side) * 900.0, RunBanner.RED, false])
	return out


func _draw() -> void:
	if shown:
		for target: Array in _targets():
			_arrow(target[0], target[1], target.size() < 3)


## `far`: say how many metres it is.
func _arrow(target: Vector2, tint: Color, far: bool) -> void:
	var camera: Camera3D = game.world_3d.camera
	var world := Vector3(target.x / 50.0, 0.4, target.y / 50.0)
	if camera.is_position_behind(world):
		return
	var spot := get_global_transform_with_canvas().affine_inverse() * camera.unproject_position(world)
	if far and Rect2(MARGIN * 0.6, size - MARGIN * 1.2).has_point(spot):
		return
	var center := size * 0.5
	var direction := (spot - center).normalized()
	var touch: bool = is_instance_valid(game.touch_controls) and game.touch_controls.shown
	var room := center - (Vector2(THUMBS, MARGIN.y) if touch else MARGIN)
	var reach := minf(room.x / maxf(absf(direction.x), 0.001), room.y / maxf(absf(direction.y), 0.001))
	var tip := center + direction * reach
	if not far:
		# The side a wave comes from: two arrows behind each other, pulsing.
		var beat := 0.65 + 0.35 * sin(game.elapsed * 9.0)
		for back: float in [0.0, 22.0]:
			var at := tip - direction * back
			var across := direction.orthogonal() * 24.0
			var chevron := PackedVector2Array([at - direction * 14.0 + across, at + direction * 6.0, at - direction * 14.0 - across])
			draw_polyline(chevron, Color(0.02, 0.03, 0.04, 0.8), 13.0, true)
			draw_polyline(chevron, Color(tint, beat if back == 0.0 else 1.35 - beat), 8.0, true)
		return
	var side := direction.orthogonal()
	var arrow := PackedVector2Array([tip + direction * 17.0, tip - direction * 10.0 + side * 15.0, tip - direction * 4.0, tip - direction * 10.0 - side * 15.0])
	draw_colored_polygon(arrow, tint)
	arrow.append(arrow[0])
	draw_polyline(arrow, Color(0.02, 0.04, 0.05, 0.9), 2.0, true)
	var metres := "%d M" % roundi(game.player.distance_to(target) / 50.0)
	var face := ScrapUI.font(600, 0)
	var width := face.get_string_size(metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var at := tip - direction * 34.0 + Vector2(-width * 0.5, 6.0)
	draw_string_outline(face, at, metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.02, 0.04, 0.05, 0.85))
	draw_string(face, at, metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
