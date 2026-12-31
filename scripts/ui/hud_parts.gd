class_name HudParts
extends RefCounted
## Drawn pieces of the combat display: metal plates, the thruster gauge and the boss frame.

const BLUE := Color("3f9dff")


static func points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, list.size(), 2):
		out.append(Vector2(list[i], list[i + 1]))
	return out


## Any number of plates behind each other. Entries: outline, frame width, steel, line colour, fill top, fill low, glow.
class Plates extends Control:
	var plates: Array[Dictionary] = []
	var stripes: Array[Rect2] = []
	var rivets := PackedVector2Array()
	var tint := ScrapUI.ORANGE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func add(outline: PackedVector2Array, frame := 4.0, line := Color(0, 0, 0, 0), extra := {}) -> void:
		plates.append({"points": outline, "frame": frame, "line": line, "steel": extra.get("steel", ForgeDraw.STEEL), "top": extra.get("top", ForgeDraw.FILL_TOP), "low": extra.get("low", ForgeDraw.FILL_LOW), "glow": extra.get("glow", Color(0, 0, 0, 0.4))})

	func _draw() -> void:
		var ci := get_canvas_item()
		for plate in plates:
			ForgeDraw.halo(ci, plate.points, plate.glow, 9.0)
			ForgeDraw.plate(ci, plate.points, plate.frame, plate.steel, plate.top, plate.low, plate.line)
		for rect in stripes:
			var x := rect.position.x
			while x < rect.end.x - 4.0:
				draw_colored_polygon(PackedVector2Array([Vector2(x + rect.size.y * 0.7, rect.position.y), Vector2(x + rect.size.y * 0.7 + 5.0, rect.position.y), Vector2(x + 5.0, rect.end.y), Vector2(x, rect.end.y)]), Color(tint, 0.85))
				x += 10.0
		for at in rivets:
			ForgeDraw.rivet(ci, at, 1.9)


## Quarter circle of segments that fills while the thrusters recharge.
class DashGauge extends Range:
	const CENTER := Vector2(262, 150)
	const PARTS := 13
	var shown := -1
	var label: Label
	var state_label: Label

	func _init() -> void:
		max_value = 1.0
		step = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(284, 162)
		label = GameMenus.heading("100 %", 25, Color("ffc873"), HORIZONTAL_ALIGNMENT_CENTER)
		label.position = CENTER + Vector2(-86, -62)
		label.custom_minimum_size = Vector2(96, 0)
		add_child(label)
		state_label = GameMenus.heading("BEREIT", 14, Color("ffdca6"), HORIZONTAL_ALIGNMENT_CENTER)
		state_label.position = CENTER + Vector2(-86, -31)
		state_label.custom_minimum_size = Vector2(96, 0)
		add_child(state_label)

	func _process(_delta: float) -> void:
		var now := roundi(value * 100.0)
		if now == shown:
			return
		shown = now
		label.text = "%d %%" % now
		state_label.text = "BEREIT" if now >= 100 else "LÄDT"
		queue_redraw()

	func _draw() -> void:
		var ci := get_canvas_item()
		ForgeDraw.plate(ci, HudParts.points([44, 30, 178, 30, 178, 84, 26, 84, 26, 62]), 3.5)
		ForgeDraw.plate(ci, HudParts.points([14, 98, 178, 98, 178, 158, 6, 158, -6, 146, -6, 128]), 3.5)
		var rim := PackedVector2Array()
		for i in 13:
			rim.append(CENTER + Vector2.from_angle(PI + PI * 0.5 * i / 12.0) * 140.0)
		for p: Vector2 in [Vector2(9, -140), Vector2(18, -131), Vector2(18, 4), Vector2(10, 12), Vector2(-131, 12), Vector2(-140, 5)]:
			rim.append(CENTER + p)
		ForgeDraw.halo(ci, rim, Color(0, 0, 0, 0.45), 9.0)
		ForgeDraw.plate(ci, rim, 5.0)
		var lit := value * PARTS
		for i in PARTS:
			var a := PI + PI * 0.5 * (i + 0.10) / PARTS
			var b := PI + PI * 0.5 * (i + 0.90) / PARTS
			var bar := PackedVector2Array([CENTER + Vector2.from_angle(a) * 129.0, CENTER + Vector2.from_angle(b) * 129.0, CENTER + Vector2.from_angle(b) * 99.0, CENTER + Vector2.from_angle(a) * 99.0])
			var on := clampf(lit - i, 0.0, 1.0)
			var hot := Color("e8571c").lerp(Color("ffc24a"), float(i) / (PARTS - 1))
			ForgeDraw.fill(ci, bar, Color(0.10, 0.075, 0.06).lerp(hot.lightened(0.15), on), Color(0.07, 0.055, 0.05).lerp(hot.darkened(0.12), on))
			if on >= 1.0 and value >= 1.0:
				ForgeDraw.halo(ci, bar, Color(hot, 0.16), 5.0)
		for at: Vector2 in [Vector2(9, -130), Vector2(9, 1), Vector2(-131, 2)]:
			ForgeDraw.rivet(ci, CENTER + at, 2.0)


