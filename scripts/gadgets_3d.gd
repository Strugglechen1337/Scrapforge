class_name Gadgets3D
extends Node3D
## Draws what SpecialWeapons has out in the arena: mines, flying discs and the jet of cold gas.

const MOST_DISCS := 24
## Metres above the ground.
const DISC_HEIGHT := 0.75

var mines: MultiMesh
var discs: MultiMesh
var jet: Node3D
var clock := 0.0


func _ready() -> void:
	var paint := ComicLook.shader_material("comic", {"rust": 0.25, "glow": 3.2, "detail": 1.4})
	mines = _batch("mine", paint, SpecialWeapons.MOST_MINES)
	discs = _batch("disc", paint, MOST_DISCS)


func _batch(model: String, material: Material, most: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ComicLook.mesh(model)
	mm.instance_count = most
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	# The box of the batch does not follow the instances.
	node.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 8, 120))
	add_child(node)
	return mm


## Cold gas in ice blue, blown along +x of the jet.
func _build_jet(effects: CombatEffects3D) -> void:
	jet = Node3D.new()
	add_child(jet)
	var ahead := Vector3(1, 0, 0)
	var gas := effects.soft_system(60, 0.55, false, true, effects.proc_material(ahead, 13, 6.5, 9.5, Vector3(0, 0.1, 0), 0.5, 0.95, CombatEffects3D.fade_ramp(Color(0.65, 0.92, 1.0, 0.42), Color(0.25, 0.62, 1.0, 0.22))))
	var fog := effects.soft_system(16, 0.9, false, false, effects.proc_material(ahead, 18, 3.5, 6.0, Vector3(0, -0.5, 0), 0.6, 1.1, CombatEffects3D.fade_ramp(Color(0.86, 0.95, 1.0, 0.30), Color(0.75, 0.88, 0.96, 0.18))))
	var flakes := effects.soft_system(26, 0.6, false, true, effects.proc_material(ahead, 17, 6.0, 11.0, Vector3(0, -2, 0), 0.06, 0.11, CombatEffects3D.fade_ramp(Color(1, 1, 1, 1), Color(0.6, 0.9, 1.0, 0.9)), false))
	for ps in [gas, fog, flakes]:
		jet.add_child(ps)


func update(game, delta: float) -> void:
	clock += delta
	var special: SpecialWeapons = game.special
	var count := mini(special.mines.size(), SpecialWeapons.MOST_MINES)
	for i in count:
		var mine := special.mines[i]
		# Hops out of the rack and lands flat.
		var t := clampf(mine.age / 0.3, 0.0, 1.0)
		var at: Vector2 = mine.from.lerp(mine.pos, t)
		var size := (0.8 + 0.12 * sin(mine.age * 9.0) * float(t >= 1.0)) * 1.25
		mines.set_instance_transform(i, Transform3D(Basis(Vector3.UP, mine.pos.x).scaled(Vector3.ONE * size), Vector3(at.x / 50.0, 0.02 + 0.8 * (1.0 - t) + 0.5 * sin(t * PI), at.y / 50.0)))
	mines.visible_instance_count = count
	count = mini(special.discs.size(), MOST_DISCS)
	for i in count:
		var disc := special.discs[i]
		var tilt := Basis(Vector3(disc.dir.x, 0, disc.dir.y), 0.18) * Basis(Vector3.UP, clock * 26.0)
		discs.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * disc.width / 15.0), Vector3(disc.pos.x / 50.0, DISC_HEIGHT, disc.pos.y / 50.0)))
	discs.visible_instance_count = count
	if ComicLook.lite():
		return
	if jet == null:
		if special.frost <= 0.0:
			return
		_build_jet(game.world_3d.effects_3d)
	if special.frost > 0.0:
		jet.position = special.frost_from
		jet.rotation.y = -special.frost_way.angle()
	for i in jet.get_child_count():
		var ps: GPUParticles3D = jet.get_child(i)
		ps.emitting = special.frost > 0.0
		(ps.process_material as ParticleProcessMaterial).spread = [13.0, 18.0, 17.0][i] * (3.6 if special.frost_wide else 1.0)
