class_name CityRuins3D
extends Node3D
## Draws one arena: its ground, its edge, and CityBlocks with one MultiMesh per type. Collapses happen in
## ruin.gdshader, dust clouds and welding sparks here.

const SETTLED := 9.0
## Houses further from the view than this (metres) are not drawn. Their shadows may still reach in.
const VIEW_RADIUS := 25.0
const VIEW_SHIFT := Vector2(-2.5, -4.5)
const FALL_TIME := 3.2
const DUST := 6
const CRUMBLE_TIME := 0.9
## Render layer of buildings, for bullet holes.
const WALL_LAYER := 8
## Seconds the remains of something that was shot down keep burning.
const EMBERS := 15.0
const FIRE_REACH := 17.0
const COLD := ["lamp", "crane", "stand", "ice_block", "ice_dish", "sandbags", "scrap_heap", "dead_hand", "belt", "vat"]
## Place as a share of the footprint (height in metres), width of the flames, stage of damage from
## which they burn, width of the smoke above.
const HOUSE_FIRES := [
	[Vector3.ZERO, 0.85, 1, 1.3],
	[Vector3(0.18, 0.1, -0.12), 1.7, 2, 2.5],
	[Vector3(-0.60, 0.1, 0.45), 1.15, 3, 0.0],
	[Vector3(0.62, 0.5, -0.62), 1.05, 4, 1.7],
	[Vector3(-0.35, 0.1, -0.55), 1.35, 5, 0.0]]
## Closed boxes burn on their lid, not inside. Heights in metres.
const LIDS := {"cont_a": 2.15, "cont_b": 1.1, "cont_c": 1.1, "cont_d": 2.15, "wagon": 0.5, "wagon_load": 1.35, "crates": 0.75, "cases_a": 0.75, "cases_b": 0.55, "generator": 1.1, "robot_arm": 0.5, "gripper": 0.5, "desk": 0.6, "drums": 0.7, "pump": 1.3, "transformer": 1.5, "barracks": 1.4, "ice_hut": 1.45, "press": 1.5, "dead_torso": 1.4, "dead_head": 1.3, "dead_leg": 0.8, "reactor_pod": 1.4}
const CAR_FIRES := {
	"forklift": [[Vector3(-0.3, 0.75, 0.0), 0.7, 1, 1.1], [Vector3(0.2, 0.4, 0.2), 0.5, 3, 0.0]],
	"car_a": [[Vector3(0.62, 0.36, 0.0), 0.62, 1, 0.9], [Vector3(-0.08, 0.50, 0.0), 0.85, 3, 1.5]],
	"jeep": [[Vector3(-0.15, 0.66, 0.0), 0.75, 1, 1.2], [Vector3(0.66, 0.42, 0.2), 0.55, 3, 0.0], [Vector3(-0.6, 0.45, 0.5), 0.6, 4, 1.4]],
	"bus": [[Vector3(-0.25, 0.80, 0.0), 1.0, 1, 1.6], [Vector3(0.45, 0.45, 0.5), 0.75, 2, 0.0], [Vector3(-0.72, 0.45, 0.4), 0.8, 3, 1.4], [Vector3(0.75, 0.80, -0.1), 0.8, 4, 0.0]]}
const EDGE_SEED := 515
## Colour of what settles on roofs and boxes, and how thick it lies.
const DUST_LOOK := {"ruins": [Color(0.255, 0.215, 0.165), 0.45], "yard": [Color(0.205, 0.192, 0.170), 0.24], "hall": [Color(0.120, 0.118, 0.112), 0.20],
	"reactor": [Color(0.200, 0.205, 0.180), 0.24], "ice": [Color(0.70, 0.76, 0.82), 0.85], "base": [Color(0.230, 0.200, 0.140), 0.28], "factory": [Color(0.085, 0.075, 0.070), 0.25], "graveyard": [Color(0.200, 0.130, 0.080), 0.40]}
