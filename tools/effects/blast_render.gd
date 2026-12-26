extends SceneTree
## Lets the graphics card work out the six explosions as volumes of smoke and fire, page by page:
##   godot --path . --rendering-method forward_plus -s tools/effects/blast_render.gd -- <folder> <side> <pages> [kinds] [only these pages]
## The small ones have 16 pages: puff and lick are four clouds of smoke and of fire in four ages, flash is six
## muzzle flashes in two ages and four stars.
## Writes raw half floats that blast_book.py packs into the books of assets/effects.

const KINDS := ["blast", "blast_b", "inferno", "shrapnel", "ground", "plasma", "shock"]
## lumps: how many, how far they get, how big, how fast the outer ones cool, how far the plume rises.
const SETS := {
	"blast": {"seed": 5, "lumps": 12, "reach": 0.50, "size": Vector2(0.17, 0.29), "plume": 7, "rise": 1.02, "cool": 2.75, "tails": 8, "spikes": 11, "seat": 0.24, "ring": Vector3(0.80, 0.042, 0.42), "soot": Vector3(0.050, 0.046, 0.044), "hot": 1.12, "thick": 40.0, "fire": 1.0, "rough": 0.20, "fine": 0.95},
	"blast_b": {"seed": 47, "lumps": 13, "reach": 0.47, "size": Vector2(0.17, 0.27), "plume": 7, "rise": 0.96, "cool": 2.6, "tails": 9, "spikes": 12, "seat": 0.24, "ring": Vector3(0.78, 0.040, 0.42), "soot": Vector3(0.050, 0.046, 0.044), "hot": 1.12, "thick": 40.0, "fire": 1.0, "rough": 0.21, "fine": 1.05},
	"inferno": {"seed": 11, "lumps": 15, "reach": 0.56, "size": Vector2(0.18, 0.30), "plume": 9, "rise": 1.06, "cool": 2.2, "tails": 9, "spikes": 11, "seat": 0.25, "ring": Vector3(0.84, 0.044, 0.40), "ring_heat": 0.55, "soot": Vector3(0.036, 0.031, 0.029), "hot": 1.16, "thick": 42.0, "fire": 1.0, "rough": 0.21, "fine": 1.05},
	"shrapnel": {"seed": 3, "lumps": 13, "reach": 0.55, "size": Vector2(0.15, 0.25), "plume": 0, "rise": 0.0, "cool": 4.0, "tails": 10, "spikes": 22, "seat": 0.5, "soot": Vector3(0.095, 0.086, 0.078), "hot": 1.15, "thick": 30.0, "fire": 1.05, "rough": 0.18, "fine": 1.0, "round": true},
	"ground": {"seed": 8, "lumps": 10, "reach": 0.44, "size": Vector2(0.13, 0.24), "plume": 6, "rise": 0.78, "cool": 4.0, "tails": 11, "spikes": 19, "seat": 0.20, "ring": Vector3(0.80, 0.045, 0.45), "soot": Vector3(0.165, 0.122, 0.080), "hot": 1.12, "thick": 40.0, "fire": 1.0, "rough": 0.19, "fine": 1.1, "dirt": true},
	"plasma": {"seed": 21, "lumps": 13, "reach": 0.42, "size": Vector2(0.15, 0.25), "plume": 0, "rise": 0.0, "cool": 2.3, "tails": 0, "spikes": 16, "seat": 0.5, "soot": Vector3(0.05, 0.11, 0.19), "hot": 1.12, "thick": 20.0, "fire": 0.95, "rough": 0.19, "fine": 1.0, "round": true, "cold": true, "bolts": 10, "ring": Vector3(0.80, 0.034, 0.8), "ring_heat": 0.95},
	"shock": {"seed": 33, "lumps": 7, "reach": 0.16, "size": Vector2(0.08, 0.13), "plume": 0, "rise": 0.0, "cool": 2.4, "tails": 0, "spikes": 0, "seat": 0.5, "soot": Vector3(0.05, 0.11, 0.19), "hot": 1.2, "thick": 14.0, "fire": 1.6, "rough": 0.12, "fine": 1.2, "round": true, "cold": true, "bolts": 14, "bubble": true},
}
const SMALL := ["puff", "lick", "flash"]
## The mushroom cloud: 16 large pages, close together at the start.
const NUKE_PACE := 1.7
const GRAVITY := 1.5

