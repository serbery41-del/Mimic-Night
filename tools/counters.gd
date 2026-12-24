extends SceneTree
# beats every monster with its own counter, and checks that each one can also get you
var m
var g
var fails := 0
var Mo
var T
func _initialize(): run()
func frames(n):
	for i in n: await physics_frame
func check(name: String, ok: bool):
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok: fails += 1
func fresh(night := 2):
	m.start_night(night); await frames(20); g = m.game; g.change_chance = 0.0; g.events.enabled = false
	g.long_timer = 9999.0; g.listener_timer = 9999.0; g.moth_timer = 9999.0; g.crawl_timer = 9999.0; g.static_timer = 9999.0
	g.baits = 0; g.next_customer = 9999.0; g.beams_done = true
	for x in g.monsters.duplicate(): g.drop_monster(x)
	m.fake_mic = 0.0
func stand(at: Vector3, look: Vector3):
	g.player.position = at; g.player.velocity = Vector3.ZERO; g.player.look_at_point(look); await frames(4)
func use():
	g.update_use(); g.press_use(); await frames(3)
func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call(): return true
		await physics_frame
	return cond.call()
func top(n: Node3D, h := 1.3) -> Vector3:
	return n.global_position + Vector3(0, h, 0)
func run():
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(20)
	m.settings.mic = 0; m.settings.fullscreen = false; m.close_panels()
	Mo = load("res://monsters.gd"); T = load("res://tools.gd")

	# mimic: sword
	await fresh()
	g.queue = [{"mimic": true, "channel": "counter"}]; g.next_customer = 0.0
	await until(func(): return g.customer != null and g.customer.ready, 20)
	await stand(Vector3(5.2, 0.05, 1.2), top(g.customer.node))
	T.select(g, "sword"); await frames(3); g.click(); await frames(50)
	check("mimic: sword at the counter", g.slain == 1 and not g.over)
	T.select(g, "")

	# long man: watch him, then photograph him
	await fresh()
	Mo.spawn(g, "long", "long_man", Vector3(-4.5, 0, 2.8), 0.88)
	await stand(Vector3(1.5, 0.05, 2.8), Vector3(-4.5, 2.0, 2.8)); await frames(60)
	T.select(g, "camera"); await frames(3); g.click(); await frames(10)
	check("long man: watched then photographed", g.beaten.has("long"))
	await fresh()
	Mo.spawn(g, "long", "long_man", Vector3(-1.0, 0, 2.8), 0.88)
	await stand(Vector3(1.5, 0.05, 2.8), Vector3(8, 1.5, 2.8))
	check("long man: gets you if you look away", await until(func(): return g.scares > 0, 12))

	# snack biter: hot sauce (needs a night with a haunted box)
	await fresh()
	var u = g.uses.filter(func(x): return x.has("job") and x.has("node") and x.job.item == "crate")
	if u.is_empty():
		for i in 8:
			await fresh(2 + i % 4)
			u = g.uses.filter(func(x): return x.has("job") and x.has("node") and x.job.item == "crate")
			if not u.is_empty(): break
	if u.is_empty():
		check("snack biter: found a stock job to haunt", false)
	else:
		g.jobs.haunt_one_box()
		var b = g.monsters.filter(func(x): return x.type == "biter")[0]
		var at: Vector3 = b.node.global_position
		var side := 1.6 if at.x < 0 else -1.6
		await stand(Vector3(at.x + side, 0.05, at.z), at + Vector3(0, 0.3, 0))
		T.select(g, "sauce"); await frames(3); g.click()
		check("snack biter: hot sauce", await until(func(): return g.beaten.has("biter"), 3))

	# pump crawler: shut the pumps off
	await fresh(3)
	await stand(Vector3(0, 0.05, 13.2), Vector3(0, 1.14, 14.6))
	Mo.spawn(g, "crawler", "pump_crawler", Vector3(12, 0, 20), 1.0, {"life": 1.2}); await frames(3)
	await use()
	check("pump crawler: red shut-off", g.beaten.has("crawler"))
	await fresh(3)
	await stand(Vector3(0, 0.05, 18), Vector3(0, 1.0, 30))
	Mo.spawn(g, "crawler", "pump_crawler", Vector3(6, 0, 18), 1.0, {"life": 1.2})
	check("pump crawler: gets you if you just stand there", await until(func(): return g.scares > 0, 12))

	# static: tune the radio
	await fresh(4)
	g.static_timer = 0.0; await frames(5)
	await stand(Vector3(4.0, 0.05, -3.0), Vector3(3.8, 1.2, -4.5))
	m.open_tuner(); await frames(5)
	m.tune.slider.value = m.tune.goal
	check("static: tune the radio", await until(func(): return g.beaten.has("static"), 6))
	await fresh(4)
	g.static_timer = 0.0; await frames(5); g.static_left = 0.1
	check("static: gets you when the clock runs out", await until(func(): return g.scares > 0, 3))

	# high beams: blink three times
	await fresh(5)
	await stand(Vector3(5.0, 0.05, 1.0), Vector3(9.4, 1.0, 1.0))
	Mo.start_beams(g); await frames(430)
	g.player.look_at_point(g.monsters[-1].node.position + Vector3(0, 1.0, 0))
	for i in 3:
		g.player.torch.visible = false; g.toggle_torch(); await frames(20)
	check("high beams: three blinks", g.beaten.has("beams"))
	await frames(700)
	check("high beams: does not arrive after being sent away", g.scares == 0)
	await fresh(5)
	Mo.start_beams(g)
	check("high beams: gets you if ignored", await until(func(): return g.scares > 0, 20))

	# listener: keep still and quiet
	await fresh()
	await stand(Vector3(1.5, 0.05, 2.8), Vector3(-3, 1.3, 2.8))
	Mo.start_listener(g, Vector3(-4, 0, 2.8))
	check("listener: stay silent", await until(func(): return g.beaten.has("listener"), 45))
	check("listener: and it never touched you", g.scares == 0)
	await fresh()
	await stand(Vector3(1.5, 0.05, 2.8), Vector3(-3, 1.3, 2.8))
	m.fake_mic = 0.8
	Mo.start_listener(g, Vector3(-4, 0, 2.8))
	check("listener: finds you if you make noise", await until(func(): return g.scares > 0, 15))
	m.fake_mic = 0.0

	# moth: flare
	await fresh(4)
	await stand(Vector3(-2, 0.05, 19), Vector3(8, 1.0, 19))
	Mo.start_moth(g, Vector3(-12, 0, 20))
	T.select(g, "flare"); await frames(3); g.click()
	check("moth: flare", await until(func(): return g.beaten.has("moth"), 10))
	await fresh(4)
	await stand(Vector3(-2, 0.05, 19), Vector3(8, 1.0, 19))
	Mo.start_moth(g, Vector3(-9, 0, 20))
	check("moth: gets you without a flare", await until(func(): return g.scares > 0, 20))

	# lurker: follow it, light the roof, sword
	await fresh()
	await stand(Vector3(0.3, 0.05, 3.0), Vector3(2, 1.3, 17))
	Mo.start_lurker(g); await frames(30)
	var l = g.monsters[-1]
	await stand(Vector3(2.0, 0.05, 20.0), Vector3(2, 1.3, 15))
	check("lurker: baits you to the roof", await until(func(): return l.state == "roof", 10))
	await stand(Vector3(1.0, 0.05, 21.0), Vector3(1.6, 5.2, 14))
	g.player.torch.visible = true
	check("lurker: flashlight knocks it off the roof", await until(func(): return g.has_monster("chaser"), 5))
	var c = g.monsters.filter(func(x): return x.type == "chaser")[0]
	await stand(Vector3(1.6, 0.05, 17.6), top(c.node, 1.0))
	T.select(g, "sword"); await frames(3); g.click(); await frames(50)
	check("lurker: sword finishes it", not g.has_monster("chaser") and g.scares == 0)
	await fresh()
	Mo.start_lurker(g); await frames(30)
	l = g.monsters[-1]
	await stand(Vector3(2.0, 0.05, 20.0), Vector3(2, 1.3, 15))
	await until(func(): return l.state == "roof", 10)
	await stand(Vector3(1.0, 0.05, 12.0), Vector3(1.0, 1.3, 5))
	check("lurker: jumps on you under the canopy", await until(func(): return g.scares > 0, 5))
	await fresh()
	Mo.start_lurker(g)
	check("lurker: gives up if you stay inside", await until(func(): return g.beaten.has("lurker"), 40) and g.scares == 0)

	# manager: clock out, fuel, leave
	await fresh(5)
	g.start_finale()
	await stand(Vector3(-5.6, 0.05, -0.7), Vector3(-6.8, 1.3, -0.7))
	await use()
	var boss = g.monsters.filter(func(x): return x.type == "chaser")[0]
	check("manager: clocking out stalls him", boss.stun > 10.0)
	await stand(Vector3(-3.1, 0.05, -3.0), Vector3(-3.1, 0.5, -4.4))
	await use()
	await stand(g.jobs.truck_use.pos + Vector3(-2.4, -1.15, 0), g.jobs.truck_use.pos)
	await use()
	if g.cutscene:
		g.cutscene.finish(); await frames(10)
	check("manager: fuel the truck and escape", g.over and m.panel_kind == "end" and g.health > 0)

	print("COUNTERS DONE, failures: ", fails)
	quit()
