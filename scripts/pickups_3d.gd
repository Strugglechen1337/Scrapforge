class_name Pickups3D
extends Node3D
## Loot crates, repair kits, experience points and the saw blades that circle the mech.

const MAX_CRATES := 4
const MAX_BLADES := 6
const OPEN_TIME := 2.6
const MAX_GOLDEN := 3
const GOLD := Color("ffc03a")

var crates: Array[Node3D] = []
var golden: Array[Node3D] = []
var kits: Array[Node3D] = []
var blades: Array[Node3D] = []
## Stays behind for a moment with its lid up after the mech took the content.
var opened: Node3D
var opened_left := 0.0
var points: XpView
var magnet: Node3D
var plain_case: Material
var gold_case: Material
## Always turned to the camera around its own axis, brightest at the foot.
const BEACON := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
void vertex() {
	vec3 to = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 facing = mat4(vec4(side * size, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(to * size, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}
void fragment() {
	// At the very edge UV can run past 0 and 1, and the power of a negative number is no number.
	float across = clamp(1.0 - abs(UV.x - 0.5) * 2.0, 0.0, 1.0);
	float up = clamp(1.0 - UV.y, 0.0, 1.0);
	float core = pow(across, 5.0) * 0.8 + pow(across, 2.0) * 0.25;
	ALBEDO = tint;
	ALPHA = core * pow(1.0 - up, 1.6) * smoothstep(0.0, 0.05, up) * 0.75;
}
"""


func _ready() -> void:
	var case := ComicLook.shader_material("comic", {"paint": Color("4f4a52"), "rust": 0.3, "detail": 1.4})
	for i in range(MAX_CRATES + 1):
		var crate := ComicLook.scene("loot_crate")
		for part in crate.find_children("*", "MeshInstance3D", true, false):
			part.material_override = case
		crate.scale = Vector3.ONE * 1.15
		_light(crate, Color("c65cff"), 2.4)
		add_child(crate)
		crates.append(crate)
	opened = crates.pop_back()
	plain_case = case
	gold_case = ComicLook.shader_material("comic", {"paint": Color("c98a1e"), "rust": 0.08, "detail": 1.4})
	for i in MAX_GOLDEN:
		var crate := ComicLook.scene("loot_crate")
		_paint(crate, gold_case)
		crate.scale = Vector3.ONE * 1.45
		_light(crate, GOLD, 3.4)
		crate.add_child(_beacon())
		add_child(crate)
		golden.append(crate)
	var olive := ComicLook.shader_material("comic", {"paint": ComicLook.OLIVE, "rust": 0.2, "detail": 1.6})
	for i in range(WeaponLogic.MAX_KITS):
		var kit := _single("repair_kit", olive)
		kit.scale = Vector3.ONE * 1.25
		_light(kit, Color("54ff48"), 1.1)
		kits.append(kit)
	var steel := ComicLook.shader_material("comic", {"rust": 0.12, "detail": 1.6})
	for i in range(MAX_BLADES):
		blades.append(_single("saw_blade", steel))
	magnet = _single("magnet", ComicLook.shader_material("comic", {"paint": Color("b3261e"), "rust": 0.1, "detail": 1.6}))
	magnet.scale = Vector3.ONE * 1.9
	_light(magnet, Color("33f5ff"), 2.0)
	points = XpView.new()
	add_child(points)
	# One of each is drawn while the game loads, so nothing compiles during a fight.
	for node: Node3D in crates.slice(1) + golden.slice(1) + kits.slice(1) + blades.slice(1):
		node.visible = false


func _single(model: String, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ComicLook.mesh(model)
	node.material_override = material
	add_child(node)
	return node


func _light(node: Node3D, color: Color, energy: float) -> void:
	if OS.has_feature("mobile"):
		return
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 4.0
	light.position = Vector3(0, 1.2, 0)
	node.add_child(light)


func _paint(crate: Node3D, material: Material) -> void:
	for part in crate.find_children("*", "MeshInstance3D", true, false):
		part.material_override = material


## A shaft of light that shows a golden crate from across the square.
func _beacon() -> MeshInstance3D:
	var shaft := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 7.0)
	shaft.mesh = quad
	var shader := Shader.new()
	shader.code = BEACON
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tint", GOLD)
	shaft.material_override = material
	shaft.position.y = 3.5
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shaft


func open_at(at: Vector2, gold := false) -> void:
	_paint(opened, gold_case if gold else plain_case)
	opened.position = Vector3(at.x / 50.0, 0.0, at.y / 50.0)
	opened.rotation.y = 0.5
	opened_left = OPEN_TIME


func update(game, delta: float) -> void:
	var turn := Time.get_ticks_msec() * 0.0012
	for i in crates.size():
		crates[i].visible = i < game.crates.size()
		if crates[i].visible:
			crates[i].position = Vector3(game.crates[i].x / 50.0, 0.04, game.crates[i].y / 50.0)
			crates[i].rotation.y = turn
	for i in golden.size():
		golden[i].visible = i < game.golden.size()
		if golden[i].visible:
			golden[i].position = Vector3(game.golden[i].x / 50.0, 0.06 + absf(sin(turn * 2.2)) * 0.10, game.golden[i].y / 50.0)
			golden[i].rotation.y = turn * 0.8
	for i in kits.size():
		kits[i].visible = i < game.kits.size()
		if kits[i].visible:
			kits[i].position = Vector3(game.kits[i].x / 50.0, 0.18 + sin(turn * 2.6 + i) * 0.08, game.kits[i].y / 50.0)
			kits[i].rotation.y = turn * 0.9 + i
	magnet.visible = not game.magnets.is_empty()
	if magnet.visible:
		magnet.position = Vector3(game.magnets[0].x / 50.0, 0.65 + sin(turn * 3.0) * 0.12, game.magnets[0].y / 50.0)
		magnet.rotation.y = turn * 1.6
	points.update(game.motes, game.player, turn)
	opened_left = maxf(0.0, opened_left - delta)
	opened.visible = opened_left > 0.0
	if opened.visible:
		var lid := opened.find_child("lid", true, false) as Node3D
		lid.rotation.x = -1.9 * ease(clampf((OPEN_TIME - opened_left) / 0.35, 0.0, 1.0), 0.4)
		opened.scale = Vector3.ONE * 1.15 * clampf(opened_left / 0.3, 0.01, 1.0)
	# The blades fly where run_simulation.gd lets them cut.
	var orbit: Dictionary = RunSimulation.saw_orbit(game)
	for i in blades.size():
		blades[i].visible = i < orbit.count
		if blades[i].visible:
			var at: Vector2 = game.player + Vector2.from_angle(game.elapsed * orbit.speed + TAU * i / orbit.count) * orbit.radius
			blades[i].position = Vector3(at.x / 50.0, 0.55, at.y / 50.0)
			blades[i].basis = (Basis(Vector3.UP, game.elapsed * -16.0) * Basis(Vector3.BACK, PI / 2.0)).scaled(Vector3.ONE * orbit.reach / 50.0 / 0.26)
