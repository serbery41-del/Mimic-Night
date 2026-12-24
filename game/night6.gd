extends Node3D
# the sixth night: twelve visitors, never more than two at a time, each with one way out

const Lib := preload("res://lib.gd")
const FX := preload("res://fx.gd")
const Monsters := preload("res://monsters.gd")

const DOOR := Vector3(0, 0, 5.6)
const SPAWNS := [Vector3(-11, 0, 9), Vector3(11, 0, 11), Vector3(0, 0, 19), Vector3(-6, 0, 15), Vector3(7, 0, 17)]
const INDOOR := [Vector3(-5.8, 0, 3.8), Vector3(1.0, 0, -4.2), Vector3(-9.0, 0, 2.8), Vector3(-13.5, 0, -8.0), Vector3(1.5, 0, 4.0), Vector3(-19.5, 0, 1.6), Vector3(5.6, 0, 3.8), Vector3(-5, 0, -3.4)]
const WINDOWS := [Vector3(-4.1, 0, 5), Vector3(4.1, 0, 5), Vector3(7, 0, 1.0)]
const CLUES := {
	"grim_reaper": ["tick", "The wall clock is running BACKWARDS."],
	"bear": ["metal", "Something heavy is tearing through the bins."],
	"old_jubilee": ["tick", "Winding. Ticking. A little drum."],
	"krampus": ["chains", "Chains drag across the floor."],
	"plague_doctor": ["cough", "Someone is coughing on the radio."],
	"scarecrow": ["paper", "There is straw on the floor."],
	"wendigo": ["breath", "A friend's voice:  \"%s...  %s, come here.\""],
	"mummy": ["weird", "Dust sifts from the ceiling. A slow shuffle."],
	"lantern_head": ["howl", "An orange glow moves outside."],
	"giggles": ["laugh", "A balloon drifts in through the door."],
	"porcelain_doll": ["laugh", "A music box. Was that doll there before?"],
	"whistler": ["whistle", "Someone is whistling."],
}

var g
var queue: Array = []
var done: Array = []
var wait := 14.0
var dog: Node3D
var dog_found := false
var dog_spot := Vector3.ZERO
var bark := 0.0
var closed := [false, false, false]
var cloth: Array = []
var extras: Array = []        # props belonging to monsters that are here

func setup() -> void:
	queue = CLUES.keys()
	queue.shuffle()
	queue.erase("whistler")
	queue.insert(g.rng.randi_range(1, 3), "whistler")
	# the night dog hides somewhere new each time
	var hides := [Vector3(-12.8, 0, -12.2), Vector3(-19.6, 0, -12.2), Vector3(16.0, 0, -3.2), Vector3(-6.0, 0, -4.4), Vector3(-9.0, 0, 9.0)]
	dog_spot = hides[g.rng.randi() % hides.size()]
	dog = Lib.model("night_dog", g, dog_spot, g.rng.randf() * TAU)
	g.add_use(dog_spot + Vector3(0, 0.6, 0), func(): return "Call the dog" if not dog_found else "", func():
		dog_found = true
		Lib.play(g, "bark", 2.0)
		g.ui.hint("A good dog. It will stay with you all night.", 4.0))
	for i in 3:
		var at: Vector3 = WINDOWS[i]
		var side := i == 2
		var c := Node3D.new()
		g.add_child(c)
		c.position = at + (Vector3(-0.2, 1.75, 0) if side else Vector3(0, 1.75, -0.2))
		for k in 7:
			var off := (k - 3) * (0.3 if side else 0.82)
			Lib.box(c, Vector3(0, 0, off) if side else Vector3(off, 0, 0), Vector3(0.07 + 0.05 * (k % 2), 1.75, 0.3) if side else Vector3(0.82, 1.75, 0.07 + 0.05 * (k % 2)), Color(0.34, 0.04, 0.06).darkened(0.25 * (k % 2)), false)
		c.visible = false
		cloth.append(c)
		var stand := at + (Vector3(-0.7, 1.5, -1.3) if side else Vector3(1.5 if at.x < 0 else -1.5, 1.5, -0.45))
		Lib.label(g, stand, "CURTAIN", 0.0022, Color(0.9, 0.6, 0.6), 0.0, true)
		g.add_use(stand, func(): return "Open the curtain" if closed[i] else "Close the curtain", func():
			closed[i] = not closed[i]
			c.visible = closed[i]
			Lib.play(g, "paper", 2.0, 0.6))
	# trash bag for the bear, coffee for the doctor, lockers for the doll, clock for the reaper
	var bag_home := Vector3(1.7, 0, 4.4)
	var bag := Lib.model("trash_bag", g, bag_home)
	g.add_use(bag_home + Vector3(0, 0.5, 0), func(): return "Take the trash bag" if g.carry == "" and here("bear") else "", func():
		g.carry = "n6bag"
		bag.visible = false
		g.player.undo = func(): bag.visible = true
		g.player.hold("trash_bag", 0.55, Vector3(0, -0.25, 0)))
	g.add_use(Vector3(-10, 1.2, 7), func(): return "Throw the bag in the dumpster" if g.carry == "n6bag" else "", func():
		g.carry = ""
		g.player.hold("")
		bag.visible = true
		Lib.play(g, "metal", 4.0)
		beat_kind("bear", "The bear goes after the trash and does not come back."))
	g.add_use(Vector3(3.8, 1.35, -0.2), func(): return "Brew a cup for the doctor" if g.carry == "" and here("plague_doctor") else "", func():
		g.carry = "n6cup"
		g.player.hold("coffee", 0.4, Vector3(0, -0.1, 0))
		Lib.play(g, "gulp", 0.0, 0.6))
	g.add_use(Vector3(-6.5, 1.1, -3.3), func(): return "Shut her in the locker" if g.carry == "n6doll" else "", func():
		g.carry = ""
		g.player.hold("")
		Lib.play(g, "bang", 4.0)
		beat_kind("porcelain_doll", "She knocks twice from inside. Then nothing."))

