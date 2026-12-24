extends RefCounted
# the back office: the room, and what is on the computer (emails, paperwork, NightNet)

const Lib := preload("res://lib.gd")
const DESK := Vector3(3.6, 0, -10.6)
const USE_AT := Vector3(3.6, 1.2, -10.5)
const PC_REACH := 2.4
const SCRATCH_PRICE := 3

static func build(g) -> void:
	var wallc := Color(0.45, 0.55, 0.52)
	var wood := Color(0.42, 0.27, 0.16)
	var dark := Color(0.1, 0.1, 0.13)
	for ix in 4:
		for iz in 4:
			Lib.box(g, Vector3(1.45 + ix * 1.7, 0.01, -10.6 + iz * 1.6), Vector3(1.7, 0.04, 1.6), Color(0.3, 0.2, 0.14) if (ix + iz) % 2 else Color(0.36, 0.25, 0.17), false)
	g.wall(0.6, -8.2, 0.2, 6.4, 1.6, 3.2, wallc)
	g.wall(7.4, -8.2, 0.2, 6.4, 1.6, 3.2, wallc)
	g.wall(4.0, -11.4, 7.0, 0.2, 1.6, 3.2, wallc)
	Lib.box(g, Vector3(4.0, 3.3, -8.2), Vector3(7.0, 0.2, 6.4), Color(0.2, 0.19, 0.24), false)
	Lib.label(g, Vector3(6.1, 2.55, -4.84), "OFFICE", 0.004, Color(1.0, 0.85, 0.4))
	Lib.box(g, Vector3(3.6, 0.04, -9.2), Vector3(2.8, 0.02, 2.0), Color(0.55, 0.14, 0.16), false)   # rug
	# desk
	Lib.box(g, DESK + Vector3(0, 0.82, 0), Vector3(2.2, 0.08, 0.85), wood, false)
	for s in [-1, 1]:
		Lib.box(g, DESK + Vector3(s * 1.02, 0.4, 0), Vector3(0.1, 0.8, 0.8), wood.darkened(0.2), false)
	Lib.collider(g, DESK + Vector3(0, 0.45, 0), Vector3(2.2, 0.9, 0.85))
	# the computer
	Lib.box(g, DESK + Vector3(0, 0.9, -0.2), Vector3(0.3, 0.06, 0.2), dark, false)
	Lib.box(g, DESK + Vector3(0, 1.0, -0.22), Vector3(0.07, 0.2, 0.05), dark, false)
	Lib.box(g, DESK + Vector3(0, 1.36, -0.22), Vector3(0.98, 0.62, 0.07), dark, false)
	Lib.box(g, DESK + Vector3(0, 1.36, -0.18), Vector3(0.9, 0.54, 0.01), Color(0.08, 0.3, 0.55), false, true)
	Lib.box(g, DESK + Vector3(-0.22, 1.42, -0.17), Vector3(0.36, 0.3, 0.005), Color(0.85, 0.9, 0.95), false, true)
	Lib.box(g, DESK + Vector3(0.24, 1.47, -0.17), Vector3(0.28, 0.2, 0.005), Color(1.0, 0.8, 0.25), false, true)
	Lib.label(g, DESK + Vector3(0, 1.17, -0.16), "OWL OS", 0.0018, Color.WHITE)
	Lib.box(g, DESK + Vector3(-0.08, 0.875, 0.18), Vector3(0.6, 0.03, 0.2), Color(0.75, 0.73, 0.68), false)
	Lib.box(g, DESK + Vector3(0.38, 0.88, 0.18), Vector3(0.09, 0.04, 0.13), Color(0.75, 0.73, 0.68), false)
	Lib.box(g, DESK + Vector3(0.82, 1.1, -0.12), Vector3(0.28, 0.46, 0.45), Color(0.18, 0.18, 0.22), false)
	Lib.box(g, DESK + Vector3(0.82, 1.2, 0.11), Vector3(0.05, 0.02, 0.01), Color(0.2, 1.0, 0.4), false, true)
	Lib.model("coffee", g, DESK + Vector3(-0.85, 0.86, 0.1), 0.4, 0.35)
	for i in 4:                                                  # paperwork
		Lib.box(g, DESK + Vector3(-0.62 + i * 0.015, 0.87 + i * 0.012, -0.12), Vector3(0.26, 0.012, 0.34), Color(0.93, 0.93, 0.88), false)
	# chair (no collider: you stand where it is to type)
	Lib.box(g, DESK + Vector3(0.95, 0.5, 0.95), Vector3(0.6, 0.09, 0.58), Color(0.14, 0.16, 0.24), false)
	Lib.box(g, DESK + Vector3(0.95, 0.9, 1.22), Vector3(0.6, 0.72, 0.09), Color(0.14, 0.16, 0.24), false)
	Lib.box(g, DESK + Vector3(0.95, 0.25, 0.95), Vector3(0.08, 0.45, 0.08), dark, false)
	# filing cabinets, cork board, plant, sofa
	for i in 3:
		var at := Vector3(1.05, 0.65, -10.9 + i * 0.75)
		Lib.box(g, at, Vector3(0.65, 1.3, 0.68), Color(0.45, 0.48, 0.52))
		for d in 3:
			Lib.box(g, at + Vector3(0.34, -0.4 + d * 0.4, 0), Vector3(0.02, 0.05, 0.28), dark, false)
	Lib.box(g, Vector3(3.6, 2.15, -11.27), Vector3(2.4, 0.9, 0.04), Color(0.68, 0.5, 0.3), false)
	for i in 6:
		Lib.box(g, Vector3(2.65 + i * 0.38, 2.1 + (i % 2) * 0.22, -11.24), Vector3(0.26, 0.3, 0.01), [Color(1.0, 0.95, 0.5), Color(0.95, 0.95, 0.95), Color(0.6, 0.85, 1.0)][i % 3], false)
	Lib.box(g, Vector3(6.85, 0.25, -10.85), Vector3(0.45, 0.5, 0.45), Color(0.7, 0.32, 0.2))
	for i in 7:
		Lib.ball(g, Vector3(6.85 + sin(i * 2.3) * 0.18, 0.72 + i * 0.07, -10.85 + cos(i * 2.3) * 0.18), 0.15, Color(0.2, 0.55, 0.25))
	Lib.model("sofa", g, Vector3(6.85, 0, -8.0), -PI / 2, 0.9)
	Lib.collider(g, Vector3(6.85, 0.4, -8.0), Vector3(0.75, 0.8, 1.7))
	g.lamp(Vector3(3.8, 2.9, -8.6), Color(1.0, 0.9, 0.7), 1.0, 6.5)

