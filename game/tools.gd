extends RefCounted
# the belt: 1 sword, 2 instant camera, 3 flare gun, 4 hot sauce

const Lib := preload("res://lib.gd")
const Sword := preload("res://sword.gd")
const Monsters := preload("res://monsters.gd")
const FX := preload("res://fx.gd")
const NAMES := {"sword": "SWORD", "camera": "CAMERA", "flare": "FLARE GUN", "sauce": "HOT SAUCE", "whip": "WHIP"}
const HELP := {"sword": "Click to swing.", "camera": "Click to take a photo.", "flare": "Click to fire a flare.", "sauce": "Click to throw the bottle.", "whip": "Click to crack it."}
# model, size, position, rotation in front of the camera
const VIEW := {"camera": ["camera", 0.8, Vector3(0.24, -0.34, -0.55), Vector3(0.05, 2.9, 0)], "flare": ["flare_gun", 0.9, Vector3(0.28, -0.38, -0.55), Vector3(0.05, PI + 0.12, 0)], "sauce": ["hot_sauce", 0.95, Vector3(0.3, -0.42, -0.6), Vector3(0, 0.3, -0.12)], "whip": ["whip_coil", 1.0, Vector3(0.3, -0.36, -0.6), Vector3(0.2, 0.5, 0)]}

static func select(g, tool: String) -> void:
	var p = g.player
	if g.jobs and g.jobs.driving and not p.remote:
		return
	if tool != "" and g.carry != "":
		g.ui.hint("Your hands are full.", 2.0)
		return
	if tool == "whip" and not g.whip_owned:
		return
	if p.tool == tool:
		tool = ""
	equip(p, tool)
	if tool == "":
		return
	Lib.play(g, "metal" if tool == "sword" else "pickup", -6.0, 1.4)
	var left := ""
	if tool == "flare":
		left = "  (%d left)" % g.flares
	elif tool == "sauce":
		left = "  (%d bottles)" % g.sauce
	g.ui.hint(NAMES[tool] + left + " - " + HELP[tool], 3.0)

# show the right thing in that player's hands
static func equip(p, tool: String) -> void:
	p.tool = tool
	p.blade.visible = tool == "sword"
	for c in p.gadget.get_children():
		c.free()
	if tool == "sword":
		FX.pop_in(p.blade)
	elif VIEW.has(tool):
		var v: Array = VIEW[tool]
		var n: Node3D
		if v[0] == "whip_coil":
			n = Node3D.new()
			p.gadget.add_child(n)
			for i in 28:
				var a := i / 14.0 * TAU
				Lib.ball(n, Vector3(cos(a) * (0.11 - i * 0.0015), sin(a) * (0.11 - i * 0.0015), i * 0.001), 0.016, Color(0.28, 0.13, 0.05))
			for i in 6:
				Lib.ball(n, Vector3(0.11, -0.04 - i * 0.03, 0.0), 0.022, Color(0.1, 0.05, 0.02))
		else:
			n = Lib.model(v[0], p.gadget, Vector3.ZERO, 0.0, v[1])
		p.gadget.position = v[2]
		p.gadget.rotation = v[3]
		FX.pop_in(n)

static func use(g) -> void:
	var p = g.player
	if g.over or p.frozen:
		return
	match p.tool:
		"sword": Sword.swing(g)
		"camera": snap(g)
		"flare": fire(g)
		"sauce": toss(g)
		"whip": lash(g)

static func lash(g) -> void:
	var p = g.player
	if p.cooldown > 0.0:
		return
	p.cooldown = 2.5
	p.motion = 0.8
	kick(p, -0.3)
	Lib.play(g, "crack", 6.0)
	if g.mind:
		g.mind.banish()
	for m in g.monsters:
		if m.type == "chaser" and is_instance_valid(m.node) and g.flat_dist(m.node.position, p.position) < 4.5 and g.looking_at(m.node.position + Vector3(0, 1.2, 0), 0.75):
			m.stun = maxf(m.stun, 3.0)
	if g.n6:
		g.n6.crack()

