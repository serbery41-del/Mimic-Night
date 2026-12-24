extends Node
# menus, HUD, ID check screen, settings and saving

const Wardrobe := preload("res://wardrobe.gd")
const Lib := preload("res://lib.gd")
const Mesher := preload("res://mesher.gd")
const Game := preload("res://game.gd")
const People := preload("res://people.gd")
const Tutorial := preload("res://tutorial.gd")
const Net := preload("res://net.gd")
const Mic := preload("res://mic.gd")
const FX := preload("res://fx.gd")
const Monsters := preload("res://monsters.gd")
const Store := preload("res://store.gd")
const Names := preload("res://names.gd")
const Book := preload("res://book.gd")
const Updater := preload("res://updater.gd")
const RED := Color8(215, 40, 45)
const PAPER := Color8(238, 232, 215)

var settings := {"volume": 0.8, "sensitivity": 1.0, "quality": 1, "fullscreen": true, "calm": false, "unlocked": 1, "seen": [], "used": [], "taught": false, "mic": -1, "name": "", "bob": true, "guide": true, "escaped": false, "skin": [0, 0, 0, 0, 0, 0], "owls": [], "gold": false}
var game: Node3D
var menu_world: Node3D
var ui: CanvasLayer
var menu_box: Control
var hud_box: Control
var panel: Control        # inspect, fuse, pause or end screen
var panel_kind := ""
var tasks_label: Label
var clock_label: Label
var stats_label: Label
var prompt_label: Label
var hint_label: Label
var banner_label: Label
var overlay: ColorRect
var hint_id := 0
var banner_id := 0
var menu_time := 0.0
var menu_mimic: Node3D
var menu_lamp: OmniLight3D
var fuses: Array = []
var inspecting = null
var asked: Array = []
const QUESTIONS_EACH := 3
var questions_used := {}   # ID number -> which questions were asked
var net: Net
var mic: Mic
var fake_mic := -1.0         # lets tests and the trailer pretend to talk
var vignette: TextureRect
var noise_label: Label
var chat_label: Label
var chat_menu: Label
var chat_open := false
var chat_lines: Array = []
var status_label: Label
var tune := {}
var cross: ColorRect
var stamina_bar: ColorRect
var keys_label: Label
var last_seen := {}        # what the HUD showed last, so it only appears when it changes
var show_for := {}
var secret: Button
var book_page := 0
var updater: Updater
var pending_update := {}
var update_status_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ram: int = OS.get_memory_info().get("physical", -1)
	if ram > 0 and ram < 6000000000:      # 4 GB machines start on Low
		settings.quality = 0
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		for k in settings:
			settings[k] = cf.get_value("s", k, settings[k])
	settings.skin = Wardrobe.clean(settings.skin, settings.gold)
	ui = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	build_hud()
	apply_settings()
	net = Net.new()
	net.name = "Net"
	add_child(net)
	mic = Mic.new()
	add_child(mic)
	if settings.mic == 1:
		mic.start()
	updater = Updater.new()
	add_child(updater)
	updater.update_available.connect(_on_update_available)
	updater.status_changed.connect(_on_update_status)
	updater.progress_changed.connect(_on_update_progress)
	updater.ready_to_restart.connect(_on_update_ready)
	updater.failed.connect(_on_update_failed)
	show_menu()
	if settings.mic < 0:
		ask_mic()
	updater.call_deferred("check_for_updates")   # background check; never blocks the menu

func save() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("s", k, settings[k])
	cf.save("user://save.cfg")

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(settings.volume, 0.001)))
	var vp := get_viewport()
	Mesher.line_range = [13.0, 20.0, 34.0][settings.quality]
	Engine.max_physics_steps_per_frame = 4
	vp.scaling_3d_scale = [0.7, 1.0, 1.0][settings.quality]
	vp.msaa_3d = Viewport.MSAA_2X if settings.quality == 2 else Viewport.MSAA_DISABLED
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

# ------------------------------------------------------------------ widgets
func text(parent: Node, s: String, size: int, color := PAPER) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", maxi(int(size / 5.0), 4))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent: Node, s: String, act: Callable, size := 30) -> Button:
	var b := Button.new()
	b.text = s
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color8(170, 165, 178))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 6)
	for hover in [[b.mouse_entered, 1.06], [b.focus_entered, 1.06], [b.mouse_exited, 1.0], [b.focus_exited, 1.0]]:
		var grow: float = hover[1]
		hover[0].connect(func():
			if b.is_inside_tree():
				b.pivot_offset = Vector2(0, b.size.y / 2.0)
				var t := b.create_tween()
				t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				t.tween_property(b, "scale", Vector2.ONE * grow, 0.1))
	b.pressed.connect(func():
		Lib.play(self, "switch", -10.0, 1.6)
		act.call())
	parent.add_child(b)
	return b

func full(node: Control, parent: Node) -> Control:
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node