var material := ShaderMaterial.new()


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var side := int(args[1])
	var pages := int(args[2])
	var kinds: PackedStringArray = args[3].split(",") if args.size() > 3 else PackedStringArray(KINDS)
	var only: PackedStringArray = args[4].split(",") if args.size() > 4 else PackedStringArray()
	var view := SubViewport.new()
	view.size = Vector2i(side, side)
	view.transparent_bg = true
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("tools/effects/blast_volume.gdshader"))
	material.shader = shader
	var rect := TextureRect.new()
	var dot := Image.create(side, side, false, Image.FORMAT_RGBA8)
	rect.texture = ImageTexture.create_from_image(dot)
	rect.size = Vector2(side, side)
	rect.material = material
	view.add_child(rect)
	root.add_child(view)
	for kind in kinds:
		for page in (16 if kind in SMALL or kind == "nuke" else pages):
			if not only.is_empty() and str(page) not in only:
				continue
			if kind == "nuke":
				_set_up_nuke(pow(page / 15.0, NUKE_PACE))
			elif kind in SMALL:
				_set_up_small(kind, page)
			else:
				_set_up(kind, page / float(pages - 1))
			for i in 2:
				await RenderingServer.frame_post_draw
			var image := view.get_texture().get_image()
			image.convert(Image.FORMAT_RGBAH)
			var file := FileAccess.open("%s/%s_%02d.rgbah" % [folder, kind, page], FileAccess.WRITE)
			file.store_buffer(image.get_data())
			file.close()
		print("BLAST ", kind)
	quit()


