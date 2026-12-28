class_name Allies3D
extends Node3D
## Shows RunAllies: soldiers with their sandbags, gun towers, and the mast with the flag at a building.

## In pale winter gear, so nobody loses sight of them on the brown ground.
const LOOKS := [["m", "arctic", "carbine"], ["f", "arctic", "smg"], ["m", "arctic", "carbine"]]
const SOLDIER_SIZE := 0.84
const MAX_TOWERS := 7
const TOWER_SIZE := 1.12
const TURRET_AT := Vector3(0, 1.33, 0)
const GUN_AT := Vector3(0, 0.24, 0.30)
const MAST_SIZE := 1.45
## Path of the flag along the mast in metres.
const FLAG_LOW := 1.0
const FLAG_HIGH := 1.86
const FOE := Color(1.0, 0.13, 0.05, 1.0)

var men: Array[Pilot3D] = []
var bags: Array[MeshInstance3D] = []
var towers: Array[Dictionary] = []
var mast: MeshInstance3D
var flag: MeshInstance3D
var flags: Array[ShaderMaterial] = []
var bags_up := 0.0


func _ready() -> void:
	for look: Array in LOOKS:
		var man := Pilot3D.new()
		man.size = SOLDIER_SIZE
		add_child(man)
		man.dress(look[0], look[1])
		man.draw_gun(look[2])
		man.visible = false
		men.append(man)
	# In the colours of the swarm until somebody turns it over.
	var ours := ComicLook.sculpt("gun_tower", {"glow": 2.4})
	var theirs := ComicLook.sculpt("gun_tower", {"lights": FOE, "glow": 2.4})
	theirs.set_shader_parameter("colour", load(ComicLook.SCULPTS + "gun_tower_foe_a.webp"))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.575
	ring.outer_radius = 0.605
	ring.rings = 24
	ring.ring_segments = 6
	var rims: Array[StandardMaterial3D] = []
	for colour: Color in [Color(3.0, 0.30, 0.12), Color(0.35, 2.2, 2.6)]:
		var rim := StandardMaterial3D.new()
		rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rim.albedo_color = colour
		rims.append(rim)
	var parts := ComicLook.sculpt_scene("gun_tower")
	var meshes := {}
	for piece: String in ["base", "turret", "gun"]:
		meshes[piece] = (parts.find_child(piece, true, false) as MeshInstance3D).mesh
	parts.free()
	for i in MAX_TOWERS:
		var base := _part(meshes.base, theirs, self)
		base.scale = Vector3.ONE * TOWER_SIZE
		var turret := _part(meshes.turret, theirs, base)
		turret.position = TURRET_AT
		var gun := _part(meshes.gun, theirs, turret)
		gun.position = GUN_AT
		var rim := _part(ring, rims[0], base)
		rim.position.y = 1.262
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		base.visible = false
		towers.append({"rim": rim, "rims": rims, "base": base, "turret": turret, "gun": gun, "looks": [theirs, ours], "ours": false, "kick": 0.0, "side": 1.0})
	var post := ComicLook.sculpt("field_post")
	var kit := ComicLook.sculpt_scene("field_post")
	for i in 3:
		var bow := _part((kit.find_child("bags", true, false) as MeshInstance3D).mesh, post, self)
		bow.visible = false
		bags.append(bow)
	mast = _part((kit.find_child("mast", true, false) as MeshInstance3D).mesh, post, self)
	mast.scale = Vector3.ONE * MAST_SIZE
	mast.visible = false
	kit.free()
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(0.86, 0.56)
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.center_offset = Vector3(0.45, 0, 0)
	cloth.subdivide_width = 14
	cloth.subdivide_depth = 2
	flag = _part(cloth, null, mast)
	for colour: Color in [Color("8c1c12"), Color("1c7f8c")]:
		flags.append(ComicLook.shader_material("flag", {"field": colour}))
	flag.material_override = flags[0]