func here(kind: String):
	for m in g.monsters:
		if m.type == "n6" and m.kind == kind:
			return m
	return null

func finished() -> bool:
	return done.size() >= CLUES.size()

func beat_kind(kind: String, why: String, how := "melt") -> void:
	var m = here(kind)
	if m:
		beat(m, why, how)

func beat(m: Dictionary, why: String, how := "melt") -> void:
	if not done.has(m.kind):
		done.append(m.kind)
	g.beat(m.kind)
	drop_extras(m)
	Monsters.leave(g, m, how)
	g.ui.hint(why + "   (%d/%d)" % [done.size(), CLUES.size()], 5.0)

func drop_extras(m: Dictionary) -> void:
	for n in m.get("props", []):
		if is_instance_valid(n):
			n.queue_free()
	for u in m.get("uses", []):
		g.uses.erase(u)
	if m.kind == "plague_doctor" and g.carry == "n6cup":
		g.carry = ""
		g.player.hold("")

# it got you: it goes back in the line
func got(m: Dictionary, p) -> void:
	drop_extras(m)
	g.monsters.erase(m)
	m.node.queue_free()
	queue.append(m.kind)
	wait = 12.0
	g.jumpscare(m.kind, 1, p)

func spawn(kind: String) -> void:
	var p = g.player
	var far: Array = SPAWNS.filter(func(s): return g.flat_dist(s, p.position) > 9.0)
	var at: Vector3 = far[g.rng.randi() % far.size()] if not far.is_empty() else SPAWNS[0]
	if kind in ["krampus", "scarecrow", "mummy", "porcelain_doll"]:
		var ins: Array = INDOOR.filter(func(s): return g.flat_dist(s, p.position) > 5.0)
		at = ins[g.rng.randi() % ins.size()]
	if kind == "giggles":
		at = DOOR
	var node := Lib.model(kind, g, at, 0.0, {"porcelain_doll": 0.75, "bear": 1.0, "old_jubilee": 1.0}.get(kind, 0.95))
	var m := {"type": "n6", "kind": kind, "node": node, "t": 0.0, "stun": 0.0, "state": "come", "seen": 0.0, "props": [], "uses": [], "say": 0.0}
	g.monsters.append(m)
	FX.rise(node, node.scale.x)
	var clue: Array = CLUES[kind]
	var text: String = clue[1]
	if kind == "wendigo":
		text = text % [g.ui.settings.name, g.ui.settings.name]
	Lib.play(g, clue[0], 2.0, 0.8 if kind == "laugh" else 1.0)
	g.ui.hint(text, 6.0)
	match kind:
		"krampus":
			spill(m, at + Vector3(0, 0, 0.9))
		"scarecrow":
			for i in 14:
				var s := Lib.box(g, at + Vector3(g.rng.randf_range(-1.6, 1.6), 0.05, g.rng.randf_range(-1.6, 1.6)), Vector3(0.45, 0.02, 0.03), Color(0.75, 0.62, 0.22), false)
				s.rotation.y = g.rng.randf() * TAU
				m.props.append(s)
		"lantern_head":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.5, 0.1)
			l.light_energy = 2.0
			l.omni_range = 5.0
			l.position = Vector3(0, 2.0, 0.3)
			node.add_child(l)
		"giggles":
			var b := Lib.ball(g, DOOR + Vector3(0, 1.9, -1.8), 0.22, Color(0.85, 0.05, 0.05), true, Vector3(1, 1.25, 1))
			m.props.append(b)
			m.balloon = b
		"whistler":
			m.window = g.rng.randi() % 3
			m.state = "window"

