extends RefCounted
# merges many coloured rounded boxes into one mesh, with a heavy outline

const FACES := [[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
var s := PackedFloat32Array()       # outline direction and thickness
var list: Array = []                 # what went in, so co-op can rebuild it

func box(pos: Vector3, size: Vector3, color: Color) -> void:
	list.append([pos, size, color])
	var h := size * 0.5
	var least := minf(size.x, minf(size.y, size.z))
	var r := minf(0.07, least * 0.32) if least > 0.05 and maxf(size.x, maxf(size.y, size.z)) >= 0.35 else 0.0
	var thick := 0.0 if least < 0.06 or maxf(size.x, maxf(size.y, size.z)) < 0.14 else clampf(least / 0.2, 0.45, 1.0)
	var inner := h - Vector3.ONE * r
	for f in FACES:
		var at := v.size()
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		var hu := absf(u.dot(h))
		var hw := absf(w.dot(h))
		var us := [-hu, -hu + r, hu - r, hu] if r > 0.0 else [-hu, hu]
		var ws := [-hw, -hw + r, hw - r, hw] if r > 0.0 else [-hw, hw]
		for a in us:
			for b in ws:
				var p: Vector3 = f[0] * h + u * a + w * b
				var core := p.clamp(-inner, inner)
				var normal: Vector3 = (p - core).normalized() if r > 0.0 else f[0]
				v.append(pos + core + normal * r if r > 0.0 else pos + p)
				n.append(normal)
				c.append(color)
				var line := (normal if r > 0.0 else p.sign().normalized()) * thick
				s.append(line.x)
				s.append(line.y)
				s.append(line.z)
		var count := ws.size()
		for i in us.size() - 1:
			for j in count - 1:
				var q := at + i * count + j
				ix.append_array(PackedInt32Array([q, q + 1, q + count + 1, q, q + count + 1, q + count]))

func commit(parent: Node, glow := false) -> MeshInstance3D:
	if v.is_empty():
		return null
	var Mesher = load("res://mesher.gd")
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, Mesher.material("glow" if glow else "solid"))
	var line: ArrayMesh = null
	if not glow:
		a[Mesh.ARRAY_CUSTOM0] = s
		line = ArrayMesh.new()
		line.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesher.FMT)
		line.surface_set_material(0, Mesher.material("line"))
	var mi := MeshInstance3D.new()
	mi.set_meta("mk", ["batch", list, glow])
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if glow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	if line:
		var o := MeshInstance3D.new()
		o.mesh = line
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(o)
	return mi
