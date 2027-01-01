extends SceneTree
## The 3D picture gets smaller when the graphics card cannot keep up, and not at every hiccup.


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var view := SubViewport.new()
	root.add_child(view)
	var governor := FrameGovernor.new()
	governor.reset(view, "hoch")
	assert(governor.scale() == 1.0)
	# One slow second is a hiccup.
	governor.judge(22.0)
	governor.judge(10.0)
	governor.judge(22.0)
	governor.update(view, 0.1, true)
	assert(governor.scale() == 1.0)
	governor.judge(22.0)
	assert(governor.scale() == 1.0, "wartet auf einen ruhigen Moment")
	governor.update(view, 0.1, true)
	assert(governor.scale() < 1.0 and is_equal_approx(view.scaling_3d_scale, governor.scale()))
	# Without a quiet moment it does not wait forever.
	governor.judge(20.0)
	governor.judge(20.0)
	for i in 40:
		governor.update(view, 0.1, false)
	assert(governor.step == 2)
	for i in 10:
		governor.judge(30.0)
	governor.update(view, 0.1, true)
	assert(governor.step == 2, "nicht kleiner als vorgesehen")
	# Back up only after a long easy stretch; a driver that says nothing changes nothing.
	for i in FrameGovernor.FAST_LOOKS - 1:
		governor.judge(5.0)
	governor.judge(0.0)
	governor.update(view, 0.1, true)
	assert(governor.step == 2)
	governor.judge(5.0)
	governor.update(view, 0.1, true)
	assert(governor.step == 1)
	# Plain stretching and smoothing of the finished picture must never meet, see FrameGovernor._apply.
	for quality: String in FrameGovernor.STEPS:
		governor.reset(view, quality)
		for i in FrameGovernor.STEPS[quality].size():
			governor.step = i
			governor._apply(view)
			assert(view.scaling_3d_scale == 1.0 or view.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR or view.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED)
	print("OK")
	quit()
