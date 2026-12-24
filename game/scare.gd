extends CanvasLayer
# jumpscares are drawn in their own little world on top of the screen, so nothing
# in the station can clip them and every monster gets its own entrance

const Lib := preload("res://lib.gd")
const LENGTH := 1.7
# face position in model space, and how far from the camera the face ends up
const FACES := {
	"long_man": [Vector3(0.45, 2.98, 0.62), 1.15], "mimic_true": [Vector3(0.08, 2.2, 0.38), 1.15], "manager": [Vector3(0, 2.02, 0.22), 1.15],
	"pump_crawler": [Vector3(0, 0.78, 0.3), 1.3], "snack_biter": [Vector3(0, 0.95, 0.3), 1.6], "static": [Vector3(-0.08, 2.1, 0.4), 1.35],
	"high_beams": [Vector3(0, 0.9, 1.5), 2.3], "listener": [Vector3(0, 1.8, 0.3), 1.4], "moth": [Vector3(0, 1.88, 0.22), 1.25],
	"lurker": [Vector3(0.08, 2.2, 0.38), 1.1]}
# night six: how high the face is, and how far back to stand
const N6 := {"grim_reaper": [2.45, 1.5], "bear": [1.9, 1.9], "old_jubilee": [1.9, 1.5], "krampus": [2.35, 1.6], "plague_doctor": [2.4, 1.6], "scarecrow": [2.15, 1.5],
	"wendigo": [2.55, 1.7], "mummy": [1.95, 1.3], "lantern_head": [2.2, 1.6], "giggles": [2.05, 1.5], "porcelain_doll": [1.75, 1.3], "whistler": [2.75, 1.5]}

var kind := "mimic_true"
var calm := false
var t := 0.0
var box: Node3D
var model: Node3D
var rig
var cam: Camera3D
var key: OmniLight3D
var veil: ColorRect
var face: Vector3
var dist: float
var limbs := {}
var roared := false

func _ready() -> void:
	layer = 3
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	cont.add_child(vp)
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	add_child(cont)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.3, 0.55)
	env.ambient_light_energy = 0.55
	we.environment = env
	vp.add_child(we)
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.02
	vp.add_child(cam)
	cam.current = true
	key = OmniLight3D.new()          # lit from below, the oldest trick there is
	key.position = Vector3(0, -0.7, -0.2)
	key.light_color = Color(1.0, 0.62, 0.45)
	key.light_energy = 2.0
	key.omni_range = 4.0
	vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.9, 0.6, -1.7)
	rim.light_color = Color(0.5, 0.35, 1.0)
	rim.light_energy = 2.0
	rim.omni_range = 3.5
	vp.add_child(rim)
	var file := "mimic_true" if kind == "lurker" else kind
	var info: Array = FACES[kind] if FACES.has(kind) else [Vector3(0, N6[kind][0], 0.3), N6[kind][1]]
	face = info[0]
	dist = info[1]
	box = Node3D.new()                 # the face sits at the box origin
	vp.add_child(box)
	model = Lib.model(file, box, -face, 0.0, 1.0)
	rig = model.get_node("Rig")
	rig.set_process(true)
	rig.posed = true
	rig.reach = false
	limbs = rig.limbs
	Lib.play(self, "scare_" + kind, -9.0 if calm else 3.0)
	_process(0.0)

func ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)

func part(a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)

func shake(amount: float) -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-0.4, 0.4)) * amount

