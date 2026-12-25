extends Node3D
class_name CombatEffects3D

const MAX_BURSTS := 20
const MAX_LABELS := 32
const MAX_LIGHTS := 8
## Phones light every surface with few lamps only.
const PHONE_LIGHTS := 4
const MAX_MUZZLES := 16
const MAX_SHELLS := 32
const MAX_MUZZLE_SMOKE := 12
const SMOKE_PARTICLES := 8
const MUZZLE_TIME := 0.075
## Lamps swell and die away. A lamp that jumps on and off makes the whole floor around it flicker.
const LAMP_SWELL := 45.0
const LAMP_DARK := 0.04
## The gun has one lamp that keeps glowing between two shots.
const GUN_HOLD := 0.11
const GUN_FADE := 0.16
const MAX_BEAMS := 6
const SCORCH_MARKS := 16
## Render layer of the ground, for decals.
const FLOOR_LAYER := 4
const BEAM_TIME := 0.16
const MAX_RINGS := 4
const STEP_PUFFS := 5
## Metres per second. Just slow enough to be seen.
const SLUG_SPEED := 85.0
const RING_TIME := 0.32
const MAX_FIRE_PATCHES := 10
const PATCH_FIRES := [[Vector3(0.0, 0.0, 0.05), 1.05], [Vector3(-0.58, 0.0, 0.22), 0.70], [Vector3(0.55, 0.0, -0.20), 0.78], [Vector3(0.12, 0.0, 0.62), 0.62]]
const MAX_BLASTS := 18
const MAX_HIT_SPARKS := 12
## Seconds the flash of a hit is seen.
const HIT_POP := 0.09
## At most this often a hit shows its star.
const HIT_POP_GAP := 0.07
const MAX_HIT_SPARKS_PER_FRAME := 3
const SCORCH_TIME := 6.0
const PC_LABELS := 16
const LABEL_TIME := 0.55
const LABEL_MERGE_RADIUS := 1.4
## The small screen of a phone gets fewer numbers at once.
const PHONE_LABELS := 10
const LABEL_POP := 0.09
## Damage numbers can be switched off in the settings.
static var numbers := true
var orange := StandardMaterial3D.new()
var hot_core := StandardMaterial3D.new()
var cyan := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()
var burst_pool: Array[Dictionary] = []
var label_pool: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var light_count := 0
var light_pool: Array[OmniLight3D] = []
## What every lamp of the pool is doing: its peak, how long it holds and how slowly it fades.
var lamps: Array[Dictionary] = []
var hit_pop_cooldown := 0.0
var muzzle_pool: Array[Dictionary] = []
var shell_pool: Array[Dictionary] = []
var smoke_pool: Array[Dictionary] = []
var flash_materials := {}
var beam_pool: Array[Dictionary] = []
var beam_looks := {}
var ring_pool: Array[Dictionary] = []
var ring_looks: Array = []
var step_puffs: Array[GPUParticles3D] = []
var slug: MeshInstance3D
## The mech and both arms of the Hellbringer.
var flame_jets: Array[FlameJet3D] = []
## Fires of the world, for burning floors.
var blaze: Blaze3D
var fire_patches: Array[Dictionary] = []
var blast_pool: Array[ComicBlast] = []
var hit_pool: Array[Dictionary] = []
var scorch_pool: Array[Dictionary] = []
var boss_queue: Array[Dictionary] = []
var hit_sparks_frame := 0
var scorch_cooldown := 0.0
var flash_meshes := {}
var dash_holder: Node3D
var dash_systems: Array[GPUParticles3D] = []
var orange_particles: SphereMesh
var cyan_particles: SphereMesh

func _ready() -> void:
	orange.albedo_color = Color("ff9326")
	orange.emission_enabled = true
	orange.emission = Color("ff6508")
	orange.emission_energy_multiplier = 2.8
	hot_core.albedo_color = Color("fff2b8")
	hot_core.emission_enabled = true
	hot_core.emission = Color("ff8c1a")
	hot_core.emission_energy_multiplier = 3.6
	cyan.albedo_color = Color("66fbff")
	cyan.emission_enabled = true
	cyan.emission = Color("13e6ef")
	cyan.emission_energy_multiplier = 1.6
	dark.albedo_color = Color("282e36")
	dark.metallic = 0.75
	dark.roughness = 0.42
	var draw := SphereMesh.new()
	draw.radius = 0.065
	draw.height = 0.13
	draw.material = orange
	orange_particles = draw
	cyan_particles = draw.duplicate()
	cyan_particles.material = cyan
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.24
	orb_mesh.height = 0.48
	var scrap_mesh := BoxMesh.new()
	scrap_mesh.size = Vector3(0.14, 0.08, 0.18)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 180
	process.initial_velocity_min = 1.4
	process.initial_velocity_max = 4.6
	process.gravity = Vector3(0, -5.0, 0)
	if not ComicLook.lite():
		setup_weapon_pools()
	for i in range(MAX_BURSTS):
		var holder := Node3D.new()
		add_child(holder)
		var spark: Variant = CPUParticles3D.new() if ComicLook.lite() else GPUParticles3D.new()
		if ComicLook.lite(): spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(spark)
		if spark is GPUParticles3D:
			spark.process_material = process
			spark.draw_pass_1 = draw
		else:
			spark.mesh = draw
			spark.direction = Vector3.UP
			spark.spread = 180
			spark.initial_velocity_min = 1.4
			spark.initial_velocity_max = 4.6
			spark.gravity = Vector3(0, -5.0, 0)
		spark.amount = 9 if ComicLook.lite() else 18
		spark.lifetime = 0.45
		spark.one_shot = true
		spark.explosiveness = 0.95
		spark.emitting = false
		var lamp: OmniLight3D = null
		if ComicLook.lite():
			lamp = OmniLight3D.new()
			lamp.light_color = Color("ff7b1c")
			lamp.light_energy = 2.2
			lamp.omni_range = 3.2
			lamp.visible = false
			holder.add_child(lamp)
		var orb := MeshInstance3D.new()
		orb.mesh = orb_mesh
		orb.material_override = hot_core
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(orb)
		var debris: Array[Dictionary] = []
		for j in range(4):
			var piece := MeshInstance3D.new()
			piece.mesh = scrap_mesh
			piece.material_override = dark
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(piece)
			debris.append({"node": piece, "velocity": Vector3.ZERO})
		holder.visible = false
		burst_pool.append({"node": holder, "spark": spark, "lamp": lamp, "orb": orb, "debris": debris, "active": false, "light_on": false})
	for i in range(MAX_LABELS if ComicLook.lite() else PC_LABELS):
		var label := Label3D.new()
		label.font_size = 38 if ComicLook.lite() else 72
		if not ComicLook.lite():
			label.pixel_size = 0.0095
			label.font = ScrapUI.font(700, 0)
			label.shaded = false
			label.render_priority = 20
			label.outline_modulate = Color(0.04, 0.02, 0.01, 1.0)
		label.outline_size = 7 if ComicLook.lite() else 18
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.visible = false
		add_child(label)
		label_pool.append({"node": label, "active": false, "total": 0.75, "value": 0, "strong": false})
	call_deferred("prewarm")

