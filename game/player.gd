extends CharacterBody3D
# first person controller. In co-op the host also keeps a `remote` one for the friend.

const Lib := preload("res://lib.gd")
const Wardrobe := preload("res://wardrobe.gd")
var skin: Array = [0, 0, 0, 0, 0, 0]
var riding := false
var bike: Node3D
const BLADE_POS := Vector3(0.36, -0.52, -0.66)
const BLADE_ROT := Vector3(-0.38, -0.25, 0.22)
var blade: Node3D
var gadget: Node3D           # camera / flare gun / hot sauce
var game
var head: Node3D
var camera: Camera3D
var torch: SpotLight3D
var hands: Node3D
var stamina := 1.0
var sensitivity := 1.0
var bob_time := 0.0
var shake := 0.0
var frozen := false
var driving := false
var remote := false
var peer_id := 0             # co-op, on the host: which computer this player is
var slot := 1                # 1 is the host, 2-4 the others
var prompt := ""             # what their screen should offer
var inspect = null           # whose ID they are looking at
var undo := Callable()       # puts back what they're carrying if they disconnect
var shape: CollisionShape3D
# what this player is doing right now (each player in co-op has their own)
var carry := ""
var tool := ""
var held: Array = []         # [model or item, size, offset] of what is in the hands
var swinging := false
var current_use = null
var holding := false
var cooldown := 0.0
var motion := 0.0            # how much noise your feet are making
var mic := 0.0
var voice_p: AudioStreamPlayer3D     # co-op proximity voice, created on first chunk
var voice_g: AudioStreamGenerator

# somebody else's voice; distance decides how loud it is
func hear(data: PackedByteArray) -> void:
	if data.size() < 2:
		return
	if not voice_p:
		voice_g = AudioStreamGenerator.new()
		voice_g.mix_rate = 22050.0
		voice_p = AudioStreamPlayer3D.new()
		voice_p.stream = voice_g
		voice_p.unit_size = 2.0
		voice_p.max_distance = 30.0
		voice_p.position = Vector3(0, 1.6, 0)
		add_child(voice_p)
		voice_p.play()
	var frames := PackedVector3Array()
	frames.resize(data.size() / 2)
	for i in frames.size():
		var v := data[i * 2] | (data[i * 2 + 1] << 8)
		if v >= 32768:
			v -= 65536
		frames[i] = Vector3(v / 32768.0, v / 32768.0, 0)
	voice_g.push_buffer(frames)
var sway := Vector2.ZERO
var hands_home := Vector3(0.38, -0.42, -0.7)
var avatar: Node3D
var crouching := false
var bob := true
var sanity := 100.0
var banned := 0.0            # thrown out of the market until this time

var dip := 0.0
var run_pose := 0.0

func _ready() -> void:
	set_meta("static", true)
	var cs := CollisionShape3D.new()
	shape = cs
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	head = Node3D.new()
	head.position.y = 1.55
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 84
	camera.near = 0.05
	camera.far = 170.0
	head.add_child(camera)
	if not remote:
		camera.make_current()
	torch = SpotLight3D.new()
	torch.spot_range = 14.0
	torch.spot_angle = 30.0
	torch.light_energy = 2.2
	torch.light_color = Color(1.0, 0.94, 0.8)
	torch.visible = false
	camera.add_child(torch)
	hands = Node3D.new()
	hands.position = hands_home
	camera.add_child(hands)
	gadget = Node3D.new()
	camera.add_child(gadget)
	blade = Node3D.new()
	blade.position = BLADE_POS
	blade.rotation = BLADE_ROT
	blade.visible = false
	camera.add_child(blade)
	Lib.model("sword", blade, Vector3(0, -0.17, 0), 0.0, 0.62)
	if remote:                       # the friend is a body in the world, not a camera
		collision_layer = 0
		collision_mask = 0
		camera.visible = false
		avatar = Wardrobe.build(self, skin, Vector3.ZERO, PI)
		var tag := Lib.label(self, Vector3(0, 2.15, 0), "FRIEND", 0.003, Color(0.5, 0.9, 1.0), 0.0, true)
		tag.name = "Tag"

func set_skin(s: Array) -> void:
	if s == skin or not remote:
		skin = s
		return
	skin = s
	avatar.queue_free()
	avatar = Wardrobe.build(self, skin, Vector3.ZERO, PI)

# the handlebars you see while riding
func ride(on: bool) -> void:
	riding = on
	hands.visible = not on
	if not bike:
		bike = Node3D.new()
		camera.add_child(bike)
		bike.position = Vector3(0, -0.62, -0.8)
		Lib.box(bike, Vector3.ZERO, Vector3(0.78, 0.04, 0.04), Color(0.6, 0.62, 0.68), false)
		Lib.box(bike, Vector3(0, -0.2, 0), Vector3(0.1, 0.4, 0.08), Color(0.85, 0.15, 0.2), false)
		for s in [-1, 1]:
			Lib.box(bike, Vector3(s * 0.36, 0, 0), Vector3(0.14, 0.07, 0.07), Color(0.08, 0.08, 0.1), false)
		Lib.box(bike, Vector3(0, 0.03, -0.02), Vector3(0.14, 0.09, 0.08), Color(0.95, 0.9, 0.6), false, true)
	bike.visible = on

