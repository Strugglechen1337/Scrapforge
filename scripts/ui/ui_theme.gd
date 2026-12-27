extends RefCounted
class_name ScrapUI

const ORANGE := Color("ff7a1a")
const CYAN := Color("33f5ff")
const VIOLET := Color("c65cff")
const DANGER := Color("ff2a2a")
const PANEL_BG := Color(0.06, 0.072, 0.092, 0.94)
const PANEL_DARK := Color(0.035, 0.052, 0.082, 0.94)
const BORDER_STEEL := Color("4f647d")
const TEXT_LIGHT := Color("edf4fa")
const TEXT_MUTED := Color("9bb0c4")
const DESIGN_SIZE := Vector2(1280, 800)

static var _cached_theme: Theme
static var _fonts := {}

# With expand the entire physical window maps to the extended canvas.
static func safe_layout(window_size: Vector2, safe_rect: Rect2) -> Rect2:
	if window_size.x <= 0 or window_size.y <= 0:
		return Rect2(Vector2.ZERO, DESIGN_SIZE)
	var pixels_per_unit := minf(window_size.x / DESIGN_SIZE.x, window_size.y / DESIGN_SIZE.y)
	var safe := Rect2(Vector2.ZERO, window_size).intersection(safe_rect)
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2(Vector2.ZERO, DESIGN_SIZE)
	var available := safe.size / pixels_per_unit
	return Rect2(safe.position / pixels_per_unit, available)

static func apply_safe_layout(control: Control) -> void:
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(Vector2.ZERO, window_size)
	if OS.has_feature("mobile"):
		var display_safe := DisplayServer.get_display_safe_area()
		if display_safe.size.x > 0 and display_safe.size.y > 0:
			safe = Rect2(Vector2(display_safe.position - DisplayServer.window_get_position()), Vector2(display_safe.size))
	var layout := safe_layout(window_size, safe)
	var factor := minf(1.0, minf(layout.size.x / DESIGN_SIZE.x, layout.size.y / DESIGN_SIZE.y))
	control.position = layout.position
	control.size = layout.size / factor
	control.scale = Vector2.ONE * factor

## The whole window in the units of `inside`. The panel of a screen stays clear of notches and system
## bars; shades and backgrounds must reach the edges of the glass all the same.
static func window_in(inside: Control) -> Rect2:
	if not inside.is_inside_tree():
		return Rect2(Vector2.ZERO, inside.size)
	var back := inside.get_global_transform().affine_inverse()
	return Rect2(back * Vector2.ZERO, back.get_scale() * inside.get_viewport_rect().size)

## Lets a control fill the window, even where its parent does not.
static func cover(control: Control) -> void:
	var parent := control.get_parent_control()
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var window := window_in(parent)
	control.offset_left = minf(0.0, window.position.x)
	control.offset_top = minf(0.0, window.position.y)
	control.offset_right = maxf(0.0, window.end.x - parent.size.x)
	control.offset_bottom = maxf(0.0, window.end.y - parent.size.y)

static func anchor_horizontal(control: Control, fraction: float) -> void:
	var original := control.position
	var parent := control.get_parent_control()
	control.set_anchor(SIDE_LEFT, fraction, true)
	control.set_anchor(SIDE_RIGHT, fraction, true)
	control.position = original + Vector2((parent.size.x - DESIGN_SIZE.x) * fraction, 0)

static func get_theme() -> Theme:
	if not _cached_theme:
		_cached_theme = load("res://ui/theme.tres") as Theme
		_forge_theme(_cached_theme)
	return _cached_theme

# Condensed industrial face from the system (nothing is shipped): Bahnschrift on Windows,
# Roboto Condensed on Android. Most Linux systems have none of them, see _shipped().
const FACES: PackedStringArray = ["Bahnschrift", "Roboto Condensed", "sans-serif-condensed", "DIN Condensed", "Arial Narrow", "Liberation Sans Narrow"]
# Shipped for them: Noto Sans, set as narrow as Bahnschrift, the layout has no room for more.
const SHIPPED := "res://ui/fonts/noto_sans_variable.woff2"
const SHIPPED_WIDTH := 66

static func font(weight := 600, spacing := 0) -> Font:
	var key := weight * 100 + spacing
	if not _fonts.has(key):
		if OS.get_name() == "Linux" and not has_face(OS.get_system_fonts()):
			_fonts[key] = _shipped(weight, spacing)
			return _fonts[key]
		var face := SystemFont.new()
		face.font_names = FACES
		face.font_weight = weight
		face.font_stretch = 87
		face.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		var spaced := FontVariation.new()
		spaced.base_font = face
		spaced.spacing_glyph = spacing
		_fonts[key] = spaced
	return _fonts[key]

