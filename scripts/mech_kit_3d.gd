class_name MechKit3D
extends RefCounted
## Hangs the parts of MechParts on a mech and moves those that move.

## Shoulder width of the Colossus, all models are made for it.
const NORMAL := 0.585
const HIP := 0.93

var fitted := {}
var nodes: Array[Node3D] = []
var legs: Array[Node3D] = []
var wasps: Array[Node3D] = []
var _paint: ShaderMaterial


func clear() -> void:
	for node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	nodes.clear()
	legs.clear()
	wasps.clear()


## Puts everything on. Called again whenever the body, the paint or the parts change.
func build(robot: Robot3D) -> void:
	clear()
	var body := robot.chassis
	for side in ["l", "r"]:
		body["thigh_" + side].visible = true
	if fitted.is_empty():
		return
	_paint = ComicLook.shader_material("comic", {"detail": 1.6, "rust": 0.16, "hot_metal": 0.0, "fixed_class": -1.0, "fixed_base": Color.WHITE})
	var look: Resource = robot.skin
	ComicLook.apply_skin(_paint, look)
	var torso: MeshInstance3D = body["torso"]
	var box := torso.mesh.get_aabb()
	var shoulder: Vector3 = body["shoulder_l"].position
	var k := clampf(shoulder.x / NORMAL, 0.72, 1.05)
	var hip: Vector3 = robot.hips["torso"] + robot.hips["thigh_l"]
	var tall := hip.y / HIP
	match str(fitted.get("legs", "")):
		"track":
			for s: float in [1.0, -1.0]:
				_add(robot, "track", robot.model, Vector3(s * maxf(absf(hip.x) * 1.35, 0.30), hip.y, 0.0), Basis.from_scale(Vector3(k, tall, 1.0)))
			_hide_legs(body)
		"spider":
			for turned: float in [38.0, -34.0, 142.0, 214.0]:
				var leg := _add(robot, "spider", robot.model, Vector3(0.0, hip.y, 0.0), Basis(Vector3.UP, deg_to_rad(turned)) * Basis.from_scale(Vector3(1.05, tall, 1.25)))
				leg.position += Vector3(cos(deg_to_rad(turned)), 0.0, -sin(deg_to_rad(turned))) * 0.20 * k
				leg.set_meta("rest", leg.transform)
				legs.append(leg)
			_hide_legs(body)
		"jets":
			for side in ["l", "r"]:
				var shin: MeshInstance3D = body["shin_" + side]
				_add(robot, "jets", shin, Vector3(0.0, -0.14, shin.mesh.get_aabb().position.z + 0.03), Basis.from_scale(Vector3.ONE * lerpf(k, 1.0, 0.4)))
	if fitted.get("reactor", "") != "":
		_add(robot, fitted.reactor, torso, Vector3(0.0, 0.34 * k, box.position.z + 0.05), Basis.from_scale(Vector3.ONE * k * 1.15))
	if fitted.get("shoulder", "") != "":
		for s: float in [1.0, -1.0]:
			_add(robot, fitted.shoulder, torso, Vector3(s * shoulder.x * 0.66, shoulder.y + 0.30 * k, box.position.z * 0.62), Basis.from_scale(Vector3.ONE * k * 1.12))
	if fitted.get("shoulder", "") == "drones":
		for i in PartWorks.WASPS:
			wasps.append(_add(robot, "wasp", robot, Vector3(0, 1.9, 0), Basis.from_scale(Vector3.ONE * 1.25)))
	if fitted.get("armor", "") != "":
		for side in ["l", "r"]:
			var s := 1.0 if side == "l" else -1.0
			var pad: MeshInstance3D = body["shoulder_" + side]
			var pad_box := pad.mesh.get_aabb()
			_add(robot, fitted.armor, pad, Vector3((pad_box.end.x if s > 0.0 else pad_box.position.x) - s * 0.05, pad_box.get_center().y - 0.03, 0.0), Basis(Vector3.UP, s * PI * 0.5) * Basis.from_scale(Vector3.ONE * k * 1.1))
			var thigh: MeshInstance3D = body["thigh_" + side]
			var thigh_box := thigh.mesh.get_aabb()
			_add(robot, fitted.armor, thigh, Vector3(thigh_box.get_center().x, thigh_box.get_center().y, thigh_box.end.z - 0.05), Basis.from_scale(Vector3.ONE * k * 0.72))
	if fitted.get("special", "") != "":
		_add(robot, fitted.special, torso, Vector3(absf(robot.hips["thigh_l"].x) + 0.13 * k, 0.02, -0.06), Basis.from_scale(Vector3.ONE * k))


func _hide_legs(body: Dictionary) -> void:
	for side in ["l", "r"]:
		body["thigh_" + side].visible = false


func _add(robot: Robot3D, id: String, parent: Node3D, at: Vector3, turned: Basis) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = ComicLook.mesh("kit_" + id)
	node.material_override = _paint
	node.transform = Transform3D(turned, at)
	parent.add_child(node)
	robot.set_robot_layer(node)
	nodes.append(node)
	return node


func update(robot: Robot3D, turn: float) -> void:
	for i in legs.size():
		var rest: Transform3D = legs[i].get_meta("rest")
		# Two legs that stand across from each other step together.
		var phase := robot.gait * 1.5 + (PI if i in [1, 2] else 0.0)
		var lift := maxf(sin(phase), 0.0) * 0.24 * robot.motion
		var swing := cos(phase) * 0.26 * robot.motion * (1.0 if i < 2 else -1.0)
		legs[i].transform = Transform3D(Basis(Vector3.UP, swing) * rest.basis * Basis(Vector3.BACK, lift), rest.origin)
	for i in wasps.size():
		var way := Vector2.from_angle(turn + TAU * i / wasps.size()) * PartWorks.WASP_ORBIT / 50.0 / robot.scale.x
		var at := Basis(Vector3.UP, -robot.rotation.y) * Vector3(way.x, 0.0, way.y)
		wasps[i].position = at + Vector3(0.0, 1.95 + sin(turn * 3.0 + i * 2.0) * 0.08, 0.0)
		wasps[i].rotation.y = atan2(-at.z, at.x) if robot.aim_point == Vector3.INF else robot.aim_yaw
		wasps[i].scale = Vector3.ONE * 1.25
