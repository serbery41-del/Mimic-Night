# Synthesizes one original jumpscare per monster.  godot --headless -s jumpscares.gd
extends SceneTree
const SR := 44100
var OUT := "/tmp/mimic-jumpscares/"   # override with env JUMPSCARE_OUT=/some/dir/
var buf := PackedFloat32Array()
var rng := RandomNumberGenerator.new()

func env(t: float, d: float, a: float, r: float) -> float:
	return clampf(t / a, 0.0, 1.0) * clampf((d - t) / r, 0.0, 1.0)

# a rough throat: detuned saws through two vowel resonances; f0->f1 glide
func voice(at: float, d: float, f0: float, f1: float, vol: float, form := [800.0, 2400.0], rough := 40.0, depth := 0.5, vib := 0.03, vrate := 6.0, breath := 0.15, a := 0.01, r := 0.25) -> void:
	var ph := [0.0, 0.0, 0.0]
	var lo := [0.0, 0.0]; var band := [0.0, 0.0]
	var jitter := 0.0
	for i in int(d * SR):
		var t := float(i) / SR
		jitter = jitter * 0.995 + rng.randf_range(-1, 1) * 0.004
		var f := f0 * pow(f1 / f0, t / d) * (1.0 + sin(t * TAU * vrate) * vib + jitter)
		var s := 0.0
		for k in 3:
			ph[k] = fmod(ph[k] + f * [1.0, 1.013, 0.5][k] / SR, 1.0)
			s += ph[k] * 2.0 - 1.0
		s = s / 3.0 + rng.randf_range(-1, 1) * breath
		var out := s * 0.15
		for k in 2:
			var g := 2.0 * sin(PI * minf(form[k], 7000.0) / SR)
			lo[k] += g * band[k]
			var hi: float = s - lo[k] - 0.22 * band[k]
			band[k] += g * hi
			out += band[k] * [0.55, 0.35][k]
		out *= 1.0 - depth * (0.5 + 0.5 * sin(t * TAU * rough + jitter * 40.0))
		add(at + t, tanh(out * 2.5) * vol * env(t, d, a, r))

func tone(at: float, d: float, f0: float, f1: float, vol: float, a := 0.005, r := 0.2, decay := 0.0, fm := 0.0, ratio := 1.41) -> void:
	var p := 0.0
	for i in int(d * SR):
		var t := float(i) / SR
		var f := f0 * pow(f1 / f0, t / d)
		p += f / SR
		add(at + t, sin(TAU * p + fm * sin(TAU * p * ratio)) * vol * env(t, d, a, r) * exp(-decay * t))

func noise(at: float, d: float, c0: float, c1: float, vol: float, a := 0.002, r := 0.1, decay := 0.0, high := false) -> void:
	var y := 0.0
	for i in int(d * SR):
		var t := float(i) / SR
		var k := 1.0 - exp(-TAU * c0 * pow(c1 / c0, t / d) / SR)
		var x := rng.randf_range(-1, 1)
		y += k * (x - y)
		add(at + t, ((x - y) if high else y * 1.6) * vol * env(t, d, a, r) * exp(-decay * t))

func boom(at: float, vol := 1.0) -> void:
	tone(at, 0.9, 95, 28, vol, 0.002, 0.4, 3.0)
	noise(at, 0.25, 5000, 300, vol * 0.8, 0.001, 0.1, 14.0)

func add(t: float, v: float) -> void:
	var i := int(t * SR)
	if i >= 0 and i < buf.size():
		buf[i] += v

func finish(name: String, length: float) -> void:
	# small dark room echo, then limit
	for tap in [[0.043, 0.28], [0.071, 0.22], [0.113, 0.17]]:
		var n := int(tap[0] * SR)
		for i in range(n, buf.size()):
			buf[i] += buf[i - n] * tap[1]
	var peak := 0.001
	for v in buf: peak = maxf(peak, absf(v))
	var data := PackedByteArray(); data.resize(buf.size() * 2)
	var sum := 0.0
	for i in buf.size():
		var v: float = tanh(buf[i] / peak * 1.9) / tanh(1.9) * 0.95 * clampf((buf.size() - i) / (0.08 * SR), 0.0, 1.0)
		sum += v * v
		data.encode_s16(i * 2, int(v * 32767))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = SR; w.data = data
	w.save_to_wav(OUT + name + ".wav")
	print("%-15s %.1fs  rms %.2f" % [name, length, sqrt(sum / buf.size())])

func start(length: float, seed_: int) -> void:
	buf = PackedFloat32Array(); buf.resize(int(length * SR)); rng.seed = seed_