const PUFF := {"ruins": [Color(0.66, 0.54, 0.40, 0.95), Color(0.50, 0.41, 0.31, 0.6)], "yard": [Color(0.56, 0.53, 0.48, 0.95), Color(0.40, 0.38, 0.35, 0.6)], "hall": [Color(0.42, 0.42, 0.42, 0.95), Color(0.28, 0.28, 0.29, 0.6)],
	"reactor": [Color(0.54, 0.56, 0.48, 0.95), Color(0.38, 0.40, 0.34, 0.6)], "ice": [Color(0.86, 0.92, 0.97, 0.95), Color(0.66, 0.75, 0.84, 0.6)], "base": [Color(0.58, 0.52, 0.40, 0.95), Color(0.42, 0.38, 0.30, 0.6)],
	"factory": [Color(0.36, 0.33, 0.31, 0.95), Color(0.24, 0.22, 0.21, 0.6)], "graveyard": [Color(0.56, 0.40, 0.27, 0.95), Color(0.40, 0.28, 0.20, 0.6)]}
## Machines that are still running, and where they weld (metres, model space).
const WELDERS := {"robot_arm": Vector3(0, 0.75, 0.68), "stand": Vector3(-0.55, 1.35, 0.45), "gripper": Vector3(0.1, 0.65, 0.3), "press": Vector3(0.0, 0.7, 0.5)}

var site := "ruins"
var city: CityBlocks
var batches := {}
var clocks := PackedFloat32Array() # seconds since each house was hit, 0 = standing
var falling: Array[int] = []
var dust: Array[GPUParticles3D] = []
var dust_next := 0
var ruin: ShaderMaterial
var steam: Array[GPUParticles3D] = []
var sparks: Array[GPUParticles3D] = []
var ambience_clock := 0.0
## Progress of the newest damage stage per building.
var crumbling := {}
var blaze: Blaze3D
## How far the fire in a building has spread, and how long ago a burning one fell.
var heat := {}
var embers := {}


func _ready() -> void:
	ruin = ComicLook.shader_material("ruin", {"dust": DUST_LOOK[site][0], "dust_amount": DUST_LOOK[site][1]})
	_build_ground()
	_build_edge()
	if not ComicLook.lite():
		_build_dust()
	if not OS.has_feature("mobile"):
		_build_ambience()


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 110)
	var node := MeshInstance3D.new()
	node.name = "Ground"
	node.mesh = plane
	node.layers = CombatEffects3D.FLOOR_LAYER | 1
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = SiteLayouts.ground(site) if site != "ruins" else ComicLook.shader_material("ruins_ground", {"block": CityBlocks.BLOCK, "road": CityBlocks.ROAD, "craters": craters()})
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
	node.layers = WALL_LAYER | 1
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
	if site == "ruins":
		_ruins_edge(put, rng)
	else:
		SiteLayouts.edge(site, put, rng)
	for key: String in lists:
		var mm := _batch(key.get_slice(":", 0), lists[key].size(), false).multimesh
		for i in lists[key].size():
			mm.set_instance_transform(i, lists[key][i])
			mm.set_instance_custom_data(i, Color(0, 0, 0, rng.randf()))


func _ruins_edge(put: Callable, rng: RandomNumberGenerator) -> void:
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
		proc.color_ramp = CombatEffects3D.fade_ramp(PUFF[site][0], PUFF[site][1])
		var quad := QuadMesh.new()
		quad.material = ComicLook.shader_material("puff", {"opacity": 0.9})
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


