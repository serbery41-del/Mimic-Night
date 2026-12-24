extends RefCounted
# the 47 jobs of the campaign, spread over five nights

const Lib := preload("res://lib.gd")

# hold:  {t, spots, secs, verb, mess, snd}
# carry: {t, item, from, to, take, put}       from/to are lists; one trip per entry in "to"
# drive: {t, house, who, item}
const NIGHT_TASKS := [
	[ # night 1 - learning the place
		{"t": "Take out the trash", "item": "trash", "from": [Vector3(-6.2, 0, 4.2), Vector3(1.6, 0, -4.4)], "to": [Vector3(-10, 1.2, 7), Vector3(-10, 1.2, 7)], "take": "Pick up trash", "put": "Throw it in the dumpster"},
		{"t": "Restock the drink fridges", "item": "crate", "from": [Vector3(-9.0, 0, -11.4), Vector3(-9.8, 0, -11.4)], "to": [Vector3(-11.6, 0.9, -3.9), Vector3(-8.8, 0.9, -3.9)], "take": "Take a box of drinks", "put": "Fill the fridge"},
		{"t": "Restock the chip aisle", "item": "crate", "from": [Vector3(-11.0, 0, -11.4)], "to": [Vector3(-10.8, 0.9, -1.45)], "take": "Take a box of chips", "put": "Stock the shelf"},
		{"t": "Mop up the spill", "spots": [Vector3(-9.0, 0, 2.6)], "secs": 3.5, "verb": "Mop", "mess": "puddle"},
		{"t": "Wipe down the counter", "spots": [Vector3(3.55, 1.1, 0.4)], "secs": 2.5, "verb": "Wipe", "mess": "crumbs"},
		{"t": "Brew fresh coffee", "spots": [Vector3(3.8, 1.3, -0.2)], "secs": 3.0, "verb": "Brew", "mess": ""},
		{"t": "Clean the front windows", "spots": [Vector3(-4.1, 1.5, 4.8), Vector3(4.1, 1.5, 4.8)], "secs": 2.5, "verb": "Clean the glass", "mess": "smudge"},
		{"t": "Deliver groceries to Mrs. Thornton", "house": 0, "who": 0, "item": "Groceries"},
	],
	[ # night 2
		{"t": "Restock the candy", "item": "crate", "from": [Vector3(-11.6, 0, -11.4)], "to": [Vector3(-4.6, 0.9, 0.95)], "take": "Take a box of candy", "put": "Stock the shelf"},
		{"t": "Restock motor oil", "item": "crate", "from": [Vector3(-12.4, 0, -11.4)], "to": [Vector3(-1.3, 0.9, 0.95)], "take": "Take a box of motor oil", "put": "Stock the shelf"},
		{"t": "Sweep around the pumps", "spots": [Vector3(-4.2, 0, 11.0), Vector3(1.0, 0, 13.4), Vector3(4.6, 0, 10.4)], "secs": 2.5, "verb": "Sweep", "mess": "dirt"},
		{"t": "Wipe the diner tables", "spots": [Vector3(-19.2, 0.85, -3.2), Vector3(-19.2, 0.85, 0.1), Vector3(-19.2, 0.85, 3.4)], "secs": 1.8, "verb": "Wipe", "mess": "crumbs"},
		{"t": "Refill the napkins", "item": "napkins", "from": [Vector3(-13.0, 0.5, -11.4)], "to": [Vector3(-16.35, 1.2, -2.6)], "take": "Take napkins", "put": "Refill the dispenser"},
		{"t": "Scrub the toilets", "spots": [Vector3(-20.1, 0.6, -12.0), Vector3(-20.1, 0.6, -10.4)], "secs": 3.0, "verb": "Scrub", "mess": "grime"},
		{"t": "Replace the toilet paper", "item": "napkins", "from": [Vector3(-14.0, 0.5, -11.4)], "to": [Vector3(-20.5, 1.1, -11.2)], "take": "Take toilet rolls", "put": "Hang a fresh roll"},
		{"t": "Fix the flickering diner sign", "spots": [Vector3(-14.0, 2.6, 5.4)], "secs": 4.0, "verb": "Repair the sign", "mess": "spark"},
		{"t": "Deliver a pizza to Dale", "house": 1, "who": 1, "item": "Pizza"},
	],
	[ # night 3
		{"t": "Refuel the generator", "item": "fuel", "from": [Vector3(-3.1, 0, -4.4)], "to": [Vector3(9.5, 0.7, -6.6)], "take": "Take the fuel can", "put": "Refuel the generator"},
		{"t": "Fill the ice chest", "item": "crate", "from": [Vector3(-9.4, 0, -11.4), Vector3(-10.4, 0, -11.4)], "to": [Vector3(-4.4, 1.0, 6.2), Vector3(-4.4, 1.0, 6.2)], "take": "Take a bag of ice", "put": "Fill the ice chest"},
		{"t": "Scrub off the graffiti", "spots": [Vector3(-7.2, 1.4, -10.0), Vector3(14.2, 1.4, 0.2)], "secs": 3.5, "verb": "Scrub", "mess": "graffiti"},
		{"t": "Unclog the restroom sinks", "spots": [Vector3(-20.3, 0.95, -8.2), Vector3(-20.3, 0.95, -6.8)], "secs": 3.0, "verb": "Plunge", "mess": "puddle"},
		{"t": "Reset both fuel pumps", "spots": [Vector3(-2.6, 1.2, 11.55), Vector3(2.6, 1.2, 11.55)], "secs": 3.0, "verb": "Reset the pump", "mess": "spark"},
		{"t": "Set the mouse traps", "spots": [Vector3(-8.0, 0.05, -11.0), Vector3(-15.0, 0.05, -6.0), Vector3(-17.6, 0.05, 4.4), Vector3(1.0, 0.05, -4.4)], "secs": 1.5, "verb": "Set a trap", "mess": "trap"},
		{"t": "Check the security cameras", "spots": [Vector3(-6.6, 2.3, 4.6), Vector3(4.2, 1.2, -4.5)], "secs": 3.0, "verb": "Check the camera", "mess": ""},
		{"t": "Cook the diner order", "spots": [Vector3(-18.0, 1.1, -4.4)], "secs": 6.0, "verb": "Flip burgers", "mess": "smoke"},
		{"t": "Restock the bread", "item": "crate", "from": [Vector3(-12.8, 0, -10.2)], "to": [Vector3(-10.8, 0.9, 1.15)], "take": "Take a tray of bread", "put": "Stock the shelf"},
		{"t": "Deliver medicine to Amira", "house": 2, "who": 2, "item": "Medicine"},
	],
	[ # night 4
		{"t": "Board up the broken window", "item": "plank", "from": [Vector3(19.0, 0.6, 0.2), Vector3(19.0, 0.6, 0.2)], "to": [Vector3(-18.0, 1.6, 4.75), Vector3(-10.0, 1.6, 4.75)], "take": "Take a plank", "put": "Nail it up"},
		{"t": "Coil the air pump hose", "spots": [Vector3(7.8, 0.2, 8.3)], "secs": 3.0, "verb": "Coil the hose", "mess": "hose"},
		{"t": "Empty the register into the safe", "item": "cash", "from": [Vector3(3.55, 1.25, 2.5)], "to": [Vector3(5.9, 0.6, -4.4)], "take": "Take the cash", "put": "Lock it in the safe"},
		{"t": "Lock the propane cage", "spots": [Vector3(5.2, 1.0, 6.1)], "secs": 3.0, "verb": "Lock", "mess": ""},
		{"t": "Restock the batteries", "item": "crate", "from": [Vector3(-11.0, 0, -10.2)], "to": [Vector3(-4.6, 0.9, -0.3)], "take": "Take a box of batteries", "put": "Stock the shelf"},
		{"t": "Feed the station cat", "item": "napkins", "from": [Vector3(-15.0, 0.5, -10.0)], "to": [Vector3(-9.0, 0.15, 8.4)], "take": "Take cat food", "put": "Fill the bowl"},
		{"t": "Change the dead bulbs", "spots": [Vector3(-12.0, 2.7, 1.8), Vector3(-18.0, 2.7, 1.8), Vector3(-11.0, 2.7, -8.6)], "secs": 2.5, "verb": "Change the bulb", "mess": "bulb"},
		{"t": "Fix the jukebox", "spots": [Vector3(-16.3, 1.1, 4.0)], "secs": 4.0, "verb": "Repair", "mess": "spark"},
		{"t": "Patch the garage car's tyre", "spots": [Vector3(15.4, 0.4, -0.6)], "secs": 6.0, "verb": "Patch the tyre", "mess": ""},
		{"t": "Deliver propane to Rosa", "house": 3, "who": 3, "item": "Propane"},
	],
	[ # night 5 - get ready for the manager
		{"t": "Salt the doorways", "spots": [Vector3(0, 0.05, 4.7), Vector3(-14, 0.05, 4.7), Vector3(-13.9, 0.05, -5.0)], "secs": 2.0, "verb": "Pour salt", "mess": "salt"},
		{"t": "Cover the mirrors", "spots": [Vector3(-20.75, 1.7, -8.2), Vector3(-20.75, 1.7, -6.8)], "secs": 2.0, "verb": "Cover the mirror", "mess": "cover"},
		{"t": "Find the night worker's badge", "spots": [Vector3(-23.6, 0.1, -4.0)], "secs": 2.0, "verb": "Pick up the badge", "mess": "clue"},
		{"t": "Find the security tape", "spots": [Vector3(19.0, 1.05, -3.4)], "secs": 2.0, "verb": "Take the tape", "mess": "clue"},
		{"t": "Find the old staff photo", "spots": [Vector3(-20.6, 0.1, -12.6)], "secs": 2.0, "verb": "Take the photo", "mess": "clue"},
		{"t": "Stock the emergency flares", "item": "crate", "from": [Vector3(-9.0, 0, -10.2)], "to": [Vector3(2.0, 0.9, -4.6)], "take": "Take the flares", "put": "Put them by the back wall"},
		{"t": "Switch on the yard floodlights", "spots": [Vector3(-7.4, 1.3, 5.4), Vector3(13.8, 1.3, 1.0)], "secs": 2.0, "verb": "Pull the switch", "mess": "spark"},
		{"t": "Chain the dumpster shut", "spots": [Vector3(-10, 1.3, 7.7)], "secs": 4.0, "verb": "Chain it", "mess": ""},
		{"t": "Call the sheriff from the office", "spots": [Vector3(4.8, 1.1, -4.5)], "secs": 5.0, "verb": "Use the phone", "mess": ""},
		{"t": "Deliver the last parcel to Vesper", "house": 4, "who": 4, "item": "Black parcel"},
	],
]