# PC-only pools; existing explosion lights share the same eight slots.
static var soft_tex: Texture2D

static func soft_texture() -> Texture2D:
	if soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		soft_tex = t
	return soft_tex

# Soft billboard particle material (additive for fire, alpha for smoke).
static func soft_material(additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = soft_texture()
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not OS.has_feature("mobile"):
		# Fade where a billboard meets the floor instead of a hard cut line.
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.45
	return m

# Gradient from start to a fully transparent end colour.
static func fade_ramp(start: Color, mid: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([start, mid, Color(mid.r, mid.g, mid.b, 0.0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

func flash_star(spikes: int, outer: float, inner: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := spikes * 2
	for i in range(n):
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var ra := outer if i % 2 == 0 else inner
		var rb := outer if (i + 1) % 2 == 0 else inner
		st.set_color(Color(1, 1, 1, 1))
		st.add_vertex(Vector3.ZERO)
		st.set_color(Color(1, 1, 1, 0.35 if ra == outer else 0.8))
		st.add_vertex(Vector3(cos(a) * ra, 0, sin(a) * ra))
		st.set_color(Color(1, 1, 1, 0.35 if rb == outer else 0.8))
		st.add_vertex(Vector3(cos(b) * rb, 0, sin(b) * rb))
	return st.commit()

# Forward-pointing cone/spike along +X.
func flash_cone(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(-0.15, 0, 0), Vector3(0, 0, -width), Vector3(length, 0, 0), Vector3(-0.15, 0, 0), Vector3(length, 0, 0), Vector3(0, 0, width), Vector3(-0.15, 0, 0), Vector3(0, 0, width), Vector3(-0.3, 0, 0), Vector3(-0.15, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, -width)]
	for v in pts:
		st.set_color(Color(1, 1, 1, clampf(1.0 - v.x / length, 0.0, 1.0) * (0.45 if absf(v.z) > 0.0 else 1.0)))
		st.add_vertex(v)
	return st.commit()

# Small brass casing: hexagonal prism, not a primitive node.
func casing_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.035
	var h := 0.09
	for i in range(6):
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		var p0 := Vector3(cos(a) * r, sin(a) * r, -h)
		var p1 := Vector3(cos(b) * r, sin(b) * r, -h)
		var p2 := Vector3(cos(b) * r, sin(b) * r, h)
		var p3 := Vector3(cos(a) * r, sin(a) * r, h)
		for v in [p0, p1, p2, p0, p2, p3]:
			st.add_vertex(v)
		var c0 := Vector3(0, 0, -h)
		var c1 := Vector3(0, 0, h)
		for v in [c0, p1, p0, c1, p3, p2]:
			st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh

func setup_weapon_pools() -> void:
	for i in range(PHONE_LIGHTS if OS.has_feature("mobile") else MAX_LIGHTS):
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ff7a1a")
		lamp.shadow_enabled = false
		# Muzzle light hits the scene, not the mech itself (layer 2), or it burns out white.
		lamp.light_cull_mask = 0xFFFFF & ~2
		lamp.visible = false
		add_child(lamp)
		light_pool.append(lamp)
		lamps.append({"peak": 0.0, "level": 0.0, "hold": 0.0, "fade": 0.1, "key": ""})
	var flash_colors := {"orange": Color("ff7a1a"), "hot": Color("ffe2b0"), "cyan": Color("33f5ff")}
	for key: String in flash_colors:
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var col: Color = flash_colors[key]
		fm.albedo_color = col
		fm.emission_enabled = true
		fm.emission = col
		fm.emission_energy_multiplier = 2.6 if key == "hot" else 5.0
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.vertex_color_use_as_albedo = true
		flash_materials[key] = fm
	flash_meshes = {
		"star": flash_star(8, 0.55, 0.13),
		"burst": flash_star(12, 0.6, 0.3),
		"cone": flash_cone(1.1, 0.34),
		"spike": flash_cone(1.7, 0.12),
	}
	for i in range(MAX_MUZZLES):
		var flash := MeshInstance3D.new()
		flash.mesh = flash_meshes["star"]
		flash.material_override = flash_materials["orange"]
		flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash.visible = false
		add_child(flash)
		muzzle_pool.append({"node": flash, "life": 0.0, "size": 1.0, "drift": Vector3.ZERO})
	var casing_mat := StandardMaterial3D.new()
	casing_mat.albedo_color = Color("b08a4a")
	casing_mat.metallic = 0.8
	casing_mat.roughness = 0.4
	var shell_mesh := casing_mesh(casing_mat)
	for i in range(MAX_SHELLS):
		var shell := MeshInstance3D.new()
		shell.mesh = shell_mesh
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.visible = false
		add_child(shell)
		shell_pool.append({"node": shell, "life": 0.0, "velocity": Vector3.ZERO})
	var smoke_quad := QuadMesh.new()
	smoke_quad.size = Vector2.ONE
	smoke_quad.material = soft_material(false)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 45.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 0.9
	process.gravity = Vector3(0, 0.5, 0)
	process.scale_min = 0.3
	process.scale_max = 0.5
	process.scale_curve = grow_curve()
	process.color_ramp = fade_ramp(Color(0.6, 0.58, 0.55, 0.5), Color(0.35, 0.34, 0.33, 0.3))
	for i in range(MAX_MUZZLE_SMOKE):
		var smoke := GPUParticles3D.new()
		smoke.process_material = process
		smoke.draw_pass_1 = smoke_quad
		smoke.amount = SMOKE_PARTICLES
		smoke.lifetime = 0.6
		smoke.one_shot = true
		smoke.explosiveness = 0.6
		smoke.emitting = false
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smoke)
		smoke_pool.append({"node": smoke, "life": 0.0})
	setup_beam_flame_pools()
	setup_3b_pools()
	setup_dash()

static func grow_curve() -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(1, 1.6))
	var t := CurveTexture.new()
	t.curve = c
	return t

## Lets a lamp flare up. With a `key` the lamp of the same key is used again as long as it still glows.
func flare(pos: Vector3, energy: float, radius: float, color: Color, hold: float, fade: float, key := "") -> void:
	var free := -1
	for i in light_pool.size():
		if key != "" and light_pool[i].visible and lamps[i].key == key:
			free = i
			break
		if free < 0 and not light_pool[i].visible:
			free = i
	if free < 0:
		return
	var lamp := light_pool[free]
	var glow := lamps[free]
	if not lamp.visible:
		lamp.visible = true
		light_count += 1
		glow.level = 0.0
		lamp.light_energy = 0.0
		lamp.omni_range = radius
		lamp.light_color = color
	else:
		lamp.omni_range = maxf(lamp.omni_range, radius)
		lamp.light_color = lamp.light_color.lerp(color, 0.35)
	lamp.position = pos
	glow.key = key
	glow.peak = energy
	glow.hold = hold
	glow.fade = fade


func _update_lamps(delta: float) -> void:
	for i in light_pool.size():
		var lamp := light_pool[i]
		if not lamp.visible:
			continue
		var glow := lamps[i]
		glow.hold -= delta
		var wanted: float = glow.peak if glow.hold > 0.0 else 0.0
		var pace: float = LAMP_SWELL if wanted > glow.level else 1.0 / glow.fade
		glow.level = lerpf(glow.level, wanted, 1.0 - exp(-pace * delta))
		lamp.light_energy = glow.level
		if glow.hold <= 0.0 and glow.level < LAMP_DARK:
			lamp.visible = false
			glow.key = ""
			light_count -= 1

## `drift` is the speed of the mech: the flash stays at the barrel while it walks.
func muzzle(p: Vector2, direction: Vector2, kind: String, world_origin := Vector3.INF, drift := Vector3.ZERO) -> void:
	if ComicLook.lite():
		return
	var pos := world_origin if world_origin != Vector3.INF else point(p, 0.8)
	var shape := "star"
	var mat := "orange"
	var size := 1.0
	var energy := 1.6
	var radius := 2.4
	match kind:
		"minigun":
			size = 1.15 + randf() * 0.35
			energy = 2.4
			radius = 3.2
		"rocket":
			size = 2.3
			energy = 4.2
			radius = 4.6
		"swarm":
			shape = "burst"
			size = 1.5
			energy = 2.6
			radius = 3.4
		"laser":
			shape = "spike"
			mat = "hot"
			size = 1.1
			energy = 2.2
		"plasma":
			shape = "burst"
			mat = "cyan"
			size = 1.5
			energy = 2.8
			radius = 3.4
		"flamethrower":
			shape = "cone"
			size = 0.65
			energy = 1.6
		"autocannon":
			shape = "burst"
			size = 2.1
			energy = 4.2
			radius = 4.4
		"railgun":
			shape = "spike"
			mat = "cyan"
			size = 1.7
			energy = 4.0
			radius = 5.0
		"mortar":
			size = 2.2
			energy = 4.0
			radius = 4.4
		"turret":
			mat = "hot"
			size = 1.1
			energy = 2.0
			radius = 2.8
		"drone":
			size = 0.6
			energy = 1.0
			radius = 1.8
	for slot in muzzle_pool:
		if slot.life <= 0.0:
			slot.life = MUZZLE_TIME
			slot.drift = drift
			slot.node.mesh = flash_meshes[shape]
			slot.node.material_override = flash_materials[mat]
			slot.node.position = pos
			slot.node.rotation.y = -direction.angle()
			slot.node.scale = Vector3(size, 1, size)
			slot.node.visible = true
			slot.size = size
			var tint: Color = {"hot": Color("ffcf94"), "cyan": Color("33f5ff")}.get(mat, Color("ff7a1a"))
			flare(pos, energy * 0.6, radius, tint, GUN_HOLD, GUN_FADE, "gun_" + kind)
			break
	if kind in ["minigun", "rocket", "swarm", "autocannon", "mortar"]:
		for slot in smoke_pool:
			if slot.life <= 0.0:
				slot.life = 0.65
				slot.node.position = pos + Vector3(direction.x, 0, direction.y) * 0.3
				slot.node.scale = Vector3.ONE * (1.6 if kind != "minigun" else 0.7)
				slot.node.restart()
				slot.node.emitting = true
				break
	if kind == "minigun":
		for slot in shell_pool:
			if slot.life <= 0.0:
				slot.life = 0.6
				slot.node.position = pos
				slot.node.visible = true
				slot.node.rotation = Vector3(0, -direction.angle(), 0)
				var side := Vector2(-direction.y, direction.x) * (2.2 + randf() * 0.8)
				slot.velocity = Vector3(side.x, 2.4 + randf(), side.y)
				break

# ---- 3a-3: laser beam, flame cone, plasma ring (PC only, all pooled) ----
func ribbon_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-0.5, 0.5]:
		var quad := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, side), Vector3(0, 0, 0), Vector3(1, 0, side), Vector3(0, 0, side)]
		for v in quad:
			st.set_color(Color(1, 1, 1, 1.0 if v.z == 0.0 else 0.0))
			st.add_vertex(v)
	return st.commit()

func ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	for i in range(n):
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var radii := [0.86, 0.97, 1.0]
		var alphas := [0.0, 1.0, 0.0]
		for k in range(2):
			var r0: float = radii[k]
			var r1: float = radii[k + 1]
			var a0: float = alphas[k]
			var a1: float = alphas[k + 1]
			var corners := [[a, r0, a0], [a, r1, a1], [b, r1, a1], [a, r0, a0], [b, r1, a1], [b, r0, a0]]
			for c in corners:
				st.set_color(Color(1, 1, 1, c[2]))
				st.add_vertex(Vector3(cos(c[0]) * c[1], 0, sin(c[0]) * c[1]))
	return st.commit()

func additive_material(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func soft_system(amount: int, life: float, one_shot: bool, additive: bool, proc: ParticleProcessMaterial, size := 1.0) -> GPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = soft_material(additive)
	var ps := GPUParticles3D.new()
	ps.process_material = proc
	ps.draw_pass_1 = quad
	ps.amount = amount
	ps.lifetime = life
	ps.one_shot = one_shot
	ps.explosiveness = 1.0 if one_shot else 0.0
	ps.emitting = false
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ps

func proc_material(dir: Vector3, spread: float, vmin: float, vmax: float, gravity: Vector3, smin: float, smax: float, ramp: GradientTexture1D, grow := true) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = gravity
	pm.scale_min = smin
	pm.scale_max = smax
	if grow:
		pm.scale_curve = grow_curve()
	pm.color_ramp = ramp
	return pm

func flame_jet() -> FlameJet3D:
	var jet := FlameJet3D.new()
	jet.sparks = soft_system(14, 0.5, false, true, proc_material(Vector3.RIGHT, 14, 5.0, 10.0, Vector3(0, -3, 0), 0.05, 0.10, fade_ramp(Color(1, 0.95, 0.6, 1), Color(1, 0.5, 0.1, 0.9)), false))
	add_child(jet)
	add_child(jet.sparks)
	jet.set_instance_shader_parameter("offset", flame_jets.size() * 0.37)
	return jet

func setup_beam_flame_pools() -> void:
	var ribbon := ribbon_mesh()
	beam_looks = {
		"orange": [additive_material(Color("ff7a1a"), 1.6), additive_material(Color("ffe0b0"), 2.4), 1.0],
		"cyan": [ComicLook.shader_material("comic_bolt"), additive_material(Color("9fe8ff"), 0.8), 2.6],
		"red": [additive_material(Color("ff2a2a"), 2.0), additive_material(Color("ffd9d0"), 2.6), 2.6],
	}
	var up := Vector3.UP
	var glow_proc := proc_material(up, 0, 0, 0, Vector3.ZERO, 0.9, 1.1, fade_ramp(Color(1, 0.8, 0.45, 1), Color(1, 0.4, 0.08, 0.7)))
	var spark_proc := proc_material(up, 180, 2.0, 4.5, Vector3(0, -4, 0), 0.08, 0.14, fade_ramp(Color(1, 0.9, 0.6, 1), Color(1, 0.5, 0.1, 0.9)), false)
	for i in range(MAX_BEAMS):
		var glow := MeshInstance3D.new()
		glow.mesh = ribbon
		glow.material_override = beam_looks.orange[0]
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		add_child(glow)
		var core := MeshInstance3D.new()
		core.mesh = ribbon
		core.material_override = beam_looks.orange[1]
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core.visible = false
		add_child(core)
		var impact_glow := soft_system(3, 0.3, true, true, glow_proc)
		add_child(impact_glow)
		var impact_sparks := soft_system(8, 0.4, true, true, spark_proc)
		add_child(impact_sparks)
		beam_pool.append({"glow": glow, "core": core, "impact_glow": impact_glow, "impact_sparks": impact_sparks, "life": 0.0, "impact": 0.0, "length": 1.0, "width": 1.0})
	for i in range(3):
		flame_jets.append(flame_jet())
	for i in range(MAX_FIRE_PATCHES):
		fire_patches.append({"at": Vector3.ZERO, "time": 0.0, "age": 0.0})
	slug = MeshInstance3D.new()
	slug.name = "Slug"
	slug.mesh = ComicLook.mesh("slug")
	slug.material_override = ComicLook.shader_material("comic", {"glow": 3.0, "rust": 0.0, "detail": 2.0})
	slug.scale = Vector3.ONE * 2.2
	slug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slug.visible = false
	add_child(slug)
	var rmesh := ring_mesh()
	var rmat := additive_material(Color("ff7a1a"), 1.1)
	ring_looks = [rmat, additive_material(Color("33f5ff"), 1.1)]
	for i in range(MAX_RINGS):
		var ring := MeshInstance3D.new()
		ring.mesh = rmesh
		ring.material_override = rmat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		ring_pool.append({"node": ring, "life": 0.0, "radius": 1.0})

# Laser: continuous ribbon from muzzle to hit point / end of range.
func beam(start: Vector2, direction: Vector2, length: float, hit: bool, world_origin := Vector3.INF, tint := "orange", drop := 0.0) -> void:
	if ComicLook.lite():
		return
	for slot in beam_pool:
		if slot.life <= 0.0:
			slot.life = BEAM_TIME if tint == "orange" else BEAM_TIME * 2.2
			slot.width = beam_looks[tint][2]
			slot.glow.material_override = beam_looks[tint][0]
			slot.core.material_override = beam_looks[tint][1]
			slot.length = length / 50.0
			var pos := world_origin if world_origin != Vector3.INF else point(start, 0.8)
			for key in ["glow", "core"]:
				slot[key].position = pos + (Vector3(0, 0.01, 0) if key == "core" else Vector3.ZERO)
				slot[key].rotation = Vector3(0, -direction.angle(), -asin(clampf(drop / slot.length, -1.0, 1.0)))
				slot[key].visible = true
			if tint == "cyan" and world_origin != Vector3.INF:
				_fly_slug(pos, direction, slot.length)
			slot.impact = 0.0
			if hit:
				slot.impact = 0.35
				var end := point(start + direction * length, 0.8)
				for key in ["impact_glow", "impact_sparks"]:
					slot[key].position = end
					slot[key].restart()
					slot[key].emitting = true
			update_beam(slot)
			return

## The slug itself, at the head of its lightning.
func _fly_slug(from: Vector3, direction: Vector2, length: float) -> void:
	slug.visible = true
	slug.position = from
	slug.rotation.y = -direction.angle() - PI / 2.0
	var tween := create_tween()
	tween.tween_property(slug, "position", from + Vector3(direction.x, 0, direction.y) * length, length / SLUG_SPEED)
	tween.tween_callback(slug.hide)

func update_beam(slot: Dictionary) -> void:
	var fade: float = clampf(slot.life / BEAM_TIME, 0.0, 1.0)
	var flicker := 0.85 + randf() * 0.3
	slot.glow.scale = Vector3(slot.length, 1, 0.6 * slot.width * flicker * (0.4 + 0.6 * fade))
	slot.core.scale = Vector3(slot.length, 1, 0.16 * slot.width * flicker * (0.4 + 0.6 * fade))

# Flame cone: one emitter set, kept alive while the weapon keeps firing.
func flame(start: Vector2, direction: Vector2, world_origin := Vector3.INF) -> void:
	if ComicLook.lite():
		return
	_jet(flame_jets[0], world_origin if world_origin != Vector3.INF else point(start, 0.8), Vector3(direction.x, 0.0, direction.y))

func _jet(jet: FlameJet3D, at: Vector3, way: Vector3, size := 1.0) -> void:
	jet.aim(at, way, size)
	jet.sparks.position = at
	jet.sparks.rotation = Vector3(0.0, -atan2(way.z, way.x), 0.0)

## Both arms of the Hellbringer, `muzzles` in the world. The jets fall to the floor.
func boss_flames(muzzles: Array[Vector3], direction: Vector2) -> void:
	if ComicLook.lite():
		return
	for i in muzzles.size():
		_jet(flame_jets[i + 1], muzzles[i], Vector3(direction.x, -0.44, direction.y), 1.4)

## Rail shot of the Void Reaper: down from the muzzle, then flat over the floor.
func rail(p: Vector2, direction: Vector2, length: float, tip: Vector3, tint := "red") -> void:
	if ComicLook.lite():
		return
	var from := Vector2(tip.x, tip.z) * 50.0
	var reach := maxf((from - p).dot(direction), 0.0) + 190.0
	var ground := point(p + direction * reach, 0.5)
	beam(p, direction, length - reach, false, ground, tint)
	var way := Vector2(ground.x - tip.x, ground.z - tip.z)
	beam(p, way.normalized(), tip.distance_to(ground) * 50.0, false, tip, tint, tip.y - ground.y)
	muzzle(p, direction, "railgun", tip)
	for i in range(4):
		explode(p + direction * (reach + 30.0 + i * 170.0), 0)

## Burning floor left by a fire mortar.
func fire_patch(p: Vector2, time: float) -> void:
	if ComicLook.lite():
		return
	var patch: Dictionary = fire_patches[0]
	for candidate in fire_patches:
		if candidate.time < patch.time:
			patch = candidate
	patch.time = time
	patch.age = 0.0
	patch.at = point(p, 0.06)

func plasma_impact(p: Vector2, radius: float) -> void:
	if ComicLook.lite():
		burst(p, "explosion")
		return
	blow(p, "plasma", radius / 50.0 * 1.05, 0.7)

func shock_ring(p: Vector2, radius: float, cold := false) -> void:
	for slot in ring_pool:
		if slot.life <= 0.0:
			slot.node.material_override = ring_looks[int(cold)]
			slot.life = RING_TIME
			slot.radius = radius / 50.0
			slot.node.position = point(p, 0.12)
			slot.node.visible = true
			slot.node.scale = Vector3.ONE * 0.2
			slot.node.transparency = 0.0
			break

## Mortar shell, for both sides.
func shell_impact(p: Vector2, radius: float, kind := "ground") -> void:
	if ComicLook.lite():
		burst(p, "explosion")
		return
	blow(p, kind, radius / 50.0 * 1.25)
	scorch(p, radius / 55.0)

func update_beams_flames_rings(delta: float) -> void:
	for slot in beam_pool:
		if slot.life > 0.0:
			slot.life -= delta
			if slot.life <= 0.0:
				slot.glow.visible = false
				slot.core.visible = false
			else:
				update_beam(slot)
		if slot.impact > 0.0:
			slot.impact -= delta
			if slot.impact <= 0.0:
				slot.impact_glow.emitting = false
				slot.impact_sparks.emitting = false
	for jet in flame_jets:
		jet.advance(delta)
	for i in fire_patches.size():
		var slot := fire_patches[i]
		if slot.time > 0.0 and blaze:
			slot.time -= delta
			slot.age += delta
			var grown := smoothstep(0.0, 0.35, float(slot.age)) * smoothstep(0.0, 0.6, float(slot.time))
			for spot: Array in PATCH_FIRES:
				blaze.burn(slot.at + (spot[0] as Vector3), float(spot[1]) * grown, i * 2.3 + float(spot[1]) * 9.0)
			blaze.fume(slot.at + Vector3(0, 0.4, 0), 0.8 * grown, i)
	for slot in ring_pool:
		if slot.life > 0.0:
			slot.life -= delta
			var t := clampf(1.0 - slot.life / RING_TIME, 0.0, 1.0)
			slot.node.scale = Vector3.ONE * lerpf(0.2, slot.radius, 1.0 - pow(1.0 - t, 2.0))
			slot.node.transparency = t
			if slot.life <= 0.0:
				slot.node.visible = false

# ---- 3b: hit sparks, death blasts, scorch decals (PC only, all pooled) ----
func setup_3b_pools() -> void:
	for i in range(MAX_BLASTS):
		var picture := ComicBlast.new()
		add_child(picture)
		blast_pool.append(picture)
	var hit_proc := proc_material(Vector3(1, 0.35, 0), 48, 3.5, 10.0, Vector3(0, -9, 0), 0.07, 0.15, fade_ramp(Color(1, 0.95, 0.6, 1), Color(1, 0.5, 0.1, 0.9)), false)
	for i in range(MAX_HIT_SPARKS):
		var holder := Node3D.new()
		add_child(holder)
		var ps := soft_system(9, 0.3, true, true, hit_proc)
		holder.add_child(ps)
		var pop := MeshInstance3D.new()
		pop.mesh = flash_meshes["burst"]
		pop.material_override = flash_materials["hot"]
		pop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pop.visible = false
		holder.add_child(pop)
		hit_pool.append({"node": holder, "ps": ps, "pop": pop, "pop_size": 1.0, "life": 0.0})
	for decal in _build_scorch_decals():
		scorch_pool.append({"node": decal, "life": 0.0})

# Hidden burn marks for places where something died.
func _build_scorch_decals() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var tex: Texture2D = load("res://assets/arena/soot.png")
	for i in SCORCH_MARKS:
		var decal := Mark3D.floor_mark(tex, FLOOR_LAYER)
		decal.name = "Scorch" + str(i)
		if decal is Decal:
			decal.distance_fade_enabled = true
			decal.distance_fade_begin = 28.0
			decal.distance_fade_length = 10.0
			decal.upper_fade = 0.2
			decal.lower_fade = 0.2
		decal.modulate = Color(1, 1, 1, 0.6)
		decal.visible = false
		add_child(decal)
		out.append(decal)
	return out

# Hit: sparks at the impact point flying along the shot direction. Rate limited.
func hit(p: Vector2, direction: Vector2, strong := false) -> void:
	if ComicLook.lite() or hit_sparks_frame >= MAX_HIT_SPARKS_PER_FRAME:
		return
	for slot in hit_pool:
		if slot.life <= 0.0:
			hit_sparks_frame += 1
			slot.life = 0.3
			slot.node.position = point(p, 0.6)
			slot.node.rotation.y = -direction.angle()
			slot.node.scale = Vector3.ONE * (1.7 if strong else 1.1)
			slot.pop.visible = hit_pop_cooldown <= 0.0
			if slot.pop.visible:
				hit_pop_cooldown = HIT_POP_GAP
			slot.pop.rotation.y = randf() * TAU
			slot.pop_size = 1.0 if strong else 0.7
			slot.pop.scale = Vector3.ONE * slot.pop_size
			slot.ps.restart()
			slot.ps.emitting = true
			return

## The six explosions. `reach` is half the width of the drawing in metres.
func blow(p: Vector2, kind: String, reach: float, height := 0.35) -> void:
	var slot: ComicBlast = null
	for candidate in blast_pool:
		if candidate.life <= 0.0:
			slot = candidate
			break
	if slot == null:
		# Small ones are left out when everything is on fire already.
		if reach < 1.2:
			return
		slot = blast_pool[0]
		for candidate in blast_pool:
			if candidate.life < slot.life:
				slot = candidate
	slot.play(kind, point(p, height), reach)
	var cold := kind in ["plasma", "shock"]
	flare(point(p, 0.9), clampf(reach, 0.6, 3.0), 2.0 + reach * 1.3, Color("33d5ff") if cold else Color("ff8a2a"), 0.05 + reach * 0.03, 0.10 + reach * 0.05)


# Class 0 = swarm (cheap), 1 = brute / ranged / rocket, 2 = boss stage.
func explode(p: Vector2, cls: int) -> void:
	blow(p, ["shrapnel", "blast", "inferno"][cls], [0.95, 1.75, 3.4][cls])

func enemy_death(p: Vector2, kind: int) -> void:
	if ComicLook.lite():
		burst(p, "explosion")
		return
	if kind in CameraFeedback.BOSS_KINDS:
		boss_death(p)
		return
	if kind == EnemyTraits.BOMBER:
		blow(p, "inferno", 1.9)
	else:
		explode(p, 0 if kind == 0 else 1)
	if kind != 0 or scorch_cooldown <= 0.0:
		scorch(p, 1.0 if kind == 0 else 1.7)
		scorch_cooldown = 0.35

# Boss: three blasts within 0.5 s.
func boss_death(p: Vector2) -> void:
	var offsets := [Vector2(0, 0), Vector2(-35, 22), Vector2(30, -26)]
	for i in range(3):
		boss_queue.append({"t": 0.22 * i, "pos": p + offsets[i]})
	scorch(p, 3.0)

func scorch(p: Vector2, size: float) -> void:
	var slot: Dictionary = scorch_pool[0]
	for candidate in scorch_pool:
		if candidate.life <= 0.0:
			slot = candidate
			break
		if candidate.life < slot.life:
			slot = candidate
	# A mark that still shows must not jump away. Only the large ones of a boss may take its place.
	if slot.life > SCORCH_TIME * 0.25 and size < 2.0:
		return
	slot.life = SCORCH_TIME
	slot.node.position = Vector3(p.x / 50.0, 0.0 if slot.node is Mark3D else -0.05, p.y / 50.0)
	slot.node.rotation.y = randf() * TAU
	slot.node.size = Vector3(size * 1.6, 0.5, size * 1.6)
	slot.node.modulate = Color(0.55, 0.5, 0.46, 1.0)
	slot.node.visible = true

## Dust under a heavy foot.
func step_dust(at: Vector3) -> void:
	if ComicLook.lite():
		return
	for ps in step_puffs:
		if not ps.emitting:
			ps.position = Vector3(at.x, 0.08, at.z)
			ps.restart()
			ps.emitting = true
			return

func active_blasts() -> int:
	var n := 0
	for slot in blast_pool:
		if slot.life > 0.0:
			n += 1
	return n

func update_3b(delta: float) -> void:
	hit_sparks_frame = 0
	hit_pop_cooldown = maxf(0.0, hit_pop_cooldown - delta)
	scorch_cooldown = maxf(0.0, scorch_cooldown - delta)
	for item in boss_queue:
		item.t -= delta
		if item.t <= 0.0:
			explode(item.pos, 2)
	boss_queue = boss_queue.filter(func(item): return item.t > 0.0)
	for picture in blast_pool:
		if picture.life > 0.0:
			picture.advance(delta)
	for slot in hit_pool:
		if slot.life > 0.0:
			slot.life -= delta
			if slot.pop.visible:
				# The star shrinks away instead of going out.
				var left: float = (slot.life - 0.3 + HIT_POP) / HIT_POP
				slot.pop.visible = left > 0.0
				slot.pop.scale = Vector3.ONE * maxf(slot.pop_size * sqrt(maxf(left, 0.0)), 0.01)
			if slot.life <= 0.0:
				slot.ps.emitting = false
	for slot in scorch_pool:
		if slot.life > 0.0:
			slot.life -= delta
			var a := clampf(slot.life / (SCORCH_TIME * 0.6), 0.0, 1.0)
			slot.node.modulate.a = a
			if slot.life <= 0.0:
				slot.node.visible = false

func update_weapon_pools(delta: float) -> void:
	update_3b(delta)
	update_beams_flames_rings(delta)
	_update_lamps(delta)
	for slot in muzzle_pool:
		if slot.life > 0.0:
			slot.life -= delta
			slot.node.position += slot.drift * delta
			var left := clampf(slot.life / MUZZLE_TIME, 0.0, 1.0)
			slot.node.scale = Vector3(slot.size, 1, slot.size) * (0.35 + 0.65 * sqrt(left))
			if slot.life <= 0.0:
				slot.node.visible = false
	for slot in shell_pool:
		if slot.life > 0.0:
			slot.life -= delta
			slot.node.position += slot.velocity * delta
			slot.velocity.y -= 7.0 * delta
			slot.node.rotate_x(delta * 9.0)
			if slot.life <= 0.0:
				slot.node.visible = false
	for slot in smoke_pool:
		if slot.life > 0.0:
			slot.life -= delta
			if slot.life <= 0.0:
				slot.node.emitting = false

# Thruster exhaust and dust that stay behind when the mech dashes.
func setup_dash() -> void:
	var puff := proc_material(Vector3.UP, 78.0, 0.5, 1.1, Vector3(0, 0.3, 0), 0.22, 0.40, fade_ramp(Color(0.66, 0.57, 0.45, 0.85), Color(0.50, 0.43, 0.35, 0.5)))
	for i in STEP_PUFFS:
		var ps := soft_system(5, 0.55, true, false, puff)
		ps.draw_pass_1.material = ComicLook.shader_material("comic_puff", {"opacity": 0.75})
		add_child(ps)
		step_puffs.append(ps)
	var fire := proc_material(Vector3.UP, 11.0, 1.5, 13.0, Vector3.ZERO, 0.22, 0.5, fade_ramp(Color(0.45, 0.9, 1.0, 0.9), Color(1.0, 0.42, 0.08, 0.6)), false)
	var dust := proc_material(Vector3.UP, 38.0, 0.8, 3.2, Vector3(0, 0.5, 0), 0.7, 1.2, fade_ramp(Color(0.42, 0.4, 0.38, 0.5), Color(0.24, 0.23, 0.22, 0.3)))
	dash_holder = Node3D.new()
	add_child(dash_holder)
	dash_systems = [soft_system(28, 0.28, true, true, fire), soft_system(14, 0.7, true, false, dust)]
	for ps in dash_systems:
		ps.explosiveness = 0.75
		ps.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 6, 12))
		dash_holder.add_child(ps)

