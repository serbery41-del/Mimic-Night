extends RefCounted
# run once after the world is built: stop drawing what is too small or too far to see.
# Characters and glowing things are left alone, so nothing creepy pops out of view.

static func world(root: Node, line_range: float) -> void:
	for n in root.find_children("*", "Node3D", true, false):
		if _is_actor(n, root):
			continue
		if n is OmniLight3D:
			n.distance_fade_enabled = true
			n.distance_fade_begin = 30.0
			n.distance_fade_length = 10.0
			continue
		if not n is MeshInstance3D or not n.mesh:
			continue
		var m: Material = n.mesh.surface_get_material(0) if n.mesh.get_surface_count() > 0 else null
		if m is StandardMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue
		if m is ShaderMaterial and m.shader.resource_path.ends_with("outline.gdshader"):
			n.visibility_range_end = line_range
			continue
		var size: float = (n.mesh.get_aabb().size * n.global_basis.get_scale()).length()
		if size < 0.6:
			n.visibility_range_end = 20.0
		elif size < 1.6:
			n.visibility_range_end = 36.0
		if size < 0.9:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _is_actor(n: Node, root: Node) -> bool:
	while n and n != root:
		if n is CharacterBody3D or n.name == &"Rig" or n.has_node("Rig"):
			return true
		n = n.get_parent()
	return false
