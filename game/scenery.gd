extends Node
# the wide open country around the station, its moving doors and flickering fires

const Lib := preload("res://lib.gd")

const LAKE := Vector3(-68, 0, 70)
const DOCK_END := Vector3(-68, 0, 63)
const CAMP := Vector3(-56, 0, -48)
const MAST := Vector3(8, 0, 84)
const SCOOTER := Vector3(-6.0, 0, 7.4)
const DOORS := [[Vector3(0, 0, 5.0), 2.0, 2.5], [Vector3(-6, 0, 31.0), 3.0, 3.6], [Vector3(-14, 0, 5.0), 1.9, 2.5]]

var g
var leaves: Array = []      # sliding door halves
var flames: Array = []
var beacon: Node3D
var clock := 0.0
var near_t := 0.0
var wanted: Array = []

static func glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.8, 1.0, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.4
	return m

static func flat(g, at: Vector3, size: Vector2, col: Color, y := 0.0) -> void:
	Lib.box(g, Vector3(at.x, y, at.z), Vector3(size.x, 0.03, size.y), col, false)

static func light(g, at: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	g.add_child(l)

static func post(g, at: Vector3, col := Color(1.0, 0.72, 0.38)) -> void:
	Lib.box(g, at + Vector3(0, 2.0, 0), Vector3(0.14, 4.0, 0.14), Color(0.16, 0.17, 0.2))
	Lib.box(g, at + Vector3(0, 4.05, 0), Vector3(0.6, 0.16, 0.6), col, false, true)
	light(g, at + Vector3(0, 3.6, 0), col, 2.0, 10.0)

# many copies of one shape in a single draw call
static func scatter(g, mesh: Mesh, color: Color, list: Array) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.rim_enabled = true
	m.rim = 0.3
	mesh.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	g.add_child(mi)

static func cone(r: float, h: float, sides := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c

# true where nothing should grow
static func busy(p: Vector3) -> bool:
	if p.x > -29.0 and p.z > -19.0 and p.z < 48.0:
		return true
	if absf(p.z - 22.0) < 7.0:
		return true
	for spot in [[LAKE, 17.0], [CAMP, 11.0], [MAST, 9.0], [Vector3(-84, 0, 6), 15.0], [Vector3(-4, 0, -58), 13.0]]:
		if Vector2(p.x - spot[0].x, p.z - spot[0].z).length() < spot[1]:
			return true
	# the trails
	for t in [[Vector2(-24, -10), Vector2(-56, -48)], [Vector2(-24, 34), Vector2(-68, 62)], [Vector2(-6, 45), Vector2(8, 84)], [Vector2(-20, -16), Vector2(-4, -58)]]:
		if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), t[0], t[1]).distance_to(Vector2(p.x, p.z)) < 3.2:
			return true
	return false

func setup(game) -> void:
	g = game
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for x in [-39.5]:      # one ground for the whole county
		Lib.box(g, Vector3(x, -0.575, 15), Vector3(141, 1, 190), Color(0.3, 0.48, 0.36), false)
		Lib.collider(g, Vector3(x, -0.56, 15), Vector3(141, 1, 190))
	for w in [[Vector3(-39.5, 2, -80), Vector3(141, 4, 0.5)], [Vector3(-39.5, 2, 110), Vector3(141, 4, 0.5)], [Vector3(-110, 2, 15), Vector3(0.5, 4, 190)], [Vector3(31, 2, -40.5), Vector3(0.5, 4, 79)], [Vector3(31, 2, 77.5), Vector3(0.5, 4, 65)]]:
		Lib.collider(g, w[0], w[1])
	forest(rng)
	roads(rng)
	lake(rng)
	camp()
	motel()
	graveyard(rng)
	mast()
	dressing(rng)
	doors()

