extends RefCounted
# the market, diner, warehouse, restrooms, forecourt, the road and the houses

const Lib := preload("res://lib.gd")
const Batch := preload("res://batch.gd")
const WALL := Color(0.62, 0.55, 0.45)
const TRIM := Color(0.6, 0.15, 0.15)
const WOOD := Color(0.42, 0.27, 0.18)
const METAL := Color(0.45, 0.47, 0.52)
const DARK := Color(0.14, 0.14, 0.18)
const GOODS := [Color(0.85, 0.2, 0.2), Color(0.95, 0.7, 0.15), Color(0.2, 0.55, 0.85), Color(0.3, 0.7, 0.35), Color(0.75, 0.35, 0.75), Color(0.95, 0.5, 0.15), Color(0.9, 0.88, 0.8)]
# house index -> front door position and which way it faces (+1 = towards +z)
const HOUSES := [[Vector3(70, 0, 13), 1.0, "THORNTON"], [Vector3(115, 0, 31), -1.0, "KOWALSKI"], [Vector3(160, 0, 13), 1.0, "HADDAD"], [Vector3(205, 0, 31), -1.0, "MAREK"], [Vector3(250, 0, 13), 1.0, "QUINN"]]

static func solid(g: Node3D, b: Batch, pos: Vector3, size: Vector3, color: Color) -> void:
	b.box(pos, size, color)
	Lib.collider(g, pos, size)

static func shelf(g: Node3D, _b: Batch, center: Vector3, length: float, _rng: RandomNumberGenerator) -> void:
	Lib.collider(g, center + Vector3(0, 0.9, 0), Vector3(length, 1.8, 0.8))
	for x in [-0.25, 0.25]:
		for side in [-1.0, 1.0]:
			var n := Lib.model("store_shelf", g, center + Vector3(x * length, 0, side * 0.24), 0.0 if side > 0 else PI)
			n.scale.x = length * 0.5 / 1.9

