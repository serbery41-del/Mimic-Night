extends RefCounted
# how your night clerk looks: [coat, skin, boots, hat, face]

const Lib := preload("res://lib.gd")

const COATS := [["Classic yellow", "fab314"], ["Cherry red", "d62b36"], ["Ocean blue", "1f77d0"], ["Forest green", "2f9e55"], ["Bubblegum", "f25ca2"], ["Grape", "7a47c9"], ["Pumpkin", "f26a0f"], ["Midnight", "23263a"], ["Snow", "e8ebf2"], ["Mint", "4fd6b8"], ["SOLID GOLD", "ffd34a"]]
const SKINS := [["Peach", "edb891"], ["Porcelain", "f7d9c4"], ["Tan", "c98e62"], ["Brown", "96603f"], ["Deep", "5e3a28"], ["Alien green", "7fce6a"], ["Ghost blue", "a9c4f0"]]
const BOOTS := [["Moss", "294d2e"], ["Black", "17171c"], ["Red", "b3242c"], ["White", "e6e6e6"], ["Blue", "24509c"], ["Pink", "e861a8"]]
const LOOKS := [["Raincoat", "clerk_a"], ["Survivor", "clerk_c"]]
const HATS := ["No hat", "Beanie", "Cap", "Cowboy", "Party hat", "Cat ears", "Halo", "Top hat", "Devil horns", "CROWN"]
const FACES := ["Plain", "Round glasses", "Shades", "Mustache", "Clown nose", "Mask"]
const PARTS := [["COAT", COATS], ["SKIN", SKINS], ["BOOTS", BOOTS], ["HAT", HATS], ["FACE", FACES], ["WHO", LOOKS]]
const DEFAULT := [0, 0, 0, 0, 0, 0]

static func clean(skin, gold := true) -> Array:
	var out := DEFAULT.duplicate()
	if skin is Array and skin.size() in [5, 6]:      # 5: saved before there were two clerks
		for i in skin.size():
			if skin[i] is int:
				out[i] = posmod(skin[i], PARTS[i][1].size())
	if not gold:
		if out[0] == COATS.size() - 1:
			out[0] = 0
		if out[3] == HATS.size() - 1:
			out[3] = 0
	return out

static func build(parent: Node, skin: Array, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	skin = clean(skin)
	var coat := Color(COATS[skin[0]][1])
	var face := Color(SKINS[skin[1]][1])
	var boots := Color(BOOTS[skin[2]][1])
	var tint: Array = [[Color("fab314"), coat], [Color("e08c0d"), coat.darkened(0.15)], [Color("edb891"), face], [Color("ddab87"), face.darkened(0.08)], [Color("294d2e"), boots]]
	var n := Lib.model(LOOKS[skin[5]][1], parent, pos, yaw, 1.0, tint)
	var hat := Node3D.new()
	n.add_child(hat)
	hat.scale = Vector3.ONE * 0.62
	hat.position = Vector3(0, 0.73, 0)
	var extra := Node3D.new()
	extra.scale = Vector3.ONE * 0.57
	extra.position = Vector3(0, 0.85, -0.016)
	n.add_child(extra)
	var dark := Color(0.1, 0.1, 0.13)
	var red := Color(0.85, 0.15, 0.2)
	var gold := Color(1.0, 0.8, 0.2)
	match skin[3]:
		1:
			Lib.ball(hat, Vector3(0, 1.69, 0), 0.27, red, false, Vector3(1.05, 0.72, 1.05))
			Lib.ball(hat, Vector3(0, 1.93, 0), 0.08, Color.WHITE)
		2:
			Lib.ball(hat, Vector3(0, 1.71, 0), 0.26, Color(0.15, 0.4, 0.8), false, Vector3(1.05, 0.6, 1.05))
			Lib.box(hat, Vector3(0, 1.73, 0.3), Vector3(0.3, 0.05, 0.24), Color(0.12, 0.3, 0.65), false)
		3:
			Lib.box(hat, Vector3(0, 1.77, 0.02), Vector3(0.76, 0.05, 0.7), Color(0.5, 0.32, 0.18), false)
			Lib.box(hat, Vector3(0, 1.9, 0.02), Vector3(0.38, 0.24, 0.36), Color(0.5, 0.32, 0.18), false)
			Lib.box(hat, Vector3(0, 1.82, 0.02), Vector3(0.4, 0.06, 0.38), dark, false)
		4:
			for i in 6:
				Lib.ball(hat, Vector3(0, 1.76 + i * 0.07, 0), 0.17 - i * 0.026, [Color(0.95, 0.3, 0.5), Color(0.3, 0.8, 0.9)][i % 2])
			Lib.ball(hat, Vector3(0, 2.2, 0), 0.05, gold, true)
		5:
			for s in [-1, 1]:
				Lib.ball(hat, Vector3(s * 0.19, 1.8, 0), 0.1, coat.darkened(0.1), false, Vector3(0.8, 1.5, 0.6))
				Lib.ball(hat, Vector3(s * 0.19, 1.8, 0.05), 0.05, Color(1.0, 0.6, 0.7), false, Vector3(0.8, 1.5, 0.6))
		6:
			for i in 18:
				Lib.ball(hat, Vector3(cos(i * TAU / 18) * 0.24, 1.98, sin(i * TAU / 18) * 0.24), 0.035, Color(1.0, 0.92, 0.45), true)
		7:
			Lib.box(hat, Vector3(0, 1.76, 0), Vector3(0.54, 0.05, 0.54), dark, false)
			Lib.box(hat, Vector3(0, 1.99, 0), Vector3(0.34, 0.42, 0.34), dark, false)
			Lib.box(hat, Vector3(0, 1.84, 0), Vector3(0.36, 0.08, 0.36), red, false)
		8:
			for s in [-1, 1]:
				for i in 3:
					Lib.ball(hat, Vector3(s * (0.15 + i * 0.035), 1.76 + i * 0.08, 0.04), 0.065 - i * 0.017, red, false, Vector3(1, 1.5, 1))
		9:
			Lib.box(hat, Vector3(0, 1.8, 0), Vector3(0.38, 0.12, 0.38), gold, false, true)
			for i in 8:
				Lib.ball(hat, Vector3(cos(i * TAU / 8) * 0.19, 1.91, sin(i * TAU / 8) * 0.19), 0.045, gold, true, Vector3(0.8, 1.7, 0.8))
			Lib.ball(hat, Vector3(0, 1.81, 0.2), 0.035, red, true)
	match skin[4]:
		1, 2:
			for s in [-1, 1]:
				for i in 14:
					Lib.ball(extra, Vector3(s * 0.085 + cos(i * TAU / 14) * 0.062, 1.43 + sin(i * TAU / 14) * 0.052, 0.285), 0.011, dark)
				if skin[4] == 2:
					Lib.ball(extra, Vector3(s * 0.085, 1.43, 0.275), 0.062, Color(0.03, 0.03, 0.05), true, Vector3(1, 0.85, 0.3))
			Lib.box(extra, Vector3(0, 1.45, 0.29), Vector3(0.05, 0.014, 0.014), dark, false)
		3:
			for s in [-1, 1]:
				Lib.ball(extra, Vector3(s * 0.05, 1.31, 0.27), 0.045, Color(0.25, 0.13, 0.06), false, Vector3(1.6, 0.6, 0.6))
		4:
			Lib.ball(extra, Vector3(0, 1.36, 0.29), 0.06, red)
		5:
			Lib.box(extra, Vector3(0, 1.3, 0.25), Vector3(0.28, 0.16, 0.08), Color(0.6, 0.85, 0.9), false)
	return n