## Fire in what was shot at. Every stage of damage lights another one; what fell burns out on the ground.
func _burn(centre: Vector2, delta: float) -> void:
	if blaze == null:
		return
	for id: int in embers.keys():
		embers[id] += delta
		if embers[id] > EMBERS:
			embers.erase(id)
	for id in city.houses.size():
		var house := city.houses[id]
		if house.type in COLD:
			continue
		var fallen: bool = embers.has(id)
		var wanted: float = house.stage if house.standing else 0.0
		if wanted <= 0.0 and not fallen and not heat.has(id):
			continue
		# Flames grow, they do not pop up.
		var now: float = move_toward(heat.get(id, 0.0), wanted, delta * 1.8)
		heat[id] = now
		if now <= 0.0 and not fallen:
			heat.erase(id)
			continue
		var at: Vector2 = house.pos / 50.0
		if at.distance_to(centre) > FIRE_REACH:
			continue
		var car: bool = house.type in CityBlocks.VEHICLES
		var turn := Basis(Vector3.UP, house.quarter * PI * 0.5)
		var half := CityBlocks.TYPES[house.type] as Vector2 * 0.5
		var hit := turn.inverse() * Vector3(house.hit.x / 50.0, 0.0, house.hit.y / 50.0)
		var origin := Vector3(at.x, 0.0, at.y)
		if fallen:
			var left: float = 1.0 - embers[id] / EMBERS
			var strength := smoothstep(0.0, 0.05, 1.0 - left) * smoothstep(0.0, 0.55, left)
			var wide := clampf(half.length(), 0.6, 1.9)
			for spot: Array in [[Vector3(0.1, 0.05, 0.0), 1.15], [Vector3(-0.55, 0.05, 0.35), 0.8], [Vector3(0.6, 0.05, -0.3), 0.7]]:
				blaze.burn(origin + turn * (spot[0] * Vector3(half.x, 1.0, half.y)), wide * spot[1] * strength, id + spot[1])
			blaze.fume(origin + Vector3(0.0, 0.35, 0.0), wide * 2.1 * smoothstep(0.0, 0.3, left) * smoothstep(0.0, 0.1, 1.0 - left), id)
			continue
		var spots: Array = CAR_FIRES.get(house.type, CAR_FIRES.car_a) if car else HOUSE_FIRES
		for i in spots.size():
			var spot: Array = spots[i]
			var strength := clampf(now - spot[2] + 1.0, 0.0, 1.0)
			if strength <= 0.0:
				continue
			var place: Vector3 = spot[0]
			if i == 0 and not car:
				# The first fire breaks out where it was struck.
				place = Vector3(clampf(hit.x, -half.x, half.x) * 0.92, 0.35, clampf(hit.z, -half.y, half.y) * 0.92)
			else:
				place *= Vector3(half.x, 1.0, half.y)
			if LIDS.has(house.type):
				place = Vector3(place.x * 0.7, LIDS[house.type], place.z * 0.7)
			var spread := 1.0 if car else clampf(half.length() / 1.9, 0.75, 1.25)
			blaze.burn(origin + turn * place, spot[1] * spread * strength, id * 3.1 + i)
			if spot[3] > 0.0:
				blaze.fume(origin + turn * place + Vector3(0.0, spot[1] * spread * 0.45, 0.0), spot[3] * spread * strength, id * 1.7 + i)


## Steam from vents and craters, sparks from welding arms, lamps. Only near the view.
func _build_ambience() -> void:
	for lamp: Array in SiteLayouts.lights(site):
		var light := OmniLight3D.new()
		light.position = lamp[0]
		light.light_color = lamp[1]
		light.omni_range = lamp[2]
		light.light_energy = 5.0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 26.0
		light.distance_fade_length = 6.0
		add_child(light)
	if site == "ruins":
		return
	for i in 2:
		var proc := ParticleProcessMaterial.new()
		proc.direction = Vector3(0.25, 1, -0.1)
		proc.spread = 14.0
		proc.initial_velocity_min = 0.6
		proc.initial_velocity_max = 1.2
		proc.gravity = Vector3(0.25, 0.1, 0)
		proc.scale_min = 0.7
		proc.scale_max = 1.5
		proc.scale_curve = CombatEffects3D.grow_curve()
		proc.color_ramp = CombatEffects3D.fade_ramp(Color(0.62, 0.66, 0.69, 0.30), Color(0.50, 0.53, 0.56, 0.12)) if site == "hall" else CombatEffects3D.fade_ramp(Color(0.40, 0.39, 0.38, 0.42), Color(0.30, 0.30, 0.30, 0.16))
		var quad := QuadMesh.new()
		quad.material = ComicLook.shader_material("puff", {"opacity": 0.6})
		steam.append(_emitter(proc, quad, 14, 3.0))
	if site not in ["hall", "factory"]:
		return
	for i in 2:
		var proc := ParticleProcessMaterial.new()
		proc.direction = Vector3(0.2, 0.7, 0.6)
		proc.spread = 70.0
		proc.initial_velocity_min = 1.0
		proc.initial_velocity_max = 3.6
		proc.gravity = Vector3(0, -7.0, 0)
		proc.scale_min = 0.6
		proc.scale_max = 1.3
		proc.color_ramp = CombatEffects3D.fade_ramp(Color(1.0, 0.86, 0.52), Color(1.0, 0.42, 0.08))
		var quad := QuadMesh.new()
		quad.size = Vector2(0.06, 0.06)
		quad.material = CombatEffects3D.soft_material(true)
		var system := _emitter(proc, quad, 46, 0.75)
		system.explosiveness = 0.45
		sparks.append(system)


