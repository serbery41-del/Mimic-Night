extends SceneTree
# renders the PROPOSED main menu and map so they can be approved. Nothing here ships in the game.
var m
var g
var cam: Camera3D
var Lib
func _initialize(): run()
func frames(n):
	for i in n: await process_frame
func shot(n):
	await frames(20); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../previews/raw_%s.png" % n)
func aerial(pos: Vector3, at: Vector3, fov: float):
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.near = 0.1
	cam.position = pos; cam.fov = fov; cam.look_at(at)
func plan():
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 66.0; cam.near = 36.9; cam.far = 80.0
	cam.position = Vector3(-4, 40, 15); cam.rotation = Vector3(-PI / 2, 0, 0)

func tree(at: Vector3, s: float):
	Lib.box(g, at + Vector3(0, 0.7 * s, 0), Vector3(0.3, 1.4, 0.3) * s, Color(0.3, 0.19, 0.12), false)
	for i in 3:
		var c := MeshInstance3D.new()
		var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = (1.5 - i * 0.35) * s; cone.height = 1.7 * s; cone.radial_segments = 8
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.08, 0.26 + i * 0.04, 0.2); mat.roughness = 1.0
		cone.material = mat; c.mesh = cone; c.position = at + Vector3(0, (1.8 + i * 0.85) * s, 0); g.add_child(c)
func flat(at: Vector3, size: Vector2, col: Color, y := 0.04):
	Lib.box(g, Vector3(at.x, y, at.z), Vector3(size.x, 0.03, size.y), col, false)
func streetlamp(at: Vector3, col := Color(1.0, 0.72, 0.38)):
	Lib.box(g, at + Vector3(0, 2.0, 0), Vector3(0.14, 4.0, 0.14), Color(0.16, 0.17, 0.2), false)
	Lib.box(g, at + Vector3(0, 4.05, 0), Vector3(0.6, 0.16, 0.6), col, false, true)
	var l := OmniLight3D.new(); l.position = at + Vector3(0, 3.6, 0); l.light_color = col; l.light_energy = 2.2; l.omni_range = 9.0; g.add_child(l)

func dress():
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	# pine forest all around
	for i in 260:
		var p := Vector3(rng.randf_range(-42, 36), 0, rng.randf_range(-30, 62))
		if p.x > -27 and p.x < 22 and p.z > -16 and p.z < 48: continue
		if p.x > 22 and p.z > -14 and p.z < 36: continue
		tree(p, rng.randf_range(0.8, 1.5))
	# pavements, parking bays, paths
	var stone := Color(0.42, 0.42, 0.46)
	flat(Vector3(-7, 0, 6.6), Vector2(30, 2.4), stone)
	flat(Vector3(-6, 0, 29.3), Vector2(22, 2.4), stone)
	flat(Vector3(-17, 0, 12), Vector2(11, 7), Color(0.14, 0.14, 0.17), 0.035)
	for i in 5: flat(Vector3(-21.5 + i * 2.2, 0, 12), Vector2(0.12, 4.5), Color(0.9, 0.9, 0.85), 0.055)
	# grass verges, hedges, flower beds
	for v in [[Vector3(-25, 0, 16), Vector2(4, 22)], [Vector3(12, 0, 34), Vector2(10, 14)], [Vector3(-21, 0, 36), Vector2(8, 14)]]:
		flat(v[0], v[1], Color(0.11, 0.28, 0.17), 0.03)
		for i in 26:
			Lib.ball(g, v[0] + Vector3(rng.randf_range(-0.45, 0.45) * v[1].x, 0.2, rng.randf_range(-0.45, 0.45) * v[1].y), rng.randf_range(0.22, 0.45), [Color(0.12, 0.4, 0.22), Color(0.16, 0.45, 0.2), Color(0.8, 0.35, 0.5), Color(0.95, 0.8, 0.3)][rng.randi() % 4])
	for x in [-22.0, -12.0, -2.0, 9.0]: streetlamp(Vector3(x, 0, 28.4))
	for x in [-23.0, -12.0, 12.0]: streetlamp(Vector3(x, 0, 6.8), Color(0.55, 0.75, 1.0))
	# picnic corner
	for at in [Vector3(11, 0, 33), Vector3(14, 0, 37)]:
		Lib.box(g, at + Vector3(0, 0.75, 0), Vector3(1.8, 0.1, 0.9), Color(0.55, 0.36, 0.2), false)
		for s in [-1, 1]: Lib.box(g, at + Vector3(0, 0.45, s * 0.75), Vector3(1.8, 0.08, 0.3), Color(0.55, 0.36, 0.2), false)
		Lib.box(g, at + Vector3(0, 1.7, 0), Vector3(0.08, 1.9, 0.08), Color(0.3, 0.3, 0.35), false)
		Lib.box(g, at + Vector3(0, 2.7, 0), Vector3(2.0, 0.14, 2.0), Color(0.85, 0.2, 0.2), false)
	# neon roof signs and a billboard
	var roof_sign = Lib.label(g, Vector3(0, 4.6, 5.3), "LAST STOP GAS", 0.022, Color(1.0, 0.35, 0.3))
	roof_sign.name = "RoofSign"
	Lib.label(g, Vector3(-14, 4.3, 5.3), "DINER  24H", 0.018, Color(0.35, 0.95, 1.0))
	Lib.box(g, Vector3(13, 4.2, 24), Vector3(6.4, 2.8, 0.2), Color(0.95, 0.85, 0.6), false)
	Lib.label(g, Vector3(13, 4.2, 23.8), "ARE YOU SURE\nTHAT'S YOU?", 0.012, Color(0.6, 0.05, 0.1), PI)
	Lib.label(g, Vector3(13, 4.2, 24.2), "LAST STOP GAS\nOPEN ALL NIGHT", 0.012, Color(0.1, 0.1, 0.3))
	for s in [-2.6, 2.6]: Lib.box(g, Vector3(13 + s, 1.4, 24), Vector3(0.2, 2.8, 0.2), Color(0.2, 0.2, 0.2), false)

