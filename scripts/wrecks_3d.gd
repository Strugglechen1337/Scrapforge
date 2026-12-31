class_name Wrecks3D
extends Node3D
## Beaten enemies fall apart, and how depends on the weapon: burnt out, shattered, thrown away, cut in two.
## A wreck costs the processor one write when it starts; swarm_wreck.gdshader works out the rest.

const STYLES := ["shot", "blast", "burn", "ice", "shock", "plasma", "cut", "crush"]
const OF := {
	"flamethrower": "burn", "napalm": "burn", "metal": "burn", "overheat": "burn",
	"rocket": "blast", "swarm": "blast", "mortar": "blast", "autocannon": "blast", "mines": "blast", "nuke": "blast", "bomb": "blast", "wreck": "blast", "eject": "blast", "charge": "blast", "artillery": "blast", "blast": "blast", "shrapnel": "blast",
	"ice": "ice", "cryo": "ice", "tesla": "shock", "plasma": "plasma",
	"saw": "cut", "disc": "cut",
	"stomp": "crush", "city": "crush", "crush": "crush", "train": "crush", "spikes": "crush",
}
const LIFE := 3.4
const WRAP := 64.0
const MOST := 44
const PHONE_MOST := 24

var effects: CombatEffects3D
var clock := 0.0
var most := PHONE_MOST if OS.has_feature("mobile") else MOST
## model -> {"many": MultiMesh, "look": ShaderMaterial, "since": when each one started}
var heaps := {}
var count := 0
## Own dice, so that what is drawn never changes what happens in the game.
var dice := RandomNumberGenerator.new()


static func style_of(source: String) -> String:
	return OF.get(source, "shot")


func _ready() -> void:
	if ComicLook.lite():
		return
	for model: String in EnemySwarm3D.SCULPTED:
		var mesh := EnemySwarm3D.sculpted_mesh(model)
		var look := EnemySwarm3D.sculpted_look(model, "swarm_wreck", {"centres": centres(mesh), "life": LIFE, "wrap": WRAP})
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = mesh
		many.instance_count = most
		many.visible_instance_count = 0
		many.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 50, 240))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		heaps[model] = {"many": many, "look": look, "since": PackedFloat32Array()}


## Middle of every piece of a model, which the pieces turn around.
static func centres(mesh: Mesh) -> PackedVector3Array:
	var sums := PackedVector3Array()
	var counts := PackedInt32Array()
	sums.resize(14)
	counts.resize(14)
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for i in points.size():
		var piece := clampi(roundi(parts[i].y), 0, 13)
		sums[piece] += points[i]
		counts[piece] += 1
	for i in 14:
		sums[i] /= maxf(counts[i], 1.0)
	return sums


## An enemy died. Explosion and wreck follow from what killed it.
func fell(enemy: Dictionary, player: Vector2) -> void:
	var style: String = enemy.get("died_of", "shot")
	if style not in STYLES:
		style = style_of(style)
	var kind: int = enemy.kind
	if style != "burn" and style != "blast" and enemy.get("chill", 0.0) > 0.0:
		style = "ice"
	var calm: bool = style in ["ice", "cut", "shock"] and kind not in CameraFeedback.BOSS_KINDS and kind != EnemyTraits.BOMBER
	if calm and not ComicLook.lite():
		# These need no fire ball: splinters, sparks and the pieces tell it better.
		if style == "ice":
			effects.ice(enemy.pos, 0.9 if kind == 0 else 1.5)
		else:
			effects.flying.burst(effects.point(enemy.pos, 0.6), "shrapnel" if style == "cut" else "shock", 0.8 if kind == 0 else 1.3)
	else:
		effects.enemy_death(enemy.pos, kind)
	if ComicLook.lite() or kind in CameraFeedback.BOSS_KINDS:
		return
	var model := EnemySwarm3D.model_of(kind, enemy.get("gait", 0.5))
	if not heaps.has(model):
		return
	var way: Vector2 = enemy.get("knock", Vector2.ZERO)
	if way.length() < 40.0:
		way = enemy.pos - player
	throw(model, enemy, STYLES.find(style), way.angle())


func throw(model: String, enemy: Dictionary, style: int, direction: float) -> void:
	if count >= most:
		_drop_oldest()
	var heap: Dictionary = heaps[model]
	var many: MultiMesh = heap.many
	var slot: int = heap.since.size()
	var elite: bool = enemy.get("elite", false)
	var gait: float = enemy.get("gait", dice.randf())
	var size := (EnemySwarm3D.HOPPER_SIZE if model == "hopper" else EnemySwarm3D.enemy_scale(enemy.kind)) * (1.0 if not elite else Champions.SIZE if enemy.has("champion") else EnemySwarm3D.ELITE_SIZE)
	var at: Vector3 = enemy.get("seen", Vector3(enemy.pos.x / 50.0, 0.0, enemy.pos.y / 50.0))
	if enemy.kind == 4:
		at.y = 0.75
	many.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, enemy.get("seen_yaw", 0.0)).scaled(Vector3.ONE * size), at))
	many.set_instance_custom_data(slot, Color(fmod(clock, WRAP), style, direction, fmod(gait * 3.71, 1.0) * 0.99 + (0.0 if not elite else 4.0 if enemy.has("champion") else 2.0)))
	heap.since.append(clock)
	many.visible_instance_count = slot + 1
	count += 1


func advance(delta: float) -> void:
	if count == 0:
		return
	clock += delta
	for model: String in heaps:
		var heap: Dictionary = heaps[model]
		if heap.since.is_empty():
			continue
		heap.look.set_shader_parameter("now", fmod(clock, WRAP))
		for i in range(heap.since.size() - 1, -1, -1):
			if clock - heap.since[i] >= LIFE:
				_remove(heap, i)


func clear() -> void:
	for model: String in heaps:
		heaps[model].since.clear()
		heaps[model].many.visible_instance_count = 0
	count = 0


## The last one takes the free place.
func _remove(heap: Dictionary, slot: int) -> void:
	var last: int = heap.since.size() - 1
	if slot != last:
		heap.many.set_instance_transform(slot, heap.many.get_instance_transform(last))
		heap.many.set_instance_custom_data(slot, heap.many.get_instance_custom_data(last))
		heap.since[slot] = heap.since[last]
	heap.since.resize(last)
	heap.many.visible_instance_count = last
	count -= 1


func _drop_oldest() -> void:
	var from := {}
	var at := 0
	var oldest := INF
	for model: String in heaps:
		var since: PackedFloat32Array = heaps[model].since
		for i in since.size():
			if since[i] < oldest:
				oldest = since[i]
				from = heaps[model]
				at = i
	_remove(from, at)