func spill(m: Dictionary, at: Vector3) -> void:
	var mess := Lib.ball(g, at + Vector3(0, 0.03, 0), 0.45, Color(0.18, 0.03, 0.03), false, Vector3(1.2, 0.05, 1))
	m.props.append(mess)
	var use := {"pos": at + Vector3(0, 0.2, 0), "reach": 2.6, "hold": 3.0, "progress": 0.0, "mess": mess}
	use.prompt = func(): return "Hold: Clean it up"
	use.act = func(): beat_kind("krampus", "He watches you work, snorts, and drags his chains away.", "sink")
	m.uses.append(use)
	g.uses.append(use)

func update(delta: float) -> void:
	update_dog(delta)
	var active: Array = g.monsters.filter(func(x): return x.type == "n6")
	wait -= delta
	if active.size() < 2 and wait <= 0.0 and not queue.is_empty():
		wait = 22.0
		spawn(queue.pop_front())
	for m in active:
		if g.scaring or not g.monsters.has(m):
			return
		step(m, delta)

func update_dog(delta: float) -> void:
	bark -= delta
	if not dog_found:
		if bark <= 0.0:
			bark = 9.0
			Lib.play_at(g, dog.position, "bark", -8.0, 1.25)
		return
	var w = here("whistler")
	var host = g.host
	var goal: Vector3 = host.position + host.basis * Vector3(0.9, 0, 0.7)
	goal.y = 0.0
	if w and g.flat_dist(w.node.position, host.position) < 8.0:
		goal = w.node.position
		if bark <= 0.0:
			bark = 0.9
			Lib.play_at(g, dog.position, "bark", 2.0)
		if g.flat_dist(dog.position, w.node.position) < 1.4:
			beat(w, "The dog runs him off. He does not stop whistling until the horizon.", "flee")
			return
	if g.flat_dist(dog.position, goal) > 6.0:
		dog.position = goal
	elif g.flat_dist(dog.position, goal) > 0.3:
		g.step_to(dog, g.route(dog.position, goal), 5.0, delta)

func hidden(p) -> bool:
	return p.crouching and p.position.x > 4.0 and p.position.x < 6.9 and p.position.z > -1.0 and p.position.z < 3.4

