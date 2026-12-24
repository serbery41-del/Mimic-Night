extends RefCounted
# the market across the street, haggling with the man behind the counter, and the landmarks

const Lib := preload("res://lib.gd")
const People := preload("res://people.gd")
const AT := Vector3(-6.0, 0, 37.6)                 # the counter
const USE_AT := Vector3(-6.0, 1.2, 37.0)
const DOOR_OUT := Vector3(-6.0, 0.05, 29.4)        # where he throws you
const BAN := 45.0
# id -> [name, asking price, what it does, sanity given back]
const ITEMS := [
	["soda", "Cold drink", 6, "+35 sanity", 35.0],
	["hotdog", "Hot dog", 11, "+60 sanity, full stamina", 60.0],
	["coffee", "Strong coffee", 17, "sanity back to full", 100.0],
	["whip", "The whip (key 5)", 36, "stuns what is chasing you", 0.0],
]

static func inside(p: Vector3) -> bool:
	return p.x > -15.0 and p.x < 3.0 and p.z > 31.0 and p.z < 43.0

# built on every computer
static func build(g: Node3D) -> void:
	street(g)
	market(g)
	landmarks(g)

static func wall(g: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	Lib.box(g, pos, size, color)

static func street(g: Node3D) -> void:
	# the road used to stop short of this side of the station
	Lib.box(g, Vector3(-12, -0.03, 22), Vector3(40, 0.04, 8), Color(0.09, 0.09, 0.11), false)
	for i in 10:
		Lib.box(g, Vector3(-30 + i * 4.0, -0.004, 22), Vector3(2.0, 0.01, 0.14), Color(0.85, 0.75, 0.25), false)
	for k in 7:                                     # crossing to the market
		Lib.box(g, Vector3(-6, -0.002, 18.8 + k * 1.1), Vector3(3.0, 0.01, 0.55), Color(0.8, 0.8, 0.82), false)
	for x in [-19.0, 7.0]:
		Lib.box(g, Vector3(x, 1.9, 27.6), Vector3(0.16, 3.8, 0.16), Color(0.2, 0.2, 0.25), false)
		light(g, Vector3(x, 3.6, 27.3), Color(1.0, 0.8, 0.5), 2.2, 11.0)

static func market(g: Node3D) -> void:
	var brick := Color(0.45, 0.22, 0.2)
	var cream := Color(0.78, 0.72, 0.58)
	var teal := Color(0.1, 0.4, 0.38)
	for ix in 9:                                    # a big open floor
		for iz in 6:
			Lib.box(g, Vector3(-14 + ix * 2, 0.01, 32 + iz * 2), Vector3(2, 0.03, 2), Color(0.72, 0.66, 0.52) if (ix + iz) % 2 else Color(0.2, 0.36, 0.34), false)
	wall(g, Vector3(-6, 1.9, 43), Vector3(18.2, 3.8, 0.25), cream)
	for x in [-15.0, 3.0]:
		wall(g, Vector3(x, 1.9, 37), Vector3(0.25, 3.8, 12.2), cream)
	for side in [-1.0, 1.0]:                        # front with big windows
		var x: float = -6.0 + side * 5.3
		wall(g, Vector3(x, 0.45, 31), Vector3(7.4, 0.9, 0.25), brick)
		wall(g, Vector3(x, 3.4, 31), Vector3(7.4, 0.8, 0.25), brick)
		for k in 3:
			Lib.box(g, Vector3(x - 3.6 + k * 3.6, 1.95, 31), Vector3(0.22, 2.1, 0.3), Color(0.16, 0.14, 0.18), false)
		Lib.collider(g, Vector3(x, 1.9, 31), Vector3(7.4, 2.2, 0.2))
	wall(g, Vector3(-6, 3.4, 31), Vector3(3.2, 0.8, 0.25), brick)
	Lib.box(g, Vector3(-6, 3.9, 37), Vector3(18.4, 0.2, 12.4), Color(0.18, 0.16, 0.2), false)
	Lib.box(g, Vector3(-6, 4.55, 30.9), Vector3(9.0, 1.1, 0.2), Color(0.07, 0.06, 0.1), false)
	Lib.label(g, Vector3(-6, 4.55, 30.75), "NIGHT OWL MARKET", 0.014, Color(1.0, 0.8, 0.25), PI)
	for i in 6:                                     # striped awning over the door
		Lib.box(g, Vector3(-7.5 + i * 0.6, 3.0, 30.4), Vector3(0.58, 0.1, 1.2), Color(0.8, 0.12, 0.12) if i % 2 else cream, false)
	# goods along the walls only, so the middle stays wide open
	for z in [34.0, 37.0, 40.0]:
		for side in [[-14.45, PI / 2], [2.45, -PI / 2]]:
			Lib.model("store_shelf", g, Vector3(side[0], 0, z), side[1])
		Lib.collider(g, Vector3(-14.45, 1.0, z), Vector3(0.7, 2.0, 2.2))
		Lib.collider(g, Vector3(2.45, 1.0, z), Vector3(0.7, 2.0, 2.2))
	for x in [-11.6, -10.2, -1.8, -0.4]:
		Lib.model("drink_fridge", g, Vector3(x, 0, 42.4), PI)
		Lib.collider(g, Vector3(x, 1.1, 42.4), Vector3(1.3, 2.2, 0.8))
	Lib.model("food_store", g, AT, PI)
	Lib.collider(g, AT + Vector3(0, 0.6, 0.45), Vector3(2.6, 1.2, 1.5))
	var keeper := Node3D.new()
	g.add_child(keeper)
	People.build(People.all()[11], keeper)
	keeper.position = AT + Vector3(0.1, 0, 0.66)
	keeper.rotation.y = PI
	Lib.box(g, AT + Vector3(0, 0.04, -1.5), Vector3(3.6, 0.01, 1.8), teal, false)
	Lib.label(g, Vector3(-6, 2.9, 42.8), "NO CREDIT.  NO MONSTERS.", 0.006, Color(0.5, 0.08, 0.08), PI)
	for at in [Vector3(-10.5, 3.4, 35), Vector3(-1.5, 3.4, 35), Vector3(-6, 3.4, 40)]:
		light(g, at, Color(1.0, 0.85, 0.6), 1.3, 8.0)
		Lib.box(g, at + Vector3(0, 0.34, 0), Vector3(1.4, 0.08, 0.35), Color(1.0, 0.92, 0.7), false, true)

static func landmarks(g: Node3D) -> void:
	Lib.model("soda_mascot", g, Vector3(-24.0, 0, 15.0), 0.45)
	Lib.collider(g, Vector3(-24.0, 1.6, 15.0), Vector3(1.6, 3.2, 1.6))
	Lib.label(g, Vector3(-24.0, 5.2, 15.0), "BIG GULP BARRY", 0.008, Color(1.0, 0.45, 0.55), 0.0, false)
	light(g, Vector3(-23.0, 3.0, 17.0), Color(1.0, 0.3, 0.55), 2.4, 8.0)

	Lib.model("phone_booth", g, Vector3(12.4, 0, 6.2))
	Lib.collider(g, Vector3(12.4, 1.3, 6.2), Vector3(1.0, 2.6, 1.0))
	Lib.label(g, Vector3(12.4, 2.45, 6.8), "PHONE", 0.003, Color(0.1, 0.05, 0.05))
	light(g, Vector3(12.4, 2.0, 7.1), Color(0.7, 0.9, 1.0), 1.2, 4.0)

static func light(g: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	g.add_child(l)

# ------------------------------------------------------------------ business (host only)
static func item(id: String) -> Array:
	for it in ITEMS:
		if it[0] == id:
			return it
	return []

# the man's mood with one customer about one thing tonight
static func deal(g, id: String) -> Dictionary:
	var key := "%d %s" % [g.player.get_instance_id(), id]
	if not g.deals.has(key):
		var ask: int = item(id)[2]
		g.deals[key] = {"floor": ceili(ask * g.rng.randf_range(0.62, 0.82)), "rude": ceili(ask * 0.5), "tries": 0}
	return g.deals[key]

# offer money for something. Returns what he says; "" means the panel should close.
static func offer(g, id: String, amount: int) -> String:
	var it := item(id)
	if it.is_empty() or g.player.banned > g.elapsed or (id == "whip" and g.whip_owned):
		return ""
	var ask: int = it[2]
	amount = clampi(amount, 0, ask)
	if amount > g.money:
		Lib.play(g, "error", -8.0)
		return "\"You don't even have that much.\""
	var d := deal(g, id)
	if amount >= ask or amount >= d.floor:
		sell(g, it, amount)
		return ""
	d.tries += 1
	if amount < d.rude or d.tries >= 3:
		kick(g, "\"$%d?! OUT. Get OUT of my shop!\"" % amount if amount < d.rude else "\"I said no. Three times. OUT!\"")
		return ""
	Lib.play(g, "human2", -4.0, 0.7)
	var counter: int = maxi(d.floor, ceili((ask + amount) / 2.0))
	return "\"$%d? No. Call it $%d.\"%s" % [amount, counter, "   (he is losing patience)" if d.tries == 2 else ""]

static func sell(g, it: Array, paid: int) -> void:
	g.money -= paid
	var saved: String = "   You talked him down $%d." % (it[2] - paid) if paid < it[2] else ""
	if it[0] == "whip":
		g.whip_owned = true
		Lib.play(g, "crack", 2.0)
		g.ui.hint("THE WHIP. Press 5, then click to crack it." + saved, 4.0)
		return
	g.player.sanity = minf(100.0, g.player.sanity + it[4])
	if it[0] == "hotdog":
		g.player.stamina = 1.0
	Lib.play(g, "gulp", 2.0)
	g.ui.hint("%s. Your head clears a little.%s" % [it[1], saved], 3.0)

static func kick(g, line: String) -> void:
	var p = g.player
	p.banned = g.elapsed + BAN
	Lib.play(g, "bang", 4.0, 0.8)
	g.ui.kicked(line)

# he does not let you back in for a while
static func guard(g, p) -> void:
	if p.banned > g.elapsed and inside(p.position):
		g.act_as(p, func(): g.ui.kicked("\"I told you. NOT YET.\""))
