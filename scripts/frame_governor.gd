class_name FrameGovernor
extends RefCounted
## Watches how long the graphics card needs for a picture and draws the 3D world with fewer pixels when it
## cannot keep up. Menus and text always stay sharp. The size changes rarely, and if possible while
## cards or a menu cover the fight.

const STEPS := {"hoch": [1.0, 0.85, 0.72], "mittel": [1.0, 0.85, 0.72, 0.62], "niedrig": [1.0, 0.85, 0.72, 0.6]}
## Milliseconds per picture. Between the two nothing happens, so it does not swing back and forth.
const SLOW := 14.5
const FAST := 8.0
const LOOK := 1.0
const SLOW_LOOKS := 2
const FAST_LOOKS := 12
## So long a change waits for a quiet moment.
const PATIENCE := 3.0

var quality := "hoch"
var step := 0
var wanted := 0
var waited := 0.0
var clock := 0.0
var slow := 0
var fast := 0
var times: Array[float] = []


func steps() -> Array:
	return STEPS[quality]


func reset(view: Viewport, now: String) -> void:
	quality = now
	step = 0
	wanted = 0
	slow = 0
	fast = 0
	times.clear()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	_apply(view)


static func smoothing(now: String) -> Viewport.ScreenSpaceAA:
	return Viewport.SCREEN_SPACE_AA_FXAA if now == "niedrig" else Viewport.SCREEN_SPACE_AA_SMAA


func scale() -> float:
	return steps()[step]


func _apply(view: Viewport) -> void:
	# Godot 4.7.2 cannot stretch plainly and smooth edges on the finished picture at once: it throws errors
	# for every frame and crawls. The best quality has MSAA and can go without the second smoothing, which
	# saves the most. The others keep theirs and are enlarged with FSR.
	var small := scale() < 1.0
	var plain := quality == "hoch"
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if small and plain else smoothing(quality)
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if small and not plain else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = scale()


## `quiet`: the fight is covered or stands still.
func update(view: Viewport, delta: float, quiet: bool) -> void:
	if wanted != step:
		waited += delta
		if quiet or waited > PATIENCE:
			step = wanted
			waited = 0.0
			times.clear()
			clock = -0.5
			_apply(view)
		return
	if quiet:
		return
	times.append(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))
	clock += delta
	if clock < LOOK:
		return
	clock = 0.0
	times.sort()
	judge(times[times.size() / 2])
	times.clear()


## One look at the clock: `ms` is what an ordinary picture took.
func judge(ms: float) -> void:
	# Some drivers do not tell. Then everything stays as it is.
	if ms <= 0.0:
		return
	slow = slow + 1 if ms > SLOW else 0
	fast = fast + 1 if ms < FAST else 0
	if slow >= SLOW_LOOKS and step < steps().size() - 1:
		wanted = step + 1
	elif fast >= FAST_LOOKS and step > 0:
		wanted = step - 1
	if wanted != step:
		slow = 0
		fast = 0
		waited = 0.0
