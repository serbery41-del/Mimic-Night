extends RefCounted
# shared helpers: models, sounds, simple geometry

const Rig := preload("res://rig.gd")
const Mesher := preload("res://mesher.gd")
const Batch := preload("res://batch.gd")
static var sounds := {}
static var mats := {}
static var on_sound: Callable      # co-op: the host tells the friend what it heard

static func model(file: String, parent: Node, pos := Vector3.ZERO, yaw := 0.0, size := 1.0, tint: Array = []) -> Node3D:
	var n := Node3D.new()
	var body := Rig.new()
	body.name = "Rig"
	n.set_meta("mk", ["m", file, tint])
	n.add_child(body)
	body.limbs = Mesher.fill(body, file, tint)
	body.set_process(not body.limbs.is_empty())
	body.reach = file in ["mimic_true", "long_man", "listener", "bear", "wendigo", "mummy"]
	body.dress(file)
	if not body.limbs.is_empty():
		n.add_child(blob())
	parent.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n

static var blob_mesh: QuadMesh

static func blob() -> MeshInstance3D:
	if not blob_mesh:
		var grad := Gradient.new()
		grad.set_color(0, Color(0, 0, 0, 0.55))
		grad.set_color(1, Color(0, 0, 0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blob_mesh = QuadMesh.new()
		blob_mesh.size = Vector2(1.1, 1.1)
		blob_mesh.orientation = PlaneMesh.FACE_Y
		blob_mesh.material = m
	var mi := MeshInstance3D.new()
	mi.name = "Blob"
	mi.mesh = blob_mesh
	mi.position.y = 0.045
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func mat(color: Color, glow := false) -> StandardMaterial3D:
	var key := color.to_html() + str(glow)
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[key] = m
	return mats[key]

static func box(parent: Node, pos: Vector3, size: Vector3, color: Color, solid := true, glow := false) -> Node3D:
	var b := Batch.new()
	b.box(Vector3.ZERO, size, color)
	var mi := b.commit(parent, glow)
	mi.position = pos
	if solid:
		collider(parent, pos, size)
	return mi

static func collider(parent: Node, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	body.position = pos

static func ball(parent: Node, pos: Vector3, r: float, color: Color, glow := false, squash := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	s.material = mat(color, glow)
	mi.mesh = s
	mi.set_meta("mk", ["ball", r, color, glow])
	mi.scale = squash
	parent.add_child(mi)
	mi.position = pos
	return mi

static func stream(name: String) -> AudioStream:
	if not sounds.has(name):
		var path := "res://sfx/%s.ogg" % name
		sounds[name] = load(path if ResourceLoader.exists(path) else "res://sfx/%s.wav" % name)
	return sounds[name]

static func play(parent: Node, name: String, db := 0.0, pitch := 1.0) -> void:
	if on_sound.is_valid():
		on_sound.call(parent, null, name, db, pitch)
	var a := AudioStreamPlayer.new()
	a.stream = stream(name)
	a.volume_db = db
	a.pitch_scale = pitch
	parent.add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

static func play_at(parent: Node, pos: Vector3, name: String, db := 0.0, pitch := 1.0) -> void:
	if on_sound.is_valid():
		on_sound.call(parent, pos, name, db, pitch)
	var a := AudioStreamPlayer3D.new()
	a.stream = stream(name)
	a.volume_db = db
	a.pitch_scale = pitch
	a.unit_size = 5.0
	parent.add_child(a)
	a.position = pos
	a.finished.connect(a.queue_free)
	a.play()

static func loop(parent: Node, name: String, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	var s = stream(name).duplicate()
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	a.stream = s
	a.volume_db = db
	parent.add_child(a)
	a.play()
	return a

static func label(parent: Node, pos: Vector3, s: String, px := 0.008, color := Color.WHITE, yaw := 0.0, billboard := false) -> Label3D:
	var l := Label3D.new()
	l.set_meta("mk", ["label", s, px, color, billboard])
	l.text = s
	l.font_size = 64
	l.outline_size = 16
	l.pixel_size = px
	l.modulate = color
	l.double_sided = billboard
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
	parent.add_child(l)
	l.position = pos
	l.rotation.y = yaw
	return l
