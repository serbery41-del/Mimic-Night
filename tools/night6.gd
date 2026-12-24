extends SceneTree
# every night-six visitor is beaten the way the book says, using the real controls
var m
var g
var fails := 0
var T
var Names
func _initialize(): run()
func frames(n):
	for i in n: await physics_frame
func check(name: String, ok: bool):
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok: fails += 1
func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call(): return true
		await physics_frame
	return cond.call()
func fresh():
	m.start_night(6); await frames(20); g = m.game; g.change_chance = 0.0; g.events.enabled = false
	g.n6.wait = 99999.0; g.next_customer = 9999.0; m.fake_mic = 0.0
func stand(at: Vector3, look: Vector3):
	g.player.position = at; g.player.velocity = Vector3.ZERO; g.player.look_at_point(look); await frames(4)
func use():
	g.update_use(); g.press_use(); await frames(3)
func bring(kind: String, at: Vector3):
	g.n6.spawn(kind); var x = g.n6.here(kind); x.node.position = at; await frames(2); return x
func beaten(kind): return g.n6.done.has(kind)
func tool(n): T.select(g, n); await frames(3)
func run():
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(20)
	m.settings.mic = 0; m.settings.fullscreen = false; m.settings.name = "Sam"; m.close_panels()
	T = load("res://tools.gd"); Names = load("res://names.gd")
	for bad in ["f u c k", "Sh1t", "fuuuck", "a$$", "x", "host", "<b>", "1234", "thirteenchars"]:
		check("name refused: " + bad, Names.problem(bad) != "")
	for good in ["Sam", "Youssef", "Kostas", "Night_Owl", "Cassie", "Essam 7"]:
		check("name allowed: " + good, Names.problem(good) == "")
	await fresh(); await bring("grim_reaper", Vector3(0, 0, 18))
	await stand(Vector3(-5.6, 0.05, -0.7), Vector3(-6.8, 1.3, -0.7)); await use()
	check("reaper: time clock", beaten("grim_reaper"))
	await fresh(); await bring("bear", Vector3(0, 0, 19))
	await stand(Vector3(1.7, 0.05, 3.2), Vector3(1.7, 0.5, 4.4)); await use()
	await stand(Vector3(-10, 0.05, 5.2), Vector3(-10, 1.2, 7)); await use()
	check("bear: trash to the dumpster", beaten("bear"))
	await fresh(); var j = await bring("old_jubilee", Vector3(0, 0, 19))
	await stand(Vector3(-4.6, 0.05, -3.4), Vector3(-4.6, 1.4, -4.7)); await frames(5); await use()
	check("jubilee: cut the power", not g.power and await until(func(): return beaten("old_jubilee"), 12))
	await fresh(); await stand(Vector3(1.0, 0.05, 2.8), Vector3(-9, 1, 2.8)); var k = await bring("krampus", Vector3(-3, 0, 2.8))
	var u = k.uses[0]
	await stand(u.pos + Vector3(1.4, -u.pos.y + 0.05, 0), u.pos); g.update_use(); g.holding = true; await frames(220); g.holding = false
	check("krampus: clean the spill", beaten("krampus"))
	await fresh(); var d = await bring("plague_doctor", Vector3(0, 0, 12))
	await stand(Vector3(2.4, 0.05, -0.2), Vector3(3.8, 1.35, -0.2)); await use()
	check("doctor: brew", g.carry == "n6cup")
	d.node.position = Vector3(-1, 0, 2.8); await stand(Vector3(1.0, 0.05, 2.8), Vector3(-1, 1.4, 2.8)); await frames(3); await use()
	check("doctor: offer coffee", beaten("plague_doctor"))
	await fresh(); await stand(Vector3(1.0, 0.05, 2.8), Vector3(8, 1, 2.8)); await bring("scarecrow", Vector3(-5, 0, 2.8))
	check("scarecrow: leave him dark", await until(func(): return beaten("scarecrow"), 26))
	await fresh(); await stand(Vector3(1.0, 0.05, 2.8), Vector3(-5, 1.4, 2.8)); await bring("scarecrow", Vector3(-5, 0, 2.8))
	g.player.torch.visible = true
	check("scarecrow: light wakes him", await until(func(): return g.n6.here("scarecrow") and g.n6.here("scarecrow").state == "awake", 4))
	await fresh(); await stand(Vector3(-2, 0.05, 19), Vector3(8, 1.0, 19)); await bring("wendigo", Vector3(8, 0, 19))
	await tool("flare"); g.click()
	check("wendigo: flare", await until(func(): return beaten("wendigo"), 8))
	await fresh(); await stand(Vector3(1.0, 0.05, 2.8), Vector3(-1, 1.2, 2.8)); await bring("mummy", Vector3(-1.2, 0, 2.8))
	await tool("sword"); g.click(); await frames(10)
	check("mummy: sword", beaten("mummy"))
	await fresh(); await stand(Vector3(-2, 0.05, 19), Vector3(1.0, 1.2, 19)); await bring("lantern_head", Vector3(1.5, 0, 19))
	await tool("sauce"); g.click()
	check("lantern head: hot sauce", await until(func(): return beaten("lantern_head"), 3))
	await fresh(); await stand(Vector3(0, 0.05, 1.5), Vector3(0, 1.8, 5)); var c = await bring("giggles", Vector3(0, 0, 5.6))
	await tool("sword"); await until(func(): return g.flat_dist(c.balloon.position, g.player.position) < 2.8, 6)
	g.player.look_at_point(c.balloon.position); await frames(2); g.click()
	check("giggles: pop and stay quiet", await until(func(): return beaten("giggles"), 10) and g.scares == 0)
	await fresh(); await stand(Vector3(1.0, 0.05, 2.8), Vector3(-2, 0.9, 2.8)); var doll = await bring("porcelain_doll", Vector3(-2, 0, 2.8))
	await tool("camera"); g.click(); await frames(5)
	check("doll: photograph", g.carry == "n6doll")
	await stand(Vector3(-5.2, 0.05, -3.3), Vector3(-6.5, 1.1, -3.3)); await use()
	check("doll: locker", beaten("porcelain_doll"))
	# the whistler, four ways
	await fresh(); g.n6.dog_found = true; await stand(Vector3(0, 0.05, 2), Vector3(0, 1, 8))
	await bring("whistler", Vector3(0, 0, 7)); g.n6.here("whistler").state = "hunt"
	check("whistler: the night dog", await until(func(): return beaten("whistler"), 12) and g.scares == 0)
	await fresh(); g.money = 40; var St = load("res://store.gd"); await stand(Vector3(-6.0, 0.05, 35.4), St.USE_AT); await use()
	m.offer("whip", 36); await frames(3)
	check("whip: bought at the store", g.whip_owned and g.money == 4)
	await stand(Vector3(1.0, 0.05, 2.8), Vector3(-2, 1.4, 2.8)); await bring("whistler", Vector3(-2, 0, 2.8)); g.n6.here("whistler").state = "hunt"
	await tool("whip"); g.click(); await frames(10)
	check("whistler: whip", beaten("whistler"))
	await fresh(); var w = await bring("whistler", Vector3(-4.1, 0, 6.6)); w.window = 0
	await stand(Vector3(-2.6, 0.05, 3.4), Vector3(-2.6, 1.5, 4.55)); await use()
	check("curtain: closes", g.n6.closed[0])
	check("whistler: curtain", await until(func(): return beaten("whistler"), 14))
	await fresh(); await bring("whistler", Vector3(0, 0, 5.6)); g.n6.here("whistler").state = "hunt"
	await stand(Vector3(5.2, 0.05, 1.0), Vector3(3, 1, 1)); g.player.set_physics_process(false); g.player.crouch(true)
	check("whistler: hide under the counter", await until(func(): return beaten("whistler"), 10) and g.scares == 0)
	await fresh(); await stand(Vector3(1.0, 0.05, 2.8), Vector3(8, 1.4, 2.8)); await bring("mummy", Vector3(-3, 0, 2.8))
	check("a visitor can get you", await until(func(): return g.scares > 0, 10))
	check("and comes back later", g.n6.queue.has("mummy"))
	await fresh(); g.n6.done = g.n6.CLUES.keys(); g.handled = 3; g.customer = null
	for job in g.jobs.jobs: job.done = true
	check("night six can be won", await until(func(): return g.over and m.panel_kind == "end", 3))
	print("NIGHT6 DONE, failures: ", fails)
	m.settings.escaped = false; m.settings.name = ""; m.save()
	quit()
