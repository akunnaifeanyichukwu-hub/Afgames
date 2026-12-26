class_name Lathe
## Builds a smooth surface of revolution from a 2D profile (radius, height) — used for pawns.
static func mesh(profile: Array, seg: int = 48) -> ArrayMesh:
	var verts := PackedVector3Array(); var norms := PackedVector3Array(); var uvs := PackedVector2Array(); var idx := PackedInt32Array()
	var n := profile.size()
	for i in n:
		var a: Vector2 = profile[maxi(i - 1, 0)]; var b: Vector2 = profile[mini(i + 1, n - 1)]
		var t := b - a; var nr := Vector2(t.y, -t.x).normalized()
		for s in seg + 1:
			var ang := TAU * s / seg
			var p: Vector2 = profile[i]
			verts.append(Vector3(cos(ang) * p.x, p.y, sin(ang) * p.x))
			norms.append(Vector3(cos(ang) * nr.x, nr.y, sin(ang) * nr.x).normalized())
			uvs.append(Vector2(float(s) / seg, 1.0 - float(i) / (n - 1)))
	for i in n - 1:
		for s in seg:
			var a := i * (seg + 1) + s; var b := a + seg + 1
			idx.append_array([a, a + 1, b, a + 1, b + 1, b])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_TEX_UV] = uvs; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