func column(parent: Node, pos: Vector2, gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = pos
	v.add_theme_constant_override("separation", gap)
	parent.add_child(v)
	return v

func centered(parent: Node, size: int, height: float) -> Label:
	var l := text(parent, "", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = height
	l.anchor_bottom = height
	return l

func build_hud() -> void:
	hud_box = full(Control.new(), ui)
	hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tasks_label = text(hud_box, "", 16)
	tasks_label.position = Vector2(20, 16)
	clock_label = text(hud_box, "", 36)
	clock_label.anchor_left = 1.0
	clock_label.anchor_right = 1.0
	clock_label.offset_left = -200
	clock_label.offset_top = 14
	stats_label = text(hud_box, "", 21)
	stats_label.anchor_top = 1.0
	stats_label.anchor_bottom = 1.0
	stats_label.offset_left = 20
	stats_label.offset_top = -44
	cross = ColorRect.new()
	cross.color = Color(1, 1, 1, 0.8)
	hud_box.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.offset_left = -2
	cross.offset_right = 2
	cross.offset_top = -2
	cross.offset_bottom = 2
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	grad.colors = PackedColorArray([Color(0.6, 0, 0, 0), Color(0.6, 0, 0, 0), Color(0.75, 0, 0.02, 0.85)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 0.95)
	tex.width = 256
	tex.height = 144
	vignette = TextureRect.new()
	vignette.texture = tex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate.a = 0.0
	full(vignette, hud_box)
	stamina_bar = ColorRect.new()
	stamina_bar.color = Color(1, 1, 1, 0.6)
	stamina_bar.anchor_left = 0.5
	stamina_bar.anchor_right = 0.5
	stamina_bar.anchor_top = 0.93
	stamina_bar.anchor_bottom = 0.93
	stamina_bar.offset_bottom = 6
	stamina_bar.visible = false
	hud_box.add_child(stamina_bar)
	keys_label = text(hud_box, "[TAB] jobs     [B] book     [Ctrl] crouch     [Shift] sprint", 16)
	keys_label.position = Vector2(20, 16)
	noise_label = centered(hud_box, 20, 0.74)
	chat_label = text(hud_box, "", 19)
	chat_label.anchor_top = 1.0
	chat_label.anchor_bottom = 1.0
	chat_label.offset_left = 20
	chat_label.offset_top = -170
	chat_menu = text(hud_box, "", 19, Color8(255, 210, 90))
	chat_menu.position = Vector2(20, 330)
	prompt_label = centered(hud_box, 26, 0.62)
	hint_label = centered(hud_box, 21, 0.82)
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(overlay, ui)
	banner_label = centered(ui, 50, 0.27)

func set_prompt(s: String) -> void:
	if game and not game.puppet and game.player != game.host:
		game.player.prompt = s         # that one belongs on their screen
		return
	prompt_label.text = s if panel_kind == "" else ""

# nothing stays on screen unless it matters right now; the clock is the one exception
func hud(tasks: String, clock: String, health: int, strikes: int, money: int, stamina: float, belt := "", loud := -1.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var seen := {"tasks": tasks.get_slice("\n!!", 0), "nerve": health, "cash": [strikes, money], "belt": belt}
	for k in seen:
		if not last_seen.has(k):
			last_seen[k] = seen[k]
			show_for[k] = now + (7.0 if k != "belt" else 4.0)
		elif last_seen[k] != seen[k]:
			last_seen[k] = seen[k]
			show_for[k] = now + 4.0
	var tab := Input.is_physical_key_pressed(KEY_TAB)
	var mind: float = game.player.sanity if game and game.player else 100.0
	var alerts := ""
	for l in tasks.split("\n"):
		if l.begins_with("!!") or l.begins_with("ESCAPE") or l.begins_with("Take the fuel") or l.begins_with("to the truck"):
			alerts += l + "\n"
	tasks_label.text = tasks if tab or now < show_for.tasks else alerts
	keys_label.visible = tasks_label.text == "" and now < show_for.get("tasks", 0.0) + 5.0
	clock_label.text = clock
	var line := ""
	if tab or now < show_for.nerve or health <= 1:
		line += "NERVE " + "♥ ".repeat(maxi(health, 0)) + "   "
	if tab or now < show_for.cash:
		line += "STRIKES %d/3    $%d" % [strikes, money]
	if tab or now < show_for.belt:
		line += "\n" + belt
	if tab or mind < 75.0:
		line = "SANITY " + "▮".repeat(ceili(mind / 10.0)) + "▯".repeat(10 - ceili(mind / 10.0)) + ("   SEEING THINGS" if mind < 30.0 else "") + "\n" + line
	stats_label.text = line
	stats_label.offset_top = -100
	stamina_bar.visible = stamina < 0.99
	stamina_bar.offset_left = -90.0 * stamina
	stamina_bar.offset_right = 90.0 * stamina
	if health <= 1 and vignette.modulate.a < 0.45:
		vignette.modulate.a = 0.45
	if mind >= 30.0 and health > 1:
		vignette.modulate.a = move_toward(vignette.modulate.a, 0.0, 0.02)
	if mind < 30.0:
		vignette.modulate.a = maxf(vignette.modulate.a, 0.35 + 0.25 * absf(sin(now * 1.6)))
	if loud < 0.0:
		noise_label.text = ""

func noise(level: float) -> void:
	if level < 0.06:
		noise_label.text = ""
		return
	var n := int(clampf(level, 0.0, 1.0) * 16.0)
	noise_label.text = "NOISE  " + "▮".repeat(n) + "▯".repeat(16 - n) + ("   IT HEARS YOU" if level > 0.34 else "")
	noise_label.add_theme_color_override("font_color", Color8(255, 80, 80) if level > 0.34 else PAPER)

func pulse(near: float) -> void:
	vignette.modulate.a = 0.25 + near * 0.75
	create_tween().tween_property(vignette, "modulate:a", 0.0, 0.4)

func mic_level() -> float:
	if fake_mic >= 0.0:
		return fake_mic
	return mic.level if settings.mic == 1 and mic else 0.0

func coop() -> bool:
	return net.joined or (net.hosting and not net.friends.is_empty())

func hint(s: String, seconds: float) -> void:
	if game and not game.puppet:
		net.send("hint", [s, seconds])
	hint_id += 1
	var id := hint_id
	hint_label.text = s
	hint_label.modulate.a = 0.0
	create_tween().tween_property(hint_label, "modulate:a", 1.0, 0.2)
	await get_tree().create_timer(seconds).timeout
	if id == hint_id:
		hint_label.text = ""

func banner(s: String, seconds: float) -> void:
	if game and not game.puppet:
		net.send("banner", [s, seconds])
	banner_id += 1
	var id := banner_id
	banner_label.text = s
	banner_label.modulate.a = 0.0
	banner_label.pivot_offset = Vector2(banner_label.size.x / 2.0, 40)
	banner_label.scale = Vector2.ONE * 1.35
	var t := create_tween().set_parallel()
	t.tween_property(banner_label, "modulate:a", 1.0, 0.35)
	t.tween_property(banner_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(seconds).timeout
	if id == banner_id:
		banner_label.text = ""

func flash(color: Color, who = null) -> void:
	if game and not game.puppet and who and who != game.host:
		net.send_to(who, "flash", [color])
		return
	overlay.color = color
	create_tween().tween_property(overlay, "color:a", 0.0, 0.9)

# ------------------------------------------------------------------ co-op talk
func say(who: String, line: String, speaker = null) -> void:
	chat_lines.append("%s:  %s" % [who, line])
	if chat_lines.size() > 3:
		chat_lines.pop_front()
	chat_label.text = "\n".join(chat_lines)
	Lib.play(self, "blip", -4.0, 1.0 if who == "YOU" else 0.75)
	if speaker and is_instance_valid(speaker):
		for old in speaker.get_children():       # one speech bubble at a time
			if old.has_meta("bubble"):
				old.free()
		var bubble := Lib.label(speaker, Vector3(0, 2.45, 0), line, 0.0026, Color.WHITE, 0.0, true)
		bubble.set_meta("static", true)
		bubble.set_meta("bubble", true)
		FX.talk(speaker)
		var t := bubble.create_tween()
		t.tween_interval(2.6)
		t.tween_property(bubble, "modulate:a", 0.0, 0.4)
		t.tween_callback(bubble.queue_free)
	var mine := chat_lines.size()
	var keep := "\n".join(chat_lines)
	await get_tree().create_timer(6.0).timeout
	if chat_label.text == keep and mine > 0:
		chat_label.text = ""
		chat_lines.clear()

func toggle_chat() -> void:
	chat_open = not chat_open and coop()
	var t := ""
	if chat_open:
		for i in Net.CHAT.size():
			t += "%d  %s\n" % [i + 1, Net.CHAT[i]]
	chat_menu.text = t

func send_chat(i: int) -> void:
	chat_open = false
	chat_menu.text = ""
	say("YOU", Net.CHAT[i])
	if net.joined:
		net.act("chat", i)
	else:
		net.send("say", [settings.name, Net.CHAT[i], 1])

func scare_friend(file: String, victim) -> void:
	net.send_to(victim, "scare", [file])

# ------------------------------------------------------------------ microphone permission
func ask_mic() -> void:
	var p := open_panel("mic", 0.97)
	if menu_box:
		menu_box.visible = false
	var v := column(p, Vector2(170, 130), 18)
	text(v, "CAN WE USE YOUR MICROPHONE?", 44, RED)
	wrapped(v, "Something out there HEARS you. If you allow the mic, The Listener reacts to your real voice.", 24).custom_minimum_size.x = 920
	wrapped(v, "Nothing is recorded or saved. Playing alone, the game only measures how loud you are. In co-op with the mic on, the other players hear your voice (closer = louder) — and The Listener hears how loud you are too.", 20, Color8(255, 210, 90)).custom_minimum_size.x = 920
	wrapped(v, "Say no and the game still works: it will only hear your footsteps. You can change this in Settings.", 20).custom_minimum_size.x = 920
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 60)
	v.add_child(row)
	button(row, "ALLOW MICROPHONE", func(): answer_mic(true), 32).grab_focus()
	button(row, "NO THANKS", func(): answer_mic(false), 32)

func answer_mic(yes: bool) -> void:
	settings.mic = 1 if yes else 0
	if yes:
		mic.start()
	else:
		mic.stop()
	save()
	close_panels()
	if menu_box:
		menu_box.visible = true

# ------------------------------------------------------------------ update prompt
func show_update_panel(info: Dictionary) -> void:
	if updater == null or panel_kind != "" or game:
		return
	pending_update = info
	var p := open_panel("update", 0.92)
	if menu_box:
		menu_box.visible = false
	var v := column(p, Vector2(170, 170), 18)
	text(v, "A NEW SHIFT IS READY", 44, RED)
	wrapped(v, "Version %s is out. You have v%s." % [str(info.get("version", "")), updater.current_version()], 24).custom_minimum_size.x = 920
	wrapped(v, "Everyone in co-op needs the same version. Your save stays exactly where it is - an update never touches it.", 20).custom_minimum_size.x = 920
	update_status_label = wrapped(v, "", 20, Color8(255, 210, 90))
	update_status_label.custom_minimum_size = Vector2(920, 60)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 60)
	v.add_child(row)
	button(row, "UPDATE NOW", func(): updater.start_update(pending_update), 32).grab_focus()
	button(row, "LATER", _update_later, 32)

func _update_later() -> void:
	if updater:
		updater.dismiss(str(pending_update.get("tag", "")))
	pending_update = {}
	close_panels()
	if menu_box:
		menu_box.visible = true

func _on_update_available(info: Dictionary) -> void:
	pending_update = info
	if not game and panel_kind == "" and menu_box:
		show_update_panel(info)

func _on_update_status(s: String) -> void:
	if is_instance_valid(update_status_label):
		update_status_label.text = s

func _on_update_progress(fraction: float, downloaded: int, total: int) -> void:
	if is_instance_valid(update_status_label):
		if total > 0:
			update_status_label.text = "Downloading... %d%%  (%.1f MB of %.1f MB)" % [int(fraction * 100.0), downloaded / 1048576.0, total / 1048576.0]
		else:
			update_status_label.text = "Downloading... %.1f MB" % (downloaded / 1048576.0)

func _on_update_failed(message: String) -> void:
	if is_instance_valid(update_status_label):
		update_status_label.text = message

func _on_update_ready() -> void:
	# The helper outside the game swaps the files once this process exits.
	# Say goodbye, then close; the player reopens the game as usual.
	# (In the editor / tests we stay open so the test can verify things.)
	if OS.has_feature("editor"):
		return
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()

# ------------------------------------------------------------------ co-op lobby
func show_coop() -> void:
	var p := open_panel("coop", 0.95)
	var v := column(p, Vector2(140, 50), 14)
	text(v, "CO-OP  -  UP TO 4 PLAYERS", 44, RED)
	wrapped(v, "ROOM CODE: works on any network. Both players need Steam open, each on their own account. Steam will show you as playing \"Spacewar\".", 20).custom_minimum_size.x = 920
	var code_row := coop_row(v)
	button(code_row, "HOST WITH CODE", func(): net.steam.host())
	var code := coop_field(code_row, "host's 5-letter code", 300)
	code.max_length = 5
	button(code_row, "JOIN CODE", func(): net.steam.join(code.text))
	wrapped(v, "SAME WI-FI (no Steam needed): friends type the host's IP address. UDP port %d." % Net.PORT, 20).custom_minimum_size.x = 920
	var ip_row := coop_row(v)
	button(ip_row, "HOST ON WI-FI", func():
		if net.host():
			lobby_status("Waiting for friends...")
		else:
			lobby_status("Could not open port %d. Is another copy already hosting?" % Net.PORT))
	var ip := coop_field(ip_row, "host's IP, e.g. 192.168.1.20", 380)
	button(ip_row, "JOIN IP", func():
		if ip.text.strip_edges() != "" and net.join(ip.text):
			lobby_status("Connecting...")
		else:
			lobby_status("Type the host's IP address first."))
	status_label = wrapped(v, "", 24, Color8(255, 210, 90))
	status_label.custom_minimum_size = Vector2(920, 100)
	var row2 := coop_row(v)
	button(row2, "START NIGHT 1", func(): start_coop(1, true))
	button(row2, "START NIGHT %d" % settings.unlocked, func(): start_coop(settings.unlocked))
	button(row2, "BACK", func():
		net.close()
		close_panels())

func coop_row(v: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	v.add_child(row)
	return row

func coop_field(row: Control, placeholder: String, width: int) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size = Vector2(width, 44)
	field.add_theme_font_size_override("font_size", 22)
	row.add_child(field)
	return field

func lobby_status(s: String) -> void:
	if not is_instance_valid(status_label):
		return
	if net.hosting and net.steam.code != "":
		s += "\nROOM CODE:  %s" % net.steam.code
	elif net.hosting:
		s += "\nYour IP:  %s" % net.addresses()
	if net.hosting and not net.friends.is_empty():
		s += "\nPlayers: %d / 4. Start when everyone is in." % (net.friends.size() + 1)
	status_label.text = s

func start_coop(n: int, film := false) -> void:
	if not net.hosting or net.friends.is_empty():
		lobby_status("Host a shift and wait for at least one friend first.")
		return
	start_night(n, false, film)

# ------------------------------------------------------------------ main menu: the player and the mimic, alone
func show_menu() -> void:
	close_panels()
	get_tree().paused = false
	if net:
		net.close()
	if menu_world:
		menu_world.queue_free()
	if menu_box:
		menu_box.queue_free()
	if game:
		game.queue_free()
		remove_child(game)
		game = null
	hud_box.visible = false
	banner_label.text = ""
	hint_label.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_world = Node3D.new()
	add_child(menu_world)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.3, 0.55)
	env.ambient_light_energy = 0.015      # the menu gives nothing away
	we.environment = env
	menu_world.add_child(we)
	var hero := Vector3(1.0, 0, 0)
	_hide_under_table(Wardrobe.build(menu_world, settings.skin, hero, -0.55), hero)
	menu_mimic = Lib.model("mimic_true", menu_world, hero + Vector3(0.62, 0.05, -0.75), -0.3, 1.16)
	menu_mimic.get_node("Rig").posed = true
	menu_mimic.get_node("Rig").attack = 0.55
	_only_eyes(menu_mimic)
	var made: Array = []
	for l in [[Vector3(-0.9, 0.5, 1.7), Color(1.0, 0.72, 0.45), 0.5], [Vector3(1.9, 2.4, -0.6), Color(0.3, 0.55, 1.0), 0.35], [Vector3(-1.9, 2.2, -0.5), Color(1.0, 0.15, 0.12), 0.22]]:
		var o := OmniLight3D.new()
		o.position = hero + l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 4.5
		menu_world.add_child(o)
		made.append(o)
	menu_lamp = made[0]
	var cam := Camera3D.new()
	cam.position = Vector3(-0.15, 1.35, 4.5)
	cam.fov = 42
	menu_world.add_child(cam)
	cam.look_at(Vector3(-0.15, 1.45, 0))
	cam.make_current()
	Lib.loop(menu_world, "ambient", -12.0)
	menu_box = full(Control.new(), ui)
	var big := text(menu_box, "MIMIC", 118, Color(0.93, 0.91, 0.86))
	big.position = Vector2(64, 40)
	big.add_theme_color_override("font_shadow_color", Color(0.75, 0.05, 0.1))
	big.add_theme_constant_override("shadow_offset_x", 6)
	big.add_theme_constant_override("shadow_offset_y", 5)
	text(menu_box, "N I G H T   S H I F T", 32, Color(0.7, 0.1, 0.12)).position = Vector2(70, 188)
	var bar := ColorRect.new()
	bar.color = Color(0.85, 0.12, 0.16)
	bar.size = Vector2(8, 30)
	menu_box.add_child(bar)
	var v := column(menu_box, Vector2(84, 270), 0)
	var list := [["CONTINUE", func(): named(func(): start_night(settings.unlocked))],
		["NEW SHIFT", func(): named(func(): start_night(1, false, true))],
		["CO-OP", func(): named(show_coop)],
		["NAME:  %s" % (settings.name if settings.name != "" else "(not set)"), func(): ask_name(show_menu)],
		["WARDROBE", show_wardrobe], ["SETTINGS", show_settings],
		["TUTORIAL", func(): show_tutorial(0, false)], ["QUIT", func(): get_tree().quit()]]
	for item in list:
		var b := button(v, item[0], item[1], 28)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(0.5, 0.48, 0.55))
		for c in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		var mark := func(): bar.global_position = Vector2(62, b.global_position.y + (b.size.y - bar.size.y) / 2.0)
		b.focus_entered.connect(mark)
		b.mouse_entered.connect(b.grab_focus)
	var first: Button = v.get_child(0 if settings.unlocked > 1 else 1)
	v.sort_children.connect(func(): first.grab_focus(), CONNECT_ONE_SHOT)
	var ver := text(menu_box, "v%s" % (updater.current_version() if updater else "?"), 15, Color(0.45, 0.43, 0.5))
	ver.anchor_left = 0.0
	ver.anchor_right = 0.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 24
	ver.offset_right = 200
	ver.offset_top = -38
	ver.offset_bottom = -12
	if pending_update != {} and panel_kind == "" and not game:
		call_deferred("show_update_panel", pending_update)
	secret = null
	if settings.escaped:          # you were never told about this
		secret = Button.new()
		secret.flat = true
		secret.text = "6"
		secret.focus_mode = Control.FOCUS_NONE
		secret.add_theme_font_size_override("font_size", 34)
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			secret.add_theme_color_override(c, Color(0.75, 0.02, 0.04))
		secret.position = Vector2(1010, 150)
		secret.modulate.a = 0.0
		secret.pressed.connect(func():
			if secret.modulate.a > 0.2:
				named(func(): start_night(6)))
		menu_box.add_child(secret)

# your clerk, curled up under a table, hoping it has not seen
func _hide_under_table(n: Node3D, at: Vector3) -> void:
	var rig := n.get_node("Rig")
	rig.set_process(false)
	var pose := {"LL": Vector3(-2.25, 0, -0.08), "LR": Vector3(-2.15, 0, 0.1), "jLL": Vector3(2.25, 0, 0), "jLR": Vector3(2.1, 0, 0),
		"AL": Vector3(-0.85, 0, 0.12), "jAL": Vector3(-0.75, 0, 0), "AR": Vector3(-0.8, 0, -0.42), "jAR": Vector3(-2.05, 0, 0)}
	for k in pose:
		if rig.limbs.has(k):
			rig.limbs[k].rotation = pose[k]
	n.position.y = -0.68
	var shiver := n.create_tween().set_loops()
	shiver.tween_interval(2.6)
	for i in 5:
		shiver.tween_property(n, "position:x", at.x + (0.012 if i % 2 == 0 else -0.012), 0.05)
	shiver.tween_property(n, "position:x", at.x, 0.05)
	var table := Node3D.new()
	menu_world.add_child(table)
	table.position = at + Vector3(0, 0, 0.12)
	table.rotation.y = -0.2
	var wood := Color(0.42, 0.25, 0.15)
	Lib.box(table, Vector3(0, 1.3, 0), Vector3(1.55, 0.11, 1.05), wood, false)
	Lib.box(table, Vector3(0, 1.2, 0), Vector3(1.4, 0.1, 0.9), wood.darkened(0.3), false)
	for x in [-0.66, 0.66]:
		for z in [-0.4, 0.4]:
			Lib.box(table, Vector3(x, 0.57, z), Vector3(0.11, 1.26, 0.11), wood.darkened(0.15), false)

# the thing behind you on the menu: nothing but its eyes
func _only_eyes(n: Node) -> void:
	var black := StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Blob" or not mi.mesh is ArrayMesh:
			mi.visible = false
			continue
		for k in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(k)
			if not (mat is StandardMaterial3D and mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
				mi.set_surface_override_material(k, black)

# ------------------------------------------------------------------ wardrobe
func show_wardrobe() -> void:
	menu_box.visible = false
	var p := open_panel("wardrobe", 0.96)
	var v := column(p, Vector2(80, 50), 12)
	text(v, "WARDROBE", 48, Color8(255, 200, 70))
	text(v, "Friends see this in co-op.   Golden owls found: %d / 8" % settings.owls.size(), 18)
	var box := SubViewportContainer.new()
	box.position = Vector2(720, 60)
	box.size = Vector2(460, 600)
	p.add_child(box)
	var view := SubViewport.new()
	view.size = Vector2i(460, 600)
	view.own_world_3d = true
	view.transparent_bg = true
	box.add_child(view)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.15, 3.6)
	cam.fov = 38
	view.add_child(cam)
	for l in [[Vector3(-1.5, 2.2, 2.0), Color(1.0, 0.9, 0.8), 2.2], [Vector3(2.0, 2.0, 0.5), Color(0.5, 0.65, 1.0), 2.0], [Vector3(0, 0.5, 2.5), Color.WHITE, 0.6]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 6.0
		view.add_child(o)
	var stand := Node3D.new()
	view.add_child(stand)
	var dress := func():
		for c in stand.get_children():
			c.free()
		Wardrobe.build(stand, settings.skin)
	dress.call()
	stand.create_tween().bind_node(stand).set_loops().tween_property(stand, "rotation:y", TAU, 9.0).from(0.0)
	for i in Wardrobe.PARTS.size():
		var list: Array = Wardrobe.PARTS[i][1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		v.add_child(row)
		text(row, Wardrobe.PARTS[i][0], 26).custom_minimum_size.x = 120
		var shown: Label
		var pick := func(by: int):
			var next: int = settings.skin[i]
			while true:
				next = posmod(next + by, list.size())
				if settings.gold or not (str(list[next]).contains("GOLD") or str(list[next]).contains("CROWN")):
					break
			settings.skin = settings.skin.duplicate()
			settings.skin[i] = next
			shown.text = list[next][0] if list[next] is Array else list[next]
			dress.call()
		button(row, " < ", pick.bind(-1), 30)
		shown = text(row, list[settings.skin[i]][0] if list[settings.skin[i]] is Array else list[settings.skin[i]], 24, Color8(150, 220, 255))
		shown.custom_minimum_size.x = 250
		button(row, " > ", pick.bind(1), 30)
	button(v, "Surprise me", func():
		var s: Array = []
		for part in Wardrobe.PARTS:
			s.append(randi() % part[1].size())
		settings.skin = Wardrobe.clean(s, settings.gold)
		show_wardrobe(), 26)
	button(v, "DONE", func():
		save()
		show_menu(), 34)

func named(then: Callable) -> void:
	if Names.problem(settings.name) == "":
		then.call()
	else:
		ask_name(then)

func ask_name(then: Callable) -> void:
	var p := open_panel("name", 0.95)
	if menu_box:
		menu_box.visible = false
	var v := column(p, Vector2(170, 170), 18)
	text(v, "WHAT'S YOUR NAME?", 44, RED)
	wrapped(v, "2 to 12 letters or numbers. Keep it clean.", 22)
	var field := coop_field(v, "your name", 420)
	field.max_length = 12
	field.text = settings.name
	var why := wrapped(v, "", 22, Color8(255, 210, 90))
	var accept := func():
		var bad := Names.problem(field.text)
		if bad != "":
			why.text = bad
			return
		settings.name = field.text.strip_edges()
		save()
		close_panels()
		if menu_box:
			menu_box.visible = true
		then.call()
	field.text_submitted.connect(func(_s): accept.call())
	var row := coop_row(v)
	button(row, "OK", accept)
	button(row, "BACK", func():
		close_panels()
		if menu_box:
			menu_box.visible = true)
	field.grab_focus()

func open_book(page := 0) -> void:
	if not game:
		return
	var ids: Array = Book.NIGHT[game.night]
	var count := ids.size() + 1
	book_page = clampi(page, 0, count - 1)
	var info: Array = Book.FIRST if book_page == 0 else Book.PAGES[ids[book_page - 1]]
	var p := open_panel("book", 0.82)
	get_tree().paused = not coop()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	var paper := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color8(228, 216, 184)
	style.set_corner_radius_all(10)
	style.border_color = Color8(92, 24, 24)
	style.set_border_width_all(10)
	paper.add_theme_stylebox_override("panel", style)
	paper.position = Vector2(90, 60)
	paper.size = Vector2(1100, 600)
	p.add_child(paper)
	var ink := Color8(45, 28, 22)
	var put := func(s: String, at: Vector2, size: int, width: float, color: Color) -> void:
		var l := Label.new()
		l.text = s
		l.position = at
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", color)
		paper.add_child(l)
		l.size = Vector2(width, 0)
	put.call("NIGHT MANUAL   -   NIGHT %d" % game.night, Vector2(50, 30), 22, 600.0, Color8(120, 40, 30))
	var left := 50.0
	if info[1] != "":
		var pic := portrait(info[1], info[2])
		pic.position = Vector2(40, 80)
		paper.add_child(pic)
		left = 450.0
	put.call(info[0], Vector2(left, 90), 36, 1060.0 - left, Color8(130, 22, 22))
	put.call(info[3], Vector2(left, 160), 23, 1060.0 - left, ink)
	var nav := HBoxContainer.new()
	nav.position = Vector2(50, 530)
	nav.add_theme_constant_override("separation", 40)
	paper.add_child(nav)
	button(nav, "< (A)", func(): open_book(book_page - 1), 26)
	button(nav, "(D) >", func(): open_book(book_page + 1), 26)
	button(nav, "CLOSE (B)", close_book, 26)
	put.call("%d / %d" % [book_page + 1, count], Vector2(990, 540), 22, 80.0, ink)

func close_book() -> void:
	get_tree().paused = false
	close_panels()

func start_night(n: int, puppet := false, film := false) -> void:
	close_panels()
	last_seen.clear()
	show_for.clear()
	if menu_box:
		menu_box.queue_free()
		menu_box = null
	if menu_world:
		menu_world.queue_free()
		menu_world = null
	if game:
		game.queue_free()
		remove_child(game)
	get_tree().paused = false
	game = Game.new()
	game.ui = self
	game.puppet = puppet
	chat_lines.clear()
	chat_label.text = ""
	noise_label.text = ""
	game.night = n
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	hud_box.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.player.bob = settings.bob
	if not puppet:
		net.begin(n)
	if film or (puppet and n == 1):
		game.play_film("intro")

# ------------------------------------------------------------------ panels
func open_panel(kind: String, dim: float) -> Control:
	close_panels()
	panel_kind = kind
	panel = full(Control.new(), ui)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.04, dim)
	full(bg, panel)
	panel.modulate.a = 0.0
	var slide := panel.create_tween().set_parallel()
	slide.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	slide.tween_property(panel, "modulate:a", 1.0, 0.18)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	prompt_label.text = ""
	if game and game.player:
		game.player.frozen = true
	return panel

func close_panels() -> void:
	if net and net.joined and panel_kind in ["inspect", "fuses", "tuner", "shop", "register", "pc"]:
		net.act("close")
	if panel_kind == "tuner" and tune.has("tone"):
		tune.clear()
	if panel:
		panel.queue_free()
		panel = null
	if panel_kind != "" and game and game.player and not game.cutscene:
		game.player.frozen = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	panel_kind = ""

func show_settings() -> void:
	var p := open_panel("settings", 0.93)
	var v := column(p, Vector2(120, 50), 10)
	text(v, "SETTINGS", 44)
	for row in [["Volume", "volume", 0.0, 1.0], ["Mouse sensitivity", "sensitivity", 0.3, 2.5]]:
		text(v, row[0], 22)
		var s := HSlider.new()
		s.min_value = row[2]
		s.max_value = row[3]
		s.step = 0.05
		s.value = settings[row[1]]
		s.custom_minimum_size = Vector2(360, 24)
		var key: String = row[1]
		s.value_changed.connect(func(x):
			settings[key] = x
			apply_settings()
			if game and game.player:
				game.player.sensitivity = settings.sensitivity
			save())
		v.add_child(s)
	var names := ["Low (best for 4 GB)", "Medium", "High"]
	var qb := button(v, "Graphics: " + names[settings.quality], func(): pass, 24)
	qb.pressed.connect(func():
		settings.quality = (settings.quality + 1) % 3
		qb.text = "Graphics: " + names[settings.quality]
		apply_settings()
		save())
	var mb := button(v, "Microphone: " + ("ON" if settings.mic == 1 else "OFF"), func(): pass, 24)
	mb.pressed.connect(func():
		settings.mic = 0 if settings.mic == 1 else 1
		if settings.mic == 1:
			mic.start()
		else:
			mic.stop()
		net.sync_voice()
		mb.text = "Microphone: " + ("ON" if settings.mic == 1 else "OFF")
		save())
	for row in [["Fullscreen", "fullscreen"], ["Softer jump scares", "calm"], ["Camera bob", "bob"], ["Blue guide arrow", "guide"]]:
		var c := CheckButton.new()
		c.text = row[0]
		c.button_pressed = settings[row[1]]
		c.add_theme_font_size_override("font_size", 24)
		var key: String = row[1]
		c.toggled.connect(func(on):
			settings[key] = on
			if game and game.player:
				game.player.bob = settings.bob
			apply_settings()
			save())
		v.add_child(c)
	button(v, "BACK", func():
		if game:
			pause()
		else:
			close_panels())

func portrait(model: String, height: float) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	var vp := SubViewport.new()
	vp.size = Vector2i(360, 430)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color8(58, 54, 84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.75
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	sun.light_energy = 0.6
	vp.add_child(sun)
	Lib.model(model, vp, Vector3.ZERO, 0.45)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = height * 1.15
	cam.position = Vector3(0, height * 0.5, 8)
	vp.add_child(cam)
	cam.current = true
	return box

func show_tutorial(page: int, then_play: bool) -> void:
	var p := open_panel("help", 0.97)
	var info: Array = Tutorial.PAGES[page]
	var row := HBoxContainer.new()
	row.position = Vector2(60, 110)
	row.add_theme_constant_override("separation", 36)
	p.add_child(row)
	row.add_child(portrait(info[1], info[2]))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	row.add_child(v)
	text(v, info[0], 40, RED)
	var body := text(v, info[3], 21)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 720
	var nav := HBoxContainer.new()
	nav.position = Vector2(60, 620)
	nav.add_theme_constant_override("separation", 40)
	p.add_child(nav)
	if page > 0:
		button(nav, "< BACK", func(): show_tutorial(page - 1, then_play))
	if page < Tutorial.PAGES.size() - 1:
		button(nav, "NEXT >", func(): show_tutorial(page + 1, then_play))
	text(nav, "%d / %d" % [page + 1, Tutorial.PAGES.size()], 24)
	button(nav, "START NIGHT 1" if then_play else "CLOSE", func():
		settings.taught = true
		save()
		if then_play:
			start_night(1)
		else:
			close_panels())

func pause() -> void:
	var p := open_panel("pause", 0.8)
	get_tree().paused = not coop()          # the night does not stop for two
	var v := column(p, Vector2(120, 180), 12)
	text(v, "PAUSED", 56)
	button(v, "RESUME", resume)
	button(v, "SETTINGS", show_settings)
	button(v, "QUIT TO MENU", show_menu)

func resume() -> void:
	get_tree().paused = false
	close_panels()

func end_screen(s: String, won: bool, night: int, report: String) -> void:
	if won and night == 5:
		settings.escaped = true
	get_tree().paused = false
	if game and not game.puppet:
		net.send("end", [s, won, night, report])
		if won and night < 5:
			settings.unlocked = maxi(settings.unlocked, night + 1)
	save()
	var p := open_panel("end", 0.93)
	var v := column(p, Vector2(140, 40), 12)
	text(v, s, 38, PAPER if won else RED)
	text(v, "SHIFT SUMMARY", 24, Color8(255, 210, 90))
	text(v, report, 19)
	if net.joined:
		text(v, "Waiting for the host...", 22, Color8(255, 210, 90))
	elif won and night < 5:
		button(v, "NEXT NIGHT", func(): start_night(night + 1))
	elif not won:
		button(v, "TRY NIGHT %d AGAIN" % night, func(): start_night(night))
	button(v, "MAIN MENU", show_menu)

# ------------------------------------------------------------------ ID check
func photo(id: int) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	var vp := SubViewport.new()
	vp.size = Vector2i(130, 150)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	box.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color8(120, 150, 175)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.85
	we.environment = env
	vp.add_child(we)
	var body := People.build(People.all()[id], vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.78
	cam.position = Vector3(0, 1.6 * body.get_meta("tall"), 4)
	vp.add_child(cam)
	cam.current = true
	return box

func wrapped(parent: Node, s: String, size: int, color := PAPER) -> Label:
	var l := text(parent, s, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	return l

# what the station knows about whoever's name is on the card
func record(name: String) -> String:
	var r = People.find(name)
	if r == null:
		return "STATION RECORDS: nobody by that name."
	return "STATION RECORDS: %s\nBorn %s   Usual: %s   Car: %s\nJob: %s   Heading: %s" % [r.name, r.born, r.item, r.car, r.job, r.place]

# is it the friend (on the other computer) who asked for this screen?
func for_friend() -> bool:
	return game and not game.puppet and game.player != game.host

func open_inspect(c) -> void:
	if not c:
		return
	if for_friend():
		game.player.inspect = c
		game.player.frozen = true
		FX.talk(c.node)
		net.send_to(game.player, "inspect", [{"line": c.line, "card": c.card, "answers": c.answers, "channel": c.channel, "at": c.node.position}])
		return
	inspecting = c
	if c.has("node"):
		FX.talk(c.node)
		c.at = c.node.position
	var p := open_panel("inspect", 0.0)
	game.player.look_at_point(c.at + Vector3(0, 1.45, 0))
	game.player.rotation.y -= 0.38        # keep their face left of the card
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.12, 0.95)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	p.add_child(card)
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -600
	card.offset_right = -12
	card.offset_top = 8
	card.offset_bottom = -8
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	wrapped(v, "\"%s\"" % c.line, 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	row.add_child(photo(c.card.photo))
	text(row, "STATE ID\nName:  %s\nBorn:  %s\nExpires:  %s\nNo:  %s" % [c.card.name, c.card.born, c.card.expires, c.card.number], 18)
	var answer := wrapped(v, "Tonight is 23 DEC 2026. You only get %d questions, so choose." % QUESTIONS_EACH, 17, Color8(255, 210, 90))
	answer.custom_minimum_size.y = 76
	asked = []
	for i in 5:
		var q: String = People.Data.QUESTIONS[i]
		var reply: String = c.answers[i]
		var say := func():
			var used: Array = questions_used.get_or_add(c.card.number, [])
			if not i in used:
				if used.size() >= QUESTIONS_EACH:
					answer.text = "\"Enough questions. Are you serving me or not?\""
					return
				used.append(i)
			answer.text = "You: %s\n\"%s\"" % [q, reply]
			Lib.play(self, ["human1", "human2", "human3"][i % 3], -8.0)
			if c.has("node") and is_instance_valid(c.node):
				FX.talk(c.node)
		asked.append(say)
		button(v, "%d   %s" % [i + 1, q], say, 18)
	var show_record := func():
		var used: Array = questions_used.get_or_add(c.card.number, [])
		if not 5 in used:
			if used.size() >= QUESTIONS_EACH:
				answer.text = "\"Enough. Make up your mind.\""
				return
			used.append(5)
		answer.text = record(c.card.name)
	asked.append(show_record)
	button(v, "6   Look them up in the station records", show_record, 18)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 24)
	v.add_child(choices)
	button(choices, "[Y] HAND IT OVER" if c.channel == "house" else "[Y] SERVE", func(): answer_customer(true), 25).add_theme_color_override("font_color", Color8(110, 230, 130))
	button(choices, "[R] DRAW SWORD", draw_on_them, 25).add_theme_color_override("font_color", Color8(255, 90, 90))
	button(choices, "[Q] Back", close_panels, 18)

func draw_on_them() -> void:
	close_panels()
	game.player.look_at_point(inspecting.at + Vector3(0, 1.4, 0))
	if game.puppet:
		net.act("draw")
	elif not game.sword_out:
		game.Sword.toggle(game)
	hint("Click to strike. R puts the sword away.", 3.0)

func answer_customer(serve: bool) -> void:
	close_panels()
	if game.puppet:
		if serve:
			net.act("serve")
		return
	game.decide(serve, inspecting)

# ------------------------------------------------------------------ the till: giving change
var change := 0
func open_register() -> void:
	var c = game.customer
	if for_friend():
		game.player.frozen = true
		net.send_to(game.player, "register", [c.price, c.paid])
		return
	register_panel(c.price, c.paid)

func register_panel(price: int, paid: int) -> void:
	change = 0
	var p := open_panel("register", 0.95)
	var v := column(p, Vector2(330, 130), 16)
	text(v, "THE TILL", 40, Color8(255, 200, 70))
	text(v, "The total is $%d.   They gave you $%d." % [price, paid], 30)
	text(v, "Count their change and hand it over.", 20, Color8(150, 220, 255))
	var shown := text(v, "In your hand: $0", 44, Color8(140, 255, 150))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	v.add_child(row)
	for bill in [20, 10, 5, 1]:
		button(row, "+ $%d" % bill, func():
			change += bill
			shown.text = "In your hand: $%d" % change, 34)
	button(v, "Put it all back", func():
		change = 0
		shown.text = "In your hand: $0", 24)
	button(v, "[ HAND IT OVER ]", func(): give(change), 34)
	button(v, "[Q] Wait", close_panels, 20)

func give(amount: int) -> void:
	close_panels()
	if game.puppet:
		net.act("change", amount)
		return
	game.give_change(amount)

# ------------------------------------------------------------------ the office computer
var pc_tab := "Inbox"
var pc_view := {}
func open_pc() -> void:
	if for_friend():
		game.player.frozen = true
		net.send_to(game.player, "pc", [game.office.view()])
		return
	pc_panel(game.office.view())

func pc_do(what: String, i := 0, j := 0) -> void:
	if game.puppet:
		net.act("pc", [what, i, j])
		return
	game.office.act(what, i, j)
	pc_panel(game.office.view())

func box_style(color: Color, pad := 14, round := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(round)
	s.set_content_margin_all(pad)
	return s

func pc_panel(view: Dictionary) -> void:
	pc_view = view
	var p := open_panel("pc", 0.85)
	var screen := Panel.new()
	screen.add_theme_stylebox_override("panel", box_style(Color8(22, 40, 66), 0, 14))
	screen.position = Vector2(130, 50)
	screen.size = Vector2(1020, 620)
	p.add_child(screen)
	var top := HBoxContainer.new()
	top.position = Vector2(24, 14)
	top.add_theme_constant_override("separation", 30)
	screen.add_child(top)
	text(top, "OWL OS", 28, Color8(255, 200, 70))
	var unread: int = view.mails.filter(func(m): return not m.done).size()
	var todo: int = view.work.filter(func(w): return not w.done).size()
	for tab in [["Inbox", "Inbox (%d)" % unread], ["Work", "Paperwork (%d)" % todo], ["Net", "NightNet"]]:
		var b := button(top, tab[1], func():
			pc_tab = tab[0]
			pc_panel(pc_view), 24)
		if pc_tab == tab[0]:
			b.add_theme_color_override("font_color", Color.WHITE)
	text(top, "$%d" % view.money, 26, Color8(140, 255, 150))
	button(top, "[Q] Log off", close_panels, 22)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 70)
	scroll.size = Vector2(975, 530)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen.add_child(scroll)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 960
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	var card := func() -> VBoxContainer:
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", box_style(Color8(38, 62, 96)))
		v.add_child(c)
		var inner := VBoxContainer.new()
		c.add_child(inner)
		return inner
	var choices := func(into: VBoxContainer, what: String, i: int, options: Array):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 36)
		into.add_child(row)
		for j in options.size():
			button(row, "> " + options[j], func(): pc_do(what, i, j), 21).add_theme_color_override("font_color", Color8(255, 215, 110))
	match pc_tab:
		"Inbox":
			for i in view.mails.size():
				var m: Dictionary = view.mails[i]
				var c: VBoxContainer = card.call()
				text(c, "%s  -  %s" % [m.from, m.subject], 22, Color8(150, 220, 255))
				text(c, m.body, 19)
				if m.done:
					text(c, m.result, 19, Color8(140, 255, 150))
				else:
					choices.call(c, "reply", i, m.replies)
		"Work":
			for i in view.work.size():
				var w: Dictionary = view.work[i]
				var c: VBoxContainer = card.call()
				text(c, w.title, 22, Color8(150, 220, 255))
				text(c, w.body, 20)
				if w.done:
					text(c, w.result, 20, Color8(140, 255, 150))
				else:
					choices.call(c, "work", i, w.options)
		"Net":
			var c: VBoxContainer = card.call()
			text(c, "TONIGHT AT YOUR STATION", 22, Color8(255, 200, 70))
			text(c, view.rule, 20)
			c = card.call()
			text(c, "LUCKY OWL SCRATCH CARDS", 22, Color8(255, 200, 70))
			text(c, view.scratch, 20)
			button(c, "> Buy a card ($3)", func(): pc_do("scratch"), 22)
			c = card.call()
			text(c, "THE MIDNIGHT HERALD", 22, Color8(150, 220, 255))
			for line in view.news:
				text(c, line, 19)

# ------------------------------------------------------------------ fuse box puzzle
# the market counter
var haggle := {}            # what you are offering for each thing
var shop_says: Label

func open_shop() -> void:
	if game.player.banned > game.elapsed:
		return
	if for_friend():
		game.player.frozen = true
		net.send_to(game.player, "shop", [game.money, game.whip_owned, ""])
		return
	shop_panel(game.money, game.whip_owned)

func shop_panel(money: int, has_whip: bool, says := "") -> void:
	if panel_kind != "shop":
		haggle.clear()
	var p := open_panel("shop", 0.93)
	var v := column(p, Vector2(150, 90), 14)
	text(v, "NIGHT OWL MARKET", 40, Color8(255, 200, 70))
	text(v, "You have $%d.    - and + change your offer. Go too low and he throws you out." % money, 20)
	shop_says = text(v, says if says != "" else "\"What'll it be?\"", 24, Color8(150, 220, 255))
	for i in Store.ITEMS.size():
		var it: Array = Store.ITEMS[i]
		var id: String = it[0]
		var sold: bool = id == "whip" and has_whip
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		v.add_child(row)
		text(row, "%d  %s ($%d)\n     %s" % [i + 1, it[1], it[2], it[3]], 20).custom_minimum_size.x = 390
		var mine: int = haggle.get(id, it[2])
		var shown: Label
		var change := func(by: int):
			haggle[id] = clampi(haggle.get(id, it[2]) + by, 1, it[2])
			shown.text = "$%d" % haggle[id]
		button(row, " - ", change.bind(-1), 30).disabled = sold
		shown = text(row, "$%d" % mine, 28)
		shown.custom_minimum_size.x = 64
		button(row, " + ", change.bind(1), 30).disabled = sold
		button(row, "SOLD" if sold else "OFFER", func(): offer(id), 24).disabled = sold
	button(v, "[Q] Leave", close_panels, 22)

func offer(id: String, amount := -1) -> void:
	if amount < 0:
		amount = haggle.get(id, Store.item(id)[2])
	if game.puppet:
		net.act("offer", [id, amount])
		return
	var says := Store.offer(game, id, amount)
	if says == "":
		if panel_kind == "shop":
			close_panels()
	else:
		shop_panel(game.money, game.whip_owned, says)

# thrown out, whoever it was
func kicked(line: String) -> void:
	if for_friend():
		game.player.position = Store.DOOR_OUT
		net.send_to(game.player, "kicked", [line])
		return
	close_panels()
	game.player.position = Store.DOOR_OUT
	game.player.velocity = Vector3.ZERO
	banner(line, 3.0)

func open_fuses(count: int, linked: bool) -> void:
	if for_friend():
		game.player.frozen = true
		net.send_to(game.player, "fuses", [count, linked])
		return
	var p := open_panel("fuses", 0.75)
	var v := column(p, Vector2(330, 220), 20)
	text(v, "FUSE BOX: switch them ALL on", 34)
	if linked:
		text(v, "Old wiring: each switch also flips its neighbours.", 20, Color8(255, 210, 90))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	fuses = []
	for i in count:
		fuses.append(true)
	while not fuses.has(false):      # scramble with real moves so it can always be solved
		for k in count:
			if randf() < 0.55:
				flip(k, linked)
	var buttons: Array = []
	var refresh := func():
		for i in count:
			buttons[i].text = " ON " if fuses[i] else " OFF "
			buttons[i].modulate = Color(0.5, 1, 0.5) if fuses[i] else Color(1, 0.4, 0.4)
	for i in count:
		var b := Button.new()
		b.custom_minimum_size = Vector2(90, 120)
		b.add_theme_font_size_override("font_size", 26)
		row.add_child(b)
		buttons.append(b)
		b.pressed.connect(func():
			flip(i, linked)
			Lib.play(self, "switch")
			refresh.call()
			if not fuses.has(false):
				close_panels()
				if game.puppet:
					net.act("fuses")
				else:
					game.set_power(true))
	refresh.call()
	button(v, "[Q] Step back", close_panels, 22)

func flip(i: int, linked: bool) -> void:
	for k in ([i - 1, i, i + 1] if linked else [i]):
		if k >= 0 and k < fuses.size():
			fuses[k] = not fuses[k]

# ------------------------------------------------------------------ tuning the static away
func open_tuner() -> void:
	if for_friend():
		game.player.frozen = true
		net.send_to(game.player, "tuner", [])
		return
	var p := open_panel("tuner", 0.8)
	var v := column(p, Vector2(240, 120), 16)
	text(v, "CANCEL THE STATIC", 40, RED)
	text(v, "Slide your signal (A / D, or drag) until the two waves match. Then hold still.", 21)
	var screen := ColorRect.new()
	screen.color = Color8(12, 20, 18)
	screen.custom_minimum_size = Vector2(800, 220)
	v.add_child(screen)
	var lines: Array = []
	for c in [Color8(255, 80, 90), Color8(110, 255, 160)]:
		var l := Line2D.new()
		l.width = 4.0
		l.default_color = c
		screen.add_child(l)
		lines.append(l)
	var slider := HSlider.new()
	slider.min_value = 0.6
	slider.max_value = 1.6
	slider.step = 0.005
	var goal := randf_range(0.75, 1.45)
	slider.value = 1.1 if absf(goal - 1.1) > 0.15 else 0.65
	slider.custom_minimum_size = Vector2(800, 34)
	v.add_child(slider)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(800, 26)
	bar.max_value = 1.0
	bar.show_percentage = false
	v.add_child(bar)
	button(v, "[Q] Step back", close_panels, 22)
	var target := Lib.loop(screen, "tune", -20.0)
	target.pitch_scale = goal
	var tone := Lib.loop(screen, "tune", -20.0)
	tune = {"slider": slider, "goal": goal, "lines": lines, "bar": bar, "tone": tone, "held": 0.0, "time": 0.0}

func update_tuner(delta: float) -> void:
	var slider: HSlider = tune.slider
	slider.value += (float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))) * delta * 0.3
	tune.time += delta
	tune.tone.pitch_scale = slider.value
	var freqs := [tune.goal, slider.value]
	for k in 2:
		var pts := PackedVector2Array()
		for i in 161:
			pts.append(Vector2(i * 5.0, 110.0 + sin(i * 0.11 * freqs[k] * 2.2 - tune.time * 6.0) * 70.0))
		tune.lines[k].points = pts
	var close: bool = absf(slider.value - tune.goal) < 0.025
	tune.held = clampf(tune.held + (delta if close else -delta * 2.0), 0.0, 1.2)
	tune.bar.value = tune.held / 1.2
	if tune.held >= 1.2:
		close_panels()
		if game.puppet:
			net.act("tuned")
		elif game.static_left > 0.0:
			Monsters.end_static(game)

# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and game and panel_kind == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: int = event.physical_keycode
	if game and game.cutscene:
		return
	if panel_kind == "book":
		if key in [KEY_B, KEY_ESCAPE, KEY_Q]:
			close_book()
		elif key in [KEY_A, KEY_LEFT]:
			open_book(book_page - 1)
		elif key in [KEY_D, KEY_RIGHT]:
			open_book(book_page + 1)
		return
	if key == KEY_B and game and not game.over and panel_kind == "":
		open_book(0)
		return
	if key == KEY_ESCAPE:
		if panel_kind == "pause":
			resume()
		elif panel_kind in ["inspect", "fuses", "help", "tuner", "shop", "register", "pc"]:
			close_panels()
		elif game and not game.over and panel_kind == "":
			pause()
	elif panel_kind == "inspect":
		if key == KEY_Y:
			answer_customer(true)
		elif key == KEY_R:
			draw_on_them()
		elif key == KEY_Q:
			close_panels()
		elif key >= KEY_1 and key <= KEY_6:
			asked[key - KEY_1].call()
	elif panel_kind == "shop" and key >= KEY_1 and key <= KEY_4:
		offer(Store.ITEMS[key - KEY_1][0])
	elif panel_kind in ["fuses", "tuner", "shop", "register", "pc"] and key in [KEY_Q, KEY_E]:
		close_panels()

func _process(delta: float) -> void:
	if panel_kind == "tuner" and tune.has("tone"):
		update_tuner(delta)
	if menu_world:
		if secret and is_instance_valid(secret):     # it only shows itself now and then
			var beat := fmod(menu_time, 9.0)
			secret.modulate.a = sin((beat - 6.5) / 2.0 * PI) * (0.55 if randf() > 0.15 else 0.1) if beat > 6.5 and beat < 8.5 else 0.0
		menu_time += delta
		menu_mimic.scale = Vector3.ONE * (1.0 + sin(menu_time * 1.6) * 0.008)
		var creep := fmod(menu_time, 11.0)
		menu_mimic.rotation.z = sin(menu_time * 40.0) * 0.07 if creep > 10.3 else sin(menu_time * 0.5) * 0.05
		menu_mimic.get_node("Rig").attack = lerpf(0.55, 1.0, clampf(sin((creep - 9.0) * 1.8), 0.0, 1.0)) if creep > 9.0 else 0.55
		menu_lamp.light_energy = 0.5 if fmod(menu_time, 5.3) > 0.25 or randf() > 0.5 else 0.02
