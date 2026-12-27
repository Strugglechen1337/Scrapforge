class_name UpdateDownload
extends Node
## Fetches one file of a release in pieces, picks up where it stopped and checks it against the SHA-256 that
## GitHub states for it. Nothing is handed on that does not match.

signal finished(path: String)
signal failed(reason: String)

const DIR := "user://update"
const PIECE := 16 * 1024 * 1024
const HASH_STEP := 6 * 1024 * 1024
const TRIES := 5
## Seconds without a single new byte until a piece is fetched again.
const PATIENCE := 20.0

enum { IDLE, CHECKING, LOADING, WAITING }

var stage := IDLE
var url := ""
var whole := 0
var path := ""
var done := 0
## Bytes per second, smoothed.
var speed := 0.0
var piece := PIECE

var _want := ""
var _sum := HashingContext.new()
var _file: FileAccess
var _hashed := 0
var _tries := 0
var _still := 0.0
var _seen := 0
var _pause := 0.0
var _request: HTTPRequest


func _init() -> void:
	name = "UpdateDownload"
	set_process(false)


func _ready() -> void:
	_request = HTTPRequest.new()
	# A thread of its own: the download must not depend on the frame rate.
	_request.use_threads = DisplayServer.get_name() != "headless"
	_request.download_chunk_size = 256 * 1024
	_request.accept_gzip = false
	add_child(_request)
	_request.request_completed.connect(_piece_done)


## The hash of an asset as GitHub names it, empty if there is none to rely on.
static func hash_of(asset: Dictionary) -> String:
	var digest := str(asset.get("digest", "")).to_lower()
	var sum := digest.trim_prefix("sha256:")
	return sum if digest.begins_with("sha256:") and sum.length() == 64 and sum.is_valid_hex_number() else ""


static func local_path(tag: String, asset: Dictionary) -> String:
	return DIR.path_join("%s-%s" % [tag, str(asset.get("name", "")).get_file()])


## Removes everything from earlier updates except `keep`.
static func clear(keep := "") -> void:
	var dir := DirAccess.open(DIR)
	if dir == null:
		return
	for file in dir.get_files():
		if keep.is_empty() or not file.begins_with(keep.get_file()):
			dir.remove(file)
	for sub in dir.get_directories():
		var inner := DirAccess.open(DIR.path_join(sub))
		if inner:
			for file in inner.get_files():
				inner.remove(file)
		dir.remove(sub)
	if keep.is_empty():
		DirAccess.remove_absolute(DIR)


## `spare` is the room the installation needs on top.
func start(tag: String, asset: Dictionary, spare := 0) -> void:
	url = str(asset.browser_download_url)
	whole = int(asset.size)
	_want = hash_of(asset)
	path = local_path(tag, asset)
	DirAccess.make_dir_recursive_absolute(DIR)
	clear(path)
	var dir := DirAccess.open(DIR)
	if dir == null:
		_fail("Der Speicher lässt sich nicht beschreiben.")
		return
	_sum = HashingContext.new()
	_sum.start(HashingContext.HASH_SHA256)
	done = 0
	_hashed = 0
	_tries = 0
	speed = 0.0
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE_READ
	_file = FileAccess.open(path, mode)
	if _file and _file.get_length() > whole:
		_file = FileAccess.open(path, FileAccess.WRITE_READ)
	if _file == null:
		_fail("Der Speicher lässt sich nicht beschreiben.")
		return
	done = _file.get_length()
	var room := dir.get_space_left()
	var need := whole - done + PIECE + spare
	if room > 0 and room < need:
		_fail("Es fehlen noch %d MB freier Speicher." % ceili((need - room) / 1048576.0))
		return
	stage = CHECKING
	set_process(true)


## Stops, but keeps what is there for the next time.
func stop() -> void:
	stage = IDLE
	set_process(false)
	_request.cancel_request()
	_file = null


func _exit_tree() -> void:
	if is_instance_valid(_request):
		stop()


func seconds_left() -> int:
	return ceili((whole - received()) / speed) if speed > 1000.0 else -1


## Everything received so far, the piece on its way included.
func received() -> int:
	return mini(whole, done + (_request.get_downloaded_bytes() if stage == LOADING else 0))


func _process(delta: float) -> void:
	match stage:
		CHECKING:
			_check_step()
		LOADING:
			var now := received()
			speed = lerpf(speed, maxf(0.0, now - _seen) / maxf(delta, 0.001), 1.0 - exp(-delta * 0.8))
			_still = 0.0 if now > _seen else _still + delta
			_seen = now
			if _still > PATIENCE:
				_request.cancel_request()
				_again("Keine Verbindung.")
		WAITING:
			_pause -= delta
			if _pause <= 0.0:
				_next_piece()


## What an earlier try has left counts towards the hash as well.
func _check_step() -> void:
	if _hashed < done:
		_file.seek(_hashed)
		var block := _file.get_buffer(mini(HASH_STEP, done - _hashed))
		if block.is_empty():
			_start_over("Die Datei lässt sich nicht lesen.")
			return
		_sum.update(block)
		_hashed += block.size()
		return
	if done < whole:
		_next_piece()
		return
	stage = IDLE
	set_process(false)
	_file = null
	if _sum.finish().hex_encode() != _want:
		_start_over("Die Datei ist beschädigt angekommen.")
		return
	finished.emit(path)


func _next_piece() -> void:
	_seen = done
	_still = 0.0
	_request.download_file = path + ".teil"
	var last := mini(done + piece, whole) - 1
	stage = LOADING
	if _request.request(url, ["User-Agent: Scrapforge-Updater", "Accept: application/octet-stream", "Range: bytes=%d-%d" % [done, last]]) != OK:
		_again("Keine Verbindung.")


func _piece_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if stage != LOADING:
		return
	var want := mini(piece, whole - done)
	var ok_full := result == HTTPRequest.RESULT_SUCCESS and code == 200 and done == 0
	var ok_part := result == HTTPRequest.RESULT_SUCCESS and code == 206
	var block := FileAccess.get_file_as_bytes(path + ".teil") if (ok_part or ok_full) else PackedByteArray()
	DirAccess.remove_absolute(path + ".teil")
	var valid_size := block.size() == want if ok_part else (ok_full and block.size() == whole)
	if not valid_size:
		_again("Keine Verbindung." if result != HTTPRequest.RESULT_SUCCESS else "GitHub antwortet mit Fehler %d." % code)
		return
	_file.seek(done)
	_file.store_buffer(block)
	_file.flush()
	if _file.get_error() != OK:
		_fail("Der Speicher ist voll.")
		return
	_sum.update(block)
	done += block.size()
	_hashed = done
	_tries = 0
	stage = CHECKING


func _again(reason: String) -> void:
	_tries += 1
	if _tries >= TRIES:
		_fail(reason)
		return
	speed = 0.0
	_pause = 1.5 * _tries
	stage = WAITING


func _start_over(reason: String) -> void:
	_file = null
	DirAccess.remove_absolute(path)
	_fail(reason)


func _fail(reason: String) -> void:
	stop()
	failed.emit(reason)
