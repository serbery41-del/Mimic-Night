extends RefCounted
# everything that hunts you, and the one thing that beats each of them
#   mimic      -> sword
#   long man   -> watch him (he freezes), then take his photo
#   snack biter-> throw hot sauce at its box
#   crawler    -> hit the red pump shut-off under the canopy
#   static     -> tune the office radio until the noise cancels out
#   high beams -> blink your flashlight back at it three times
#   listener   -> stand still and keep quiet
#   moth       -> fire a flare and let it chase the light
#   lurker     -> don't follow it; if you do, light up the canopy roof, then use the sword
#   manager    -> can't be beaten: clock out to stall him, fuel the truck, leave

const Lib := preload("res://lib.gd")
const People := preload("res://people.gd")
const FX := preload("res://fx.gd")
const STOP_POS := Vector3(0, 0, 14.6)
const CLOCK_POS := Vector3(-6.8, 1.0, -0.7)
const ROOF := Vector3(1.6, 4.15, 14.0)
const BAIT_LINES := ["Hey! Over here! My car just died!", "Please? It's only a few steps.", "I think I dropped my wallet out here...", "You work here, right? Come look at this."]
const FRIEND_LINES := ["It's me! I locked myself out, come here!", "Hey, partner. Come see what I found.", "Quick! Outside! I need you!"]

static func threat_types() -> Array:
	return ["chaser", "long", "crawler", "listener", "moth", "lurker", "beams", "static", "n6"]

static func spawn(g, type: String, file: String, pos: Vector3, size := 1.0, extra := {}) -> Dictionary:
	var node := Lib.model(file, g, pos, 0.0, size)
	var m := {"type": type, "node": node, "seen": 0.0, "stun": 0.0, "age": 0.0}
	m.merge(extra, true)
	g.monsters.append(m)
	FX.rise(node, size)
	return m

# take a monster away with a little exit animation
static func leave(g, m: Dictionary, how := "melt") -> void:
	if not g.monsters.has(m):
		return
	g.monsters.erase(m)
	var n: Node3D = m.node
	if not is_instance_valid(n):
		return
	var rig := n.get_node_or_null("Rig")       # the lurker in disguise has none
	if rig:
		rig.posed = true
	var t := n.create_tween()
	match how:
		"melt":
			t.tween_property(n, "scale", Vector3(n.scale.x * 1.3, 0.02, n.scale.z * 1.3), 0.7).set_ease(Tween.EASE_IN)
		"spin":
			t.tween_property(n, "rotation:y", n.rotation.y + TAU * 3.0, 0.8)
			t.parallel().tween_property(n, "scale", Vector3.ONE * 0.02, 0.8).set_ease(Tween.EASE_IN)
		"sink":
			t.tween_property(n, "position:y", n.position.y - 3.0, 1.4).set_trans(Tween.TRANS_SINE)
		"flee":
			var away: Vector3 = (n.position - g.player.position).normalized() * 9.0
			n.rotation.y = atan2(away.x, away.z)
			t.tween_property(n, "position", n.position + Vector3(away.x, 0, away.z), 0.9)
			t.parallel().tween_property(n, "scale", Vector3.ONE * 0.05, 0.9).set_ease(Tween.EASE_IN)
		"burn":
			FX.burst(g, n.position + Vector3(0, 1.4, 0), Color(1.0, 0.5, 0.1), 26, 1.6)
			t.tween_property(n, "rotation:z", 1.4, 0.5)
			t.parallel().tween_property(n, "scale", Vector3.ONE * 0.02, 0.9)
	t.tween_callback(n.queue_free)

