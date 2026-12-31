class_name RunBanner
extends Control
## Large words across the upper third of the screen: a wave, the boss, a find. The newest one wins.
## What it says lives in `game.banner`, so it survives the upgrade cards.

const TIME := 2.2
const RISE := 0.16
const FALL := 0.35
const RED := Color("ff5a3c")
## So many runs explain the controls before the place is enough.
const LESSONS := 3

var game: Node
var drawn := false


static func say(game, text: String, hint := "", tint := ScrapUI.CYAN, danger := false, time := TIME) -> void:
	game.banner = {"text": English.say(text), "hint": English.say(hint) if hint != "" else "", "tint": tint, "danger": danger, "from": game.elapsed, "time": time}


## Is something still being said?
static func showing(game) -> bool:
	return not game.banner.is_empty() and game.elapsed < game.banner.from + game.banner.time


## The first words of a run: what to do, and for newcomers how.
static func opening(game) -> void:
	var minutes := roundi(game.boss_at / 60.0)
	if int(game.progress.stats.get("runs_completed", 0)) >= LESSONS:
		say(game, ArenaCatalog.get_def(game.progress.selected_arena).title, "Der Boss kommt nach %d Minuten" % minutes, Color("ffc873"), false, 2.6)
		return
	var guns := "Zielen: rechter Stick" if game.manual_aim else "Waffen feuern von selbst"
	say(game, "%d MINUTEN BIS ZUM BOSS" % minutes, InputHints.pick(
		"Laufen: WASD  ·  Schub: UMSCHALT  ·  Waffen feuern von selbst",
		"Laufen: linker Stick  ·  Schub: [X]  ·  " + guns,
		"Laufen: links ziehen  ·  Schub: Knopf rechts  ·  Waffen feuern von selbst"), Color("ffc873"), false, 5.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var wanted: bool = game != null and not game.banner.is_empty() and game.elapsed < game.banner.from + game.banner.time and not game.pilot.falling()
	if wanted or drawn:
		drawn = wanted
		queue_redraw()


func _draw() -> void:
	if not drawn:
		return
	var say: Dictionary = game.banner
	var age: float = game.elapsed - say.from
	var left: float = say.time - age
	var into := ease(clampf(age / RISE, 0.0, 1.0), 0.3)
	var alpha := minf(into, clampf(left / FALL, 0.0, 1.0))
	var tint: Color = say.tint
	var mid := Vector2(size.x * 0.5, 214.0)
	var half := (330.0 if say.time < 4.0 else 470.0) * lerpf(0.6, 1.0, into)
	var tall := 40.0 if say.hint.is_empty() else 52.0
	_strip(mid, half, tall, Color(0.012, 0.016, 0.024, 0.66 * alpha))
	for y: float in [-tall, tall]:
		_strip(mid + Vector2(0, y), half, 1.5, Color(tint, 0.9 * alpha))
	if say.danger:
		# Warning stripes run along both edges.
		for y: float in [-tall - 8.0, tall + 8.0]:
			for i in 24:
				var x := fposmod(i * 27.5 + age * 60.0, 660.0) - 330.0
				if absf(x) > half:
					continue
				var fade := (1.0 - absf(x) / 330.0) * alpha
				var at := mid + Vector2(x, y)
				draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -4), at + Vector2(9, -4), at + Vector2(3, 4), at + Vector2(-9, 4)]), Color(tint, 0.85 * fade))
	var bold := ScrapUI.font(700, 3)
	var px := 50
	var grow := lerpf(1.3, 1.0, into)
	var wide := bold.get_string_size(say.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := 18.0 if say.hint.is_empty() else 5.0
	draw_set_transform(mid, 0.0, Vector2.ONE * grow)
	draw_string_outline(bold, Vector2(-wide * 0.5, base), say.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, Color(0.02, 0.02, 0.03, 0.9 * alpha))
	draw_string(bold, Vector2(-wide * 0.5, base), say.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(tint.lerp(Color.WHITE, 0.72), alpha))
	draw_set_transform(Vector2.ZERO)
	if not say.hint.is_empty():
		var face := ScrapUI.font(600, 1)
		var w := face.get_string_size(say.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		draw_string_outline(face, mid + Vector2(-w * 0.5, 36), say.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 6, Color(0.02, 0.02, 0.03, 0.9 * alpha))
		draw_string(face, mid + Vector2(-w * 0.5, 36), say.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(0.90, 0.93, 0.95, alpha))


## A band that fades out to the left and right.
func _strip(mid: Vector2, half: float, tall: float, tint: Color) -> void:
	var none := Color(tint, 0.0)
	for side: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([mid + Vector2(0, -tall), mid + Vector2(side * half * 0.5, -tall), mid + Vector2(side * half * 0.5, tall), mid + Vector2(0, tall)]), PackedColorArray([tint, tint, tint, tint]))
		draw_polygon(PackedVector2Array([mid + Vector2(side * half * 0.5, -tall), mid + Vector2(side * half, -tall), mid + Vector2(side * half, tall), mid + Vector2(side * half * 0.5, tall)]), PackedColorArray([tint, none, none, tint]))