static func has_face(installed: PackedStringArray) -> bool:
	for face in installed:
		for wanted in FACES:
			if face.nocasecmp_to(wanted) == 0:
				return true
	return false

static func _shipped(weight: int, spacing: int) -> Font:
	var tags := TextServerManager.get_primary_interface()
	var narrow := FontVariation.new()
	narrow.base_font = load(SHIPPED)
	narrow.variation_opentype = {tags.name_to_tag("wdth"): SHIPPED_WIDTH, tags.name_to_tag("wght"): weight}
	narrow.spacing_glyph = spacing
	return narrow

static func get_heavy_font() -> Font:
	return font(700, 1)

static func _forge_theme(theme: Theme) -> void:
	theme.default_font = font(600, 1)
	theme.set_stylebox("panel", "PanelContainer", make_chamfer_style(PANEL_BG, BORDER_STEEL))
	for kind in ["Button", "OptionButton", "CheckButton"]:
		theme.set_stylebox("normal", kind, button_style(ORANGE, 0))
		theme.set_stylebox("hover", kind, button_style(ORANGE, 1))
		theme.set_stylebox("focus", kind, button_style(ORANGE, 2))
		theme.set_stylebox("pressed", kind, button_style(ORANGE, 0 if kind == "CheckButton" else 3))
		theme.set_stylebox("hover_pressed", kind, button_style(ORANGE, 1))
		theme.set_stylebox("disabled", kind, button_style(ORANGE, 4))
		theme.set_color("font_color", kind, TEXT_LIGHT)
		theme.set_color("font_hover_color", kind, Color.WHITE)
		theme.set_color("font_focus_color", kind, Color.WHITE)
		theme.set_color("font_pressed_color", kind, Color.WHITE)
	for state: Array in [["checked", true, 1.0], ["unchecked", false, 1.0], ["checked_disabled", true, 0.4], ["unchecked_disabled", false, 0.4]]:
		theme.set_icon(state[0], "CheckButton", _switch(state[1], state[2]))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.02, 0.026, 0.036, 0.95)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	theme.set_stylebox("slider", "HSlider", track)
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = ORANGE
	theme.set_stylebox("grabber_area", "HSlider", filled)
	var lit := filled.duplicate() as StyleBoxFlat
	lit.bg_color = CYAN
	theme.set_stylebox("grabber_area_highlight", "HSlider", lit)

## A switch that can be read from an arm's length.
static func _switch(on: bool, alpha: float) -> Texture2D:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='76' height='36' opacity='%s'><rect x='2' y='2' width='72' height='32' rx='16' fill='%s' stroke='%s' stroke-width='3'/><circle cx='%d' cy='18' r='11' fill='%s'/></svg>" % [alpha, "#0f7f92" if on else "#11161d", "#5fe9ff" if on else "#76828d", 58 if on else 18, "#ffffff" if on else "#8f9aa5"]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)

## The one panel look of the game: a riveted steel frame. The accent lights the inner edge.
static func make_chamfer_style(bg: Color, border: Color, border_w := 2, corner := 10, _accent_left := 0, glow_color := Color(0, 0, 0, 0), glow_size := 0) -> ForgeStyle:
	var s := ForgeStyle.new()
	s.start_color = Color(bg.r * 0.8 + 0.045, bg.g * 0.8 + 0.050, bg.b * 0.8 + 0.055, bg.a)
	s.end_color = Color(bg.r * 0.6 + 0.01, bg.g * 0.6 + 0.012, bg.b * 0.6 + 0.015, bg.a)
	s.cut = corner
	var large := corner >= 10
	s.frame = 6.0 if large else 2.5
	s.bracket = 34.0 if large else 0.0
	if not large:
		s.steel = ForgeDraw.STEEL.darkened(0.25)
	if border != BORDER_STEEL and border.s > 0.35 and border_w > 0:
		s.line_color = Color(border, 0.55 if large else 0.8)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	s.glow = Color(0, 0, 0, 0.45) if glow_size <= 0 else Color(glow_color, glow_color.a * 0.8)
	s.glow_size = (18.0 if large else 5.0) if glow_size <= 0 else float(glow_size) * 1.6
	return s

