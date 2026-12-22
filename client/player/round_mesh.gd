class_name RoundMesh
extends RefCounted
## Meshes with rounded edges, built in code: boxes for bodies and limbs, and
## turned shapes (a cylinder whose top and bottom edges are rounded off) for
## heads and helmets. Every shape is built once and shared by everything that
## asks for the same numbers, so a full server of players costs a handful of
## meshes.

static var _cache := {}


## A box with all twelve edges rounded to `radius`. Each rounded edge is made
## of `2 * segs` strips. The shading does most of the rounding: 1 (108
## triangles) looks much like 2 (300), and there are six of these to a player.
static func box(size: Vector3, radius: float, segs := 1) -> ArrayMesh:
	radius = clampf(radius, 0.001, minf(size.x, minf(size.y, size.z)) * 0.5)
	segs = maxi(segs, 1)
	var key := "b|%.4f|%.4f|%.4f|%.4f|%d" % [size.x, size.y, size.z, radius, segs]
	if _cache.has(key):
		return _cache[key]
	var half := size * 0.5
	var inner := half - Vector3(radius, radius, radius)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var us := _edge_coords(inner[u], radius, segs)
		var vs := _edge_coords(inner[v], radius, segs)
		for s in [-1.0, 1.0]:
			var base := verts.size()
			for cv in vs:
				for cu in us:
					# A point on the sharp box, pushed out from the box that
					# is `radius` smaller: flat in the middle, round at the rim.
					var p := Vector3.ZERO
					p[axis] = s * half[axis]
					p[u] = cu
					p[v] = cv
					var q := p.clamp(-inner, inner)
					var n := (p - q).normalized()
					verts.append(q + n * radius)
					norms.append(n)
			var w := us.size()
			for j in vs.size() - 1:
				for i in w - 1:
					var a := base + j * w + i
					_tri(idx, verts, norms, a, a + 1, a + w)
					_tri(idx, verts, norms, a + 1, a + w + 1, a + w)
	var mesh := _commit(verts, norms, idx)
	_cache[key] = mesh
	return mesh


## A cylinder standing on the Y axis whose top and bottom edges are rounded
## to their own radii. With a large `top_round` it becomes a dome.
static func cylinder(radius: float, height: float, top_round: float, bottom_round: float, sides := 16, arc_segs := 3) -> ArrayMesh:
	var limit := minf(radius, height * 0.5)
	top_round = clampf(top_round, 0.0, minf(radius, height - minf(bottom_round, limit)))
	bottom_round = clampf(bottom_round, 0.0, minf(radius, height - top_round))
	var key := "c|%.4f|%.4f|%.4f|%.4f|%d|%d" % [radius, height, top_round, bottom_round, sides, arc_segs]
	if _cache.has(key):
		return _cache[key]
	# The outline that gets turned around the axis: [distance, height, normal].
	var half := height * 0.5
	var outline: Array[Vector4] = [Vector4(0.0, -half, 0.0, -1.0)]
	for j in arc_segs + 1:
		var ang := -PI * 0.5 + PI * 0.5 * j / arc_segs
		outline.append(Vector4(radius - bottom_round + cos(ang) * bottom_round, -half + bottom_round + sin(ang) * bottom_round, cos(ang), sin(ang)))
	for j in arc_segs + 1:
		var ang := PI * 0.5 * j / arc_segs
		outline.append(Vector4(radius - top_round + cos(ang) * top_round, half - top_round + sin(ang) * top_round, cos(ang), sin(ang)))
	outline.append(Vector4(0.0, half, 0.0, 1.0))

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var w := sides + 1
	for o in outline:
		for i in w:
			var ang := TAU * i / sides
			verts.append(Vector3(cos(ang) * o.x, o.y, sin(ang) * o.x))
			norms.append(Vector3(cos(ang) * o.z, o.w, sin(ang) * o.z).normalized())
	for j in outline.size() - 1:
		for i in sides:
			var a := j * w + i
			_tri(idx, verts, norms, a, a + 1, a + w)
			_tri(idx, verts, norms, a + 1, a + w + 1, a + w)
	var mesh := _commit(verts, norms, idx)
	_cache[key] = mesh
	return mesh


## Positions across one face of a rounded box, from one side to the other.
## The points over the rounded rim are spaced so the curve gets even steps.
static func _edge_coords(inner: float, radius: float, segs: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for j in range(segs, 0, -1):
		out.append(-(inner + radius * tan(PI * 0.25 * j / segs)))
	out.append(-inner)
	out.append(inner)
	for j in range(1, segs + 1):
		out.append(inner + radius * tan(PI * 0.25 * j / segs))
	return out


## Add one triangle facing outwards, skipping ones that have no area.
static func _tri(idx: PackedInt32Array, verts: PackedVector3Array, norms: PackedVector3Array, a: int, b: int, c: int) -> void:
	var face := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if face.length_squared() < 1e-14:
		return
	# Godot's front faces wind clockwise.
	if face.dot(norms[a] + norms[b] + norms[c]) > 0.0:
		idx.append(a)
		idx.append(c)
		idx.append(b)
	else:
		idx.append(a)
		idx.append(b)
		idx.append(c)


static func _commit(verts: PackedVector3Array, norms: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
