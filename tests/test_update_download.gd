extends SceneTree
## Plays downloads through against a small server in this very process, then the exchange of the program files.

const SIZE := 700000
const PIECE := 200000

var server := TCPServer.new()
var clients: Array[StreamPeerTCP] = []
var asked: Array[String] = []
var content := PackedByteArray()
## What the server does wrong with the next requests: "error", "drop", "short".
var trouble: Array[String] = []
var result := ""


func _initialize() -> void:
	call_deferred("run")


func _process(_delta: float) -> bool:
	while server.is_connection_available():
		clients.append(server.take_connection())
	for client in clients.duplicate():
		client.poll()
		if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			clients.erase(client)
		elif client.get_available_bytes() > 0:
			_answer(client, client.get_utf8_string(client.get_available_bytes()))
	return false


func _answer(client: StreamPeerTCP, text: String) -> void:
	var path := text.get_slice(" ", 1)
	var ranges := text.get_slice("Range: bytes=", 1).get_slice("\r\n", 0).split("-")
	asked.append("%s %s" % [path, "-".join(ranges)])
	if path == "/moved":
		client.put_data("HTTP/1.1 302 Found\r\nLocation: /file\r\nContent-Length: 0\r\n\r\n".to_utf8_buffer())
		return
	var wrong: String = trouble.pop_front() if not trouble.is_empty() else ""
	if wrong == "error":
		client.put_data("HTTP/1.1 503 Busy\r\nContent-Length: 0\r\n\r\n".to_utf8_buffer())
		return
	if wrong == "full200":
		client.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\n\r\n" % content.size()).to_utf8_buffer())
		client.put_data(content)
		return
	var part := content.slice(int(ranges[0]), int(ranges[1]) + 1)
	client.put_data(("HTTP/1.1 206 Partial Content\r\nContent-Length: %d\r\nContent-Range: bytes %s-%s/%d\r\n\r\n" % [part.size(), ranges[0], ranges[1], content.size()]).to_utf8_buffer())
	if wrong == "drop":
		client.put_data(part.slice(0, 1000))
		client.disconnect_from_host()
		clients.erase(client)
		return
	client.put_data(part)


func fetch(download: UpdateDownload, tag: String, asset: Dictionary, stop_after := -1) -> String:
	result = ""
	asked.clear()
	download.start(tag, asset)
	var until := Time.get_ticks_msec() + 20000
	while result.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
		if stop_after >= 0 and download.done >= stop_after:
			download.stop()
			return "stopped"
	return result


func run() -> void:
	assert(server.listen(0, "127.0.0.1") == OK)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	content.resize(SIZE)
	for i in SIZE / 4:
		content.encode_u32(i * 4, random.randi())
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	sum.update(content)
	var digest := "sha256:" + sum.finish().hex_encode()
	var asset := {"name": "Scrapforge-windows-x86_64.zip", "size": SIZE, "digest": digest, "browser_download_url": "http://127.0.0.1:%d/moved" % server.get_local_port()}
	UpdateDownload.clear()
	var download := UpdateDownload.new()
	download.piece = PIECE
	root.add_child(download)
	download.finished.connect(func(path: String): result = path)
	download.failed.connect(func(reason: String): result = "failed: " + reason)

	# In pieces, across the redirect GitHub answers with.
	var path: String = await fetch(download, "v9.0.0", asset)
	assert(path == UpdateDownload.local_path("v9.0.0", asset), path)
	assert(FileAccess.get_file_as_bytes(path) == content)
	assert(asked.count("/moved 0-199999") == 1 and asked.has("/file 600000-699999"), str(asked))
	# Complete already: only checked, not fetched again.
	assert(await fetch(download, "v9.0.0", asset) == path and asked.is_empty())
	# Another version clears the old one away.
	assert(await fetch(download, "v9.1.0", asset, PIECE) == "stopped")
	assert(not FileAccess.file_exists(path))
	var part := FileAccess.open(UpdateDownload.local_path("v9.1.0", asset), FileAccess.READ).get_length()
	assert(part >= PIECE and part < SIZE)
	# Picks up where it stopped.
	path = await fetch(download, "v9.1.0", asset)
	assert(FileAccess.get_file_as_bytes(path) == content and not asked.has("/file 0-199999"), str(asked))
	# A server that stumbles costs time, not the update.
	trouble = ["error", "drop"]
	path = await fetch(download, "v9.2.0", asset)
	assert(path.ends_with(".zip") and FileAccess.get_file_as_bytes(path) == content, path)
	# A proxy or server returning 200 OK with the full file at offset 0 still works.
	trouble = ["full200"]
	path = await fetch(download, "v9.2.1", asset)
	assert(path.ends_with(".zip") and FileAccess.get_file_as_bytes(path) == content, path)
	# A file that does not match is never handed on and not kept either.
	var wrong := asset.duplicate()
	wrong.digest = "sha256:" + "0".repeat(64)
	assert((await fetch(download, "v9.3.0", wrong)).begins_with("failed: "))
	assert(not FileAccess.file_exists(UpdateDownload.local_path("v9.3.0", wrong)))
	# No room: said before the first byte.
	result = ""
	asked.clear()
	download.start("v9.4.0", asset, 1 << 60)
	assert(result.contains("MB freier Speicher") and asked.is_empty(), result)

	assert(UpdateDownload.hash_of({"digest": digest}).length() == 64)
	for bad in [{}, {"digest": null}, {"digest": "md5:abc"}, {"digest": "sha256:12"}, {"digest": "sha256:" + "z".repeat(64)}]:
		assert(UpdateDownload.hash_of(bad).is_empty())
	assert(UpdateDownload.local_path("v1.0.0", {"name": "../../evil.zip"}) == "user://update/v1.0.0-evil.zip")
	check_exchange()
	await check_running()
	UpdateDownload.clear()
	assert(not DirAccess.dir_exists_absolute(UpdateDownload.DIR))
	server.stop()
	download.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.5).timeout
	print("Update-Download-Tests bestanden")
	quit()


