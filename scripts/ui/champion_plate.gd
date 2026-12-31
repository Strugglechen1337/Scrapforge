class_name ChampionPlate
extends Control
## Name and hull of every leader, floating over its head.

const WIDE := 118.0

var game: Node
var drawn := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var wanted: bool = game != null and game.mode == "playing" and not game.champions.alive.is_empty()
	if wanted or drawn:
		drawn = wanted
		queue_redraw()


func _draw() -> void:
	if not drawn:
		return
	var camera: Camera3D = game.world_3d.camera
	var back := get_global_transform_with_canvas().affine_inverse()
	var face := ScrapUI.font(700, 1)
	for enemy: Dictionary in game.champions.alive:
		var world := Vector3(enemy.pos.x / 50.0, 3.3, enemy.pos.y / 50.0)
		if enemy.hp <= 0.0 or camera.is_position_behind(world):
			continue
		var at := (back * camera.unproject_position(world)).round()
		if not Rect2(Vector2.ZERO, size).grow(60.0).has_point(at):
			continue
		var title: String = tr(Champions.KINDS[enemy.champion].title)
		var wide := face.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(face, at + Vector2(-wide * 0.5, -8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0.02, 0.02, 0.03, 0.9))
		draw_string(face, at + Vector2(-wide * 0.5, -8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Champions.TINT.lightened(0.35))
		var share := clampf(enemy.hp / float(enemy.max_hp), 0.0, 1.0)
		draw_rect(Rect2(at + Vector2(-WIDE * 0.5 - 2, -2), Vector2(WIDE + 4, 11)), Color(0.02, 0.025, 0.03, 0.92))
		draw_rect(Rect2(at + Vector2(-WIDE * 0.5, 0), Vector2(WIDE, 7)), Color(0.20, 0.07, 0.05, 0.9))
		draw_rect(Rect2(at + Vector2(-WIDE * 0.5, 0), Vector2(WIDE * share, 7)), RunBanner.RED)
		draw_rect(Rect2(at + Vector2(-WIDE * 0.5, 0), Vector2(WIDE * share, 2.5)), RunBanner.RED.lightened(0.4))
