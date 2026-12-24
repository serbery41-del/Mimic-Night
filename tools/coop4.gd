extends SceneTree
# four copies at once: ROLE=host, then ROLE=1, 2, 3
var m
var role := ""
func _initialize(): run()
func secs(t): await create_timer(t).timeout
func flag(n): FileAccess.open("/tmp/c4_" + n, FileAccess.WRITE).store_var(true)
func wait_flag(n):
	for i in 600:
		if FileAccess.file_exists("/tmp/c4_" + n): return
		await secs(0.1)
	print(role, " TIMEOUT waiting for ", n)
func check(name, ok): print(("PASS  " if ok else "FAIL  ") + name)
func run():
	role = OS.get_environment("ROLE")
	m = load("res://main.tscn").instantiate(); root.add_child(m); await secs(0.3)
	m.settings.mic = 0; m.settings.fullscreen = false; m.close_panels()
	if role == "host":
		await host()
	else:
		await friend(int(role))
	quit()
func host():
	m.show_coop(); m.net.host()
	for i in 300:
		if m.net.friends.size() == 3: break
		await secs(0.1)
	check("three friends joined", m.net.friends.size() == 3)
	m.start_coop(3); await secs(0.5)
	var g = m.game
	if g.events: g.events.enabled = false; g.change_chance = 0.0
	g.long_timer = 999.0; g.static_timer = 999.0; g.listener_timer = 999.0; g.moth_timer = 999.0; g.crawl_timer = 999.0; g.baits = 0; g.next_customer = 999.0; g.next_thief = 999.0
	g.clear_monster("biter")
	check("four players in the night", g.crew().size() == 4 and g.health == 6)
	var use = g.uses.filter(func(x): return x.has("job") and x.has("node"))[0]
	FileAccess.open("/tmp/c4_spot", FileAccess.WRITE).store_var(use.pos)
	await secs(2.0); flag("go")
	await wait_flag("acted1"); await wait_flag("acted2"); await wait_flag("acted3"); await secs(1.0)
	var by := {}
	for p in g.partners: by[p.slot] = p
	check("each player holds their own tool", by[2].tool != by[3].tool and by[3].tool == "camera")
	check("P2 picked up the job item", by[2].held.size() > 0 and g.host.held.is_empty() and not use.node.visible)
	g.act_as(by[3], func(): g.jumpscare("moth", 1)); await secs(0.2)
	check("jumpscare freezes only P3", by[3].frozen and not by[2].frozen and not g.host.frozen)
	flag("scare"); await secs(3.0)
	flag("drop"); await secs(3.0)
	check("P2 left: three players remain", g.crew().size() == 3)
	check("their item is back on the shelf", use.node.visible)
	flag("rejoin")
	for i in 200:
		if g.partners.size() == 3 and m.net.friends.values().all(func(f): return f.ready): break
		await secs(0.1)
	check("late join mid-night", g.crew().size() == 4)
	await wait_flag("done1"); await wait_flag("done3"); await wait_flag("done9")
	flag("quit")
func in_night() -> bool:
	for i in 300:
		if m.game and m.game.puppet and m.net.nodes.size() > 0 and m.net.others.size() == 3: return true
		await secs(0.1)
	return false
func friend(n: int):
	m.net.join("127.0.0.1")
	var ok = await in_night()
	check("copy %d sees the world and 3 others" % n, ok)
	var g = m.game
	if g.events: g.events.enabled = false; g.change_chance = 0.0
	await wait_flag("go")
	var at: Vector3 = FileAccess.open("/tmp/c4_spot", FileAccess.READ).get_var()
	if n == 1:       # whichever slot this is, one takes the item
		await secs(0.2)
	var slot := int(g.partners.size())
	var me_slot := 2
	while m.net.others.has(me_slot): me_slot += 1
	if me_slot == 2:
		g.player.position = at + Vector3(-1.2 if at.x > 0 else 1.2, -at.y + 0.05, 0); g.player.look_at_point(at); await secs(1.0)
		m.net.act("use")
	elif me_slot == 3:
		m.net.act("select", "camera")
	else:
		m.net.act("select", "flare"); m.send_chat(0)
	await secs(1.0); flag("acted%d" % (me_slot - 1))
	await wait_flag("scare")
	if me_slot == 3:
		await secs(0.3); check("P3 sees the jumpscare", g.player.frozen)
	else:
		check("chat from P4 reaches P%d" % me_slot, me_slot == 4 or m.chat_lines.any(func(l): return l.begins_with("P4:")))
	await wait_flag("drop")
	if me_slot == 2:
		m.net.close(); await secs(0.5)
		await wait_flag("rejoin")
		m.show_menu(); await secs(0.3); m.net.join("127.0.0.1")
		check("P2 can rejoin mid-night", await in_night())
		flag("done9")
	else:
		await secs(1.5)
		check("P%d sees P2 leave" % me_slot, m.net.others.size() == 2 or FileAccess.file_exists("/tmp/c4_rejoin"))
		await wait_flag("rejoin"); await secs(3.0)
		check("P%d sees 3 others again" % me_slot, m.net.others.size() == 3)
		flag("done%d" % (1 if me_slot == 3 else 3))
	await wait_flag("quit")