func dash(p: Vector2, direction: Vector2) -> void:
	if ComicLook.lite():
		burst(p, "pickup")
		return
	dash_holder.position = point(p, 0.45)
	# The particles leave along local +Y, which points against the movement.
	dash_holder.quaternion = Quaternion(Vector3.UP, Vector3(-direction.x, 0.12, -direction.y).normalized())
	for ps in dash_systems:
		ps.restart()
		ps.emitting = true

func prewarm() -> void:
	if not ComicLook.lite():
		dash(Vector2.ZERO, Vector2.RIGHT)
	if ComicLook.lite():
		burst(Vector2.ZERO, "explosion")
	else:
		for kind: String in ComicBlast.BOOKS:
			blow(Vector2.ZERO, kind, 1.5)
		flame(Vector2.ZERO, Vector2.RIGHT)
	burst(Vector2(10, 0), "pickup")
	burst(Vector2(-10, 0), "muzzle")
	damage(Vector2(0, 0), 24)
	for e in effects:
		e.life = 0.06

func point(p: Vector2, height := 0.42) -> Vector3:
	return Vector3(p.x / 50.0, height, p.y / 50.0)

func burst(p: Vector2, kind: String) -> void:
	if kind == "explosion" and not ComicLook.lite():
		explode(p, 1)
		return
	var slot: Dictionary = {}
	for candidate in burst_pool:
		if not candidate.active:
			slot = candidate
			break
	if slot.is_empty():
		return
	slot.active = true
	slot.kind = kind
	slot.life = 0.55 if kind == "explosion" else 0.35
	slot.node.position = point(p)
	slot.node.visible = true
	slot.orb.visible = kind == "explosion"
	slot.orb.scale = Vector3.ONE
	if slot.spark is GPUParticles3D:
		slot.spark.draw_pass_1 = cyan_particles if kind == "pickup" else orange_particles
	else:
		slot.spark.mesh = cyan_particles if kind == "pickup" else orange_particles
	slot.spark.restart()
	slot.spark.emitting = true
	if ComicLook.lite():
		slot.light_on = kind in ["explosion", "muzzle"] and light_count < MAX_LIGHTS
		slot.lamp.visible = slot.light_on
		if slot.light_on:
			light_count += 1
	elif kind == "muzzle":
		flare(slot.node.position, 1.4, 3.2, Color("ff8a2a"), 0.08, 0.16)
	for piece in slot.debris:
		piece.node.visible = kind == "explosion"
		piece.node.position = Vector3(randf_range(-0.25, 0.25), randf_range(0.08, 0.32), randf_range(-0.25, 0.25))
		piece.velocity = Vector3(randf_range(-2.4, 2.4), randf_range(1.2, 3.2), randf_range(-2.4, 2.4))
	effects.append(slot)

