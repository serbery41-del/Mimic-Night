extends Node3D
# night six only: the station itself turns against you

const Lib := preload("res://lib.gd")
const FX := preload("res://fx.gd")
const WRITING := ["NOBODY LEAVES", "STILL HERE?", "DON'T LOOK", "WE REMEMBER YOU", "THEY ARE HUNGRY", "TURN AROUND"]

var g
var wait := 6.0
var flicker := 0.0
var red: Array = []

func setup() -> void:
	mood()
	decorate()

# the sick light; friends' computers only need this part, the rest is mirrored from the host
func mood() -> void:
	g.env.ambient_light_color = Color(0.22, 0.42, 0.34)
	g.env.fog_light_color = Color(0.03, 0.055, 0.035)
	g.env.fog_depth_begin = 5.0
	g.env.fog_depth_end = 34.0
	for i in g.lamps.size():
		var l: OmniLight3D = g.lamps[i][0]
		l.light_color = Color(1.0, 0.25, 0.2) if i % 3 == 1 else l.light_color.lerp(Color(0.5, 1.0, 0.6), 0.35)
		g.lamps[i][1] *= 0.8
		l.light_energy = g.lamps[i][1]

func decorate() -> void:
	for w in [[Vector3(-3.5, 2.3, -4.83), 0.0, 0], [Vector3(6.84, 2.3, 3.6), -PI / 2, 1], [Vector3(-6.84, 2.4, -0.7), PI / 2, 2], [Vector3(1.0, 2.5, -4.83), 0.0, 3]]:
		Lib.label(g, w[0], WRITING[w[2]], 0.006, Color(0.55, 0.0, 0.02), w[1])
		for k in 5:
			var drip: float = g.rng.randf_range(0.2, 0.7)
			var side := Vector3(1, 0, 0).rotated(Vector3.UP, w[1])
			Lib.box(g, w[0] + side * g.rng.randf_range(-0.8, 0.8) + Vector3(0, -0.2 - drip / 2.0, 0), Vector3(0.025, drip, 0.025), Color(0.4, 0.0, 0.01), false)
	for i in 8:                    # things that should not be floating
		var at := Vector3(g.rng.randf_range(-6, 6), g.rng.randf_range(1.7, 2.7), g.rng.randf_range(-1.6, 4))
		var bit := Lib.box(g, at, Vector3(0.16, 0.22, 0.16), [Color(0.7, 0.5, 0.2), Color(0.5, 0.15, 0.15), Color(0.25, 0.35, 0.5)][i % 3], false)
		var t := bit.create_tween().set_loops()
		t.tween_property(bit, "position:y", at.y + 0.3, 1.8 + i * 0.2).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(bit, "rotation", Vector3(1.0, 2.0, 0.4), 1.8 + i * 0.2)
		t.tween_property(bit, "position:y", at.y, 1.8 + i * 0.2).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(bit, "rotation", Vector3.ZERO, 1.8 + i * 0.2)

func update(delta: float) -> void:
	wait -= delta
	flicker -= delta
	if g.power and flicker <= 0.0:
		flicker = g.rng.randf_range(0.05, 0.6)
		var pick: Array = g.lamps[g.rng.randi() % g.lamps.size()]
		pick[0].light_energy = pick[1] * (g.rng.randf_range(0.0, 0.4) if g.rng.randf() < 0.4 else 1.0)
	if wait > 0.0:
		return
	wait = g.rng.randf_range(5.0, 12.0)
	var p: Vector3 = g.player.position
	var at := p + Vector3(g.rng.randf_range(-6, 6), 1.5, g.rng.randf_range(-6, 6))
	match g.rng.randi() % 5:
		0: Lib.play_at(g, at, "door", 4.0, 0.5)
		1: Lib.play_at(g, at, "laugh", -4.0, 0.55)
		2: Lib.play_at(g, at, "breath", 2.0, 0.7)
		3:                     # something is thrown off a shelf
			var from := Vector3(-4.6 if g.rng.randf() < 0.5 else -1.3, 1.6, 0.9)
			var can := Lib.box(g, from, Vector3(0.14, 0.2, 0.14), Color(0.75, 0.2, 0.15), false)
			var t := can.create_tween()
			t.tween_property(can, "position", from + Vector3(g.rng.randf_range(-1, 1), 0.3, 1.2), 0.25)
			t.tween_property(can, "position:y", 0.12, 0.3).set_ease(Tween.EASE_IN)
			t.tween_callback(func(): Lib.play_at(g, can.position, "metal", 6.0, 1.4))
			t.tween_interval(6.0)
			t.tween_callback(can.queue_free)
		4:                     # a shape at the edge of the lights, gone when you look
			var ghost := Lib.ball(g, at + Vector3(0, 0.2, 0), 0.25, Color(0.55, 0.9, 0.75), true, Vector3(1, 3.0, 1))
			var t := ghost.create_tween()
			t.tween_property(ghost, "scale", Vector3(0.02, 0.02, 0.02), 1.3)
			t.tween_callback(ghost.queue_free)
			Lib.play_at(g, at, "weird", -6.0, 0.8)
