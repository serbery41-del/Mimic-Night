extends SceneTree
# Updater integration test. Run ONE copy with the fake release server up:
#   python3 tools/fake_release_server.py --prepare /tmp/mns-rel --port 8917 &
#   UPDATE_TEST_MODE=good UPDATE_TEST_PORT=8917 \
#     UPDATE_TEST_INSTALL=/tmp/mns-install \
#     godot --headless --path game -s <this file, copied to a temp folder>
# Modes:
#   good     - server serving correct checksums. Expect: fake v99.0.0 found,
#              download verified, staged, helper written. When this test
#              process exits, the helper swaps the dummy install folder;
#              the caller then checks the swapped files.
#   corrupt  - server serving a BAD checksum. Expect: update rejected,
#              dummy install folder untouched.
# A distinctive settings value is saved before and hashed after, proving
# user://save.cfg survives an update attempt byte-for-byte.

var m
var fails := 0
var lines: Array = []
var result_store := ""


func _initialize() -> void:
	run()


func secs(t: float) -> void:
	await create_timer(t).timeout


func check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	lines.append(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1
	# Write the result file after every check, so partial progress survives
	# even if a later step hangs or the process is killed.
	if result_store != "":
		write_file(result_store, "\n".join(lines) + "\n")


func write_file(path: String, text: String) -> void:
	var dir := path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.flush()


func read_file(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "<missing>"
	return f.get_as_text()


func sha256_of(path: String) -> String:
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


func finish(result_path: String) -> void:
	lines.append("UPDATE DONE, failures: %d" % fails)
	print("UPDATE DONE, failures: ", fails)
	if result_path != "":
		write_file(result_path, "\n".join(lines) + "\n")
	quit(1 if fails > 0 else 0)


func run() -> void:
	var mode := OS.get_environment("UPDATE_TEST_MODE")
	if mode == "":
		mode = "good"
	var port := int(OS.get_environment("UPDATE_TEST_PORT")) if OS.get_environment("UPDATE_TEST_PORT") != "" else 8917
	var install := OS.get_environment("UPDATE_TEST_INSTALL")
	if install == "":
		install = "/tmp/mns-update-test/install"
	var result_path := OS.get_environment("UPDATE_TEST_RESULT")
	result_store = result_path
	if result_path != "":
		write_file(result_path, "update_test starting mode=%s port=%d install=%s\n" % [mode, port, install])

	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await secs(0.4)
	m.settings.mic = 0
	m.settings.fullscreen = false
	m.close_panels()

	# Version comparison basics.
	var up = m.updater
	check("updater exists", up != null)
	check("newer: v1.0.1 > 1.0.0", up.is_newer("v1.0.1", "1.0.0"))
	check("not newer: v1.0.0 == 1.0.0", not up.is_newer("v1.0.0", "1.0.0"))
	check("not newer: v0.9.9 < 1.0.0", not up.is_newer("v0.9.9", "1.0.0"))
	check("newer: 2.0.0 > 1.9.9", up.is_newer("2.0.0", "1.9.9"))

	# Dummy install folder with OLD files (the helper swaps these in good mode).
	var exe_name := "MimicNightShift.exe" if up.platform_name() == "Windows" else "MimicNightShift.x86_64"
	write_file(install.path_join(exe_name), "OLD EXE\n")
	write_file(install.path_join("libsteam_api.so"), "OLD LIB\n")
	write_file(install.path_join("keep.txt"), "KEEP ME\n")

	# Save a distinctive settings value; hash the save file.
	m.settings.name = "UpdateTester99"
	m.save()
	var save_path := ProjectSettings.globalize_path("user://save.cfg")
	var save_before := sha256_of(save_path)
	check("save.cfg written", save_before != "")

	# Point the updater at the fake server + dummy install, and run it for real.
	up.test_mode = true
	up.install_dir = install
	up.api_url = "http://127.0.0.1:%d/latest" % port
	await up.check_for_updates()
	check("fake newer release found", str(up.found_info.get("version", "")) == "99.0.0")
	if up.found_info.is_empty():
		finish(result_path)
		return
	up.start_update(up.found_info)
	for i in 900:
		if up.state == "ready" or up.state == "failed":
			break
		await secs(0.1)
	var diag := "DIAG state=%s last_error=%s found=%s busy=%s" % [up.state, up.last_error, str(up.found_info), str(up._busy)]
	print(diag)
	lines.append(diag)
	if result_store != "":
		write_file(result_store, "\n".join(lines) + "\n")

	var save_after := sha256_of(save_path)
	check("save.cfg unchanged by update attempt", save_after == save_before and save_after != "")

	if mode == "corrupt":
		check("corrupt download rejected (failed state)", up.state == "failed")
		check("old exe untouched after corrupt download", read_file(install.path_join(exe_name)) == "OLD EXE\n")
		check("staging cleaned after corrupt download", not DirAccess.dir_exists_absolute(install.path_join(".mns-update-staging")))
	else:
		check("update staged and ready", up.state == "ready")
		var staging := install.path_join(".mns-update-staging")
		check("staged exe has NEW content", read_file(staging.path_join(exe_name)) == "NEW EXE 99\n")
		check("staged docs have NEW content", read_file(staging.path_join("HOW_TO_RUN.txt")) == "NEW DOCS\n")
		var helper_name := "update.sh" if up.platform_name() == "Linux" else "update.bat"
		check("helper script written next to game", FileAccess.file_exists(install.path_join(helper_name)))
		# NOTE: when this process now exits, the waiting helper swaps the
		# dummy install folder. The caller asserts the swapped files.
	finish(result_path)
