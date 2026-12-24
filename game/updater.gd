extends Node
# Mimic: Night Shift auto-updater.
#
# How it works (plain version):
#   1. At startup, quietly ask GitHub "is there a newer release?" in the
#      background. The game never waits for this: if the player is offline,
#      slow, or GitHub is down, the game just starts as normal.
#   2. If a newer version exists, the main menu asks first
#      ("Update now / Later"). Nothing downloads until the player says yes.
#   3. The chosen download (Windows or Linux zip) plus SHA256SUMS.txt are
#      fetched from the public GitHub Release. There is NO token in the game.
#   4. The zip's SHA-256 must match SHA256SUMS.txt exactly, or the download
#      is thrown away and the old version stays.
#   5. The new files are unpacked into a staging folder next to the game.
#      A tiny helper script (mns_update_helper.sh / .bat) is copied alongside
#      and started detached. It waits for this game process to exit, then
#      swaps the staged files in - backing up the old ones first and putting
#      them back if anything fails. The game then quits so the helper can run
#      (a running .exe cannot be overwritten on Windows, including Proton).
#   6. Saves are never touched: they live in user://save.cfg, updates only
#      replace files in the game's own folder, and the "dismissed version"
#      note lives in a separate user://updater.cfg.
#
# Test hooks (used by tools/update_test.gd and CI only):
#   - test_mode: bypass the "running in the editor" guard and allow pointing
#     api_url / install_dir at a local fake release server / temp folder.
#   - env MIMIC_NIGHT_SHIFT_AUTOUPDATE_TEST=1: on an exported build, download
#     and stage an update automatically (CI end-to-end test; the checksum is
#     still verified exactly like a normal update).

signal update_available(info: Dictionary)
signal status_changed(text: String)
signal progress_changed(fraction: float, downloaded: int, total: int)
signal ready_to_restart
signal failed(message: String)

const DEFAULT_API_URL := "https://api.github.com/repos/serbery41-del/Mimic-Night/releases/latest"
const FALLBACK_VERSION := "1.0.0"
const SUMS_ASSET := "SHA256SUMS.txt"
const DOWNLOAD_NAME := ".mns-update-download.zip"
const STAGING_NAME := ".mns-update-staging"
const PREFS_PATH := "user://updater.cfg"

var api_url := DEFAULT_API_URL
var install_dir := ""
var test_mode := false
var auto_update_test := false
var state := "idle"        # idle|checking|available|downloading|verifying|extracting|ready|failed
var last_error := ""
var found_info := {}

var _busy := false
var _req_done := false
var _req_data: Array = []
var _pending := {}


func _ready() -> void:
	if install_dir == "":
		install_dir = OS.get_executable_path().get_base_dir()
	auto_update_test = OS.get_environment("MIMIC_NIGHT_SHIFT_AUTOUPDATE_TEST") == "1"
	# Clear a half-finished download from a previous attempt. Save files and
	# already-installed game files are never touched here.
	var stale := install_dir.path_join(DOWNLOAD_NAME)
	if FileAccess.file_exists(stale):
		DirAccess.remove_absolute(stale)


func current_version() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
	return v if v != "" else FALLBACK_VERSION


func platform_name() -> String:
	match OS.get_name():
		"Windows":
			return "Windows"
		"Linux":
			return "Linux"
	return ""


func is_newer(candidate: String, current: String) -> bool:
	var a := _semver(candidate)
	var b := _semver(current)
	for i in maxi(a.size(), b.size()):
		var av := int(a[i]) if i < a.size() else 0
		var bv := int(b[i]) if i < b.size() else 0
		if av != bv:
			return av > bv
	return false


func _semver(s: String) -> Array:
	s = s.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	var out: Array = []
	for part in s.split("."):
		var digits := ""
		for ch in part:
			if ch >= "0" and ch <= "9":
				digits += ch
			else:
				break
		out.append(int(digits) if digits != "" else 0)
	while out.size() < 3:
		out.append(0)
	return out


