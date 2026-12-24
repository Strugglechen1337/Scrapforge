class_name XpView
extends Node3D
## Draws XpMotes: one model per kind, and behind it a glow that becomes a comet on the way to the mech.

const MODELS := ["xp_shard", "xp_orb", "xp_core", "xp_ring"]
const SIZES := [0.85, 0.72, 0.80, 0.92]
## The glow quad is much larger than the model: lightning and tail need the room.
const GLOW := [0.80, 1.25, 1.9, 2.2]
const LIFT := [0.30, 0.36, 0.42, 0.52]
## What lies beyond this many metres from the player calms down: no lightning, a dimmer glow.
const LIVELY := Vector2(5.0, 9.0)
const MANY := [XpMotes.CAPACITY, 140, 60, 40]

var models: Array[MultiMesh] = []
var glow: MultiMesh


func _ready() -> void:
	var metal := ComicLook.shader_material("comic", {"rust": 0.2, "detail": 2.2, "glow": 1.5})
	for i in MODELS.size():
		models.append(_field(ComicLook.mesh(MODELS[i]), metal, MANY[i], false))
	glow = _field(QuadMesh.new(), ComicLook.shader_material("mote"), XpMotes.CAPACITY, true)
	# All of them are drawn once while the game loads, so nothing compiles during a fight.
	for i in models.size():
		models[i].set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(i - 2, 0.4, 2)))
		glow.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i - 2, 0.4, 2)))
		glow.set_instance_custom_data(i, Color(i, 0, 0, 0))
	glow.visible_instance_count = models.size()


func _field(mesh: Mesh, material: Material, count: int, custom: bool) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = custom
	multi.mesh = mesh
	multi.instance_count = count
	multi.visible_instance_count = 1
	multi.custom_aabb = AABB(Vector3(-40, -1, -28), Vector3(80, 5, 56))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multi


func update(motes: XpMotes, player: Vector2, turn: float) -> void:
	var used := [0, 0, 0, 0]
	glow.visible_instance_count = motes.size()
	for i in motes.size():
		var at := motes.pos[i]
		var what := motes.kind[i]
		var flies := motes.flying[i] == 1
		var spot := Vector3(at.x / 50.0, LIFT[what] + 0.05 * sin(turn * 3.0 + at.x) + motes.height(i, player), at.y / 50.0)
		var way := (player - at).normalized() if flies else Vector2.ZERO
		glow.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.7 if flies else GLOW[what])), spot))
		glow.set_instance_custom_data(i, Color(what, 1.0, way.x, way.y) if flies else Color(what, 0.0, 1.0 - smoothstep(LIVELY.x, LIVELY.y, at.distance_to(player) / 50.0), 0.0))
		if flies or used[what] >= MANY[what]:
			continue
		var spin := Basis(Vector3.UP, turn * (0.8 + 0.5 * what) + at.x * 0.07)
		if what == XpMotes.ORB or what == XpMotes.RING:
			spin = Basis(Vector3(0.4, 0.0, 0.9).normalized(), turn * 1.1 + at.y * 0.05) * spin
		models[what].set_instance_transform(used[what], Transform3D(spin.scaled(Vector3.ONE * SIZES[what]), spot))
		used[what] += 1
	for i in models.size():
		models[i].visible_instance_count = used[i]