func forest(rng: RandomNumberGenerator) -> void:
	var trunks: Array = []
	var tiers := [[], [], []]
	var rocks: Array = []
	var tufts: Array = []
	var placed := 0
	for i in 2600:
		var p := Vector3(rng.randf_range(-114, 46), 0, rng.randf_range(-84, 114))
		if (p.x > 27.0 and p.z > -3.0 and p.z < 47.0) or busy(p):
			continue
		var s := rng.randf_range(0.8, 1.9)
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
		trunks.append(Transform3D(turn, p + Vector3(0, 0.7 * s, 0)))
		for k in 3:
			tiers[k].append(Transform3D(turn, p + Vector3(0, (1.8 + k * 0.85) * s, 0)))
		if p.x > -108.0 and p.x < 29.0 and p.z > -78.0 and p.z < 108.0:
			Lib.collider(g, p + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.5))
		placed += 1
		if placed >= 620:
			break
	for i in 3200:
		var p := Vector3(rng.randf_range(-108, 29), 0, rng.randf_range(-78, 108))
		if busy(p):
			continue
		if i % 14 == 0:
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.8)), p + Vector3(0, 0.08, 0)))
		else:
			tufts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), p + Vector3(0, 0.12, 0)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.2
	trunk.height = 1.4
	trunk.radial_segments = 6
	scatter(g, trunk, Color(0.3, 0.19, 0.12), trunks)
	for k in 3:
		scatter(g, cone(1.5 - k * 0.35, 1.7), Color(0.08, 0.24 + k * 0.05, 0.2), tiers[k])
	var rock := SphereMesh.new()
	rock.radius = 0.35
	rock.height = 0.45
	rock.radial_segments = 7
	rock.rings = 3
	scatter(g, rock, Color(0.34, 0.36, 0.42), rocks)
	scatter(g, cone(0.14, 0.34, 4), Color(0.2, 0.42, 0.24), tufts)

func trail(a: Vector3, b: Vector3, rng: RandomNumberGenerator) -> void:
	var n := int(a.distance_to(b) / 1.3)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if p.x > -29.0 and p.z > -16.0 and p.z < 46.0:
			continue
		flat(g, p + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), Vector2(1.9, 1.5), Color(0.33, 0.26, 0.2), -0.05 + (i % 2) * 0.006)

func roads(rng: RandomNumberGenerator) -> void:
	flat(g, Vector3(-71, 0, 22), Vector2(78, 8), Color(0.09, 0.09, 0.11), -0.035)
	for i in 19:
		flat(g, Vector3(-34 - i * 4.0, 0, 22), Vector2(2.0, 0.14), Color(0.85, 0.75, 0.25), -0.01)
	for x in [-48.0, -72.0, -96.0]:
		post(g, Vector3(x, 0, 27.6))
	trail(Vector3(-24, 0, -10), CAMP, rng)
	trail(Vector3(-24, 0, 34), Vector3(-68, 0, 61), rng)
	trail(Vector3(-6, 0, 45), MAST, rng)
	trail(Vector3(-20, 0, -16), Vector3(-4, 0, -56), rng)
	for s in [[Vector3(-28, 0, -12), "CAMP PINEWOOD\nGRAVEYARD"], [Vector3(-30, 0, 32), "LAKE STILL WATER"], [Vector3(-10, 0, 47), "RADIO MAST"], [Vector3(-36, 0, 16), "<< SLEEP INN MOTEL"]]:
		Lib.box(g, s[0] + Vector3(0, 0.9, 0), Vector3(0.16, 1.8, 0.16), Color(0.35, 0.22, 0.14))
		Lib.label(g, s[0] + Vector3(0, 2.0, 0), s[1], 0.007, Color(1.0, 0.92, 0.65), 0.0, true)
	for p in [Vector3(-40, 0, -28), Vector3(-44, 0, 47), Vector3(2, 0, 66), Vector3(-14, 0, -37)]:
		post(g, p + Vector3(2.6, 0, 0), Color(0.55, 0.75, 1.0))

func lake(rng: RandomNumberGenerator) -> void:
	var water := CylinderMesh.new()
	water.top_radius = 14.0
	water.bottom_radius = 14.0
	water.height = 0.04
	water.radial_segments = 40
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.07, 0.2, 0.36)
	m.roughness = 0.04
	m.metallic = 0.5
	water.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = water
	mi.position = LAKE + Vector3(0, -0.045, 0)
	g.add_child(mi)
	for i in 26:      # moonlight on the ripples
		var at := LAKE + Vector3(rng.randf_range(-7, 7), -0.015, rng.randf_range(-6, 11))
		if absf(at.x - LAKE.x) > 2.0 or at.z > 66.0:
			Lib.box(g, at, Vector3(rng.randf_range(0.5, 1.8), 0.008, 0.07), Color(0.45, 0.65, 0.9), false, true)
	for i in 46:
		var a := i * TAU / 46.0
		var p := LAKE + Vector3(cos(a), 0, sin(a)) * rng.randf_range(14.0, 15.0)
		if p.distance_to(Vector3(-68, 0, 56)) > 3.0:
			Lib.box(g, p, Vector3(rng.randf_range(0.6, 1.5), rng.randf_range(0.2, 0.6), rng.randf_range(0.6, 1.5)), Color(0.3, 0.32, 0.38), false)
	for i in 14:
		flat(g, Vector3(-68, 0, 55.5 + i * 0.6), Vector2(2.4, 0.5), Color(0.45, 0.3, 0.18), 0.02)
	for x in [-69.3, -66.7]:
		for z in [56.0, 59.5, 63.4]:
			Lib.box(g, Vector3(x, 0.3, z), Vector3(0.2, 0.9, 0.2), Color(0.3, 0.2, 0.12))
	Lib.collider(g, LAKE + Vector3(0, 1, 2.0), Vector3(17, 2, 14))          # you cannot swim
	Lib.collider(g, DOCK_END + Vector3(0, 1, 0.9), Vector3(3, 2, 0.3))
	Lib.label(g, Vector3(-65.8, 1.6, 55.5), "FISHING\n$ PAID PER FISH", 0.0035, Color(0.6, 0.9, 1.0), 0.0, true)
	post(g, Vector3(-71.5, 0, 54.5))

