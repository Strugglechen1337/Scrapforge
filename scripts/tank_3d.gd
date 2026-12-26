extends Node3D
class_name Tank3D
## A tank out of sculpted pieces: hull on springs, turret, gun that slides back, wheels and two chains
## of links that really run around them. The hover tank floats instead.

const PITCH := 0.092
const LINK_HALF := 0.036
## Places of the pieces in metres, seen from the middle of the ground below the tank.
const KINDS := {
	"tank_recon": {
		"turret": Vector3(0, 0.765, 0.02), "gun": Vector3(0, 0.125, 0.50), "muzzles": [Vector3(0.085, 0, 0.96), Vector3(-0.085, 0, 0.96)],
		"track_x": 0.56, "sprocket": Vector2(1.0, 0.315), "idler": Vector2(-1.03, 0.315), "wheels": [0.67, 0.328, -0.014, -0.356, -0.698],
		"soft": 1.0, "kick": 0.10, "coax": Vector3(0.0, 0.03, 0.9),
	},
	"tank_siege": {
		"turret": Vector3(0, 0.965, 0.06), "gun": Vector3(0, 0.235, 0.56), "muzzles": [Vector3(0, 0, 1.46)], "blade": Vector3(0, 0.42, 1.66),
		"track_x": 0.66, "sprocket": Vector2(1.12, 0.375), "idler": Vector2(-1.24, 0.375), "wheels": [0.80, 0.455, 0.11, -0.235, -0.58, -0.925],
		"soft": 0.6, "kick": 0.26, "coax": Vector3(-0.27, 0.33, 0.1),
	},
	"tank_hover": {
		"turret": Vector3(0, 0.795, -0.16), "gun": Vector3(0, 0.150, 0.46), "muzzles": [Vector3(0.175, 0, 0.90), Vector3(-0.175, 0, 0.90)],
		"soft": 1.4, "kick": 0.12, "float": 0.16, "coax": Vector3(-0.20, 0.25, 0.1),
	},
}

var kind := "tank_recon"
var spec: Dictionary
var material: ShaderMaterial
var gear_material: ShaderMaterial
var body: Node3D
var hull: Node3D
var turret: Node3D
var gun: Node3D
var blade: Node3D
var wheels: Array[Node3D] = []
var chains: Array[MultiMesh] = []
var path := PackedVector2Array()
var path_length := 0.0
## Metres each chain has run.
var run := [0.0, 0.0]
var size := 1.0

var velocity := Vector3.ZERO
var last_velocity := Vector3.ZERO
var last_position := Vector3.ZERO
var turn := 0.0
var tilt := Vector2.ZERO
var tilt_speed := Vector2.ZERO
var recoil := 0.0
var recoil_speed := 0.0
var slide := 0.0
var turret_yaw := 0.0
var turret_speed := 0.0
var gun_pitch := 0.0
var clock := 0.0
var barrel := 0
var body_material: ShaderMaterial
var lamp: OmniLight3D


