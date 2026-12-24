extends Node3D
# runs tonight's task list: hold jobs, carry jobs and truck deliveries

const Lib := preload("res://lib.gd")
const Tasks := preload("res://tasks.gd")
const Batch := preload("res://batch.gd")
const World := preload("res://world.gd")
const FX := preload("res://fx.gd")
const HOME := Vector3(13, 0, 14)
const PARCEL := Vector3(1.5, 0.9, -4.6)
const DOOR_MIMIC := [false, true, false, true, true]

var game
var jobs: Array = []
var rng := RandomNumberGenerator.new()
# truck
var truck: Node3D
var truck_body: StaticBody3D
var truck_use: Dictionary
var cab: Node3D
var heading := 0.5
var speed := 0.0
var driving := false
var engine: AudioStreamPlayer
var roadside: Node3D
var roadside_done := false
# delivery
var drop = null            # the drive job
var door_visit = null

func setup() -> void:
	rng.randomize()
	for data in Tasks.pick(game.night, game.ui.settings.used, rng, game.cfg.biter > 0):
		var job: Dictionary = data.duplicate(true)
		job.done = false
		job.step = 0
		job.markers = []
		jobs.append(job)
		if job.has("secs"):
			setup_hold(job)
		elif job.has("house"):
			drop = job
		else:
			setup_carry(job)
	make_truck()
	if drop:
		setup_drive(drop)
	if game.cfg.biter > 0:
		haunt_one_box()

func marker(at: Vector3, color := Color(1.0, 0.82, 0.25)) -> Label3D:
	return Lib.label(self, at, "▼", 0.0045, color, 0.0, true)

# ---------------------------------------------------------------- hold jobs
func setup_hold(job: Dictionary) -> void:
	for at in job.spots:
		var m := Tasks.mess(self, job.mess, at, rng)
		var mark := marker(at + Vector3(0, 0.75, 0))
		var use: Dictionary = {}
		use.merge({"pos": at, "reach": 2.4, "hold": job.secs, "hjob": job, "progress": 0.0, "gone": false, "mess": m,
			"prompt": func(): return "" if use.gone or game.carry == "extinguisher" else "Hold: " + job.verb,
			"act": func():
				use.gone = true
				mark.visible = false
				job.step += 1
				if job.mess in ["trap", "salt", "cover"]:
					pass                       # these stay: you just put them there
				else:
					m.visible = false
				if job.mess == "":
					m.visible = false
				Lib.play(game, "pickup", -4.0, 1.2)
				if job.step >= job.spots.size():
					finish(job)})
		if job.mess in ["trap", "salt", "cover"]:
			m.visible = false
			use.place = true
		game.uses.append(use)

func finish(job: Dictionary) -> void:
	if job.done:
		return
	job.done = true
	game.money += 8
	Lib.play(game, "done", -6.0)
	var p: Vector3 = game.player.position - game.player.global_basis.z * 1.6 + Vector3(0, 1.5, 0)
	for c in [Color(1.0, 0.8, 0.2), Color(0.3, 0.9, 0.5), Color(0.4, 0.7, 1.0)]:
		FX.burst(game, p, c, 6, 0.7)
	game.ui.hint("DONE: %s   (%d left)" % [job.t, left()], 3.0)

# ---------------------------------------------------------------- carry jobs
func item_node(kind: String, at: Vector3, parent: Node3D = null) -> Node3D:
	if parent == null:
		parent = self
	if kind == "crate":
		return Lib.model("crate", parent, at)
	if kind == "trash":
		return Lib.model("trash_bag", parent, at)
	if kind == "fuel":
		return Lib.model("fuel_can", parent, at)
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	match kind:
		"plank":
			Lib.box(n, Vector3.ZERO, Vector3(1.3, 0.18, 0.06), Color(0.55, 0.38, 0.22), false)
		"cash":
			Lib.box(n, Vector3.ZERO, Vector3(0.3, 0.12, 0.18), Color(0.3, 0.75, 0.4), false)
		"napkins":
			Lib.box(n, Vector3.ZERO, Vector3(0.3, 0.24, 0.3), Color(0.95, 0.95, 0.92), false)
		"parcel":
			Lib.box(n, Vector3(0, 0.15, 0), Vector3(0.5, 0.34, 0.4), Color(0.65, 0.47, 0.28), false)
			Lib.box(n, Vector3(0, 0.33, 0), Vector3(0.52, 0.02, 0.09), Color(0.85, 0.2, 0.2), false)
	return n

