class_name ComicBlast
extends MeshInstance3D
## One explosion on the field: plays one of the books of tools/effects/blast_render.gd once and disappears.

## Seat of the explosion within the picture, seconds, extra light, whether it may be turned.
const BOOKS := {
	"blast": {"books": ["blast", "blast_b"], "seat": 0.24, "time": 0.95, "glow": 0.12},
	"shrapnel": {"seat": 0.5, "time": 0.55, "glow": 0.12, "round": true},
	"plasma": {"seat": 0.5, "time": 0.70, "glow": 0.2},
	"inferno": {"seat": 0.25, "time": 1.30, "glow": 0.15},
	"shock": {"seat": 0.5, "time": 0.55, "glow": 0.5, "round": true},
	"ground": {"seat": 0.20, "time": 0.95, "glow": 0.1},
}
## The last of the 6 x 6 pages is empty.
const PAGES := 35.0

static var _looks := {}
static var _quad: QuadMesh

var life := 0.0
var whole := 1.0
var kind := ""


## Picture number `which` of an explosion; the most frequent one has two.
static func look(name_: String, which := 0) -> ShaderMaterial:
	var files: Array = BOOKS[name_].get("books", [name_])
	var file: String = files[which % files.size()]
	if not _looks.has(file):
		var mat := ComicLook.shader_material("comic_book", {"book": load("res://assets/effects/%s.png" % file), "seat": BOOKS[name_].seat, "glow": BOOKS[name_].glow})
		mat.render_priority = 6
		_looks[file] = mat
	return _looks[file]


func _init() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
	mesh = _quad
	# The shader moves the corners towards the camera.
	custom_aabb = AABB(Vector3(-0.8, -0.8, -0.8), Vector3(1.6, 1.8, 1.6))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## `reach` is half the width of the picture in metres.
func play(what: String, at: Vector3, reach: float) -> void:
	kind = what
	whole = BOOKS[what].time
	life = whole
	material_override = look(what, randi())
	position = at
	scale = Vector3.ONE * reach * 2.0
	set_instance_shader_parameter("flip", -1.0 if randf() < 0.5 else 1.0)
	set_instance_shader_parameter("turn", randf() * TAU if BOOKS[what].get("round", false) else randf_range(-0.12, 0.12))
	set_instance_shader_parameter("page", 0.0)
	visible = true


func advance(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		life = 0.0
		visible = false
		return
	# Fast at first, then the smoke takes its time.
	var t := 1.0 - life / whole
	set_instance_shader_parameter("page", PAGES * (1.0 - pow(1.0 - t, 1.35)))
