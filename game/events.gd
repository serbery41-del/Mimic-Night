extends Node
# keeps every night different: a random "house rule", and surprises at random times
# (ringing phone, stray cat, rush hour, power flicker, new email)

const Lib := preload("res://lib.gd")

const PHONE_AT := Vector3(3.75, 1.12, 2.95)
const RULES := {
	"tips": "PAYDAY FRIDAY: tips are doubled tonight.",
	"cash": "THE CARD MACHINE IS DOWN: almost everyone needs change tonight.",
	"rush": "BUSY ROAD: customers come in faster tonight.",
	"slow": "DEAD OF NIGHT: customers are slow to come, but patient.",
	"lucky": "FULL MOON: scratch cards pay double tonight.",
}
const CAT_SPOTS := [Vector3(-2.0, 0, 3.6), Vector3(-6.0, 0, -0.8), Vector3(1.5, 0, -1.2), Vector3(5.6, 0, -8.2), Vector3(-9.5, 0, 3.0), Vector3(3.0, 0, 8.0), Vector3(-5.0, 0, 8.5), Vector3(-17.0, 0, 2.0)]

var g
var enabled := true
var rule := ""
var next := 30.0
var last := ""
var ringing := 0.0
var ring_beat := 0.0
var cat: Node3D
var cat_left := 0.0
var cat_use: Dictionary
var rush := 0

# the phone sits on the counter on every computer
static func build(game) -> void:
	Lib.box(game, PHONE_AT, Vector3(0.24, 0.08, 0.3), Color(0.75, 0.12, 0.1), false)
	Lib.box(game, PHONE_AT + Vector3(0, 0.09, 0), Vector3(0.09, 0.07, 0.34), Color(0.85, 0.18, 0.14), false)

func setup() -> void:
	rule = RULES.keys()[g.rng.randi() % RULES.size()]
	next = g.rng.randf_range(20.0, 50.0)
	if rule == "cash":
		g.change_chance = 0.85
	g.add_use(PHONE_AT + Vector3(0, 0.1, 0), func(): return "Answer the phone" if ringing > 0.0 else "", answer)
	g.add_use(Vector3(0, -20, 0), func(): return "Pet the cat" if cat else "", pet, 1.9)
	cat_use = g.uses.back()
	cat_use.cone = 0.6

func gap() -> float:
	var t: float = g.rng.randf_range(4.0, 18.0)
	if rush > 0:
		rush -= 1
		return 2.0
	if rule == "rush":
		t *= 0.5
	elif rule == "slow":
		t *= 1.5
	return t

func update(delta: float) -> void:
	if ringing > 0.0:
		ringing -= delta
		ring_beat -= delta
		if ring_beat <= 0.0:
			ring_beat = 2.0
			Lib.play_at(g, PHONE_AT, "bell", 2.0, 1.7)
	if cat:
		cat_left -= delta
		cat.rotation.y += sin(g.elapsed * 0.7) * delta * 0.4
		if cat_left <= 0.0:
			drop_cat()
	if not enabled:
		return
	next -= delta
	if next <= 0.0:
		next = g.rng.randf_range(28.0, 65.0)
		var pool: Array = ["phone", "cat", "rush", "flicker", "mail", "mail"].filter(func(e): return e != last)
		happen(pool[g.rng.randi() % pool.size()])

func happen(what: String) -> void:
	last = what
	match what:
		"phone":
			ringing = 14.0
			ring_beat = 0.0
			g.ui.hint("The phone on the counter is ringing.", 4.0)
		"cat":
			if not cat:
				spawn_cat(CAT_SPOTS[g.rng.randi() % CAT_SPOTS.size()])
		"rush":
			if g.queue.size() >= 2:
				rush = 2
				g.next_customer = minf(g.next_customer, 3.0)
				g.ui.banner("RUSH HOUR!\nServe them fast: double tips", 3.0)
				Lib.play(g, "car", -2.0, 1.2)
		"flicker":
			for l in g.lamps:
				var t: Tween = l[0].create_tween()
				for i in 5:
					t.tween_property(l[0], "light_energy", 0.05, 0.05 + g.rng.randf() * 0.1)
					t.tween_property(l[0], "light_energy", l[1] if g.power else 0.0, 0.06)
			Lib.play(g, "switch", -2.0, 0.6)
		"mail":
			if g.office.arrive():
				Lib.play(g, "done", -10.0, 1.6)
				g.ui.hint("PING. A new email on the office computer.", 4.0)

func answer() -> void:
	ringing = 0.0
	Lib.play(g, "switch", -4.0)
	match g.rng.randi() % 5:
		0:
			var coming: bool = not g.queue.is_empty() and g.queue[0].mimic
			g.ui.hint("A whisper: \"The next one at your station... %s\"" % ("is NOT what it looks like." if coming else "is only a person. Be nice."), 7.0)
		1:
			g.money += 10
			g.ui.hint("The boss: \"You picked up! Nobody picks up. Take $10.\"  (+$10)", 6.0)
		2:
			g.player.sanity = maxf(g.player.sanity - 10.0, 1.0)
			Lib.play(g, "breath", 2.0, 0.7)
			g.ui.hint("Breathing. Then your own voice says \"Don't turn around.\"  (-sanity)", 6.0)
		3:
			g.player.sanity = minf(g.player.sanity + 25.0, 100.0)
			g.ui.hint("\"Hi sweetie, it's Mom. Are you eating?\"  You feel better.  (+sanity)", 6.0)
		4:
			g.ui.hint("\"Is this the pizza place?\"  ...  \"Then why do you deliver pizza?\"", 6.0)

func spawn_cat(at: Vector3) -> void:
	cat = Node3D.new()
	g.add_child(cat)
	cat.position = at
	cat.rotation.y = g.rng.randf() * TAU
	var fur: Color = [Color(0.95, 0.55, 0.15), Color(0.12, 0.11, 0.14), Color(0.62, 0.62, 0.66), Color(0.93, 0.9, 0.84)][g.rng.randi() % 4]
	Lib.ball(cat, Vector3(0, 0.17, -0.04), 0.17, fur, false, Vector3(0.8, 0.95, 1.35))
	Lib.ball(cat, Vector3(0, 0.36, 0.17), 0.12, fur)
	for s in [-1, 1]:
		Lib.ball(cat, Vector3(s * 0.065, 0.47, 0.17), 0.042, fur, false, Vector3(0.8, 1.5, 0.6))
		Lib.ball(cat, Vector3(s * 0.045, 0.375, 0.28), 0.022, Color(0.7, 1.0, 0.2), true)
		Lib.ball(cat, Vector3(s * 0.07, 0.04, 0.13), 0.05, fur)
	Lib.ball(cat, Vector3(0, 0.335, 0.29), 0.014, Color(0.9, 0.4, 0.5))
	for i in 6:
		Lib.ball(cat, Vector3(sin(i * 0.5) * 0.07, 0.14 + i * 0.055, -0.27 - sin(i * 0.6) * 0.06), 0.035, fur)
	cat_left = 30.0
	cat_use.pos = at + Vector3(0, 0.3, 0)
	g.ui.hint("Did you hear a meow?", 3.0)

func pet() -> void:
	g.player.sanity = minf(g.player.sanity + 35.0, 100.0)
	Lib.play_at(g, cat.position, "pickup", -2.0, 1.9)
	g.ui.hint("Purrrrr. Everything is fine for a moment.  (+sanity)", 4.0)
	drop_cat()

func drop_cat() -> void:
	cat.queue_free()
	cat = null