static func mess(parent: Node3D, kind: String, at: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	match kind:
		"puddle":
			for i in 5:
				Lib.ball(n, Vector3(rng.randf_range(-0.35, 0.35), 0.03, rng.randf_range(-0.35, 0.35)), rng.randf_range(0.18, 0.34), Color(0.2, 0.45, 0.75), false, Vector3(1, 0.08, 1))
		"dirt", "crumbs", "grime":
			var col := Color(0.45, 0.3, 0.14) if kind != "grime" else Color(0.35, 0.45, 0.12)
			for i in 14:
				var w := 0.5 if kind == "dirt" else 0.28
				Lib.ball(n, Vector3(rng.randf_range(-w, w), 0.02, rng.randf_range(-w, w)), rng.randf_range(0.03, 0.09), col, false, Vector3(1, 0.35, 1))
		"smudge":
			for i in 7:
				Lib.ball(n, Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.4, 0.4), 0), rng.randf_range(0.09, 0.2), Color(0.55, 0.5, 0.35), false, Vector3(1, 1, 0.1))
		"graffiti":
			var yaw_x := 0.1
			for i in 16:
				Lib.box(n, Vector3(0, sin(i * 1.3) * 0.25, -0.6 + i * 0.08), Vector3(yaw_x, 0.3, 0.07), Color(0.95, 0.15, 0.4) if i < 8 else Color(0.2, 0.9, 0.7), false, true)
		"spark", "bulb":
			for i in 5:
				Lib.ball(n, Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.1)), 0.03, Color(1.0, 0.85, 0.3) if kind == "spark" else Color(0.3, 0.3, 0.3), true)
		"smoke":
			for i in 6:
				Lib.ball(n, Vector3(rng.randf_range(-0.4, 0.4), 0.2 + rng.randf() * 0.35, rng.randf_range(-0.2, 0.2)), 0.08, Color(0.6, 0.6, 0.62), true)
		"trap":
			Lib.box(n, Vector3.ZERO, Vector3(0.3, 0.04, 0.16), Color(0.75, 0.55, 0.3), false)
			Lib.box(n, Vector3(0.08, 0.04, 0), Vector3(0.06, 0.05, 0.06), Color(1.0, 0.8, 0.2), false)
		"hose":
			for i in 14:
				Lib.ball(n, Vector3(sin(i * 0.9) * 0.45, -0.14, cos(i * 0.6) * 0.45), 0.07, Color(0.1, 0.1, 0.1))
		"salt":
			Lib.box(n, Vector3.ZERO, Vector3(1.6, 0.02, 0.25), Color(1, 1, 1), false, true)
		"cover":
			Lib.box(n, Vector3(0.05, 0, 0), Vector3(0.05, 1.0, 0.85), Color(0.35, 0.2, 0.45), false)
		"clue":
			Lib.box(n, Vector3.ZERO, Vector3(0.18, 0.05, 0.24), Color(1.0, 0.85, 0.35), false, true)
	return n