func put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "-"


## The exchange has to wait for a program that still runs, and the new one has to be allowed to run.
func check_running() -> void:
	var windows := OS.get_name() == "Windows"
	var base := ProjectSettings.globalize_path(UpdateDownload.DIR).path_join("lauf")
	DirAccess.make_dir_recursive_absolute(base)
	var system := OS.get_environment("SystemRoot").path_join("System32/PING.EXE") if windows else "/bin/sleep"
	var old := base.path_join("spiel.exe" if windows else "spiel.x86_64")
	var fresh := base.path_join("neu.exe" if windows else "neu.x86_64")
	for place in [old, fresh]:
		assert(DirAccess.copy_absolute(system, place) == OK)
		put(UpdateInstall.pack_of(place), place)
	if not windows:
		FileAccess.set_unix_permissions(old, 0x1ED)
	var wait: PackedStringArray = ["-n", "60", "127.0.0.1"] if windows else ["60"]
	var process := OS.create_process(old, wait)
	assert(process > 0)
	await create_timer(0.5).timeout
	assert(OS.is_process_running(process) and not UpdateInstall.unlocked(old))
	OS.kill(process)
	for i in 40:
		if UpdateInstall.unlocked(old): break
		await create_timer(0.1).timeout
	assert(UpdateInstall.unlocked(old))
	assert(UpdateInstall.replace(fresh, old) and read(UpdateInstall.pack_of(old)) == fresh)
	process = OS.create_process(old, wait)
	await create_timer(0.3).timeout
	assert(process > 0 and OS.is_process_running(process), "the new program does not start")
	OS.kill(process)
	await create_timer(0.5).timeout
	for file in DirAccess.get_files_at(base):
		DirAccess.remove_absolute(base.path_join(file))
	DirAccess.remove_absolute(base)


func check_exchange() -> void:
	var base := ProjectSettings.globalize_path(UpdateDownload.DIR)
	var zip_path := base.path_join("neu.zip")
	DirAccess.make_dir_recursive_absolute(base)
	var zip := ZIPPacker.new()
	zip.open(zip_path)
	for entry in [["../Scrapforge.exe", "new program"], ["Scrapforge.pck", "new pack"], ["readme.txt", "no"]]:
		zip.start_file(entry[0])
		zip.write_file(entry[1].to_utf8_buffer())
		zip.close_file()
	zip.close()
	var folder := base.path_join(UpdateInstall.NEW)
	var program := UpdateInstall.unpack_to(zip_path, folder, "Windows")
	assert(program == folder.path_join("Scrapforge.exe") and read(program) == "new program")
	assert(not FileAccess.file_exists(base.path_join("Scrapforge.exe")) and not FileAccess.file_exists(folder.path_join("readme.txt")))
	assert(UpdateInstall.unpack_to(zip_path, folder, "Linux").is_empty())
	var linux_zip := base.path_join("linux.zip")
	zip.open(linux_zip)
	for entry in ["Scrapforge.x86_64", "Scrapforge.pck"]:
		zip.start_file(entry)
		zip.write_file(entry.to_utf8_buffer())
		zip.close_file()
	zip.close()
	var linux := UpdateInstall.unpack_to(linux_zip, base.path_join("linux"), "Linux")
	assert(linux.ends_with("linux/Scrapforge.x86_64") and read(UpdateInstall.pack_of(linux)) == "Scrapforge.pck")
	if OS.get_name() == "Linux":
		assert(FileAccess.get_unix_permissions(linux) == 0x1ED, "the new program may not run")
	assert(UpdateInstall.unpack_to(base.path_join("nothing.zip"), folder, "Windows").is_empty())

	var game := base.path_join("spiel")
	var old := game.path_join("Mein Spiel.exe")
	put(old, "old program")
	put(game.path_join("Mein Spiel.pck"), "old pack")
	assert(UpdateInstall.replace(program, old))
	assert(read(old) == "new program" and read(game.path_join("Mein Spiel.pck")) == "new pack")
	assert(read(old + ".alt") == "old program" and not FileAccess.file_exists(old + ".neu"))
	# Half of the new version is missing: the old one stays as it is.
	put(old, "old program")
	DirAccess.remove_absolute(UpdateInstall.pack_of(program))
	assert(not UpdateInstall.replace(program, old))
	assert(read(old) == "old program" and read(game.path_join("Mein Spiel.pck")) == "new pack")
	assert(DirAccess.get_files_at(game).size() == 4, str(DirAccess.get_files_at(game)))
	# The program cannot be moved away because a folder is in its place: the pack comes back as well.
	put(UpdateInstall.pack_of(program), "newer pack")
	DirAccess.make_dir_recursive_absolute(old + ".alt2")
	DirAccess.remove_absolute(old + ".alt")
	DirAccess.make_dir_recursive_absolute((old + ".alt").path_join("full"))
	assert(not UpdateInstall.replace(program, old))
	assert(read(old) == "old program" and read(game.path_join("Mein Spiel.pck")) == "new pack")
	for path in [(old + ".alt").path_join("full"), old + ".alt", old + ".alt2"]:
		DirAccess.remove_absolute(path)