func build(id: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	wheels.clear()
	chains.clear()
	run = [0.0, 0.0]
	kind = id
	spec = KINDS[id]
	material = ComicLook.sculpt(id)
	body_material = material
	body = Node3D.new()
	add_child(body)
	var pieces := ComicLook.sculpt_scene(id, material)
	hull = _take(pieces, "hull", body)
	turret = _take(pieces, "turret", body)
	turret.position = spec.turret
	gun = _take(pieces, "gun", turret)
	gun.position = spec.gun
	blade = null
	if spec.has("blade"):
		blade = _take(pieces, "blade", body)
		blade.position = spec.blade
	pieces.free()
	if spec.has("wheels"):
		gear_material = ComicLook.sculpt("tank_gear")
		_build_tracks()
	else:
		lamp = OmniLight3D.new()
		lamp.light_color = Color("4fe6ff")
		lamp.light_energy = 1.6
		lamp.omni_range = 2.6
		lamp.position.y = 0.12
		add_child(lamp)
	scale = Vector3.ONE * size
	_layers(self)


func _take(from: Node, piece: String, to: Node3D) -> Node3D:
	var node := from.find_child(piece, true, false) as Node3D
	node.get_parent().remove_child(node)
	node.owner = null
	node.transform = Transform3D.IDENTITY
	to.add_child(node)
	return node


func _layers(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = 2
	for child in node.get_children():
		_layers(child)


# -- chains -----------------------------------------------------------------------------------------

func _build_tracks() -> void:
	var pieces := ComicLook.sculpt_scene("tank_gear", gear_material)
	var wheel: Mesh = (pieces.find_child("wheel", true, false) as MeshInstance3D).mesh
	var sprocket: Mesh = (pieces.find_child("sprocket", true, false) as MeshInstance3D).mesh
	var link: Mesh = (pieces.find_child("link", true, false) as MeshInstance3D).mesh
	pieces.free()
	_lay_path()
	for side: float in [1.0, -1.0]:
		var x: float = spec.track_x * side
		for z: float in spec.wheels:
			_wheel(wheel, Vector3(x, 0.17 + LINK_HALF, z), 0.17)
		_wheel(sprocket, Vector3(x, spec.sprocket.y, spec.sprocket.x), 0.152)
		_wheel(sprocket, Vector3(x, spec.idler.y, spec.idler.x), 0.152)
		var chain := MultiMesh.new()
		chain.transform_format = MultiMesh.TRANSFORM_3D
		chain.mesh = link
		chain.instance_count = roundi(path_length / PITCH)
		var node := MultiMeshInstance3D.new()
		node.multimesh = chain
		node.material_override = gear_material
		node.position.x = x
		node.custom_aabb = AABB(Vector3(-0.2, -0.1, -1.6), Vector3(0.4, 0.9, 3.2))
		add_child(node)
		chains.append(chain)
	_run_chains()


func _wheel(mesh: Mesh, at: Vector3, radius: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = gear_material
	node.position = at
	node.set_meta("radius", radius)
	node.set_meta("rest", at.y)
	node.set_meta("side", 0 if at.x > 0.0 else 1)
	add_child(node)
	wheels.append(node)


## The way of the chain in the side view (z, y): over the top to the front, down and back on the ground.
func _lay_path() -> void:
	var circles: Array[Vector3] = [Vector3(spec.idler.x, spec.idler.y, 0.150), Vector3(spec.sprocket.x, spec.sprocket.y, 0.150)]
	for z: float in [spec.wheels[0], spec.wheels[-1]]:
		circles.append(Vector3(z, 0.17 + LINK_HALF, 0.17))
	var from: Array[Vector2] = []
	var to: Array[Vector2] = []
	for i in 4:
		var a := circles[i]
		var b := circles[(i + 1) % 4]
		var way := Vector2(b.x - a.x, b.y - a.y)
		var long := way.length()
		way /= long
		var up := Vector2(-way.y, way.x)
		var lean := (a.z - b.z) / long
		var normal := way * lean + up * sqrt(1.0 - lean * lean)
		from.append(Vector2(a.x, a.y) + normal * (a.z + 0.013))
		to.append(Vector2(b.x, b.y) + normal * (b.z + 0.013))
	path = PackedVector2Array()
	for i in 4:
		for j in 25:
			var t := j / 25.0
			var p := from[i].lerp(to[i], t)
			if i == 0:
				# The upper run sags between the return rollers.
				p.y -= 0.030 * sin(t * PI) + 0.010 * sin(t * PI * 4.0)
			path.append(p)
		var mid := circles[(i + 1) % 4]
		var centre := Vector2(mid.x, mid.y)
		var a0 := (to[i] - centre).angle()
		var turned := wrapf((from[(i + 1) % 4] - centre).angle() - a0, -PI * 1.6, PI * 0.4)
		for j in 14:
			path.append(centre + Vector2.from_angle(a0 + turned * j / 14.0) * (mid.z + 0.013))
	path.append(path[0])
	path_length = 0.0
	for i in path.size() - 1:
		path_length += path[i].distance_to(path[i + 1])


func _run_chains() -> void:
	for side in chains.size():
		var chain := chains[side]
		var count := chain.instance_count
		var gap := path_length / count
		var at := fposmod(run[side], gap)
		var i := 0
		var start := 0.0
		for k in count:
			var goal := at + k * gap
			while i < path.size() - 2 and start + path[i].distance_to(path[i + 1]) < goal:
				start += path[i].distance_to(path[i + 1])
				i += 1
			var way := path[i + 1] - path[i]
			var long := maxf(way.length(), 0.0001)
			way /= long
			var p := path[i] + way * (goal - start)
			# Links lie with their back to the wheels: outside is away from them.
			var out := Vector3(0, way.x, -way.y)
			var ahead := Vector3(0, way.y, way.x)
			chain.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, -out, -ahead), Vector3(0, p.y, p.x)))


# -- movement ---------------------------------------------------------------------------------------