func hold_item(kind: String) -> void:
	var p = game.player
	for c in p.hands.get_children():
		c.free()
	p.held = []
	if kind == "":
		return
	p.held = ["item:" + kind, 1.0, Vector3.ZERO]
	var n := item_node(kind, Vector3.ZERO, p.hands)
	var small: bool = kind in ["napkins", "cash", "parcel", "plank"]
	n.scale = Vector3.ONE * (0.65 if small else 0.55)
	n.position = Vector3(0, -0.1 if small else -0.25, 0)

func setup_carry(job: Dictionary) -> void:
	var id := "job%d" % jobs.size()
	var trips: int = job.to.size()
	var stacks := {}
	for i in trips:
		var src: Vector3 = job.from[i % job.from.size()]
		var key := str(src)
		var stack_index: int = stacks.get(key, 0)
		stacks[key] = stack_index + 1
		var seen := item_node(job.item, src + Vector3(0, 0.4 * stack_index if job.item == "crate" else 0.08 * stack_index, 0))
		if job.item == "plank":
			seen.rotation.y = PI / 2
		var mark := marker(src + Vector3(0, 1.0, 0))
		mark.visible = stack_index == 0
		var take: Dictionary = {}
		take.merge({"pos": src + Vector3(0, 0.3, 0), "reach": 2.4, "node": seen, "mark": mark, "job": job, "trip": i,
			"prompt": func(): return job.take if job.step == i and game.carry == "" and seen.visible else "",
			"act": func():
				game.carry = id
				seen.visible = false
				mark.visible = false
				game.player.undo = func():
					if job.step == i:
						seen.visible = true
						mark.visible = true
				hold_item(job.item)
				Lib.play(game, "metal" if job.item == "fuel" else "pickup")})
		game.uses.append(take)
		var dst: Vector3 = job.to[i]
		var there := marker(dst + Vector3(0, 0.8, 0), Color(0.4, 1.0, 0.55))
		there.visible = false
		job.markers.append([mark, there])
		game.uses.append({"pos": dst, "reach": 2.6,
			"prompt": func(): return job.put if job.step == i and game.carry == id else "",
			"act": func():
				game.carry = ""
				hold_item("")
				job.step += 1
				there.visible = false
				result(job, dst)
				if job.step < trips:
					job.markers[job.step][0].visible = true
				else:
					finish(job)})
	job.id = id

# something visible appears where you delivered it
func result(job: Dictionary, at: Vector3) -> void:
	match job.item:
		"crate":
			var b := Batch.new()
			for i in 4:
				for j in 2:
					b.box(at + Vector3(-0.36 + i * 0.24, -0.02 + j * 0.3, -0.16), Vector3(0.18, 0.26, 0.14), World.GOODS[(i + jobs.find(job)) % World.GOODS.size()])
			b.commit(self)
			Lib.play(game, "pickup", 0.0, 0.7)
		"trash":
			Lib.play_at(game, at, "metal")
		"fuel":
			Lib.play_at(game, at, "generator", 4.0)
		"plank":
			Lib.box(self, at + Vector3(0, 0, 0.05), Vector3(1.6, 0.24, 0.08), Color(0.55, 0.38, 0.22), false)
			Lib.box(self, at + Vector3(0, -0.35, 0.05), Vector3(1.6, 0.24, 0.08), Color(0.5, 0.34, 0.2), false)
			Lib.play_at(game, at, "bang", 2.0, 1.3)
		_:
			item_node("napkins" if job.item == "napkins" else job.item, at)
			Lib.play(game, "pickup")

