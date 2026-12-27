class_name Debris3D
extends Node3D
## What an explosion throws around: dark lumps that bounce over the floor and glowing splinters.
## Two MultiMeshes in a ring: starting a piece writes one transform, its flight costs the processor nothing.

const CHUNKS := 90
const SPARKS := 240
## Pieces and splinters of an explosion with a reach of one metre, share of glowing ones, brightness of the stone.
const LOOKS := {
	"blast": [3.4, 9.0, 0.75, 0.1],
	"shrapnel": [3.0, 10.0, 0.5, 0.0],
	"inferno": [3.6, 9.0, 0.9, 0.1],
	"ground": [5.0, 5.0, 0.12, 0.9],
	"plasma": [0.0, 8.0, 0.0, 0.0],
	"shock": [0.0, 9.0, 0.0, 0.0],
	"ice": [5.5, 5.0, 0.0, 2.0],
}

var chunks: MultiMesh
var sparks: MultiMesh
var clock := 0.0
var next_chunk := 0
var next_spark := 0
var looks: Array[ShaderMaterial] = []
## Its own dice, so that what is drawn never changes what happens in the game.
var dice := RandomNumberGenerator.new()


func _ready() -> void:
	chunks = _swarm(_stone(), "debris", CHUNKS)
	var streak := QuadMesh.new()
	streak.size = Vector2.ONE
	sparks = _swarm(streak, "sparks", SPARKS)


func _swarm(mesh: Mesh, shader: String, most: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = most
	for i in most:
		many.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(-100.0, 0.01, 0.0), Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-45, -1, -35), Vector3(90, 14, 70))
	var look := ShaderMaterial.new()
	look.shader = load("res://scripts/%s.gdshader" % shader)
	look.render_priority = 7 if shader == "sparks" else 0
	node.material_override = look
	looks.append(look)
	add_child(node)
	return many


## An uneven lump of twenty faces, about one metre across.
func _stone() -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 6
	ball.rings = 2
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i in order:
		var p := points[i]
		tool.add_vertex(p * (1.0 + 0.35 * sin(p.x * 17.0 + p.y * 9.0) * cos(p.z * 13.0)))
	tool.generate_normals()
	return tool.commit()


## `reach` is the reach of the explosion in metres.
func burst(at: Vector3, kind: String, reach: float) -> void:
	var look: Array = LOOKS[kind]
	var pull := sqrt(reach)
	for i in mini(16, roundi(look[0] * reach * dice.randf_range(0.8, 1.2))):
		var way := Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(1.6, 5.2) * pull
		var speed := Vector3(way.x, dice.randf_range(3.2, 7.6) * pull, way.y)
		var size := dice.randf_range(0.07, 0.17) * (0.7 + 0.35 * reach)
		var heat := dice.randf_range(0.7, 1.0) if dice.randf() < look[2] else 0.0
		chunks.set_instance_transform(next_chunk, Transform3D(Basis(speed, Vector3(clock, dice.randf_range(1.1, 2.0), size), Vector3(dice.randf(), heat, look[3])), at))
		next_chunk = (next_chunk + 1) % CHUNKS
	var cold := 1.0 if kind in ["plasma", "shock", "ice"] else 0.0
	for i in mini(30, roundi(look[1] * reach * dice.randf_range(0.8, 1.2))):
		var way := Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(4.0, 14.0) * pull
		var speed := Vector3(way.x, dice.randf_range(0.5, 11.0) * pull, way.y)
		spark(at, speed, dice.randf_range(0.25, 0.65), dice.randf_range(0.035, 0.075), cold)


func spark(at: Vector3, speed: Vector3, time: float, size: float, cold := 0.0) -> void:
	sparks.set_instance_transform(next_spark, Transform3D(Basis(speed, Vector3(clock, time, size), Vector3(cold, 0.0, 0.0)), at))
	next_spark = (next_spark + 1) % SPARKS


func advance(delta: float) -> void:
	clock += delta
	for look in looks:
		look.set_shader_parameter("now", clock)
