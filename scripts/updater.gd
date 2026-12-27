extends CanvasLayer
class_name ReleaseUpdater

const API_URL := "https://api.github.com/repos/Strugglechen1337/Scrapforge/releases/latest"
## Files are only ever taken from here.
const FILES_URL := "https://github.com/Strugglechen1337/Scrapforge/releases/download/"
## How long the new version waits before it clears away what the update has left behind.
const TIDY_AFTER := 5.0
## The search at the start tries again: a handheld that just woke up has no network for a few seconds.
const SEARCHES := 4
const SEARCH_AGAIN := 15.0

## A build with this feature takes its updates from --update-server and starts them by itself, see
## tools/test_linux_update.sh. No release has it.
const TEST_BUILD := "update_test"

var api_url := API_URL
var files_url := FILES_URL
var download: UpdateDownload
## A release that was found while a run was going on.
var waiting := {}
## The release that is being fetched.
var loading := {}
var installing := false
var searches := 0
var bar: ForgeBar
var line: Label
var request: HTTPRequest
var manual := false
var overlay: Control
var previous_focus: Control

static func version_parts(value: String) -> Array:
	var version := value.trim_prefix("v")
	var bits := version.split(".")
	if bits.size() != 3: return []
	var result := []
	for part in bits:
		if part.is_empty() or not part.is_valid_int() or part.begins_with("-") or part.begins_with("+"): return []
		for character in part:
			if character < "0" or character > "9": return []
		result.append(int(part))
	return result

static func is_newer(candidate: String, current: String) -> bool:
	var a := version_parts(candidate)
	var b := version_parts(current)
	if a.is_empty() or b.is_empty(): return false
	for i in range(3):
		if a[i] != b[i]: return a[i] > b[i]
	return false

static func parse_release(body: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(body) != OK: return {}
	var data: Variant = parser.data
	if not data is Dictionary: return {}
	if not data.get("tag_name", "") is String or version_parts(data.get("tag_name", "")).is_empty(): return {}
	if not data.get("html_url", "") is String or not data.get("html_url", "").begins_with("https://github.com/"): return {}
	if not data.get("assets", []) is Array: return {}
	return {"tag_name": data.tag_name, "html_url": data.html_url, "body": str(data.get("body", "")), "assets": data.get("assets", [])}

static func asset_url(release: Dictionary, platform: String) -> String:
	if platform != "Android": return str(release.get("html_url", ""))
	for asset in release.get("assets", []):
		if asset is Dictionary and str(asset.get("name", "")).to_lower().ends_with(".apk"):
			var url := str(asset.get("browser_download_url", ""))
			if url.begins_with("https://github.com/"): return url
	return ""

func _ready() -> void:
	layer = 30
	get_viewport().size_changed.connect(_update_safe_layout)
	request = HTTPRequest.new()
	request.timeout = 12.0
	add_child(request)
	request.request_completed.connect(_completed)
	download = UpdateDownload.new()
	add_child(download)
	download.finished.connect(_downloaded)
	download.failed.connect(_download_failed)
	set_process(false)
	if OS.has_feature(TEST_BUILD):
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--update-server="):
				api_url = arg.trim_prefix("--update-server=") + "/latest.json"
				files_url = arg.trim_prefix("--update-server=")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fake-update="):
			var tag := arg.trim_prefix("--fake-update=")
			show_release({"tag_name":tag, "body":"Neue Bauteile, Verbesserungen und Fehlerkorrekturen.", "html_url":"https://github.com/Strugglechen1337/Scrapforge/releases/latest", "assets":[]})
			for shot_arg in OS.get_cmdline_user_args():
				if shot_arg.begins_with("--shot-dir="): capture(shot_arg.trim_prefix("--shot-dir="))
			return
	if DisplayServer.get_name() != "headless":
		get_tree().create_timer(TIDY_AFTER).timeout.connect(func():
			if download.stage == UpdateDownload.IDLE and not is_instance_valid(overlay): UpdateInstall.tidy(version()))
		check(false)

func _exit_tree() -> void:
	if is_instance_valid(request):
		request.cancel_request()

func capture(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	print("Update-Screenshot: ", get_viewport().get_texture().get_image().save_png(path.path_join("update-dialog.png")))
	get_tree().quit()

func check(is_manual := true) -> void:
	if request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		if is_manual: notice("Die Suche läuft bereits.")
		return
	manual = is_manual
	searches += 1
	var result := request.request(api_url, ["User-Agent: Scrapforge-Updater", "Accept: application/vnd.github+json"])
	if result != OK:
		if manual: notice("Update-Suche derzeit nicht möglich.")
		else: _search_later()

func _search_later() -> void:
	if searches < SEARCHES and is_inside_tree():
		get_tree().create_timer(SEARCH_AGAIN).timeout.connect(func():
			if not is_instance_valid(overlay) and waiting.is_empty(): check(false))

func _completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if manual: notice("Noch kein Release vorhanden." if code == 404 else "Update-Suche derzeit nicht möglich.")
		elif result != HTTPRequest.RESULT_SUCCESS: _search_later()
		return
	var release := parse_release(body.get_string_from_utf8())
	if release.is_empty():
		if manual: notice("Release-Antwort konnte nicht gelesen werden.")
		return
	if is_newer(release.tag_name, version()):
		# Nobody wants a window in the middle of a swarm.
		if not manual and _busy():
			waiting = release
			set_process(true)
		else: show_release(release)
	elif manual: notice("Du verwendest die aktuelle Version.")

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))