# one stock box is alive: shine a light on it before you grab it
func haunt_one_box() -> void:
	var boxes: Array = game.uses.filter(func(u): return u.has("job") and u.job.item == "crate")
	if boxes.is_empty():
		return
	var u: Dictionary = boxes[rng.randi() % boxes.size()]
	var node: Node3D = u.node
	var eyes := Node3D.new()
	node.add_child(eyes)
	for s in [-1, 1]:
		Lib.ball(eyes, Vector3(s * 0.11, 0.38, 0.262), 0.03, Color(1.0, 0.85, 0.2), true)
	var info := {"type": "biter", "node": node, "eyes": eyes, "lit": 0.0}
	game.monsters.append(info)
	var grab: Callable = u.act
	u.act = func():
		if game.monsters.has(info):
			game.monsters.erase(info)
			info.eyes.queue_free()
			game.jumpscare("snack_biter", 1)
		else:
			grab.call()

# ---------------------------------------------------------------- truck and deliveries
func make_truck() -> void:
	truck = Lib.model("truck", self, HOME, heading)
	truck_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.2, 1.8, 3.6)
	cs.shape = shape
	cs.position.y = 0.9
	truck_body.add_child(cs)
	truck.add_child(truck_body)
	# what you see from the driver's seat
	cab = Node3D.new()
	add_child(cab)
	cab.visible = false
	var b := Batch.new()
	b.box(Vector3(0, 1.28, 1.0), Vector3(2.0, 0.3, 0.5), Color(0.13, 0.12, 0.15))       # dashboard
	b.box(Vector3(0, 1.22, 1.9), Vector3(1.9, 0.12, 1.3), Color(0.55, 0.16, 0.12))      # hood
	b.box(Vector3(0, 2.48, 0.5), Vector3(2.1, 0.12, 1.4), Color(0.45, 0.12, 0.1))       # roof
	for x in [-1.02, 1.02]:
		b.box(Vector3(x, 1.85, 1.15), Vector3(0.1, 1.3, 0.1), Color(0.45, 0.12, 0.1))
		b.box(Vector3(x, 1.2, 0.2), Vector3(0.1, 0.55, 1.8), Color(0.45, 0.12, 0.1))
	b.commit(cab)
	var rim_mat := Lib.mat(Color(0.07, 0.07, 0.09))
	var rim := TorusMesh.new()                       # a round steering wheel
	rim.inner_radius = 0.215
	rim.outer_radius = 0.275
	var wheel := MeshInstance3D.new()
	wheel.mesh = rim
	wheel.material_override = rim_mat
	wheel.position = Vector3(0.4, 1.36, 0.68)
	wheel.rotation.x = PI / 2
	cab.add_child(wheel)
	for spoke in [PI / 2, PI * 7 / 6, PI * 11 / 6]:
		var bar := Lib.box(cab, wheel.position + Vector3(cos(spoke), -sin(spoke), 0) * 0.11, Vector3(0.24, 0.045, 0.035), Color(0.12, 0.12, 0.14), false)
		bar.rotation.z = -spoke
	Lib.ball(cab, wheel.position, 0.055, Color(0.55, 0.16, 0.12))
	var glow := Batch.new()
	glow.box(Vector3(-0.2, 1.42, 0.745), Vector3(0.3, 0.09, 0.01), Color(0.35, 1.0, 0.6))
	glow.commit(cab, true)
	var dome := OmniLight3D.new()
	dome.position = Vector3(0, 2.1, 0.5)
	dome.light_color = Color(1.0, 0.8, 0.6)
	dome.light_energy = 0.8
	dome.omni_range = 2.6
	cab.add_child(dome)
	for x in [-0.7, 0.7]:
		var light := SpotLight3D.new()
		light.position = Vector3(x, 1.0, 2.4)
		light.rotation = Vector3(-0.07, PI, 0)
		light.spot_range = 40.0
		light.spot_angle = 30.0
		light.light_energy = 3.0
		light.light_color = Color(1.0, 0.93, 0.75)
		cab.add_child(light)
	truck_use = {"pos": HOME, "reach": 3.4, "cone": 0.3,
		"prompt": truck_prompt,
		"act": use_truck}
	game.uses.append(truck_use)
	place_truck()

func truck_prompt() -> String:
	if game.finale:
		return "Fuel up and ESCAPE" if game.carry == "fuel" else "The truck needs the fuel can"
	if game.carry == "parcel":
		return "Load the parcel"
	return "Get in the truck" if game.carry == "" and game.player == game.host else ""