func _process(delta: float) -> void:
	t += delta
	if t >= LENGTH:
		queue_free()
		return
	veil.color.a = minf(t * 6.0, 0.78) if t < LENGTH - 0.22 else 1.0
	if calm:                                   # accessibility: a still picture, further away
		box.position = Vector3(0, 0, -dist - 1.0)
		rig.attack = 0.4
		return
	var near := Vector3(0, 0, -dist * 0.72)
	var pos := near
	var rot := Vector3.ZERO
	var size := 1.0
	var attack := ease_out(part(0.3, 0.5))
	var rattle := 0.022 if t > 0.45 else 0.0
	match kind:
		"long_man":          # his face lowers from above, upside down almost, then snaps upright
			var drop := ease_out(part(0.0, 0.55))
			pos = Vector3(0, lerpf(1.25, 0.02, drop), -dist).lerp(near, ease_out(part(0.72, 0.84)))
			rot.z = lerpf(2.5, 0.35, drop) * (1.0 - ease_out(part(0.7, 0.8)))
			rattle = 0.03 if t > 0.75 else 0.0
		"mimic_true":        # stands there smiling... then it is on you
			pos = Vector3(0, -0.05, -dist - 1.3).lerp(near, ease_out(part(0.38, 0.52)))
			rot.z = sin(t * 3.0) * 0.12 if t < 0.38 else sin(t * 46.0) * 0.16
			attack = ease_out(part(0.36, 0.5))
		"manager":           # leans in sideways, slowly, then grabs
			var lean := ease_out(part(0.0, 0.8))
			pos = Vector3(1.5, -0.1, -dist - 0.5).lerp(Vector3(0.2, 0, -dist), lean).lerp(near, ease_out(part(0.9, 1.02)))
			rot.z = lerpf(-0.9, -0.3, lean) * (1.0 - part(0.9, 1.0))
			attack = ease_out(part(0.85, 1.0))
			rattle = 0.03 if t > 0.95 else 0.0
		"pump_crawler":      # leaps up from below, legs going
			var up := ease_out(part(0.1, 0.42))
			pos = Vector3(0, -1.6, -dist - 0.5).lerp(near, up)
			pos.y += sin(up * PI) * 0.22
			rot.x = lerpf(-0.9, 0.05, up)
			rot.z = sin(t * 34.0) * 0.1
			attack = 1.0
		"snack_biter":       # lid flies open and the mouth swallows the camera
			pos = Vector3(0, -0.15, -dist - 0.5).lerp(near, ease_out(part(0.15, 0.4))).lerp(Vector3(0, -0.02, -0.38), pow(part(1.0, 1.4), 2.0))
			rot.z = sin(t * 26.0) * 0.08
			attack = 1.0
		"static":            # jumps between places like a broken channel
			var jump := int(t * 14.0)
			var r := RandomNumberGenerator.new()
			r.seed = jump
			if t < 0.75:
				pos = Vector3(r.randf_range(-0.8, 0.8), r.randf_range(-0.3, 0.3), -dist - r.randf_range(0.3, 1.6))
				box.visible = r.randf() > 0.3
			else:
				box.visible = true
				size = 1.0 + (0.12 if jump % 3 == 0 else 0.0)
				rot.z = 0.14 if jump % 4 == 0 else -0.05
			veil.color = Color(0.55, 0.6, 0.65, 0.5) if r.randf() > 0.82 else Color(0, 0, 0, veil.color.a if veil.color.r == 0.0 else 0.8)
		"high_beams":        # blinding lights, then the grille
			pos = Vector3(0, -0.15, -dist - 6.0).lerp(near, pow(part(0.1, 0.75), 2.2))
			key.light_energy = 2.0 + part(0.0, 0.3) * 3.0
			if t < 0.3:
				veil.color = Color(1.0, 0.95, 0.8, 1.0 - part(0.05, 0.3))
			else:
				veil.color = Color(0, 0, 0, 0.82)
			rattle = 0.04 if t > 0.7 else 0.0
		"listener":          # creeps in from the side, ears first, then shrieks
			var come := ease_out(part(0.0, 0.6))
			pos = Vector3(-1.3, -0.25, -dist - 0.2).lerp(Vector3(0, 0, -dist), come).lerp(near, ease_out(part(0.7, 0.8)))
			rot.z = lerpf(0.8, 0.25, come) * (1.0 - part(0.7, 0.75))
			attack = ease_out(part(0.7, 0.82))
			rattle = 0.035 if t > 0.72 else 0.0
		"moth":              # wings slam open across the whole screen
			pos = Vector3(0, 0.5, -dist - 2.2).lerp(near, ease_out(part(0.2, 0.55)))
			pos.y += sin(t * 17.0) * 0.05
			attack = 1.0
		"lurker":            # drops from the roof, head first
			var fall := pow(part(0.0, 0.34), 2.0)
			pos = Vector3(0, lerpf(1.9, 0.0, fall), -dist)
			if t > 0.34:
				pos = Vector3(0, sin(part(0.34, 0.55) * PI) * -0.12, -dist).lerp(near, ease_out(part(0.55, 0.66)))
			rot.z = PI * (1.0 - ease_out(part(0.42, 0.62)))
			attack = ease_out(part(0.4, 0.6))
		_:                   # night six: out of the dark, straight at you
			var come := pow(part(0.12, 0.42), 2.0)
			pos = Vector3(sin(t * 5.0) * 0.1 * (1.0 - come), -0.1, -dist - 2.0).lerp(near, come)
			rot.z = sin(t * 40.0) * 0.1 * come
			attack = ease_out(part(0.2, 0.42))
	rig.attack = attack
	box.position = pos + shake(rattle)
	box.rotation = rot
	box.scale = Vector3.ONE * size
	if limbs.has("HD"):
		limbs["HD"].rotation.x = -0.95 * maxf(sin(t * 15.0), 0.15)
	for n in limbs:
		if n.begins_with("W"):
			limbs[n].rotation.y = (1.0 if n[1] == "L" else -1.0) * (sin(t * 24.0) * 0.45)
		elif n.begins_with("E"):
			limbs[n].rotation.z = (1.0 if n[1] == "L" else -1.0) * (0.5 * (1.0 - attack) - 0.1 + sin(t * 40.0) * 0.08 * attack)
		elif n.begins_with("j"):
			if n.substr(1, 1) == "A":
				limbs[n].rotation.x = -0.35 * attack
		elif n.begins_with("C"):
			limbs[n].rotation.x = sin(t * 30.0 + int(n.substr(2)) * 2.0) * 0.5
