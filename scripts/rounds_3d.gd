class_name Rounds3D
extends Node3D
## Draws everything that flies: a modelled round each, with a drawn flame, comet or lightning ball.
## One batch per kind, so a hundred shots cost as much as one.

const CAPACITY := 160
## Shots without a height of their own.
const HEIGHT := 0.8

## Colours of a trail: hot, middle, rim, how ragged, how fast, rings of air.
const FIRE := [Color(1.0, 0.95, 0.62), Color(1.0, 0.56, 0.10), Color(0.86, 0.17, 0.03), 0.6, 3.2, Color(1, 1, 1, 0)]
const TRACER := [Color(1.0, 0.97, 0.78), Color(1.0, 0.62, 0.14), Color(0.95, 0.27, 0.04), 0.25, 5.0, Color(1, 1, 1, 0)]
const BLAST := [Color(1.0, 0.95, 0.62), Color(1.0, 0.52, 0.09), Color(0.80, 0.15, 0.03), 0.7, 3.6, Color(0.95, 0.90, 0.82, 0.85)]
const PLASMA := [Color(0.92, 1.0, 1.0), Color(0.20, 0.96, 0.92), Color(0.02, 0.48, 0.58), 0.85, 3.0, Color(0.55, 1.0, 0.98, 0.9)]
const DANGER := [Color(1.0, 0.72, 0.62), Color(1.0, 0.05, 0.05), Color(0.42, 0.0, 0.04), 0.25, 4.0, Color(1, 1, 1, 0)]

## kind: model, its size, trail colours, trail width, trail from and to behind the middle, brightness
const LOOKS := {
	"gun": ["round_gun", 1.5, TRACER, 0.17, 0.10, 1.7, 2.4],
	"drone": ["round_gun", 1.2, TRACER, 0.13, 0.10, 1.2, 2.4],
	"turret": ["round_gun", 2.1, TRACER, 0.24, 0.16, 1.8, 2.4],
	"cannon": ["round_cannon", 1.45, BLAST, 0.80, 0.0, 2.1, 2.2],
	"rocket": ["missile", 1.45, FIRE, 0.42, 0.36, 1.7, 2.3],
	"swarm": ["missile", 0.95, FIRE, 0.28, 0.24, 1.2, 2.3],
	"shell": ["shell", 1.5, FIRE, 0.22, 0.40, 0.9, 2.0],
	"plasma": ["", 1.0, PLASMA, 1.15, -0.45, 2.5, 1.9],
	"orb": ["", 1.0, [], 2.3, 0.0, 0.0, 2.0],
	"spark": ["round_gun", 0.85, TRACER, 0.10, 0.08, 0.95, 2.4],
	"grenade": ["*gun_grenade", 1.7, FIRE, 0.09, 0.10, 0.7, 1.6],
	"enemy": ["", 1.0, DANGER, 0.38, -0.25, 1.5, 1.7],
}

var bodies := {}
var trails := {}
var used := {}


func _ready() -> void:
	var paint := ComicLook.shader_material("comic", {"paint": Color("6d7446"), "glow": 2.6, "rust": 0.05, "detail": 2.2})
	for kind: String in LOOKS:
		var look: Array = LOOKS[kind]
		if str(look[0]).begins_with("*"):
			# A sculpted model with textures of its own.
			var from := ComicLook.sculpt_scene(str(look[0]).substr(1))
			bodies[kind] = _batch((from.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, ComicLook.sculpt(str(look[0]).substr(1)), kind + "Body")
			from.free()
		elif look[0] != "":
			bodies[kind] = _batch(ComicLook.mesh(look[0]), paint, kind + "Body")
		if kind == "orb":
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE * look[3]
			trails[kind] = _batch(quad, ComicLook.shader_material("comic_orb", {"power": look[6]}), "Orb")
			continue
		var colors: Array = look[2]
		trails[kind] = _batch(_strip(look[3], look[4], look[5]), ComicLook.shader_material("comic_trail", {
			"hot": colors[0], "mid": colors[1], "rim": colors[2], "rag": colors[3], "flow": colors[4], "ring": colors[5], "power": look[6],
			"head": 0.24 if kind == "plasma" else 0.12,
		}), kind + "Trail")


static func kind_of(bullet: Dictionary) -> String:
	if bullet.get("singularity", false):
		return "orb"
	if bullet.get("plasma", false):
		return "plasma"
	if bullet.get("rocket", false):
		return "rocket"
	var visual: String = bullet.get("visual", "")
	return visual if LOOKS.has(visual) else "gun"


func count_of(kind: String) -> int:
	return (trails[kind] as MultiMeshInstance3D).multimesh.visible_instance_count


func update(bullets: Array, enemy_shots: Array) -> void:
	for kind: String in LOOKS:
		used[kind] = 0
	for bullet: Dictionary in bullets:
		var tilt := 0.0
		var velocity: Vector2 = bullet.vel
		if bullet.has("flight"):
			# A shell points along its arc.
			var done: float = 1.0 - bullet.life / bullet.flight
			tilt = atan2(WeaponLogic.LOB_HEIGHT * 4.0 * (1.0 - 2.0 * done), velocity.length() / 50.0 * bullet.flight)
		elif bullet.has("fall") and bullet.y != bullet.to_y:
			tilt = atan2(bullet.fall * 50.0, velocity.length())
		_put(kind_of(bullet), bullet.pos, float(bullet.get("y", HEIGHT)), velocity, tilt)
	for shot: Dictionary in enemy_shots:
		_put("enemy", shot.pos, 0.7, shot.vel, 0.0)
	for kind: String in LOOKS:
		for set: Dictionary in [bodies, trails]:
			if set.has(kind):
				set[kind].multimesh.visible_instance_count = used[kind]
				set[kind].visible = used[kind] > 0


## One of each below the floor, so that every pipeline exists before the first shot.
func prewarm() -> void:
	for kind: String in LOOKS:
		used[kind] = 0
		_put(kind, Vector2.ZERO, -3.0, Vector2.RIGHT, 0.0)
		for set: Dictionary in [bodies, trails]:
			if set.has(kind):
				set[kind].multimesh.visible_instance_count = 1


func _put(kind: String, pos: Vector2, y: float, velocity: Vector2, tilt: float) -> void:
	var slot: int = used[kind]
	if slot >= CAPACITY:
		return
	used[kind] = slot + 1
	# Noses point towards -z.
	var facing := Basis(Vector3.UP, atan2(velocity.x, velocity.y) + PI) * Basis(Vector3.RIGHT, tilt)
	var at := Vector3(pos.x / 50.0, y, pos.y / 50.0)
	if bodies.has(kind):
		bodies[kind].multimesh.set_instance_transform(slot, Transform3D(facing.scaled_local(Vector3.ONE * float(LOOKS[kind][1])), at))
	trails[kind].multimesh.set_instance_transform(slot, Transform3D(facing, at))


func _batch(mesh: Mesh, material: Material, title: String) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = CAPACITY
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 20, 120))
	add_child(node)
	return node


func _strip(width: float, from: float, to: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		surface.set_uv(corner)
		surface.add_vertex(Vector3((corner.y - 0.5) * width, 0, lerpf(from, to, corner.x)))
	return surface.commit()