static func build(g: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	market(g, rng)
	back_rooms(g, rng)
	forecourt(g, rng)
	road(g, rng)

static func market(g: Node3D, rng: RandomNumberGenerator) -> void:
	var b := Batch.new()
	var glow := Batch.new()
	for ix in 7:
		for iz in 5:
			b.box(Vector3(-20 + ix * 2, 0.0, -4 + iz * 2), Vector3(2, 0.04, 2), Color(0.55, 0.28, 0.25) if (ix + iz) % 2 else Color(0.75, 0.7, 0.62))
	b.box(Vector3(-14, 3.3, 0), Vector3(14.0, 0.2, 10.4), Color(0.2, 0.19, 0.24))
	solid(g, b, Vector3(-21, 1.6, 0), Vector3(0.25, 3.2, 10.2), WALL)
	for seg in [[-19.0, 4.0], [-9.9, 5.8]]:            # north wall, doorway x -15..-12.8
		solid(g, b, Vector3(seg[0], 1.6, -5), Vector3(seg[1], 3.2, 0.25), WALL)
	solid(g, b, Vector3(-15.9, 1.6, -5), Vector3(2.2, 3.2, 0.25), WALL)
	b.box(Vector3(-13.9, 2.9, -5), Vector3(1.9, 0.6, 0.25), WALL)
	for seg in [[-18.0, 6.0], [-10.1, 6.2]]:           # front windows, door at x -14
		b.box(Vector3(seg[0], 0.5, 5), Vector3(seg[1], 1.0, 0.25), WALL)
		b.box(Vector3(seg[0], 2.9, 5), Vector3(seg[1], 0.6, 0.25), TRIM)
		Lib.collider(g, Vector3(seg[0], 1.6, 5), Vector3(seg[1], 3.2, 0.25))
		for k in 3:
			b.box(Vector3(seg[0] - seg[1] * 0.5 + k * seg[1] * 0.5, 1.8, 5), Vector3(0.2, 1.7, 0.3), DARK)
	b.box(Vector3(-14, 2.9, 5), Vector3(2.0, 0.6, 0.25), TRIM)
	Lib.label(g, Vector3(-14, 3.0, 5.16), "PANTRY + DINER", 0.008, Color(1.0, 0.75, 0.3))
	Lib.label(g, Vector3(-7.14, 2.75, 2.5), "DINER", 0.006, Color(1.0, 0.75, 0.3), -PI / 2)
	shelf(g, b, Vector3(-10.8, 0, -2.0), 4.0, rng)
	shelf(g, b, Vector3(-10.8, 0, 0.6), 4.0, rng)
	Lib.label(g, Vector3(-10.8, 2.25, -2.0), "SNACKS", 0.005, Color(0.6, 0.9, 1.0), 0, true).no_depth_test = false
	Lib.label(g, Vector3(-10.8, 2.25, 0.6), "GROCERY", 0.005, Color(0.6, 0.9, 1.0), 0, true).no_depth_test = false
	for x in [-11.6, -10.2, -8.8]:
		Lib.model("drink_fridge", g, Vector3(x, 0, -4.5), 0.0)
		Lib.collider(g, Vector3(x, 1.1, -4.5), Vector3(1.3, 2.2, 0.8))
	# magazine rack by the door to the shop
	solid(g, b, Vector3(-7.45, 0.7, -0.6), Vector3(0.45, 1.4, 2.6), WOOD)
	for i in 10:
		for j in 3:
			b.box(Vector3(-7.7, 0.35 + j * 0.42, -1.75 + i * 0.26), Vector3(0.05, 0.34, 0.22), GOODS[rng.randi() % GOODS.size()])
	# diner: booths, bar, grill and jukebox
	for z in [-3.2, 0.1, 3.4]:
		Lib.model("diner_booth", g, Vector3(-19.7, 0, z), PI / 2)
		Lib.collider(g, Vector3(-19.7, 0.75, z), Vector3(1.6, 0.08, 0.8))
		for side in [-1.0, 1.0]:
			Lib.collider(g, Vector3(-19.7, 0.3, z + side * 0.85), Vector3(1.7, 0.6, 0.45))
	solid(g, b, Vector3(-16.6, 0.52, -2.2), Vector3(0.7, 1.04, 3.0), WOOD)
	b.box(Vector3(-16.6, 1.08, -2.2), Vector3(0.85, 0.08, 3.1), Color(0.85, 0.77, 0.6))
	for z in [-3.2, -2.2, -1.2]:
		b.box(Vector3(-15.8, 0.4, z), Vector3(0.12, 0.8, 0.12), METAL)
		b.box(Vector3(-15.8, 0.82, z), Vector3(0.42, 0.12, 0.42), TRIM)
	Lib.model("coffee", g, Vector3(-16.6, 1.12, -1.2), -PI / 2, 0.7)
	solid(g, b, Vector3(-18.0, 0.5, -4.5), Vector3(1.4, 1.0, 0.8), METAL)     # grill
	b.box(Vector3(-18.0, 1.02, -4.5), Vector3(1.25, 0.05, 0.65), DARK)
	for i in 3:
		b.box(Vector3(-18.35 + i * 0.35, 1.07, -4.5), Vector3(0.22, 0.06, 0.22), Color(0.45, 0.2, 0.15))
	solid(g, b, Vector3(-16.3, 0.9, 4.45), Vector3(1.0, 1.8, 0.6), Color(0.35, 0.12, 0.35))   # jukebox
	for i in 5:
		glow.box(Vector3(-16.3, 0.6 + i * 0.24, 4.13), Vector3(0.7, 0.07, 0.02), GOODS[i])
	Lib.label(g, Vector3(-19, 2.4, -4.86), "EAT AT MOE'S", 0.008, Color(1.0, 0.45, 0.5))
	for i in 8:
		var x := -20.0 + i * 1.6
		b.box(Vector3(x, 2.2, -4.86), Vector3(0.6, 0.8, 0.03), GOODS[(i * 3) % GOODS.size()]) if i > 1 and i < 4 else null
	b.commit(g)
	glow.commit(g, true)

static func back_rooms(g: Node3D, rng: RandomNumberGenerator) -> void:
	var b := Batch.new()
	for ix in 7:
		for iz in 4:
			b.box(Vector3(-20 + ix * 2, 0.0, -12 + iz * 2), Vector3(2, 0.035, 2), Color(0.36, 0.36, 0.38) if (ix + iz) % 2 else Color(0.33, 0.33, 0.35))
	b.box(Vector3(-14, 3.3, -9), Vector3(14.0, 0.2, 8.0), Color(0.16, 0.16, 0.2))
	solid(g, b, Vector3(-21, 1.6, -9), Vector3(0.25, 3.2, 8), WALL)
	solid(g, b, Vector3(-14, 1.6, -13), Vector3(14.2, 3.2, 0.25), WALL)
	solid(g, b, Vector3(-7, 1.6, -9), Vector3(0.25, 3.2, 8), WALL)
	# warehouse racks full of boxes
	for x in [-9.0, -11.6]:
		Lib.collider(g, Vector3(x, 1.0, -12.3), Vector3(2.4, 2.0, 0.9))
		for level in 3:
			b.box(Vector3(x, 0.06 + level * 0.75, -12.4), Vector3(2.4, 0.08, 0.9), Color(0.85, 0.45, 0.1))
			for k in 4:
				if rng.randf() < 0.8:
					var h := rng.randf_range(0.3, 0.55)
					b.box(Vector3(x - 0.85 + k * 0.57, 0.1 + level * 0.75 + h * 0.5, -12.4), Vector3(0.48, h, 0.6), Color(0.62, 0.45, 0.28).darkened(rng.randf() * 0.25))
		for sx in [-1.2, 1.2]:
			b.box(Vector3(x + sx, 1.1, -12.0), Vector3(0.08, 2.2, 0.08), METAL)
	for p in [Vector3(-7.8, 0, -6.0), Vector3(-7.8, 0, -7.1), Vector3(-15.2, 0, -12.2)]:
		solid(g, b, p + Vector3(0, 0.1, 0), Vector3(1.0, 0.2, 0.9), WOOD)
		solid(g, b, p + Vector3(0, 0.55, 0), Vector3(0.85, 0.7, 0.75), Color(0.6, 0.44, 0.26))
		b.box(p + Vector3(0, 0.92, 0), Vector3(0.87, 0.04, 0.14), Color(0.8, 0.7, 0.4))
	# restrooms in the west corner
	solid(g, b, Vector3(-16, 1.6, -11), Vector3(0.2, 3.2, 4.0), Color(0.55, 0.68, 0.68))
	Lib.label(g, Vector3(-15.86, 2.2, -10.4), "RESTROOM", 0.006, Color(0.6, 0.9, 1.0), PI / 2)
	for z in [-12.0, -10.4]:
		b.box(Vector3(-20.4, 0.3, z), Vector3(0.5, 0.45, 0.5), Color(0.92, 0.94, 0.95))
		b.box(Vector3(-20.75, 0.75, z), Vector3(0.2, 0.6, 0.6), Color(0.92, 0.94, 0.95))
		b.box(Vector3(-20.0, 1.0, z + 0.75), Vector3(1.8, 1.8, 0.07), Color(0.3, 0.5, 0.55))
	for z in [-8.2, -6.8]:
		b.box(Vector3(-20.6, 0.85, z), Vector3(0.55, 0.16, 0.7), Color(0.92, 0.94, 0.95))
		b.box(Vector3(-20.85, 1.7, z), Vector3(0.04, 0.9, 0.75), Color(0.5, 0.65, 0.8))
	b.commit(g)

static func forecourt(g: Node3D, rng: RandomNumberGenerator) -> void:
	var b := Batch.new()
	var glow := Batch.new()
	for x in [-2.6, 2.6]:                                   # pump islands and lane paint
		b.box(Vector3(x, 0.08, 12), Vector3(1.8, 0.16, 2.8), Color(0.6, 0.6, 0.62))
		for z in [10.4, 13.6]:
			b.box(Vector3(x, 0.45, z), Vector3(0.16, 0.9, 0.16), Color(0.95, 0.75, 0.1))
	for x in [-8.0, -5.3, 5.3, 8.0]:
		b.box(Vector3(x, -0.035, 13), Vector3(0.12, 0.02, 5.0), Color(0.85, 0.8, 0.3))
	solid(g, b, Vector3(7.8, 0.6, 7.6), Vector3(0.5, 1.2, 0.5), Color(0.2, 0.35, 0.75))        # air pump
	glow.box(Vector3(7.8, 1.0, 7.87), Vector3(0.26, 0.18, 0.02), Color(0.5, 0.9, 0.6))
	Lib.label(g, Vector3(7.8, 1.5, 7.6), "AIR", 0.006, Color.WHITE, 0, true).no_depth_test = false
	solid(g, b, Vector3(-4.4, 0.6, 5.75), Vector3(1.8, 1.2, 0.8), Color(0.85, 0.9, 0.95))      # ice chest
	Lib.label(g, Vector3(-4.4, 0.8, 6.17), "ICE", 0.009, Color(0.2, 0.4, 0.9))
	solid(g, b, Vector3(3.2, 1.0, 5.6), Vector3(1.0, 2.0, 0.7), Color(0.75, 0.12, 0.12))        # vending
	glow.box(Vector3(3.05, 1.2, 5.96), Vector3(0.55, 1.2, 0.02), Color(0.35, 0.55, 0.75))
	for i in 12:
		glow.box(Vector3(2.88 + (i % 3) * 0.17, 0.75 + (i / 3) * 0.3, 5.98), Vector3(0.1, 0.18, 0.02), GOODS[(i * 5) % GOODS.size()])
	solid(g, b, Vector3(5.2, 0.7, 5.6), Vector3(1.4, 1.4, 0.7), METAL)                          # propane cage
	for i in 4:
		b.box(Vector3(4.7 + i * 0.33, 0.6, 5.98), Vector3(0.24, 0.7, 0.1), Color(0.9, 0.9, 0.9))
	for p in [Vector3(-6.5, 0, 9), Vector3(-12, 0, 11)]:                                          # picnic tables
		solid(g, b, p + Vector3(0, 0.75, 0), Vector3(2.0, 0.1, 0.9), WOOD)
		for s in [-0.75, 0.75]:
			b.box(p + Vector3(0, 0.45, s), Vector3(2.0, 0.08, 0.35), WOOD)
			b.box(p + Vector3(s, 0.36, 0), Vector3(0.1, 0.7, 0.6), DARK)
	for i in 4:                                                                                     # tyre stacks
		for j in 3 - i % 2:
			b.box(Vector3(15.5 + i * 0.95, 0.18 + j * 0.34, 2.0), Vector3(0.8, 0.3, 0.8), Color(0.08, 0.08, 0.09))
	# garage bay
	for x in [14.0, 20.0]:
		solid(g, b, Vector3(x, 1.5, -2), Vector3(0.25, 3.0, 6.0), Color(0.45, 0.45, 0.5))
	solid(g, b, Vector3(17, 1.5, -5), Vector3(6.2, 3.0, 0.25), Color(0.45, 0.45, 0.5))
	b.box(Vector3(17, 3.1, -2), Vector3(6.4, 0.2, 6.2), TRIM)
	Lib.label(g, Vector3(17, 3.1, 1.14), "REPAIRS", 0.009, Color.WHITE)
	solid(g, b, Vector3(19.4, 0.5, -3.0), Vector3(0.8, 1.0, 2.2), TRIM)
	for i in 6:
		b.box(Vector3(15.0 + i * 0.5, 1.8, -4.82), Vector3(0.08, 0.6, 0.05), METAL)
	Lib.model("car", g, Vector3(16.5, 0, -1.8), 0.0)
	Lib.collider(g, Vector3(16.5, 0.7, -1.8), Vector3(1.9, 1.4, 3.4))
	for p in [Vector3(-23, 0, 8), Vector3(-25, 0, 8)]:
		Lib.model("car", g, p, 0.15)
		Lib.collider(g, p + Vector3(0, 0.7, 0), Vector3(1.9, 1.4, 3.4))
	solid(g, b, Vector3(-24, 2.6, -6), Vector3(3, 2, 3), METAL)                                    # water tower
	for x in [-25.2, -22.8]:
		for z in [-7.2, -4.8]:
			b.box(Vector3(x, 0.8, z), Vector3(0.18, 1.7, 0.18), DARK)
	for x in [-9.0, 6.0]:                                                                           # bins
		solid(g, b, Vector3(x, 0.5, 6.0), Vector3(0.55, 1.0, 0.55), Color(0.2, 0.4, 0.3))
	b.commit(g)
	glow.commit(g, true)

static func road(g: Node3D, rng: RandomNumberGenerator) -> void:
	var x0 := 8.0
	while x0 < 280.0:
		var b := Batch.new()
		var glow := Batch.new()
		b.box(Vector3(x0 + 12, -0.03, 22), Vector3(24, 0.04, 8), Color(0.09, 0.09, 0.11))
		for i in 6:
			b.box(Vector3(x0 + 2 + i * 4.0, -0.004, 22), Vector3(2.0, 0.01, 0.14), Color(0.85, 0.75, 0.25))
		for i in 3:
			var x := x0 + 4 + i * 8.0
			for z in [17.4, 26.6]:
				b.box(Vector3(x, 0.45, z), Vector3(0.12, 0.9, 0.12), Color(0.8, 0.8, 0.8))
				glow.box(Vector3(x, 0.82, z), Vector3(0.14, 0.14, 0.14), Color(1.0, 0.5, 0.2))
		b.commit(g)
		glow.commit(g, true)
		x0 += 24.0
	var ground := Batch.new()
	for i in 13:
		ground.box(Vector3(35 + i * 20, -0.57, 22), Vector3(20, 1, 48), Color(0.23, 0.18, 0.16))
	ground.commit(g)
	for w in [[Vector3(157, 2, -1), Vector3(254, 4, 0.5)], [Vector3(157, 2, 45), Vector3(254, 4, 0.5)], [Vector3(284, 2, 22), Vector3(0.5, 4, 46)]]:
		Lib.collider(g, w[0], w[1])
	Lib.collider(g, Vector3(157, -0.55, 22), Vector3(256, 1, 46))
	for i in 36:
		var p := Vector3(rng.randf_range(34, 278), 0, rng.randf_range(0, 6) if i % 2 else rng.randf_range(38, 44))
		Lib.model("cactus", g, p, rng.randf() * TAU, rng.randf_range(0.8, 1.6))
	Lib.label(g, Vector3(33, 2.0, 17.0), "HOMES >>\nDEAD PINE ROAD", 0.01, Color(0.7, 1.0, 0.7), -PI / 2)
	var cols := [Color(0.5, 0.62, 0.5), Color(0.55, 0.4, 0.33), Color(0.5, 0.55, 0.7), Color(0.6, 0.5, 0.3), Color(0.4, 0.28, 0.5)]
	for i in HOUSES.size():
		var door: Vector3 = HOUSES[i][0]
		var f: float = HOUSES[i][1]
		var b := Batch.new()
		var glow := Batch.new()
		solid(g, b, door + Vector3(0, 1.5, -f * 2.6), Vector3(7, 3.0, 5.0), cols[i])
		for k in 4:
			b.box(door + Vector3(0, 3.15 + k * 0.3, -f * 2.6), Vector3(7.6 - k * 1.7, 0.3, 5.6), Color(0.3, 0.12, 0.12))
		b.box(door + Vector3(0, 1.05, -f * 0.05), Vector3(1.0, 2.1, 0.1), Color(0.3, 0.18, 0.1))
		glow.box(door + Vector3(0.35, 1.0, f * 0.02), Vector3(0.08, 0.08, 0.04), Color(1.0, 0.85, 0.3))
		for x in [-2.2, 2.2]:
			glow.box(door + Vector3(x, 1.5, -f * 0.08), Vector3(1.1, 0.9, 0.05), Color(0.95, 0.75, 0.35))
			b.box(door + Vector3(x, 1.5, -f * 0.04), Vector3(0.08, 0.9, 0.05), DARK)
		b.box(door + Vector3(0, 2.5, f * 0.6), Vector3(2.4, 0.1, 1.4), Color(0.3, 0.12, 0.12))
		solid(g, b, door + Vector3(2.0, 0.55, f * 3.2), Vector3(0.35, 1.1, 0.35), DARK)
		for k in 8:
			b.box(door + Vector3(-4.0 + k * 0.4, 0.4, f * 3.5), Vector3(0.1, 0.8, 0.08), Color(0.8, 0.8, 0.75))
		b.commit(g)
		glow.commit(g, true)
		Lib.label(g, door + Vector3(0, 2.8, f * 0.2), HOUSES[i][2], 0.008, Color(1.0, 0.9, 0.7), 0.0 if f > 0 else PI)
		var l := OmniLight3D.new()
		l.position = door + Vector3(0, 2.3, f * 1.2)
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 1.6
		l.omni_range = 9.0
		g.add_child(l)
