class_name MechDamage
extends Node3D
## What a damaged machine shows on top of dents and soot. Light damage: a spark now and then. Medium:
## thin smoke. Heavy: flames on shoulder and arm, dark smoke. Destroyed: the wreck burns.

const SMOKES := Vector2(0.32, 0.50)
const BURNS := Vector2(0.58, 0.76)
const SPARKS_FROM := 0.10
const WRECK := 0.97
const CABLES_FROM := 0.60
## Places on the torso.
const TORN := Vector3(-0.30, 0.12, 0.30)

## Fires of the world this machine stands in.
var blaze: Blaze3D
var sparks: GPUParticles3D
var cables: Array[Node3D] = []
var next_spark := 1.0
var clock := 0.0
var seed_ := randf() * 40.0


func _ready() -> void:
	sparks = GPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.11
	quad.material = CombatEffects3D.soft_material(true)
	sparks.draw_pass_1 = quad
	sparks.amount = 12
	sparks.lifetime = 0.5
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.emitting = false
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 9, 10))
	sparks.process_material = _process_material(Vector3(-0.6, 1, 0.2), 55.0, Vector2(2.0, 4.6), Vector3(0, -9, 0), Vector2(0.6, 1.2), Color(1, 0.92, 0.6), Color(1, 0.5, 0.12))
	add_child(sparks)
	var above := get_parent()
	while above and not above is ScrapWorld3D:
		above = above.get_parent()
	if above:
		blaze = above.blaze


func update(damage: float, chassis: Dictionary, hand: Node3D, delta: float) -> void:
	clock += delta
	var grown := global_basis.get_scale().x
	# The left shoulder is the one that was hit worst.
	var worst := _top_of(chassis["shoulder_l"])
	var other := _top_of(chassis["shoulder_r"])
	var fist: Vector3 = hand.global_transform * Vector3(0, 0.14, -0.22)
	var torso := chassis["torso"] as Node3D
	var chest: Vector3 = torso.global_transform * TORN
	var feet: Vector3 = (chassis["foot_r"] as Node3D).global_position
	# Another chassis took the old ones along.
	for i in range(cables.size() - 1, -1, -1):
		if not is_instance_valid(cables[i]):
			cables.remove_at(i)
	if damage > CABLES_FROM and cables.is_empty():
		_hang_cables(chassis, hand)
	for i in cables.size():
		cables[i].visible = damage > CABLES_FROM
		cables[i].rotation = Vector3(sin(clock * 2.6 + i) * 0.12, 0.0, sin(clock * 1.9 + i * 2.0) * 0.16)
	_spark(damage, [worst, fist, feet, chest], delta)
	if blaze == null or not is_visible_in_tree():
		return
	var smoky := smoothstep(SMOKES.x, SMOKES.y, damage)
	var burning := smoothstep(BURNS.x, BURNS.y, damage)
	var light := lerpf(2.1, 1.0, burning)
	if damage >= WRECK:
		var back: Vector3 = torso.global_transform * Vector3(0.05, 0.34, -0.12)
		blaze.burn(back, 1.05 * grown, seed_, 0.0)
		blaze.burn(worst, 0.60 * grown, seed_ + 1.0, 0.0)
		blaze.burn(global_transform * Vector3(-0.62, 0.02, -0.35), 0.75 * grown, seed_ + 2.0, 0.0)
		blaze.fume(back + Vector3(0, 0.25, 0), 1.9 * grown, seed_, 0.0)
		blaze.fume(fist, 0.75 * grown, seed_ + 1.0, 0.0, 1.8)
		return
	blaze.fume(worst, (0.62 * smoky + 0.62 * burning) * grown, seed_, 0.0, light)
	blaze.fume(fist, 0.50 * smoky * grown, seed_ + 1.0, 0.0, light)
	blaze.burn(worst, 0.66 * burning * grown, seed_, 0.0)
	blaze.burn(fist, 0.34 * burning * grown, seed_ + 1.0, 0.0)
	blaze.burn(other, 0.42 * smoothstep(0.70, 0.86, damage) * grown, seed_ + 2.0, 0.0)


## The same for a tank: first the luggage at the back smoulders, then the engine burns.
func update_tank(tank: Tank3D, damage: float, delta: float) -> void:
	var place := tank.global_transform
	var grown := place.basis.get_scale().x
	var rear: Vector3 = place * Vector3(0.28, 0.72, -0.72)
	var side: Vector3 = place * Vector3(0.52, 0.55, -0.35)
	var bow: Vector3 = place * Vector3(-0.42, 0.52, 0.85)
	_spark(damage, [tank.turret.global_transform * Vector3(0.2, 0.25, -0.2), rear, place * Vector3(0.62, 0.2, 0.1)], delta)
	if blaze == null:
		return
	if damage >= 0.94:
		blaze.burn(bow, 0.55 * grown, seed_, 0.0)
		blaze.burn(rear, 0.75 * grown, seed_ + 1.0, 0.0)
		blaze.fume(bow, 0.8 * grown, seed_, 0.0, 1.9)
		blaze.fume(rear + Vector3(0, 0.2, 0), 1.7 * grown, seed_ + 1.0, 0.0)
		blaze.fume(tank.turret.global_transform * Vector3(-0.1, 0.25, 0), 0.7 * grown, seed_ + 2.0, 0.0, 1.9)
		return
	var smoky := smoothstep(SMOKES.x, SMOKES.y, damage)
	var burning := smoothstep(BURNS.x, BURNS.y, damage)
	blaze.burn(rear, (0.34 * smoky + 0.62 * burning) * grown, seed_, 0.0)
	blaze.burn(side, 0.62 * burning * grown, seed_ + 1.0, 0.0)
	blaze.fume(rear + Vector3(0, 0.12, 0), (0.72 * smoky + 0.95 * burning) * grown, seed_, 0.0, lerpf(1.7, 1.0, burning))


static func _top_of(part: MeshInstance3D) -> Vector3:
	var box := part.get_aabb()
	return part.global_transform * (box.get_center() + Vector3(0, box.size.y * 0.42, 0))


## Sparks jump from another place each time, more often the worse it gets.
func _spark(damage: float, places: Array, delta: float) -> void:
	next_spark -= delta
	if damage < SPARKS_FROM or next_spark > 0.0 or not is_visible_in_tree():
		return
	next_spark = randf_range(0.6, 1.4) * lerpf(3.4, 0.7, clampf(damage, 0.0, 1.0))
	sparks.global_position = places[0] if damage < SMOKES.x else places.pick_random()
	sparks.restart()
	sparks.emitting = true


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
