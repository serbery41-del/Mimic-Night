extends RefCounted
# turns a many-part model into a few merged meshes (cheap to draw) with a heavy outline

const Meta := preload("res://models_meta.gd")
const FMT := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
static var raw := {}
static var cache := {}
static var mats := {}
static var line_range := 18.0
static var joints := {}     # file -> {group: pivot}
const HANDS := ["talons", "hands", "cuffs", "needles", "glove", "saw", "sawteeth", "grip", "gore", "pole", "blade", "blood", "haft", "axe", "switches"]
const FEET := ["feet", "toes", "hooves", "shoes", "boots"]

static func material(kind: String) -> Material:
	if not mats.has(kind):
		if kind == "line":
			var sm := ShaderMaterial.new()
			sm.shader = load("res://outline.gdshader")
			mats[kind] = sm
		elif kind == "solid":
			var sm := ShaderMaterial.new()
			sm.shader = load("res://solid.gdshader")
			mats[kind] = sm
		else:
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 0.75
			if kind == "glow":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if kind == "glass":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.roughness = 0.1
			mats[kind] = m
	return mats[kind]

# read the glb once: list of parts per limb group
static func parts(file: String) -> Dictionary:
	if raw.has(file):
		return raw[file]
	var root: Node = load("res://models/%s.glb" % file).instantiate()
	var meta: Array = Meta.META.get(file, [Vector3.ONE, Vector3.ZERO, 0.0, {}])
	var fit := Transform3D(Basis.from_scale(meta[0]) * Basis(Vector3.UP, meta[2]), meta[1])
	var out := {}
	var todo: Array = [[root, fit]]
	while not todo.is_empty():
		var item: Array = todo.pop_back()
		var n: Node = item[0]
		var x: Transform3D = item[1]
		if n is Node3D and n != root:
			x = x * (n as Node3D).transform
		for c in n.get_children():
			todo.append([c, x])
		if not n is MeshInstance3D:
			continue
		var nm := String(n.name)
		var head := nm.get_slice("_", 0)
		var group := head if "_" in nm and meta[3].has(head) else ""
		var split_side := ""
		if Meta.AUTO.has(file):
			group = ""
			if head.length() in [2, 3] and head.substr(0, 1) in ["A", "L", "C", "E", "H", "B"] and "_" in nm:
				group = head
				if head.begins_with("B"):
					group = "W" + head.substr(1) + "0"
			elif (nm.begins_with("arm") and nm.length() == 4) or (nm.begins_with("hand") and nm.length() == 5):
				group = "A" + nm.right(1)
			elif nm.begins_with("leg") and nm.length() == 4:
				group = "L" + nm.right(1)
			elif nm in HANDS or nm == "arms":
				split_side = "A"
			elif nm in FEET:
				split_side = "L"
		for i in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(i)
			var m: BaseMaterial3D = n.mesh.surface_get_material(i)
			var kind := "glow" if m.emission_enabled else ("glass" if m.albedo_color.a < 0.95 else "solid")
			var v: PackedVector3Array = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var nb := x.basis.inverse().transposed()
			var nn := PackedVector3Array()
			for k in a[Mesh.ARRAY_NORMAL]:
				nn.append((nb * k).normalized())
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			# averaged normals for the outline; thinner lines on tiny things
			var sum := {}
			var box := AABB(v[0], Vector3.ZERO)
			for k in v.size():
				var key := v[k].snapped(Vector3.ONE * 0.001)
				sum[key] = sum.get(key, Vector3.ZERO) + nn[k]
				box = box.expand(v[k])
			var thick := clampf(box.get_longest_axis_size() / 0.22, 0.25, 1.0)
			var smooth := PackedFloat32Array()
			smooth.resize(v.size() * 3)
			for k in v.size():
				var s: Vector3 = (sum[v[k].snapped(Vector3.ONE * 0.001)] as Vector3).normalized() * thick
				smooth[k * 3] = s.x
				smooth[k * 3 + 1] = s.y
				smooth[k * 3 + 2] = s.z
			var part := {"v": v, "n": nn, "i": ix, "s": smooth, "kind": kind, "color": m.albedo_color, "held": split_side != "" or nm.begins_with("hand") or nm.ends_with("hand")}
			if split_side == "":
				if not out.has(group):
					out[group] = []
				out[group].append(part)
			else:      # one mesh for both hands: share it out by side
				for side in ["L", "R"]:
					var keep := PackedInt32Array()
					for t in range(0, ix.size(), 3):
						if (v[ix[t]].x < 0.0) == (side == "L"):
							keep.append_array(ix.slice(t, t + 3))
					if keep.is_empty():
						continue
					var half := part.duplicate()
					half.i = keep
					var g2: String = split_side + side
					if not out.has(g2):
						out[g2] = []
					out[g2].append(half)
	root.free()
	if Meta.AUTO.has(file):
		joints[file] = find_joints(out)
	raw[file] = out
	return out

# shoulders and hips are the top of each limb; wings and ears turn where they meet the body
static func find_joints(out: Dictionary) -> Dictionary:
	var rig := {}
	for group in out:
		if group == "":
			continue
		if group == "HD":
			rig[group] = Vector3(0, 1.12, -0.28)
			continue
		var pts := PackedVector3Array()
		for p in out[group]:
			if not p.held:
				for i in p.i:
					pts.append(p.v[i])
		if pts.is_empty():
			for p in out[group]:
				for i in p.i:
					pts.append(p.v[i])
		var kind: String = group.substr(0, 1)
		var score := func(v: Vector3) -> float: return v.y if kind in ["A", "L"] else -absf(v.x)
		var best := -INF
		var worst := INF
		for v in pts:
			best = maxf(best, score.call(v))
			worst = minf(worst, score.call(v))
		var sum := Vector3.ZERO
		var n := 0
		for v in pts:
			if score.call(v) >= best - (best - worst) * 0.07:
				sum += v
				n += 1
		rig[group] = sum / maxi(n, 1)
	return rig

