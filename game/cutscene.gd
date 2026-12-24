extends Node3D
# the two short films: the manager hands you the job, and the drive home

const Lib := preload("res://lib.gd")

var g
var kind := "intro"
var cam: Camera3D
var t := 0.0
var step := -1
var steps: Array = []       # [seconds, camera from, camera to, look at, line]
var made: Array = []
var boss: Node3D
var booklet: Node3D
var truck: Node3D
var line: Label
var layer: CanvasLayer
var done: Callable
var finished := false

func _ready() -> void:
	set_meta("static", true)      # co-op friends play their own copy
	g.cutscene = self
	g.player.frozen = true
	cam = Camera3D.new()
	cam.fov = 58
	add_child(cam)
	cam.make_current()
	layer = CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	for top in [true, false]:       # cinema bars
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 0.87
		bar.anchor_bottom = 0.11 if top else 1.0
		layer.add_child(bar)
	line = Label.new()
	line.add_theme_font_size_override("font_size", 24)
	line.add_theme_color_override("font_outline_color", Color.BLACK)
	line.add_theme_constant_override("outline_size", 6)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.anchor_left = 0.1
	line.anchor_right = 0.9
	line.anchor_top = 0.74
	line.anchor_bottom = 0.86
	layer.add_child(line)
	var skip := Label.new()
	skip.text = "Space: next    Esc: skip"
	skip.modulate.a = 0.55
	skip.position = Vector2(20, 24)
	layer.add_child(skip)
	g.ui.hud_box.visible = false
	g.ui.banner_label.text = ""
	if kind == "intro":
		setup_intro()
	else:
		setup_ending()
	advance()

func prop(file: String, pos: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := Lib.model(file, self, pos, yaw, size)
	made.append(n)
	return n

func setup_intro() -> void:
	var who: String = g.ui.settings.name
	boss = prop("manager", Vector3(1.6, 0, 2.6), -PI / 2 - 0.1)
	boss.get_node("Rig").posed = true
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.2, 2.2, 3.4)
	fill.light_energy = 0.7
	fill.omni_range = 5.0
	add_child(fill)
	booklet = Node3D.new()
	add_child(booklet)
	booklet.position = Vector3(1.3, 1.0, 2.9)
	booklet.visible = false
	booklet.rotation.y = -PI / 2
	Lib.box(booklet, Vector3.ZERO, Vector3(0.28, 0.36, 0.06), Color(0.42, 0.05, 0.06), false)
	Lib.box(booklet, Vector3(0.01, 0, 0.0), Vector3(0.27, 0.34, 0.045), Color(0.85, 0.8, 0.65), false)
	Lib.label(booklet, Vector3(0, 0.04, 0.036), "NIGHT\nMANUAL", 0.0011, Color(1.0, 0.85, 0.4))
	var head := Vector3(1.6, 1.72, 2.6)
	steps = [
		[4.5, Vector3(-3.2, 2.3, 4.2), Vector3(-2.2, 1.9, 3.9), Vector3(1.6, 1.2, 2.4), "Route 9 Gas & Go.  11:52 PM."],
		[5.0, Vector3(-1.2, 1.7, 3.3), Vector3(-0.9, 1.7, 3.2), head, "MANAGER: There you are, %s. The new night shift. Wonderful." % who],
		[6.0, Vector3(-0.8, 1.8, 3.8), Vector3(-0.6, 1.8, 3.6), head, "MANAGER: The job is easy. Serve the customers. Do the chores on your list. Stay until six."],
		[6.0, Vector3(-0.6, 1.9, 1.4), Vector3(-0.5, 1.9, 1.6), head, "MANAGER: Some customers are... not customers. Check every ID. There's a sword for those."],
		[6.0, Vector3(-0.8, 1.65, 3.0), Vector3(-0.6, 1.6, 3.0), Vector3(1.4, 1.45, 2.8), "MANAGER: Here. Take the book. It tells you what each visitor does, and how to live through it."],
		[5.5, Vector3(-0.1, 1.55, 3.0), Vector3(0.0, 1.55, 3.0), Vector3(1.4, 1.3, 2.9), "MANAGER: New night, new pages. Press B to read it. I'd read it if I were you."],
		[4.0, Vector3(-0.2, 1.8, 2.75), Vector3(0.3, 1.8, 2.7), head, "MANAGER: Oh. And %s? Don't forget to clock out." % who],
	]

