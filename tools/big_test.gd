extends SceneTree
var m
var g
var fails := 0
var cam: Camera3D
func _initialize(): run()
func frames(n):
	for i in n: await physics_frame
func check(name: String, ok: bool):
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok: fails += 1
func stand(at: Vector3, look: Vector3):
	g.player.position = at; g.player.velocity = Vector3.ZERO; g.player.look_at_point(look); await frames(4)
func use():
	g.update_use(); g.press_use(); await frames(3)
func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call(): return true
		await physics_frame
	return cond.call()
func shot(n):
	if DisplayServer.get_name() == "headless": return
	await frames(4); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/b_%s.png" % n)
func view(n, at: Vector3, look: Vector3):
	await stand(at, look); await frames(10); await shot(n)
func run():
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(20)
	m.settings.mic = 0; m.settings.fullscreen = false; m.settings.owls = []; m.settings.gold = false; m.settings.skin = [1, 0, 1, 1, 0, 0]; m.close_panels()
	m.show_menu(); await frames(20); await shot("menu")
	m.show_wardrobe(); await frames(40); await shot("wardrobe")
	check("wardrobe: opens", m.panel_kind == "wardrobe")
	m.start_night(2); await frames(20); g = m.game
	g.events.enabled = false; g.change_chance = 0.0; g.long_timer = 9999.0; g.crawl_timer = 9999.0; g.static_timer = 9999.0; g.listener_timer = 9999.0; g.moth_timer = 9999.0; g.baits = 0; g.light_times.clear(); g.next_customer = 9999.0
	# customer arrives by car and walks back to it
	g.queue = [{"mimic": false, "channel": "counter"}]; g.next_customer = 0.0
	await stand(Vector3(2.0, 0.05, 13.0), Vector3(7, 0.8, 9)); await until(func(): return g.customer != null, 5)
	var c: Dictionary = g.customer
	await until(func(): return c.node.visible, 8)
	check("arrive: parks and gets out", c.vehicle != null and c.node.visible and c.node.position.distance_to(c.door) < 1.5)
	await frames(40); await shot("arrive")
	check("arrive: reaches the counter", await until(func(): return c.ready, 15))
	await stand(Vector3(2.0, 0.05, 13.0), Vector3(4, 0.8, 7)); g.decide(true); await frames(150); await shot("leaving")
	check("leave: walks out, not gone at once", is_instance_valid(c.node) and c.node.position.z > 3.0)
	var car: Node3D = c.vehicle
	check("leave: gets to the car", await until(func(): return not is_instance_valid(c.node), 12))
	await frames(20); check("leave: the car is still there, driving off", is_instance_valid(car))
	check("leave: the car goes", await until(func(): return not is_instance_valid(car), 15))
	g.queue = [{"mimic": false, "channel": "drive"}]; g.handled = 0; g.next_customer = 0.0
	await until(func(): return g.customer != null and g.customer.ready, 20)
	c = g.customer; check("drive-thru: arrives", c != {} and c.ready); g.decide(true); await frames(400)
	check("drive-thru: walks back and drives off", not is_instance_valid(c.node) and not is_instance_valid(c.vehicle))
	# fishing
	var S = load("res://scenery.gd"); var A = g.activities
	await stand(S.DOCK_END + Vector3(0, 0.1, -1.6), S.DOCK_END + Vector3(0, 0.6, 0.3)); await use()
	check("fishing: line in the water", A.cast > 0.0 and A.bobber != null)
	await view("lake", S.DOCK_END + Vector3(0, 0.1, -4.0), S.DOCK_END + Vector3(0, 0.2, 5))
	await stand(S.DOCK_END + Vector3(0, 0.1, -1.6), S.DOCK_END + Vector3(0, 0.6, 0.3))
	await until(func(): return A.bite > 0.0, 10); var money: int = g.money; await use()
	check("fishing: caught and paid", g.money > money and A.bobber == null)
	# owls
	await stand(A.OWLS[0] + Vector3(0, 0.05, -1.6), A.OWLS[0] + Vector3(0, 0.5, 0)); await shot("owl"); money = g.money; await use()
	check("owl: collected and remembered", g.money == money + 10 and m.settings.owls == [0])
	for i in range(1, 8): A.take(i)
	check("owl: all eight unlock gold", m.settings.gold)
	# campfire, mast
	g.player.sanity = 30.0; await view("camp", S.CAMP + Vector3(1.5, 0.05, 5.5), S.CAMP + Vector3(0, 0.8, 0)); await stand(S.CAMP + Vector3(0, 0.05, 2.0), S.CAMP); await frames(180)
	check("campfire: warms you", g.player.sanity > 45.0)
	await stand(S.MAST + Vector3(0, 0.05, -1.9) * 1.0 + Vector3(0, 0, 3.6), S.MAST + Vector3(0, 0.9, 0)); await use()
	check("mast: radio answers once", A.mast_used)
	# scooter
	await stand(Vector3(-6, 0.05, 10), Vector3(-6, 1.2, 40)); var ev := InputEventKey.new(); ev.physical_keycode = KEY_V; ev.pressed = true
	g.player.frozen = false; g.player._input(ev); await frames(5); await shot("scooter")
	check("scooter: V gets on", g.player.riding)
	g.player._input(ev); check("scooter: V gets off", not g.player.riding)
	# you can get everywhere on foot
	for t in [["lake", Vector3(-68, 0, 58)], ["camp", S.CAMP + Vector3(0, 0, 3)], ["mast", S.MAST + Vector3(0, 0, -5)], ["graves", Vector3(-4, 0, -50)], ["motel", Vector3(-78, 0, 8)]]:
		var from: Vector3 = {"lake": Vector3(-24, 0, 34), "camp": Vector3(-24, 0, -10), "mast": Vector3(-6, 0, 46), "graves": Vector3(-20, 0, -16), "motel": Vector3(-24, 0, 22)}[t[0]]
		g.player.position = from + Vector3(0, 0.05, 0)
		for i in 900:
			var d: Vector3 = t[1] - g.player.position; d.y = 0
			if d.length() < 1.0: break
			g.player.velocity = d.normalized() * 8.0; g.player.move_and_slide(); g.player.position.y = 0.05; await physics_frame
		check("trail: can walk to the " + t[0], g.flat_dist(g.player.position, t[1]) < 2.0)
	await view("motel", Vector3(-70, 0.05, 12), Vector3(-86, 1.8, 6))
	await view("graves", Vector3(-3, 0.05, -46), Vector3(-4, 0.8, -60))
	await view("front", Vector3(7, 0.05, 19), Vector3(-2, 1.8, 4))
	await view("inside", Vector3(5.6, 0.05, 2.6), Vector3(-3, 0.9, 1.5))
	await view("market", Vector3(-1, 0.05, 25), Vector3(-7, 2.0, 34))
	cam = Camera3D.new(); g.add_child(cam); cam.far = 400.0; cam.fov = 55; cam.make_current(); g.env.fog_enabled = false; g.env.ambient_light_energy = 1.0
	cam.position = Vector3(30, 95, 130); cam.look_at(Vector3(-40, 0, 5)); await frames(10); await shot("aerial")
	print("BIG DONE, failures: ", fails); quit()