# ------------------------------------------------------------------ the computer
const MAILS := [
	["Boss", "Are you awake?", "Just checking. Reply so I know you're alive.", [["\"Wide awake, boss.\"", 6, 0, "Good. Here's $6 for coffee."], ["\"Who is this?\"", -4, 0, "Very funny. $4 off your pay."]]],
	["Mom", "Are you eating?", "You never call. I worry about you out there at night.", [["\"I'm fine, love you.\"", 0, 25, "She sends a heart. You feel warmer."], ["Ignore it", 0, -8, "You feel a bit guilty."]]],
	["PRIZE CENTER", "YOU WON $5,000!!!", "Click the link NOW to claim. Do not tell anyone.", [["CLICK THE LINK", -8, -10, "It was a scam. Something laughed through the speakers."], ["Delete it", 7, 0, "IT security pays $7 for not clicking. Nice."]]],
	["Corporate", "Mandatory survey", "On a scale of 1 to 5, how safe do you feel at work?", [["5 - very safe", 5, 0, "Survey bonus: $5."], ["1 - something is in the walls", 0, 5, "\"Noted.\" Nobody will read this."]]],
	["Day shift (Priya)", "the fridge", "did YOU eat my yoghurt??", [["\"It was the mimic.\"", 0, 12, "\"ok that's actually believable\""], ["\"Sorry, here's $3.\"", -3, 8, "Peace is restored."]]],
	["Dale", "pizza", "same as usual. also there's a guy standing in my yard. he looks like me.", [["\"Lock your door, Dale.\"", 9, 0, "Dale tips you $9 for the advice."], ["\"Say hi for me.\"", 0, -6, "Dale never replies."]]],
	["Supplier", "Your delivery", "12 crates of cola or 12 crates of \"meat (assorted)\"?", [["Cola", 6, 0, "Cola it is. $6 discount passed to you."], ["The meat", -5, -10, "It is still moving."]]],
	["no-reply", "look behind you", "look behind you", [["Look", 0, -12, "Nothing. Probably."], ["Absolutely not", 0, 10, "Good instinct."]]],
	["Mrs. Thornton", "Thank you dear", "For the groceries the other night. Do you like cookies?", [["\"I love cookies.\"", 4, 20, "A recipe and $4. Lovely woman."], ["\"I'm on a diet.\"", 0, -4, "\"Oh.\""]]],
	["Union", "Vote today", "Should the night shift get hazard pay?", [["YES", 12, 0, "It passed! $12 hazard pay."], ["No", 0, -5, "Why would you do that?"]]],
]
const NEWS := [
	"LOCAL: Man meets himself at bus stop, \"we didn't get on\".",
	"WEATHER: Rain, then more rain, then something that sounds like rain.",
	"TIP: A real ID number always starts with NV-.",
	"TIP: Real customers' cars match what they say they drive.",
	"TIP: If the date on an ID does not exist, neither does that person.",
	"SPORTS: Night Owls lose 0-7 to a team nobody remembers inviting.",
	"ADS: Lost cat. Answers to \"Biscuit\". Or to nothing.",
	"LOCAL: Gas prices up again. Monsters unaffected.",
]