func _part(mesh: Mesh, mat: Material, to: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	to.add_child(node)
	return node


## Somebody shoots: flash and recoil. Returns where the round leaves the barrel.
func fire(what: String, index: int, aim: Vector2) -> Vector3:
	var effects: CombatEffects3D = get_parent().effects_3d
	if what == "soldier":
		var man := men[index % men.size()]
		var gun: String = LOOKS[index % LOOKS.size()][2]
		var tip := man.weapon_muzzle_world(gun, Vector2(man.position.x, man.position.z) * 50.0, aim)
		man.trigger_weapon_fire(gun, 0.8)
		effects.muzzle(Vector2(tip.x, tip.z) * 50.0, aim, "carbine", tip)
		return tip
	var tower := towers[index % towers.size()]
	tower.kick = 1.0
	tower.side = -tower.side
	(tower.turret as Node3D).rotation.y = atan2(aim.x, aim.y)
	var tip: Vector3 = (tower.gun as Node3D).global_transform * Vector3(0.082 * tower.side, 0, 0.80)
	effects.muzzle(Vector2(tip.x, tip.z) * 50.0, aim, "turret", tip)
	return tip


func update(game, delta: float) -> void:
	var allies: RunAllies = game.allies
	_show_men(game, allies, delta)
	for i in towers.size():
		_show_tower(towers[i], allies.towers[i] if i < allies.towers.size() else {}, delta)
	_show_post(game, allies)


func _show_men(game, allies: RunAllies, delta: float) -> void:
	for i in men.size():
		var man := men[i]
		var there := i < allies.soldiers.size()
		if not there:
			man.visible = false
			continue
		var one := allies.soldiers[i]
		var at := Vector3(one.pos.x / 50.0, 0.0, one.pos.y / 50.0)
		if not man.visible:
			man.position = at
			man.rest()
			man.rotation.y = atan2(one.aim.x, one.aim.y)
			man.visible = true
		man.position = at
		# The legs follow the way, the weapon follows the target.
		var walking: bool = one.vel.length() > 45.0 and one.state != "held"
		var aim := atan2(one.aim.x, one.aim.y)
		var body := atan2(one.vel.x, one.vel.y) if walking else aim
		if walking and absf(wrapf(aim - body, -PI, PI)) > PI * 0.62:
			body += PI
		man.rotation.y = lerp_angle(man.rotation.y, body, 1.0 - exp(-12.0 * delta))
		var twist := clampf(wrapf(aim - man.rotation.y, -PI, PI), -Pilot3D.MAX_TWIST, Pilot3D.MAX_TWIST)
		man.aim_yaw = lerpf(man.aim_yaw, twist, 1.0 - exp(-16.0 * delta))
	var up := allies.camp != Vector2.INF
	bags_up = move_toward(bags_up, 1.0 if up else 0.0, delta * 2.5)
	for i in bags.size():
		bags[i].visible = bags_up > 0.0
		if up:
			bags[i].position = Vector3(allies.camp.x / 50.0, 0.0, allies.camp.y / 50.0)
			bags[i].rotation.y = TAU * i / bags.size() + 0.4
			bags[i].scale = Vector3.ONE * 1.02
		bags[i].position.y = -0.7 * (1.0 - bags_up)


func _show_tower(shown: Dictionary, tower: Dictionary, delta: float) -> void:
	var base: MeshInstance3D = shown.base
	base.visible = not tower.is_empty()
	if tower.is_empty():
		return
	# It comes up out of the ground.
	var up := 1.0 - pow(1.0 - clampf(tower.age / 0.7, 0.0, 1.0), 3.0)
	base.position = Vector3(tower.pos.x / 50.0, -2.6 * (1.0 - up), tower.pos.y / 50.0)
	if shown.ours != tower.ours:
		shown.ours = tower.ours
		for piece: String in ["base", "turret", "gun"]:
			(shown[piece] as MeshInstance3D).material_override = shown.looks[int(tower.ours)]
		(shown.rim as MeshInstance3D).material_override = shown.rims[int(tower.ours)]
	var turret: Node3D = shown.turret
	turret.rotation.y = lerp_angle(turret.rotation.y, atan2(tower.aim.x, tower.aim.y), 1.0 - exp(-9.0 * delta))
	shown.kick = move_toward(shown.kick, 0.0, delta * 7.0)
	var gun: Node3D = shown.gun
	gun.position = GUN_AT - Vector3(0, 0, 0.09 * shown.kick)
	# A tower that is out of order hangs its head.
	var down: bool = tower.get("down", false)
	gun.rotation.x = move_toward(gun.rotation.x, 0.62 if down else 0.13, delta * 1.6)
	(shown.rim as MeshInstance3D).visible = not down or fmod(tower.age, 0.7) < 0.35


func _show_post(game, allies: RunAllies) -> void:
	mast.visible = not allies.post.is_empty()
	if allies.post.is_empty():
		return
	var house: Dictionary = game.city.houses[allies.post.id]
	# At the corner that faces the camera, so the walls never hide it.
	var corner: Vector2 = house.pos + house.half + Vector2(6.0, 14.0)
	mast.position = Vector3(corner.x / 50.0, 0.0, corner.y / 50.0)
	mast.rotation.y = 0.35
	# The old flag comes down, then ours goes up.
	var done: float = 1.0 if allies.post.ours else allies.post.hold
	var ours := done > 0.4
	flag.material_override = flags[int(ours)]
	flag.position = Vector3(0.02, lerpf(FLAG_LOW, FLAG_HIGH, (done - 0.4) / 0.6 if ours else 1.0 - done / 0.4), 0.0)
	flag.rotation.y = -0.35 - 0.5 + 0.12 * sin(game.elapsed * 0.7)
