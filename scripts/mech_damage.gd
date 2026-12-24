class_name MechDamage
extends Node3D
## What pours out of a damaged mech: smoke first, then sparks, at the end open flames.

const SMOKES_FROM := 0.40
const SPARKS_FROM := 0.55
const BURNS_FROM := 0.70
## Places on the torso.
const TORN := Vector3(-0.30, 0.12, 0.30)
const CABLES_FROM := 0.60

var smoke: GPUParticles3D
var fire: GPUParticles3D
var sparks: GPUParticles3D
var ember: GPUParticles3D
var cables: Array[Node3D] = []
var next_spark := 0.0
var clock := 0.0


func _ready() -> void:
	var up := Vector3.UP
	smoke = _system(16, 1.25, ComicLook.shader_material("comic_puff", {"opacity": 0.85}), 0.62)
	smoke.process_material = _process_material(up, 14.0, Vector2(0.9, 1.7), Vector3(0, 0.9, 0), Vector2(0.55, 1.0), Color(0.30, 0.27, 0.25, 0.9), Color(0.15, 0.14, 0.14, 0.6))
	fire = _system(14, 0.5, ComicLook.shader_material("comic_fire", {"soot": 1.0}), 0.62)
	fire.process_material = _process_material(up, 16.0, Vector2(0.7, 1.4), Vector3(0, 1.4, 0), Vector2(0.5, 0.9), Color(1, 1, 1, 1), Color(1, 1, 1, 0.65))
	ember = _system(9, 0.45, ComicLook.shader_material("comic_fire", {"soot": 1.0}), 0.40)
	ember.process_material = fire.process_material
	# Flames stay on the mech, only the smoke is left behind.
	fire.local_coords = true
	ember.local_coords = true
	sparks = _system(10, 0.45, CombatEffects3D.soft_material(true), 0.11)
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.process_material = _process_material(Vector3(-0.6, 1, 0.2), 55.0, Vector2(2.0, 4.6), Vector3(0, -9, 0), Vector2(0.6, 1.2), Color(1, 0.92, 0.6), Color(1, 0.5, 0.12))


func update(damage: float, chassis: Dictionary, hand: Node3D, delta: float) -> void:
	clock += delta
	var home := global_transform.affine_inverse()
	# The left shoulder is the one that was hit worst.
	var shoulder: MeshInstance3D = chassis["shoulder_l"]
	var top := shoulder.get_aabb()
	var burning := home * shoulder.global_transform * (top.get_center() + Vector3(0, top.size.y * 0.42, 0))
	smoke.position = burning
	fire.position = burning
	ember.position = home * hand.global_transform * Vector3(0, 0.14, -0.22)
	ember.emitting = damage > BURNS_FROM + 0.06
	sparks.position = home * (chassis["torso"] as Node3D).global_transform * TORN
	# Another chassis took the old ones along.
	for i in range(cables.size() - 1, -1, -1):
		if not is_instance_valid(cables[i]):
			cables.remove_at(i)
	if damage > CABLES_FROM and cables.is_empty():
		_hang_cables(chassis, hand)
	for i in cables.size():
		if is_instance_valid(cables[i]):
			cables[i].visible = damage > CABLES_FROM
			cables[i].rotation = Vector3(sin(clock * 5.1 + i) * 0.12, 0.0, sin(clock * 3.7 + i * 2.0) * 0.16)
	smoke.emitting = damage > SMOKES_FROM
	smoke.amount_ratio = clampf((damage - SMOKES_FROM) * 2.2 + 0.3, 0.0, 1.0)
	fire.emitting = damage > BURNS_FROM
	next_spark -= delta
	if damage > SPARKS_FROM and next_spark <= 0.0:
		next_spark = randf_range(0.35, 1.5) * (1.4 - damage)
		sparks.restart()
		sparks.emitting = true


## The same for something without arms and shoulders: a tank. `at` is a place in the world.
func burn_at(at: Vector3, damage: float) -> void:
	position = at
	for system: GPUParticles3D in [smoke, fire, ember, sparks]:
		system.position = Vector3.ZERO
	smoke.emitting = damage > SMOKES_FROM
	smoke.amount_ratio = clampf((damage - SMOKES_FROM) * 2.2 + 0.3, 0.0, 1.0)
	fire.emitting = damage > BURNS_FROM
	ember.emitting = false


## Torn cables below the left arm, the breast plate and one knee.
func _hang_cables(chassis: Dictionary, hand: Node3D) -> void:
	for spot: Array in [["forearm_l", 0.95], ["torso", 0.85], ["thigh_r", 0.60]]:
		var part: MeshInstance3D = chassis[spot[0]]
		var box := part.get_aabb()
		var node := ComicLook.scene("torn_cables")
		node.position = Vector3(box.get_center().x * 0.8, box.position.y + box.size.y * 0.22, box.end.z - box.size.z * 0.28)
		if spot[0] == "forearm_l":
			node.position = hand.position + Vector3(0, -0.06, -0.10)
		elif spot[0] == "torso":
			node.position = Vector3(0.17, box.position.y + box.size.y * 0.24, box.end.z * 0.42)
		node.scale = Vector3.ONE * float(spot[1])
		part.add_child(node)
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = ComicLook.shader_material("comic", {"rust": 0.25})
			mesh.layers = part.layers
		cables.append(node)


func _system(amount: int, life: float, material: Material, size: float) -> GPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	var node := GPUParticles3D.new()
	node.draw_pass_1 = quad
	node.amount = amount
	node.lifetime = life
	node.emitting = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 9, 10))
	add_child(node)
	return node


func _process_material(way: Vector3, spread: float, speed: Vector2, pull: Vector3, size: Vector2, start: Color, middle: Color) -> ParticleProcessMaterial:
	var mat := ParticleProcessMaterial.new()
	mat.direction = way
	mat.spread = spread
	mat.initial_velocity_min = speed.x
	mat.initial_velocity_max = speed.y
	mat.gravity = pull
	mat.scale_min = size.x
	mat.scale_max = size.y
	mat.scale_curve = CombatEffects3D.grow_curve()
	mat.color_ramp = CombatEffects3D.fade_ramp(start, middle)
	return mat
