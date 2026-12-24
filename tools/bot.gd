extends SceneTree
var m
var g
var shots := true
func _initialize(): run()
func frames(n):
	for i in n: await physics_frame
func shot(n):
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/gd/%s.png" % n)
func view(n, at: Vector3, look: Vector3, torch := false):
	g.player.position = at; g.player.look_at_point(look); g.player.torch.visible = torch
	await frames(6); await shot(n); g.player.torch.visible = false
# stand somewhere that really works: not inside something, with a clear line to the thing
func approach(u) -> bool:
	for r in [1.2, 1.7, 0.8, 2.1]:
		for a in 12:
			var p := Vector3(u.pos.x + cos(a * TAU / 12.0) * r, 0.05, u.pos.z + sin(a * TAU / 12.0) * r)
			g.player.position = p; g.player.velocity = Vector3.ZERO
			await frames(3)
			if Vector2(g.player.position.x - p.x, g.player.position.z - p.z).length() > 0.05: continue
			g.player.look_at_point(u.pos)
			await frames(2)
			if g.current_use != u: continue
			var q := PhysicsRayQueryParameters3D.create(g.player.camera.global_position, u.pos)
			q.exclude = [g.player.get_rid()]
			var hit = g.get_world_3d().direct_space_state.intersect_ray(q)
			if hit and hit.position.distance_to(u.pos) > (2.5 if u == g.jobs.truck_use or u.pos.distance_to(Vector3(-10, 1.2, 7)) < 0.1 else 0.75): continue
			return true
	return false
func find_use(pos: Vector3, prefix := ""):
	for u in g.uses:
		if u.pos.distance_to(pos) < 0.05 and u.prompt.call() != "" and u.prompt.call().begins_with(prefix): return u
	return null
func act(pos: Vector3, label: String) -> bool:
	var u = find_use(pos)
	if u == null: print("  NO USE ", label, " at ", pos); return false
	if not await approach(u): print("  UNREACHABLE ", label, " at ", pos, " carry=", g.carry); return false
	if u.has("hold"):
		g.holding = true
		await frames(int(u.hold * 60) + 10)
		g.holding = false
	else:
		g.press_use()
	await frames(3)
	return true
func keep_alive():
	g.health = 3
	g.strikes = 0
	g.static_left = 0.0
	g.baits = 0
	for t in ["static", "beams", "long", "crawler", "chaser", "listener", "moth", "lurker"]:
		if not g.finale: g.clear_monster(t)
	if not g.power and not g.finale:
		g.set_power(true)
	if g.thief: g.stop_thief()
func do_job(j):
	keep_alive()
	if j.has("secs"):
		for s in j.spots:
			await act(s, j.t)
	elif j.has("to"):
		for i in j.to.size():
			var src = j.from[i % j.from.size()]
			if not await act(src + Vector3(0, 0.3, 0), j.t + " take"): return
			if g.scaring: await frames(150)
			if g.carry == "": await act(src + Vector3(0, 0.3, 0), j.t + " take again")
			await act(j.to[i], j.t + " put")
	else:
		var J = g.jobs
		await act(J.PARCEL, "parcel")
		if not await act(J.truck_use.pos, "load truck"): return
		await act(J.truck_use.pos, "enter truck")
		if not J.driving: print("  did not get in"); return
		var door: Vector3 = J.World.HOUSES[j.house][0]
		var goal := Vector3(door.x, 0, 22)
		var n := 0
		while n < 60 * 90:
			n += 1
			var p: Vector3 = J.truck.position
			if absf(p.x - goal.x) < 3.0: break
			var tx := Vector3(clampf(p.x + 8.0, 0, goal.x), 0, 22)
			var want := atan2(tx.x - p.x, tx.z - p.z)
			var err := wrapf(want - J.heading, -PI, PI)
			J.drive(1.0, clampf(err * 3.0, -1, 1), 1.0 / 60.0)
			if n == 45 and g.night == 2: await shot("m_cab")
			await physics_frame
		while absf(J.speed) > 1.0:
			J.drive(-1.0 if J.speed > 0 else 0.0, 0, 1.0 / 60.0); await physics_frame
		J.speed = 0.0
		print("  drove to house ", j.house, " in ", n / 60.0, "s, truck at ", J.truck.position)
		J.leave_truck(); await frames(5)
		if g.night == 2: await view("m_house", door + Vector3(1.5, 0.05, -J.World.HOUSES[j.house][1] * -7.0), door + Vector3(0, 1.6, 0))
		await act(door + Vector3(0, 1.2, J.World.HOUSES[j.house][1] * 0.2), "knock")
		if not J.door_visit: print("  nobody answered"); return
		await act(door + Vector3(0, 1.2, J.World.HOUSES[j.house][1] * 0.2), "check door")
		await frames(8); await shot("m_door%d" % g.night)
		var v = J.door_visit
		m.close_panels()
		if v.mimic: await sword(v.node.position)
		else: g.decide(true, v)
		await frames(5)
		await act(J.truck_use.pos, "enter truck for home")
		J.truck.position = J.HOME; J.place_truck(); J.seat(); J.leave_truck(); await frames(3)
func sword(at: Vector3):
	g.carry = ""
	g.player.position = Vector3(at.x, 0.05, at.z) + Vector3(0, 0, 2.0 if g.player.position.z >= at.z else -2.0) if at.x > 30.0 else Vector3(5.2 if at.x < 5.0 else 5.9, 0.05, at.z)
	g.player.look_at_point(at + Vector3(0, 1.3, 0)); await frames(3)
	if not g.sword_out: g.Sword.toggle(g)
	await frames(2)
	g.Sword.swing(g); await frames(40)