func _emitter(proc: ParticleProcessMaterial, quad: QuadMesh, amount: int, life: float) -> GPUParticles3D:
	var system := GPUParticles3D.new()
	system.process_material = proc
	system.draw_pass_1 = quad
	system.amount = amount
	system.lifetime = life
	system.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	system.position = Vector3(0, -6.0, 0)
	add_child(system)
	return system


## Moves the few emitters to the nearest spots, a little ahead of the view.
func _place_ambience(centre: Vector2) -> void:
	var spots: Array[Vector3] = []
	for vent in SiteLayouts.vents(site):
		spots.append(Vector3(vent.x, 0.15, vent.y))
	_send(steam, spots, centre)
	spots.clear()
	for house in city.houses:
		if house.standing and WELDERS.has(house.type):
			spots.append(Vector3(house.pos.x / 50.0, 0, house.pos.y / 50.0) + Basis(Vector3.UP, house.quarter * PI * 0.5) * (WELDERS[house.type] as Vector3))
	_send(sparks, spots, centre)


static func _send(systems: Array[GPUParticles3D], spots: Array[Vector3], centre: Vector2) -> void:
	if systems.is_empty():
		return
	var eye := Vector3(centre.x, 0, centre.y)
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	var near := spots.slice(0, systems.size())
	var free := systems.filter(func(system: GPUParticles3D) -> bool: return system.position not in near)
	for spot in near:
		if not systems.any(func(system: GPUParticles3D) -> bool: return system.position == spot):
			var system: GPUParticles3D = free.pop_back()
			system.position = spot
			system.restart()
	for system: GPUParticles3D in free:
		system.position = Vector3(0, -6.0, 0)


## Shows a new city. Called whenever a run starts.
func show_city(value: CityBlocks) -> void:
	city = value
	ambience_clock = 0.0
	falling.clear()
	crumbling.clear()
	heat.clear()
	embers.clear()
	clocks.resize(city.houses.size())
	for id in clocks.size():
		clocks[id] = 0.0 if city.houses[id].standing else SETTLED
	var types := {}
	for house in city.houses:
		types[house.type] = true
	for type: String in types:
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
		crumbling.erase(id)
		# What was only trampled down falls without a fire, except for some.
		if city.houses[id].stage > 0 or city.houses[id].type in CityBlocks.VEHICLES or id % 4 == 0:
			embers[id] = 0.0
	city.fallen.clear()
	for id in city.crumbled:
		if city.houses[id].standing:
			crumbling[id] = 0.001
			_puff(city.houses[id], 0.35)
	city.crumbled.clear()
	for id: int in crumbling.keys():
		crumbling[id] += delta / CRUMBLE_TIME
		if crumbling[id] >= 1.0:
			crumbling.erase(id)
	_burn(centre, delta)
	for i in range(falling.size() - 1, -1, -1):
		clocks[falling[i]] += delta
		if clocks[falling[i]] > FALL_TIME:
			clocks[falling[i]] = SETTLED
			falling.remove_at(i)
	ambience_clock -= delta
	if ambience_clock <= 0.0 and site != "ruins":
		ambience_clock = 0.4
		_place_ambience(centre)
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
		mm.set_instance_custom_data(slot, Color(-crumbling.get(id, 0.0) if clocks[id] <= 0.0 else clocks[id], hit.x, hit.z, house.stage + (id * 13 % 32) / 32.0))
	for type: String in batches:
		batches[type].multimesh.visible_instance_count = used.get(type, 0)


func _puff(house: Dictionary, strength := 1.0) -> void:
	if dust.is_empty():
		return
	var system := dust[dust_next]
	dust_next = (dust_next + 1) % dust.size()
	var small: bool = house.type in CityBlocks.SMALL
	system.position = Vector3(house.pos.x / 50.0, 0.5, house.pos.y / 50.0)
	system.amount_ratio = 0.3 if small else strength
	(system.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(house.half.x / 50.0, 0.4 if small else 0.9, house.half.y / 50.0)
	system.restart()