static func setup(g) -> void:
	var stop := Lib.model("pump_stop", g, STOP_POS, PI)
	Lib.label(g, STOP_POS + Vector3(0, 1.62, 0), "PUMP SHUT-OFF", 0.0026, Color(1.0, 0.85, 0.3), PI)
	Lib.collider(g, STOP_POS + Vector3(0, 0.6, 0), Vector3(0.3, 1.2, 0.3))
	g.add_use(STOP_POS + Vector3(0, 1.14, 0), func(): return "SLAM the pump shut-off" if g.has_monster("crawler") else "", func():
		Lib.play(g, "punch", 2.0)
		FX.squash(stop)
		for m in g.monsters.duplicate():
			if m.type == "crawler":
				Lib.play_at(g, m.node.position, "screech", 6.0)
				leave(g, m, "melt")
				g.beat("crawler")
				g.ui.hint("The pumps die. With no fuel, the crawler shrivels into the asphalt.", 5.0))
	var clock := Lib.model("time_clock", g, CLOCK_POS, PI / 2)
	Lib.label(g, CLOCK_POS + Vector3(0.12, 0.72, 0), "TIME CLOCK", 0.0026, Color(1.0, 0.85, 0.3), PI / 2)
	g.add_use(CLOCK_POS + Vector3(0, 0.3, 0), func(): return "Punch your time card" if g.n6 and g.n6.here("grim_reaper") else "CLOCK OUT" if g.finale and g.clock_wait <= 0.0 else "", func():
		Lib.play(g, "punch", 4.0)
		FX.squash(clock)
		if g.n6 and g.n6.here("grim_reaper"):
			g.n6.beat_kind("grim_reaper", "*KA-CHUNK*  The clock runs forward again. Your time isn't up.", "sink")
			return
		g.clock_wait = 40.0
		for m in g.monsters:
			if m.type == "chaser" and m.file == "manager":
				m.stun = 16.0
		g.ui.hint("*KA-CHUNK*  \"You're... off the clock?\"  The Manager stops to check his watch. GO!", 6.0))

# ------------------------------------------------------------------ spawning
static func schedule(g, delta: float) -> void:
	var cfg: Dictionary = g.cfg
	if cfg.long > 0.0 and not g.has_monster("long"):
		g.long_timer -= delta
		if g.long_timer <= 0.0:
			g.long_timer = cfg.long * g.rng.randf_range(0.8, 1.2)
			var spots := [Vector3(-19.5, 0, 1.6), Vector3(-13.5, 0, -8.0), Vector3(-9.0, 0, 2.8), Vector3(-5.8, 0, 3.8), Vector3(1.0, 0, -4.2), Vector3(-5, 0, -3.4), Vector3(1.5, 0, 4.0), Vector3(-6, 0, -1.2)]
			spots.shuffle()
			for s in spots:
				if g.crew().all(func(p): return g.flat_dist(s, p.position) > 4.5 and not g.looking_at(s + Vector3(0, 1.5, 0), 0.6, p)):
					spawn(g, "long", "long_man", s, 0.88)
					Lib.play_at(g, s + Vector3(0, 2, 0), "breath", 8.0, 0.7)
					g.ui.hint("The air goes cold. Someone very tall is inside.", 4.0)
					break
	var outside: Array = g.crew().filter(func(p): return g.zone(p.position) == "out")
	if cfg.crawler > 0.0 and not outside.is_empty() and not g.has_monster("crawler"):
		g.crawl_timer -= delta * 4.0
		if g.crawl_timer <= 0.0:
			g.crawl_timer = cfg.crawler
			var s := Vector3(14 if outside[0].position.x < 0 else -14, 0, 18)
			spawn(g, "crawler", "pump_crawler", s, 1.0, {"life": 1.2})
			Lib.play_at(g, s, "skitter", 12.0)
			g.ui.hint("Something is skittering out by the pumps.", 4.0)
	if cfg.static > 0.0:
		if g.static_left > 0.0:
			g.static_left -= delta
			if g.static_left <= 0.0:
				g.clear_monster("static")
				g.set_power(false)
				g.jumpscare("static", 1)
		else:
			g.static_timer -= delta
			if g.static_timer <= 0.0:
				g.static_timer = cfg.static * g.rng.randf_range(0.8, 1.3)
				g.static_left = 35.0
				g.monsters.append({"type": "static", "node": Lib.model("static", g, Vector3(3.8, 1.0, -4.25), 0, 0.22), "stun": 0.0})
				Lib.play_at(g, Vector3(3.8, 1, -4.5), "static", 6.0)
				g.ui.hint("The office screen is crackling.", 4.0)
	if cfg.beams > 0 and not g.beams_done and g.handled >= 3 and not g.customer:
		g.beams_done = true
		g.next_customer = 24.0
		start_beams(g)
	if cfg.listener > 0.0 and not g.has_monster("listener"):
		g.listener_timer -= delta
		if g.listener_timer <= 0.0:
			g.listener_timer = cfg.listener * g.rng.randf_range(0.85, 1.2)
			start_listener(g, Vector3(0, 0, 4.0) if g.flat_dist(g.player.position, Vector3(0, 0, 4)) > 4.0 else Vector3(-13, 0, 2))
	if cfg.moth > 0.0 and not g.has_monster("moth"):
		g.moth_timer -= delta
		if g.moth_timer <= 0.0:
			g.moth_timer = cfg.moth * g.rng.randf_range(0.85, 1.2)
			start_moth(g, Vector3(-12 if g.player.position.x > 0 else 12, 0, 21))
	if g.baits > 0 and not g.has_monster("lurker") and g.handled >= (2 if g.baits == cfg.bait else 4):
		if g.crew().all(func(p): return g.zone(p.position) != "out"):
			g.baits -= 1
			start_lurker(g)

