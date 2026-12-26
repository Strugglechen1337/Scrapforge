class_name CityRuins3D
extends Node3D
## Draws CityBlocks: one MultiMesh per house type, collapses in ruin.gdshader, dust clouds,
## and the skyline of dead towers around the arena.

const SETTLED := 9.0
## Houses further from the view than this (metres) are not drawn. Their shadows may still reach in.
const VIEW_RADIUS := 25.0
const VIEW_SHIFT := Vector2(-2.5, -4.5)
const FALL_TIME := 3.2
const DUST := 6
const EDGE_SEED := 515

var city: CityBlocks
var batches := {}
var clocks := PackedFloat32Array() # seconds since each house was hit, 0 = standing
var falling: Array[int] = []
var dust: Array[GPUParticles3D] = []
var dust_next := 0
var ruin: ShaderMaterial


func _ready() -> void:
	ruin = ComicLook.shader_material("ruin")
	_build_ground()
	_build_edge()
	if not OS.has_feature("mobile"):
		_build_dust()


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 110)
	var node := MeshInstance3D.new()
	node.name = "Ground"
	node.mesh = plane
	node.layers = ArenaFloor.FLOOR_LAYER | 1
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = ComicLook.shader_material("ruins_ground", {"block": CityBlocks.BLOCK, "road": CityBlocks.ROAD, "craters": craters()})
	add_child(node)


static func craters() -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(4.6, 2.9, 0.95), Vector3(-7.4, -1.0, 1.5), Vector3(12.6, 7.2, 1.7), Vector3(-13.0, 9.4, 1.3), Vector3(1.2, -11.0, 1.6),
		Vector3(23.4, -8.6, 2.0), Vector3(-24.6, -12.0, 1.7), Vector3(-28.4, 10.6, 1.8), Vector3(27.0, 19.6, 1.5), Vector3(-2.6, 19.0, 1.7)])


func _batch(model: String, count: int, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = ComicLook.mesh(model)
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = ruin
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Dead towers behind the playfield, rubble and pipelines along its edge. Low towards the camera.
func _build_edge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = EDGE_SEED
	var lists := {}
	var put := func(model: String, at: Vector3, yaw: float, size := 1.0) -> void:
		# One batch per side and model, so the camera culls the sides it does not see.
		var side := "n" if at.z < -24.0 else ("s" if at.z > 24.0 else ("w" if at.x < 0.0 else "e"))
		var key := model + ":" + side
		if not lists.has(key):
			lists[key] = []
		lists[key].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))
	var towers := ["tower_a", "tower_b", "tower_c", "house_a", "house_d"]
	var x := -43.0
	while x < 46.0:
		put.call(towers[rng.randi() % towers.size()], Vector3(x, 0, -28.6 - rng.randf_range(0, 1.6)), PI * float(rng.randi() % 2), rng.randf_range(1.0, 1.25))
		put.call(towers[rng.randi() % 3], Vector3(x + 2.5, 0, -35.5 - rng.randf_range(0, 2.0)), 0.0, rng.randf_range(1.2, 1.5))
		x += rng.randf_range(6.2, 7.6)
	for side: float in [-1.0, 1.0]:
		var z := -23.0
		while z < 24.0:
			put.call(towers[rng.randi() % towers.size()], Vector3(side * (40.6 + rng.randf_range(0, 1.2)), 0, z), PI * 0.5, rng.randf_range(0.95, 1.15))
			z += rng.randf_range(6.4, 8.2)
	# A closed ring of rubble shows where the playfield ends.
	var ring: Array[Vector3] = []
	x = -38.0
	while x <= 38.0:
		ring.append(Vector3(x, 0, -25.4))
		ring.append(Vector3(x + 0.9, 0, 25.6))
		x += 2.1
	var rz := -24.0
	while rz <= 25.0:
		ring.append(Vector3(-37.4, 0, rz))
		ring.append(Vector3(37.4, 0, rz + 0.7))
		rz += 2.0
	for at in ring:
		put.call("rubble_b" if rng.randf() < 0.55 else "rubble_a", at + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.4, 0.4)), rng.randf_range(0, TAU), rng.randf_range(0.8, 1.35))
	for at: Vector3 in [Vector3(-31, 0, -24.9), Vector3(12, 0, -24.9), Vector3(30, 0, -25.2)]:
		put.call("pipes", at, 0.0)
	for entry in [[Vector3(-36.6, 0, -12), PI * 0.5], [Vector3(36.6, 0, 4), -PI * 0.5], [Vector3(-37, 0, 13), PI * 0.5]]:
		put.call("pipes", entry[0], entry[1])
	for at: Vector3 in [Vector3(-20, 0, -25.4), Vector3(22, 0, -25.6), Vector3(37.6, 0, -16), Vector3(-37.6, 0, 3), Vector3(-37.4, 0, 22.4)]:
		put.call("pylon", at, rng.randf_range(0, TAU), 1.15)
	# Flat heaps on the lots.
	for i in 90:
		var at := Vector3(rng.randf_range(-33, 33), -0.03, rng.randf_range(-21, 21))
		if absf(at.x) > 4.0 or absf(at.z) > 4.0:
			put.call("rubble_a" if i % 3 else "rubble_b", at, rng.randf_range(0, TAU), rng.randf_range(0.35, 0.75))
	for key: String in lists:
		var mm := _batch(key.get_slice(":", 0), lists[key].size(), false).multimesh
		for i in lists[key].size():
			mm.set_instance_transform(i, lists[key][i])
			mm.set_instance_custom_data(i, Color(0, 0, 0, rng.randf()))


