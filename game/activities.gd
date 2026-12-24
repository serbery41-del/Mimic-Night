extends Node
# five things to do out in the country: fishing, golden owls, campfire, radio mast, scooter (in player.gd)

const Lib := preload("res://lib.gd")
const Scenery := preload("res://scenery.gd")

const OWLS := [Vector3(-26, 0, 41), Vector3(-90, 0, -2), Vector3(-10, 0, -63), Vector3(-60, 0, -55), Vector3(-80, 0, 72), Vector3(14, 0, 82), Vector3(24, 0, -30), Vector3(-98, 0, 96)]

var g
var cast := 0.0          # seconds until the bite; 0 means the line is not in the water
var bite := 0.0
var bobber: Node3D
var mast_used := false
var owls := {}
var warm := false

func setup() -> void:
	g.add_use(Scenery.DOCK_END + Vector3(0, 0.6, 0), func(): return "REEL IT IN!" if bite > 0.0 else ("Cast your line" if cast <= 0.0 else "Wait for it..."), reel, 2.8)
	g.uses.back().cone = 0.3
	g.add_use(Scenery.MAST + Vector3(0, 0.9, -0.2), func(): return "Tune the radio mast" if not mast_used else "", listen)
	var found: Array = g.ui.settings.owls
	for i in OWLS.size():
		if not i in found:
			owl(i)

func owl(i: int) -> void:
	var at: Vector3 = OWLS[i]
	var n := Node3D.new()
	g.add_child(n)
	n.position = at
	var gold := Color(1.0, 0.78, 0.15)
	Lib.ball(n, Vector3(0, 0.34, 0), 0.26, gold, true, Vector3(0.95, 1.25, 0.9))
	Lib.ball(n, Vector3(0, 0.72, 0), 0.2, gold, true)
	for s in [-1, 1]:
		Lib.ball(n, Vector3(s * 0.09, 0.75, 0.16), 0.075, Color.WHITE, true)
		Lib.ball(n, Vector3(s * 0.09, 0.75, 0.23), 0.035, Color(0.1, 0.05, 0.02), true)
		Lib.ball(n, Vector3(s * 0.14, 0.92, 0), 0.05, gold, true, Vector3(0.7, 1.6, 0.7))
	Lib.ball(n, Vector3(0, 0.67, 0.2), 0.035, Color(1.0, 0.45, 0.1), true)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0.9, 0)
	l.light_color = gold
	l.light_energy = 1.2
	l.omni_range = 4.0
	n.add_child(l)
	owls[i] = n
	g.add_use(at + Vector3(0, 0.5, 0), func(): return "Take the golden owl" if owls.has(i) else "", func(): take(i), 2.6)
	g.uses.back().cone = 0.4

func take(i: int) -> void:
	owls[i].queue_free()
	owls.erase(i)
	var found: Array = g.ui.settings.owls
	found.append(i)
	g.money += 10
	Lib.play(g, "done", -2.0, 1.4)
	if found.size() >= OWLS.size():
		g.money += 100
		g.ui.settings.gold = true
		g.ui.banner("ALL 8 GOLDEN OWLS!\n+$100. Gold coat and crown unlocked.", 4.0)
	else:
		g.ui.hint("GOLDEN OWL %d of %d  (+$10)" % [found.size(), OWLS.size()], 4.0)
	g.ui.save()

func reel() -> void:
	if bite > 0.0:
		var catch: Array = [["a small perch", 5], ["a fat catfish", 9], ["a trout", 12], ["an old boot", 1], ["a fish with human teeth", 25]][g.rng.randi() % 5]
		g.money += catch[1]
		g.ui.hint("You caught %s!  (+$%d)" % [catch[0], catch[1]], 4.0)
		Lib.play(g, "register", -6.0)
		pull_in()
	elif cast <= 0.0:
		cast = g.rng.randf_range(2.5, 7.0)
		bobber = Node3D.new()
		g.add_child(bobber)
		bobber.position = Scenery.DOCK_END + Vector3(g.rng.randf_range(-1.5, 1.5), 0.08, g.rng.randf_range(2.0, 3.5))
		Lib.ball(bobber, Vector3.ZERO, 0.14, Color(1.0, 0.15, 0.1), true)
		Lib.ball(bobber, Vector3(0, 0.12, 0), 0.08, Color.WHITE, true)
		Lib.play(g, "gulp", -4.0, 1.5)

func pull_in() -> void:
	cast = 0.0
	bite = 0.0
	if bobber:
		bobber.queue_free()
		bobber = null

func listen() -> void:
	mast_used = true
	var left: int = g.queue.filter(func(q): return q.mimic).size()
	var next := "nobody is waiting"
	if not g.queue.is_empty():
		next = "the next one is a MIMIC" if g.queue[0].mimic else "the next one is a real person"
	Lib.play(g, "static", -6.0, 1.3)
	g.ui.hint("A voice in the static: \"%d mimics still coming... and %s.\"" % [left, next], 8.0)

func update(delta: float) -> void:
	for n in owls.values():
		n.rotation.y += delta * 1.5
	if cast > 0.0:
		cast -= delta
		bobber.position.y = 0.08 + sin(g.elapsed * 3.0) * 0.03
		if cast <= 0.0:
			cast = 0.01
			if bite <= 0.0:
				bite = 1.6
				Lib.play_at(g, bobber.position, "bell", 4.0, 2.0)
				g.ui.hint("SPLASH! Something's biting!", 1.6)
		if bite > 0.0:
			bite -= delta
			bobber.position.y = -0.04 + sin(g.elapsed * 30.0) * 0.07
			cast = 0.01
			if bite <= 0.0:
				pull_in()
				g.ui.hint("It got away.", 2.5)
	for p in g.crew():
		if g.flat_dist(p.position, Scenery.CAMP) < 4.0 and p.sanity < 100.0:
			p.sanity = minf(p.sanity + 9.0 * delta, 100.0)
			if not warm:
				warm = true
				g.ui.hint("The fire is warm. Your head clears.", 4.0)
