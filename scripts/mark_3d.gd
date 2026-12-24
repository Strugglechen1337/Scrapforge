class_name Mark3D
extends MeshInstance3D
## A flat picture on the ground for the phone renderer. It draws at most eight decals per object, and
## the whole floor is one object: with more of them they flash on and off with every shot. It does not
## read the depth of the picture either, which flickers on some phones.

const HEIGHT := 0.012
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
instance uniform vec4 tint = vec4(1.0);
void fragment() {
	vec4 ink = texture(picture, UV) * tint;
	// As bright as the sunlit ground around it.
	ALBEDO = ink.rgb * vec3(1.55, 1.25, 0.95);
	ALPHA = ink.a;
}
"""

static var _shader: Shader
static var _materials := {}

var size := Vector3.ONE:
	set(value):
		size = value
		scale = Vector3(value.x, 1.0, value.z)
var modulate := Color.WHITE:
	set(value):
		modulate = value
		set_instance_shader_parameter("tint", value)


static func needed() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile"


## A decal on the floor, or its stand-in on phones. Both have `size` and `modulate`.
static func floor_mark(picture: Texture2D, layer: int) -> Node3D:
	if not needed():
		var decal := Decal.new()
		decal.texture_albedo = picture
		decal.cull_mask = layer
		return decal
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	if not _materials.has(picture):
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("picture", picture)
		mat.render_priority = -20
		_materials[picture] = mat
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.center_offset = Vector3(0, HEIGHT, 0)
	var mark := Mark3D.new()
	mark.mesh = plane
	mark.material_override = _materials[picture]
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark
