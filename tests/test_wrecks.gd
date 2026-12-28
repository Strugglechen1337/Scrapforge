extends SceneTree
# Sculpted swarm and how it falls apart.

var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FEHLER: " + what)

func run() -> void:
	for weapon: String in ["flamethrower", "rocket", "cryo", "tesla", "plasma", "saw", "stomp"]:
		check(Wrecks3D.style_of(weapon) != "shot" and Wrecks3D.style_of(weapon) in Wrecks3D.STYLES, weapon + " hat einen eigenen Zerfall")
	check(Wrecks3D.style_of("minigun") == "shot" and Wrecks3D.style_of("") == "shot", "sonst einfach zerschossen")

	for model: String in EnemySwarm3D.SCULPTED:
		var mesh := EnemySwarm3D.sculpted_mesh(model)
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		check(mesh.get_surface_count() == 1 and points.size() < 7000, model + " ist ein sparsames Teil")
		check(parts.size() == points.size(), model + " kennt seine Bruchstücke")
		var seen := {}
		var clean := true
		for uv: Vector2 in parts:
			var part := roundi(uv.x)
			var piece := roundi(uv.y)
			seen[piece] = true
			clean = clean and part >= 0 and part <= 8 and (piece == 5 + part if part > 0 else piece >= 0 and piece <= 5)
		check(clean and seen.size() >= 8, model + " zerfällt in passende Stücke")

	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.progress = ProgressState.new()
	game.start_game()
	var wrecks: Wrecks3D = game.world_3d.wrecks
	if ComicLook.lite():
		# Without the full renderer there are only the explosions.
		wrecks.fell(game.make_enemy(0, Vector2(100, 0)), Vector2.ZERO)
		check(wrecks.count == 0, "einfacher Modus ohne Wracks")
	# The counting works without a picture.
	var own := Wrecks3D.new()
	for model: String in EnemySwarm3D.SCULPTED:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.instance_count = own.most
		many.visible_instance_count = 0
		own.heaps[model] = {"many": many, "look": ShaderMaterial.new(), "since": PackedFloat32Array()}
	for i in own.most + 15:
		own.throw(EnemySwarm3D.SCULPTED.keys()[i % 8], game.make_enemy(i % 3, Vector2(i * 10, 0)), i % 8, 0.0)
		own.advance(0.01)
		check(own.count <= own.most, "nie mehr Wracks als erlaubt")
	var total := 0
	for model: String in own.heaps:
		total += own.heaps[model].since.size()
		check(own.heaps[model].many.visible_instance_count == own.heaps[model].since.size(), model + " zeigt so viele wie gezählt")
	check(total == own.count and own.count == own.most, "Zählung stimmt")
	own.advance(Wrecks3D.LIFE + 0.1)
	check(own.count == 0, "Wracks verschwinden")
	own.free()
	quit(1 if failed else 0)
