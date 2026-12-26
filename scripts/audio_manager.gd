extends Node

const MAX_SAME := 6
const MAX_VOICES := 32
const SETTINGS_PATH := "user://settings.cfg"
const SFX_ROOT := "res://assets/audio/sfx/"
const MUSIC_ROOT := "res://assets/audio/music/"
## Every sound: how many versions there are, how loud it plays, how far the pitch wanders and
## how many may ring at once. All of them come from tools/audio/effects.py.
const SOUNDS := {
	&"minigun": {"file": "minigun", "versions": 4, "db": -12.5, "spread": 0.07, "most": 3},
	&"rifle": {"file": "rifle", "versions": 3, "db": -9.5, "spread": 0.06, "most": 4},
	&"smg": {"file": "smg", "versions": 3, "db": -10.0, "spread": 0.07, "most": 3},
	&"shotgun": {"file": "shotgun", "versions": 2, "db": -8.0, "spread": 0.05, "most": 2},
	&"sniper": {"file": "sniper", "versions": 2, "db": -8.0, "spread": 0.04, "most": 2},
	&"rocket": {"file": "rocket", "versions": 3, "db": -9.0, "spread": 0.08, "most": 3},
	&"explosion": {"file": "blast", "versions": 5, "db": -8.0, "spread": 0.10, "most": 3, "gap": 120},
	&"laser": {"file": "laser", "versions": 3, "db": -9.5, "spread": 0.06, "most": 2},
	&"flame": {"file": "flame_loop", "versions": 1, "db": -15.5, "spread": 0.0, "most": 1},
	&"plasma": {"file": "plasma", "versions": 2, "db": -8.5, "spread": 0.07, "most": 3},
	&"turret": {"file": "turret", "versions": 3, "db": -11.5, "spread": 0.07, "most": 2, "gap": 80},
	&"drone": {"file": "drone", "versions": 3, "db": -9.5, "spread": 0.08, "most": 2},
	&"autocannon": {"file": "autocannon", "versions": 3, "db": -9.5, "spread": 0.06, "most": 3},
	&"tank_gun": {"file": "tank_gun", "versions": 2, "db": -7.0, "spread": 0.05, "most": 2},
	&"railgun": {"file": "railgun", "versions": 2, "db": -8.5, "spread": 0.05, "most": 2},
	&"mortar": {"file": "mortar", "versions": 2, "db": -8.0, "spread": 0.07, "most": 3},
	&"zap": {"file": "zap", "versions": 3, "db": -9.5, "spread": 0.08, "most": 2, "gap": 110},
	&"frost": {"file": "frost", "versions": 3, "db": -14.0, "spread": 0.06, "most": 3},
	&"mine": {"file": "mine", "versions": 1, "db": -8.5, "spread": 0.06, "most": 2},
	&"disc": {"file": "disc", "versions": 2, "db": -9.0, "spread": 0.07, "most": 2},
	&"saw": {"file": "saw", "versions": 3, "db": -11.5, "spread": 0.08, "most": 2, "gap": 130},
	&"nuke": {"file": "nuke", "versions": 1, "db": -5.0, "spread": 0.02, "most": 1},
	&"mech_step": {"file": "mech_step", "versions": 4, "db": -13.0, "spread": 0.06, "most": 2, "gap": 120},
	&"crumble": {"file": "crumble", "versions": 3, "db": -9.5, "spread": 0.08, "most": 2, "gap": 160},
	&"enemy_hit": {"file": "hit", "versions": 5, "db": -12.0, "spread": 0.10, "most": 2, "gap": 120},
	&"player_hit": {"file": "player_hit", "versions": 3, "db": -8.5, "spread": 0.06, "most": 2, "gap": 300},
	&"pickup": {"file": "pickup", "versions": 1, "db": -10.0, "spread": 0.03, "most": 2, "gap": 70},
	&"dash": {"file": "dash", "versions": 2, "db": -10.0, "spread": 0.05, "most": 2},
	&"level_up": {"file": "level_up", "versions": 1, "db": -8.0, "spread": 0.0, "most": 2},
	&"upgrade": {"file": "upgrade", "versions": 1, "db": -9.0, "spread": 0.03, "most": 2},
	&"evolution": {"file": "evolution", "versions": 1, "db": -7.0, "spread": 0.0, "most": 1},
	&"boss": {"file": "boss_spawn", "versions": 1, "db": -6.5, "spread": 0.0, "most": 2},
	&"alarm": {"file": "alarm", "versions": 1, "db": -8.0, "spread": 0.0, "most": 1},
	&"victory": {"file": "victory", "versions": 1, "db": -7.0, "spread": 0.0, "most": 1},
	&"game_over": {"file": "game_over", "versions": 1, "db": -7.0, "spread": 0.0, "most": 1},
	&"menu_focus": {"file": "menu_focus", "versions": 1, "db": -8.0, "spread": 0.04, "most": 3},
	&"menu_confirm": {"file": "menu_confirm", "versions": 1, "db": -7.0, "spread": 0.02, "most": 3},
}
## After this many milliseconds only the echo of a sound is left, and a new one may take its voice.
const TAIL := 110
const MUSIC_DB := -5.0
## The ear gets used to what never stops: the same sound again and again steps back by up to this many
## decibels and is fully there again after a few seconds of silence.
const WEARY_DB := 4.0
const WEARY_STEP := 0.10
const WEARY_REST := 2200.0
const OPEN_HZ := 18000.0
const MUFFLED_HZ := 650.0
const BUS_NAMES := ["Master", "Musik", "Effekte"]
## Its own dice: how often a sound plays depends on the clock, and that must not change the fight.
var dice := RandomNumberGenerator.new()
var streams := {}
var voices: Array[AudioStreamPlayer] = []
var music: Array[AudioStreamPlayer] = []
var current_music := ""
var music_streams := {}
var music_index := 0
var music_tween: Tween
var flame_player: AudioStreamPlayer
var flame_until := 0.0
var sound_cooldowns := {}
var last_version := {}
var weary := {}
## 0 = quiet, 1 = the fight is on. Brings in the second layer of the combat music.
var tension := 0.0
var tension_shown := 0.0
## Behind the pause or upgrade screen the music sounds as if through a wall.
var muffled := false
var muffle: AudioEffectLowPassFilter
var muffle_shown := 0.0
var listener := Vector2.ZERO
var listener_set := false