func _busy() -> bool:
	var game := get_parent()
	return game != null and "mode" in game and game.mode != "menu"

func _process(_delta: float) -> void:
	if not waiting.is_empty():
		if _busy(): return
		var release := waiting
		waiting = {}
		set_process(false)
		show_release(release)
		return
	if not is_instance_valid(bar) or download.stage == UpdateDownload.IDLE: return
	bar.value = float(download.received()) / maxf(1.0, download.whole)
	line.text = progress_text(download.received(), download.whole, download.speed, download.seconds_left(), download.stage == UpdateDownload.WAITING)

static func progress_text(done: int, whole: int, speed: float, seconds: int, stalled: bool) -> String:
	var text := "%d von %d MB" % [done / 1048576, ceili(whole / 1048576.0)]
	if stalled: return text + "  ·  Verbindung wird neu aufgebaut"
	if speed > 1000.0: text += "  ·  %s MB/s" % ("%.1f" % (speed / 1048576.0)).replace(".", ",")
	if seconds >= 0: text += "  ·  noch %s" % ("%d s" % seconds if seconds < 90 else "%d min" % ceili(seconds / 60.0))
	return text

## The notes of a release are Markdown for the web page. Here only their first sentences are of use.
static func plain_notes(source: String, most := 420) -> String:
	var kept: PackedStringArray = []
	var link_re := RegEx.create_from_string("\\[([^\\]]+)\\]\\([^)]*\\)")
	for raw in source.replace("\r", "").split("\n"):
		var text := raw.strip_edges()
		var skip := text.is_empty() or text.begins_with("#") or text.begins_with("!") or text.begins_with("|") or text.begins_with(">") or text.begins_with("<")
		if skip:
			if not kept.is_empty() and not text.is_empty(): break
			continue
		if text.begins_with("- ") or text.begins_with("* "): text = "•  " + text.substr(2)
		kept.append(link_re.sub(text.replace("**", "").replace("`", ""), "$1", true))
	var notes := "\n".join(kept)
	if notes.length() > most: notes = notes.substr(0, notes.rfind(" ", most)) + " ..."
	return notes