func _initialize():
	var env_out := OS.get_environment("JUMPSCARE_OUT")
	if env_out != "":
		OUT = env_out if env_out.ends_with("/") else env_out + "/"
	DirAccess.make_dir_recursive_absolute(OUT)

	start(2.6, 1)   # reaper: a funeral bell, a swelling breath, a choir of shrieks
	for p in [[110.0, 0.5], [262.0, 0.3], [371.0, 0.22]]: tone(0, 2.5, p[0], p[0] * 0.99, p[1], 0.002, 0.6, 1.2, 1.5, 2.76)
	noise(0.1, 0.8, 300, 6000, 0.45, 0.75, 0.02)
	boom(0.9)
	for f in [590.0, 627.0, 880.0]: voice(0.9, 1.4, f, f * 0.8, 0.5, [900.0, 3000.0], 31.0, 0.4)
	finish("grim_reaper", 2.6)

	start(2.3, 2)   # bear: huge wet roar
	boom(0)
	voice(0.02, 2.0, 135, 62, 1.0, [480.0, 1100.0], 27.0, 0.7, 0.08, 9.0, 0.55, 0.03, 0.5)
	voice(0.05, 1.6, 205, 95, 0.55, [700.0, 1700.0], 41.0, 0.6, 0.06, 7.0, 0.5)
	noise(0.02, 1.8, 2200, 500, 0.35, 0.05, 0.6)
	finish("bear", 2.3)

	start(2.3, 3)   # Old Jubilee: clockwork slips, bells hammer, metal screech
	for i in 9: noise(i * 0.055 * (1.0 - i * 0.03), 0.02, 4000, 4000, 0.5, 0.001, 0.01, 0.0, true)
	boom(0.45, 0.8)
	tone(0.45, 1.5, 690, 1850, 0.5, 0.005, 0.3, 0.0, 6.0, 1.73)
	voice(0.47, 1.4, 420, 980, 0.6, [1500.0, 3600.0], 73.0, 0.8, 0.02, 11.0, 0.3)
	for i in 30: tone(0.45 + i * 0.05, 0.3, 2093.0 if i % 2 else 1975.0, 1990, 0.22, 0.001, 0.05, 14.0, 2.0, 3.51)
	finish("old_jubilee", 2.3)

	start(2.4, 4)   # krampus: chains, then a goat scream gone wrong
	for i in 26: tone(rng.randf() * 0.55, 0.12, rng.randf_range(900, 3800), 900, 0.22, 0.001, 0.02, 30.0, 4.0, 2.31)
	boom(0.55)
	voice(0.55, 1.6, 470, 330, 1.0, [1000.0, 2100.0], 19.0, 0.75, 0.09, 13.0, 0.25)
	voice(0.57, 1.5, 118, 80, 0.6, [450.0, 900.0], 33.0, 0.6)
	for i in 14: tone(0.6 + rng.randf() * 1.5, 0.1, rng.randf_range(1200, 3000), 800, 0.15, 0.001, 0.02, 30.0, 4.0, 2.31)
	finish("krampus", 2.4)

	start(2.2, 5)   # plague doctor: two muffled coughs, then a string stab
	for at in [0.0, 0.28]:
		noise(at, 0.17, 1400, 300, 0.45, 0.005, 0.1)
		voice(at, 0.17, 150, 90, 0.35, [400.0, 1200.0], 50.0, 0.3, 0.02, 6.0, 0.8, 0.005, 0.08)
	boom(0.75)
	for f in [622.0, 659.0, 932.0, 988.0, 1397.0]:
		tone(0.75, 1.35, f, f * 1.015, 0.2, 0.004, 0.5, 0.6, 2.2, 1.0)
	noise(0.75, 0.9, 7000, 2500, 0.3, 0.002, 0.4, 2.0, true)
	finish("plague_doctor", 2.2)

	start(2.3, 6)   # scarecrow: cloth tearing, crows exploding outward
	for i in 40: noise(i * 0.011, 0.012, 2500 + i * 90, 2500, 0.45, 0.001, 0.004)
	boom(0.45, 0.9)
	for i in 9: voice(0.45 + i * 0.13 + rng.randf() * 0.06, 0.24, rng.randf_range(640, 830), rng.randf_range(430, 560), 0.6, [1400.0, 2600.0], 68.0, 0.75, 0.01, 6.0, 0.35, 0.008, 0.08)
	voice(0.5, 1.5, 300, 520, 0.5, [900.0, 2000.0], 23.0, 0.6)
	finish("scarecrow", 2.3)

	start(2.8, 7)   # wendigo: a far howl that is suddenly in your ear
	voice(0.0, 1.1, 330, 520, 0.16, [700.0, 1300.0], 5.0, 0.1, 0.03, 5.0, 0.1, 0.5, 0.15)
	boom(1.15)
	voice(1.15, 1.55, 920, 360, 1.0, [1100.0, 3100.0], 37.0, 0.55, 0.05, 8.0, 0.25, 0.008, 0.5)
	voice(1.15, 1.55, 975, 250, 0.7, [800.0, 2500.0], 29.0, 0.55, 0.07, 5.5, 0.25, 0.008, 0.5)
	finish("wendigo", 2.8)

	start(2.5, 8)   # mummy: dry sucking breath, crack, buried groan
	noise(0.0, 0.7, 400, 2600, 0.35, 0.5, 0.05, 0.0, true)
	for i in 14: noise(0.7 + rng.randf() * 0.18, 0.015, 3000, 1500, 0.7, 0.001, 0.008)
	boom(0.85, 0.8)
	voice(0.85, 1.55, 175, 72, 1.0, [350.0, 850.0], 17.0, 0.75, 0.05, 4.0, 0.7, 0.04, 0.5)
	voice(0.9, 1.2, 262, 118, 0.45, [600.0, 2900.0], 57.0, 0.8, 0.02, 6.0, 0.9)
	finish("mummy", 2.5)

	start(2.4, 9)   # lantern head: whoosh of flame, hollow cackle, axe hit
	noise(0.0, 0.6, 200, 5000, 0.6, 0.5, 0.05)
	boom(0.55)
	for i in 8: voice(0.6 + i * 0.14, 0.12, 360 - i * 22, 300 - i * 20, 0.9 - i * 0.04, [520.0, 1000.0], 45.0, 0.4, 0.0, 6.0, 0.3, 0.008, 0.04)
	for i in 120: noise(0.55 + rng.randf() * 1.7, 0.006, 5000, 2000, rng.randf() * 0.4, 0.001, 0.003)
	tone(1.75, 0.6, 1320, 1280, 0.35, 0.001, 0.2, 7.0, 3.5, 1.53); noise(1.73, 0.1, 6000, 800, 0.8, 0.001, 0.05)
	finish("lantern_head", 2.4)

	start(2.6, 10)  # Giggles: a slow giggle that speeds into a scream
	var at := 0.0
	for i in 9:
		voice(at, 0.09, 430 + i * 45, 390 + i * 45, 0.25 + i * 0.04, [850.0, 2300.0], 30.0, 0.2, 0.0, 6.0, 0.25, 0.008, 0.03)
		at += 0.19 - i * 0.012
	boom(at + 0.08)
	voice(at + 0.08, 1.25, 780, 1250, 1.0, [1300.0, 3200.0], 14.0, 0.7, 0.07, 14.0, 0.2, 0.006, 0.3)
	voice(at + 0.08, 1.25, 390, 610, 0.6, [900.0, 2200.0], 43.0, 0.6)
	finish("giggles", 2.6)

	start(2.7, 11)  # porcelain doll: a sour music box, silence, shatter and shriek
	var notes := [880.0, 1046.5, 987.8, 830.6]
	for i in 4: tone(i * 0.26, 0.5, notes[i], notes[i] * (1.0 - i * 0.012), 0.28, 0.002, 0.15, 5.0, 0.8, 4.0)
	boom(1.35, 0.8)
	noise(1.35, 0.5, 9000, 4000, 0.8, 0.001, 0.2, 7.0, true)
	for i in 25: tone(1.36 + rng.randf() * 0.5, 0.15, rng.randf_range(2500, 7000), 3000, 0.12, 0.001, 0.03, 25.0, 1.0, 2.9)
	voice(1.38, 1.2, 1180, 940, 0.9, [1700.0, 3900.0], 52.0, 0.65, 0.05, 10.0, 0.2)
	finish("porcelain_doll", 2.7)

	start(3.0, 12)  # the Whistler: loud (far), fading to a whisper (close), then him
	var tune := [[1567.0, 0.0, 0.8], [1319.0, 0.28, 0.45], [1397.0, 0.56, 0.22], [1109.0, 0.9, 0.07]]
	for n in tune: tone(n[1], 0.3, n[0] * 0.97, n[0], n[2], 0.05, 0.08)
	boom(1.65)
	voice(1.65, 1.25, 240, 610, 1.0, [750.0, 2700.0], 25.0, 0.65, 0.05, 8.0, 0.4, 0.008, 0.35)
	tone(1.65, 1.25, 2093, 2960, 0.3, 0.005, 0.3, 0.0, 0.4, 1.01)
	for i in 22: tone(1.66 + rng.randf() * 0.8, 0.05, rng.randf_range(350, 900), 250, 0.35, 0.001, 0.01, 40.0, 3.0, 2.1)
	finish("whistler", 3.0)
	quit()
