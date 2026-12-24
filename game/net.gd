extends Node
# co-op for up to four, over Wi-Fi / IP or Steam. The host runs the whole night;
# the others' computers send what they do and draw what the host says is there.

const Lib := preload("res://lib.gd")
const Batch := preload("res://batch.gd")
const People := preload("res://people.gd")
const Player := preload("res://player.gd")
const Tools := preload("res://tools.gd")
const Monsters := preload("res://monsters.gd")
const FX := preload("res://fx.gd")
const Steam_ := preload("res://steam.gd")
const Store := preload("res://store.gd")
const Guide := preload("res://guide.gd")
const Names := preload("res://names.gd")
const PORT := 24567
const CHAT := ["Look behind you!", "That one's a mimic!", "Cover the counter, I'm on jobs.", "SHH. Stay still.", "Don't go outside.", "Nice one, partner."]

var ui                        # main.gd
var steam: Node               # room codes
var hosting := false
var joined := false
var friends := {}             # host: computer id -> {slot, ready, sent (what they already know about)}
var others := {}              # joined: slot -> the body of another player
var others_held := {}         # joined: slot -> what that body is holding
var next_id := 1
var clock := 0.0
var nodes := {}               # friend: id -> node
var goals := {}               # friend: id -> where it should be
var last_tool := ""
var sync_rust = null   # Rust MimicSync extension instance, if it loaded
var last_held: Array = []
var heart := 0.0
var walk_noise := 0.0
var names := {}                # computer id -> the name they picked (checked here again)

func _ready() -> void:
	ui = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	steam = Steam_.new()
	steam.net = self
	add_child(steam)
	multiplayer.peer_connected.connect(_joined)
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connected_to_server.connect(func():
		ui.lobby_status("Connected! Waiting for the host to start the night...")
		set_name_.rpc_id(1, ui.settings.name))
	multiplayer.connection_failed.connect(func():
		close()
		ui.lobby_status("Could not connect. Check the code or IP and that the host is waiting."))
	multiplayer.server_disconnected.connect(func():
		close()
		ui.show_menu()
		ui.banner("THE HOST LEFT", 3.0))

# ------------------------------------------------------------------ connecting
func host() -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 3) != OK:
		return false
	began_hosting(peer)
	return true