func step(m: Dictionary, delta: float) -> void:
	var node: Node3D = m.node
	m.t += delta
	m.say -= delta
	var p = Monsters.nearest(g, node.position)
	var close: bool = Monsters.caught(g, m, p, 1.05)
	var walk := func(speed: float):
		g.step_to(node, g.route(node.position, p.position), speed, delta)
	if m.stun > 0.0:
		m.stun -= delta
		return
	match m.kind:
		"grim_reaper":
			if m.say <= 0.0:
				m.say = 1.0
				Lib.play(g, "tick", -10.0, 0.7)
			walk.call(0.8)
		"bear":
			if m.say <= 0.0:
				m.say = 3.5
				Lib.play_at(g, node.position, "growl", 6.0, 0.6)
			if m.t > 8.0:
				walk.call(0.95)
		"old_jubilee":
			if m.say <= 0.0:
				m.say = 2.0
				Lib.play_at(g, node.position + Vector3(0, 1.2, 0), "tick", 6.0)
			if g.power:
				m.seen = 0.0
				walk.call(1.0)
				if m.uses.is_empty():
					var use := {"pos": Vector3(-4.6, 1.4, -4.7), "reach": 2.6}
					use.prompt = func(): return "CUT the power" if g.power else ""
					use.act = func(): g.set_power(false)
					g.uses.push_front(use)
					m.uses.append(use)
			else:
				m.seen += delta          # winding down
				node.rotation.x = minf(m.seen * 0.03, 0.4)
				close = false
				if m.seen > 9.0:
					beat(m, "The key stops turning. He folds up like a chair.", "sink")
					return
		"krampus":
			if m.say <= 0.0:
				m.say = 4.0
				Lib.play_at(g, node.position, "chains", 4.0)
			if m.t > 18.0:
				walk.call(1.3)
		"plague_doctor":
			if m.say <= 0.0:
				m.say = 5.0
				Lib.play_at(g, node.position + Vector3(0, 1.8, 0), "cough", 8.0, 0.8)
			if g.carry != "n6cup" or g.flat_dist(node.position, p.position) > 2.6:
				walk.call(0.75)
			if m.uses.is_empty():
				var use := {"pos": node.position, "reach": 2.8, "cone": 0.5}
				use.prompt = func(): return "Offer him the coffee" if g.carry == "n6cup" else ""
				use.act = func():
					g.carry = ""
					g.player.hold("")
					Lib.play(g, "gulp", 4.0, 0.5)
					beat(m, "He lifts his mask just enough to drink. He nods, and leaves.", "sink")
				g.uses.push_front(use)
				m.uses.append(use)
			m.uses[0].pos = node.position + Vector3(0, 1.4, 0)
			if g.carry == "n6cup" and g.flat_dist(node.position, p.position) < 1.5:
				close = false
		"scarecrow":
			var lit: bool = g.crew().any(func(q): return q.torch.visible and g.looking_at(node.position + Vector3(0, 1.4, 0), 0.9, q))
			if m.state != "awake":
				close = false
				m.seen = m.seen + delta if lit else maxf(m.seen - delta, 0.0)
				node.rotation.z = sin(m.t * 30.0) * m.seen * 0.12
				if m.seen > 0.8:
					m.state = "awake"
					m.t = 0.0
					Lib.play_at(g, node.position, "screech", 8.0, 0.7)
					g.ui.hint("IT'S AWAKE. Get the light off it and get away.", 4.0)
				elif m.t > 22.0:
					beat(m, "Left in the dark, it is only straw and old clothes.", "sink")
					return
			else:
				walk.call(2.6)
				if not lit and m.t > 9.0:
					m.state = "come"
					m.t = 8.0
		"wendigo":
			if m.say <= 0.0:
				m.say = 6.0
				Lib.play_at(g, node.position + Vector3(0, 2.0, 0), ["human1", "human2", "human3"][g.rng.randi() % 3], 6.0, 0.6)
			walk.call(1.15)
			var flare = g.flare_pos()
			if flare != null and g.flat_dist(node.position, flare) < 4.5:
				Lib.play_at(g, node.position, "screech", 8.0, 0.6)
				beat(m, "It screams at the fire and bolts.", "burn")
				return
		"mummy":
			if m.say <= 0.0:
				m.say = 2.5
				Lib.play_at(g, node.position, "breath", 4.0, 0.55)
				var tag := Lib.box(node, Vector3(0.3, 1.25, 0.32), Vector3(0.1, 0.5, 0.02), Color(0.9, 0.85, 0.65), false)
				m.props.append(tag)
				if m.props.size() > 1:
					m.props.pop_front().queue_free()
			walk.call(0.85)
		"lantern_head":
			walk.call(1.1)
		"giggles":
			var b = m.get("balloon")
			if m.state == "come":
				close = false
				node.visible = false
				if is_instance_valid(b):
					var to: Vector3 = p.position + Vector3(0, 1.7, 0)
					b.position = b.position.move_toward(to, 0.75 * delta)
					if b.position.distance_to(to) < 0.9:
						node.visible = true
						node.position = p.position - p.camera.global_basis.z * 0.9
						node.position.y = 0.0
						got(m, p)
						return
			else:                        # popped: now keep your mouth shut
				close = false
				if m.say > 0.0 and m.t > 1.0 and g.crew().any(func(q): return g.noise_of(q) > 0.34):
					got(m, p)
					return
				if m.t > 7.0:
					beat(m, "It waited for you to laugh. You didn't.", "spin")
					return
				m.say = 1.0
		"porcelain_doll":
			var seen: bool = g.crew().any(func(q): return g.looking_at(node.position + Vector3(0, 0.9, 0), 0.8, q))
			if m.state == "held":
				return
			close = false
			if seen:
				m.seen += delta
				node.rotation.y = atan2(p.position.x - node.position.x, p.position.z - node.position.z)
			else:
				if m.seen > 0.1:          # looked away: she moves closer
					var ins: Array = INDOOR.filter(func(s): return g.flat_dist(s, p.position) < g.flat_dist(node.position, p.position) - 1.0 and g.flat_dist(s, p.position) > 2.0 and not g.looking_at(s + Vector3(0, 1, 0), 0.5, p))
					if ins.is_empty():
						m.near = m.get("near", 0) + 1
						var behind: Vector3 = p.position + p.camera.global_basis.z * 1.6
						node.position = Vector3(behind.x, 0, behind.z)
					else:
						node.position = ins[g.rng.randi() % ins.size()]
					Lib.play_at(g, node.position, "laugh", -2.0, 1.7)
					m.seen = 0.0
				if m.get("near", 0) >= 3:
					got(m, p)
					return
		"whistler":
			whistler(m, p, delta)
			return
	if close:
		got(m, p)

