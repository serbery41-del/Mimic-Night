extends SceneTree
func _initialize(): run()
func run():
	var world := Node3D.new(); root.add_child(world)
	var we := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.05, 0.055, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.45, 0.5, 0.75); env.ambient_light_energy = 0.55; we.environment = env; world.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.6, 0.6, 0); sun.light_energy = 1.1; sun.light_color = Color(1.0, 0.9, 0.78); world.add_child(sun)
	var rim := DirectionalLight3D.new(); rim.rotation = Vector3(-0.4, 2.6, 0); rim.light_energy = 0.9; rim.light_color = Color(0.45, 0.6, 1.0); world.add_child(rim)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.0; cam.position = Vector3(0, 0.98, 6); world.add_child(cam)
	var names := [["", "NOW"], ["A_raincoat", "A  Raincoat"], ["B_clerk", "B  Clerk"], ["C_survivor", "C  Survivor"]]
	var ui := CanvasLayer.new(); root.add_child(ui)
	for i in 4:
		var path: String = "res://models/player_raincoat.glb" if names[i][0] == "" else ProjectSettings.globalize_path("res://").path_join("../previews/clerks/%s.glb" % names[i][0])
		var n: Node3D
		if names[i][0] == "":
			n = load("res://lib.gd").model("player_raincoat", world)
		else:
			var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(path, st); n = doc.generate_scene(st); world.add_child(n)
		n.position.x = -1.98 + i * 1.32; n.rotation.y = -0.3
		var l := Label.new(); l.text = names[i][1]; l.add_theme_font_size_override("font_size", 30); l.position = Vector2(i * 317 + 60, 650); l.size = Vector2(240, 40); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ui.add_child(l)
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../previews/characters.png")
	quit()
