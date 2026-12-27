class_name ComicLook
extends RefCounted
## Materials and models of the comic style. The models come from tools/blender/concept.

const DIR := "res://assets/comic/"
const OLIVE := Color("7d7f58")

## Enemies are real steel, not drawings. On the PC they are painted right after the ink lines, which
## never see them that way; the phone has no ink.
const REAL := ["sculpt_swarm", "swarm_wreck", "sculpt_boss"]

static var _meshes := {}
static var _grunge: Texture2D
static var _shaders := {}


## Phones that cannot run the full renderer. Everyone else sees and feels the same fight.
static func lite() -> bool:
	return OS.has_feature("mobile") and RenderingServer.get_rendering_device() == null


static func shader_material(shader: String, params := {}) -> ShaderMaterial:
	if _grunge == null:
		_grunge = load(DIR + "grunge.png")
	if not _shaders.has(shader):
		var made: Shader = load("res://scripts/" + shader + ".gdshader")
		if shader in REAL and not OS.has_feature("mobile"):
			var code := made.code
			made = Shader.new()
			made.code = code.replace("shader_type spatial;", "shader_type spatial;\n#define AFTER_INK")
		_shaders[shader] = made
	var mat := ShaderMaterial.new()
	mat.shader = _shaders[shader]
	if shader in REAL and not OS.has_feature("mobile"):
		mat.render_priority = -110
	if shader in ["puff", "lick"]:
		mat.set_shader_parameter("book", load("res://assets/effects/%s.png" % shader))
	elif shader != "ink_outline":
		mat.set_shader_parameter("grunge", _grunge)
	for key: String in params:
		mat.set_shader_parameter(key, params[key])
	return mat


const SCULPTS := "res://assets/sculpt/"


## What is painted after the ink casts no shadow of its own (the engine takes it for glass). A twin that
## is nothing but a shadow does it. Null where the machine can do it itself.
static func shadow_twin(node: GeometryInstance3D, shader: String) -> GeometryInstance3D:
	if OS.has_feature("mobile") or lite():
		return null
	var twin: GeometryInstance3D
	if node is MultiMeshInstance3D:
		twin = MultiMeshInstance3D.new()
		twin.multimesh = node.multimesh
	else:
		twin = MeshInstance3D.new()
		twin.mesh = node.mesh
	var mat := (node.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	mat.shader = load("res://scripts/" + shader + ".gdshader")
	mat.render_priority = 0
	twin.name = "Shadow"
	twin.material_override = mat
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(twin)
	return twin


## Material of a sculpted model. Every model has its own three textures.
static func sculpt(model: String, params := {}) -> ShaderMaterial:
	var mat := shader_material("sculpt", params)
	mat.set_shader_parameter("colour", load(SCULPTS + model + "_a.webp"))
	mat.set_shader_parameter("relief", load(SCULPTS + model + "_n.webp"))
	mat.set_shader_parameter("mask", load(SCULPTS + model + "_m.webp"))
	return mat


## Gives a mech's material the textures of its body.
static func sculpt_mech(mat: ShaderMaterial, model: String) -> void:
	for entry: Array in [["colour", "_a"], ["relief", "_n"], ["mask", "_m"], ["zones", "_z"]]:
		mat.set_shader_parameter(entry[0], load(SCULPTS + model + entry[1] + ".webp"))


static func sculpt_scene(model: String, mat: Material = null) -> Node3D:
	var node := (load(SCULPTS + model + ".glb") as PackedScene).instantiate() as Node3D
	if mat:
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			part.material_override = mat
	return node


static func scene(model: String) -> Node3D:
	return (load(DIR + model + ".glb") as PackedScene).instantiate() as Node3D


## Mesh of a model that consists of a single part.
static func mesh(model: String) -> Mesh:
	if not _meshes.has(model):
		var root := scene(model)
		var found := root.find_children("*", "MeshInstance3D", true, false)
		_meshes[model] = (found[0] as MeshInstance3D).mesh
		root.free()
	return _meshes[model]


## Paint job of the player's mech and weapons for a skin.
static func apply_skin(mat: ShaderMaterial, skin: Resource) -> void:
	var armour: Color = skin.armor_color if skin else OLIVE
	mat.set_shader_parameter("paint", armour)
	var own: bool = skin != null and skin.camo_color.a > 0.0
	mat.set_shader_parameter("camo", skin.camo_color if own else armour.darkened(0.34).lerp(Color("4a5236"), 0.25))
	mat.set_shader_parameter("camo_light", skin.camo_light_color if own else armour.lerp(Color("a89a72"), 0.55))
	mat.set_shader_parameter("camo_amount", 0.0 if skin and not skin.camouflage else skin.camo_amount if skin else 1.0)
	mat.set_shader_parameter("camo_size", skin.camo_size if skin else 0.8)
	mat.set_shader_parameter("second", skin.second_color if skin and skin.second_color.a > 0.0 else armour.darkened(0.12))
	mat.set_shader_parameter("lights", skin.light_color if skin else Color(0.36, 0.9, 0.97, 0.0))
	mat.set_shader_parameter("accent", skin.accent_color if skin else Color("c56a24"))


## Materials for weapon modules: "comic" for models with vertex data, the rest for the older
## ones, keyed by the material names in those files.
static func gear(skin: Resource, evolved := false) -> Dictionary:
	var set := {}
	var classes := {
		"comic": [-1, Color.WHITE], "mat_metal": [0, Color.WHITE], "mat_dark": [1, Color("4a4844")], "mat_accent": [4, Color.WHITE],
		"mat_glow": [3, Color("ff7a26")], "mat_cyan": [3, Color("3fe8ee")], "mat_red": [3, Color("ff2a1c")], "steel": [1, Color("8d8a83")],
	}
	for key: String in classes:
		var mat := shader_material("comic", {"detail": 1.6, "rust": 0.2, "hot_metal": 1.5, "fixed_class": float(classes[key][0]), "fixed_base": classes[key][1]})
		apply_skin(mat, skin)
		if evolved:
			mat.set_shader_parameter("accent", Color("8d3fd0"))
			mat.set_shader_parameter("glow_tint", Color("c65cff"))
			if key == "mat_glow":
				mat.set_shader_parameter("fixed_base", Color.WHITE)
		set[key] = mat
	return set


## Full-screen quad that draws the ink lines behind all transparent effects.
static func outline() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var node := MeshInstance3D.new()
	node.name = "InkOutline"
	node.mesh = quad
	node.extra_cull_margin = 16384.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := shader_material("ink_outline")
	mat.render_priority = -120
	node.material_override = mat
	return node