## state: 0 normal, 1 hover, 2 focus, 3 pressed, 4 disabled.
static func button_style(accent: Color, state: int) -> ForgeStyle:
	var s := ForgeStyle.new()
	s.cut = 9.0
	s.frame = 4.0
	s.bracket = 26.0
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.glow = Color(0, 0, 0, 0.4)
	s.glow_size = 6.0
	match state:
		0:
			s.steel = Color("5f6a74")
			s.start_color = Color(0.150, 0.176, 0.208, 0.98)
			s.end_color = Color(0.088, 0.104, 0.128, 0.98)
		1:
			s.steel = Color("76828d").lerp(accent, 0.35)
			s.start_color = Color(0.17, 0.195, 0.225, 0.98).lerp(accent, 0.12)
			s.end_color = Color(0.10, 0.115, 0.14, 0.98).lerp(accent, 0.08)
			s.line_color = Color(accent, 0.6)
		2, 3:
			var bright := 0.12 if state == 3 else 0.0
			s.steel = accent.lightened(bright).lerp(Color("c98a50"), 0.18 if accent == ORANGE else 0.0)
			s.start_color = Color(accent.darkened(0.62 - bright), 0.98)
			s.end_color = Color(accent.darkened(0.42 - bright), 0.98)
			s.line_color = Color(accent.lightened(0.5), 0.75)
			s.glow = Color(accent, 0.42)
			s.glow_size = 17.0
		4:
			s.steel = Color("363d45")
			s.start_color = Color(0.075, 0.085, 0.10, 0.85)
			s.end_color = Color(0.055, 0.062, 0.075, 0.85)
	return s