func began_hosting(peer: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = peer
	hosting = true
	Lib.on_sound = _sound
	sync_voice()

func began_joining(peer: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = peer
	joined = true
	sync_voice()

func join(address: String) -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address.strip_edges(), PORT) != OK:
		return false
	began_joining(peer)
	return true

func close() -> void:
	if steam:
		steam.leave()
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	hosting = false
	joined = false
	friends.clear()
	names.clear()
	others.clear()
	Lib.on_sound = Callable()

func addresses() -> String:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254"):
			out.append(a)
	return ", ".join(out) if not out.is_empty() else "(no network found)"

func _joined(id: int) -> void:
	if not hosting:
		return
	var taken: Array = friends.values().map(func(f): return f.slot)
	var slot := 2
	while slot in taken:
		slot += 1
	if slot > 4:
		multiplayer.multiplayer_peer.disconnect_peer(id)     # full
		return
	friends[id] = {"slot": slot, "ready": false, "sent": {}}
	ui.lobby_status("P%d is here!" % slot)
	var g = ui.game
	if g and not g.over:
		g.health = mini(g.health + 1, 3 + mini(friends.size(), 3))
		ui.hint("P%d clocked in." % slot, 3.0)
		spawn(id)

func _left(id: int) -> void:
	if not friends.has(id):
		return                 # on a friend's computer this is another friend leaving: the host says who is left
	var slot: int = friends[id].slot
	friends.erase(id)
	var g = ui.game
	if g and hosting:
		for p in g.partners.duplicate():
			if p.peer_id == id:
				if p.undo.is_valid() and p.held.size() > 0:
					p.undo.call()          # whatever they carried goes back
				g.partners.erase(p)
				p.queue_free()
		ui.hint("P%d disconnected." % slot, 4.0)
	ui.lobby_status("Waiting for friends...")

func active() -> bool:
	return hosting and friends.values().any(func(f): return f.ready)

# ------------------------------------------------------------------ names
@rpc("any_peer", "reliable")
func set_name_(n: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not hosting:
		return
	names[id] = Names.clean(n.left(12), "")
	var p = body_of(id)
	if p:
		p.get_node("Tag").text = name_of(id)

func name_of(id: int) -> String:
	var n: String = names.get(id, "")
	return n if n != "" else "P%d" % (friends[id].slot if friends.has(id) else 2)

var skins := {}

@rpc("any_peer", "reliable")
func set_skin_(s: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not hosting:
		return
	skins[id] = Player.Wardrobe.clean(s)
	var p = body_of(id)
	if p:
		p.set_skin(skins[id])

# ------------------------------------------------------------------ host side
# the host just started a night: give everyone a body and tell their computers
func begin(night: int) -> void:
	if not hosting or friends.is_empty() or not ui.game:
		return
	ui.game.health = 3 + mini(friends.size(), 3)
	for id in friends:
		spawn(id)

func spawn(id: int) -> void:
	var g = ui.game
	var f: Dictionary = friends[id]
	f.ready = false
	var p := Player.new()
	p.remote = true
	p.game = g
	p.peer_id = id
	p.slot = f.slot
	p.skin = skins.get(id, [0, 0, 0, 0, 0, 0])
	g.add_child(p)
	p.position = [Vector3(5.4, 0.05, 2.6), Vector3(5.8, 0.05, -0.6), Vector3(5.4, 0.05, 3.6)][f.slot - 2]
	p.rotation.y = PI / 2
	p.get_node("Tag").text = name_of(id)
	g.partners.append(p)
	start_night.rpc_id(id, g.night, f.slot)

func body_of(id: int):
	if not ui.game:
		return null
	for p in ui.game.partners:
		if p.peer_id == id:
			return p
	return null

@rpc("any_peer", "reliable")
func night_ready() -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and friends.has(id):
		friends[id].sent.clear()
		friends[id].ready = true

# to everyone
func send(what: String, args: Array = []) -> void:
	if hosting:
		for id in friends:
			if friends[id].ready:
				event.rpc_id(id, what, args)

# to the computer of one player
func send_to(who, what: String, args: Array = []) -> void:
	if hosting and who and friends.has(who.peer_id) and friends[who.peer_id].ready:
		event.rpc_id(who.peer_id, what, args)

func _sound(parent: Node, pos, sound: String, db: float, pitch: float) -> void:
	var g = ui.game
	if active() and g and (parent == g or parent == g.jobs):
		send("sound", [sound, pos, db, pitch])

func _physics_process(delta: float) -> void:
	clock += delta
	if not active() or not ui.game or ui.game.puppet or clock < 1.0 / 20.0:
		return
	clock = 0.0
	var g = ui.game
	var h = g.host
	var world_state: Array = []
	var collected := false
	for p in g.partners:
		var f = friends.get(p.peer_id)
		if not f or not f.ready:
			continue
		if not collected:
			collect(g, 0, world_state)
			collected = true
		var sent: Dictionary = f.sent
		var creates: Array = []
		var updates: Array = []
		var seen := {}
		for e in world_state:
			var id: int = e[0]
			seen[id] = true
			var state: Array = e[3]
			if not sent.has(id):
				creates.append([id, e[1], e[2], state[0], state[1]])
			elif not same_state(sent[id], state):
				updates.append([id, state[0], state[1]])
				sent[id] = state
		var gone: Array = sent.keys().filter(func(id): return not seen.has(id))
		for id in gone:
			sent.erase(id)
		if not (creates.is_empty() and updates.is_empty() and gone.is_empty()):
			world.rpc_id(p.peer_id, creates, updates, gone)
		var near := 99.0
		for m in g.monsters:
			if m.type in Monsters.threat_types() and m.type != "static" and is_instance_valid(m.node):
				near = minf(near, g.flat_dist(m.node.global_position, p.position))
		var bodies: Array = [[1, h.position, h.rotation.y, h.head.rotation.x, h.torch.visible, h.tool, h.held, g.jobs.driving, h.crouching, ui.settings.name, ui.settings.skin]]
		for q in g.partners:
			if q != p:
				bodies.append([q.slot, q.position, q.rotation.y, q.head.rotation.x, q.torch.visible, q.tool, q.held, false, q.crouching, name_of(q.peer_id), q.skin])
		hud.rpc_id(p.peer_id, {"tasks": g.task_text(), "clock": g.clock_text(), "health": g.health, "strikes": g.strikes, "money": g.money,
			"prompt": p.prompt, "tool": p.tool, "held": p.held, "flares": g.flares, "sauce": g.sauce, "power": g.power, "whip": g.whip_owned, "sanity": p.sanity, "guide": Guide.target(g, p),
			"others": bodies, "near": near, "listener": g.has_monster("listener")})

func collect(node: Node, parent_id: int, out: Array) -> void:
	for c in node.get_children():
		if not c is Node3D or c.has_meta("static") or c is CollisionObject3D or c is SpotLight3D or c is AudioStreamPlayer3D or c.name == "Rig" or c.is_queued_for_deletion():
			continue
		var mk: Array
		if c.has_meta("mk"):
			mk = c.get_meta("mk")
		elif c is OmniLight3D:
			mk = ["light", c.light_color, c.light_energy, c.omni_range]
		elif c is GeometryInstance3D:
			continue
		else:
			mk = ["node"]
		if not c.has_meta("nid"):
			c.set_meta("nid", next_id)
			next_id += 1
		var id: int = c.get_meta("nid")
		out.append([id, parent_id, mk, [c.transform, c.visible]])
		if mk[0] != "person":
			collect(c, id, out)

# sub-2mm moves and sub-degree turns are not worth a packet (kills sync jitter)
func same_state(a: Array, b: Array) -> bool:
	if a[1] != b[1]:
		return false
	if sync_rust == null and ClassDB.class_exists("MimicSync"):
		sync_rust = ClassDB.instantiate("MimicSync")
	if sync_rust != null:
		return sync_rust.tf_same(a[0], b[0])
	var ta: Transform3D = a[0]
	var tb: Transform3D = b[0]
	if ta.origin.distance_squared_to(tb.origin) > 0.000004:
		return false
	if absf(ta.basis.x.length() - tb.basis.x.length()) > 0.002 or absf(ta.basis.y.length() - tb.basis.y.length()) > 0.002 or absf(ta.basis.z.length() - tb.basis.z.length()) > 0.002:
		return false
	return ta.basis.x.normalized().dot(tb.basis.x.normalized()) > 0.9995 and ta.basis.y.normalized().dot(tb.basis.y.normalized()) > 0.9995 and ta.basis.z.normalized().dot(tb.basis.z.normalized()) > 0.9995

@rpc("any_peer", "unreliable_ordered")
func client_state(pos: Vector3, yaw: float, pitch: float, holding: bool, motion: float, mic: float, low := false) -> void:
	var p = body_of(multiplayer.get_remote_sender_id()) if hosting else null
	if not p:
		return
	p.position = p.position.lerp(pos, 0.5) if p.position.distance_to(pos) < 4.0 else pos
	p.rotation.y = lerp_angle(p.rotation.y, yaw, 0.5)
	p.head.rotation.x = clampf(pitch, -1.4, 1.4)
	p.crouch(low)
	p.holding = holding
	p.motion = motion
	p.mic = mic

@rpc("any_peer", "reliable")
func client_action(what: String, arg = null) -> void:
	var g = ui.game
	var p = body_of(multiplayer.get_remote_sender_id()) if hosting else null
	if not p or g.over:
		return
	if what == "chat":
		if typeof(arg) == TYPE_INT and arg >= 0 and arg < CHAT.size():
			var who := name_of(p.peer_id)
			ui.say(who, CHAT[arg], p)
			for q in g.partners:           # pass it on to the others
				if q != p:
					send_to(q, "say", [who, CHAT[arg], p.slot])
		return
	g.act_as(p, do_action.bind(g, p, what, arg))

# runs with g.player swapped to the friend
func do_action(g, p, what: String, arg) -> void:
	match what:
		"use":
			p.frozen = false
			g.press_use()
		"click":
			p.frozen = false
			g.click()
		"drop":
			p.frozen = false
			g.drop_item()
		"offer":
			if arg is Array and arg.size() == 2 and arg[0] is String and arg[1] is int:
				var says := Store.offer(g, arg[0], arg[1])
				if says == "":
					p.frozen = false
					send_to(p, "close", [])
				else:
					send_to(p, "shop", [g.money, g.whip_owned, says])
		"select":
			if arg in ["sword", "camera", "flare", "sauce", "whip"]:
				Tools.select(g, arg)
		"torch":
			p.torch.visible = arg == true
			Lib.play_at(g, p.position, "switch", -8.0, 1.5)
			if p.torch.visible:
				Monsters.blink(g)
		"close": p.frozen = false
		"change":
			p.frozen = false
			if arg is int:
				g.give_change(arg)
		"pc":
			if arg is Array and arg.size() == 3 and arg[0] is String and arg[1] is int and arg[2] is int:
				g.office.act(arg[0], arg[1], arg[2])
				send_to(p, "pc", [g.office.view()])
		"serve":
			p.frozen = false
			g.decide(true, p.inspect)
		"draw":
			p.frozen = false
			if p.tool != "sword":
				Tools.select(g, "sword")
		"fuses":
			p.frozen = false
			g.set_power(true)
		"tuned":
			p.frozen = false
			if g.static_left > 0.0:
				Monsters.end_static(g)

# ------------------------------------------------------------------ friend side
func act(what: String, arg = null) -> void:
	if joined:
		client_action.rpc_id(1, what, arg)

@rpc("authority", "reliable")
func start_night(night: int, _slot: int) -> void:
	nodes.clear()
	goals.clear()
	others.clear()
	others_held.clear()
	last_tool = ""
	last_held = []
	ui.start_night(night, true)
	set_skin_.rpc_id(1, ui.settings.skin)
	night_ready.rpc_id(1)

# ------------------------------------------------------------------ proximity voice
# your mic as little chunks, sent to the other players; their distance to you
# decides how loud you are (AudioStreamPlayer3D does the maths)
func sync_voice() -> void:
	if not ui or not is_instance_valid(ui.mic):
		return
	if (hosting or joined) and ui.mic.active:
		ui.mic.voice_sink = send_voice
	else:
		ui.mic.voice_sink = Callable()

func send_voice(data: PackedByteArray) -> void:
	if hosting:
		for id in friends:
			if friends[id].ready:
				voice_from.rpc_id(id, 1, data)
	elif joined:
		voice.rpc_id(1, data)

@rpc("any_peer", "unreliable_ordered")
func voice(data: PackedByteArray) -> void:
	var g = ui.game
	var p = body_of(multiplayer.get_remote_sender_id()) if hosting else null
	if not p or not g:
		return
	p.hear(data)
	for q in g.partners:
		if q == p:
			continue
		var f = friends.get(q.peer_id)
		if f and f.ready:
			voice_from.rpc_id(q.peer_id, p.slot, data)

@rpc("authority", "unreliable_ordered")
func voice_from(slot: int, data: PackedByteArray) -> void:
	var g = ui.game
	if not g or g.over:
		return
	other_body(g, slot).hear(data)

# the body you see for another player
func other_body(g, slot: int):
	if not others.has(slot):
		var other := Player.new()
		other.remote = true
		other.game = g
		other.slot = slot
		g.add_child(other)
		others[slot] = other
		others_held[slot] = []
	return others[slot]

@rpc("authority", "reliable")
func world(creates: Array, updates: Array, gone: Array) -> void:
	var g = ui.game
	if not g or not g.puppet:
		return
	for c in creates:
		var parent: Node = g if c[1] == 0 else nodes.get(c[1])
		if not is_instance_valid(parent):
			continue
		var mk: Array = c[2]
		var n: Node3D
		match mk[0]:
			"m": n = Lib.model(mk[1], parent, Vector3.ZERO, 0.0, 1.0, mk[2])
			"batch":
				var b := Batch.new()
				for e in mk[1]:
					b.box(e[0], e[1], e[2])
				n = b.commit(parent, mk[2])
			"ball": n = Lib.ball(parent, Vector3.ZERO, mk[1], mk[2], mk[3])
			"label": n = Lib.label(parent, Vector3.ZERO, mk[1], mk[2], mk[3], 0.0, mk[4])
			"person":
				n = People.build(People.all()[mk[1]], parent)
				if not mk[2].is_empty():
					g.add_tells(n, mk[2])
			"light":
				n = OmniLight3D.new()
				n.light_color = mk[1]
				n.light_energy = mk[2]
				n.omni_range = mk[3]
				parent.add_child(n)
			_:
				n = Node3D.new()
				parent.add_child(n)
		if n:
			n.transform = c[3]
			n.visible = c[4]
			nodes[c[0]] = n
	for u in updates:
		var n = nodes.get(u[0])
		if is_instance_valid(n):
			n.visible = u[2]
			if n.position.distance_to(u[1].origin) > 3.0:
				n.transform = u[1]
				goals.erase(u[0])
			else:
				goals[u[0]] = u[1]
	for id in gone:
		var n = nodes.get(id)
		if is_instance_valid(n):
			n.queue_free()
		nodes.erase(id)
		goals.erase(id)

var send_clock := 0.0

# runs every physics frame on the friend's computer
func puppet_tick(g, delta: float) -> void:
	var me = g.player
	if me.frozen and ui.panel_kind == "" and not g.cutscene and not g.scaring:
		me.frozen = false
	for id in goals.keys():
		var n = nodes.get(id)
		if not is_instance_valid(n) or n.transform.is_equal_approx(goals[id]):
			goals.erase(id)
		else:
			n.transform = n.transform.interpolate_with(goals[id], minf(1.0, delta * 18.0))
	if g.over or not joined:
		return
	if g.cutscene:
		return
	send_clock -= delta
	if send_clock > 0.0:
		return
	send_clock = 1.0 / 20.0
	var holding: bool = not me.frozen and Input.is_physical_key_pressed(KEY_E)
	client_state.rpc_id(1, me.position, me.rotation.y, me.head.rotation.x, holding or me.holding, me.motion, ui.mic_level(), me.crouching)
	me.mic = ui.mic_level()

@rpc("authority", "unreliable_ordered")
func hud(d: Dictionary) -> void:
	var g = ui.game
	if not g or not g.puppet:
		return
	var me = g.player
	g.health = d.health
	g.money = d.money
	g.whip_owned = d.whip
	me.sanity = d.sanity
	g.guide_data = d.guide
	g.flares = d.flares
	g.sauce = d.sauce
	if d.power != g.power:
		g.set_power(d.power)
	ui.set_prompt(d.prompt)
	if d.tool != last_tool:
		last_tool = d.tool
		Tools.equip(me, d.tool)
	if d.held != last_held:
		last_held = d.held
		show_held(me, d.held)
	var here := {}
	for h in d.others:
		var slot: int = h[0]
		var fresh := not others.has(slot)
		var other = other_body(g, slot)
		here[slot] = true
		other.position = other.position.lerp(h[1], 0.5) if not fresh and other.position.distance_to(h[1]) < 4.0 else h[1]
		other.rotation.y = lerp_angle(other.rotation.y, h[2], 0.5) if not fresh else h[2]
		other.head.rotation.x = lerpf(other.head.rotation.x, h[3], 0.5) if not fresh else h[3]
		other.torch.visible = h[4]
		other.visible = not h[7]
		other.crouch(h[8])
		other.get_node("Tag").text = h[9]
		other.set_skin(h[10])
		if h[5] != other.tool:
			Tools.equip(other, h[5])
		if h[6] != others_held[slot]:
			others_held[slot] = h[6]
			show_held(other, h[6])
	for slot in others.keys():
		if not here.has(slot):
			others[slot].queue_free()
			others.erase(slot)
	var belt := ""
	var names := {"sword": "1 Sword", "camera": "2 Camera", "flare": "3 Flare x%d" % d.flares, "sauce": "4 Sauce x%d" % d.sauce}
	if d.whip:
		names["whip"] = "5 Whip"
	for k in names:
		belt += ("[%s]   " if me.tool == k else " %s    ") % names[k]
	ui.hud(d.tasks, d.clock, d.health, d.strikes, d.money, me.stamina, belt, ui.mic_level() if d.listener else -1.0)
	if d.listener:
		ui.noise(maxf(me.motion, ui.mic_level()))
	heart -= 0.05
	if d.near < 11.0 and heart <= 0.0:
		var near: float = 1.0 - d.near / 11.0
		heart = lerpf(1.15, 0.42, near)
		Lib.play(ui, "heart", lerpf(-14.0, 2.0, near))
		ui.pulse(near)

func show_held(p, held: Array) -> void:
	for c in p.hands.get_children():
		c.free()
	if held.is_empty():
		return
	if String(held[0]).begins_with("item:"):
		var kind: String = String(held[0]).trim_prefix("item:")
		var maker: Node = load("res://jobs.gd").new()
		var n: Node3D = maker.item_node(kind, Vector3.ZERO, p.hands)
		maker.free()
		var small: bool = kind in ["napkins", "cash", "parcel", "plank"]
		n.scale = Vector3.ONE * (0.65 if small else 0.55)
		n.position = Vector3(0, -0.1 if small else -0.25, 0)
	else:
		p.hold(held[0], held[1], held[2])

@rpc("authority", "reliable")
func event(what: String, args: Array) -> void:
	var g = ui.game
	if not g or not g.puppet:
		return
	match what:
		"sound":
			if args[1] == null:
				Lib.play(g, args[0], args[2], args[3])
			else:
				Lib.play_at(g, args[1], args[0], args[2], args[3])
		"hint": ui.hint(args[0], args[1])
		"ending":
			ui.close_panels()
			g.play_film("ending", func(): g.player.frozen = true)
		"banner": ui.banner(args[0], args[1])
		"flash": ui.flash(args[0])
		"say":
			if not others.has(args[2]):
				other_body(g, args[2])
			ui.say(args[0], args[1], others.get(args[2]))
		"scare":
			ui.close_panels()
			g.player.frozen = true
			g.play_scare(args[0])
			await get_tree().create_timer(1.75).timeout
			if is_instance_valid(g) and not g.over:
				g.player.frozen = false
		"inspect": ui.open_inspect(args[0])
		"fuses": ui.open_fuses(args[0], args[1])
		"shop": ui.shop_panel(args[0], args[1], args[2])
		"register": ui.register_panel(args[0], args[1])
		"pc": ui.pc_panel(args[0])
		"kicked":
			ui.close_panels()
			g.player.position = Store.DOOR_OUT
			ui.banner(args[0], 3.0)
		"tuner": ui.open_tuner()
		"close": ui.close_panels()
		"end":
			g.over = true
			g.player.frozen = true
			ui.end_screen(args[0], args[1], args[2], args[3])