func _ready() -> void:
	for track in ["menu", "combat", "boss"]: music_stream(track)
	for bus in ["Musik", "Effekte"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")
	_set_up_mix()
	load_settings()
	for key in SOUNDS:
		var options: Array[AudioStream] = []
		for path in files(key):
			var stream := load(path) as AudioStream
			if stream: options.append(stream)
		streams[key] = options
	for i in range(MAX_VOICES):
		var voice := AudioStreamPlayer.new()
		voice.bus = "Effekte"
		add_child(voice)
		voices.append(voice)
	for i in range(2):
		var voice := AudioStreamPlayer.new()
		voice.bus = "Musik"
		add_child(voice)
		music.append(voice)
	flame_player = AudioStreamPlayer.new()
	flame_player.bus = "Effekte"
	flame_player.volume_db = SOUNDS[&"flame"].db
	var flame_stream: AudioStreamOggVorbis = streams[&"flame"][0].duplicate()
	flame_stream.loop = true
	flame_player.stream = flame_stream
	add_child(flame_player)

static func files(id: StringName) -> Array[String]:
	var out: Array[String] = []
	var sound: Dictionary = SOUNDS[id]
	for i in int(sound.versions):
		out.append(SFX_ROOT + sound.file + ("_%d" % i if sound.versions > 1 else "") + ".ogg")
	return out

## Big bangs push the music down for a moment, and nothing ever clips.
func _set_up_mix() -> void:
	var bus := AudioServer.get_bus_index("Musik")
	muffle = AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = OPEN_HZ
	AudioServer.add_bus_effect(bus, muffle)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	var duck := AudioEffectCompressor.new()
	duck.sidechain = &"Effekte"
	duck.threshold = -11.0
	duck.ratio = 3.0
	duck.attack_us = 4000.0
	duck.release_ms = 320.0
	AudioServer.add_bus_effect(bus, duck)
	# The guns sit behind the music: less of the band where the ear hurts first, and many at once do not
	# pile up.
	var effects := AudioServer.get_bus_index("Effekte")
	var tone := AudioEffectEQ6.new()
	tone.set_band_gain_db(3, -1.0)
	tone.set_band_gain_db(4, -3.5)
	tone.set_band_gain_db(5, -4.5)
	AudioServer.add_bus_effect(effects, tone)
	var glue := AudioEffectCompressor.new()
	glue.threshold = -22.0
	glue.ratio = 2.6
	glue.attack_us = 12000.0
	glue.release_ms = 180.0
	glue.gain = 5.0
	AudioServer.add_bus_effect(effects, glue)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), limiter)