func use_truck() -> void:
	if game.finale:
		if game.carry == "fuel":
			game.win()
		return
	if game.carry == "parcel":
		game.carry = ""
		hold_item("")
		drop.step = 2
		Lib.play(game, "door", -4.0)
		game.ui.hint("Loaded. Get in the truck and drive east to the %s house." % World.HOUSES[drop.house][2], 6.0)
	elif game.carry == "":
		enter()

func place_truck() -> void:
	truck.position = Vector3(truck.position.x, 0, truck.position.z)
	truck.rotation.y = heading
	cab.position = truck.position
	cab.rotation.y = heading
	truck_use.pos = truck.position + Vector3(0, 1.2, 0)

func enter() -> void:
	driving = true
	speed = 0.0
	truck.visible = false
	cab.visible = true
	var p = game.player
	p.driving = true
	p.shape.disabled = true
	p.torch.visible = false
	p.rotation.y = heading + PI
	p.head.rotation.x = -0.08
	seat()
	Lib.play(game, "door", -6.0)
	engine = Lib.loop(game, "car", -14.0)
	game.ui.hint("W gas   S brake / reverse   A D steer   E get out (when stopped)", 7.0)

func seat() -> void:
	var left := Vector3(cos(heading), 0, -sin(heading))
	game.player.position = truck.position + left * 0.4 + Vector3(0, 0.22, 0)

func leave_truck() -> void:
	driving = false
	truck.visible = true
	cab.visible = false
	var p = game.player
	p.driving = false
	p.shape.disabled = false
	var left := Vector3(cos(heading), 0, -sin(heading))
	p.position = truck.position + left * 1.9 + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	if engine:
		engine.queue_free()
		engine = null
	Lib.play(game, "door", -6.0)

func park_at_home() -> void:
	if driving:
		leave_truck()
	heading = 0.5
	truck.position = HOME
	place_truck()

func drivable(p: Vector3) -> bool:
	return (p.x >= 10.0 and p.x <= 27.0 and p.z >= 9.5 and p.z <= 25.8) or (p.x >= 26.0 and p.x <= 272.0 and p.z >= 18.2 and p.z <= 25.8)

func drive(gas: float, steer: float, delta: float) -> void:
	if gas > 0.0:
		speed = move_toward(speed, 17.0, (9.0 if speed >= 0.0 else 18.0) * delta)
	elif gas < 0.0:
		speed = move_toward(speed, -5.0, (18.0 if speed > 0.0 else 6.0) * delta)
	else:
		speed = move_toward(speed, 0.0, 4.0 * delta)
	var turn := steer * 1.5 * delta * clampf(speed / 5.0, -1.0, 1.0)
	heading += turn
	game.player.rotation.y += turn
	var step := Vector3(sin(heading), 0, cos(heading)) * speed * delta
	var at := truck.position
	if drivable(at + step):
		truck.position = at + step
	elif drivable(at + Vector3(step.x, 0, 0)):      # scrape along the edge instead of stopping dead
		truck.position = at + Vector3(step.x, 0, 0)
		speed *= 0.98
	elif drivable(at + Vector3(0, 0, step.z)):
		truck.position = at + Vector3(0, 0, step.z)
		speed *= 0.98
	else:
		speed = 0.0
	place_truck()
	seat()
	if engine:
		engine.pitch_scale = 0.7 + absf(speed) * 0.05

func setup_drive(job: Dictionary) -> void:
	var house: Array = World.HOUSES[job.house]
	var door: Vector3 = house[0]
	var face: float = house[1]
	var parcel := item_node("parcel", PARCEL)
	Lib.box(self, PARCEL + Vector3(0, -0.45, 0), Vector3(0.9, 0.9, 0.5), Color(0.42, 0.27, 0.18))
	var mark := marker(PARCEL + Vector3(0, 0.95, 0), Color(0.45, 0.8, 1.0))
	var far := marker(door + Vector3(0, 6.0, 0), Color(0.45, 0.8, 1.0))
	far.pixel_size = 0.02
	far.visible = false
	job.mark_far = far
	game.uses.append({"pos": PARCEL, "reach": 2.4, "parcel": true,
		"prompt": func(): return "Take the %s delivery" % job.item.to_lower() if job.step == 0 and game.carry == "" else "",
		"act": func():
			job.step = 1
			game.carry = "parcel"
			game.player.undo = func():
				if job.step == 1:
					job.step = 0
					parcel.visible = true
					mark.visible = true
					far.visible = false
			parcel.visible = false
			mark.visible = false
			far.visible = true
			hold_item("parcel")
			Lib.play(game, "pickup")
			game.ui.hint("Put it in the truck outside (east side of the pumps).", 5.0)})
	game.uses.append({"pos": door + Vector3(0, 1.2, face * 0.2), "reach": 2.8, "cone": 0.6,
		"prompt": func(): return "Knock" if job.step == 2 and not door_visit else ("Check who answered" if door_visit else ""),
		"act": func(): knock(job)})