func check_for_updates() -> void:
	if _busy:
		return
	if not test_mode:
		if OS.has_feature("editor"):
			return                      # never nag while running from the editor
		if platform_name() == "":
			return                      # Windows/Linux builds only
	state = "checking"
	var resp: Array = await _do_request(api_url, _headers(), "", 12.0)
	if not _resp_ok(resp):
		state = "idle"                  # offline / no releases yet / GitHub hiccup: stay quiet
		return
	var resp_body: PackedByteArray = resp[3]
	var parsed = JSON.parse_string(resp_body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		state = "idle"
		return
	var data: Dictionary = parsed
	var tag := str(data.get("tag_name", ""))
	if tag == "" or not is_newer(tag, current_version()):
		state = "idle"
		return
	if not test_mode and not auto_update_test and tag == _dismissed_tag():
		state = "idle"                  # player already pressed Later for this one
		return
	var assets: Array = data.get("assets", [])
	var asset := _find_asset(assets, platform_name())
	var sums := _find_named_asset(assets, SUMS_ASSET)
	if asset.is_empty():
		state = "idle"
		return
	found_info = {
		"version": tag.substr(1) if tag.begins_with("v") else tag,
		"tag": tag,
		"asset_name": str(asset.get("name", "")),
		"asset_url": str(asset.get("browser_download_url", "")),
		"size": int(asset.get("size", 0)),
		"sums_url": str(sums.get("browser_download_url", "")) if not sums.is_empty() else "",
	}
	state = "available"
	update_available.emit(found_info)
	if auto_update_test:
		start_update(found_info)


func dismiss(tag: String) -> void:
	var cf := ConfigFile.new()
	cf.load(PREFS_PATH)
	cf.set_value("update", "dismissed", tag)
	cf.save(PREFS_PATH)


func start_update(info: Dictionary) -> void:
	if _busy:
		return
	if info.is_empty():
		info = found_info
	if info.is_empty():
		return
	_busy = true
	_pending = info
	var asset_name := str(info.get("asset_name", ""))
	var sums_url := str(info.get("sums_url", ""))

	# 1) Fetch the checksums first, so a bad download is caught before unpacking.
	status_changed.emit("Checking the download...")
	if sums_url == "":
		_fail("No checksum file on the release, so nothing was downloaded. Your version is unchanged.")
		return
	state = "downloading"
	var sums_resp: Array = await _do_request(sums_url, _headers(), "", 12.0)
	if not _resp_ok(sums_resp):
		_fail("Couldn't fetch the checksum file. Check your connection and try again - your version is unchanged.")
		return
	var sums_body: PackedByteArray = sums_resp[3]
	var expected := _sha_for_line(sums_body.get_string_from_utf8(), asset_name)
	if expected == "":
		_fail("The checksum file doesn't list %s. Nothing was changed." % asset_name)
		return

	# 2) Download the release zip next to the game (a temp name; keeps saves alone).
	var download_path := install_dir.path_join(DOWNLOAD_NAME)
	if FileAccess.file_exists(download_path):
		DirAccess.remove_absolute(download_path)
	status_changed.emit("Downloading update...")
	progress_changed.emit(0.0, 0, int(info.get("size", 0)))
	var dl_resp: Array = await _do_request(str(info.get("asset_url", "")), _headers(), download_path, 0.0, true)
	if not _resp_ok(dl_resp):
		_fail("The download didn't finish. Check your connection and try again - your version is unchanged.")
		return
	progress_changed.emit(1.0, int(info.get("size", 0)), int(info.get("size", 0)))

	# 3) Verify the checksum of exactly what arrived.
	state = "verifying"
	status_changed.emit("Checking the download...")
	var actual := _sha256_file(download_path)
	if actual == "" or actual.to_lower() != expected.to_lower():
		_fail("The download failed its checksum check (it may be damaged or tampered with). Nothing was changed, your version is unchanged.")
		return

	# 4) Unpack into a staging folder. The running game files are not touched yet.
	state = "extracting"
	status_changed.emit("Unpacking update...")
	var staging := install_dir.path_join(STAGING_NAME)
	var err := _extract_zip(download_path, staging)
	DirAccess.remove_absolute(download_path)
	if err != OK:
		_fail("The download couldn't be unpacked. Nothing was changed, your version is unchanged.")
		return
	var exe_name := _platform_exe_name()
	if not FileAccess.file_exists(staging.path_join(exe_name)):
		_fail("The download is missing %s, so it isn't a complete game update. Nothing was changed." % exe_name)
		return

	# 5) Write the finisher helper next to the game and start it detached.
	#    It waits for this process to exit, then swaps files (with backup).
	var helper_res := "res://mns_update_helper.sh" if platform_name() == "Linux" else "res://mns_update_helper.bat"
	var helper_name := "update.sh" if platform_name() == "Linux" else "update.bat"
	var helper_path := install_dir.path_join(helper_name)
	var helper_bytes := FileAccess.get_file_as_bytes(helper_res)
	if helper_bytes.is_empty() or not _write_bytes(helper_path, helper_bytes):
		_fail("Couldn't prepare the update finisher. Nothing was changed.")
		return
	if not _launch_helper(helper_path):
		DirAccess.remove_absolute(helper_path)
		_fail("Couldn't start the update finisher. Nothing was changed - try updating again.")
		return

	state = "ready"
	status_changed.emit("Update ready. The game will close to finish updating - just reopen it as usual. (Your save is untouched.)")
	ready_to_restart.emit()


func _fail(message: String) -> void:
	last_error = message
	state = "failed"
	_busy = false
	var download_path := install_dir.path_join(DOWNLOAD_NAME)
	if FileAccess.file_exists(download_path):
		DirAccess.remove_absolute(download_path)
	_clear_dir(install_dir.path_join(STAGING_NAME))
	failed.emit(message)


func _headers() -> PackedStringArray:
	return PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: MimicNightShift-Updater",
	])


