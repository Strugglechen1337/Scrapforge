class_name FlameJet3D
extends MeshInstance3D
## One jet of burning fuel. It shoots out quickly, stays as long as somebody keeps asking for it and
## then sinks back into the nozzle.

const HOLD := 0.3
## Length and width of the picture in metres.
const SIZE := Vector2(4.6, 2.3)

static var _look: ShaderMaterial
static var _sheet: QuadMesh
var time := 0.0
var strength := 0.0
var sparks: GPUParticles3D


func _init() -> void:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = load("res://scripts/flame_jet.gdshader")
		_look.set_shader_parameter("book", load("res://assets/effects/jet.png"))
		_look.render_priority = 5
		_sheet = QuadMesh.new()
		_sheet.subdivide_width = 3
	mesh = _sheet
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-0.5, -2, -2), Vector3(2, 4, 4))
	visible = false


func burning() -> bool:
	return time > 0.0


## `way` points along the jet, `size` 1 is the flamethrower of the player.
func aim(at: Vector3, way: Vector3, size := 1.0) -> void:
	time = HOLD
	var along := way.normalized()
	var side := along.cross(Vector3.UP).normalized()
	transform = Transform3D(Basis(along * SIZE.x * size, side.cross(along) * SIZE.y * size, side), at)
	visible = true
	if sparks:
		sparks.emitting = true


func advance(delta: float) -> void:
	if not visible:
		return
	time -= delta
	strength = move_toward(strength, 1.0 if time > 0.0 else 0.0, delta * (7.0 if time > 0.0 else 4.5))
	set_instance_shader_parameter("strength", strength)
	if time <= 0.0:
		if sparks:
			sparks.emitting = false
		visible = strength > 0.0