const NORMAL_COLOR := Color(1.0, 0.97, 0.90, 1.0)
const STRONG_COLOR := Color(1.35, 0.98, 0.24, 1.0)

## Numbers grow with their value, so a pellet stays small and a railgun hit stands out.
static func number_size(value: int, strong := false) -> float:
	return clampf(0.46 + 0.11 * log(maxf(value, 10.0) / 10.0), 0.46, 1.0) * (1.12 if strong else 1.0)


# PC: outlined numbers, white normal / gold strong (rocket, plasma, critical).
# Hits on the same spot within a short time are merged into one label.
func damage(p: Vector2, value: int, strong := false) -> void:
	if not numbers:
		return
	if ComicLook.lite():
		for slot in label_pool:
			if not slot.active:
				slot.active = true
				slot.label = true
				slot.total = 0.75
				slot.life = 0.75
				slot.node.text = str(value)
				slot.node.modulate = Color.WHITE
				slot.node.position = point(p, 0.95)
				slot.node.visible = true
				effects.append(slot)
				return
		return
	var pos := point(p, 0.95)
	for slot in label_pool:
		if slot.active and slot.life > 0.2 and Vector2(slot.node.position.x - pos.x, slot.node.position.z - pos.z).length() < LABEL_MERGE_RADIUS:
			slot.value += value
			slot.life = LABEL_TIME
			slot.node.text = str(slot.value)
			slot.node.position.y = pos.y
			if strong or slot.get("strong", false):
				slot.strong = true
				slot.node.modulate = STRONG_COLOR
			slot.size = number_size(slot.value, slot.strong)
			return
	if Mark3D.needed() and label_pool.filter(func(slot): return slot.active).size() >= PHONE_LABELS:
		return
	for slot in label_pool:
		if not slot.active:
			slot.active = true
			slot.label = true
			slot.total = LABEL_TIME
			slot.life = LABEL_TIME
			slot.value = value
			slot.strong = strong
			slot.node.text = str(value)
			slot.node.modulate = STRONG_COLOR if strong else NORMAL_COLOR
			slot.size = number_size(value, strong)
			slot.node.scale = Vector3.ONE * slot.size
			slot.drift = randf_range(-0.5, 0.5)
			slot.node.position = pos
			slot.node.visible = true
			effects.append(slot)
			return