func camp() -> void:
	for t in [[Vector3(-4, 0, -2), Color(0.85, 0.35, 0.2)], [Vector3(4, 0, -3), Color(0.2, 0.5, 0.75)], [Vector3(0, 0, -5.5), Color(0.8, 0.7, 0.25)]]:
		var tent := MeshInstance3D.new()
		var mesh := cone(2.0, 2.2, 4)
		var m := StandardMaterial3D.new()
		m.albedo_color = t[1]
		mesh.material = m
		tent.mesh = mesh
		tent.position = CAMP + t[0] + Vector3(0, 1.05, 0)
		tent.rotation.y = PI / 4
		g.add_child(tent)
		Lib.collider(g, CAMP + t[0] + Vector3(0, 0.8, 0), Vector3(2.2, 1.6, 2.2))
		Lib.box(g, CAMP + t[0] + Vector3(0, 0.55, 1.42), Vector3(0.7, 1.0, 0.05), Color(0.06, 0.05, 0.07), false)
	for i in 10:
		Lib.box(g, CAMP + Vector3(cos(i * TAU / 10) * 0.8, 0.1, sin(i * TAU / 10) * 0.8), Vector3(0.34, 0.24, 0.34), Color(0.4, 0.4, 0.45), false)
	for s in [-1.0, 1.0]:
		Lib.box(g, CAMP + Vector3(s * 2.2, 0.25, 0.4), Vector3(0.5, 0.45, 2.0), Color(0.42, 0.27, 0.16))
	for i in 5:
		var f := Lib.ball(g, CAMP + Vector3(sin(i * 2.4) * 0.22, 0.35 + i * 0.08, cos(i * 2.4) * 0.22), 0.26 - i * 0.03, Color(1.0, 0.35 + i * 0.13, 0.08), true, Vector3(0.8, 1.5, 0.8))
		flames.append(f)
	light(g, CAMP + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.2), 3.0, 14.0)
	Lib.label(g, CAMP + Vector3(0, 2.8, 0), "SIT BY THE FIRE", 0.006, Color(1.0, 0.75, 0.4), 0.0, true)

func motel() -> void:
	var at := Vector3(-84, 0, 6)
	Lib.box(g, at + Vector3(-3, 2.0, 0), Vector3(5, 4.0, 22), Color(0.66, 0.45, 0.45))
	Lib.box(g, at + Vector3(-2.7, 4.15, 0), Vector3(6.2, 0.3, 23), Color(0.3, 0.14, 0.18), false)
	for i in 5:
		var z := -8.5 + i * 4.2
		Lib.box(g, at + Vector3(-0.45, 1.1, z), Vector3(0.1, 2.2, 1.1), Color(0.2, 0.45, 0.5), false)
		Lib.box(g, at + Vector3(-0.45, 1.6, z + 1.6), Vector3(0.1, 0.9, 1.1), Color(1.0, 0.8, 0.4) if i % 2 == 0 else Color(0.14, 0.16, 0.26), false, i % 2 == 0)
		Lib.label(g, at + Vector3(-0.37, 2.5, z), str(i + 1), 0.006, Color.WHITE, PI / 2)
	Lib.box(g, at + Vector3(5, 2.6, 11.5), Vector3(0.2, 5.2, 0.2), Color(0.2, 0.2, 0.25))
	Lib.box(g, at + Vector3(5, 5.2, 11.5), Vector3(0.3, 1.6, 3.6), Color(0.08, 0.05, 0.12), false)
	Lib.label(g, at + Vector3(5.2, 5.2, 11.5), "SLEEP INN\nVACANCY?", 0.012, Color(1.0, 0.35, 0.7), PI / 2)
	Lib.model("car", g, at + Vector3(4.5, 0, -5.5), PI / 2)
	Lib.collider(g, at + Vector3(4.5, 0.7, -5.5), Vector3(3.4, 1.4, 1.9))
	for z in [-6.0, 6.0]:
		light(g, at + Vector3(1.5, 3.0, z), Color(1.0, 0.6, 0.75), 1.8, 10.0)