## Red frame round the life of the boss.
class BossFrame extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ci := get_canvas_item()
		var w := size.x
		var red := Color("e2402c")
		var box := HudParts.points([58, 26, 74, 8, 82, 0, w - 82, 0, w - 74, 8, w - 58, 26, w - 14, 26, w, 40, w, 66, w - 14, 80, w - 118, 80, w - 126, 74, 126, 74, 118, 80, 14, 80, 0, 66, 0, 40, 14, 26])
		ForgeDraw.halo(ci, box, Color(1.0, 0.16, 0.08, 0.34), 16.0)
		ForgeDraw.plate(ci, box, 4.5, red, Color(0.22, 0.045, 0.040, 0.97), Color(0.10, 0.018, 0.020, 0.97), Color(1.0, 0.45, 0.32, 0.55))
		for at: Vector2 in [Vector2(12, 40), Vector2(12, 66), Vector2(w - 12, 40), Vector2(w - 12, 66)]:
			ForgeDraw.rivet(ci, at, 1.8, red)


## Combo counter over a heat strip. Glows and drains while the weapons run hot.
class ComboGauge extends Control:
	const AREA := Vector2(176, 78)
	const PARTS := 14
	var combo: ComboMeter
	var clock := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = AREA
		visible = false

	func show_combo(value: ComboMeter) -> void:
		combo = value
		visible = combo.visible()
		queue_redraw()

	func _process(delta: float) -> void:
		clock += delta

	func _draw() -> void:
		if not combo:
			return
		var ci := get_canvas_item()
		var hot := combo.hot()
		var beat := 0.75 + 0.25 * sin(clock * 14.0) if hot else 1.0
		var frame := HudParts.points([14, 0, 162, 0, 174, 12, 174, 66, 162, 78, 14, 78, 2, 66, 2, 12])
		ForgeDraw.halo(ci, frame, Color(1.0, 0.35, 0.08, 0.5 * beat) if hot else Color(0, 0, 0, 0.4), 16.0 if hot else 9.0)
		ForgeDraw.plate(ci, frame, 4.0, Color("e8743a") if hot else ForgeDraw.STEEL, Color(0.24, 0.075, 0.03, 0.97) if hot else ForgeDraw.FILL_TOP, Color(0.12, 0.03, 0.015, 0.97) if hot else ForgeDraw.FILL_LOW)
		var face := ScrapUI.font(700, 0)
		var ink := Color(0.02, 0.025, 0.035, 0.9)
		var px := 30 + roundi(combo.pulse * 6.0)
		var number := "×%d" % combo.count
		draw_string_outline(face, Vector2(14, 37), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, ink)
		draw_string(face, Vector2(14, 37), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("ffd9a0"))
		var word := English.say("ÜBERHITZT!" if hot else "KOMBO")
		draw_string_outline(face, Vector2(84, 32), word, HORIZONTAL_ALIGNMENT_RIGHT, 80, 16, 4, ink)
		draw_string(face, Vector2(84, 32), word, HORIZONTAL_ALIGNMENT_RIGHT, 80, 16, Color("ffb45c") if hot else Color("f2c79a"))
		# How long the combo still holds.
		draw_rect(Rect2(14, 44, 148.0 * combo.time_left / combo.window(), 3), Color("f2c79a", 0.8))
		for i in PARTS:
			var x := 14.0 + i * 10.7
			var on := clampf(combo.heat * PARTS - i, 0.0, 1.0)
			var tint := Color("e8571c").lerp(Color("ffc24a"), float(i) / (PARTS - 1))
			draw_colored_polygon(HudParts.points([x + 3, 53, x + 10, 53, x + 7, 67, x, 67]), Color(0.10, 0.075, 0.06).lerp(tint, on))