func _set_up(kind: String, t: float) -> void:
	var set_: Dictionary = SETS[kind]
	var round_: bool = set_.get("round", false)
	var dice := RandomNumberGenerator.new()
	dice.seed = set_.seed
	var out := 1.0 - exp(-7.5 * (t + 0.035))
	var puffs: Array[Vector4] = []
	var heats := PackedFloat32Array()
	var bang := smoothstep(0.0, 0.05, t + 0.02)
	# The charge itself.
	puffs.append(Vector4(0, 0.0 if round_ else 0.10 + 0.10 * t, 0, set_.size.y * (0.55 + 0.55 * out) * bang))
	heats.append(set_.hot * 1.08 * exp(-set_.cool * 0.8 * t))
	for k: int in int(set_.lumps):
		var a: float = TAU * (k + dice.randf_range(-0.35, 0.35)) / set_.lumps * 1.0
		var tilt := dice.randf_range(-1.1, 1.1) if round_ else dice.randf_range(0.05, 1.15)
		var way := Vector3(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt))
		var reach: float = set_.reach * dice.randf_range(0.72, 1.18)
		var size := dice.randf_range(set_.size.x, set_.size.y)
		var at := way * reach * out + Vector3(0, (0.0 if round_ else 0.07 + set_.rise * 0.16 * t), 0)
		puffs.append(Vector4(at.x, at.y, at.z, size * (0.42 + 0.62 * out) * (1.0 + 0.30 * t)))
		heats.append(set_.hot * dice.randf_range(0.88, 1.08) * exp(-set_.cool * dice.randf_range(0.8, 1.35) * t))
	for k: int in int(set_.plume):
		var share: float = (k + 1.0) / set_.plume
		var gone := maxf(0.0, t - 0.03)
		var high: float = set_.rise * share * (1.0 - exp(-4.2 * gone)) * (0.86 + 0.24 * t)
		var sway := Vector2.from_angle(k * 2.4 + dice.randf()) * dice.randf_range(0.05, 0.14) * (0.3 + share) * out
		var wide: float = lerpf(0.10, 0.21, pow(share, 0.8)) * dice.randf_range(0.9, 1.15)
		puffs.append(Vector4(sway.x, 0.10 + high, sway.y, wide * (0.35 + 0.75 * out) * (1.0 + 0.35 * t)))
		heats.append(set_.hot * exp(-set_.cool * (0.75 + 0.95 * share) * t))
	var tails_a: Array[Vector4] = []
	var tails_b: Array[Vector4] = []
	var tail_heat: Array[Vector2] = []
	# Tongues that shoot out of the blast and die at once.
	for k: int in int(set_.spikes):
		var a: float = TAU * (k + dice.randf_range(-0.4, 0.4)) / set_.spikes
		var tilt := dice.randf_range(-0.9, 0.9) if round_ else dice.randf_range(0.12, 1.35)
		var way := Vector3(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt))
		var long := dice.randf_range(0.55, 0.98)
		var last := dice.randf_range(0.20, 0.34) * (1.6 if set_.has("dirt") else 1.0)
		var age := t / last
		if age >= 1.0:
			continue
		var tip := long * (1.0 - exp(-5.0 * (age + 0.10)))
		var root_ := tip * smoothstep(0.25, 1.0, age) * 0.9
		var wide := dice.randf_range(0.050, 0.085) * (1.0 - age * 0.6) * (1.25 if set_.has("dirt") else 1.0)
		tails_a.append(_v4(way * root_ + Vector3(0, 0.0 if round_ else 0.05, 0), wide))
		tails_b.append(_v4(way * tip + Vector3(0, 0.0 if round_ else 0.05, 0), 0.002))
		var warm: float = (0.42 if set_.has("dirt") and k % 3 else 1.15) * (1.0 - age * 0.55)
		tail_heat.append(Vector2(warm, warm * 0.72))
	# Burning pieces and the smoke they leave.
	for k: int in int(set_.tails):
		var a: float = TAU * (k + dice.randf_range(-0.35, 0.35)) / set_.tails + 0.4
		var tilt := dice.randf_range(-0.7, 0.9) if round_ else dice.randf_range(0.35, 1.25)
		var way := Vector3(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt)) * dice.randf_range(2.7, 3.7)
		var thick := dice.randf_range(0.020, 0.034)
		var steps := 3
		for i in steps:
			var newer := t - 0.095 * i
			var older := t - 0.095 * (i + 1)
			if newer <= 0.0:
				continue
			older = maxf(older, 0.0)
			var fade := 1.0 - smoothstep(0.35, 0.80, t)
			var from := _path(way, older, round_)
			var to := _path(way, newer, round_)
			if to.y < 0.0 and not round_:
				continue
			var grown := (thick + 0.026 * (i + 1)) * fade
			tails_a.append(_v4(from, grown * smoothstep(0.0, 0.05, older)))
			tails_b.append(_v4(to, (thick * 1.3 if i == 0 else thick + 0.026 * i) * fade))
			var warm: float = 0.35 if set_.has("dirt") else 1.15
			tail_heat.append(Vector2(warm * exp(-2.6 * (i + 1)), warm * exp(-2.6 * i)) * (1.0 - 0.5 * t))
	var bolts: Array[Vector4] = []
	var bolt_look: Array[Vector2] = []
	if set_.has("bolts"):
		_lightning(set_, t, bolts, bolt_look)
	_fill(puffs, 28)
	_fill(tails_a, 40)
	_fill(tails_b, 40)
	var count := 0
	for h in tail_heat:
		count += 1
	material.set_shader_parameter("tail_count", mini(count, 40))
	while tail_heat.size() < 40:
		tail_heat.append(Vector2.ZERO)
	tail_heat.resize(40)
	var lump_count := heats.size()
	heats.resize(28)
	var end := smoothstep(0.42, 1.0, t)
	var ring := Vector4.ZERO
	if set_.has("ring"):
		var r: Vector3 = set_.ring
		ring = Vector4(0.12 + r.x * (1.0 - exp(-5.0 * t)), r.y * (0.7 + 1.1 * t), r.z * pow(1.0 - smoothstep(0.05, 0.75, t), 1.2) * smoothstep(0.0, 0.04, t), set_.get("ring_heat", 0.0) * (1.0 - t))
	material.set_shader_parameter("puffs", puffs)
	material.set_shader_parameter("puff_heat", heats)
	material.set_shader_parameter("puff_count", lump_count)
	material.set_shader_parameter("tail_a", tails_a)
	material.set_shader_parameter("tail_b", tails_b)
	material.set_shader_parameter("tail_heat", tail_heat)
	material.set_shader_parameter("bolt_count", mini(bolts.size(), 120))
	_fill(bolts, 120)
	while bolt_look.size() < 120:
		bolt_look.append(Vector2.ZERO)
	bolt_look.resize(120)
	material.set_shader_parameter("bolts", bolts)
	material.set_shader_parameter("bolt_look", bolt_look)
	material.set_shader_parameter("ring", ring)
	material.set_shader_parameter("seat", set_.seat)
	material.set_shader_parameter("pitch", 0.62)
	material.set_shader_parameter("spread", 0.62 + 0.55 * out + 0.12 * t)
	material.set_shader_parameter("churn", t * 0.75)
	material.set_shader_parameter("erode", end * 0.42)
	material.set_shader_parameter("rough", set_.rough * (0.55 + 0.45 * out))
	material.set_shader_parameter("fine", set_.fine)
	material.set_shader_parameter("thick", set_.thick * (1.0 - smoothstep(0.50, 1.0, t)) * (1.0 - 0.35 * t))
	material.set_shader_parameter("fire", set_.fire)
	material.set_shader_parameter("crack", 0.45 + 0.85 * smoothstep(0.02, 0.30, t))
	material.set_shader_parameter("soot", set_.soot)
	material.set_shader_parameter("dust", Vector3(0.02, 0.10, 0.2) if set_.has("cold") else Vector3(0.36, 0.29, 0.21))
	material.set_shader_parameter("cold", set_.get("cold", false))
	material.set_shader_parameter("ground", not round_)
	var bubble := Vector3.ZERO
	if set_.has("bubble"):
		bubble = Vector3(0.20 + 0.48 * (1.0 - exp(-7.0 * t)), pow(1.0 - t, 1.2) * 1.3, 0.62 * pow(1.0 - t, 1.5))
	material.set_shader_parameter("shell", bubble)
	var burst := maxf(0.0, 1.0 - t / 0.17)
	material.set_shader_parameter("flash", Vector4(0.0, 0.0 if round_ else 0.10, 0.26 + 0.5 * t / 0.17, burst * burst * 2.4))


