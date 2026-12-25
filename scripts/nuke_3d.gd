class_name Nuke3D
extends Node3D
## Shows Nuke: the launch box to collect, the missile with its smoke, and the mushroom cloud.

const TRAIL := 34
const TOP := 34.0
## Half the width of the picture of the cloud in metres, and how its 16 pages are spread over its life. Must
## match NUKE_PACE in tools/effects/blast_render.gd.
const CLOUD_REACH := 5.4
const CLOUD_PACE := 1.7
const HATCH_TIME := 0.55

var box: MeshInstance3D
var missile: MeshInstance3D
var aim: MeshInstance3D
var front: MeshInstance3D
var cloud: MeshInstance3D
var smoke: MultiMesh
var lamp: OmniLight3D
var glint: OmniLight3D


func _ready() -> void:
	var paint := ComicLook.shader_material("comic", {"paint": Color("737a4e"), "accent": Color("e8a31c"), "rust": 0.16, "detail": 1.5})
	box = _part(ComicLook.mesh("silo"), paint)
	missile = _part(ComicLook.mesh("nuke"), paint)
	if not OS.has_feature("mobile"):
		glint = OmniLight3D.new()
		glint.light_color = Color("ffb03a")
		glint.light_energy = 2.4
		glint.omni_range = 4.5
		glint.position = Vector3(0, 1.9, 0)
		box.add_child(glint)
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	aim = _part(flat, ComicLook.shader_material("nuke_ground", {"mode": 0}))
	front = _part(flat, ComicLook.shader_material("nuke_ground", {"mode": 1}))
	var picture := ComicLook.shader_material("comic_book", {"book": load("res://assets/effects/nuke.png"), "seat": 0.17, "glow": 0.25, "grid": 4.0})
	picture.render_priority = 7
	cloud = _part(QuadMesh.new(), picture)
	cloud.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2.5, 2))
	for node: MeshInstance3D in [aim, front, cloud]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke = _billows("puff", {"opacity": 0.98}, TRAIL)
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffb464")
	lamp.omni_range = 26.0
	lamp.visible = false
	add_child(lamp)
	# Drawn once while the game loads, so nothing compiles in the middle of a fight.
	cloud.position = Vector3(0, -30, 0)
	for i in smoke.instance_count:
		_puff(smoke, i, Vector3(0, -3, 0), 0.5, Color.WHITE)


func _billows(shader: String, values: Dictionary, count: int) -> MultiMesh:
	var quad := QuadMesh.new()
	quad.material = ComicLook.shader_material(shader, values)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = quad
	multi.instance_count = count
	multi.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 50, 120))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multi


func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
	return node


func _puff(multi: MultiMesh, i: int, at: Vector3, size: float, color: Color) -> void:
	multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(size, 0.001)), at))
	multi.set_instance_color(i, color)


func update(game) -> void:
	var nuke: Nuke = game.nuke
	var flying := nuke.active() and not nuke.landed()
	var landed := nuke.landed()
	var lying := not nuke.pickups.is_empty()
	aim.visible = flying
	front.visible = landed and nuke.wave < Nuke.WAVE_REACH * 0.6
	cloud.visible = landed
	lamp.visible = landed and nuke.since_impact() < 1.6
	smoke.visible_instance_count = -1 if flying else 0
	if glint:
		glint.visible = not nuke.active()
	var goal := Vector3(nuke.target.x / 50.0, 0.0, nuke.target.y / 50.0)
	# On the floor the box shows its warhead; during the launch it sits on the back of the mech.
	box.visible = lying or (nuke.active() and nuke.time < Nuke.CLIMB + 0.25)
	missile.visible = lying or flying
	if nuke.active():
		var grown := ease(clampf(nuke.time / 0.18, 0.0, 1.0), 0.4) * clampf((Nuke.CLIMB + 0.25 - nuke.time) / 0.25, 0.0, 1.0)
		box.position = Vector3(game.player.x / 50.0, 1.55, game.player.y / 50.0)
		box.rotation = Vector3(0, 0.5, 0)
		box.scale = Vector3.ONE * maxf(grown * 0.95, 0.01)
		if flying:
			_fly(nuke, goal)
		else:
			_cloud(nuke, goal)
	elif lying:
		var spot := nuke.pickups[0] / 50.0
		box.position = Vector3(spot.x, 0.0, spot.y)
		box.rotation = Vector3(0, 0.75, 0)
		box.scale = Vector3.ONE * 1.35
		missile.scale = Vector3.ONE * (1.45 + 0.05 * sin(game.elapsed * 4.0))
		missile.position = box.transform * Vector3(0, 0.62 + 0.03 * sin(game.elapsed * 2.0), 0.10)
		missile.basis = (Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, -0.55)).scaled(missile.scale)


func _path(nuke: Nuke, goal: Vector3, t: float) -> Vector3:
	var start := Vector3(nuke.from.x / 50.0, 2.1, nuke.from.y / 50.0)
	if t < Nuke.CLIMB:
		return start + Vector3(0, pow(t / Nuke.CLIMB, 2.6) * TOP, 0)
	return Vector3(goal.x, lerpf(TOP, 0.6, clampf((t - Nuke.CLIMB) / Nuke.DIVE, 0.0, 1.0)), goal.z)


func _fly(nuke: Nuke, goal: Vector3) -> void:
	var falling := nuke.time >= Nuke.CLIMB
	missile.position = _path(nuke, goal, nuke.time)
	missile.basis = (Basis(Vector3.RIGHT, PI if falling else 0.0) * Basis(Vector3.UP, nuke.time * 5.0)).scaled(Vector3.ONE * 1.5)
	var close := clampf(nuke.time / (Nuke.CLIMB + Nuke.DIVE), 0.0, 1.0)
	aim.position = goal + Vector3(0, 0.05, 0)
	aim.scale = Vector3.ONE * lerpf(5.0, 2.2, close)
	aim.rotation.y = nuke.time * 1.6
	for i in TRAIL:
		# Every puff was left behind at its own moment.
		var born := nuke.time - (i + 1) * 0.028
		if born < (Nuke.CLIMB if falling else 0.0):
			_puff(smoke, i, Vector3(0, -6, 0), 0.0, Color.TRANSPARENT)
			continue
		var old := (i + 1.0) / TRAIL
		var away := Vector3(sin(i * 2.4), 0.0, cos(i * 2.4)) * old * 0.55
		var color := Color(1.0, 0.80, 0.42).lerp(Color(0.55, 0.52, 0.50), minf(old * 3.0, 1.0))
		color.a = 1.0 - old * old
		_puff(smoke, i, _path(nuke, goal, born) + away, 0.7 + old * 1.9, color)


func _cloud(nuke: Nuke, goal: Vector3) -> void:
	var t := nuke.since_impact()
	front.position = goal + Vector3(0, 0.07, 0)
	front.scale = Vector3.ONE * maxf(nuke.wave / 50.0, 0.1)
	front.set_instance_shader_parameter("fade", clampf(1.0 - nuke.wave / (Nuke.WAVE_REACH * 0.6), 0.0, 1.0))
	lamp.position = goal + Vector3(0, 3.5, 0)
	lamp.light_energy = 14.0 * pow(clampf(1.0 - t / 1.6, 0.0, 1.0), 2.0)
	cloud.position = goal + Vector3(0, 0.2, 0)
	cloud.scale = Vector3.ONE * CLOUD_REACH * 2.0
	cloud.set_instance_shader_parameter("page", 15.0 * pow(clampf(t / Nuke.CLOUD, 0.0, 1.0), 1.0 / CLOUD_PACE))
