class_name Impacts3D
extends Node3D
## Where shots and blasts meet the surroundings: dust, chips, holes in walls and craters in the ground.
## Everything is pooled and only made on PC; the damage itself is simulated in CityBlocks.

const PUFFS := 14
const PER_FRAME := 3
const HOLES := 36
const CRATERS := 48
const CRATER_TIME := 22.0
const BURNS := 10
## The phone renderer shows eight decals per object and no more; the floor needs none of them.
const PHONE_HOLES := 6
const PHONE_BURNS := 2
## Marks that are about to be used again fade first. This many at a time, this much faster.
const FADE_AHEAD := 0.25
const FADE_FAST := 1.6
## Further from the view than this (metres) nothing is shown.
const VIEW := 17.0
const STONE := Color(0.62, 0.55, 0.46)

static var hole_texture: ImageTexture
static var crater_texture: ImageTexture

var puffs: Array[Dictionary] = []
var holes: Array[Dictionary] = []
var craters: Array[Dictionary] = []
var burns: Array[Dictionary] = []
var next_hole := 0
var next_crater := 0
var next_burn := 0
var shown := 0
var centre := Vector2.ZERO
var city: CityBlocks


func _ready() -> void:
	if ComicLook.lite():
		return
	if hole_texture == null:
		hole_texture = _broken_texture(5, 0.34, 0.60)
		crater_texture = _broken_texture(11, 0.26, 0.80, true)
	var chip := BoxMesh.new()
	chip.size = Vector3(0.075, 0.05, 0.10)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = STONE.darkened(0.35)
	stone.roughness = 1.0
	chip.material = stone
	var quad := QuadMesh.new()
	quad.material = ComicLook.shader_material("comic_puff", {"ink": 0.5, "opacity": 0.92})
	var glint := QuadMesh.new()
	glint.size = Vector2(0.10, 0.10)
	glint.material = CombatEffects3D.soft_material(true)
	var cloud := _proc(26.0, Vector2(0.7, 2.4), Vector3(0, 0.5, 0), Vector2(0.35, 0.75))
	cloud.damping_min = 1.4
	cloud.damping_max = 2.4
	cloud.scale_curve = CombatEffects3D.grow_curve()
	cloud.color_ramp = CombatEffects3D.fade_ramp(Color(0.70, 0.61, 0.49, 0.95), Color(0.52, 0.45, 0.37, 0.6))
	var chips := _proc(42.0, Vector2(1.8, 4.6), Vector3(0, -9.5, 0), Vector2(0.5, 1.5))
	chips.angular_velocity_min = 200.0
	chips.angular_velocity_max = 800.0
	var spark := _proc(48.0, Vector2(2.0, 5.0), Vector3(0, -7, 0), Vector2(0.6, 1.2))
	spark.color_ramp = CombatEffects3D.fade_ramp(Color(1, 0.90, 0.62), Color(1, 0.50, 0.12))
	for i in PUFFS:
		var holder := Node3D.new()
		# Below the floor for the first frame, so that every pipeline exists before the first shot.
		holder.position = Vector3(0, -6, 0)
		add_child(holder)
		var systems: Array[GPUParticles3D] = [_system(cloud, quad, 5, 0.75), _system(chips, chip, 6, 0.6), _system(spark, glint, 5, 0.22)]
		for system in systems:
			holder.add_child(system)
			system.restart()
		puffs.append({"node": holder, "systems": systems, "life": 0.0})
	for i in (PHONE_HOLES if Mark3D.needed() else HOLES):
		holes.append({"node": _decal(hole_texture, CityRuins3D.WALL_LAYER), "house": -1})
	for i in CRATERS:
		craters.append({"node": _decal(crater_texture, CombatEffects3D.FLOOR_LAYER), "life": 0.0})
	for i in (PHONE_BURNS if Mark3D.needed() else BURNS):
		burns.append({"node": _decal(load("res://assets/arena/soot.png"), CityRuins3D.WALL_LAYER), "house": -1})


static func _proc(spread: float, speed: Vector2, gravity: Vector3, size: Vector2) -> ParticleProcessMaterial:
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, 1, 0)
	proc.spread = spread
	proc.initial_velocity_min = speed.x
	proc.initial_velocity_max = speed.y
	proc.gravity = gravity
	proc.scale_min = size.x
	proc.scale_max = size.y
	return proc