func hold(file: String, size := 1.0, offset := Vector3.ZERO) -> void:
	for c in hands.get_children():
		c.free()
	held = [] if file == "" else [file, size, offset]
	if file != "":
		var n := Lib.model(file, hands, offset, 0.0, size)
		n.scale *= 0.3
		n.create_tween().tween_property(n, "scale", Vector3.ONE * size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func crouch(on: bool) -> void:
	if on == crouching:
		return
	crouching = on
	var cap: CapsuleShape3D = shape.shape
	cap.height = 1.1 if on else 1.7
	shape.position.y = cap.height / 2.0
	if remote:
		head.position.y = 0.95 if on else 1.55
		if avatar:
			avatar.create_tween().tween_property(avatar, "scale:y", 0.68 if on else 1.0, 0.18).set_trans(Tween.TRANS_QUAD)

func look_at_point(p: Vector3) -> void:
	var d := p - (global_position + Vector3(0, head.position.y, 0))
	rotation.y = atan2(-d.x, -d.z)
	head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())

func _input(event: InputEvent) -> void:
	if frozen or remote:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V and game:
		if riding:
			ride(false)
		elif game.zone(position) == "out" and not crouching:
			ride(true)
			Lib.play(self, "car", -10.0, 1.8)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * 0.0025 * sensitivity
		head.rotation.x = clampf(head.rotation.x - event.relative.y * 0.0025 * sensitivity, -1.4, 1.4)
		sway = (sway - event.relative * 0.0004).limit_length(0.06)

func _physics_process(delta: float) -> void:
	cooldown -= delta
	if remote:
		return
	motion = maxf(motion - delta * 1.5, 0.0)
	if driving:
		shake = maxf(shake - delta, 0.0)
		camera.position = Vector3(0, sin(Time.get_ticks_msec() * 0.03) * 0.006, 0)
		camera.rotation.z = 0.0
		return
	var input := Vector2.ZERO
	if not frozen:
		input = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()
	crouch(not frozen and Input.is_physical_key_pressed(KEY_CTRL))
	var sprint := Input.is_physical_key_pressed(KEY_SHIFT) and not crouching and stamina > 0.05 and input != Vector2.ZERO
	stamina = clampf(stamina + (-0.28 if sprint else 0.18) * delta, 0.0, 1.0)
	if riding and (crouching or not game or game.zone(position) != "out"):
		ride(false)
	var speed := 6.6 if sprint else (2.0 if crouching else 4.0)
	if riding:
		speed = 13.0 if sprint else 10.0
		bike.rotation.z = lerpf(bike.rotation.z, -input.x * 0.18, minf(1.0, delta * 8.0))
	head.position.y = lerpf(head.position.y, 0.95 if crouching else 1.55, minf(1.0, delta * 10.0))
	var dir := basis * Vector3(input.x, 0, input.y)
	velocity.x = move_toward(velocity.x, dir.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 30.0 * delta)
	velocity.y = velocity.y - 18.0 * delta if not is_on_floor() else 0.0
	move_and_slide()
	if input != Vector2.ZERO:
		motion = maxf(motion, 0.9 if sprint else (0.08 if crouching else 0.45))
		var before := sin(bob_time)
		bob_time += delta * speed * 2.6
		if before > 0.0 and sin(bob_time) <= 0.0 and not crouching and not riding:
			var outside: bool = game != null and game.zone(position) == "out"
			Lib.play(self, ("gravel" if outside else "step") + ("1" if randf() < 0.5 else "2"), -14.0, randf_range(0.85, 1.1))
	shake = maxf(shake - delta, 0.0)
	camera.position = Vector3(randf_range(-1, 1) * shake * 0.08, (sin(bob_time) * 0.018 if bob else 0.0) + randf_range(-1, 1) * shake * 0.08, 0)
	# lean into strafes, widen the view when sprinting, let the hands lag behind
	camera.rotation.z = lerpf(camera.rotation.z, -input.x * 0.022, minf(1.0, delta * 8.0))
	camera.fov = lerpf(camera.fov, 82.0 if sprint else 75.0, minf(1.0, delta * 6.0))
	sway = sway.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
	var bob := Vector3(cos(bob_time * 0.5) * 0.012, absf(sin(bob_time)) * 0.014, 0) if input != Vector2.ZERO else Vector3(0, sin(Time.get_ticks_msec() * 0.0018) * 0.006, 0)
	dip = move_toward(dip, -velocity.y, delta * 30.0) if not is_on_floor() else lerpf(dip, 0.0, minf(1.0, delta * 9.0))
	run_pose = lerpf(run_pose, 1.0 if sprint else 0.0, minf(1.0, delta * 7.0))
	var off := Vector3(sway.x, -sway.y - run_pose * 0.07 - clampf(dip * 0.02, 0.0, 0.08), run_pose * 0.04) + bob * (1.0 + run_pose)
	hands.rotation = Vector3(-run_pose * 0.25 + sway.y * 1.5, sway.x * 2.0, sway.x * 1.5 - input.x * 0.05 + run_pose * sin(bob_time * 0.5) * 0.08)
	hands.position = hands_home + off
	if not swinging:
		blade.position = BLADE_POS + off
	if VIEW_HOME.has(tool):
		gadget.position = gadget.position.lerp(VIEW_HOME[tool] + off, minf(1.0, delta * 14.0))

const VIEW_HOME := {"camera": Vector3(0.24, -0.34, -0.55), "flare": Vector3(0.28, -0.38, -0.55), "sauce": Vector3(0.3, -0.42, -0.6), "whip": Vector3(0.3, -0.36, -0.6)}
