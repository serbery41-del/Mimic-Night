extends SceneTree
func _initialize(): run()
func frames(n):
	for i in n: await process_frame
func run():
	var m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(10)
	var was = m.settings.duplicate(true)
	m.settings.mic = 0; m.settings.fullscreen = false; m.settings.name = "Mona"; m.settings.quality = 1; m.apply_settings(); m.close_panels()
	m.start_night(1); await frames(20)
	var g = m.game
	var cam := Camera3D.new(); cam.fov = 75; cam.far = 170; g.add_child(cam); cam.make_current()
	var total := Vector2.ZERO
	for view in [[Vector3(0,1.6,9), 0.0], [Vector3(0,1.6,9), PI], [Vector3(-6,1.6,28), PI], [Vector3(0,1.6,2), 0.0]]:
		cam.position = view[0]; cam.rotation.y = view[1]; await frames(4); await RenderingServer.frame_post_draw
		var d = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var p = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("view draws=", d, " tris=", p); total += Vector2(d, p)
	print("AVG draws=", int(total.x / 4), " tris=", int(total.y / 4), "  nodes=", g.get_child_count())
	for k in was: m.settings[k] = was[k]
	m.save(); quit()
