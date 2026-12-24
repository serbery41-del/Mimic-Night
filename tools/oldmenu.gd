extends SceneTree
func _initialize(): run()
func run():
	var m = load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 60: await process_frame
	m.settings.fullscreen = false; m.close_panels(); m.show_menu()
	for i in 90: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../previews/raw_menu_now.png")
	quit()
