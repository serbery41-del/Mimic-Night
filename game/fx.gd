extends Node3D
# little animations used everywhere, plus the living parts of the station:
# sliding doors, ceiling fans, rain, lightning, bobbing markers

const Lib := preload("res://lib.gd")

var game
var doors: Array = []
var fans: Array = []
var rain: CPUParticles3D
var rain_sound: AudioStreamPlayer
var sky: DirectionalLight3D
var next_flash := 14.0
var clock := 0.0
var door_open := false

# ---------------------------------------------------------------- one-shot helpers
static func pop_in(n: Node3D) -> void:
	var full := n.scale
	n.scale = full * 0.2
	n.create_tween().tween_property(n, "scale", full, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func rise(n: Node3D, size: float) -> void:
	n.scale = Vector3(size * 0.6, 0.03, size * 0.6)
	n.create_tween().tween_property(n, "scale", Vector3.ONE * size, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func squash(n: Node3D) -> void:
	var full := n.scale
	var t := n.create_tween()
	t.tween_property(n, "scale", full * Vector3(1.15, 0.85, 1.15), 0.07)
	t.tween_property(n, "scale", full, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

static func burst(parent: Node3D, at: Vector3, color: Color, count: int, spread: float) -> void:
	for i in count:
		var bit := Lib.ball(parent, at, randf_range(0.025, 0.06), color, true)
		var to := at + Vector3(randf_range(-1, 1), randf_range(-0.4, 1.0), randf_range(-1, 1)) * spread
		var t := bit.create_tween()
		t.tween_property(bit, "position", to, 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(bit, "position", Vector3(to.x, maxf(to.y - 1.1, 0.03), to.z), 0.4).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(bit, "scale", Vector3.ONE * 0.05, 0.4)
		t.tween_callback(bit.queue_free)

# a person waving, or talking with their hands
static func wave(n: Node3D) -> void:
	var rig = n.find_child("Rig", true, false)
	if rig:
		rig.wave_time = 2.2

static func talk(n: Node3D) -> void:
	var rig = n.find_child("Rig", true, false)
	if rig:
		rig.talk_time = 1.8

# ---------------------------------------------------------------- the station
func _ready() -> void:
	for s in [-1.0, 1.0]:                    # sliding glass doors
		var door := Node3D.new()
		add_child(door)
		door.position = Vector3(s * 0.52, 0, 5.0)
		var glass := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.98, 2.5, 0.04)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.8, 1.0, 0.16)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.1
		mesh.material = mat
		glass.mesh = mesh
		glass.position.y = 1.28
		door.add_child(glass)
		for x in [-0.49, 0.49]:
			Lib.box(door, Vector3(x, 1.28, 0), Vector3(0.07, 2.56, 0.09), Color(0.2, 0.2, 0.26), false)
		Lib.box(door, Vector3(0, 1.1, 0), Vector3(0.98, 0.08, 0.09), Color(0.6, 0.15, 0.15), false)
		doors.append([door, s])
	for at in [Vector3(-3.0, 3.05, -0.6), Vector3(1.6, 3.05, 2.4), Vector3(-15.5, 3.05, 1.0)]:
		var fan := Node3D.new()
		add_child(fan)
		fan.position = at
		Lib.box(fan, Vector3(0, 0.08, 0), Vector3(0.14, 0.2, 0.14), Color(0.25, 0.25, 0.3), false)
		for i in 4:
			var arm := Node3D.new()
			arm.rotation.y = i * PI / 2
			fan.add_child(arm)
			Lib.box(arm, Vector3(0.48, 0, 0), Vector3(0.78, 0.03, 0.18), Color(0.45, 0.3, 0.2), false)
		fans.append(fan)
	sky = DirectionalLight3D.new()
	sky.rotation = Vector3(-1.1, -0.6, 0)
	sky.light_color = Color(0.75, 0.8, 1.0)
	sky.light_energy = 0.0
	add_child(sky)
	if game.night >= 2:                          # storms roll in from the second night
		rain = CPUParticles3D.new()
		rain.amount = 260 if game.ui.settings.quality == 0 else 600
		rain.lifetime = 0.7
		rain.preprocess = 0.7
		rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		rain.emission_box_extents = Vector3(13, 0.2, 13)
		rain.direction = Vector3(0.08, -1, 0)
		rain.spread = 2.0
		rain.initial_velocity_min = 11.0
		rain.initial_velocity_max = 14.0
		rain.gravity = Vector3.ZERO
		var drop := BoxMesh.new()
		drop.size = Vector3(0.008, 0.34, 0.008)
		var wet := StandardMaterial3D.new()
		wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wet.albedo_color = Color(0.55, 0.65, 0.85, 0.5)
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		drop.material = wet
		rain.mesh = drop
		add_child(rain)
		rain_sound = Lib.loop(self, "rain", -30.0)

func _process(delta: float) -> void:
	clock += delta
	var people: Array = []
	if game.player:
		people.append(game.player.position)
	for q in game.partners:
		people.append(q.position)
	if game.customer and is_instance_valid(game.customer.node) and game.customer.channel == "counter":
		people.append(game.customer.node.position)
	for m in game.monsters:
		if is_instance_valid(m.node):
			people.append(m.node.position)
	if game.thief:
		people.append(game.thief.node.position)
	for n in game.puppets_near_door:
		people.append(n)
	var open: bool = people.any(func(p): return absf(p.x) < 1.8 and absf(p.z - 5.0) < 2.0)
	if open != door_open:
		door_open = open
		Lib.play(self, "whoosh", -18.0, 0.7)
	for d in doors:
		d[0].position.x = lerpf(d[0].position.x, d[1] * (1.48 if open else 0.52), minf(1.0, delta * 7.0))
	if game.power:
		for f in fans:
			f.rotation.y += delta * 4.0
	if game.jobs:
		var bob := sin(clock * 4.0) * 22.0
		for c in game.jobs.get_children():
			if c is Label3D:
				c.offset.y = bob
	sky.light_energy = move_toward(sky.light_energy, 0.0, delta * 5.0)
	if rain:
		var at: Vector3 = game.player.position
		var indoors: bool = game.zone(at) != "out"
		rain.position = Vector3(at.x, 7.0, at.z)
		rain.visible = not indoors
		rain_sound.volume_db = lerpf(rain_sound.volume_db, -27.0 if indoors else -12.0, minf(1.0, delta * 3.0))
		next_flash -= delta
		if next_flash <= 0.0:
			next_flash = randf_range(16.0, 38.0)
			var t := create_tween()
			t.tween_callback(func(): sky.light_energy = 1.6)
			t.tween_interval(0.14)
			t.tween_callback(func(): sky.light_energy = 1.1)
			t.tween_interval(randf_range(0.3, 1.4))
			t.tween_callback(func(): Lib.play(self, "thunder", -5.0, randf_range(0.8, 1.1)))