static func _system(proc: ParticleProcessMaterial, mesh: Mesh, amount: int, life: float) -> GPUParticles3D:
	var system := GPUParticles3D.new()
	system.process_material = proc
	system.draw_pass_1 = mesh
	system.amount = amount
	system.lifetime = life
	system.one_shot = true
	system.explosiveness = 0.95
	system.emitting = false
	system.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	system.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	return system


func _decal(texture: Texture2D, layer: int) -> Node3D:
	var decal: Node3D
	if layer == CombatEffects3D.FLOOR_LAYER:
		decal = Mark3D.floor_mark(texture, layer)
	else:
		decal = Decal.new()
		decal.texture_albedo = texture
		decal.cull_mask = layer
	if decal is Decal:
		decal.upper_fade = 0.1
		decal.lower_fade = 0.1
	decal.visible = false
	add_child(decal)
	return decal


## Ragged hole: dark core, broken rim, a few cracks running out. `soft` turns it into a crater in the
## ground: a shallow bowl in soot that fades out instead of a cut-out edge.
static func _broken_texture(seed_value: int, core: float, rim: float, soft := false) -> ImageTexture:
	const SIZE := 128
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.045
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cracks: Array[float] = []
	for i in 7:
		cracks.append(i * TAU / 7.0 + rng.randf_range(-0.35, 0.35))
	var image := Image.create(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(x + 0.5, y + 0.5) / SIZE * 2.0 - Vector2.ONE
			var r := p.length() + noise.get_noise_2d(x, y) * 0.26
			var color := Color(0.03, 0.025, 0.022, 0.0)
			# Lit from the upper left like the rest of the picture.
			var light := p.normalized().dot(Vector2(0.6, 0.8))
			if soft:
				color = Color(0.05, 0.042, 0.037, 0.62 * (1.0 - smoothstep(rim * 0.8, 1.0, r)))
				if r < core:
					color = Color(0.040, 0.034, 0.030, 0.95)
				elif r < rim * 0.72:
					var wall := smoothstep(-0.1, 0.5, light)
					color = Color(0.085, 0.072, 0.062, 0.92).lerp(Color(0.235, 0.205, 0.175, 0.90), wall)
			elif r < core:
				color = Color(0.030, 0.024, 0.020, 1.0)
			elif r < rim:
				color = Color(0.52, 0.45, 0.37, 1.0) if light > 0.0 else Color(0.22, 0.18, 0.15, 1.0)
				if r < core + 0.05 or r > rim - 0.04:
					color = Color(0.06, 0.05, 0.045, 1.0)
			if p.length() < 0.97 and r >= (rim * 0.72 if soft else rim):
				for angle in cracks:
					var off := absf(angle_difference(p.angle() + noise.get_noise_2d(y, x) * 0.5, angle)) * p.length()
					if off < 0.030 * (1.0 - p.length()) + 0.008:
						color = Color(0.05, 0.04, 0.035, 0.9 * (1.0 - smoothstep(0.7, 0.97, p.length())) if soft else 0.9)
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _far(at: Vector2) -> bool:
	return puffs.is_empty() or (at / 50.0).distance_to(centre) > VIEW


func _burst(at: Vector3, out: Vector3, size: float) -> void:
	if shown >= PER_FRAME:
		return
	for slot in puffs:
		if slot.life > 0.0:
			continue
		shown += 1
		slot.life = 0.8
		slot.node.position = at
		slot.node.quaternion = Quaternion(Vector3.UP, out.normalized())
		slot.node.scale = Vector3.ONE * size
		for system: GPUParticles3D in slot.systems:
			system.restart()
			system.emitting = true
		return


## A shot meets a wall at `at` (simulation units), `normal` points out of it, `y` in metres.
func wall(house: int, at: Vector2, normal: Vector2, y: float, size := 1.0) -> void:
	if _far(at):
		return
	var out := Vector3(normal.x, 0.0, normal.y)
	var spot := Vector3(at.x / 50.0, clampf(y, 0.25, 2.1) + randf_range(-0.16, 0.16), at.y / 50.0) + Vector3(-out.z, 0, out.x) * randf_range(-0.12, 0.12)
	_burst(spot + out * 0.08, out + Vector3(0, 0.45, 0), 0.85 * size)
	var slot := holes[next_hole]
	if _in_use(slot):
		return
	next_hole = (next_hole + 1) % holes.size()
	slot.house = house
	_place(slot.node, spot, out, randf_range(0.34, 0.52) * size, 0.7)


## The decal looks along -out into the surface.
func _place(decal: Node3D, at: Vector3, out: Vector3, width: float, depth: float) -> void:
	decal.position = at
	decal.quaternion = Quaternion(Vector3.UP, out) if out.y > -0.99 else Quaternion.IDENTITY
	decal.rotate_object_local(Vector3.UP, randf() * TAU)
	decal.size = Vector3(width, depth, width)
	decal.modulate = Color.WHITE
	decal.visible = true


## A round that missed goes into the ground.
func ground(at: Vector2, dir: Vector2) -> void:
	if _far(at):
		return
	_burst(Vector3(at.x / 50.0, 0.05, at.y / 50.0), Vector3(-dir.x * 0.35, 1.0, -dir.y * 0.35), 0.8)
	_dent(at, randf_range(0.30, 0.46))


## A mark that still shows never jumps to another place, that looks like flicker.
static func _in_use(slot: Dictionary) -> bool:
	return slot.node.visible and slot.node.modulate.a > 0.12


## The oldest marks make room for the next ones in good time.
static func _make_room(slots: Array[Dictionary], next: int, delta: float) -> void:
	for i in maxi(1, int(slots.size() * FADE_AHEAD)):
		var slot := slots[(next + i) % slots.size()]
		if slot.node.visible:
			slot.node.modulate.a = move_toward(slot.node.modulate.a, 0.0, delta * FADE_FAST)


## Rockets, shells and plasma leave a crater.
func crater(at: Vector2, radius: float) -> void:
	if _far(at):
		return
	_burst(Vector3(at.x / 50.0, 0.1, at.y / 50.0), Vector3.UP, clampf(radius / 48.0, 1.1, 2.4))
	_dent(at, clampf(radius / 50.0 * 0.95, 0.9, 2.6))


func _dent(at: Vector2, width: float) -> void:
	var slot := craters[next_crater]
	if _in_use(slot):
		return
	next_crater = (next_crater + 1) % craters.size()
	slot.life = CRATER_TIME
	_place(slot.node, Vector3(at.x / 50.0, 0.0, at.y / 50.0), Vector3.UP, width, 0.5)


## Soot on the side of a building that faced the blast.
func burn(house: Dictionary, from: Vector2, radius: float) -> void:
	var id := city.houses.find(house) if city else -1
	if id < 0 or _far(house.pos):
		return
	var spot := CityBlocks.entry(house, from, house.pos)
	var out := Vector3(spot[1].x, 0.0, spot[1].y)
	for slot in burns:
		if slot.house == id and slot.node.position.distance_to(Vector3(spot[0].x / 50.0, 0.8, spot[0].y / 50.0)) < 0.8:
			return
	var slot := burns[next_burn]
	if _in_use(slot):
		return
	next_burn = (next_burn + 1) % burns.size()
	slot.house = id
	_place(slot.node, Vector3(spot[0].x / 50.0, 0.8, spot[0].y / 50.0), out, clampf(radius / 28.0, 1.5, 3.2), 0.9)
	slot.node.modulate = Color(0.10, 0.08, 0.07, 0.9)


func clear() -> void:
	for slot in holes + burns:
		slot.house = -1
		slot.node.visible = false
	for slot in craters:
		slot.life = 0.0
		slot.node.visible = false


func update(value: CityBlocks, middle: Vector2, delta: float) -> void:
	if puffs.is_empty():
		return
	centre = middle
	shown = 0
	if value != city:
		city = value
		clear()
	for slot in puffs:
		slot.life = maxf(0.0, slot.life - delta)
	_make_room(holes, next_hole, delta)
	_make_room(craters, next_crater, delta)
	_make_room(burns, next_burn, delta)
	for slot in holes + burns:
		if slot.house >= 0 and not city.houses[slot.house].standing:
			slot.house = -1
			slot.node.visible = false
	for slot in craters:
		if slot.life > 0.0:
			slot.life -= delta
			slot.node.modulate.a = minf(slot.node.modulate.a, clampf(slot.life / 4.0, 0.0, 1.0))
			if slot.life <= 0.0:
				slot.node.visible = false