## `heading` and `aim` are angles around the vertical, `tracks` the metres both chains have run.
func drive(heading: float, spin: float, tracks: Vector2, aim: float, height: float, delta: float) -> void:
	clock += delta
	rotation.y = heading
	turn = spin
	var step := global_position - last_position
	last_position = global_position
	if step.length() < 3.0 and delta > 0.0:
		velocity = velocity.lerp(step / delta, 1.0 - exp(-14.0 * delta))
	var push := (velocity - last_velocity) / maxf(delta, 0.001)
	last_velocity = velocity
	var local := push * global_basis.orthonormalized()
	var pace := (velocity * global_basis.orthonormalized()).z
	# Nose up when it pulls away, down when it brakes; the outside of a bend sinks.
	var soft: float = spec.soft
	var goal := Vector2(clampf(-local.z * 0.010, -0.09, 0.09) * soft, clampf(turn * pace * 0.030, -0.10, 0.10) * soft)
	if spec.has("float"):
		var side := velocity * global_basis.orthonormalized()
		goal = Vector2(clampf(side.z * 0.022, -0.12, 0.12), clampf(-side.x * 0.030, -0.16, 0.16))
	for axis in 2:
		var swung := Springs.bounce(tilt[axis] - goal[axis], tilt_speed[axis], 9.0, 0.42, delta)
		tilt[axis] = swung[0] + goal[axis]
		tilt_speed[axis] = swung[1]
	var thrown := Springs.bounce(recoil, recoil_speed, 13.0, 0.40, delta)
	recoil = clampf(thrown[0], -0.6, 1.4)
	recoil_speed = thrown[1]
	slide = move_toward(slide, 0.0, delta * 3.4)

	var way := wrapf(aim - heading, -PI, PI)
	var laid := Springs.damp_angle(turret_yaw, turret_speed, way, 9.0, delta)
	turret_yaw = laid[0]
	turret_speed = laid[1]
	turret.rotation.y = turret_yaw
	gun_pitch = lerpf(gun_pitch, clampf(height, -0.16, 0.30), 1.0 - exp(-8.0 * delta))
	gun.rotation.x = -gun_pitch - slide * 0.03
	gun.position = spec.gun - Vector3(0, 0, slide * slide * float(spec.kick))

	# The shot shoves the hull away from the barrel.
	var shove := Vector2(cos(turret_yaw), sin(turret_yaw)) * recoil * 0.085
	var shake := absf(pace) * 0.0016
	var engine := 0.0012 + shake
	body.rotation = Vector3(tilt.x - shove.x + sin(clock * 31.0) * engine, 0, tilt.y + shove.y + sin(clock * 27.0) * engine)
	body.position.y = sin(clock * 39.0) * engine * 0.8
	if spec.has("float"):
		var hover: float = spec.float
		body.position.y = hover + sin(clock * 2.1) * 0.022
		body.rotation.z += sin(clock * 1.6) * 0.010
		if lamp:
			lamp.light_energy = 1.5 + sin(clock * 9.0) * 0.12 + absf(pace) * 0.2
	run[0] = tracks.x / size
	run[1] = tracks.y / size
	for wheel in wheels:
		var side: int = wheel.get_meta("side")
		wheel.rotation.x = run[side] / float(wheel.get_meta("radius"))
	_run_chains()


func fire(strength := 1.0) -> void:
	recoil_speed += 17.0 * strength
	slide = 1.0
	barrel = (barrel + 1) % (spec.muzzles as Array).size()


func muzzle_world() -> Vector3:
	return gun.global_transform * (spec.muzzles[barrel] as Vector3)


func coax_world() -> Vector3:
	return turret.global_transform * (spec.coax as Vector3)


func rest() -> void:
	velocity = Vector3.ZERO
	last_velocity = Vector3.ZERO
	tilt = Vector2.ZERO
	tilt_speed = Vector2.ZERO
	recoil = 0.0
	recoil_speed = 0.0
	turret_yaw = 0.0
	turret_speed = 0.0


## Knocked out: the turret hangs askew in its ring, the gun points at the ground.
func slump() -> void:
	turret.rotation = Vector3(0.09, 0.95, -0.10)
	turret.position.y -= 0.03
	gun.rotation.x = 0.17
	body.rotation = Vector3(0.02, 0, 0.045)
	body.position.y = 0.0


func show_damage(value: float) -> void:
	for node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).set_instance_shader_parameter("damage", value)
