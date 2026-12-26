class_name Blaze3D
extends Node3D
## Everything that burns for longer: houses, cars, damaged machines, wrecks. Whoever is on fire says so
## in every frame; two draw calls show all of it.

const MOST := 64
## The pictures keep room around what they show.
const FIRE_WIDE := 1.45
const SMOKE_WIDE := 2.0

var flames: MultiMeshInstance3D
var smoke: MultiMeshInstance3D
var fires: Array[Array] = []
var fumes: Array[Array] = []


func _ready() -> void:
	smoke = _batch("smoke", {"seat": 0.10, "pace": 0.40, "pull": 0.75}, 4)
	flames = _batch("fire", {"seat": 0.20, "pace": 0.52, "pull": 1.0, "glow": 1.3, "halo": 0.30}, 5)


func _batch(book: String, params: Dictionary, order: int) -> MultiMeshInstance3D:
	var mat := ComicLook.shader_material("comic_blaze", params)
	mat.set_shader_parameter("book", load("res://assets/effects/%s.png" % book))
	mat.render_priority = order
	var quad := QuadMesh.new()
	quad.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = MOST
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60, -3, -60), Vector3(120, 20, 120))
	add_child(node)
	return node


## `size` is about the width of the flames in metres, `seed_` keeps two fires apart. `open` lets the player
## look through it.
func burn(at: Vector3, size: float, seed_: float, open := 1.0) -> void:
	if size > 0.06:
		fires.append([at, size * FIRE_WIDE, seed_, open, 1.0])


func fume(at: Vector3, size: float, seed_: float, open := 1.0, light := 1.0) -> void:
	if size > 0.10:
		fumes.append([at, size * SMOKE_WIDE, seed_, open, light])


## Called once everybody had their say. Far ones go first: transparent things cover each other in order.
func commit(eye: Vector3) -> void:
	_show(flames.multimesh, fires, eye)
	_show(smoke.multimesh, fumes, eye)


static func _show(multi: MultiMesh, list: Array[Array], eye: Vector3) -> void:
	if list.size() > 1:
		list.sort_custom(func(a: Array, b: Array) -> bool: return eye.distance_squared_to(a[0]) > eye.distance_squared_to(b[0]))
	var skip := maxi(list.size() - MOST, 0)
	for i in mini(list.size(), MOST):
		var entry: Array = list[i + skip]
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(entry[1])), entry[0]))
		multi.set_instance_custom_data(i, Color(fmod(float(entry[2]) * 0.618, 1.0), entry[3], -1.0 if int(entry[2] * 7.0) % 2 else 1.0, entry[4]))
	multi.visible_instance_count = mini(list.size(), MOST)
	list.clear()