# cut an arm or leg at the middle so it can bend. Returns [upper, lower, joint]
static func bend(list: Array, pivot: Vector3) -> Array:
	var low := pivot.y
	for p in list:
		if not p.held:
			for i in p.i:
				low = minf(low, p.v[i].y)
	var cut := lerpf(pivot.y, low, 0.5)
	var upper: Array = []
	var lower: Array = []
	var sum := Vector3.ZERO
	var n := 0
	for p in list:
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		var ix: PackedInt32Array = p.i
		var mid := 0.0
		if p.held:
			for i in ix:
				mid += p.v[i].y
			mid /= maxi(ix.size(), 1)
		for t in range(0, ix.size(), 3):
			var y: float = mid if p.held else (p.v[ix[t]].y + p.v[ix[t + 1]].y + p.v[ix[t + 2]].y) / 3.0
			if y >= cut:
				a.append_array(ix.slice(t, t + 3))
			else:
				b.append_array(ix.slice(t, t + 3))
		for i in ix:
			if not p.held and absf(p.v[i].y - cut) < 0.07:
				sum += p.v[i]
				n += 1
		for pair in [[a, upper], [b, lower]]:
			if not pair[0].is_empty():
				var half: Dictionary = p.duplicate()
				half.i = pair[0]
				pair[1].append(compact(half))
	var joint := sum / n if n > 0 else Vector3(pivot.x, cut, pivot.z)
	return [upper, lower, joint]

# drop the vertices a half no longer uses
static func compact(p: Dictionary) -> Dictionary:
	var map := {}
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var s := PackedFloat32Array()
	var ix := PackedInt32Array()
	for i in p.i:
		if not map.has(i):
			map[i] = v.size()
			v.append(p.v[i])
			nn.append(p.n[i])
			s.append_array(p.s.slice(i * 3, i * 3 + 3))
		ix.append(map[i])
	p.v = v
	p.n = nn
	p.s = s
	p.i = ix
	return p

# merge one group; tint swaps placeholder colours (customer clothes, car paint)
static func merge(list: Array, origin: Vector3, tint: Array) -> Array:
	var by := {}
	for p in list:
		var col: Color = p.color
		for t in tint:
			var key: Color = t[0]
			if absf(col.r - key.r) + absf(col.g - key.g) + absf(col.b - key.b) < 0.06:
				col = Color(t[1], col.a)
				break
		if not by.has(p.kind):
			by[p.kind] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array(), PackedFloat32Array()]
		var d: Array = by[p.kind]
		var base: int = d[0].size()
		for v in p.v:
			d[0].append(v - origin)
			d[2].append(col)
		d[1].append_array(p.n)
		for i in p.i:
			d[3].append(base + i)
		d[4].append_array(p.s)
	var mesh := ArrayMesh.new()
	var line := ArrayMesh.new()
	for kind in by:
		var d: Array = by[kind]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = d[0]
		a[Mesh.ARRAY_NORMAL] = d[1]
		a[Mesh.ARRAY_COLOR] = d[2]
		a[Mesh.ARRAY_INDEX] = d[3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(kind))
		if kind == "solid":
			a[Mesh.ARRAY_CUSTOM0] = d[4]
			line.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FMT)
			line.surface_set_material(0, material("line"))
	return [mesh, line if line.get_surface_count() > 0 else null]

static func instance(parent: Node3D, pair: Array) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = pair[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	if pair[1]:
		var o := MeshInstance3D.new()
		o.mesh = pair[1]
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visibility_range_end = line_range
		mi.add_child(o)

# fill `body` with the model; returns the limb pivots by name
static func fill(body: Node3D, file: String, tint: Array) -> Dictionary:
	var key := file + str(tint)
	if not cache.has(key):
		var p := parts(file)
		var rig: Dictionary = joints[file] if Meta.AUTO.has(file) else (Meta.META[file][3] if Meta.META.has(file) else {})
		var built := {}
		for group in p:
			var at: Vector3 = rig.get(group, Vector3.ZERO)
			if group.length() == 2 and group.substr(0, 1) in ["A", "L"]:
				var cut := bend(p[group], at)
				built[group] = {"at": at, "mesh": merge(cut[0], at, tint) if not cut[0].is_empty() else [], "low": merge(cut[1], cut[2], tint) if not cut[1].is_empty() else [], "joint": cut[2]}
			else:
				built[group] = {"at": at, "mesh": merge(p[group], at, tint), "low": []}
		if cache.size() > 90:          # keep memory flat over a long session
			cache.clear()
		cache[key] = built
	var limbs := {}
	for group in cache[key]:
		var d: Dictionary = cache[key][group]
		var at: Node3D = body
		if group != "":
			at = Node3D.new()
			at.name = group
			at.position = d.at
			body.add_child(at)
			limbs[group] = at
		if not d.mesh.is_empty():
			instance(at, d.mesh)
		if not d.low.is_empty():
			var j := Node3D.new()
			j.position = d.joint - d.at
			at.add_child(j)
			limbs["j" + group] = j
			instance(j, d.low)
	return limbs
