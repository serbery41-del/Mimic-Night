extends RefCounted
# builds the 68 customers: their records and their 3D looks

const Lib := preload("res://lib.gd")
const Rig := preload("res://rig.gd")
const Mesher := preload("res://mesher.gd")
const Data := preload("res://people_data.gd")
const SKINS := [Color(0.96, 0.8, 0.68), Color(0.9, 0.7, 0.55), Color(0.78, 0.56, 0.4), Color(0.62, 0.42, 0.29), Color(0.45, 0.3, 0.21), Color(0.98, 0.86, 0.76)]
const HAIR := [Color(0.08, 0.06, 0.05), Color(0.28, 0.17, 0.09), Color(0.5, 0.32, 0.14), Color(0.85, 0.68, 0.3), Color(0.6, 0.22, 0.1), Color(0.15, 0.12, 0.18)]
const PANTS := [Color(0.18, 0.24, 0.38), Color(0.2, 0.2, 0.22), Color(0.42, 0.34, 0.24), Color(0.3, 0.36, 0.28), Color(0.38, 0.18, 0.2)]
static var list: Array = []

static func all() -> Array:
	if list.is_empty():
		for row in Data.DATA.strip_edges().split("\n"):
			var f := row.split("|")
			list.append({"id": list.size(), "name": f[0], "look": f[1], "born": f[2], "item": f[3], "car": f[4], "job": f[5], "place": f[6], "hello": f[7], "answers": [f[8], f[9], f[10], f[11], f[12]]})
	return list

static func find(name: String):
	for p in all():
		if p.name == name:
			return p
	return null

# facial landmarks, used by the ID photo and by the mimic mistakes
static func face() -> Dictionary:
	return {"head": 1.56, "eyes": [Vector3(-0.078, 1.6, 0.212), Vector3(0.078, 1.6, 0.212)], "mouth": Vector3(0, 1.47, 0.215)}

static func build(p: Dictionary, parent: Node) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + p.id * 7919
	var root := Node3D.new()
	root.set_meta("mk", ["person", p.id, []])
	parent.add_child(root)
	var year := int(p.born.split(" ")[2])
	var skin: Color = SKINS[rng.randi() % SKINS.size()]
	var hair: Color = HAIR[rng.randi() % HAIR.size()]
	if year < 1962:
		hair = Color(0.82, 0.82, 0.86)
	var shirt := Color.from_hsv(fmod(p.id * 0.618034, 1.0), rng.randf_range(0.35, 0.75), rng.randf_range(0.45, 0.85))
	var pants: Color = PANTS[rng.randi() % PANTS.size()]
	var wide := rng.randf_range(0.88, 1.18)
	var accent := Color.from_hsv(rng.randf(), 0.65, 0.75)
	var tint: Array = [[Color(1, 0, 1), skin], [Color(0, 1, 0), shirt], [Color(0, 0, 1), pants], [Color(1, 1, 0), hair], [Color(0, 1, 1), accent]]
	var shape := Vector3(wide, 1.0, 0.45 + wide * 0.55)
	var rig := Rig.new()                          # walks and breathes
	rig.name = "Rig"
	root.add_child(rig)
	var torso := Node3D.new()
	torso.scale = shape
	rig.add_child(torso)
	rig.limbs = Mesher.fill(torso, "kit_body", tint)
	var head := Node3D.new()
	rig.add_child(head)
	Mesher.fill(head, "kit_head", tint)
	var collar: int = rng.randi() % 4
	if collar < 3:
		Mesher.fill(torso, ["kit_tie", "kit_buttons", "kit_badge"][collar], tint)
	var f := face()
	for i in 2:                                  # small ordinary eyes, lids and brows
		var e: Vector3 = f.eyes[i]
		Lib.ball(rig, e, 0.026, Color(0.12, 0.08, 0.1), true, Vector3(1.0, 1.15, 0.5))
		Lib.ball(rig, e + Vector3(0.007, 0.009, 0.014), 0.007, Color.WHITE, true)
		Lib.box(rig, e + Vector3(0, 0.058, -0.004), Vector3(0.078, 0.017, 0.02), hair.darkened(0.3), false)
	Lib.box(rig, f.mouth, Vector3(0.085, 0.017, 0.012), Color(0.45, 0.16, 0.18), false)
	var fem: bool = p.look == "f"
	var style: int = rng.randi() % 4 if fem else (rng.randi() % 4 + 4)
	if p.look == "o":
		style = rng.randi() % 8
	if style == 4 and year > 1975:
		style = 7
	if style != 4:                               # everyone but the bald gets hair or a cap
		Mesher.fill(head, "kit_hair%d" % style, tint)
	if rng.randf() < 0.3:
		Mesher.fill(head, "kit_glasses", tint)
	if not fem and p.look != "o" and rng.randf() < 0.4:
		Mesher.fill(head, "kit_beard", tint)
		Lib.box(rig, f.mouth + Vector3(0, -0.005, 0.045), Vector3(0.085, 0.017, 0.012), Color(0.45, 0.16, 0.18), false)
	var tall := rng.randf_range(0.93, 1.07)
	if year >= 2003:
		tall = 0.9
	root.scale = Vector3(1.0, tall, 1.0)
	root.set_meta("tall", tall)
	return root