func _process(delta: float) -> void:
	if not ComicLook.lite():
		update_weapon_pools(delta)
	for e in effects:
		e.life -= delta
		if e.get("label", false):
			e.node.position.y += delta * (1.15 if ComicLook.lite() else 1.5)
			if e.has("size"):
				# Every hit makes it jump for a moment.
				e.node.scale = Vector3.ONE * e.size * (1.0 + 0.35 * clampf(1.0 - (e.total - e.life) / LABEL_POP, 0.0, 1.0))
				e.node.position.x += e.drift * delta
			var alpha := clampf((e.life / e.total) * 4.0, 0.0, 1.0)
			e.node.modulate.a = alpha
			e.node.outline_modulate.a = alpha
		else:
			if e.orb.visible:
				var ratio := clampf(e.life / 0.55, 0.0, 1.0)
				e.orb.scale = Vector3.ONE * (0.15 + ratio * 0.95)
			for piece in e.debris:
				piece.node.position += piece.velocity * delta
				piece.velocity.y -= 5.5 * delta
				piece.node.rotate_x(delta * 5.0)
		if e.life <= 0:
			if e.get("light_on", false):
				e.lamp.visible = false
				e.light_on = false
				light_count -= 1
			e.node.visible = false
			e.active = false
	effects = effects.filter(func(e): return e.life > 0)