static func kick(p, back := 0.09) -> void:
	var t: Tween = p.gadget.create_tween()
	var at: Vector3 = p.gadget.position
	t.tween_property(p.gadget, "position", at + Vector3(0, 0.03, back), 0.06)
	t.tween_property(p.gadget, "position", at, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func snap(g) -> void:
	var p = g.player
	if p.cooldown > 0.0:
		g.ui.hint("The camera is still charging.", 1.5)
		return
	p.cooldown = 3.0
	kick(p)
	Lib.play(g, "shutter_cam", 4.0)
	Lib.play(g, "flash_charge", -12.0)
	var flash := OmniLight3D.new()
	flash.light_energy = 9.0
	flash.omni_range = 16.0
	g.add_child(flash)
	flash.position = p.camera.global_position - p.camera.global_basis.z * 0.6
	var t := flash.create_tween()
	t.tween_property(flash, "light_energy", 0.0, 0.35)
	t.tween_callback(flash.queue_free)
	g.ui.flash(Color(1, 1, 1, 0.55), p)
	for m in g.monsters.duplicate():
		if not is_instance_valid(m.node):
			continue
		var at: Vector3 = m.node.global_position + Vector3(0, 0.4 if m.type == "biter" else 1.6, 0)
		if g.looking_at(at, 0.8):
			g.album_add(m.type)
			Monsters.photographed(g, m)

static func fire(g) -> void:
	var p = g.player
	if p.cooldown > 0.0:
		return
	if g.flares <= 0:
		g.ui.hint("No flares left. There's a box of them in storage.", 3.0)
		return
	p.cooldown = 1.2
	g.flares -= 1
	kick(p, 0.16)
	Lib.play(g, "flare", 2.0)
	var from: Vector3 = p.camera.global_position
	var fwd: Vector3 = -p.camera.global_basis.z
	var to := land(g, from, Vector3(fwd.x, 0, fwd.z).normalized(), clampf(9.0 + fwd.y * 12.0, 3.0, 14.0))
	var node := Node3D.new()
	g.add_child(node)
	node.position = from + fwd * 0.5
	Lib.ball(node, Vector3.ZERO, 0.11, Color(1.0, 0.35, 0.15), true)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.25, 0.1)
	light.light_energy = 3.5
	light.omni_range = 9.0
	node.add_child(light)
	g.flare = {"node": node, "at": Vector3(to.x, 0, to.z), "left": 12.0, "spark": 0.0}
	var t := node.create_tween()
	t.tween_property(node, "position", (from + to) / 2.0 + Vector3(0, 0.9, 0), 0.25)
	t.tween_property(node, "position", to, 0.3)

# as far as it can fly in that direction without going through a wall
static func land(g, from: Vector3, dir: Vector3, far: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * far)
	q.exclude = [g.player.get_rid()]
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
	var d: float = maxf(from.distance_to(hit.position) - 0.35, 0.5) if hit else far
	var to := from + dir * d
	to.y = 0.12
	return to

static func toss(g) -> void:
	var p = g.player
	if p.cooldown > 0.0:
		return
	if g.sauce <= 0:
		g.ui.hint("Out of hot sauce. Grab more from the rack by the coffee.", 3.0)
		return
	p.cooldown = 0.9
	g.sauce -= 1
	kick(p, -0.2)
	Lib.play(g, "whoosh", 2.0)
	var from: Vector3 = p.camera.global_position
	var fwd: Vector3 = -p.camera.global_basis.z
	var to := from + fwd * 4.0
	# if a suspicious box is roughly where you're looking, the throw finds it
	for m in g.monsters:
		if m.type == "biter" and g.looking_at(m.node.global_position + Vector3(0, 0.3, 0), 0.9) and from.distance_to(m.node.global_position) < 8.0:
			to = m.node.global_position + Vector3(0, 0.3, 0)
	if to.y < 0.1:
		to = from.lerp(to, (from.y - 0.1) / (from.y - to.y))
	var bottle := Lib.model("hot_sauce", g, from + fwd * 0.5 + Vector3(0, -0.2, 0))
	var t := bottle.create_tween()
	t.tween_property(bottle, "position", from.lerp(to, 0.5) + Vector3(0, 0.4, 0), 0.18)
	t.parallel().tween_property(bottle, "rotation:x", 5.0, 0.18)
	t.tween_property(bottle, "position", to, 0.18)
	t.parallel().tween_property(bottle, "rotation:x", 10.0, 0.18)
	t.tween_callback(func():
		bottle.queue_free()
		Lib.play_at(g, to, "splat", 6.0)
		FX.burst(g, to, Color(0.85, 0.1, 0.05), 16, 0.8)
		Monsters.sauced(g, to))
