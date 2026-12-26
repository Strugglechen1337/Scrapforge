extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var audio = root.get_node("AudioManager")
	for voice in audio.voices: voice.stop()
	# The real shot is so short that it can end before the count below on a busy machine.
	var long_shot := AudioStreamWAV.new()
	long_shot.format = AudioStreamWAV.FORMAT_8_BITS
	long_shot.mix_rate = 8000
	var silence := PackedByteArray()
	silence.resize(8000 * 60)
	long_shot.data = silence
	var real_shots: Array = audio.streams[&"minigun"].duplicate()
	audio.streams[&"minigun"].assign([long_shot])
	var minigun_cap: int = audio.max_voices_for(&"minigun")
	assert(minigun_cap > 0 and minigun_cap <= audio.MAX_SAME)
	for i in range(minigun_cap): assert(audio.play(&"minigun"))
	assert(audio.active_count(&"minigun") == minigun_cap)
	assert(not audio.play(&"minigun"))
	for weapon_id in [&"rocket", &"laser", &"plasma", &"turret", &"drone", &"autocannon", &"railgun", &"mortar", &"mech_step", &"level_up", &"boss"]:
		assert(audio.play(weapon_id), "Failed to play " + String(weapon_id))
	for voice in audio.voices:
		if voice.get_meta("sound_id", &"") == &"minigun":
			voice.stop()
			break
	assert(audio.play(&"minigun"))
	# Once only the echo is left, a new shot takes over the oldest voice.
	OS.delay_msec(audio.TAIL + 20)
	assert(audio.play(&"minigun") and audio.active_count(&"minigun") == minigun_cap)
	audio.streams[&"minigun"].assign(real_shots)
	for id in audio.SOUNDS:
		assert(audio.streams[id].size() == int(audio.SOUNDS[id].versions), "Missing versions of " + String(id))
	for track in ["menu", "combat", "boss"]:
		audio.play_music(track)
		assert(audio.current_music == track and audio.music[audio.music_index].stream != null, "Music failed: " + track)
	var original := {}
	for bus in audio.BUS_NAMES: original[bus] = audio.get_volume(bus)
	audio.set_volume("Master", 0.65, false)
	audio.set_volume("Musik", 0.25, false)
	audio.set_volume("Effekte", 0.0, false)
	var path := "user://audio-test-settings.cfg"
	var seed := ConfigFile.new()
	seed.set_value("player", "skin", "blue")
	seed.set_value("audio", "master_volume", 0.4)
	assert(seed.save(path) == OK)
	assert(audio.save_settings(path) == OK)
	var saved := ConfigFile.new()
	assert(saved.load(path) == OK)
	assert(saved.get_value("player", "skin") == "blue")
	assert(not saved.has_section_key("audio", "master_volume"))
	for bus in audio.BUS_NAMES: audio.set_volume(bus, 1.0, false)
	audio.load_settings(path)
	assert(is_equal_approx(audio.get_volume("Master"), 0.65))
	assert(is_equal_approx(audio.get_volume("Musik"), 0.25))
	assert(audio.get_volume("Effekte") == 0)
	for bus in audio.BUS_NAMES: audio.set_volume(bus, original[bus], false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	audio.stop_all()
	await create_timer(1.0).timeout
	print("Audio-Tests bestanden")
	quit()