static func style_button(b: Button, accent: Color = ORANGE, min_size := Vector2(360, 54)) -> void:
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", button_style(accent, 0))
	b.add_theme_stylebox_override("hover", button_style(accent, 1))
	b.add_theme_stylebox_override("focus", button_style(accent, 2))
	b.add_theme_stylebox_override("pressed", button_style(accent, 3))
	b.add_theme_stylebox_override("disabled", button_style(accent, 4))
	b.add_theme_color_override("font_color", TEXT_LIGHT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.focus_entered.connect(func(): glide(b, 1.02))
	b.focus_exited.connect(func(): glide(b, 1.0))
	b.mouse_entered.connect(func(): if not b.disabled: glide(b, 1.02))
	b.mouse_exited.connect(func(): if not b.has_focus(): glide(b, 1.0))

## Short eased scale change around the centre.
static func glide(control: Control, target: float, time := 0.12) -> void:
	if not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	var tween := control.create_tween().set_ignore_time_scale(true)
	tween.tween_property(control, "scale", Vector2.ONE * target, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## Dark falloff from one screen edge, so text sits on the scene without a box.
static func edge_shade(parent: Control, side: Side, extent: float, strength := 0.8) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0.012, 0.016, 0.024, strength), Color(0.012, 0.016, 0.024, strength * 0.55), Color(0.012, 0.016, 0.024, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill_from = {SIDE_LEFT: Vector2(0, 0), SIDE_RIGHT: Vector2(1, 0), SIDE_TOP: Vector2(0, 0), SIDE_BOTTOM: Vector2(0, 1)}[side]
	texture.fill_to = {SIDE_LEFT: Vector2(1, 0), SIDE_RIGHT: Vector2(0, 0), SIDE_TOP: Vector2(0, 1), SIDE_BOTTOM: Vector2(0, 0)}[side]
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	var preset: int = {SIDE_LEFT: Control.PRESET_LEFT_WIDE, SIDE_RIGHT: Control.PRESET_RIGHT_WIDE, SIDE_TOP: Control.PRESET_TOP_WIDE, SIDE_BOTTOM: Control.PRESET_BOTTOM_WIDE}[side]
	rect.set_anchors_and_offsets_preset(preset)
	match side:
		SIDE_LEFT: rect.offset_right = extent
		SIDE_RIGHT: rect.offset_left = -extent
		SIDE_TOP: rect.offset_bottom = extent
		SIDE_BOTTOM: rect.offset_top = -extent
	var window := window_in(parent)
	if side != SIDE_RIGHT:
		rect.offset_left = minf(0.0, window.position.x)
	if side != SIDE_BOTTOM:
		rect.offset_top = minf(0.0, window.position.y)
	if side != SIDE_LEFT:
		rect.offset_right = maxf(0.0, window.end.x - parent.size.x)
	if side != SIDE_TOP:
		rect.offset_bottom = maxf(0.0, window.end.y - parent.size.y)

static func socket_label(id: String, socket: String) -> String:
	if id == "swarm":
		return "EVOLUTION"
	if UpgradeState.EVOLUTIONS.has(id):
		return "EVOLUTION"
	match socket:
		"right_arm", "left_arm":
			return "WAFFENARM"
		"left_shoulder":
			return "SCHULTER LINKS"
		"right_shoulder":
			return "SCHULTER RECHTS"
		"back":
			return "RÜCKENMODUL"
		"head":
			return "KOPFSENSOR"
		"core":
			return "CHASSIS-KERN"
		"legs":
			return "BEINPANZERUNG"
		_:
			if id in PilotCatalog.GUNS:
				return "PILOTENWAFFE"
			return "AUSRÜSTUNG" if id in PilotCatalog.GEAR else "SYSTEMMODUL"

static func module_accent(id: String) -> Color:
	if UpgradeState.EVOLUTIONS.has(id) or id == "laser":
		return Color("c65cff")
	match id:
		"plasma", "shield", "thruster", "radar", "drone", "magnet", "cooldown", "railgun", "tesla", "cryo", "battery", "repair":
			return CYAN
		_:
			return ORANGE


## Small single-colour pictograms for counters and states.
class Glyph extends Control:
	var kind := "scrap"
	var tint := Color.WHITE

	func _init(what := "scrap", color := Color.WHITE, px := 22.0) -> void:
		kind = what
		tint = color
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := custom_minimum_size.x * 0.5
		match kind:
			"scrap":
				var hex := PackedVector2Array()
				for i in range(7):
					hex.append(c + Vector2.from_angle(TAU * i / 6.0) * r * 0.86)
				draw_polyline(hex, tint, r * 0.24, true)
				draw_circle(c, r * 0.3, tint, true, -1.0, true)
			"kills":
				draw_arc(c, r * 0.62, 0, TAU, 32, tint, r * 0.18, true)
				for i in range(4):
					var d := Vector2.from_angle(TAU * i / 4.0)
					draw_line(c + d * r * 0.4, c + d * r, tint, r * 0.18, true)
				draw_circle(c, r * 0.13, tint, true, -1.0, true)
			"skull":
				draw_circle(c + Vector2(0, -r * 0.18), r * 0.72, tint, true, -1.0, true)
				draw_rect(Rect2(c + Vector2(-r * 0.42, r * 0.2), Vector2(r * 0.84, r * 0.62)), tint)
				for x: float in [-0.3, 0.3]:
					draw_circle(c + Vector2(x * r, -r * 0.1), r * 0.2, ForgeDraw.INK, true, -1.0, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.08), c + Vector2(r * 0.11, r * 0.32), c + Vector2(-r * 0.11, r * 0.32)]), ForgeDraw.INK)
				for x: float in [-0.21, 0.0, 0.21]:
					draw_line(c + Vector2(x * r, r * 0.5), c + Vector2(x * r, r * 0.82), ForgeDraw.INK, r * 0.08)
			"crystal":
				for shard: Array in [[Vector2(-0.12, 0.0), 0.95, -0.12], [Vector2(-0.52, 0.32), 0.52, -0.5], [Vector2(0.42, 0.22), 0.62, 0.45]]:
					var up := Vector2.UP.rotated(shard[2])
					var side := up.orthogonal()
					var mid: Vector2 = c + shard[0] * r
					var tall: float = shard[1] * r
					var wide := tall * 0.34
					draw_colored_polygon(PackedVector2Array([mid + up * tall, mid + up * tall * 0.4 + side * wide, mid - up * tall * 0.6 + side * wide * 0.7, mid - up * tall * 0.85, mid - up * tall * 0.6 - side * wide * 0.7, mid + up * tall * 0.4 - side * wide]), tint)
					draw_colored_polygon(PackedVector2Array([mid + up * tall, mid + up * tall * 0.4 + side * wide, mid - up * tall * 0.6 + side * wide * 0.7, mid - up * tall * 0.85, mid + up * tall * 0.25]), tint.darkened(0.35))
			"run":
				var pen := r * 0.24
				draw_circle(c + Vector2(r * 0.42, -r * 0.72), r * 0.2, tint, true, -1.0, true)
				draw_polyline(PackedVector2Array([c + Vector2(r * 0.26, -r * 0.42), c + Vector2(-r * 0.02, r * 0.12)]), tint, pen * 1.4, true)
				draw_polyline(PackedVector2Array([c + Vector2(r * 0.78, -r * 0.02), c + Vector2(r * 0.46, -r * 0.06), c + Vector2(r * 0.22, -r * 0.4), c + Vector2(-r * 0.2, -r * 0.36), c + Vector2(-r * 0.36, -r * 0.04)]), tint, pen * 0.8, true)
				draw_polyline(PackedVector2Array([c + Vector2(0, r * 0.1), c + Vector2(r * 0.36, r * 0.36), c + Vector2(r * 0.2, r * 0.86)]), tint, pen, true)
				draw_polyline(PackedVector2Array([c + Vector2(-r * 0.04, r * 0.1), c + Vector2(-r * 0.3, r * 0.52), c + Vector2(-r * 0.78, r * 0.5)]), tint, pen, true)
				for i in 3:
					draw_line(c + Vector2(-r * (1.25 - i * 0.12), r * (-0.4 + i * 0.32)), c + Vector2(-r * (0.62 - i * 0.02), r * (-0.4 + i * 0.32)), Color(tint, 0.75), pen * 0.5)
			"dice":
				var top := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.88, -r * 0.5), c, c + Vector2(-r * 0.88, -r * 0.5)])
				draw_colored_polygon(top, tint)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.88, -r * 0.42), c + Vector2(-r * 0.05, r * 0.08), c + Vector2(-r * 0.05, r), c + Vector2(-r * 0.88, r * 0.5)]), tint.darkened(0.12))
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.88, -r * 0.42), c + Vector2(r * 0.05, r * 0.08), c + Vector2(r * 0.05, r), c + Vector2(r * 0.88, r * 0.5)]), tint.darkened(0.3))
				for dot: Vector2 in [Vector2(0, -0.5), Vector2(-0.66, 0.0), Vector2(-0.46, 0.33), Vector2(-0.26, 0.66), Vector2(0.62, 0.02), Vector2(0.3, 0.6)]:
					draw_circle(c + dot * r, r * 0.11, ForgeDraw.INK, true, -1.0, true)
			"lock":
				draw_arc(c + Vector2(0, -r * 0.1), r * 0.42, PI, TAU, 16, tint, r * 0.18, true)
				draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.1), Vector2(r * 1.24, r * 0.9)), tint)
			"check":
				draw_polyline(PackedVector2Array([c + Vector2(-r * 0.65, 0), c + Vector2(-r * 0.15, r * 0.5), c + Vector2(r * 0.7, -r * 0.5)]), tint, r * 0.26, true)
			"swarm":
				for spot: Vector2 in [Vector2(0, -0.55), Vector2(-0.6, 0.05), Vector2(0.6, 0.05), Vector2(-0.3, 0.7), Vector2(0.3, 0.7)]:
					draw_circle(c + spot * r, r * 0.25, tint, true, -1.0, true)
					for x: float in [-1.0, 1.0]:
						draw_line(c + (spot + Vector2(x * 0.18, 0.1)) * r, c + (spot + Vector2(x * 0.36, 0.3)) * r, tint, r * 0.08, true)
			"burst":
				var star := PackedVector2Array()
				for i in 16:
					star.append(c + Vector2.from_angle(TAU * i / 16.0 - PI * 0.5) * r * (0.98 if i % 2 == 0 else 0.46))
				draw_colored_polygon(star, tint)
				draw_circle(c, r * 0.2, ForgeDraw.INK, true, -1.0, true)
			"bomb":
				draw_circle(c + Vector2(-r * 0.12, r * 0.22), r * 0.66, tint, true, -1.0, true)
				draw_line(c + Vector2(r * 0.28, -r * 0.22), c + Vector2(r * 0.5, -r * 0.46), tint, r * 0.3, true)
				draw_arc(c + Vector2(r * 0.72, -r * 0.42), r * 0.26, PI, TAU * 0.86, 12, tint, r * 0.11, true)
				draw_arc(c + Vector2(-r * 0.12, r * 0.22), r * 0.42, PI * 1.05, PI * 1.4, 10, ForgeDraw.INK, r * 0.1, true)
			"wrench":
				draw_line(c + Vector2(-r * 0.62, r * 0.66), c + Vector2(r * 0.28, -r * 0.24), tint, r * 0.34, true)
				draw_circle(c + Vector2(-r * 0.62, r * 0.66), r * 0.17, tint, true, -1.0, true)
				draw_arc(c + Vector2(r * 0.48, -r * 0.46), r * 0.36, -PI * 0.02, PI * 1.52, 20, tint, r * 0.26, true)
			"flame":
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.08, -r), c + Vector2(r * 0.42, -r * 0.42), c + Vector2(r * 0.52, -r * 0.62), c + Vector2(r * 0.74, r * 0.1), c + Vector2(r * 0.62, r * 0.62), c + Vector2(r * 0.24, r * 0.95), c + Vector2(-r * 0.24, r * 0.95), c + Vector2(-r * 0.62, r * 0.6), c + Vector2(-r * 0.7, r * 0.12), c + Vector2(-r * 0.42, -r * 0.3), c + Vector2(-r * 0.28, -r * 0.02), c + Vector2(-r * 0.06, -r * 0.5)]), tint)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.04, r * 0.02), c + Vector2(r * 0.32, r * 0.46), c + Vector2(r * 0.16, r * 0.84), c + Vector2(-r * 0.18, r * 0.84), c + Vector2(-r * 0.3, r * 0.46)]), ForgeDraw.INK)
			"pause":
				for x: float in [-0.38, 0.38]:
					draw_rect(Rect2(c + Vector2(x - 0.16, -0.55) * r, Vector2(0.32, 1.1) * r), tint)


