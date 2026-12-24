class_name Terrain
extends RefCounted
## Ground that goes up and down: hills, dunes, ditches and trenches. It is one
## height for every place, given by a function, on a grid of lines that need not
## be equally far apart. Two triangles go between every four corners, and what one
## sees, stands on and shoots at are the same triangles.
##
## It is as good as solid all the way down: no bullet comes out of it again.

## How far the foot of the side of a pit is from its rim.
const LEAN := 0.12
## How much lighter or darker than the next one a triangle can be.
const SPECKLE := 0.07

var xs := PackedFloat32Array()
var zs := PackedFloat32Array()
var heights := PackedFloat32Array() # row by row: xs.size() for each of zs
var _gone := PackedByteArray() # the same for the fields between them: 1 for a hole


## `step` metres from line to line, and `height` says how high the ground is at
## (x, z). `pits` are [x0, x1, z0, z1, floor]: ditches with steep sides cut into
## that, whose floor is a height or a function of (x, z) as well. `holes` are
## [x0, x1, z0, z1]: nothing is there at all, for whatever goes down from it.
func _init(x0: float, x1: float, z0: float, z1: float, step: float, height: Callable, pits: Array, holes: Array) -> void:
	var fixed_x: Array[float] = [x0, x1]
	var fixed_z: Array[float] = [z0, z1]
	for p: Array in pits:
		fixed_x.append_array([p[0] - LEAN, p[0], p[1], p[1] + LEAN])
		fixed_z.append_array([p[2] - LEAN, p[2], p[3], p[3] + LEAN])
	for h: Array in holes:
		fixed_x.append_array([h[0], h[1]])
		fixed_z.append_array([h[2], h[3]])
	xs = _lines(x0, x1, step, fixed_x)
	zs = _lines(z0, z1, step, fixed_z)
	heights.resize(xs.size() * zs.size())
	var i := 0
	for z in zs:
		for x in xs:
			var y: float = height.call(x, z)
			for p: Array in pits:
				if x > p[0] - 0.01 and x < p[1] + 0.01 and z > p[2] - 0.01 and z < p[3] + 0.01:
					y = minf(y, p[4].call(x, z) if p[4] is Callable else p[4])
			heights[i] = y
			i += 1
	_gone.resize((xs.size() - 1) * (zs.size() - 1))
	for h: Array in holes:
		for iz in zs.size() - 1:
			var z := (zs[iz] + zs[iz + 1]) * 0.5
			if z < h[2] or z > h[3]:
				continue
			for ix in xs.size() - 1:
				var x := (xs[ix] + xs[ix + 1]) * 0.5
				if x > h[0] and x < h[1]:
					_gone[iz * (xs.size() - 1) + ix] = 1


## The lines of the grid: the fixed ones, and one about every `step` metres from 0
## that has none of those close by.
static func _lines(from: float, to: float, step: float, fixed: Array[float]) -> PackedFloat32Array:
	var all := fixed.duplicate()
	for i in range(ceili(from / step), floori(to / step) + 1):
		var at := i * step
		if not fixed.any(func(f: float) -> bool: return absf(f - at) < step * 0.3):
			all.append(at)
	all.sort()
	var out := PackedFloat32Array()
	for at in all:
		if at >= from - 0.001 and at <= to + 0.001 and (out.is_empty() or at - out[-1] > 0.01):
			out.append(at)
	return out


## How high the ground is there, holes or not.
func height(x: float, z: float) -> float:
	var ix := clampi(xs.bsearch(x, false) - 1, 0, xs.size() - 2)
	var iz := clampi(zs.bsearch(z, false) - 1, 0, zs.size() - 2)
	var u := clampf((x - xs[ix]) / (xs[ix + 1] - xs[ix]), 0.0, 1.0)
	var v := clampf((z - zs[iz]) / (zs[iz + 1] - zs[iz]), 0.0, 1.0)
	var at := iz * xs.size() + ix
	var a := heights[at]
	var b := heights[at + 1]
	var c := heights[at + xs.size() + 1]
	var d := heights[at + xs.size()]
	if _falls(a, b, c, d):
		return a + (b - a) * u + (c - b) * v if u >= v else a + (c - d) * u + (d - a) * v
	return a + (b - a) * u + (d - a) * v if u + v <= 1.0 else c + (d - c) * (1.0 - u) + (b - c) * (1.0 - v)


## Which way a field is cut in two: from its first corner to the third, or from
## the second to the fourth. Along the less steep of the two, so that the crest of
## a ridge stays one line.
static func _falls(a: float, b: float, c: float, d: float) -> bool:
	return absf(a - c) <= absf(b - d)


## Its triangles for the squares of `cell` metres they are in: square -> corners,
## three to a triangle, going round clockwise as seen from above.
func triangles(cell: float) -> Dictionary:
	var out := {}
	var wide := xs.size()
	for iz in zs.size() - 1:
		var row := floori((zs[iz] + zs[iz + 1]) * 0.5 / cell)
		for ix in wide - 1:
			if _gone[iz * (wide - 1) + ix]:
				continue
			var key := Vector2i(floori((xs[ix] + xs[ix + 1]) * 0.5 / cell), row)
			if not out.has(key):
				out[key] = PackedVector3Array()
			var at := iz * wide + ix
			var a := Vector3(xs[ix], heights[at], zs[iz])
			var b := Vector3(xs[ix + 1], heights[at + 1], zs[iz])
			var c := Vector3(xs[ix + 1], heights[at + wide + 1], zs[iz + 1])
			var d := Vector3(xs[ix], heights[at + wide], zs[iz + 1])
			out[key].append_array(PackedVector3Array([a, b, c, a, c, d] if _falls(a.y, b.y, c.y, d.y) else [a, b, d, b, c, d]))
	return out


## A mesh of such triangles. `paint` says which colour goes at (corner in the
## middle, unit vector up from the ground there).
static func mesh(corners: PackedVector3Array, paint: Callable) -> ArrayMesh:
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	normals.resize(corners.size())
	colors.resize(corners.size())
	for i in range(0, corners.size(), 3):
		var n := (corners[i + 2] - corners[i]).cross(corners[i + 1] - corners[i]).normalized()
		var middle := (corners[i] + corners[i + 1] + corners[i + 2]) / 3.0
		var color: Color = paint.call(middle, n)
		var pick := fposmod(sin(middle.x * 12.9898 + middle.z * 78.233) * 43758.5453, 1.0)
		color *= 1.0 + (pick - 0.5) * 2.0 * SPECKLE
		color.a = 0.0 # no lines on it
		for k in 3:
			normals[i + k] = n
			colors[i + k] = color
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(corners.size()))
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
