class_name HelmetMesh
extends RefCounted
## The figure's helmet and its chin strap, built in code. A full dome that
## stands off the head, one curve from the edge to the top; a lip over the
## brow; and an edge that runs level to the temple and then drops in an S to
## the nape. Everything is in metres from the middle of the head, and angles
## go round from the face (0) to the nape (180 degrees).

const TOP := 0.258
const SIDE := 0.25
const FRONT := 0.25
const BACK := 0.282
## Where the dome would be widest if it went on down. The powers make it
## fuller than a ball: one for the height, one for the width.
const WIDEST := -0.15
const HEIGHT_POWER := 2.9
const WIDTH_POWER := 3.0

## How high the edge is, and between which angles it drops.
const BROW := 0.018
const TEMPLE := 0.01
const LOWEST := -0.105
const NAPE := -0.095
const DROP_FROM := 84.0
const DROP_TO := 122.0
## How far the edge turns outwards at the brow and at the nape, and how far up
## that starts.
const LIP := 0.022
const NAPE_LIP := 0.008
const LIP_HEIGHT := 0.05
const RIM := 0.004 # half the thickness of the edge

## Closest together where the edge drops.
const ANGLES: Array[float] = [0.0, 16.0, 34.0, 52.0, 68.0, 80.0, 90.0, 100.0, 111.0, 122.0, 138.0, 159.0, 180.0]
const RINGS := 7 # from the top down to the lip

const STRAP_WIDTH := 0.032
const STRAP_AT := 86.0
const STRAP_LEAN := 10.0 # degrees further forward at the jaw

static var _shell: ArrayMesh
static var _strap: ArrayMesh


static func shell() -> ArrayMesh:
	if _shell != null:
		return _shell
	var around: Array[float] = ANGLES.duplicate()
	for i in range(ANGLES.size() - 2, 0, -1):
		around.append(360.0 - ANGLES[i])
	var rows: Array[PackedVector3Array] = []
	for j in RINGS + 4:
		rows.append(PackedVector3Array())
	for at in around:
		var edge := edge_y(at)
		var heights := _heights(edge + 0.034)
		for j in RINGS:
			rows[j].append(_outside(at, heights[j]))
		rows[RINGS].append(_outside(at, edge + 0.017))
		rows[RINGS + 1].append(_outside(at, edge + RIM))
		rows[RINGS + 2].append(_outside(at, edge - 0.002, -RIM))
		# Closed off against the head, so that nobody sees up into it.
		var r := CharacterModel.HEAD_WIDTH - 0.01
		rows[RINGS + 3].append(_way(at) * r + Vector3(0.0, edge + 0.012, 0.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows.size() - 1:
		st.set_smooth_group(1 if j == rows.size() - 2 else 0)
		_strip(st, rows[j], rows[j + 1], true)
	_shell = _finish(st)
	return _shell


## Both sides of the chin strap: from inside the helmet down the cheek, round
## the jaw and under the chin.
static func strap() -> ArrayMesh:
	if _strap != null:
		return _strap
	var r := CharacterModel.HEAD_WIDTH + 0.004
	var bend := 0.049 # the jaw's rounding, and a little
	# [distance from the middle, height]
	var path := PackedVector2Array([Vector2(r, 0.05), Vector2(r, -0.13)])
	for i in range(1, 4):
		var a := PI * 0.5 * i / 3.0
		path.append(Vector2(r - bend + cos(a) * bend, -0.13 - sin(a) * bend))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for side: float in [-1.0, 1.0]:
		var rows: Array[PackedVector3Array] = []
		for p in path:
			var middle := STRAP_AT - STRAP_LEAN * clampf((0.05 - p.y) / 0.18, 0.0, 1.0)
			var row := PackedVector3Array()
			for i in 3:
				var at := middle + rad_to_deg(STRAP_WIDTH / CharacterModel.HEAD_WIDTH) * (i * 0.5 - 0.5)
				row.append(_way(at * side) * p.x + Vector3(0.0, p.y, 0.0))
			rows.append(row)
		# The two meet under the chin.
		var last := PackedVector3Array()
		for p in rows[-1]:
			last.append(Vector3(0.0, p.y, p.z))
		rows.append(last)
		for j in rows.size() - 1:
			_strip(st, rows[j], rows[j + 1], false, side < 0.0)
	_strap = _finish(st)
	return _strap


## How high the edge is, by the angle in degrees.
static func edge_y(at: float) -> float:
	var a := _from_face(at)
	var y := lerpf(BROW, TEMPLE, smoothstep(20.0, 80.0, a))
	y = lerpf(y, LOWEST, smoothstep(DROP_FROM, DROP_TO, a))
	return lerpf(y, NAPE, smoothstep(DROP_TO + 5.0, 178.0, a))


static func _from_face(at: float) -> float:
	return at if at <= 180.0 else 360.0 - at


static func _way(at: float) -> Vector3:
	return Vector3(sin(deg_to_rad(at)), 0.0, -cos(deg_to_rad(at)))


## The dome's width at a height, of its widest.
static func _width(y: float) -> float:
	var up := clampf((y - WIDEST) / (TOP - WIDEST), 0.0, 1.0)
	return pow(1.0 - pow(up, HEIGHT_POWER), 1.0 / WIDTH_POWER)


static func _outside(at: float, y: float, further := 0.0) -> Vector3:
	var way := _way(at)
	var a := _from_face(at)
	var lip := lerpf(LIP, LIP * 0.55, smoothstep(35.0, 85.0, a))
	lip = lerpf(lip, NAPE_LIP, smoothstep(90.0, 130.0, a))
	lip *= pow(1.0 - clampf((y - edge_y(at)) / LIP_HEIGHT, 0.0, 1.0), 2.2)
	var dome := Vector3(way.x * SIDE, 0.0, way.z * (FRONT if way.z < 0.0 else BACK)) * _width(y)
	return dome + way * (lip + further) + Vector3(0.0, y, 0.0)


## Heights from the top of the dome down to `low`, evenly spaced along it.
static func _heights(low: float) -> PackedFloat32Array:
	var line := PackedVector2Array()
	var length := 0.0
	var widest := _width(low)
	for i in 65:
		var width := widest * sin(PI * 0.5 * i / 64.0)
		line.append(Vector2(width * SIDE, WIDEST + (TOP - WIDEST) * pow(1.0 - pow(width, WIDTH_POWER), 1.0 / HEIGHT_POWER)))
		if i > 0:
			length += line[i].distance_to(line[i - 1])
	var out := PackedFloat32Array([TOP])
	var gone := 0.0
	for i in range(1, 65):
		gone += line[i].distance_to(line[i - 1])
		while out.size() < RINGS - 1 and gone >= length * out.size() / (RINGS - 1):
			out.append(line[i].y)
	out.append(low)
	return out


## The band between two rows of points, the upper one first.
static func _strip(st: SurfaceTool, upper: PackedVector3Array, lower: PackedVector3Array, closed: bool, flip := false) -> void:
	var n := upper.size()
	for i in (n if closed else n - 1):
		var k := (i + 1) % n
		for t: Array in [[upper[i], lower[i], upper[k]], [upper[k], lower[i], lower[k]]]:
			if (t[1] - t[0]).cross(t[2] - t[0]).length_squared() < 1e-14:
				continue # at the very top the points are one
			if flip:
				t.reverse()
			for p: Vector3 in t:
				st.add_vertex(p)


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.index()
	return st.commit()
