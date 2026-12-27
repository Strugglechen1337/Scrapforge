class_name Hazards3D
extends Node3D
## What ArenaHazards does, to be seen: the train, the molten metal and the sand in the air.

const WAGON_SIZE := 1.42
const STREAM_HIGH := 14.0

var world: ScrapWorld3D
var train: Node3D
var loco: Node3D
var pools: Array[MeshInstance3D] = []
var streams: Array[MeshInstance3D] = []
var sand: MeshInstance3D
var glow: OmniLight3D
var fogged := false


func _ready() -> void:
	train = Node3D.new()
	train.visible = false
	add_child(train)
	var paint := ComicLook.shader_material("ruin", {"dust": Vector3(0.20, 0.19, 0.17), "dust_amount": 0.2})
	loco = _car("loco", paint)
	for i in ArenaHazards.TRAIN_WAGONS - 1:
		_car("wagon" if i % 3 == 1 else "wagon_load", paint)
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE
	disc.orientation = PlaneMesh.FACE_Y
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.20
	pipe.bottom_radius = 0.30
	pipe.height = STREAM_HIGH
	pipe.radial_segments = 14
	pipe.rings = 1
	pipe.cap_top = false
	for i in ArenaHazards.POURS:
		pools.append(_glowing(disc, "molten", {"falling": false, "seed": i * 0.37}))
		streams.append(_glowing(pipe, "molten", {"falling": true, "seed": i * 0.37}))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	sand = MeshInstance3D.new()
	sand.mesh = sheet
	sand.extra_cull_margin = 16384.0
	sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sand.material_override = ComicLook.shader_material("sandstorm")
	sand.material_override.render_priority = 100
	sand.visible = false
	add_child(sand)
	if not ComicLook.lite():
		glow = OmniLight3D.new()
		glow.light_color = Color("ff8a2a")
		glow.omni_range = 7.0
		glow.light_energy = 0.0
		glow.visible = false
		add_child(glow)


func _car(model: String, paint: Material) -> Node3D:
	var car := MeshInstance3D.new()
	car.mesh = ComicLook.mesh(model)
	car.material_override = paint
	car.scale = Vector3.ONE * WAGON_SIZE
	car.position.x = -ArenaHazards.WAGON / 50.0 * (train.get_child_count() + 0.5)
	train.add_child(car)
	return car


func _glowing(mesh: Mesh, shader: String, params: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = ComicLook.shader_material(shader, params)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node


func update(game, _delta: float) -> void:
	var hazards: ArenaHazards = game.hazards
	var kind := hazards.kind()
	train.visible = kind == "train" and hazards.running()
	if train.visible:
		# The wagons follow in -x; a train to the left is turned around.
		train.position = Vector3(hazards.head / 50.0, 0.04 + 0.012 * sin(hazards.head * 0.09), hazards.track / 50.0)
		train.rotation.y = 0.0 if hazards.way > 0.0 else PI
	var brightest := 0.0
	for i in pools.size():
		var pool: Dictionary = hazards.pools[i] if i < hazards.pools.size() else {}
		var heat := 0.0 if pool.is_empty() else ArenaHazards.pool_heat(pool)
		pools[i].visible = heat > 0.0
		var pouring := 0.0 if pool.is_empty() else smoothstep(ArenaHazards.POUR_WARN - 0.22, ArenaHazards.POUR_WARN, pool.age) * (1.0 - smoothstep(ArenaHazards.POUR_WARN + 0.6, ArenaHazards.POUR_WARN + 1.0, pool.age))
		streams[i].visible = pouring > 0.0
		if pool.is_empty():
			continue
		var at := Vector3(pool.pos.x / 50.0, 0.0, pool.pos.y / 50.0)
		if heat > 0.0:
			var grown := smoothstep(0.0, 0.5, pool.age - ArenaHazards.POUR_WARN)
			pools[i].position = at + Vector3(0, 0.05 + i * 0.002, 0)
			pools[i].scale = Vector3.ONE * ArenaHazards.POUR_RADIUS / 25.0 * lerpf(0.35, 1.08, grown)
			pools[i].material_override.set_shader_parameter("heat", heat)
			if glow and i == 0:
				brightest = heat
				glow.position = at + Vector3(0, 1.3, 0)
		if pouring > 0.0:
			# Falls in from above, then thins out.
			var fallen := smoothstep(ArenaHazards.POUR_WARN - 0.22, ArenaHazards.POUR_WARN, pool.age)
			streams[i].position = at + Vector3(0, STREAM_HIGH * (0.5 + 1.0 - fallen), 0)
			streams[i].scale = Vector3(pouring, 1.0, pouring)
	if glow:
		glow.visible = brightest > 0.0
		glow.light_energy = brightest * 3.4
	_blow(hazards)


## Sand in front of the camera, and the haze closes in.
func _blow(hazards: ArenaHazards) -> void:
	sand.visible = hazards.haze > 0.0
	if sand.visible:
		sand.material_override.set_shader_parameter("haze", hazards.haze)
		sand.material_override.set_shader_parameter("wind", hazards.wind)
	if not fogged and hazards.haze <= 0.0:
		return
	fogged = hazards.haze > 0.0
	var env: Environment = world.lighting.environment
	if not env.fog_enabled or env.fog_mode != Environment.FOG_MODE_DEPTH or OS.has_feature("mobile"):
		return
	var clear: Vector2 = ArenaCatalog.get_def(world.applied_arena_id).fog
	env.fog_depth_begin = lerpf(clear.x, 15.0, hazards.haze)
	env.fog_depth_end = lerpf(clear.y, 40.0, hazards.haze)
