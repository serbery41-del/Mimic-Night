extends SceneTree
# PREVIEW ONLY: a main menu that hides the game. Not applied.
func _initialize(): run()
func frames(n):
	for i in n: await process_frame
func run():
	var m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(20)
	m.settings.mic = 0; m.settings.fullscreen = false; m.settings.escaped = false; m.settings.skin = [0, 0, 0, 0, 0]; m.close_panels(); m.show_menu(); await frames(5)
	m.menu_box.visible = false
	var keep := OmniLight3D.new(); m.menu_world.add_child(keep); keep.light_energy = 0.0
	m.menu_lamp = keep
	var i := 0
	for c in m.menu_world.get_children():
		if c is WorldEnvironment:
			c.environment.ambient_light_energy = 0.015
		elif c is OmniLight3D and c != keep:
			c.light_energy = [0.16, 0.35, 0.22][mini(i, 2)]
			i += 1
	var black := StandardMaterial3D.new()      # the monster: nothing but its eyes
	black.albedo_color = Color.BLACK; black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi in m.menu_mimic.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Blob" or not mi.mesh is ArrayMesh:
			mi.visible = false
			continue
		for k in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(k)
			if not (mat is StandardMaterial3D and mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
				mi.set_surface_override_material(k, black)
	var ui := CanvasLayer.new(); ui.layer = 5; root.add_child(ui)
	var title = m.text(ui, "MIMIC", 118, Color(0.93, 0.91, 0.86)); title.position = Vector2(64, 60)
	title.add_theme_color_override("font_shadow_color", Color(0.75, 0.05, 0.1)); title.add_theme_constant_override("shadow_offset_x", 6); title.add_theme_constant_override("shadow_offset_y", 5)
	var sub = m.text(ui, "N I G H T   S H I F T", 32, Color(0.7, 0.1, 0.12)); sub.position = Vector2(70, 208)
	var y := 310.0
	for n in ["CONTINUE", "NEW SHIFT", "CO-OP", "WARDROBE", "SETTINGS", "QUIT"]:
		var a = m.text(ui, n, 30, Color.WHITE if y == 310.0 else Color(0.5, 0.48, 0.55)); a.position = Vector2(92, y)
		if y == 310.0:
			var bar := ColorRect.new(); bar.color = Color(0.85, 0.12, 0.16); bar.position = Vector2(68, y + 6); bar.size = Vector2(8, 32); ui.add_child(bar)
		y += 54.0
	await frames(60); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../previews/menu_hidden.png")
	quit()
