class_name PlayerEdge
extends RefCounted
## Keeps the player in sight in a crowd: a contour of light and a brighter ring, the stronger the more
## enemies stand close. In the open there is none of it.

const NEAR := 190.0
## With so many close by it is as bright as it gets.
const CROWD := 9.0
const FULL := 0.9
const RING := Vector2(0.32, 0.85)
## Weapons come and go on the mech, so the parts are looked through again now and then.
const LOOK_EVERY := 0.4
const PAINTED := ["sculpt_mech", "comic", "sculpt"]

## First the mark where the player is, then the contour around it.
var mask: ShaderMaterial
var look: ShaderMaterial
var shown := 0.0
var clock := 0.0


func _init() -> void:
	look = ShaderMaterial.new()
	look.shader = load("res://scripts/player_edge.gdshader")
	look.render_priority = -100
	mask = ShaderMaterial.new()
	mask.shader = load("res://scripts/player_mask.gdshader")
	mask.render_priority = -101
	mask.next_pass = look


func update(game, actor: Node3D, ring: MeshInstance3D, delta: float) -> void:
	var close := 0
	var at: Vector2 = game.player
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_squared_to(at) < NEAR * NEAR:
			close += 1
	var wanted := clampf(close / CROWD, 0.0, 1.0)
	shown = move_toward(shown, wanted, delta * 2.2)
	look.set_shader_parameter("strength", shown * FULL)
	var light := ring.material_override as StandardMaterial3D
	if light and not ComicLook.lite():
		light.albedo_color.a = lerpf(RING.x, RING.y, shown)
	clock -= delta
	if clock > 0.0 or actor == null or ComicLook.lite():
		return
	clock = LOOK_EVERY
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if part.material_overlay == null and _painted(part):
			part.material_overlay = mask


## Solid parts only: no shield, no flame, no glass.
static func _painted(part: MeshInstance3D) -> bool:
	if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	var mat := part.material_override as ShaderMaterial
	if mat == null and part.mesh and part.mesh.get_surface_count() > 0:
		mat = part.get_active_material(0) as ShaderMaterial
	return mat != null and mat.shader != null and mat.shader.resource_path.get_file().get_basename() in PAINTED
