extends SceneTree
# drop button, store, sanity and ghosts, guide arrow, trickier ID checks
var m
var g
var fails := 0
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
func shot(n):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/s_%s.png" % n)
func run():
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(20)
	m.settings.mic = 0; m.settings.fullscreen = false; m.settings.name = "Sam"; m.settings.quality = 1; m.apply_settings(); m.close_panels()
	m.start_night(2); await frames(30); g = m.game; g.change_chance = 0.0; g.events.enabled = false
	g.long_timer = 999.0; g.next_customer = 999.0; g.next_thief = 999.0; g.light_times.clear()
	for x in g.monsters.filter(func(x): return x.type == "biter"): g.monsters.erase(x)
	check("arrow has somewhere to send you", g.guide_data.size() == 2)
	# the market across the street
	var St = load("res://store.gd")
	await stand(Vector3(-6.0, 0.05, 33.5), St.USE_AT); await frames(200); await shot("store")
	g.money = 60; g.player.sanity = 20.0; await stand(Vector3(-6.0, 0.05, 35.4), St.USE_AT); await use()
	check("market: counter opens", m.panel_kind == "shop"); await frames(20); await shot("shop")
	g.deals.clear(); var d: Dictionary = St.deal(g, "soda"); d.floor = 5
	m.offer("soda", 4); await frames(3)
	check("haggle: low offer gets a counter-offer", m.panel_kind == "shop" and g.money == 60 and m.shop_says.text.contains("Call it"))
	m.offer("soda", 5); await frames(3)
	check("haggle: fair offer is taken", g.money == 55 and g.player.sanity > 50.0 and m.panel_kind == "")
	await use(); m.offer("coffee", 3); await frames(5)
	check("haggle: insulting offer gets you thrown out", not St.inside(g.player.position) and g.money == 55 and g.player.banned > g.elapsed)
	await stand(Vector3(-6.0, 0.05, 34.0), St.USE_AT); await frames(5)
	check("haggle: he will not let you back in yet", not St.inside(g.player.position))
	g.player.banned = 0.0
	g.player.sanity = 40.0; await stand(Vector3(-6, 0.05, 34), St.USE_AT); await frames(60)
	check("market: safe inside", g.player.sanity >= 39.9)
	# the way there goes through the door
	var at := Vector3(0, 0, 0)
	for i in 400:
		var nx: Vector3 = g.route(at, St.USE_AT); at = at.move_toward(nx, 0.2)
	check("route: station to the market counter", g.flat_dist(at, St.USE_AT) < 0.5)
	await stand(Vector3(2.0, 0.05, 13.0), Vector3(-7, 2.0, 31)); g.player.torch.visible = true; await frames(20); await shot("land"); g.player.torch.visible = false
	# outside
	g.player.sanity = 40.0; await stand(Vector3(0, 0.05, 9), Vector3(0, 1.4, 20)); await frames(240)
	check("outside: sanity comes back", g.player.sanity > 50.0)
	# drop and pick up
	var take = g.uses.filter(func(u): return u.has("trip") and u.trip == 0 and u.node.visible)[0]
	take.act.call(); await frames(3)
	var held: String = g.carry
	await stand(Vector3(-10.0, 0.05, 2.0), Vector3(-10.0, 0.3, 0)); await frames(20)
	check("arrow points at the delivery spot", g.guide_data[1] == take.job.put); 
	g.drop_item(); await frames(5)
	check("drop: hands empty, thing on the floor", g.carry == "" and g.player.held.is_empty() and g.dropped.size() == 1)
	await stand(Vector3(-10.0, 0.05, 2.0), g.dropped[0].node.position + Vector3(0, 0.3, 0)); await use()
	check("drop: picked back up", g.carry == held and g.dropped.is_empty() and not g.player.held.is_empty())
	g.drop_item(); await frames(3); g.drop_item()
	# arrow view
	await stand(Vector3(2.0, 0.05, 2.0), Vector3(-6, 0.6, 2.5)); await frames(40); await shot("arrow")
	# ghosts
	g.player.sanity = 5.0; g.money = 0; g.mind.wait = 0.0; await stand(Vector3(0, 0.05, 12), Vector3(0, 1.3, 22)); g.player.sanity = 5.0; await frames(5)
	check("ghost appears at low sanity", is_instance_valid(g.mind.ghost))
	check("ghosts are not real monsters", not g.has_monster("chaser") and g.scares == 0)
	await frames(30); await shot("ghost")
	g.player.sanity = 90.0; await frames(5)
	check("ghost goes when you recover", not is_instance_valid(g.mind.ghost))
	# customers
	var tells := {}
	for i in 60:
		var c: Dictionary = g.make_customer({"mimic": true, "channel": "house"})
		tells[c.tells[0]] = true
		if c.tells[0] == "expired": assert(c.card.expires.ends_with("2026"))
		if c.tells[0] == "photo": assert(c.card.photo != c.person.id)
		c.node.queue_free()
	check("mimics use one mistake each", tells.size() >= 4)
	g.next_customer = 0.0; g.handled = 0; await frames(900)
	if g.customer and g.customer.ready:
		m.open_inspect(g.customer); await frames(10)
		for i in 5: m.asked[i].call()
		await shot("inspect")
		check("only three questions", m.questions_used[g.customer.card.number].size() == 3)
		m.close_panels()
	else:
		check("customer arrived", false)
	print("EXTRAS DONE, failures: ", fails)
	m.settings.name = ""; m.save(); quit()