func run():
	m = load("res://main.tscn").instantiate(); root.add_child(m); await frames(5); m.settings.mic = 0; m.settings.fullscreen = false; m.close_panels(); await frames(25); await shot("m_menu")
	for n in range(int(OS.get_environment("FROM")), int(OS.get_environment("TO"))):
		m.start_night(n); await frames(20)
		g = m.game
		if n == 1:
			await view("m_start", Vector3(5.4, 0.05, 1.2), Vector3(0, 1.4, 1.2))
			await view("m_shop", Vector3(2.0, 0.05, 3.8), Vector3(-6, 1.0, 0))
			await view("m_market", Vector3(-7.6, 0.05, 2.5), Vector3(-13, 1.0, -0.5))
			await view("m_diner", Vector3(-14.5, 0.05, 2.5), Vector3(-19, 1.0, -1.5))
			await view("m_warehouse", Vector3(-13.9, 0.05, -5.8), Vector3(-10, 0.8, -12))
			await view("m_restroom", Vector3(-16.5, 0.05, -6.5), Vector3(-20.5, 0.8, -10))
			await view("m_front", Vector3(2.0, 0.05, 19.0), Vector3(-4, 1.5, 5))
			await view("m_side", Vector3(12.0, 0.05, 10.0), Vector3(17, 1.2, -2))
		var t := 0
		print("haunted boxes: ", g.monsters.filter(func(x): return x.type == "biter").size())
		for j in g.jobs.jobs:
			await do_job(j)
			if not j.done: print("  NOT DONE: ", j.t, " step ", j.step)
			t += 1
			if g.carry != "": print("  stuck carrying after ", j.t); g.carry = ""; g.jobs.hold_item("")
		print("night ", n, " jobs ", g.jobs.count() - g.jobs.left(), "/", g.jobs.count())
		g.player.position = Vector3(5.2, 0, 1.2)
		var guard := 0
		var shot_done := false
		while not g.over and not g.finale and guard < 60 * 900:
			guard += 30
			keep_alive()
			g.elapsed += 3.0
			if g.customer and g.customer.ready:
				var c = g.customer
				if not shot_done and (n == 1 or c.mimic):
					g.player.position = Vector3(5.2, 0, 1.2) if c.channel == "counter" else Vector3(5.6, 0, 1.0)
					g.player.look_at_point(c.node.position + Vector3(0, 1.3, 0)); await frames(3)
					if n == 1: await shot("m_counter")
					m.open_inspect(c); await frames(8); await shot("m_id%d" % n); m.close_panels(); shot_done = true
				if c.mimic:
					var before = g.slain
					await sword(c.node.position)
					if g.slain != before + 1: print("  SWORD MISSED mimic ", c.channel)
					g.Sword.sheathe(g)
				else:
					g.decide(true)
			await frames(30)
		if g.finale:
			await frames(60); await shot("m_finale")
			await act(Vector3(-3.1, 0.5, -4.4), "finale can")
			await act(g.jobs.truck_use.pos, "escape")
		print("night ", n, " slain ", g.slain, "/", g.cfg.mimics, " over ", g.over, " handled ", g.handled, "/", g.cfg.quota, " strikes ", g.strikes, " panel ", m.panel_kind)
	if int(OS.get_environment("TO")) < 6:
		quit()
		return
	for p in 13:
		m.show_tutorial(p, false); await frames(3)
		if p in [1, 2, 4]: await shot("m_tut%d" % p)
	m.close_panels()
	m.start_night(1); await frames(30); g = m.game
	g.queue = [{"mimic": false, "channel": "counter"}]; g.next_customer = 0.0; await frames(400)
	await sword(g.customer.node.position); await frames(20)
	print("sword on real person -> over ", g.over, " panel ", m.panel_kind); await shot("m_lose")
	m.start_night(2); await frames(30); g = m.game
	g.queue = [{"mimic": true, "channel": "counter"}]; g.next_customer = 0.0; await frames(400); g.decide(true); await frames(20)
	print("mimic got in: ", g.has_monster("chaser"))
	for x in g.monsters:
		if x.type == "chaser":
			x.stun = 5.0
			await sword(x.node.position)
	print("sword kills chaser: ", not g.has_monster("chaser"))
	g.queue = [{"mimic": true, "channel": "counter"}]; g.next_customer = 0.0; await frames(400); g.decide(true); await frames(20)
	g.player.position = Vector3(5.5, 0, 1)
	for i in 900:
		await physics_frame
		if g.scaring: break
	print("caught ", g.scaring); await frames(12); await shot("m_scare"); await frames(90)
	# a chaser must be able to reach the far rooms
	for spot in [Vector3(-19, 0, 3), Vector3(-19, 0, -7), Vector3(-10, 0, 10), Vector3(9.5, 0, -10)]:
		for x in g.monsters.duplicate(): g.drop_monster(x)
		g.health = 3
		g.player.position = spot
		g.spawn_chaser("mimic_true", Vector3(3, 0, 1), 3.0, 0.0)
		var k := 0
		while k < 60 * 25 and not g.scaring:
			g.player.position = spot; k += 1; await physics_frame
		print("chaser reached ", spot, ": ", g.scaring, " in ", k / 60.0)
		await frames(90)
	g.health = 3
	g.set_power(false); await view("m_dark", Vector3(-7.8, 0.05, -6.5), Vector3(-12, 1.0, -11), true)
	g.spawn_thief(); await frames(2400); print("thief gone ", g.thief == null, " money ", g.money)
	for i in 3: g.jumpscare("long_man", 1); await frames(90)
	print("dead panel ", m.panel_kind, " over ", g.over)
	quit()