var g
var mails: Array = []
var later: Array = []
var work: Array = []
var news: Array = []
var scratch := "Feeling lucky?"

func setup() -> void:
	later = range(MAILS.size())
	shuffle(later)
	for i in 3:
		arrive()
	var makers := [invoice, stock, audit, payroll]
	shuffle(makers)
	for i in 3:
		work.append(makers[i].call())
	var lines := range(NEWS.size())
	shuffle(lines)
	for i in 4:
		news.append(NEWS[lines[i]])

func shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var k: int = g.rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[k]
		a[k] = t

func arrive() -> bool:
	if later.is_empty():
		return false
	mails.push_front({"m": later.pop_back(), "done": false, "result": ""})
	return true

func paper(title: String, body: String, right: String, wrong: Array) -> Dictionary:
	var options: Array = [right] + wrong
	shuffle(options)
	return {"title": title, "body": body, "options": options, "answer": options.find(right), "done": false, "result": ""}

func invoice() -> Dictionary:
	var a: int = g.rng.randi_range(12, 49)
	var b: int = g.rng.randi_range(12, 49)
	var c: int = g.rng.randi_range(5, 30)
	return paper("Add up the invoice", "Fuel filters $%d,  ice $%d,  mop heads $%d" % [a, b, c], "$%d" % (a + b + c), ["$%d" % (a + b + c + 10), "$%d" % (a + b + c - 2)])

func stock() -> Dictionary:
	var names := ["Cola", "Chips", "Motor oil", "Bread", "Napkins"]
	shuffle(names)
	var low: int = g.rng.randi_range(1, 4)
	var counts := [low, low + g.rng.randi_range(2, 9), low + g.rng.randi_range(2, 9)]
	var shown: Array = []
	var order := [0, 1, 2]
	shuffle(order)
	for i in order:
		shown.append("%s: %d left" % [names[i], counts[i]])
	return paper("Order supplies: which is running out?", ",   ".join(shown), names[0], [names[1], names[2]])

func audit() -> Dictionary:
	var real := func(): return "NV-%05d" % g.rng.randi_range(10000, 99999)
	var fake: String = ["NW-", "MV-", "NY-"][g.rng.randi() % 3] + "%05d" % g.rng.randi_range(10000, 99999)
	return paper("ID audit: one of yesterday's IDs was fake", "Which number should never have been served?", fake, [real.call(), real.call()])

func payroll() -> Dictionary:
	var h: int = g.rng.randi_range(5, 12)
	var r: int = g.rng.randi_range(7, 14)
	return paper("Payroll", "Priya worked %d hours at $%d an hour." % [h, r], "$%d" % (h * r), ["$%d" % (h * r + r), "$%d" % (h * r - h)])

# everything the screen needs, so a friend's computer can draw it too
func view() -> Dictionary:
	var out: Array = []
	for mail in mails:
		var m: Array = MAILS[mail.m]
		out.append({"from": m[0], "subject": m[1], "body": m[2], "replies": m[3].map(func(r): return r[0]), "done": mail.done, "result": mail.result})
	return {"money": g.money, "mails": out, "work": work.map(func(w): return {"title": w.title, "body": w.body, "options": w.options, "done": w.done, "result": w.result}), "news": news, "scratch": scratch, "rule": g.events.RULES[g.events.rule]}

func act(what: String, i: int, j: int) -> void:
	match what:
		"reply":
			if i < 0 or i >= mails.size() or mails[i].done or j < 0 or j > 1:
				return
			var r: Array = MAILS[mails[i].m][3][j]
			mails[i].done = true
			mails[i].result = r[3]
			g.money = maxi(g.money + r[1], 0)
			g.player.sanity = clampf(g.player.sanity + r[2], 1.0, 100.0)
			Lib.play(g, "register" if r[1] > 0 else ("error" if r[1] < 0 or r[2] < 0 else "paper"), -6.0)
		"work":
			if i < 0 or i >= work.size() or work[i].done or j < 0 or j > 2:
				return
			var w: Dictionary = work[i]
			w.done = true
			var right: bool = j == w.answer
			w.result = "Correct. +$8" if right else "Wrong. It was %s. -$3" % w.options[w.answer]
			g.money = maxi(g.money + (8 if right else -3), 0)
			Lib.play(g, "done" if right else "error", -6.0)
		"scratch":
			if g.money < SCRATCH_PRICE:
				scratch = "You can't afford a $%d card." % SCRATCH_PRICE
				return
			g.money -= SCRATCH_PRICE
			var roll: float = g.rng.randf()
			var prize := 40 if roll < 0.03 else (10 if roll < 0.15 else (4 if roll < 0.4 else 0))
			if g.events.rule == "lucky":
				prize *= 2
			g.money += prize
			scratch = "You scratch... $%d!" % prize if prize > 0 else "You scratch... nothing. Of course."
			Lib.play(g, "register" if prize > 0 else "paper", -6.0)