func stop_all() -> void:
	if music_tween and music_tween.is_valid(): music_tween.kill()
	for voice in voices: voice.stop()
	for voice in music: voice.stop()
	if flame_player: flame_player.stop()
	current_music = ""

func _exit_tree() -> void:
	stop_all()
	for voice in voices:
		voice.stop()
		voice.stream = null
	for voice in music:
		voice.stop()
		voice.stream = null
	if flame_player:
		flame_player.stop()
		flame_player.stream = null
	streams.clear()

func set_volume(bus: String, value: float, persist := true) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or bus not in BUS_NAMES: return
	var volume := clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, volume == 0.0)
	if persist: save_settings()

func get_volume(bus: String) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or AudioServer.is_bus_mute(index): return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))

func save_settings(path := SETTINGS_PATH) -> Error:
	var config := ConfigFile.new()
	config.load(path)
	for bus in BUS_NAMES: config.set_value("audio", bus, get_volume(bus))
	for old_key in ["master_volume", "music_volume", "sfx_volume"]:
		if config.has_section_key("audio", old_key): config.erase_section_key("audio", old_key)
	return config.save(path)

func load_settings(path := SETTINGS_PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK: return
	var legacy := {"Master": "master_volume", "Musik": "music_volume", "Effekte": "sfx_volume"}
	var defaults := {"Master": 0.85, "Musik": 0.75, "Effekte": 0.85}
	for bus in BUS_NAMES:
		set_volume(bus, float(config.get_value("audio", bus, config.get_value("audio", legacy[bus], defaults[bus]))), false)

func active_count(id: StringName) -> int:
	var count := 0
	for voice in voices:
		if voice.playing and voice.get_meta("sound_id", &"") == id: count += 1
	return count

func set_listener(position: Vector2) -> void:
	listener = position
	listener_set = true

func max_voices_for(id: StringName) -> int:
	return mini(int(SOUNDS[id].most), MAX_SAME) if SOUNDS.has(id) else MAX_SAME

## `pitch` replaces the random pitch when it is greater than zero.
func play(id: StringName, position := Vector2.INF, pitch := 0.0) -> bool:
	if not streams.has(id) or streams[id].is_empty(): return false
	var now := Time.get_ticks_msec()
	var sound: Dictionary = SOUNDS[id]
	if sound.has("gap") and now < int(sound_cooldowns.get(id, 0)): return false
	var voice := _free_voice(id, now)
	if voice == null: return false
	sound_cooldowns[id] = now + int(sound.get("gap", 0))
	voice.stream = _next_version(id)
	voice.set_meta("sound_id", id)
	voice.set_meta("since", now)
	voice.pitch_scale = pitch * dice.randf_range(0.98, 1.02) if pitch > 0.0 else 1.0 + dice.randf_range(-1.0, 1.0) * float(sound.spread)
	voice.volume_db = sound.db - _tire(id, now) * WEARY_DB
	if position.is_finite() and listener_set:
		voice.volume_db -= clampf(position.distance_to(listener) / 120.0, 0.0, 18.0)
	voice.play()
	return true

## 0 for a sound that was not heard for a while, up to 1 for one that keeps coming.
func _tire(id: StringName, now: int) -> float:
	var last: Array = weary.get(id, [0.0, now])
	var left: float = float(last[0]) * exp(-(now - int(last[1])) / WEARY_REST)
	weary[id] = [minf(left + WEARY_STEP, 1.0), now]
	return left


## A silent voice, or the oldest one of the same sound once only its echo is left.
func _free_voice(id: StringName, now: int) -> AudioStreamPlayer:
	var idle: AudioStreamPlayer = null
	var oldest: AudioStreamPlayer = null
	var count := 0
	for voice in voices:
		if not voice.playing:
			if idle == null: idle = voice
		elif voice.get_meta("sound_id", &"") == id:
			count += 1
			if oldest == null or voice.get_meta("since", 0) < oldest.get_meta("since", 0): oldest = voice
	if count < max_voices_for(id) and idle: return idle
	return oldest if oldest and now - int(oldest.get_meta("since", 0)) > TAIL else null

## Never the same recording twice in a row.
func _next_version(id: StringName) -> AudioStream:
	var options: Array = streams[id]
	var pick := dice.randi() % options.size()
	if options.size() > 1 and pick == int(last_version.get(id, -1)): pick = (pick + 1) % options.size()
	last_version[id] = pick
	return options[pick]

func flame_active() -> void:
	flame_until = Time.get_ticks_msec() / 1000.0 + 0.35
	if not flame_player.playing: flame_player.play()

func _process(delta: float) -> void:
	_mix_music(delta)
	if flame_player and flame_player.playing and Time.get_ticks_msec() / 1000.0 > flame_until:
		flame_player.stop()

func _mix_music(delta: float) -> void:
	if current_music != "combat": tension = 0.0
	# In quickly, out slowly: the music should not flutter with every enemy.
	var shown := move_toward(tension_shown, tension, delta * (0.7 if tension > tension_shown else 0.12))
	if shown != tension_shown:
		tension_shown = shown
		music_streams["combat"].set_sync_stream_volume(1, linear_to_db(maxf(sqrt(shown), 0.001)))
	var wall := move_toward(muffle_shown, 1.0 if muffled else 0.0, delta * 4.0)
	if wall != muffle_shown:
		muffle_shown = wall
		muffle.cutoff_hz = OPEN_HZ * pow(MUFFLED_HZ / OPEN_HZ, wall)
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Musik"), 0, wall > 0.0)

# Loaded once at the start; reading a track from disk mid-fight costs a visible hitch.
func music_stream(which: String) -> AudioStream:
	if not music_streams.has(which):
		var layers: Array[AudioStream] = []
		for layer in ([which, which + "_hot"] if which == "combat" else [which]):
			var path: String = MUSIC_ROOT + layer + ".ogg"
			if not ResourceLoader.exists(path): return null
			var stream := (load(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
			stream.loop = true
			layers.append(stream)
		if layers.size() == 1:
			music_streams[which] = layers[0]
		else:
			var both := AudioStreamSynchronized.new()
			both.stream_count = layers.size()
			for i in layers.size(): both.set_sync_stream(i, layers[i])
			both.set_sync_stream_volume(1, -60.0)
			music_streams[which] = both
	return music_streams[which]

func play_music(which: String) -> void:
	if which == current_music: return
	var stream := music_stream(which)
	if stream == null: return
	if music_tween and music_tween.is_valid(): music_tween.kill()
	var old := music[music_index]
	music_index = 1 - music_index
	var incoming := music[music_index]
	incoming.stop()
	incoming.stream = stream
	incoming.volume_db = -60.0
	incoming.play()
	current_music = which
	music_tween = create_tween().set_parallel(true)
	music_tween.tween_property(incoming, "volume_db", MUSIC_DB, 1.0)
	music_tween.tween_property(old, "volume_db", -60.0, 1.0)
	music_tween.chain().tween_callback(old.stop)