func _resp_ok(resp: Array) -> bool:
	return resp.size() == 4 and int(resp[0]) == HTTPRequest.RESULT_SUCCESS and int(resp[1]) == 200


func _do_request(url: String, headers: PackedStringArray, download_path: String, timeout_sec: float, report_progress := false) -> Array:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = timeout_sec
	if download_path != "":
		http.download_file = download_path
	_req_done = false
	_req_data = []
	http.request_completed.connect(_on_request_completed, CONNECT_ONE_SHOT)
	var req_err := http.request(url, headers)
	if req_err != OK:
		_req_done = true
		_req_data = [int(req_err), 0, PackedStringArray(), PackedByteArray()]
	# Hard overall cap, so a stuck request can never hang the loop forever:
	# a little longer than the socket timeout, or 10 minutes for downloads.
	var started := Time.get_ticks_msec()
	var cap_ms := int(timeout_sec * 1000.0) + 5000 if timeout_sec > 0.0 else 600000
	while not _req_done:
		if Time.get_ticks_msec() - started > cap_ms:
			http.cancel_request()
			_req_done = true
			_req_data = [HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray()]
			break
		if report_progress:
			var total := http.get_body_size()
			var done_bytes := http.get_downloaded_bytes()
			progress_changed.emit(float(done_bytes) / float(total) if total > 0 else 0.0, done_bytes, total)
		await get_tree().create_timer(0.15).timeout
	http.queue_free()
	return _req_data


func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	_req_done = true
	_req_data = [result, response_code, headers, body]


func _find_asset(assets: Array, platform: String) -> Dictionary:
	for asset in assets:
		if typeof(asset) != TYPE_DICTIONARY:
			continue
		var name := str(asset.get("name", ""))
		if name.contains(platform) and name.to_lower().ends_with(".zip"):
			return asset
	return {}


func _find_named_asset(assets: Array, wanted: String) -> Dictionary:
	for asset in assets:
		if typeof(asset) == TYPE_DICTIONARY and str(asset.get("name", "")) == wanted:
			return asset
	return {}


func _dismissed_tag() -> String:
	var cf := ConfigFile.new()
	if cf.load(PREFS_PATH) == OK:
		return str(cf.get_value("update", "dismissed", ""))
	return ""


func _sha_for_line(sums_text: String, asset_name: String) -> String:
	for line in sums_text.split("\n"):
		var tokens := line.strip_edges().split(" ", false)
		if tokens.size() < 2:
			continue
		var name := tokens[1].trim_prefix("*")
		if name == asset_name and tokens[0].length() == 64:
			return tokens[0]
	return ""


func _sha256_file(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return ""
	while not f.eof_reached():
		var chunk := f.get_buffer(1048576)
		if chunk.is_empty():
			break
		ctx.update(chunk)
	return ctx.finish().hex_encode()


func _extract_zip(zip_path: String, dest_dir: String) -> int:
	_clear_dir(dest_dir)
	if DirAccess.make_dir_recursive_absolute(dest_dir) != OK and not DirAccess.dir_exists_absolute(dest_dir):
		return ERR_CANT_CREATE
	var reader := ZIPReader.new()
	var err := reader.open(zip_path)
	if err != OK:
		return err
	for entry in reader.get_files():
		var clean := entry.replace("\\", "/")
		if clean.ends_with("/"):
			continue
		if clean.contains("..") or clean.begins_with("/"):
			reader.close()
			return ERR_INVALID_DATA
		var base := clean.get_file()
		if base == "":
			continue
		var bytes := reader.read_file(entry)
		if not _write_bytes(dest_dir.path_join(base), bytes):
			reader.close()
			return ERR_CANT_CREATE
	reader.close()
	return OK


func _write_bytes(path: String, bytes: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.flush()
	return true


func _launch_helper(helper_path: String) -> bool:
	var pid := OS.get_process_id()
	if platform_name() == "Linux":
		# Direct argv (no shell string), so spaces in paths are fine.
		# The helper is a child process; it keeps running after the game exits.
		if OS.create_process("/bin/sh", PackedStringArray([helper_path, str(pid)])) >= 0:
			return true
		return OS.create_process("sh", PackedStringArray([helper_path, str(pid)])) >= 0
	elif platform_name() == "Windows":
		return OS.create_process("cmd.exe", PackedStringArray(["/c", helper_path, str(pid)])) >= 0
	return false


func _platform_exe_name() -> String:
	return "MimicNightShift.exe" if platform_name() == "Windows" else "MimicNightShift.x86_64"


func _clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir := DirAccess.open(path)
	if dir != null:
		for child in dir.get_files():
			DirAccess.remove_absolute(path.path_join(child))
		for sub in dir.get_directories():
			_clear_dir(path.path_join(sub))
			DirAccess.remove_absolute(path.path_join(sub))
	DirAccess.remove_absolute(path)