func _set_up_nuke(t: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var puffs: Array[Vector4] = []
	var heats := PackedFloat32Array()
	var tails: Array[Vector4] = []
	var tail_heat: Array[Vector2] = []
	_fill(tails, 40)
	tail_heat.resize(40)
	var grow := 1.0 - exp(-5.5 * (t + 0.012))
	var high := 0.12 + 0.98 * (1.0 - exp(-4.4 * t)) + 0.10 * t
	var wide := 0.10 + 0.29 * grow + 0.07 * t
	var cool := exp(-2.1 * t)
	# The cap: a rolling ring and a dome on top of it.
	for k in 10:
		var a := TAU * k / 10.0 + dice.randf_range(-0.12, 0.12)
		puffs.append(Vector4(cos(a) * wide, high - 0.05 * grow + dice.randf_range(-0.03, 0.03), sin(a) * wide, (0.10 + 0.125 * grow) * dice.randf_range(0.88, 1.12)))
		heats.append(1.22 * exp(-2.6 * t) * dice.randf_range(0.85, 1.15))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		puffs.append(Vector4(cos(a) * wide * 0.48, high + 0.12 * grow, sin(a) * wide * 0.48, (0.11 + 0.15 * grow) * dice.randf_range(0.92, 1.1)))
		heats.append(1.2 * exp(-4.6 * t))
	puffs.append(Vector4(0, high + 0.04, 0, 0.12 + 0.20 * grow))
	heats.append(1.28 * exp(-2.4 * t))
	# The pillar stays hot the longest.
	for k in 7:
		var share := (k + 0.4) / 7.0
		var a := k * 2.4
		puffs.append(Vector4(cos(a) * 0.045, high * share * 0.92, sin(a) * 0.045, (0.090 + 0.070 * grow) * (1.0 + 0.9 * pow(absf(share - 0.5) * 1.6, 2.0))))
		heats.append(1.25 * exp(-1.55 * t) * (1.08 - 0.25 * share))
	# Smoke at its foot.
	for k in 5:
		var a := TAU * k / 5.0 + 0.7
		var out := (0.07 + 0.20 * grow + 0.08 * t) * dice.randf_range(0.85, 1.2)
		puffs.append(Vector4(cos(a) * out, 0.05, sin(a) * out, 0.09 + 0.11 * grow))
		heats.append(1.15 * exp(-3.4 * t))
	var count := heats.size()
	_fill(puffs, 28)
	heats.resize(28)
	var burst := maxf(0.0, 1.0 - t / 0.05)
	var look := {
		"puff_count": count, "tail_count": 0, "bolt_count": 0, "seat": 0.17, "pitch": 0.62, "ground": true,
		"ring": Vector4(0.10 + 0.74 * (1.0 - exp(-7.0 * t)), 0.05 + 0.06 * t, 0.45 * pow(1.0 - smoothstep(0.05, 0.7, t), 1.2), 0.5 * maxf(0.0, 1.0 - t * 3.0)),
		"shell": Vector3.ZERO, "flash": Vector4(0, 0.1, 0.5, burst * 3.0), "cold": false,
		"spread": 0.55 + 0.45 * grow, "churn": t * 1.6, "erode": 0.36 * smoothstep(0.55, 1.0, t), "rough": 0.12 + 0.075 * grow,
		"fine": 1.2, "crack": 0.45 + 0.75 * smoothstep(0.0, 0.2, t), "thick": 46.0 * (1.0 - smoothstep(0.6, 1.0, t)), "fire": 1.15,
		"soot": Vector3(0.062, 0.054, 0.050), "dust": Vector3(0.36, 0.29, 0.21),
		"puffs": puffs, "puff_heat": heats, "tail_a": tails, "tail_b": tails, "tail_heat": tail_heat,
	}
	for key: String in look:
		material.set_shader_parameter(key, look[key])


func _set_up_small(kind: String, page: int) -> void:
	var dice := RandomNumberGenerator.new()
	var puffs: Array[Vector4] = []
	var heats := PackedFloat32Array()
	var tails_a: Array[Vector4] = []
	var tails_b: Array[Vector4] = []
	var tail_heat: Array[Vector2] = []
	var flash := kind == "flash"
	var old := (page % 2 if page < 12 else 0) / 1.0 if flash else (page % 4) / 3.0
	dice.seed = 77 + (page / 2 if flash and page < 12 else page if flash else 40 + page / 4)
	if not flash:
		for k in 8:
			var way := Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), dice.randf_range(-1, 1)).normalized()
			var at := way * dice.randf_range(0.14, 0.44) * (1.0 + 0.2 * old)
			puffs.append(_v4(at, dice.randf_range(0.26, 0.40) * (1.0 + 0.1 * old)))
			heats.append(0.0 if kind == "puff" else dice.randf_range(0.86, 1.02) * (1.0 - 0.46 * old))
	elif page < 12:
		var root_ := Vector3(-0.60, 0, 0)
		puffs.append(_v4(root_ + Vector3(0.10, 0, 0), 0.105 * (1.0 - 0.35 * old)))
		heats.append(1.3 - 0.3 * old)
		var long := dice.randf_range(1.05, 1.42) * (1.0 - 0.10 * old)
		var bend := Vector3(0, dice.randf_range(-0.05, 0.05), dice.randf_range(-0.05, 0.05))
		var belly := dice.randf_range(0.14, 0.20) * (1.0 - 0.3 * old)
		var points := [root_ + Vector3(0.05 + 0.2 * old, 0, 0), root_ + Vector3(long * 0.38, 0, 0) + bend, root_ + Vector3(long * 0.7, 0, 0) - bend * 0.5, root_ + Vector3(long, 0, 0) + bend]
		var wide := [0.055, belly, belly * 0.62, 0.004]
		var warm := [1.18, 0.98, 0.78, 0.5]
		for i in 3:
			tails_a.append(_v4(points[i], wide[i]))
			tails_b.append(_v4(points[i + 1], wide[i + 1]))
			tail_heat.append(Vector2(warm[i], warm[i + 1]) * (1.0 - 0.22 * old))
		for k in dice.randi_range(3, 5):
			var a := dice.randf_range(0.45, 1.15) * (1.0 if k % 2 else -1.0)
			var tip := root_ + Vector3(cos(a), sin(a), dice.randf_range(-0.4, 0.4)) * dice.randf_range(0.36, 0.62) * (1.0 - 0.25 * old)
			tails_a.append(_v4(root_ + Vector3(0.06, 0, 0), 0.075))
			tails_b.append(_v4(tip, 0.003))
			tail_heat.append(Vector2(1.05, 0.55) * (1.0 - 0.3 * old))
	else:
		puffs.append(Vector4(0, 0, 0, 0.20))
		heats.append(1.3)
		var count := dice.randi_range(11, 15)
		for k in count:
			var a := TAU * (k + dice.randf_range(-0.35, 0.35)) / count
			var tip := Vector3(cos(a), sin(a), dice.randf_range(-0.7, 0.7)) * dice.randf_range(0.42, 0.92)
			tails_a.append(Vector4(0, 0, 0, 0.075))
			tails_b.append(_v4(tip, 0.002))
			tail_heat.append(Vector2(1.12, 0.6))
	var ends := tail_heat.size()
	_fill(puffs, 28)
	_fill(tails_a, 40)
	_fill(tails_b, 40)
	while tail_heat.size() < 40:
		tail_heat.append(Vector2.ZERO)
	var look := {
		"puff_count": heats.size(), "tail_count": ends, "bolt_count": 0, "ring": Vector4.ZERO, "seat": 0.5,
		"pitch": 0.0 if flash else 0.62, "ground": false, "shell": Vector3.ZERO, "flash": Vector4.ZERO if not flash else Vector4(-0.50, 0.0, 0.34, 0.8 - 0.5 * old) if page < 12 else Vector4(0, 0, 0.42, 1.1), "cold": false,
		"spread": 1.0 + 0.2 * old, "churn": old * 0.35 + dice.randf() * 20.0, "erode": 0.05 * old if flash else 0.40 * pow(old, 1.3),
		"rough": 0.15 if flash else 0.21, "fine": 1.35 if flash else 1.0, "crack": 0.35 if flash else 0.9,
		"thick": 11.0 if flash else 26.0 * (1.0 - 0.45 * old), "fire": 1.5 if flash else 1.0,
		"soot": Vector3.ONE * (0.03 if flash else 0.42 if kind == "puff" else 0.05),
	}
	heats.resize(28)
	look.merge({"puffs": puffs, "puff_heat": heats, "tail_a": tails_a, "tail_b": tails_b, "tail_heat": tail_heat})
	for key: String in look:
		material.set_shader_parameter(key, look[key])


