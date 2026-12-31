class_name MissionPanel
extends Control
## The goal of the mission, below hull and shield: what to do now, how far it is, and how the reactor
## or the truck is doing.

var game: Node
var shown := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(16, 200)
	size = Vector2(330, 92)


func _process(_delta: float) -> void:
	var mission: RunMode = game.mission
	visible = mission.active()
	if visible:
		queue_redraw()


func _draw() -> void:
	var mission: RunMode = game.mission
	var guarded := not mission.core.is_empty()
	var tall := 86.0 if guarded else 62.0
	var plate := PackedVector2Array([Vector2(8, 0), Vector2(320, 0), Vector2(328, 8), Vector2(328, tall - 12), Vector2(316, tall), Vector2(8, tall), Vector2(0, tall - 8), Vector2(0, 8)])
	draw_colored_polygon(plate, Color(0.025, 0.035, 0.055, 0.80))
	plate.append(plate[0])
	draw_polyline(plate, Color(mission.tint, 0.55), 2.0, true)
	draw_rect(Rect2(0, 10, 4, tall - 20), mission.tint)
	var bold := ScrapUI.font(700, 0)
	draw_string(bold, Vector2(14, 21), tr(RunMode.info(mission.id).title), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, mission.tint)
	draw_string(bold, Vector2(14, 41), tr(mission.line), HORIZONTAL_ALIGNMENT_LEFT, 306, 16 if mission.line.length() < 34 else 14, Color.WHITE)
	_bar(Vector2(14, 48), mission.share, mission.tint, "" if mission.id == "fortress" else "")
	if guarded:
		var left: float = mission.core.hp / mission.core.max_hp
		var tint := RunMode.REPAIR_GREEN if left > 0.6 else Color("f0b63a") if left > 0.35 else GameHUD.HULL_LOW
		if mission.id != "fortress":
			_bar(Vector2(14, 68), left, tint, "")
			draw_string(bold, Vector2(18, 80), English.say("TRANSPORTER  %d %%" % ceili(left * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		else:
			_bar(Vector2(14, 48), left, tint, "")
			draw_string(bold, Vector2(18, 60), English.say("REAKTOR  %d %%" % ceili(left * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
			# The four towers.
			var i := 0
			for tower in game.allies.towers:
				if not tower.has("hp"):
					continue
				var down: bool = tower.get("down", false)
				_bar(Vector2(14 + i * 77, 72), tower.fix if down else tower.hp / RunMode.TOWER_HP, GameHUD.HULL_LOW if down else ScrapUI.CYAN, "", 70.0, 8.0)
				i += 1


func _bar(at: Vector2, share: float, tint: Color, _word: String, wide := 302.0, high := 14.0) -> void:
	draw_rect(Rect2(at, Vector2(wide, high)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at + Vector2(2, 2), Vector2((wide - 4) * clampf(share, 0.0, 1.0), high - 4)), Color(tint, 0.85))
	draw_rect(Rect2(at, Vector2(wide, high)), Color(1, 1, 1, 0.16), false, 1.0)
