class_name LowPoly

# Flat shading for low-poly looks: every triangle gets one normal, so the faces
# of a 10-sided cylinder read as 10 flat sides instead of a smooth tube.

# Swaps the mesh of every MeshInstance3D under root for a flat-shaded copy
static func flatten(root: Node) -> void:
	var done: Dictionary = {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		if not done.has(instance.mesh):
			done[instance.mesh] = flat_mesh(instance.mesh)
		instance.mesh = done[instance.mesh]

static func flat_mesh(mesh: Mesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		# meshes without an index array (e.g. already flattened ones) list each triangle's vertices in turn
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			indices = PackedInt32Array(range(vertices.size()))
		var out_vertices := PackedVector3Array()
		var out_normals := PackedVector3Array()
		for i in range(0, indices.size() - 2, 3):
			var a: Vector3 = vertices[indices[i]]
			var b: Vector3 = vertices[indices[i + 1]]
			var c: Vector3 = vertices[indices[i + 2]]
			var normal: Vector3 = (b - a).cross(c - a).normalized()
			# keep facing the same way as the original smooth normals
			var smooth: Vector3 = normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]
			if normal.dot(smooth) < 0:
				normal = -normal
			out_vertices.append_array([a, b, c])
			out_normals.append_array([normal, normal, normal])
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = out_vertices
		out[Mesh.ARRAY_NORMAL] = out_normals
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		var material: Material = mesh.surface_get_material(surface)
		if material == null and mesh is PrimitiveMesh:
			material = (mesh as PrimitiveMesh).material
		result.surface_set_material(surface, material)
	return result
