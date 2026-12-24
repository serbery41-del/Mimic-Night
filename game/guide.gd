extends Node3D
# the blue arrow: points the way to whatever needs you next

const Lib := preload("res://lib.gd")
const World := preload("res://world.gd")
const Store := preload("res://store.gd")
const Monsters := preload("res://monsters.gd")
const BLUE := Color(0.15, 0.55, 1.0)

var g
var arrow: Node3D
var words: Label3D
var mark: Label3D
var t := 0.0

# -> [place, what to do], or [] for nothing. Worked out by the host, per player.
static func target(g, p) -> Array:
	var jobs = g.jobs
	if g.over or not jobs:
		return []
	var driving: bool = jobs.driving and p == g.host
	if g.finale:
		if p.carry == "fuel":
			return [jobs.truck_use.pos, "Fuel the truck and GO"]
		if g.clock_wait <= 0.0:
			return [Monsters.CLOCK_POS, "Clock out!"]
		for d in g.dropped:
			if d.carry == "fuel":
				return [d.node.position, "Pick up the fuel"]
		return [Vector3(-3.1, 0.5, -4.4), "Get the fuel can"]
	if p.sanity < 30.0 and not driving:
		if g.money >= Store.ITEMS[0][2] and p.banned <= g.elapsed:
			return [Store.USE_AT, "Buy a drink at the market"]
		return [Vector3(0, 0, 8.0), "Step outside and breathe"]
	if not g.power:
		return [Vector3(-4.6, 1.4, -4.7), "Fix the lights"]
	if g.static_left > 0.0:
		return [Vector3(3.8, 1.3, -4.5), "Tune the radio"]
	var drop = jobs.drop
	if drop and not drop.done:
		var house: Array = World.HOUSES[drop.house]
		var door: Vector3 = house[0] + Vector3(0, 1.2, house[1] * 0.2)
		if p.carry == "parcel":
			return [jobs.truck_use.pos, "Load the parcel into the truck"]
		if drop.step == 2:
			if driving:
				return [door, "Drive to the %s house" % house[2]]
			if g.flat_dist(p.position, door) < 14.0:
				return [door, "Check who answered" if jobs.door_visit else "Knock on the door"]
			return [jobs.truck_use.pos, "Get in the truck"]
	if driving:
		return [jobs.HOME, "Drive back to the station"]
	if p.carry.begins_with("job"):
		for j in jobs.jobs:
			if j.get("id", "") == p.carry and j.step < j.to.size():
				return [j.to[j.step], j.put]
	if g.customer and g.customer.ready:
		if g.customer.channel == "counter":
			return [g.COUNTER_SPOT + Vector3(0, 1.3, 0), "Check the customer"]
		return [Vector3(7.0, 1.3, 1.0), "Check the drive-thru"]
	if p.carry != "":
		return []
	for d in g.dropped:
		return [d.node.position, "Pick up what you dropped"]
	# otherwise the closest job still waiting
	var best: Array = []
	var near := 1.0e9
	for u in g.uses:
		var say := ""
		if u.has("hjob") and not u.gone:
			say = u.hjob.t
		elif u.has("job") and u.job.step == u.trip and u.node.visible:
			say = u.job.take
		elif drop and drop.step == 0 and u.get("parcel", false):
			say = "Take the %s delivery" % drop.item.to_lower()
		if say == "":
			continue
		var d: float = g.flat_dist(u.pos, p.position)
		if d < near:
			near = d
			best = [u.pos, say]
	if best.is_empty() and drop and drop.step >= 3 and g.flat_dist(p.position, Vector3.ZERO) > 30.0:
		return [jobs.HOME, "Head back to the station"]
	if best.is_empty():
		return [g.COUNTER_SPOT + Vector3(0, 1.3, 0), "Wait at the counter"]
	return best

func _ready() -> void:
	arrow = Node3D.new()
	add_child(arrow)
	var m := StandardMaterial3D.new()
	m.albedo_color = BLUE
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 5
	var head := [Vector3(0, 0, -0.34), Vector3(-0.22, 0, -0.04), Vector3(0.22, 0, -0.04)]
	var tail := [Vector3(-0.08, 0, -0.04), Vector3(-0.08, 0, 0.28), Vector3(0.08, 0, 0.28), Vector3(-0.08, 0, -0.04), Vector3(0.08, 0, 0.28), Vector3(0.08, 0, -0.04)]
	var verts := PackedVector3Array(head + tail)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = Vector3.ONE * 0.75
	arrow.add_child(mi)
	words = Lib.label(self, Vector3.ZERO, "", 0.0018, Color(0.6, 0.82, 1.0), 0.0, true)
	mark = Lib.label(self, Vector3.ZERO, "▼", 0.008, BLUE, 0.0, true)
	for n in [arrow, words, mark]:
		n.visible = false

func _process(delta: float) -> void:
	t += delta
	var p = g.player
	var show: bool = not g.over and not g.cutscene and p and not p.frozen and g.ui.settings.guide and g.guide_data.size() == 2
	if not show:
		arrow.visible = false
		words.visible = false
		mark.visible = false
		return
	var at: Vector3 = g.guide_data[0]
	var far: float = g.flat_dist(p.position, at)
	var next: Vector3 = g.route(p.position, at)        # through the doors, not the walls
	if g.flat_dist(p.position, next) < 0.5:
		next = at
	var ahead: Vector3 = -p.camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var dir: Vector3 = next - p.position
	dir.y = 0.0
	var close_enough: bool = far < 30.0
	arrow.visible = close_enough and far > 2.2
	words.visible = close_enough and p.current_use == null      # never over the E prompt
	if p.current_use != null:
		arrow.visible = false
	mark.visible = close_enough
	arrow.position = p.position + ahead * 2.4 + Vector3(0, 0.35, 0)
	if arrow.visible and dir.length() > 0.05:
		arrow.rotation.y = atan2(-dir.x, -dir.z)
	words.position = arrow.position + Vector3(0, 0.2, 0)
	words.text = "%s  -  %d m" % [g.guide_data[1], int(far)] if far > 2.2 else g.guide_data[1]
	mark.position = Vector3(at.x, minf(at.y + 1.1, 2.9) + sin(t * 4.0) * 0.1, at.z)
	mark.visible = close_enough and far > 1.6