func graveyard(rng: RandomNumberGenerator) -> void:
	var at := Vector3(-4, 0, -60)
	for ix in 5:
		for iz in 3:
			var p := at + Vector3(-6 + ix * 3.0 + rng.randf_range(-0.3, 0.3), 0, -3 + iz * 3.0)
			Lib.box(g, p + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.22), Color(0.45, 0.48, 0.55))
			if (ix + iz) % 3 == 0:
				Lib.box(g, p + Vector3(0, 1.2, 0), Vector3(0.18, 0.55, 0.14), Color(0.45, 0.48, 0.55), false)
				Lib.box(g, p + Vector3(0, 1.28, 0), Vector3(0.55, 0.14, 0.14), Color(0.45, 0.48, 0.55), false)
	for i in 21:
		for z in [-6.0, 6.5]:
			if z < 0.0 or absf(i - 10.0) > 2.0:
				Lib.box(g, at + Vector3(-10 + i, 0.6, z), Vector3(0.1, 1.2, 0.1), Color(0.1, 0.1, 0.13), false)
	Lib.label(g, at + Vector3(0, 2.2, 7.0), "REST STOP\n(FINAL)", 0.008, Color(0.6, 1.0, 0.75), 0.0, true)
	light(g, at + Vector3(0, 3.0, 0), Color(0.4, 1.0, 0.65), 1.6, 13.0)

func mast() -> void:
	for i in 9:
		var w := 2.4 - i * 0.22
		var y := 1.0 + i * 2.0
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				Lib.box(g, MAST + Vector3(sx * w * 0.5, y, sz * w * 0.5 - 2.5), Vector3(0.14, 2.05, 0.14), Color(0.8, 0.2, 0.18) if i % 2 else Color(0.85, 0.85, 0.88), false)
		Lib.box(g, MAST + Vector3(0, y + 1.0, -2.5), Vector3(w, 0.08, w), Color(0.4, 0.4, 0.45), false)
	Lib.collider(g, MAST + Vector3(0, 1.5, -2.5), Vector3(2.6, 3.0, 2.6))
	Lib.box(g, MAST + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 0.7), Color(0.25, 0.3, 0.38))
	Lib.box(g, MAST + Vector3(-0.25, 0.85, -0.37), Vector3(0.45, 0.3, 0.02), Color(0.3, 1.0, 0.5), false, true)
	beacon = Lib.ball(g, MAST + Vector3(0, 19.4, -2.5), 0.45, Color(1.0, 0.1, 0.1), true)
	light(g, MAST + Vector3(0, 2.5, -1), Color(0.7, 0.8, 1.0), 1.6, 9.0)

