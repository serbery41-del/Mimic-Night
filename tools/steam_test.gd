extends SceneTree
# checks the room-code flow with a stand-in for Steam (no Steam client needed).
# Run one copy with ROLE=host and one with ROLE=join at the same time.
class FakeSteam extends Object:
	signal lobby_created(result, id)
	signal lobby_match_list(lobbies)
	signal lobby_joined(id, perms, locked, response)
	var me := 0
	var filters := {}
	func initRelayNetworkAccess(): pass
	func run_callbacks(): pass
	func createLobby(_t, _n):
		lobby_created.emit.call_deferred(1, 77)
		lobby_joined.emit.call_deferred(77, 0, false, 1)
	func setLobbyData(_id, k, v):
		var d := read(); d[k] = v
		var f := FileAccess.open("/tmp/fake_lobby", FileAccess.WRITE); f.store_var(d)
	func read() -> Dictionary:
		if not FileAccess.file_exists("/tmp/fake_lobby"): return {}
		var v = FileAccess.open("/tmp/fake_lobby", FileAccess.READ).get_var()
		return v if v is Dictionary else {}
	func addRequestLobbyListStringFilter(k, v, _c): filters[k] = v
	func addRequestLobbyListDistanceFilter(_d): pass
	func requestLobbyList():
		var d := read()
		var ok: bool = not d.is_empty() and filters.keys().all(func(k): return d.get(k) == filters[k])
		filters.clear()
		lobby_match_list.emit.call_deferred([77] if ok else [])
	func joinLobby(id): lobby_joined.emit.call_deferred(id, 0, false, 1)
	func leaveLobby(_id): pass
	func getLobbyOwner(_id): return 1000
	func getSteamID(): return me

var m
func _initialize(): run()
func secs(t): await create_timer(t).timeout
func run():
	var role := OS.get_environment("ROLE")
	m = load("res://main.tscn").instantiate(); root.add_child(m); await secs(0.3)
	m.settings.mic = 0; m.settings.fullscreen = false; m.close_panels(); m.show_coop()
	if role == "nosteam":
		m.net.steam.host(); await secs(0.5)
		print("NOSTEAM status: ", m.status_label.text)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/coop.png")
		quit(); return
	var fake := FakeSteam.new()
	fake.me = 1000 if role == "host" else 2000
	m.net.steam.use(fake)
	# stand-in connection (plain ENet) in place of Steam's
	var script := GDScript.new()
	script.source_code = "extends \"res://steam.gd\"\nfunc make_peer(host_id):\n\tvar p := ENetMultiplayerPeer.new()\n\tvar e = p.create_server(24999, 1) if host_id == 0 else p.create_client(\"127.0.0.1\", 24999)\n\treturn p if e == OK else null\n"
	script.reload()
	m.net.steam.set_script(script); m.net.steam.net = m.net; m.net.steam.api = fake; m.net.steam.set_process(true)
	if role == "host":
		m.net.steam.host(); await secs(0.5)
		print("HOST code ", m.net.steam.code, " hosting ", m.net.hosting)
		for i in 200:
			if not m.net.friends.is_empty(): break
			await secs(0.1)
		print("HOST friend connected ", not m.net.friends.is_empty())
		m.start_coop(1); await secs(6.0)
		print("HOST partner in night ", m.net.active())
		await secs(2.0)
	else:
		await secs(1.5)
		m.net.steam.join("zzzzz"); await secs(0.5)
		print("JOIN wrong code: ", m.status_label.text)
		var code: String = fake.read().get("code", "")
		m.net.steam.join(code.to_lower())
		for i in 100:
			if m.game and m.game.puppet and m.net.nodes.size() > 0: break
			await secs(0.1)
		print("JOIN in night ", m.game != null and m.game.puppet, " nodes ", m.net.nodes.size())
	quit()