func whistler(m: Dictionary, p, delta: float) -> void:
	var node: Node3D = m.node
	var dist: float = g.flat_dist(node.position, p.position)
	if m.say <= 0.0:                    # loud when far, quiet when close
		m.say = 4.2
		Lib.play(g, "whistle", lerpf(-24.0, 4.0, clampf((dist - 2.0) / 14.0, 0.0, 1.0)))
	if m.state == "window":
		var w: Vector3 = WINDOWS[m.window]
		var outside := w + (Vector3(1.4, 0, 0) if m.window == 2 else Vector3(0, 0, 1.4))
		if g.flat_dist(node.position, outside) > 0.3:
			g.step_to(node, g.route(node.position, outside), 1.6, delta)
			m.t = 0.0
			return
		node.rotation.y = -PI / 2 if m.window == 2 else PI
		if not m.has("told"):
			m.told = true
			Lib.play_at(g, node.position, "tick", 4.0, 0.5)
			g.ui.hint("Bones click. He is looking in a window.", 4.0)
		if m.t > 9.0:
			if closed[m.window]:
				m.visits = m.get("visits", 0) + 1
				beat(m, "He sees only curtain. He shoulders his sack and moves on.", "sink")
			else:
				m.state = "hunt"
				m.t = 0.0
				node.position = DOOR
				Lib.play_at(g, DOOR, "door", 6.0, 0.6)
		return
	if hidden(p) and noise_ok(p):
		m.hid = m.get("hid", 0.0) + delta
		if m.hid > 6.0:
			beat(m, "He counts his bones, comes up one short, and goes looking elsewhere.", "sink")
		return
	m.hid = 0.0
	g.step_to(node, g.route(node.position, p.position), 0.9, delta)
	if Monsters.caught(g, m, p, 1.05):
		got(m, p)

func noise_ok(p) -> bool:
	return g.noise_of(p) < 0.34

# ---- things the tools do
func sworded() -> bool:
	for m in g.monsters.duplicate():
		if m.type != "n6" or not load("res://sword.gd").aimed(g, m.node.position + Vector3(0, 1.0, 0), 3.4):
			continue
		if m.kind == "mummy":
			beat(m, "You cut the loose bandage. He unravels into a heap.", "sink")
		elif m.kind == "giggles" and m.state == "come":
			continue
		else:
			Lib.play(g, "gong", 0.0, 1.8)
			m.stun = 0.6
			g.ui.hint("The blade does nothing to this one. Check the book (B).", 3.0)
		return true
	var clown = here("giggles")
	if clown and clown.state == "come" and load("res://sword.gd").aimed(g, clown.balloon.position, 3.6):
		Lib.play(g, "bang", 6.0, 1.9)
		FX.burst(g, clown.balloon.position, Color(0.9, 0.1, 0.1), 14, 0.9)
		clown.balloon.queue_free()
		clown.state = "quiet"
		clown.t = 0.0
		g.ui.hint("POP.  ...don't. make. a. sound.", 5.0)
		return true
	return false

func snapped_(m: Dictionary) -> void:
	if m.kind == "porcelain_doll" and m.state != "held" and g.carry == "":
		m.state = "held"
		m.node.visible = false
		g.carry = "n6doll"
		g.player.hold("porcelain_doll", 0.3, Vector3(0, -0.45, 0))
		g.player.undo = func():
			m.state = "come"
			m.node.visible = true
		g.ui.hint("*FLASH*  She goes stiff in your hands. The lockers. NOW.", 5.0)

func sauced(at: Vector3) -> void:
	var m = here("lantern_head")
	if m and g.flat_dist(m.node.global_position, at) < 2.2:
		Lib.play_at(g, m.node.position, "splat", 8.0)
		beat(m, "Sizzle. The flame goes out and the pumpkin rolls away.", "spin")

func crack() -> void:
	var w = here("whistler")
	if w and load("res://sword.gd").aimed(g, w.node.position + Vector3(0, 1.2, 0), 4.5):
		beat(w, "CRACK. He drops his sack and runs.", "flee")