static func start_beams(g) -> void:
	var car := Lib.model("high_beams", g, Vector3(9.8, 0, 20), PI)
	var m := {"type": "beams", "node": car, "blinks": 0, "window": 0.0, "stun": 0.0}
	g.monsters.append(m)
	Lib.play_at(g, g.WINDOW_SPOT, "roar2", 6.0, 0.6)
	g.ui.hint("A car with no driver is pulling into the drive-thru...", 6.0)
	var t := car.create_tween()
	m["tween"] = t
	t.tween_property(car, "position", Vector3(9.4, 0, 1.0), 7.0)
	t.tween_property(car, "rotation:y", PI * 1.5, 0.7).set_trans(Tween.TRANS_BACK)     # turns to look in at you
	t.tween_interval(8.3)
	t.tween_callback(func():
		if g.monsters.has(m):
			g.monsters.erase(m)
			car.queue_free()
			g.jumpscare("high_beams", 1))

# called whenever someone switches their flashlight on
static func blink(g) -> void:
	for m in g.monsters.duplicate():
		if m.type != "beams":
			continue
		var to: Vector3 = m.node.position + Vector3(0, 1.0, 0) - g.player.camera.global_position
		if to.length() > 16.0 or (-g.player.camera.global_basis.z).dot(to.normalized()) < 0.75:
			g.ui.hint("Point the light AT the car.", 2.0)
			return
		m.blinks += 1
		m.window = 4.0
		Lib.play_at(g, m.node.position, "car", 0.0, 1.6)
		FX.squash(m.node)
		if m.blinks < 3:
			g.ui.hint("It blinks back...  (%d/3)" % m.blinks, 2.0)
			return
		g.monsters.erase(m)
		g.beat("beams")
		g.ui.hint("It dips its headlights, politely, and reverses into the dark.", 5.0)
		var car: Node3D = m.node
		m.tween.kill()          # stop it arriving while it backs away
		var t := car.create_tween()      # replaces the arrival: the old tween no longer finds it in the list
		t.tween_property(car, "rotation:y", PI, 0.3)
		t.tween_property(car, "position", Vector3(10.5, 0, 30), 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(car.queue_free)

static func start_listener(g, at: Vector3) -> void:
	var m := spawn(g, "listener", "listener", at, 1.0, {"quiet": 0.0, "goal": at, "heard": 0.0})
	Lib.play_at(g, at + Vector3(0, 1.6, 0), "click_mouth", 10.0)
	g.ui.hint("Clicking... something with no eyes is listening. Don't move. Don't talk.", 6.0)

static func start_moth(g, at: Vector3) -> void:
	spawn(g, "moth", "moth", at, 1.0, {"sound": 0.0})
	Lib.play_at(g, at + Vector3(0, 1.6, 0), "flutter", 12.0)
	g.ui.hint("Heavy wings outside. It is coming to the light.", 5.0)

static func start_lurker(g) -> void:
	var at := Vector3(2.2, 0, 17.5)
	var friend: bool = not g.partners.is_empty()
	var node: Node3D
	if friend:
		node = load("res://wardrobe.gd").build(g, g.partners[0].skin, at, PI)
	else:
		node = Node3D.new()
		g.add_child(node)
		node.position = at
		node.rotation.y = PI
		var id: int = 5 + g.rng.randi() % (People.all().size() - 5)
		People.build(People.all()[id], node)
	g.monsters.append({"type": "lurker", "node": node, "state": "call", "t": 0.0, "say": 0.0, "lines": FRIEND_LINES if friend else BAIT_LINES, "n": 0, "stun": 0.0, "seen": 0.0, "under": 0.0})

static func end_static(g) -> void:
	g.static_left = 0.0
	for m in g.monsters.duplicate():
		if m.type == "static":
			leave(g, m, "spin")
			g.beat("static")
	Lib.play(g, "switch")
	g.ui.hint("The two noises cancel out. The screen goes black.", 4.0)

# ------------------------------------------------------------------ weapons hitting things
static func photographed(g, m: Dictionary) -> void:
	if m.type == "n6":
		g.n6.snapped_(m)
		return
	if m.type == "long" and m.seen > 0.4:
		Lib.play_at(g, m.node.position + Vector3(0, 2, 0), "screech", 4.0, 0.7)
		leave(g, m, "spin")
		g.beat("long")
		g.ui.hint("*FLASH*  He can't stand having his picture taken. He folds up and is gone.", 5.0)

static func sauced(g, at: Vector3) -> void:
	if g.n6:
		g.n6.sauced(at)
	for m in g.monsters.duplicate():
		if m.type == "biter" and g.flat_dist(m.node.global_position, at) < 1.3:
			var pos: Vector3 = m.node.global_position
			m.eyes.queue_free()
			g.monsters.erase(m)
			Lib.play_at(g, pos, "screech", 8.0, 1.4)
			g.beat("biter")
			g.ui.hint("\"HHHOT! HOT HOT HOT!\"  It bursts out of the box and runs for water.", 5.0)
			var runner := Lib.model("snack_biter", g, pos, PI / 2, 0.55)
			var away := Vector3(pos.x - g.player.position.x, 0, pos.z - g.player.position.z).normalized()
			runner.rotation.y = atan2(away.x, away.z)
			var t := runner.create_tween()
			for i in 5:
				var to := pos + away * (i + 1) * 0.8
				t.tween_property(runner, "position", Vector3(to.x, 0.5 if i % 2 == 0 else 0.0, to.z), 0.16)
			t.tween_property(runner, "scale", Vector3.ONE * 0.01, 0.25)
			t.tween_callback(runner.queue_free)

# ------------------------------------------------------------------ behaviour
static func nearest(g, at: Vector3):
	var best = g.player
	for p in g.crew():
		if g.flat_dist(at, p.position) < g.flat_dist(at, best.position):
			best = p
	return best

static func caught(g, m: Dictionary, p, reach := 0.95) -> bool:
	return g.flat_dist(m.node.position, p.position) < reach and g.zone(m.node.position) == g.zone(p.position)

static func update(g, delta: float) -> void:
	g.clock_wait -= delta
	for m in g.monsters.duplicate():
		if g.scaring:
			return
		if not g.monsters.has(m):
			continue
		var node: Node3D = m.node
		match m.type:
			"chaser":
				var p = nearest(g, node.position)
				if m.stun > 0.0:
					m.stun -= delta
					if m.file == "manager" and m.stun > 5.0:
						node.rotation.x = 0.12            # looking down at his watch
					else:
						node.rotation.z = sin(m.stun * 30.0) * 0.08
					continue
				node.rotation.x = 0.0
				m.noise -= delta
				if m.noise <= 0.0:
					m.noise = 2.6
					Lib.play_at(g, node.position, "growl" if randf() < 0.5 else "monster2", 4.0)
				g.step_to(node, g.route(node.position, p.position), m.speed, delta)
				if caught(g, m, p):
					var file: String = m.file
					var speed: float = m.speed
					g.drop_monster(m)
					g.jumpscare(file, 1, p)
					if file == "manager" and g.health > 0:
						g.spawn_chaser("manager", Vector3(0, 0, 20), speed, 5.0)
			"long":
				var p = nearest(g, node.position)
				var seen: bool = g.crew().any(func(q): return g.looking_at(node.position + Vector3(0, 2.6, 0), 0.82, q) or g.looking_at(node.position + Vector3(0, 1.3, 0), 0.82, q))
				if m.stun > 0.0:
					m.stun -= delta
				elif seen:
					if m.seen == 0.0:
						Lib.play_at(g, node.position + Vector3(0, 2.5, 0), "breath", 2.0, 1.3)
					m.seen += delta
					node.rotation.z = minf(m.seen * 0.05, 0.14)      # slowly tilts his head at you
					if m.seen > 1.5 and not m.get("told", false):
						m.told = true
						g.ui.hint("He's frozen. Don't look away... [2] CAMERA, then click.", 5.0)
				else:
					m.seen = 0.0
					g.step_to(node, g.route(node.position, p.position), 0.7 + g.night * 0.12, delta)
					if caught(g, m, p, 0.9):
						g.drop_monster(m)
						g.jumpscare("long_man", 1, p)
			"crawler":
				var p = nearest(g, node.position)
				if m.stun > 0.0:
					m.stun -= delta
					continue
				if g.zone(p.position) != "out":
					var away: Vector3 = node.position + (node.position - p.position).normalized() * 10.0
					g.step_to(node, away, 6.0, delta)
					m.life -= delta
					if m.life <= 0.0:
						g.drop_monster(m)
				else:
					m.life = 1.2
					var zig := Vector3(sin(m.age * 6.0), 0, cos(m.age * 5.0)) * minf(g.flat_dist(node.position, p.position) * 0.2, 1.2)
					m.age += delta
					g.step_to(node, p.position + zig, 1.5 + g.night * 0.18, delta)
					if g.flat_dist(node.position, p.position) < 1.1:
						g.drop_monster(m)
						g.jumpscare("pump_crawler", 1, p)
			"biter":
				var ms := Time.get_ticks_msec() / 1000.0
				node.rotation.z = sin(ms * 30.0) * 0.09 if fmod(ms, 3.5) < 0.4 else 0.0
			"listener":
				update_listener(g, m, delta)
			"moth":
				update_moth(g, m, delta)
			"lurker":
				update_lurker(g, m, delta)
			"beams":
				m.window -= delta
				if m.window <= 0.0:
					m.blinks = 0
				node.position.x = 9.4 + sin(Time.get_ticks_msec() * 0.04) * 0.01 if node.position.z < 1.5 else node.position.x

static func update_listener(g, m: Dictionary, delta: float) -> void:
	var node: Node3D = m.node
	m.age += delta
	var loud = null
	var level := 0.0
	for p in g.crew():
		var v: float = g.noise_of(p) * (1.35 if g.flat_dist(node.position, p.position) < 3.0 else 1.0)
		if v > level:
			level = v
			loud = p
	var p = nearest(g, node.position)
	if level > 0.34 and m.age > 1.8:        # a short grace period to freeze
		if m.heard <= 0.0:
			Lib.play_at(g, node.position + Vector3(0, 1.6, 0), "screech", 4.0, 0.8)
		m.heard = 2.0
		m.goal = loud.position
		m.quiet = maxf(m.quiet - delta * 2.0, 0.0)
	else:
		m.quiet += delta
		if m.heard <= 0.0 and int((m.age - delta) / 2.2) != int(m.age / 2.2):
			Lib.play_at(g, node.position + Vector3(0, 1.6, 0), "click_mouth", 8.0, randf_range(0.8, 1.15))
			m.goal = p.position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
			if g.zone(m.goal) == "out" and g.zone(p.position) != "out":
				m.goal = p.position
	m.heard -= delta
	var hunting: bool = m.heard > 0.0
	node.rotation.x = 0.22 if hunting else 0.0
	if g.flat_dist(node.position, m.goal) > (0.5 if hunting else 1.3):
		g.step_to(node, g.route(node.position, m.goal), 3.1 if hunting else 0.6, delta)
	elif not hunting:
		node.rotation.z = sin(m.age * 3.0) * 0.1          # cocks its head, listening
	if caught(g, m, p, 1.0) and g.noise_of(p) > 0.12 and m.age > 2.0:
		g.drop_monster(m)
		g.jumpscare("listener", 1, p)
	elif m.quiet > 9.0 or m.age > 40.0:
		leave(g, m, "sink")
		g.beat("listener")
		g.ui.hint("It hears nothing. It loses interest and crawls away.", 4.0)

static func update_moth(g, m: Dictionary, delta: float) -> void:
	var node: Node3D = m.node
	m.age += delta
	node.get_node("Rig").position.y = 0.35 + sin(m.age * 4.0) * 0.18
	m.sound -= delta
	if m.sound <= 0.0:
		m.sound = 1.9
		Lib.play_at(g, node.position + Vector3(0, 1.6, 0), "flutter", 6.0, randf_range(0.9, 1.2))
	var flare = g.flare_pos()
	if flare != null:
		g.step_to(node, g.route(node.position, flare), 4.5, delta)
		if g.flat_dist(node.position, flare) < 0.8:
			Lib.play_at(g, node.position, "screech", 6.0, 1.2)
			leave(g, m, "burn")
			g.beat("moth")
			g.ui.hint("It wraps its wings around the flare... and goes up like paper.", 5.0)
		return
	var p = nearest(g, node.position)
	for q in g.crew():                        # a lit flashlight is irresistible
		if q.torch.visible:
			p = q
	var speed: float = (1.1 + g.night * 0.08) * (1.8 if p.torch.visible else 1.0)
	g.step_to(node, g.route(node.position, p.position), speed, delta)
	if caught(g, m, p, 1.0):
		g.drop_monster(m)
		g.jumpscare("moth", 1, p)

static func update_lurker(g, m: Dictionary, delta: float) -> void:
	var node: Node3D = m.node
	m.t += delta
	match m.state:
		"call":
			var p = nearest(g, node.position)
			m.say -= delta
			if m.say <= 0.0:
				m.say = 4.5
				var line: String = m.lines[m.n % m.lines.size()]
				m.n += 1
				g.ui.hint("From outside:  \"%s\"" % line, 3.8)
				Lib.play(g, ["human1", "human2", "human3"][m.n % 3], -5.0, 0.9)
				FX.wave(node)
			node.rotation.y = atan2(p.position.x - node.position.x, p.position.z - node.position.z)
			if g.zone(p.position) == "out" and g.flat_dist(node.position, p.position) < 10.0:
				m.state = "lead"
				m.t = 0.0
				g.ui.hint("\"Yes! This way!\"", 2.5)
			elif m.t > 30.0:
				g.ui.hint("Whoever was out there has stopped calling.", 4.0)
				leave(g, m, "sink")
				g.beat("lurker")
		"lead":
			if g.step_to(node, Vector3(3.6, 0, 14.2), 3.2, delta):
				Lib.play_at(g, ROOF, "laugh", 8.0)
				g.ui.hint("They ducked behind the pillar... and they're gone. Something scrapes overhead.", 5.0)
				node.queue_free()
				var top := Lib.model("mimic_true", g, ROOF, 0.0, 0.9)
				top.get_node("Rig").posed = true
				top.get_node("Rig").attack = 0.5
				top.rotation.x = 0.5            # leaning over the edge
				var glare := OmniLight3D.new()  # so you can spot it from the yard, if you think to look up
				glare.position = Vector3(0, 1.9, 1.1)
				glare.light_color = Color(1.0, 0.2, 0.15)
				glare.light_energy = 2.2
				glare.omni_range = 2.8
				top.add_child(glare)
				FX.rise(top, 0.9)
				m.node = top
				m.state = "roof"
				m.t = 0.0
		"roof":
			var lit: bool = g.crew().any(func(q): return q.torch.visible and g.looking_at(ROOF + Vector3(0, 1.0, 0), 0.93, q))
			m.seen = m.seen + delta if lit else 0.0
			node.position.y = ROOF.y + sin(m.t * 2.0) * 0.03
			if m.seen > 0.7:
				Lib.play_at(g, ROOF, "screech", 10.0)
				g.ui.hint("Caught in the light, it falls off the roof! [1] SWORD, NOW!", 5.0)
				m.state = "fall"
				var down := Vector3(ROOF.x, 0, ROOF.z + 1.3)
				var t := node.create_tween()
				t.tween_property(node, "rotation:x", -PI, 0.5)
				t.parallel().tween_property(node, "position", down, 0.6).set_ease(Tween.EASE_IN)
				t.tween_callback(func():
					if g.monsters.has(m):
						g.monsters.erase(m)
						node.queue_free()
						Lib.play_at(g, down, "bang", 8.0)
						FX.burst(g, down + Vector3(0, 0.2, 0), Color(0.6, 0.5, 0.45), 18, 1.4)
						g.spawn_chaser("mimic_true", down, g.cfg.chase - 0.5, 3.5)
						g.beat("lurker"))
				return
			for p in g.crew():
				if absf(p.position.x) < 3.9 and absf(p.position.z - 12.0) < 2.4:
					m.under += delta
					if m.under > 0.9:
						g.drop_monster(m)
						g.jumpscare("lurker", 1, p)
					return
			m.under = 0.0
			if m.t > 30.0:
				g.ui.hint("The scraping stops. It got bored of waiting.", 4.0)
				leave(g, m, "sink")
				g.beat("lurker")