# tonight's five: one delivery and four others, avoiding jobs you have already done
static func pick(night: int, used: Array, rng: RandomNumberGenerator, need_box: bool) -> Array:
	if night > NIGHT_TASKS.size():
		night = 4
	var tonight: Array = NIGHT_TASKS[night - 1]
	var delivery: Dictionary = tonight.filter(func(j): return j.has("house"))[0]
	var out: Array = []
	if night == 1:
		out.append(tonight[0])
	if night == 5:
		out.append_array(tonight.filter(func(j): return j.get("mess", "") == "clue"))
	var pool: Array = []
	for n in NIGHT_TASKS.size():
		if night == 1 and n != 0:
			continue
		for j in NIGHT_TASKS[n]:
			if not j.has("house") and j.get("mess", "") != "clue" and not out.has(j):
				pool.append(j)
	var fresh: Array = pool.filter(func(j): return not used.has(j.t))
	if fresh.size() >= 4:
		pool = fresh
	for i in range(pool.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[k]
		pool[k] = tmp
	if need_box:
		for j in pool:
			if j.get("item", "") == "crate":
				pool.erase(j)
				pool.push_front(j)
				break
	while out.size() < 4:
		out.append(pool.pop_front())
	for j in out:
		if not used.has(j.t):
			used.append(j.t)
	out.append(delivery)
	return out

static func total() -> int:
	var k := 0
	for list in NIGHT_TASKS:
		k += list.size()
	return k
