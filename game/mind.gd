extends Node3D
# sanity. The night wears it down; very low, you start seeing things that are not there.

const Lib := preload("res://lib.gd")
const Book := preload("res://book.gd")
const LOW := 30.0

var g
var wait := 2.0
var ghost: Node3D
var age := 0.0
var told := false
var shade: StandardMaterial3D

# the host works out every player's sanity
static func drain(g, p, delta: float) -> void:
	if g.zone(p.position) == "out":
		p.sanity = minf(100.0, p.sanity + 3.5 * delta)    # fresh air
		return
	if g.zone(p.position) == "grocer":
		return                                            # bright and safe in there
	var d: float = 0.16 + g.night * 0.025
	if not g.power:
		d += 0.55
	for m in g.monsters:
		if m.type != "static" and m.type != "biter" and is_instance_valid(m.node) and g.flat_dist(m.node.global_position, p.position) < 8.0:
			d += 0.8
			break
	p.sanity = maxf(0.0, p.sanity - d * delta)

# the ghosts are only in your own head, so each computer makes its own
func _physics_process(delta: float) -> void:
	var p = g.player
	if g.over or g.cutscene or not p:
		return
	var low: bool = p.sanity < LOW
	if low and not told:
		told = true
		g.ui.hint("You're seeing things. Step outside, or buy something at the market across the road.", 6.0)
	elif p.sanity > LOW + 15.0:
		told = false
	if is_instance_valid(ghost):
		age += delta
		var to: Vector3 = p.position - ghost.position
		to.y = 0.0
		ghost.position += to.normalized() * 0.8 * delta
		ghost.rotation.y = atan2(to.x, to.z)
		ghost.visible = fmod(age, 1.3) > 0.12 and low
		if to.length() < 2.0 or age > 6.0 or not low:
			if to.length() < 2.0:
				Lib.play(g.ui, "breath", 0.0, 0.6)
			ghost.queue_free()
		return
	if not low:
		return
	wait -= delta
	if wait <= 0.0:
		wait = lerpf(2.5, 8.0, p.sanity / LOW)
		appear(p)

# a pale copy of something that really hunts tonight
func appear(p) -> void:
	var pool: Array = Book.NIGHT[g.night]
	var file: String = Book.PAGES[pool[randi() % pool.size()]][1]
	var ahead: Vector3 = -p.global_basis.z
	var at := Vector3.ZERO
	for i in 8:       # somewhere you can see it, not behind a wall
		var dir := ahead.rotated(Vector3.UP, randf_range(-0.55, 0.55))
		var from: Vector3 = p.position + Vector3(0, 1.2, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * randf_range(5.0, 9.0))
		q.exclude = [p.get_rid()]
		var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
		var far: float = from.distance_to(hit.position) - 0.6 if hit else from.distance_to(q.to)
		if far > 2.8:
			at = p.position + dir * far
			break
	if at == Vector3.ZERO:
		wait = 0.5
		return
	ghost = Lib.model(file, g, Vector3(at.x, 0, at.z))
	ghost.set_meta("static", true)        # never copied to the other players
	ghost.remove_meta("mk")
	fade(ghost)
	age = 0.0
	Lib.play(g.ui, ["breath", "weird", "laugh"][randi() % 3], -4.0, 0.55)

func fade(n: Node) -> void:
	if not shade:
		shade = StandardMaterial3D.new()
		shade.albedo_color = Color(0.6, 0.85, 1.0, 0.34)
		shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = shade
			for line in c.get_children():     # no black outline on a ghost
				line.queue_free()
		else:
			fade(c)

# hit it and it is gone
func banish() -> void:
	if is_instance_valid(ghost) and g.looking_at(ghost.position + Vector3(0, 1.2, 0), 0.85):
		ghost.queue_free()