static func _path(way: Vector3, t: float, free: bool) -> Vector3:
	var at := way * (1.0 - exp(-3.4 * t)) / 3.4
	return at if free else at + Vector3(0, 0.06 - GRAVITY * t * t, 0)


static func _v4(at: Vector3, w: float) -> Vector4:
	return Vector4(at.x, at.y, at.z, w)


static func _fill(list: Array[Vector4], size: int) -> void:
	while list.size() < size:
		list.append(Vector4.ZERO)
	list.resize(size)


## Jagged bolts with branches. They jump to a new shape every few pages.
func _lightning(set_: Dictionary, t: float, bolts: Array[Vector4], looks: Array[Vector2]) -> void:
	var beat := int(t * 9.0)
	var within := fmod(t * 9.0, 1.0)
	var steady := RandomNumberGenerator.new()
	steady.seed = int(set_.seed) * 7
	var jump := RandomNumberGenerator.new()
	jump.seed = int(set_.seed) * 131 + beat * 17
	var power := pow(1.0 - t, 1.1) * (1.0 - 0.45 * within) * smoothstep(0.0, 0.03, t + 0.01)
	var grown := 1.0 - exp(-11.0 * (t + 0.04))
	for k: int in int(set_.bolts):
		var a: float = TAU * (k + steady.randf_range(-0.3, 0.3)) / set_.bolts
		var long: float = steady.randf_range(0.62, 0.95) * grown
		if jump.randf() < 0.18 + t * 0.35:
			continue
		var at := Vector2.from_angle(a) * 0.05
		var way: float = a
		var parts := 10
		for i: int in parts:
			way = a + jump.randf_range(-0.95, 0.95)
			var to: Vector2 = at + Vector2.from_angle(way) * long / parts * jump.randf_range(0.8, 1.25)
			var slim: float = 1.0 - float(i) / parts
			bolts.append(Vector4(at.x, at.y, to.x, to.y))
			looks.append(Vector2(0.007 + 0.016 * slim * slim, power * (0.55 + 0.45 * slim)))
			if i in [2, 4, 6] and jump.randf() < 0.55:
				var side: Vector2 = to
				var off: float = way + (0.8 if jump.randf() < 0.5 else -0.8)
				for j in 2:
					var next: Vector2 = side + Vector2.from_angle(off + jump.randf_range(-0.6, 0.6)) * long * 0.11
					bolts.append(Vector4(side.x, side.y, next.x, next.y))
					looks.append(Vector2(0.006, power * 0.5))
					side = next
			at = to