func knock(job: Dictionary) -> void:
	if door_visit:
		game.ui.open_inspect(door_visit)
		return
	var house: Array = World.HOUSES[job.house]
	var at: Vector3 = house[0] + Vector3(0, 0, house[1] * 0.7)
	Lib.play_at(game, at, "bang", -4.0, 1.5)
	door_visit = game.make_customer({"mimic": DOOR_MIMIC[mini(game.night, 5) - 1], "channel": "house"}, job.who)
	door_visit.node.position = at
	door_visit.node.rotation.y = 0.0 if house[1] > 0 else PI
	door_visit.ready = true
	door_visit.line = "Is that my %s? Here's my ID." % job.item.to_lower() if not "echo" in door_visit.tells else "I ordered the thing. I ordered the thing."
	door_visit.answers = door_visit.answers
	Lib.play_at(game, at, ["human1", "human2", "human3"][rng.randi() % 3])

func answer_door(serve: bool) -> void:
	if not serve:
		return
	var v: Dictionary = door_visit
	door_visit = null
	v.node.queue_free()
	if v.mimic:
		game.strikes += 1
		game.let_in += 1
		Lib.play(game, "error")
		game.jumpscare("mimic_true", 1)
		delivered(drop)
		if game.strikes >= 3:
			game.fail("YOU'RE FIRED\nThree strikes.")
		return
	game.money += 30
	Lib.play(game, "register")
	game.ui.hint("\"Thank you! Drive safe out there.\"", 4.0)
	delivered(drop)

func sworded_door() -> void:
	door_visit.node.queue_free()
	door_visit = null
	game.ui.hint("That was NOT them. The parcel stays with you.", 5.0)
	delivered(drop)

func delivered(job: Dictionary) -> void:
	job.step = 3
	job.mark_far.visible = false
	finish(job)

func update(delta: float) -> void:
	if driving:
		var gas := 0.0
		var steer := 0.0
		if not game.player.frozen:
			gas = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
			steer = float(Input.is_physical_key_pressed(KEY_A)) - float(Input.is_physical_key_pressed(KEY_D))
		drive(gas, steer, delta)
		# something tall waiting by the road
		if game.night >= 2 and not roadside_done and truck.position.x > 60.0 and not roadside:
			roadside = Lib.model("long_man", self, Vector3(truck.position.x + 36.0, 0, 16.6), 0.0, 0.9)
		if roadside and truck.position.distance_to(roadside.position) < 12.0:
			roadside.queue_free()
			roadside = null
			roadside_done = true
			Lib.play(game, "weird", 0.0)

func prompt_while_driving() -> String:
	var s := "%d km/h" % int(absf(speed) * 5.0)
	if drop and drop.step == 2:
		var d: float = World.HOUSES[drop.house][0].x - truck.position.x
		s += "      %s house: %d m %s" % [World.HOUSES[drop.house][2], int(absf(d)), "east >>" if d > 0 else "<< back"]
	if absf(speed) < 1.5:
		s += "\n[E]  Get out"
	return s

# ---------------------------------------------------------------- HUD
func left() -> int:
	return jobs.filter(func(j): return not j.done).size()

func all_done() -> bool:
	return left() == 0

func count() -> int:
	return jobs.size()

func list_text() -> String:
	var t := ""
	for j in jobs:
		var extra := ""
		var parts: int = j.spots.size() if j.has("spots") else (j.to.size() if j.has("to") else 0)
		if parts > 1 and not j.done:
			extra = "  %d/%d" % [j.step, parts]
		t += ("[x] " if j.done else "[  ] ") + j.t + extra + "\n"
	return t