func setup_ending() -> void:
	g.jobs.truck.visible = false
	g.set_power(true)
	truck = prop("truck", Vector3(13, 0, 14), PI / 2)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.25, 0.15)
	lamp.light_energy = 1.6
	lamp.omni_range = 5.0
	lamp.position = Vector3(-1.2, 1.2, 0)
	add_child(lamp)
	lamp.reparent(truck, false)
	# three who were not on tonight's schedule, watching you go
	for w in [["krampus", Vector3(6.8, 0, 11.6)], ["grim_reaper", Vector3(6.8, 0, 14.9)], ["porcelain_doll", Vector3(7.2, 0, 13.3)]]:
		var m := prop(w[0], w[1], PI / 2)
		m.get_node("Rig").posed = true
	var glow := OmniLight3D.new()
	glow.position = Vector3(9.6, 2.6, 13.2)
	glow.light_color = Color(0.55, 0.65, 1.0)
	glow.light_energy = 2.6
	glow.omni_range = 7.0
	add_child(glow)
	Lib.play(g, "car", 2.0, 0.8)
	steps = [
		[5.0, Vector3(9.0, 2.6, 18.5), Vector3(14.0, 2.4, 18.0), Vector3(19, 1, 14), "The engine catches. You don't look back."],
		[4.0, Vector3(20.0, 2.2, 17.0), Vector3(22.0, 2.0, 16.5), Vector3(27, 1, 14), ""],
		[6.0, Vector3(16.0, 2.0, 15.0), Vector3(13.0, 1.8, 14.0), Vector3(7, 1.6, 13), ""],
		[4.5, Vector3(13.0, 1.9, 13.6), Vector3(11.6, 1.8, 13.4), Vector3(7, 1.6, 13.2), "..."],
	]

func advance() -> void:
	step += 1
	t = 0.0
	if step >= steps.size():
		finish()
		return
	var s: Array = steps[step]
	line.text = s[4]
	if kind == "intro":
		if step > 0:
			Lib.play(self, ["human1", "human2", "human3"][step % 3], -4.0, 0.72)
			boss.get_node("Rig").talk_time = 2.5
		if step == 4:
			booklet.visible = true
			var tw := create_tween()
			tw.tween_property(booklet, "position", Vector3(0.75, 1.35, 2.95), 2.2).set_trans(Tween.TRANS_SINE)
			Lib.play(self, "paper", 2.0)
	elif step == 2:
		truck.visible = false
		Lib.play(self, "heart", 2.0)
	elif step == 3:
		Lib.play(self, "weird", 4.0, 0.6)

func _process(delta: float) -> void:
	if finished:
		return
	t += delta
	var s: Array = steps[step]
	var k := smoothstep(0.0, 1.0, t / s[0])
	var from: Vector3 = s[1]
	cam.position = from.lerp(s[2], k)
	cam.look_at(s[3])
	if kind == "ending" and step < 2:
		truck.position.x += delta * (1.2 + step * 3.0 + t * 0.7)
	if t >= s[0]:
		advance()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			advance()
		elif event.physical_keycode == KEY_ESCAPE:
			finish()
		get_viewport().set_input_as_handled()

func finish() -> void:
	if finished:
		return
	finished = true
	g.cutscene = null
	g.ui.hud_box.visible = true
	g.player.camera.make_current()
	g.player.frozen = false
	if kind == "intro":
		g.ui.banner("NIGHT %d\n12:00 AM" % g.night, 3.0)
		g.ui.hint("[B] Read the manual the manager gave you.", 8.0)
	if done.is_valid():
		done.call()
	queue_free()
