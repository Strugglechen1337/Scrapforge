class_name UpdateInstall
extends Node
## Puts a downloaded release in the place of the running game.
##
## Android: the system installer does it, the player confirms once. Windows and Linux: a running program cannot
## be overwritten. So the new version is unpacked next to the save game and started with --apply-update. It waits
## until the old one has closed, copies itself over it and starts it from there. The old files stay until the new
## ones are complete, a failure in between puts them back.

const NEW := "neu"
const FILES := {"Windows": "windows-x86_64.zip", "Linux": "linux-x86_64.zip", "Android": ".apk"}
const PACKAGE := "org.scrapforge.game"
const PROGRAM := {"Windows": "exe", "Linux": "x86_64"}
## Seconds the old game gets to close.
const PATIENCE := 30.0

signal unpacked(program: String)

var _thread: Thread


## The file of the release that belongs to this system.
static func asset_for(release: Dictionary, platform: String) -> Dictionary:
	if not FILES.has(platform):
		return {}
	for asset in release.get("assets", []):
		if asset is Dictionary and str(asset.get("name", "")).to_lower().ends_with(FILES[platform]):
			return asset
	return {}


## Whether the game can replace itself here. Not from the editor and not from a folder it may not write to.
static func possible() -> bool:
	if OS.has_feature("editor"):
		return false
	match OS.get_name():
		"Android":
			# A copy under another name, such as a test build, would only get a second app next to it.
			return OS.get_user_data_dir().contains(PACKAGE)
		"Windows", "Linux":
			return Engine.get_architecture_name() == "x86_64" and FileAccess.file_exists(pack_of(OS.get_executable_path())) and _writable(OS.get_executable_path().get_base_dir())
	return false


static func _writable(folder: String) -> bool:
	var probe := folder.path_join(".scrapforge-probe")
	var file := FileAccess.open(probe, FileAccess.WRITE)
	if file == null:
		return false
	file = null
	return DirAccess.remove_absolute(probe) == OK


static func pack_of(program: String) -> String:
	return program.get_basename() + ".pck"


## Opens the installer of the system. The game is closed by it once the player agrees.
static func open_installer(path: String) -> bool:
	return OS.shell_open(ProjectSettings.globalize_path(path)) == OK


# ---------------------------------------------------------------- the old version

func unpack(path: String) -> void:
	_thread = Thread.new()
	_thread.start(_unpack.bind(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(UpdateDownload.DIR.path_join(NEW)), OS.get_name()))


func _unpack(zip_path: String, folder: String, platform: String) -> void:
	var program := unpack_to(zip_path, folder, platform)
	(func(): unpacked.emit(program)).call_deferred()


## Returns the program that was in the archive, or nothing if the archive is not what it should be.
static func unpack_to(zip_path: String, folder: String, platform: String) -> String:
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return ""
	DirAccess.make_dir_recursive_absolute(folder)
	var program := ""
	var pack := ""
	for entry in zip.get_files():
		var kind := entry.get_extension()
		# Only the two files the game consists of, and never outside of the folder.
		if entry.ends_with("/") or not kind in [PROGRAM.get(platform, ""), "pck"]:
			continue
		var to := folder.path_join(entry.get_file())
		var data := zip.read_file(entry)
		var file := FileAccess.open(to, FileAccess.WRITE)
		if data.is_empty() or file == null or not file.store_buffer(data):
			zip.close()
			return ""
		file = null
		if kind == "pck":
			pack = to
		else:
			program = to
	zip.close()
	if program.is_empty() or pack != pack_of(program):
		return ""
	if platform == "Linux":
		FileAccess.set_unix_permissions(program, 0x1ED) # rwxr-xr-x
	return program


## Starts the new version, which takes over from here. The caller closes the game afterwards.
static func hand_over(program: String) -> bool:
	return OS.create_process(program, ["--windowed", "--resolution", "720x450", "--", "--apply-update=" + OS.get_executable_path()]) > 0


# ---------------------------------------------------------------- the new version

## The program this process shall replace, if it was started for that.
static func target() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--apply-update="):
			return arg.trim_prefix("--apply-update=")
	return ""


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


func apply(program: String) -> void:
	var picture := ColorRect.new()
	picture.color = Color("0d131c")
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(picture)
	var line := Label.new()
	line.theme = ScrapUI.get_theme()
	line.text = "UPDATE WIRD INSTALLIERT ..."
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 44)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	layer.add_child(line)
	for i in 3:
		await get_tree().process_frame
	var waited := 0.0
	while not unlocked(program) and waited < PATIENCE:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	var ok := waited < PATIENCE and replace(OS.get_executable_path(), program)
	if not ok:
		line.text = "Das Update hat nicht geklappt. Deine bisherige Version startet wieder."
		await get_tree().create_timer(3.5).timeout
	OS.create_process(program, [])
	get_tree().quit(0 if ok else 1)


## A running program cannot be opened for writing, neither on Windows nor on Linux.
static func unlocked(program: String) -> bool:
	if not FileAccess.file_exists(program):
		return true
	return FileAccess.open(program, FileAccess.READ_WRITE) != null


## Puts program and pack at `from` in the place of those at `to`. All or nothing.
static func replace(from: String, to: String) -> bool:
	var pairs := [[pack_of(from), pack_of(to)], [from, to]]
	for pair: Array in pairs:
		if DirAccess.copy_absolute(pair[0], pair[1] + ".neu") != OK or _length(pair[0]) != _length(pair[1] + ".neu"):
			for other: Array in pairs:
				DirAccess.remove_absolute(other[1] + ".neu")
			return false
	if OS.get_name() == "Linux":
		FileAccess.set_unix_permissions(to + ".neu", 0x1ED)
	var moved: Array[String] = []
	for pair: Array in pairs:
		var place: String = pair[1]
		if FileAccess.file_exists(place + ".alt"):
			DirAccess.remove_absolute(place + ".alt")
		if FileAccess.file_exists(place) and DirAccess.rename_absolute(place, place + ".alt") != OK:
			_put_back(moved, pairs)
			return false
		moved.append(place)
		if DirAccess.rename_absolute(place + ".neu", place) != OK:
			_put_back(moved, pairs)
			return false
	return true


static func _put_back(moved: Array[String], pairs: Array) -> void:
	for place in moved:
		if FileAccess.file_exists(place + ".alt"):
			DirAccess.remove_absolute(place)
			DirAccess.rename_absolute(place + ".alt", place)
	for pair: Array in pairs:
		DirAccess.remove_absolute(pair[1] + ".neu")


static func _length(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file else -1


## Removes what an update has left behind, once it is no longer needed.
static func tidy(current: String) -> void:
	if not OS.has_feature("editor") and PROGRAM.has(OS.get_name()):
		var program := OS.get_executable_path()
		for place: String in [program, pack_of(program)]:
			if FileAccess.file_exists(place + ".alt"):
				DirAccess.remove_absolute(place + ".alt")
	if not DirAccess.dir_exists_absolute(UpdateDownload.DIR):
		return
	# A download that is newer than this version is still wanted.
	for file in DirAccess.get_files_at(UpdateDownload.DIR):
		if ReleaseUpdater.is_newer(file.get_slice("-", 0), current):
			return
	UpdateDownload.clear()
