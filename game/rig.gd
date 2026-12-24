extends Node3D
# walking, running, idling and lunging. Watches how fast it is being moved.

var limbs := {}
var reach := false        # monsters run with their arms out
var attack := 0.0         # 0..1 jumpscare pose
var posed := false        # hold still (menu, photos)
var speed := 0.0
var phase := 0.0
var clock := randf() * 10.0
var wave_time := 0.0
var talk_time := 0.0
var last := Vector3.INF
var gait := "walk"
var turn := 0.0
var faced := INF
var menace := false       # monsters rear up when they get close to you
var windup := 0.0
var held := 0.0           # time saved up while far away
var skip := 0
var pace := 0.0           # smoothed speed change, for leaning into starts and stops

func dress(file: String) -> void:
	gait = {"long_man": "stride", "whistler": "stride", "scarecrow": "jerk", "static": "jerk", "old_jubilee": "jerk", "porcelain_doll": "jerk",
		"bear": "stomp", "krampus": "stomp", "mummy": "lurch", "mimic_true": "lurch", "wendigo": "stride", "grim_reaper": "glide",
		"giggles": "hop", "snack_biter": "hop", "lantern_head": "lurch", "listener": "jerk"}.get(file, "walk")
	menace = gait != "walk" or file in ["moth", "manager", "plague_doctor", "pump_crawler"]

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	# far away or hidden characters animate less often
	held += delta
	if not is_visible_in_tree():
		last = Vector3.INF
		held = 0.0
		return
	var eye := get_viewport().get_camera_3d()
	if eye and attack <= 0.01:
		var far := global_position.distance_squared_to(eye.global_position)
		skip += 1
		if far > 625.0 and skip % (8 if far > 2500.0 else 3) != 0:
			return
	delta = held
	held = 0.0
	clock += delta
	var at := global_position - global_basis.orthonormalized().y * position.y
	var v := 0.0
	if last != Vector3.INF and not posed and attack <= 0.01:
		v = Vector2(at.x - last.x, at.z - last.z).length() / delta
		if v > 14.0:          # teleported
			v = 0.0
	last = at
	var was := speed
	speed = lerpf(speed, v, minf(1.0, delta * 10.0))
	pace = lerpf(pace, clampf((speed - was) / delta * 0.022, -0.14, 0.14), minf(1.0, delta * 7.0))
	var ease := minf(1.0, delta * 16.0)
	var walk := clampf(speed / 1.2, 0.0, 1.0)
	var run := clampf((speed - 2.1) / 0.8, 0.0, 1.0)
	var rate := 2.0 + speed * 2.4
	if gait == "stride":
		rate *= 0.62
	elif gait == "stomp":
		rate *= 0.75
	phase += delta * rate if walk > 0.02 else 0.0
	var ph := phase
	if gait == "jerk":                      # moves like stop motion
		ph = floorf(phase * 2.6) / 2.6
	var step := sin(ph)
	if gait == "lurch":                     # drags one leg
		step = sin(ph + sin(ph) * 0.6)
	var near := 0.0
	if menace and not posed and attack <= 0.01:
		var cam := get_viewport().get_camera_3d()
		if cam:
			near = clampf((3.4 - global_position.distance_to(cam.global_position - Vector3(0, 1.5, 0))) / 1.8, 0.0, 1.0)
	windup = move_toward(windup, near, delta * 3.0)
	var bounce := {"stomp": 2.0, "hop": 3.2, "stride": 1.5, "glide": 0.0, "lurch": 1.4}.get(gait, 1.0) as float
	position.y = absf(cos(ph)) * lerpf(0.045, 0.11, run) * walk * bounce
	if gait == "glide":
		position.y = 0.08 + sin(clock * 2.0) * 0.05
	rotation.x = lerpf(0.05 * walk, 0.24, run) + windup * 0.16 + pace + (0.1 * walk if gait == "stride" else 0.0)
	rotation.z = step * (0.09 if gait in ["lurch", "stomp"] else 0.035) * walk * (1.0 - run)
	scale.y = 1.0 + sin(clock * 2.1) * 0.003 - absf(sin(ph)) * 0.025 * walk * (1.0 if gait in ["stomp", "hop"] else 0.3)
	wave_time -= delta
	talk_time -= delta
	if walk < 0.05 and not posed and attack <= 0.01:       # idle: shift weight, look around
		rotation.y = sin(clock * 0.6) * 0.028
		rotation.z = sin(clock * 0.9) * 0.005
		rotation.x = sin(clock * 9.0) * 0.035 if talk_time > 0.0 else 0.0
	else:
		rotation.y = 0.0
	# hips twist with each step, the body banks into turns
	var facing: float = get_parent().global_rotation.y
	var spin := 0.0 if faced == INF else angle_difference(faced, facing) / delta
	faced = facing
	turn = lerpf(turn, clampf(spin * 0.03, -0.16, 0.16), minf(1.0, delta * 6.0))
	if not posed and attack <= 0.01 and gait == "walk":
		rotation.y += step * 0.09 * walk
		rotation.z -= turn * walk
		position.x = step * 0.025 * walk
		scale.x = 1.0 + sin(clock * 2.1 + 0.4) * 0.008 * (1.0 - walk)
		if walk < 0.05 and fmod(clock, 11.0) > 9.0 and talk_time <= 0.0:      # a glance around
			rotation.y += sin((fmod(clock, 11.0) - 9.0) * PI) * 0.35
	for name in limbs:
		var l: Node3D = limbs[name]
		var side := -1.0 if name.substr(1, 1) == "L" else 1.0
		match name.substr(0, 1):
			"L":
				l.rotation.x = lerp_angle(l.rotation.x, step * side * lerpf(0.7, 1.1, run) * walk * (1.3 if gait == "stride" else (0.0 if gait == "glide" else 1.0)), ease)
			"A":
				var x := -step * side * lerpf(0.68, 1.2, run) * walk + sin(clock * 1.7 + side) * 0.015 + pace * 1.4
				var z := side * (0.03 + sin(clock * 2.1) * 0.022 * (1.0 - walk) + run * 0.08)     # breathing, running elbows out
				if reach:
					x = lerpf(x, -1.3 + step * side * 0.22, walk)
				x = lerpf(x, -2.5 + sin(clock * 9.0 + side) * 0.12, windup)      # raises its arms to strike
				z = lerpf(z, side * 0.28, windup)
				x = lerpf(x, -1.95 + sin(clock * 38.0 + side) * 0.12, attack)
				z = lerpf(z, -side * 0.18, attack)
				if wave_time > 0.0 and side > 0:
					x = -0.3
					z = 2.5 + sin(clock * 12.0) * 0.35
				elif talk_time > 0.0:
					x = -0.45 + sin(clock * 7.0 + side * 2.0) * 0.28
				var quick := 1.0 if attack > 0.01 or posed else ease     # arms swing into a pose, never snap
				l.rotation = Vector3(lerp_angle(l.rotation.x, x, quick), 0, lerp_angle(l.rotation.z, z, quick))
			"j":                  # knees fold as the foot lifts, elbows follow the swing
				var up := cos(ph) * side
				if name.substr(1, 1) == "L":
					l.rotation.x = maxf(up, 0.0) * lerpf(0.9, 1.5, run) * walk
				elif wave_time > 0.0 and side > 0:
					l.rotation.x = -0.4
				else:
					var e := -(0.12 + maxf(step * -side, 0.0) * 0.7 * walk + run * 0.7)
					if talk_time > 0.0:
						e = -0.9 + sin(clock * 6.0 + side) * 0.3
					e = lerpf(e, -0.9, windup)
					l.rotation.x = lerpf(e, -0.25, attack)
			"C":                  # insect-like legs
				var i := int(name.substr(2))
				var p := phase * 1.5 + i * 2.1 + (PI if side > 0 else 0.0)
				var amount := maxf(walk, attack)
				l.rotation.x = sin(p) * 0.34 * amount + sin(clock * 3.0 + i) * 0.03
				l.rotation.z = side * maxf(cos(p), 0.0) * 0.26 * amount
			"W":                  # moth wings
				l.rotation.y = side * sin(clock * 17.0) * 0.55
			"E":                  # listening ears twitch
				var twitch := sin(clock * 23.0) if fmod(clock + side * 0.7, 2.6) < 0.35 else 0.0
				l.rotation.z = side * (twitch * 0.22 + sin(clock * 1.3) * 0.06)
			"H":                  # the snack box lid chomps
				l.rotation.x = -absf(sin(clock * 11.0)) * 0.55 * maxf(walk, attack)