func _build_dust() -> void:
	for _i in DUST:
		var proc := ParticleProcessMaterial.new()
		proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		proc.direction = Vector3(0, 0.35, 0)
		proc.spread = 85.0
		proc.initial_velocity_min = 0.8
		proc.initial_velocity_max = 3.2
		proc.damping_min = 1.2
		proc.damping_max = 2.4
		proc.gravity = Vector3(0, 0.35, 0)
		proc.scale_min = 1.1
		proc.scale_max = 2.6
		proc.scale_curve = CombatEffects3D.grow_curve()
		proc.color_ramp = CombatEffects3D.fade_ramp(Color(0.66, 0.54, 0.40, 0.95), Color(0.50, 0.41, 0.31, 0.6))
		var quad := QuadMesh.new()
		quad.material = ComicLook.shader_material("comic_puff", {"ink": 0.55, "opacity": 0.9})
		var system := GPUParticles3D.new()
		system.process_material = proc
		system.draw_pass_1 = quad
		system.amount = 40
		system.lifetime = 2.1
		system.one_shot = true
		system.explosiveness = 0.82
		system.emitting = false
		system.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(system)
		# Behind the start cover: builds the pipelines before the first house falls.
		system.position = Vector3(0, -6.0, 0)
		system.restart()
		dust.append(system)


## Shows a new city. Called whenever a run starts.
func show_city(value: CityBlocks) -> void:
	city = value
	falling.clear()
	clocks.resize(city.houses.size())
	for id in clocks.size():
		clocks[id] = 0.0 if city.houses[id].standing else SETTLED
	for type: String in CityBlocks.TYPES:
		if not batches.has(type):
			var node := _batch(type, 40, true)
			node.multimesh.custom_aabb = AABB(Vector3(-40, -1, -28), Vector3(80, 12, 56))
			batches[type] = node


## `centre` is the spot the camera follows, in metres.
func update(value: CityBlocks, centre: Vector2, delta: float) -> void:
	if value != city:
		show_city(value)
	for id in city.fallen:
		falling.append(id)
		clocks[id] = 0.001
		_puff(city.houses[id])
	city.fallen.clear()
	for i in range(falling.size() - 1, -1, -1):
		clocks[falling[i]] += delta
		if clocks[falling[i]] > FALL_TIME:
			clocks[falling[i]] = SETTLED
			falling.remove_at(i)
	var used := {}
	var middle := centre + VIEW_SHIFT
	for id in city.houses.size():
		var house := city.houses[id]
		var at: Vector2 = house.pos / 50.0
		if at.distance_squared_to(middle) > VIEW_RADIUS * VIEW_RADIUS:
			continue
		var mm: MultiMesh = batches[house.type].multimesh
		var slot: int = used.get(house.type, 0)
		used[house.type] = slot + 1
		var turn := Basis(Vector3.UP, house.quarter * PI * 0.5)
		mm.set_instance_transform(slot, Transform3D(turn, Vector3(at.x, 0.0, at.y)))
		# The shader works in the turned space of the house.
		var hit := turn.inverse() * Vector3(house.hit.x / 50.0, 0.0, house.hit.y / 50.0)
		mm.set_instance_custom_data(slot, Color(clocks[id], hit.x, hit.z, fmod(id * 0.377, 1.0)))
	for type: String in batches:
		batches[type].multimesh.visible_instance_count = used.get(type, 0)


func _puff(house: Dictionary) -> void:
	if dust.is_empty():
		return
	var system := dust[dust_next]
	dust_next = (dust_next + 1) % dust.size()
	var small: bool = house.type.begins_with("car")
	system.position = Vector3(house.pos.x / 50.0, 0.5, house.pos.y / 50.0)
	system.amount_ratio = 0.3 if small else 1.0
	(system.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(house.half.x / 50.0, 0.4 if small else 0.9, house.half.y / 50.0)
	system.restart()