# hedges, flowers, lamps, parking, signs: the lived-in bits around the station
func dressing(rng: RandomNumberGenerator) -> void:
	var stone := Color(0.42, 0.42, 0.46)
	flat(g, Vector3(-7, 0, 6.6), Vector2(30, 2.4), stone, -0.028)
	flat(g, Vector3(-6, 0, 29.3), Vector2(22, 2.4), stone, -0.028)
	flat(g, Vector3(-18, 0, 13), Vector2(9, 7), Color(0.14, 0.14, 0.17), -0.03)
	for i in 4:
		flat(g, Vector3(-21.5 + i * 2.3, 0, 13), Vector2(0.12, 4.5), Color(0.9, 0.9, 0.85), -0.008)
	for v in [Vector3(12, 0, 37), Vector3(-25, 0, 39)]:
		flat(g, v, Vector2(9, 12), Color(0.12, 0.3, 0.17), -0.03)
		for i in 30:
			Lib.ball(g, v + Vector3(rng.randf_range(-4, 4), 0.15, rng.randf_range(-5.5, 5.5)), rng.randf_range(0.2, 0.42), [Color(0.12, 0.4, 0.22), Color(0.16, 0.45, 0.2), Color(0.8, 0.35, 0.5), Color(0.95, 0.8, 0.3)][rng.randi() % 4])
	for x in [-23.0, -12.0, 11.0]:
		post(g, Vector3(x, 0, 16.0), Color(0.55, 0.75, 1.0))
	for at in [Vector3(11, 0, 34), Vector3(14, 0, 39)]:
		Lib.box(g, at + Vector3(0, 0.75, 0), Vector3(1.8, 0.1, 0.9), Color(0.55, 0.36, 0.2))
		for s in [-1, 1]:
			Lib.box(g, at + Vector3(0, 0.45, s * 0.75), Vector3(1.8, 0.08, 0.3), Color(0.55, 0.36, 0.2), false)
		Lib.box(g, at + Vector3(0, 1.7, 0), Vector3(0.08, 1.9, 0.08), Color(0.3, 0.3, 0.35), false)
		Lib.box(g, at + Vector3(0, 2.7, 0), Vector3(2.0, 0.14, 2.0), Color(0.85, 0.2, 0.2), false)
	Lib.label(g, Vector3(0, 4.3, 5.3), "LAST STOP GAS", 0.022, Color(1.0, 0.35, 0.3))
	Lib.label(g, Vector3(-14, 4.2, 5.3), "DINER  24H", 0.018, Color(0.35, 0.95, 1.0))
	Lib.box(g, Vector3(14, 4.2, 30), Vector3(6.4, 2.8, 0.2), Color(0.95, 0.85, 0.6), false)
	Lib.label(g, Vector3(14, 4.2, 29.86), "ARE YOU SURE\nTHAT'S YOU?", 0.012, Color(0.6, 0.05, 0.1), PI)
	Lib.label(g, Vector3(14, 4.2, 30.14), "LAST STOP GAS\nOPEN ALL NIGHT", 0.012, Color(0.1, 0.1, 0.3))
	for s in [-2.6, 2.6]:
		Lib.box(g, Vector3(14 + s, 1.4, 30), Vector3(0.2, 2.8, 0.2), Color(0.2, 0.2, 0.2))
	# the scooter's parking sign
	Lib.label(g, SCOOTER + Vector3(0, 1.55, 0), "[V] SCOOTER (outside)", 0.0035, Color(0.6, 1.0, 0.7), 0.0, true)
	for z in [-0.55, 0.55]:
		Lib.ball(g, SCOOTER + Vector3(z, 0.24, 0), 0.24, Color(0.08, 0.08, 0.1), false, Vector3(1, 1, 0.45))
	Lib.box(g, SCOOTER + Vector3(0, 0.4, 0), Vector3(0.9, 0.16, 0.34), Color(0.85, 0.15, 0.2), false)
	Lib.box(g, SCOOTER + Vector3(-0.2, 0.62, 0), Vector3(0.45, 0.14, 0.3), Color(0.1, 0.1, 0.12), false)
	Lib.box(g, SCOOTER + Vector3(0.48, 0.75, 0), Vector3(0.1, 0.75, 0.14), Color(0.85, 0.15, 0.2), false)
	Lib.box(g, SCOOTER + Vector3(0.48, 1.14, 0), Vector3(0.08, 0.08, 0.7), Color(0.6, 0.62, 0.68), false)

func doors() -> void:
	var m := glass()
	for d in DOORS:
		for s in [-1.0, 1.0]:
			var leaf := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(d[1] * 0.5, d[2], 0.05)
			box.material = m
			leaf.mesh = box
			leaf.position = d[0] + Vector3(s * d[1] * 0.25, d[2] * 0.5, 0)
			g.add_child(leaf)
			Lib.box(leaf, Vector3(-s * d[1] * 0.22, 0, 0.04), Vector3(0.05, 0.5, 0.03), Color(0.8, 0.82, 0.88), false)
			leaves.append([leaf, d[0].x + s * d[1] * 0.25, s * d[1] * 0.46, d[0]])

func _process(delta: float) -> void:
	clock += delta
	if beacon:
		beacon.visible = fmod(clock, 1.6) < 0.8
	for i in flames.size():
		flames[i].scale = Vector3(0.8, 1.5, 0.8) * (1.0 + sin(clock * (9.0 + i * 2.3) + i) * 0.18)
	if not g.player:
		return
	near_t -= delta
	if near_t <= 0.0 or wanted.size() != leaves.size():
		near_t = 0.15
		var around: Array = [g.player.position]
		for c in g.get_children():       # doors open for anyone walking up, friend or not
			if c is Node3D and not c.has_meta("static") and c.visible and (c is CharacterBody3D or c.has_node("Rig")):
				around.append(c.position)
		wanted = leaves.map(func(l): return around.any(func(p): return Vector2(p.x - l[3].x, p.z - l[3].z).length() < 2.3))
	for i in leaves.size():
		var l: Array = leaves[i]
		l[0].position.x = move_toward(l[0].position.x, l[1] + (l[2] if wanted[i] else 0.0), delta * 3.5)