## Five slanted ticks for a module level; `next` highlights the level about to be gained.
class LevelPips extends Control:
	var count := 5
	var level := 0
	var next := 0
	## Steps beyond this one are not for sale yet and stay almost dark.
	var open := 99
	var tint := Color.WHITE

	func _init(current := 0, gained := 0, color := Color.WHITE, min_size := Vector2(48, 5), steps := 5) -> void:
		count = steps
		level = current
		next = gained
		tint = color
		custom_minimum_size = min_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var gap := 3.0
		var w := (size.x - gap * (count - 1)) / count
		var h := custom_minimum_size.y
		var lean := h * 0.5
		for i in range(count):
			var x := i * (w + gap)
			var color := tint if i < level else (Color.WHITE if i < next else Color(0.62, 0.74, 0.86, 0.2 if i < open else 0.07))
			draw_colored_polygon(PackedVector2Array([Vector2(x + lean, 0), Vector2(x + w, 0), Vector2(x + w - lean, h), Vector2(x, h)]), color)


class ModuleIcon extends Control:
	var module_id := "minigun"
	var compact := false

	func _init(id := "minigun", is_compact := false) -> void:
		module_id = id
		compact = is_compact
		custom_minimum_size = Vector2(40, 40) if compact else Vector2(120, 82)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(ModuleRender.available())

	# The product shot may still be rendering when the icon appears.
	func _process(_delta: float) -> void:
		if ModuleRender.texture(module_id):
			queue_redraw()
			set_process(false)

	func _draw() -> void:
		var shot := ModuleRender.texture(module_id)
		if shot:
			var space := size
			var scale_by := minf(space.x / ModuleRender.SIZE.x, space.y / ModuleRender.SIZE.y) * (1.3 if compact else 1.0)
			var draw_size := Vector2(ModuleRender.SIZE) * scale_by
			draw_texture_rect(shot, Rect2((space - draw_size) * 0.5, draw_size), false)
			return
		var c := size * 0.5
		var s := 0.42 if compact else 1.0
		var accent := ScrapUI.module_accent(module_id)
		var steel := Color("9aa8b8")
		var dark := Color("243142")
		var hi := Color("dce6f2")
		if not compact:
			var bg_rect := Rect2(Vector2(4, 4), size - Vector2(8, 8))
			draw_rect(bg_rect, Color(0.03, 0.05, 0.08, 0.85), true)
			draw_rect(bg_rect, Color(accent.r, accent.g, accent.b, 0.45), false, 1.5)
			draw_circle(c, 30.0, Color(accent.r, accent.g, accent.b, 0.12))
		var draw_id := module_id
		if UpgradeState.EVOLUTIONS.has(module_id) and module_id != "swarm":
			draw_id = UpgradeState.EVOLUTIONS[module_id]["weapon"]
		match draw_id:
			"minigun":
				draw_rect(Rect2(c + Vector2(-34, -14) * s, Vector2(28, 28) * s), steel, true)
				draw_rect(Rect2(c + Vector2(-30, -10) * s, Vector2(20, 8) * s), ORANGE, true)
				for i in range(4):
					var by := (-11.0 + i * 7.0) * s
					draw_rect(Rect2(c + Vector2(-6, by - 2.0 * s), Vector2(36 * s, 4.2 * s)), dark, true)
					draw_circle(c + Vector2(31 * s, by), 3.2 * s, ORANGE)
			"rocket", "swarm":
				var cols := 3 if module_id == "swarm" else 2
				var w := 52.0 if module_id == "swarm" else 42.0
				draw_rect(Rect2(c + Vector2(-w * 0.5, -22) * s, Vector2(w, 44) * s), steel, true)
				draw_rect(Rect2(c + Vector2(-w * 0.5 + 4, -18) * s, Vector2(w - 8, 36) * s), dark, true)
				for row in range(2):
					for col in range(cols):
						var rx := (-10.0 + col * 20.0) if cols == 2 else (-16.0 + col * 16.0)
						var ry := -9.0 + row * 18.0
						draw_circle(c + Vector2(rx, ry) * s, 6.5 * s, ORANGE if module_id == "rocket" else CYAN)
						draw_circle(c + Vector2(rx, ry) * s, 3.2 * s, Color("fff3b0"))
			"laser":
				draw_rect(Rect2(c + Vector2(-34, -12) * s, Vector2(34, 24) * s), steel, true)
				draw_rect(Rect2(c + Vector2(0, -8) * s, Vector2(28, 16) * s), dark, true)
				draw_line(c + Vector2(-24, 0) * s, c + Vector2(36, 0) * s, Color("d46bff"), 6.0 * s)
				draw_circle(c + Vector2(30, 0) * s, 7.0 * s, Color("e8a8ff"))
			"flamethrower":
				draw_rect(Rect2(c + Vector2(-34, -11) * s, Vector2(36, 22) * s), steel, true)
				draw_rect(Rect2(c + Vector2(-28, -6) * s, Vector2(18, 12) * s), ORANGE, true)
				var flame := PackedVector2Array([
					c + Vector2(4, -7) * s,
					c + Vector2(36, -15) * s,
					c + Vector2(28, 0) * s,
					c + Vector2(38, 15) * s,
					c + Vector2(4, 7) * s,
				])
				draw_colored_polygon(flame, ORANGE)
				draw_circle(c + Vector2(16, 0) * s, 6.5 * s, Color("ffe07d"))
			"plasma":
				draw_rect(Rect2(c + Vector2(-34, -13) * s, Vector2(38, 26) * s), steel, true)
				draw_circle(c + Vector2(18, 0) * s, 14.0 * s, Color(0.2, 0.96, 1.0, 0.35))
				draw_circle(c + Vector2(18, 0) * s, 9.5 * s, CYAN)
				draw_circle(c + Vector2(18, 0) * s, 5.0 * s, Color.WHITE)
			"autocannon":
				draw_rect(Rect2(c + Vector2(-34, -13) * s, Vector2(26, 26) * s), steel, true)
				draw_rect(Rect2(c + Vector2(-30, 3) * s, Vector2(18, 14) * s), ORANGE, true)
				draw_rect(Rect2(c + Vector2(-8, -6) * s, Vector2(30, 12) * s), dark, true)
				draw_rect(Rect2(c + Vector2(20, -10) * s, Vector2(15, 20) * s), hi, true)
				for i in range(2):
					draw_rect(Rect2(c + Vector2(23 + i * 6, -6) * s, Vector2(3, 12) * s), dark, true)
			"railgun":
				draw_rect(Rect2(c + Vector2(-34, -13) * s, Vector2(24, 26) * s), steel, true)
				draw_rect(Rect2(c + Vector2(-10, -13) * s, Vector2(46, 8) * s), hi, true)
				draw_rect(Rect2(c + Vector2(-10, 5) * s, Vector2(46, 8) * s), hi, true)
				draw_line(c + Vector2(-24, 0) * s, c + Vector2(34, 0) * s, CYAN, 4.5 * s)
			"mortar":
				draw_rect(Rect2(c + Vector2(-26, 16) * s, Vector2(46, 6) * s), dark, true)
				draw_line(c + Vector2(-16, 12) * s, c + Vector2(14, -16) * s, steel, 20.0 * s)
				draw_line(c + Vector2(9, -11.5) * s, c + Vector2(13, -15.2) * s, ORANGE, 20.0 * s)
				draw_line(c + Vector2(13, -15.2) * s, c + Vector2(20, -21.8) * s, hi, 20.0 * s)
				draw_circle(c + Vector2(-2, 0) * s, 6.0 * s, dark)
			"saw":
				for i in range(10):
					var a := TAU * float(i) / 10.0
					var p1 := c + Vector2(cos(a - 0.18), sin(a - 0.18)) * 18.0 * s
					var p2 := c + Vector2(cos(a + 0.18), sin(a + 0.18)) * 18.0 * s
					var tip := c + Vector2(cos(a + 0.08), sin(a + 0.08)) * 27.0 * s
					draw_colored_polygon(PackedVector2Array([p1, tip, p2]), hi)
				draw_circle(c, 19.0 * s, steel)
				draw_circle(c, 8.0 * s, dark)
				draw_circle(c, 4.0 * s, ORANGE)
			"drone":
				for side: float in [-1.0, 1.0]:
					draw_line(c, c + Vector2(side * 22, -14) * s, steel, 3.0 * s)
					draw_circle(c + Vector2(side * 22, -14) * s, 7.0 * s, dark)
				draw_circle(c, 14.0 * s, steel)
				draw_circle(c, 7.0 * s, CYAN)
			"turret":
				draw_rect(Rect2(c + Vector2(-24, -6) * s, Vector2(32, 22) * s), ORANGE, true)
				draw_rect(Rect2(c + Vector2(-20, -16) * s, Vector2(26, 14) * s), steel, true)
				draw_rect(Rect2(c + Vector2(6, -14) * s, Vector2(26, 5) * s), dark, true)
				draw_rect(Rect2(c + Vector2(6, -5) * s, Vector2(26, 5) * s), dark, true)
				draw_circle(c + Vector2(32, -11.5) * s, 3.0 * s, ORANGE)
				draw_circle(c + Vector2(32, -2.5) * s, 3.0 * s, ORANGE)
			"thruster":
				for side: float in [-1.0, 1.0]:
					var bx: float = side * 13.0 * s
					draw_rect(Rect2(c + Vector2(bx - 9.0 * s, -20.0 * s), Vector2(18, 26) * s), steel, true)
					var jet := PackedVector2Array([
						c + Vector2(bx - 6.0 * s, 6.0 * s),
						c + Vector2(bx + 6.0 * s, 6.0 * s),
						c + Vector2(bx, 26.0 * s),
					])
					draw_colored_polygon(jet, CYAN)
			"armor":
				var sh := PackedVector2Array([
					c + Vector2(-22, -22) * s,
					c + Vector2(22, -22) * s,
					c + Vector2(26, 4) * s,
					c + Vector2(0, 26) * s,
					c + Vector2(-26, 4) * s,
				])
				draw_colored_polygon(sh, steel)
				draw_polyline(sh, hi, 2.0 * s, true)
				draw_rect(Rect2(c + Vector2(-12, -8) * s, Vector2(24, 6) * s), ORANGE, true)
			"shield":
				var hex := PackedVector2Array()
				for i in range(7):
					var a := TAU * float(i % 6) / 6.0 - PI / 6.0
					hex.append(c + Vector2(cos(a), sin(a)) * 24.0 * s)
				draw_colored_polygon(hex.slice(0, 6), Color(0.05, 0.45, 0.55, 0.55))
				draw_polyline(hex, CYAN, 2.8 * s, true)
				var inner := PackedVector2Array()
				for i in range(7):
					var a := TAU * float(i % 6) / 6.0 - PI / 6.0
					inner.append(c + Vector2(cos(a), sin(a)) * 11.0 * s)
				draw_polyline(inner, Color.WHITE, 1.6 * s, true)
			"sensor", "radar":
				draw_rect(Rect2(c + Vector2(-20, -4) * s, Vector2(40, 20) * s), steel, true)
				draw_line(c + Vector2(12, -4) * s, c + Vector2(18, -24) * s, hi, 3.0 * s)
				draw_circle(c + Vector2(18, -24) * s, 4.0 * s, ORANGE)
				draw_circle(c + Vector2(-6, 6) * s, 6.0 * s, CYAN)
				draw_arc(c + Vector2(-6, 6) * s, 14.0 * s, -PI * 0.85, -PI * 0.15, 16, CYAN, 2.0 * s)
			"magnet":
				draw_arc(c + Vector2(0, 2) * s, 16.0 * s, PI, TAU, 24, ORANGE, 6.0 * s)
				draw_rect(Rect2(c + Vector2(-19, 2) * s, Vector2(6, 14) * s), hi, true)
				draw_rect(Rect2(c + Vector2(13, 2) * s, Vector2(6, 14) * s), CYAN, true)
			"cooldown":
				draw_arc(c, 19.0 * s, 0, TAU, 32, CYAN, 3.0 * s)
				draw_line(c, c + Vector2(0, -12) * s, Color.WHITE, 3.0 * s)
				draw_line(c, c + Vector2(10, 4) * s, ORANGE, 3.0 * s)
			_:
				draw_circle(c, 16.0 * s, accent)
