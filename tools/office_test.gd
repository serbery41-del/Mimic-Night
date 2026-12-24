extends SceneTree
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
func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call(): return true
		await physics_frame
	return cond.call()
func shot(n):
	if DisplayServer.get_name() == "headless": return
	await frames(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/o_%s.png" % n)
func serve(chance) -> Dictionary:
	g.change_chance = chance; g.queue = [{"mimic": false, "channel": "counter"}]; g.next_customer = 0.0
	await until(func(): return g.customer != null and g.customer.ready, 20)
	await stand(Vector3(5.2, 0.05, 1.2), g.customer.node.position + Vector3(0, 1.3, 0)); await use()
	await shot("inspect"); m.answer_customer(true); await frames(5)
	return g.customer if g.customer else {}
func run():
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(20)
	m.settings.mic = 0; m.settings.fullscreen = false; m.close_panels()
	# randomness: the line-up differs from night to night
	var seen := {}
	var firsts := {}
	for i in 14:
		m.start_night(2); await frames(3); g = m.game
		var s := ""
		for q in g.queue: s += ("M" if q.mimic else "p") + q.channel[0]
		seen[s + str(g.light_times.size())] = true; firsts[g.queue[0].mimic] = true
	check("random: 14 nights give many line-ups (%d)" % seen.size(), seen.size() >= 11)
	check("random: the first visitor can be either", firsts.size() == 2)
	m.start_night(2); await frames(20); g = m.game
	g.events.enabled = false; g.long_timer = 9999.0; g.crawl_timer = 9999.0; g.static_timer = 9999.0; g.listener_timer = 9999.0; g.moth_timer = 9999.0; g.baits = 0; g.light_times.clear()
	# change
	var c: Dictionary = await serve(1.0)
	check("change: till opens when they overpay", m.panel_kind == "register" and c.has("due") and c.due == c.paid - c.price)
	await shot("till")
	var before: int = g.money; var h: int = g.handled
	m.give(c.due); await frames(5)
	check("change: right amount serves them", g.handled == h + 1 and g.money >= before - c.due and g.customer == null)
	await frames(400)
	c = await serve(1.0); before = g.money; m.give(c.due - 1); await frames(5)
	check("change: shorting them costs money", g.money == maxi(before - 5, 0) and g.customer == null)
	await frames(400); g.money = 100
	c = await serve(1.0); before = g.money; m.give(c.due + 7); await frames(5)
	check("change: giving too much loses the extra", g.money == before - 7)
	await frames(400)
	c = await serve(1.0); m.close_panels(); await stand(Vector3(5.2, 0.05, 1.2), c.node.position + Vector3(0, 1.3, 0)); await use()
	check("change: you can reopen the till", m.panel_kind == "register")
	m.give(c.due); await frames(400)
	h = g.handled; c = await serve(0.0)
	check("change: exact money needs no till", g.handled == h + 1 and m.panel_kind == "")
	# office
	var at := Vector3(5.2, 0, 1.2)
	for i in 300: at = at.move_toward(g.route(at, Vector3(3.6, 0, -9.8)), 0.2)
	check("office: route from the counter", g.flat_dist(at, Vector3(3.6, 0, -9.8)) < 0.5)
	await stand(Vector3(6.1, 0.05, -3.6), Vector3(5.0, 1.2, -9)); await shot("door")
	Input.action_press("ui_up") if false else null
	g.player.position = Vector3(6.1, 0.05, -3.6)
	for i in 90:
		g.player.velocity = Vector3(0, 0, -3); g.player.move_and_slide(); await physics_frame
	check("office: you can walk through the door", g.player.position.z < -5.8)
	await stand(Vector3(3.3, 0.05, -7.0), Vector3(4.0, 0.9, -11)); await shot("office")
	await stand(Vector3(3.6, 0.05, -9.2), Vector3(3.6, 1.25, -10.8)); await shot("desk"); await use()
	check("office: computer opens", m.panel_kind == "pc" and g.office.mails.size() == 3 and g.office.work.size() == 3)
	await shot("inbox")
	g.money = 20
	m.pc_do("reply", 0, 0); await frames(3); check("pc: replying to mail works", g.office.mails[0].done)
	m.pc_tab = "Work"; m.pc_panel(g.office.view()); await shot("work"); before = g.money
	m.pc_do("work", 0, g.office.work[0].answer); await frames(3); check("pc: paperwork pays", g.money == before + 8)
	m.pc_tab = "Net"; before = g.money; m.pc_do("scratch"); await frames(3); await shot("net")
	check("pc: scratch card", g.money >= before - 3 and g.office.scratch.begins_with("You scratch"))
	m.close_panels()
	# surprises
	g.events.happen("phone"); await stand(Vector3(2.6, 0.05, 2.9), Vector3(3.75, 1.15, 2.95)); await shot("phone"); await use()
	check("event: answer the phone", g.events.ringing <= 0.0)
	g.player.sanity = 30.0; g.events.happen("cat"); var p: Vector3 = g.events.cat.position
	await stand(p + Vector3(0, 0.05, 1.3), p + Vector3(0, 0.25, 0)); await shot("cat"); await use()
	check("event: pet the cat", g.events.cat == null and g.player.sanity > 55.0)
	g.queue = [{"mimic": false, "channel": "counter"}, {"mimic": false, "channel": "counter"}]; g.handled = 0
	g.events.happen("rush"); check("event: rush hour", g.events.rush == 2)
	var n: int = g.office.mails.size(); g.events.happen("mail"); check("event: new email", g.office.mails.size() == n + 1)
	g.events.happen("flicker"); await frames(120); check("event: flicker leaves the power on", g.power)
	print("OFFICE DONE, failures: ", fails); quit()
