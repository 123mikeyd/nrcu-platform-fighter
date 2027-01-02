extends SceneTree
# godot --headless --path . -s res://tools/guardian_dump.gd -- <res path of glb> [...]
# Prints the node tree, skeleton bones/rests and mesh facts of a guardian GLB.
func _initialize() -> void:
	for path in OS.get_cmdline_user_args():
		var scene = load(path)
		if scene == null: print("MISSING ", path); continue
		var node = scene.instantiate(); root.add_child(node)
		print("== ", path)
		_walk(node, 0)
		for sk in node.find_children("*", "Skeleton3D", true, false):
			print("bones ", sk.get_bone_count(), " skeleton xf ", sk.transform)
			for i in sk.get_bone_count():
				var r: Transform3D = sk.get_bone_global_rest(i)
				print("  %2d %-24s parent=%-3d origin=%s x=%s y=%s" % [i, sk.get_bone_name(i), sk.get_bone_parent(i), r.origin.snappedf(0.0001), r.basis.x.snappedf(0.001), r.basis.y.snappedf(0.001)])
		node.queue_free()
	quit()
func _walk(n: Node, depth: int) -> void:
	var extra := ""
	if n is Node3D: extra = " pos=%s scale=%s vis=%s" % [n.position.snappedf(0.001), n.scale.snappedf(0.001), n.visible]
	if n is MeshInstance3D:
		var m: Mesh = n.mesh
		extra += " surfaces=%d aabb=%s skin=%s skel=%s" % [m.get_surface_count(), m.get_aabb(), n.skin != null, n.skeleton]
		for i in m.get_surface_count():
			var mat = m.surface_get_material(i)
			var arr = m.surface_get_arrays(i)
			extra += " [surf %d verts=%d mat=%s" % [i, arr[Mesh.ARRAY_VERTEX].size(), mat.resource_name if mat else "none"]
			if mat is BaseMaterial3D:
				extra += " albedo=%s tex=%s emis=%s normal=%s cull=%d transp=%d" % [mat.albedo_color, mat.albedo_texture != null, mat.emission_enabled, mat.normal_enabled, mat.cull_mode, mat.transparency]
			extra += "]"
	print("  ".repeat(depth), n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children(): _walk(c, depth + 1)