func make_panel() -> VBoxContainer:
	if not is_instance_valid(overlay): previous_focus = get_viewport().gui_get_focus_owner()
	if is_instance_valid(overlay): overlay.queue_free()
	overlay = Control.new()
	overlay.theme = ScrapUI.get_theme()
	add_child(overlay)
	_update_safe_layout()
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.03, 0.055, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	var style := ScrapUI.make_chamfer_style(Color(0.055, 0.08, 0.125, 0.96), ScrapUI.CYAN, 2, 12, 6, Color(0.2, 0.96, 1.0, 0.28), 12)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(580, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	return box

func _update_safe_layout() -> void:
	if is_instance_valid(overlay): ScrapUI.apply_safe_layout(overlay)

func label(text: String, font_size: int, color: Color = Color("e8f2fa")) -> Label:
	var result := Label.new()
	result.text = text
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.custom_minimum_size.x = 510
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result

func add_button(box: VBoxContainer, title: String, action: Callable, accent: Color = ScrapUI.ORANGE) -> Button:
	var button := Button.new()
	button.text = title
	ScrapUI.style_button(button, accent, Vector2(0, 52))
	button.add_theme_font_size_override("font_size", 20)
	box.add_child(button)
	button.pressed.connect(func():
		var parent_game := get_parent()
		if parent_game and parent_game.has_signal("ui_confirmed"):
			parent_game.emit_signal("ui_confirmed", button)
		action.call()
	)
	return button

func show_release(release: Dictionary) -> void:
	var box := make_panel()
	var badge := label("SYSTEM-UPDATE  //  NEUE VERSION", 14, ScrapUI.ORANGE)
	box.add_child(badge)
	box.add_child(label("Update verfügbar: " + str(release.tag_name), 28, ScrapUI.CYAN))
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(1.0, 0.48, 0.10, 0.65)
	box.add_child(sep)
	box.add_child(label("WAS IST NEU?", 18, ScrapUI.ORANGE))
	var notes := plain_notes(str(release.get("body", "")))
	if notes.is_empty(): notes = "Weitere Informationen auf der Release-Seite."
	box.add_child(label(notes, 18))
	var asset := own_asset(release)
	var first: Button
	if not asset.is_empty():
		first = add_button(box, "Jetzt aktualisieren  ·  %d MB" % ceili(int(asset.size) / 1048576.0), load_release.bind(release))
		box.add_child(label("Dein Spielstand bleibt erhalten." if OS.get_name() != "Android" else "Dein Spielstand bleibt erhalten. Android fragt am Ende einmal nach.", 15, ScrapUI.TEXT_MUTED))
	else:
		first = add_button(box, "Herunterladen", in_browser.bind(release))
	add_button(box, "Später", close, ScrapUI.CYAN)
	first.grab_focus()
	if OS.has_feature(TEST_BUILD) and not asset.is_empty(): load_release.call_deferred(release)

## The file the game can fetch and install by itself, empty if that is not possible here.
func own_asset(release: Dictionary) -> Dictionary:
	if not UpdateInstall.possible(): return {}
	var asset := UpdateInstall.asset_for(release, OS.get_name())
	return asset if usable(asset, files_url) else {}

static func usable(asset: Dictionary, from: String) -> bool:
	return str(asset.get("browser_download_url", "")).begins_with(from) and int(asset.get("size", 0)) > 0 and not UpdateDownload.hash_of(asset).is_empty()

func in_browser(release: Dictionary) -> void:
	var url := asset_url(release, OS.get_name())
	if not url.is_empty(): OS.shell_open(url)
	else: notice("Keine APK für dieses Release verfügbar.")

func load_release(release: Dictionary) -> void:
	loading = release
	var asset := own_asset(release)
	var box := make_panel()
	box.add_child(label("UPDATE AUF " + str(release.tag_name).to_upper(), 28, ScrapUI.CYAN))
	bar = ForgeBar.new(ScrapUI.ORANGE, Vector2(510, 22), 12)
	bar.max_value = 1.0
	bar.trail = false
	box.add_child(bar)
	line = label("Verbindung wird aufgebaut", 18)
	box.add_child(line)
	add_button(box, "Abbrechen", close, ScrapUI.CYAN).grab_focus()
	set_process(true)
	download.start(str(release.tag_name), asset, int(asset.size) * (1 if OS.get_name() == "Android" else 3))

func _download_failed(reason: String) -> void:
	set_process(false)
	var box := make_panel()
	box.add_child(label("DAS UPDATE HAT NICHT GEKLAPPT", 24, ScrapUI.ORANGE))
	box.add_child(label(reason + " Was schon geladen ist, bleibt für den nächsten Versuch liegen." if download.done > 0 and FileAccess.file_exists(download.path) else reason, 18))
	add_button(box, "Nochmal versuchen", load_release.bind(loading)).grab_focus()
	add_button(box, "Im Browser laden", in_browser.bind(loading), ScrapUI.CYAN)
	add_button(box, "Später", close, ScrapUI.CYAN)

func _downloaded(path: String) -> void:
	set_process(false)
	if OS.get_name() == "Android":
		_ask_android(path)
		return
	var box := make_panel()
	box.add_child(label("UPDATE WIRD ENTPACKT", 28, ScrapUI.CYAN))
	box.add_child(label("Gleich startet das Spiel mit der neuen Version neu.", 18))
	installing = true
	var install := UpdateInstall.new()
	add_child(install)
	install.unpacked.connect(func(program: String):
		installing = false
		install.queue_free()
		if program.is_empty() or not UpdateInstall.hand_over(program):
			_download_failed("Die neue Version lässt sich nicht starten.")
			return
		get_tree().quit())
	install.unpack(path)

func _ask_android(path: String) -> void:
	var box := make_panel()
	box.add_child(label("UPDATE IST BEREIT", 28, ScrapUI.CYAN))
	box.add_child(label("Tippe im Fenster von Android auf „Aktualisieren“. Beim ersten Mal fragt Android, ob Scrapforge Apps installieren darf: einmal erlauben, dann hier auf „Installieren“ tippen.", 18))
	add_button(box, "Installieren", func():
		if not UpdateInstall.open_installer(path): _download_failed("Der Installer von Android lässt sich nicht öffnen.")
	).grab_focus()
	add_button(box, "Später", close, ScrapUI.CYAN)
	if not UpdateInstall.open_installer(path): _download_failed("Der Installer von Android lässt sich nicht öffnen.")

func notice(message: String) -> void:
	var box := make_panel()
	box.add_child(label(message, 22))
	var button := add_button(box, "OK", close)
	button.grab_focus()

## Back on a phone. Nothing stops the exchange of the program once it has begun.
func go_back() -> void:
	if not installing: close()

func close() -> void:
	set_process(not waiting.is_empty())
	if download: download.stop()
	if is_instance_valid(overlay): overlay.queue_free()
	overlay = null
	if is_instance_valid(previous_focus): previous_focus.call_deferred("grab_focus")