func run():
	Lib = load("res://lib.gd")
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(10)
	m.settings.mic = 0; m.settings.fullscreen = false; m.close_panels()
	m.start_night(1); await frames(10); g = m.game
	g.events.enabled = false; g.over = true; g.player.visible = false; g.player.torch.visible = false
	m.ui.visible = false
	cam = Camera3D.new(); g.add_child(cam); cam.make_current()
	var fog: bool = g.env.fog_enabled
	var amb: float = g.env.ambient_light_energy
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-1.0, 0.5, 0); sun.light_energy = 0.5; sun.light_color = Color(0.7, 0.8, 1.0); g.add_child(sun)
	g.env.fog_enabled = false; g.env.ambient_light_energy = 0.9
	plan(); await shot("plan")
	aerial(Vector3(22, 30, 58), Vector3(-6, 0, 14), 50.0); await shot("before")
	dress(); await shot("after")
	plan(); await shot("plan_after")
	# the proposed main menu: a live night scene at the station
	g.env.fog_enabled = fog; g.env.ambient_light_energy = amb * 1.2; sun.light_energy = 0.18
	Lib.model("player_raincoat", g, Vector3(4.6, 0, 16.6), 0.25)
	var mim = Lib.model("mimic_true", g, Vector3(5.9, 0, 14.6), 0.1, 1.2)
	mim.get_node("Rig").posed = true; mim.get_node("Rig").attack = 0.55
	for l in [[Vector3(3.4, 1.0, 18.4), Color(1.0, 0.75, 0.5), 1.6], [Vector3(7.4, 2.8, 14.0), Color(1.0, 0.15, 0.15), 3.0], [Vector3(3.0, 3.0, 14.5), Color(0.35, 0.55, 1.0), 2.0]]:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = 5.0; g.add_child(o)
	g.get_node("RoofSign").visible = false
	aerial(Vector3(3.2, 1.75, 21.8), Vector3(2.0, 2.0, 12), 56.0)
	var ui := CanvasLayer.new(); root.add_child(ui)
	var shade := TextureRect.new()
	var grad := Gradient.new(); grad.set_color(0, Color(0.02, 0.01, 0.05, 0.95)); grad.set_color(1, Color(0.02, 0.01, 0.05, 0.0))
	var tex := GradientTexture2D.new(); tex.gradient = grad; tex.width = 256; tex.height = 4
	shade.texture = tex; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; shade.size = Vector2(760, 720); ui.add_child(shade)
	var title = m.text(ui, "MIMIC", 118, Color(0.97, 0.95, 0.9)); title.position = Vector2(64, 22)
	title.add_theme_color_override("font_shadow_color", Color(0.9, 0.1, 0.15)); title.add_theme_constant_override("shadow_offset_x", 6); title.add_theme_constant_override("shadow_offset_y", 5)
	var sub = m.text(ui, "N I G H T   S H I F T", 34, Color8(255, 200, 70)); sub.position = Vector2(70, 168)
	var y := 240.0
	for item in [["CONTINUE", "Night 3  -  12:00 AM", true], ["NEW SHIFT", "Start from night one", false], ["CO-OP", "Up to 4 players", false]]:
		var card := Panel.new()
		var st = m.box_style(Color(0.85, 0.12, 0.16, 0.95) if item[2] else Color(0.1, 0.09, 0.17, 0.88), 0, 10)
		st.border_width_left = 8; st.border_color = Color8(255, 200, 70)
		card.add_theme_stylebox_override("panel", st); card.position = Vector2(64 + (18 if item[2] else 0), y); card.size = Vector2(400, 82); ui.add_child(card)
		var a = m.text(card, item[0], 32, Color.WHITE); a.position = Vector2(30, 8)
		var b = m.text(card, item[1], 17, Color(0.85, 0.82, 0.9)); b.position = Vector2(30, 50)
		y += 94.0
	var x := 64.0
	for n in ["TUTORIAL", "SETTINGS", "NAME", "QUIT"]:
		var card := Panel.new(); card.add_theme_stylebox_override("panel", m.box_style(Color(0.1, 0.09, 0.17, 0.88), 0, 8))
		card.position = Vector2(x, 532); card.size = Vector2(116, 48); ui.add_child(card)
		var a = m.text(card, n, 18, Color(0.85, 0.82, 0.9)); a.set_anchors_preset(Control.PRESET_FULL_RECT); a.size = card.size
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		x += 126.0
	var week = m.text(ui, "YOUR WEEK", 17, Color8(150, 220, 255)); week.position = Vector2(66, 606)
	for i in 5:
		var dot := Panel.new(); dot.add_theme_stylebox_override("panel", m.box_style(Color8(120, 220, 130) if i < 2 else (Color8(255, 200, 70) if i == 2 else Color(0.2, 0.19, 0.27)), 0, 8))
		dot.position = Vector2(66 + i * 62, 634); dot.size = Vector2(52, 52); ui.add_child(dot)
		var d = m.text(dot, str(i + 1), 24, Color.WHITE); d.size = dot.size; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	await frames(60); await shot("menu")
	quit()
