extends SceneTree
# night six with a friend: ROLE=host, then ROLE=friend
var m
func _initialize(): run()
func secs(t): await create_timer(t).timeout
func check(name, ok): print((("PASS  " if ok else "FAIL  ")) + name)
func wait_file(f):
	for i in 400:
		if FileAccess.file_exists("/tmp/c6_" + f): return
		await secs(0.1)
	print("TIMEOUT ", f)
func flag(f): FileAccess.open("/tmp/c6_" + f, FileAccess.WRITE).store_var(true)
func run():
	var role := OS.get_environment("ROLE")
	m = load("res://main.tscn").instantiate(); root.add_child(m); await secs(0.3)
	m.settings.mic = 0; m.settings.fullscreen = false; m.settings.name = "Sam" if role == "host" else "Mona"; m.settings.skin = [2, 0, 0, 3, 0, 0] if role == "host" else [4, 1, 2, 6, 2, 0]; m.close_panels()
	if role == "host":
		m.show_coop(); m.net.host()
		for i in 300:
			if m.net.friends.size() == 1: break
			await secs(0.1)
		await secs(0.5); m.start_coop(6); await secs(1.5)
		var g = m.game
		if g.events: g.events.enabled = false; g.change_chance = 0.0
		g.n6.wait = 9999.0; g.next_customer = 9999.0; g.health = 99
		g.n6.spawn("mummy"); g.n6.here("mummy").node.position = Vector3(0, 0, 19); g.n6.here("mummy").stun = 999.0
		g.n6.closed[0] = true; g.n6.cloth[0].visible = true; g.whip_owned = true; g.money = 30
		check("friend's name shows", g.partners.size() == 1 and g.partners[0].get_node("Tag").text == "Mona")
		await secs(1.0); flag("go"); await wait_file("asked"); await secs(0.5)
		check("friend can take out the whip", g.partners[0].tool == "whip")
		await wait_file("done")
		g.partners[0].sanity = 20.0
		flag("buy"); await wait_file("bought"); await secs(0.5)
		check("friend can haggle for a drink (shared money)", g.money == 24 and g.partners[0].sanity > 45.0)
		check("friend's skin shows on the host", g.partners[0].skin == [4, 1, 2, 6, 2, 0])
		var mail_money: int = g.money
		g.office.work[0].done = false; flag("pc"); await wait_file("pc_done"); await secs(0.5)
		check("friend can do paperwork on the computer", g.office.work[0].done and g.money != mail_money)
		g.queue = [{"mimic": false, "channel": "counter"}]; g.next_customer = 0.0; g.change_chance = 1.0
		for i in 250:
			if g.customer and g.customer.ready: break
			await secs(0.1)
		g.partners[0].inspect = g.customer; g.act_as(g.partners[0], g.decide.bind(true, g.customer))
		var owed: int = g.customer.due; var h: int = g.handled
		FileAccess.open("/tmp/c6_owed", FileAccess.WRITE).store_var(owed); await wait_file("paid"); await secs(0.5)
		check("friend can give change", g.handled == h + 1 and g.customer == null)
		g.partners[0].carry = "fuel"; g.partners[0].held = ["fuel_can", 0.55, Vector3.ZERO]
		flag("drop"); await wait_file("dropped"); await secs(0.5)
		check("friend can drop things", g.dropped.size() == 1 and g.partners[0].carry == "")
		flag("end"); await wait_file("friend_end")
	else:
		m.net.join("127.0.0.1")
		await wait_file("go"); await secs(1.0)
		var g = m.game
		if g.events: g.events.enabled = false; g.change_chance = 0.0
		var names: Array = []
		for n in m.net.nodes.values():
			if is_instance_valid(n) and n.has_meta("mkind"): names.append(n.get_meta("mkind"))
		var found := {}
		var stack: Array = [g]
		while not stack.is_empty():
			var n = stack.pop_back()
			stack.append_array(n.get_children())
			if n is Node3D and n.position.distance_to(Vector3(0, 0, 19)) < 0.3 and n.has_node("Rig"): found.mummy = true
			if n is Node3D and n.position.distance_to(Vector3(-4.1, 1.75, 4.8)) < 0.1 and n.visible and n.get_child_count() >= 7: found.curtain = true
			if n is Label3D and n.text == "NOBODY LEAVES": found.writing = true
		check("friend sees the night-six visitor", found.has("mummy"))
		check("friend sees the closed curtain", found.has("curtain"))
		check("friend sees the writing on the wall", found.has("writing"))
		check("friend gets the haunted light", g.env.fog_depth_begin == 5.0)
		m.net.act("select", "whip"); await secs(0.5); flag("asked"); await secs(1.0); flag("done")
		await wait_file("buy"); await secs(0.5)
		check("friend sees own sanity and the arrow", g.player.sanity < 30.0 and g.guide_data.size() == 2)
		m.net.act("offer", ["soda", 6]); await secs(0.3); flag("bought")
		await wait_file("pc")
		check("friend sees the host's skin", m.net.others[1].skin == [2, 0, 0, 3, 0, 0])
		m.net.act("pc", ["work", 0, 0]); await secs(0.8); flag("pc_done")
		await wait_file("owed"); await secs(0.8)
		check("friend gets the till", m.panel_kind == "register")
		m.give(FileAccess.open("/tmp/c6_owed", FileAccess.READ).get_var()); await secs(0.3); flag("paid")
		await wait_file("drop"); m.net.act("drop"); await secs(0.3); flag("dropped")
		await wait_file("end"); flag("friend_end")
	quit()
