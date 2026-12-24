extends RefCounted
# the night sword: the only way to get rid of a mimic. It does nothing to the other monsters.

const Lib := preload("res://lib.gd")
const FX := preload("res://fx.gd")

static func toggle(g) -> void:
	load("res://tools.gd").select(g, "sword")

static func sheathe(g) -> void:
	if g.player.tool == "sword":
		g.player.tool = ""
		g.player.blade.visible = false

static func swing(g) -> void:
	if not g.sword_out or g.swinging or g.over or g.player.frozen:
		return
	var who = g.player
	who.swinging = true
	who.motion = 0.6
	var blade: Node3D = who.blade
	var t: Tween = blade.create_tween()
	t.tween_property(blade, "rotation", Vector3(0.35, -0.6, -0.5), 0.07)
	t.parallel().tween_property(blade, "position", g.player.BLADE_POS + Vector3(0.1, 0.12, 0.05), 0.07)
	t.tween_property(blade, "rotation", Vector3(-1.45, 0.9, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(blade, "position", Vector3(-0.15, -0.35, -0.75), 0.1)
	t.tween_property(blade, "rotation", g.player.BLADE_ROT, 0.28)
	t.parallel().tween_property(blade, "position", g.player.BLADE_POS, 0.28)
	t.tween_callback(func(): who.swinging = false)
	Lib.play(g, "whoosh", 3.0, 1.2)
	for i in 9:                     # a bright arc where the blade went
		var k := i / 8.0
		var cam: Camera3D = who.camera
		var at := cam.global_position + cam.global_basis * Vector3(0.55 - k * 1.05, -0.05 - k * 0.35, -0.95 - sin(k * PI) * 0.3)
		var bit := Lib.ball(g, at, 0.02 + sin(k * PI) * 0.022, Color(0.75, 0.95, 1.0), true)
		var fade: Tween = bit.create_tween()
		fade.tween_interval(0.07 + k * 0.08)
		fade.tween_property(bit, "scale", Vector3.ONE * 0.05, 0.14)
		fade.tween_callback(bit.queue_free)
	strike(g)

# is the thing within reach and in front of you?
static func aimed(g, pos: Vector3, reach := 3.6) -> bool:
	var cam: Camera3D = g.player.camera
	var to := pos - cam.global_position
	if Vector2(to.x, to.z).length() > reach:
		return false
	var flat := Vector3(to.x, 0, to.z).normalized()
	var fwd := -cam.global_basis.z
	return Vector3(fwd.x, 0, fwd.z).normalized().dot(flat) > 0.55

static func strike(g) -> void:
	if g.n6 and g.n6.sworded():
		return
	for m in g.monsters.duplicate():
		if m.type in ["chaser", "crawler", "long", "listener", "moth"] and aimed(g, m.node.position + Vector3(0, 1.0, 0)):
			if m.type == "chaser" and m.file == "mimic_true":
				var at: Vector3 = m.node.position
				g.drop_monster(m)
				g.beat("chaser")
				g.slain += 1
				die(g, at)
				g.ui.hint("The mimic comes apart and boils away.", 3.0)
			else:
				Lib.play(g, "gong", 0.0, 1.8)
				g.ui.hint("The blade passes through it. It cannot be killed.", 3.0)
			return
	var v = g.jobs.door_visit
	if v and aimed(g, v.node.position + Vector3(0, 1.2, 0)):
		if v.mimic:
			die(g, v.node.position)
			g.slain += 1
			g.jobs.sworded_door()
		else:
			innocent(g, v)
		return
	var c = g.customer
	if c and c.node.visible and aimed(g, c.node.position + Vector3(0, 1.2, 0)):
		if c.mimic:
			g.customer = null
			g.next_customer = g.rng.randf_range(5.0, 10.0)
			g.slain += 1
			die(g, c.node.position)
			if c.vehicle:
				c.vehicle.queue_free()
			c.node.queue_free()
			g.ui.hint("That was no person. It boils away into the floor.", 4.0)
		else:
			innocent(g, c)
		return
	if g.thief and aimed(g, g.thief.node.position + Vector3(0, 1.0, 0)):
		g.ui.hint("He's a thief, not a monster. Grab him with E.", 3.0)
		return
	# nothing hit: if something is right there but out of reach, say so
	for m in g.monsters.duplicate():
		if m.type in ["chaser", "crawler", "long", "listener", "moth"] and aimed(g, m.node.position + Vector3(0, 1.0, 0), 6.5):
			g.ui.hint("Too far \u2014 get closer.", 2.0)
			return
	if c and c.node.visible and aimed(g, c.node.position + Vector3(0, 1.2, 0), 6.5):
		g.ui.hint("Too far \u2014 get closer.", 2.0)

static func innocent(g, who: Dictionary) -> void:
	Lib.play(g, "hurt", 4.0)
	g.ui.flash(Color(0.6, 0, 0, 0.7))
	g.fail("YOU LOSE\n%s was a real person." % who.person.name)

static func die(g, at: Vector3) -> void:
	Lib.play_at(g, at, "roar2", 4.0, 1.3)
	Lib.play(g, "chomp", -4.0, 0.6)
	var shade := Lib.model("mimic_true", g, at, atan2(g.player.position.x - at.x, g.player.position.z - at.z), 0.7)
	var t := shade.create_tween()
	t.tween_interval(0.25)
	t.tween_property(shade, "scale", Vector3(1.1, 0.03, 1.1), 0.9)
	t.tween_callback(shade.queue_free)
	for i in 16:
		var puff := Lib.ball(g, at + Vector3(0, 1.2, 0), 0.07, Color(0.12, 0.02, 0.16), true)
		var tw := puff.create_tween()
		tw.tween_property(puff, "position", puff.position + Vector3(randf_range(-1, 1), randf_range(-1.1, 0.5), randf_range(-1, 1)), 0.8)
		tw.parallel().tween_property(puff, "scale", Vector3.ONE * 0.05, 0.8)
		tw.tween_callback(puff.queue_free)
