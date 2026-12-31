extends Control
class_name TouchControls

const RADIUS := 80.0
const DASH_RADIUS := 66.0
const ABILITY_RADIUS := 50.0
const PARTS := 16
## Lets desktop tests and screenshots use the phone layout.
static var simulate_phone := false
var game: Node
## A controller or keyboard hides the buttons, the next tap brings them back.
var shown := phone()
var active_id := -1
var origin := Vector2.ZERO
var direction := Vector2.ZERO
## Second thumb, only while the player aims by hand.
var aim_id := -1
var aim_origin := Vector2.ZERO
var aim := Vector2.ZERO

static func phone() -> bool:
	return simulate_phone or OS.has_feature("mobile")

static func direction_for(displacement: Vector2, radius: float = RADIUS) -> Vector2:
	if radius <= 0: return Vector2.ZERO
	return displacement.limit_length(radius) / radius

func _ready() -> void:
	# Anchors need a Control as parent. Below the Node2D of the game they would leave a size of zero.
	fill_screen()
	get_viewport().size_changed.connect(fill_screen)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for action in ["touch_left", "touch_right", "touch_up", "touch_down"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	queue_redraw()

func fill_screen() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	queue_redraw()

func set_direction(value: Vector2) -> void:
	direction = value
	for entry in [["touch_left", -value.x], ["touch_right", value.x], ["touch_up", -value.y], ["touch_down", value.y]]:
		if entry[1] > 0: Input.action_press(entry[0], entry[1])
		else: Input.action_release(entry[0])
	queue_redraw()

## Visible canvas area without notches.
func safe_rect() -> Rect2:
	var safe := DisplayServer.get_display_safe_area()
	var window_size := Vector2(DisplayServer.window_get_size())
	if window_size.x <= 0 or window_size.y <= 0: window_size = size
	# Desktop systems report the whole screen here, not the window.
	if safe.size == Vector2i.ZERO or not OS.has_feature("mobile"): return Rect2(Vector2.ZERO, size)
	return Rect2(Vector2(safe.position) * size / window_size, Vector2(safe.size) * size / window_size).intersection(Rect2(Vector2.ZERO, size))

func dash_center() -> Vector2:
	return safe_rect().end - Vector2.ONE * (DASH_RADIUS + 36.0)

## The special button, left of the thrusters.
func ability_center() -> Vector2:
	return dash_center() + Vector2(-DASH_RADIUS - ABILITY_RADIUS - 26.0, 18.0)

## Where the stick waits for a thumb, above the module row.
func rest_center() -> Vector2:
	var safe := safe_rect()
	return Vector2(safe.position.x + RADIUS + 56.0, safe.end.y - RADIUS - 150.0)

## The stick for aiming waits above the dash button.
func aim_center() -> Vector2:
	return dash_center() + Vector2(-RADIUS * 0.4, -DASH_RADIUS - RADIUS - 44.0)

func aims() -> bool:
	return game != null and "manual_aim" in game and game.manual_aim

func show_buttons(value: bool) -> void:
	if shown == value: return
	shown = value
	queue_redraw()

func cancel() -> void:
	active_id = -1
	aim_id = -1
	aim = Vector2.ZERO
	set_direction(Vector2.ZERO)

func _input(event: InputEvent) -> void:
	if InputHints.watch(event): InputHints.refresh(get_tree())
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadMotion and absf(event.axis_value) < 0.2: return
		# The back gesture of a phone arrives as a key and is no keyboard.
		if not (event is InputEventKey and event.keycode in [KEY_BACK, KEY_VOLUMEUP, KEY_VOLUMEDOWN]): show_buttons(false)
		cancel()
		return
	if event is InputEventScreenTouch and event.pressed: show_buttons(true)
	if not game or game.mode != "playing" or (game.updater and is_instance_valid(game.updater.overlay)):
		if active_id != -1 or aim_id != -1: cancel()
		return
	if event is InputEventScreenTouch:
		if event.pressed and "pilot" in game and game.pilot.falling():
			if game.pilot.window < PilotRun.WINDOW - 0.25: game.try_eject()
			return
		if event.pressed and event.position.distance_to(dash_center()) < DASH_RADIUS * 1.35:
			if game.has_method("try_dash"): game.try_dash()
		elif event.pressed and "ability" in game and RunAbility.kind(game) != "" and event.position.distance_to(ability_center()) < ABILITY_RADIUS * 1.3:
			game.ability.try_use(game)
		elif event.pressed and active_id == -1 and event.position.x < size.x * 0.5:
			active_id = event.index
			var safe := safe_rect()
			origin = event.position.clamp(safe.position + Vector2.ONE * RADIUS, safe.end - Vector2.ONE * RADIUS)
			set_direction(Vector2.ZERO)
		elif event.pressed and aims() and aim_id == -1 and event.position.x >= size.x * 0.5:
			aim_id = event.index
			aim_origin = event.position
			aim = Vector2.ZERO
		elif not event.pressed and event.index == active_id:
			active_id = -1
			set_direction(Vector2.ZERO)
		elif not event.pressed and event.index == aim_id:
			aim_id = -1
			aim = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == active_id:
		set_direction(direction_for(event.position - origin))
	elif event is InputEventScreenDrag and event.index == aim_id:
		aim = direction_for(event.position - aim_origin)

func _process(_delta: float) -> void:
	if (active_id != -1 or aim_id != -1) and game and (game.mode != "playing" or (game.updater and is_instance_valid(game.updater.overlay))): cancel()
	if shown: queue_redraw()

func _draw() -> void:
	if not shown or not game or game.mode != "playing" or not "dash" in game: return
	_draw_stick(active_id != -1, origin if active_id != -1 else rest_center(), direction)
	if aims(): _draw_stick(aim_id != -1, aim_origin if aim_id != -1 else aim_center(), aim)
	_draw_dash()
	if "ability" in game: RunAbility.draw_button(self, game, ability_center(), ABILITY_RADIUS, "")

func _draw_stick(held: bool, center: Vector2, way_of: Vector2) -> void:
	var strength := 1.0 if held else 0.6
	draw_circle(center, RADIUS, Color(0.05, 0.045, 0.04, 0.55 * strength), true, -1.0, true)
	draw_arc(center, RADIUS, 0, TAU, 64, Color(0.02, 0.025, 0.035, 0.8 * strength), 8.0, true)
	draw_arc(center, RADIUS, 0, TAU, 64, Color(ScrapUI.ORANGE, 0.9 * strength), 3.0, true)
	for i in 4:
		var way := Vector2.from_angle(i * PI / 2.0)
		var side := way.orthogonal() * 9.0
		var tip := center + way * (RADIUS - 11.0)
		draw_colored_polygon(PackedVector2Array([tip, tip - way * 11.0 + side, tip - way * 11.0 - side]), Color("ffc873", 0.85 * strength))
	var knob := center + (way_of * (RADIUS - 28.0) if held else Vector2.ZERO)
	draw_circle(knob, 32.0, Color(0.02, 0.025, 0.035, 0.8 * strength), true, -1.0, true)
	draw_circle(knob, 28.0, Color("e8743a", 0.9 * strength), true, -1.0, true)
	draw_circle(knob - Vector2(0, 3), 21.0, Color("ffb45c", 0.55 * strength), true, -1.0, true)

func _draw_dash() -> void:
	var center := dash_center()
	var charge: float = game.dash.charge()
	var ready := charge >= 1.0
	draw_circle(center, DASH_RADIUS, Color(0.05, 0.045, 0.04, 0.72), true, -1.0, true)
	if ready: draw_circle(center, DASH_RADIUS - 13.0, Color("e8571c", 0.5), true, -1.0, true)
	draw_arc(center, DASH_RADIUS, 0, TAU, 64, Color(0.02, 0.025, 0.035, 0.85), 5.0, true)
	# The ring fills in segments like the gauge on the desktop.
	for i in PARTS:
		var from := -PI / 2.0 + TAU * (i + 0.1) / PARTS
		var hot := Color("e8571c").lerp(Color("ffc24a"), float(i) / (PARTS - 1))
		draw_arc(center, DASH_RADIUS - 8.0, from, from + TAU * 0.8 / PARTS, 6, Color(0.10, 0.075, 0.06, 0.9).lerp(hot, clampf(charge * PARTS - i, 0.0, 1.0)), 8.0, true)
	var tint := Color("ffe3b0") if ready else Color("9a8a78")
	for x in [-19.0, 1.0]:
		draw_polyline(PackedVector2Array([center + Vector2(x, -29), center + Vector2(x + 18, -12), center + Vector2(x, 5)]), tint, 7.0, true)
	var face := ScrapUI.font(700, 0)
	var word := English.say(GameHUD.dash_word(game))
	draw_string_outline(face, center + Vector2(-50, 30), word, HORIZONTAL_ALIGNMENT_CENTER, 100, 19, 5, Color(0.02, 0.025, 0.035, 0.9))
	draw_string(face, center + Vector2(-50, 30), word, HORIZONTAL_ALIGNMENT_CENTER, 100, 19, tint)
