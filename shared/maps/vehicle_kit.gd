class_name VehicleKit
## Cars, vans, buses, lorries, trucks, carts and forklifts for the blockout maps,
## made in code. A vehicle is a few convex bodies, which are what is solid about
## it, with windows, lights and lines laid on them as flat patches. Each kind is
## made once and stands wherever a map wants one, in whatever colour.
##
## Its frame: +Z is forward, Y up, and the ground is at 0. Everything drawn is a
## face with four corners, like the rest of a blockout map, and goes into the same
## few meshes (BlockoutMap._merge_visuals).

## What they are painted with besides the colour a map gives them, which is "".
const COLORS := {
	"auto_glass": Color(0.09, 0.12, 0.155),
	"auto_black": Color(0.07, 0.07, 0.075),
	"auto_gap": Color(0.13, 0.13, 0.14),
	"auto_rim": Color(0.42, 0.44, 0.47),
	"auto_lamp": Color(0.86, 0.85, 0.76),
	"auto_tail": Color(0.6, 0.07, 0.06),
	"auto_plate": Color(0.8, 0.76, 0.55),
	"auto_sign": Color(0.92, 0.6, 0.14),
	"auto_wood": Color(0.45, 0.32, 0.19),
	"auto_bark": Color(0.3, 0.22, 0.15),
	"auto_canvas": Color(0.42, 0.44, 0.3),
	"auto_hay": Color(0.7, 0.57, 0.24),
	"auto_band": Color(0.55, 0.12, 0.12),
}
const GLASS := "auto_glass"
const BLACK := "auto_black"
const GAP := "auto_gap"
const RIM := "auto_rim"
const LAMP := "auto_lamp"
const TAIL := "auto_tail"
const PLATE := "auto_plate"
const WOOD := "auto_wood"
const BARK := "auto_bark"

## A patch lies this far off what it is on, for each level it is above it. Two
## patches that overlap need different levels, or they flicker.
const LIFT := 0.008
## Half the width of the line round a door.
const LINE := 0.011
const WHEEL_SIDES := 10

var solids: Array[ConvexPolygonShape3D] = []
var faces := {} ## colour -> [corners, normals], four corners to a face
var patches := {} ## the same for what is laid flat on them, which throws no shadow
var meshes := {} ## [colour, whether of patches] -> the same as a mesh

static var _made := {}


static func make(kind: String) -> VehicleKit:
	if not _made.has(kind):
		var v := VehicleKit.new()
		v.call("_" + kind)
		_made[kind] = v
	return _made[kind]


static func kinds() -> Array[String]:
	return ["car", "estate", "van", "bus", "lorry", "truck", "cart", "forklift", "pallet_truck", "train_front"]


func triangles() -> int:
	var n := 0
	for shape: Array in faces.values() + patches.values():
		n += (shape[0] as PackedVector3Array).size() / 2
	return n


# ------------------------------------------------------------------ parts

## A body: its outline from the side as (z, y), convex, going round either way,
## with an even number of corners. Its sides lean from `low` metres off the
## middle at the lowest corner to `high` at the highest.
class Body:
	var outline: PackedVector2Array
	var y0 := INF
	var y1 := -INF
	var low := 0.0
	var high := 0.0
	var middle := Vector2.ZERO

	func half(y: float) -> float:
		return lerpf(low, high, (y - y0) / (y1 - y0))

	func at(side: float, p: Vector2) -> Vector3:
		return Vector3(side * half(p.y), p.y, p.x)


func _face(color: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, lift := 0.0) -> void:
	var n := (c - a).cross(d - b).normalized()
	var corners := [a, b, c, d]
	if n.dot(out) < 0.0:
		n = -n
		corners.reverse()
	var where := faces if lift == 0.0 else patches
	if not where.has(color):
		where[color] = [PackedVector3Array(), PackedVector3Array()]
	for p: Vector3 in corners:
		where[color][0].append(p + n * lift)
		where[color][1].append(n)


func _solid(points: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	solids.append(shape)


func _body(color: String, outline: Array, low: float, high: float, solid := true) -> Body:
	var b := Body.new()
	b.low = low
	b.high = high
	for p: Vector2 in outline:
		b.outline.append(p)
		b.y0 = minf(b.y0, p.y)
		b.y1 = maxf(b.y1, p.y)
		b.middle += p / outline.size()
	var n := outline.size()
	var points := PackedVector3Array()
	for i in n:
		var p := b.outline[i]
		var q := b.outline[(i + 1) % n]
		points.append(b.at(-1.0, p))
		points.append(b.at(1.0, p))
		var out := (p + q) * 0.5 - b.middle
		_face(color, b.at(-1.0, p), b.at(1.0, p), b.at(1.0, q), b.at(-1.0, q), Vector3(0.0, out.y, out.x))
	for side: float in [-1.0, 1.0]:
		for i in range(1, n - 1, 2):
			_face(color, b.at(side, b.outline[0]), b.at(side, b.outline[i]), b.at(side, b.outline[i + 1]), b.at(side, b.outline[i + 2]), Vector3(side, 0.0, 0.0))
	if solid:
		_solid(points)
	return b


func _block(color: String, center: Vector3, size: Vector3, solid := false) -> void:
	var h := size * 0.5
	for axis in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(axis + 1) % 3] = h[(axis + 1) % 3]
		v[(axis + 2) % 3] = h[(axis + 2) % 3]
		for end: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = end
			var c := center + n * h
			_face(color, c - u - v, c + u - v, c + u + v, c - u + v, n)
	if solid:
		var points := PackedVector3Array()
		for i in 8:
			points.append(center + h * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0))
		_solid(points)


## The same block on the left and on the right.
func _blocks(color: String, center: Vector3, size: Vector3, solid := false) -> void:
	_block(color, center, size, solid)
	_block(color, Vector3(-center.x, center.y, center.z), size, solid)


## A patch on one side of a body (-1 or 1), its corners as (z, y).
func _on_side(b: Body, side: float, color: String, corners: Array, level := 1) -> void:
	_face(color, b.at(side, corners[0]), b.at(side, corners[1]), b.at(side, corners[2]), b.at(side, corners[3]), Vector3(side, 0.0, 0.0), LIFT * level)


func _on_sides(b: Body, color: String, corners: Array, level := 1) -> void:
	_on_side(b, -1.0, color, corners, level)
	_on_side(b, 1.0, color, corners, level)


func _plate(z0: float, z1: float, y0: float, y1: float) -> Array:
	return [Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)]


## A patch on the face of a body between the `i`th corner of its outline and the
## next. `t0` and `t1` say how far along from the one to the other, and `u0` and
## `u1` how far across, from -1 on the left to 1 on the right.
func _across(b: Body, i: int, color: String, t0: float, t1: float, u0: float, u1: float, level := 1) -> void:
	var p := b.outline[i]
	var q := b.outline[(i + 1) % b.outline.size()]
	var out := (p + q) * 0.5 - b.middle
	var a := p.lerp(q, t0)
	var c := p.lerp(q, t1)
	_face(color, b.at(u0, a), b.at(u1, a), b.at(u1, c), b.at(u0, c), Vector3(0.0, out.y, out.x), LIFT * level)


## The same on the left and on the right.
func _across_both(b: Body, i: int, color: String, t0: float, t1: float, u0: float, u1: float, level := 1) -> void:
	_across(b, i, color, t0, t1, u0, u1, level)
	_across(b, i, color, t0, t1, -u1, -u0, level)


## A pair of wheels, their outer faces `out` metres off the middle.
func _wheels(out: float, z: float, r: float, wide: float, hub := 0.6, tyre := BLACK, rim := RIM) -> void:
	for side: float in [-1.0, 1.0]:
		var ring := PackedVector2Array()
		for i in WHEEL_SIDES:
			ring.append(Vector2.from_angle(TAU * (i + 0.5) / WHEEL_SIDES - PI * 0.5) * r / cos(PI / WHEEL_SIDES))
		var at := func(p: Vector2, x: float) -> Vector3: return Vector3(side * x, r + p.y, z + p.x)
		var points := PackedVector3Array()
		for i in WHEEL_SIDES:
			var p := ring[i]
			var q := ring[(i + 1) % WHEEL_SIDES]
			points.append(at.call(p, out))
			points.append(at.call(p, out - wide))
			_face(tyre, at.call(p, out), at.call(q, out), at.call(q, out - wide), at.call(p, out - wide), Vector3(0.0, p.y + q.y, p.x + q.x))
		for i in range(1, WHEEL_SIDES - 1, 2):
			for end in 2:
				var x := out if end == 0 else out - wide
				_face(tyre, at.call(ring[0], x), at.call(ring[i], x), at.call(ring[i + 1], x), at.call(ring[i + 2], x), Vector3(side if end == 0 else -side, 0.0, 0.0))
		if hub > 0.0:
			for i in range(1, WHEEL_SIDES - 1, 2):
				_face(rim, at.call(ring[0] * hub, out), at.call(ring[i] * hub, out), at.call(ring[i + 1] * hub, out), at.call(ring[i + 2] * hub, out), Vector3(side, 0.0, 0.0), LIFT)
			for i in 5:
				# The holes in the rim, dark.
				var way := Vector2.from_angle(TAU * i / 5.0 + PI * 0.5) * r * hub
				var wing := way.orthogonal() * 0.16
				_face(tyre, at.call(way * 0.42 - wing, out), at.call(way * 0.42 + wing, out), at.call(way * 0.84 + wing * 1.5, out), at.call(way * 0.84 - wing * 1.5, out), Vector3(side, 0.0, 0.0), LIFT * 2.0)
		_solid(points)


## The dark of a wheel arch on both sides of a body, over a wheel at `z` whose
## middle is `y` off the ground. It ends at the bottom of the body.
func _arch(b: Body, z: float, y: float, r: float) -> void:
	var foot := b.y0 + 0.002
	var ring := [Vector2(z + r, foot)]
	for i in 6:
		var p := Vector2.from_angle(PI * (0.06 + 0.88 * i / 5.0)) * r
		ring.append(Vector2(z + p.x, maxf(y + p.y, foot)))
	ring.append(Vector2(z - r, foot))
	for i in range(1, ring.size() - 1, 2):
		_on_sides(b, BLACK, [ring[0], ring[i], ring[i + 1], ring[i + 2]], 2)


## Lines from top to bottom on both sides: the edges of doors.
func _seams(b: Body, zs: Array, y0: float, y1: float, wide := LINE, color := GAP, level := 1) -> void:
	for z: float in zs:
		_on_sides(b, color, _plate(z - wide, z + wide, y0, y1), level)


# ------------------------------------------------------------------ cars

func _car() -> void:
	_passenger_car(false)


func _estate() -> void:
	_passenger_car(true)


func _passenger_car(estate: bool) -> void:
	var low := _body("", [Vector2(-2.15, 0.3), Vector2(-2.15, 0.72), Vector2(-2.05, 0.92), Vector2(-1.0, 0.95),
			Vector2(1.05, 0.92), Vector2(1.98, 0.75), Vector2(2.15, 0.62), Vector2(2.15, 0.3)], 0.9, 0.9)
	var back := Vector2(-2.0, 0.93) if estate else Vector2(-1.62, 0.93)
	var top := Vector2(-1.78, 1.47) if estate else Vector2(-1.0, 1.47)
	var cabin := _body(GLASS, [back, top, Vector2(0.28, 1.47), Vector2(1.1, 0.9)], 0.82, 0.68)
	var roof_back := top.x - 0.02
	_body("", [Vector2(roof_back, 1.45), Vector2(roof_back + 0.05, 1.495), Vector2(0.24, 1.495), Vector2(0.31, 1.45)], 0.695, 0.67, false)
	# Pillars, and the frame round the glass.
	_on_sides(cabin, "", [Vector2(1.1, 0.92), Vector2(0.97, 0.92), Vector2(0.18, 1.46), Vector2(0.28, 1.46)])
	_on_sides(cabin, "", [Vector2(-0.28, 0.94), Vector2(-0.37, 0.94), Vector2(-0.37, 1.46), Vector2(-0.28, 1.46)])
	_on_sides(cabin, "", [Vector2(back.x, 0.94), Vector2(back.x + (0.2 if estate else 0.3), 0.94), Vector2(top.x + 0.12, 1.46), Vector2(top.x, 1.46)])
	if estate:
		_on_sides(cabin, "", _plate(-1.26, -1.17, 0.94, 1.46))
	_on_sides(cabin, "", [Vector2(top.x + 0.13, 1.41), Vector2(0.22, 1.41), Vector2(0.17, 1.46), Vector2(top.x + 0.13, 1.46)], 2)
	for end in [0, 2]:
		_across_both(cabin, end, "", 0.0, 1.0, 0.91, 1.0)
	_across(cabin, 0, "", 0.9, 1.0, -0.91, 0.91)
	_across(cabin, 2, "", 0.0, 0.08, -0.91, 0.91)
	# Doors, handles, sills and wheel arches.
	_seams(low, [0.9, -0.33, -1.0], 0.4, 0.91)
	for z: float in [-0.22, -0.9]:
		_on_sides(low, GAP, _plate(z, z + 0.16, 0.77, 0.8))
	_on_sides(low, BLACK, _plate(-0.92, 0.92, 0.302, 0.38))
	for z: float in [-1.32, 1.32]:
		_arch(low, z, 0.32, 0.4)
		_wheels(0.92, z, 0.32, 0.2)
	_blocks("", Vector3(0.93, 0.99, 0.84), Vector3(0.18, 0.11, 0.08))
	# The front: lights, grille, bumper, plate, and the black below the windscreen.
	_across(low, 4, BLACK, 0.04, 0.12, -0.86, 0.86)
	_across_both(low, 6, LAMP, 0.08, 0.42, 0.56, 0.96)
	_on_sides(low, LAMP, [Vector2(2.148, 0.49), Vector2(2.0, 0.51), Vector2(2.02, 0.6), Vector2(2.148, 0.594)])
	_across(low, 6, BLACK, 0.1, 0.42, -0.48, 0.48)
	_across(low, 6, BLACK, 0.66, 0.94, -0.75, 0.75)
	_across(low, 6, PLATE, 0.5, 0.72, -0.27, 0.27, 2)
	# And the back.
	_across_both(low, 0, TAIL, 0.62, 0.95, 0.6, 0.97)
	_on_sides(low, TAIL, [Vector2(-2.148, 0.565), Vector2(-2.02, 0.58), Vector2(-2.02, 0.7), Vector2(-2.148, 0.7)])
	_across(low, 0, PLATE, 0.6, 0.86, -0.28, 0.28)
	_across(low, 0, BLACK, 0.06, 0.34, -0.8, 0.8)


func _van() -> void:
	var b := _body("", [Vector2(-2.5, 0.38), Vector2(-2.5, 2.28), Vector2(-2.38, 2.42), Vector2(1.0, 2.42),
			Vector2(1.42, 2.26), Vector2(2.32, 1.28), Vector2(2.52, 1.0), Vector2(2.55, 0.38)], 1.0, 0.94)
	_across(b, 4, GLASS, 0.05, 0.96, -0.9, 0.9)
	_across(b, 5, BLACK, 0.06, 0.3, -0.88, 0.88)
	_on_sides(b, GLASS, [Vector2(0.72, 1.4), Vector2(2.02, 1.4), Vector2(1.38, 2.12), Vector2(0.72, 2.12)])
	_on_sides(b, "", _plate(1.62, 1.68, 1.39, 1.8), 2)
	# The driver's door, the sliding door and its rail.
	_seams(b, [0.6], 0.5, 2.2)
	_seams(b, [1.24], 0.5, 1.38)
	_seams(b, [-0.72], 0.5, 2.2)
	_on_sides(b, GAP, _plate(-2.2, -0.74, 1.27, 1.32))
	for z: float in [0.66, 0.36]:
		_on_sides(b, BLACK, _plate(z, z + 0.18, 1.2, 1.24))
	_on_sides(b, BLACK, _plate(-1.1, 1.2, 0.382, 0.5))
	for z: float in [-1.55, 1.68]:
		_arch(b, z, 0.36, 0.45)
		_wheels(1.03, z, 0.36, 0.24)
	_blocks(BLACK, Vector3(1.09, 1.52, 1.84), Vector3(0.2, 0.28, 0.1))
	# The front.
	_across(b, 6, BLACK, 0.1, 0.46, -0.5, 0.5)
	_across_both(b, 6, LAMP, 0.08, 0.44, 0.57, 0.95)
	_across(b, 6, BLACK, 0.66, 0.99, -1.0, 1.0)
	_across(b, 6, PLATE, 0.7, 0.86, -0.26, 0.26, 2)
	# The doors at the back.
	_across(b, 0, GAP, 0.09, 0.97, -0.013, 0.013)
	_across_both(b, 0, GLASS, 0.57, 0.88, 0.1, 0.82)
	_across_both(b, 0, TAIL, 0.24, 0.52, 0.87, 0.98)
	_across(b, 0, BLACK, 0.0, 0.08, -1.0, 1.0)
	_across(b, 0, PLATE, 0.2, 0.27, 0.2, 0.7)
	_across(b, 0, BLACK, 0.36, 0.39, 0.06, 0.24)


# ------------------------------------------------------------------ large ones

func _bus() -> void:
	var b := _body("", [Vector2(-5.3, 0.4), Vector2(-5.3, 2.78), Vector2(-5.18, 2.94), Vector2(5.0, 2.94),
			Vector2(5.2, 2.78), Vector2(5.3, 1.2), Vector2(5.3, 0.4), Vector2(0.0, 0.38)], 1.25, 1.2)
	# Windows, and on the right two doors.
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var z := -4.95 + i * 1.36
			if side < 0.0 or (i != 3 and i != 6):
				_on_side(b, side, GLASS, _plate(z, z + 1.26, 1.4, 2.42))
	for z: float in [-0.87, 3.43]:
		_on_side(b, 1.0, BLACK, _plate(z - 0.04, z + 1.26, 0.5, 2.46))
		for leaf: float in [z + 0.03, z + 0.64]:
			_on_side(b, 1.0, GLASS, _plate(leaf, leaf + 0.55, 0.62, 2.38), 2)
	_on_sides(b, "auto_plate", _plate(-5.2, -0.93, 1.14, 1.24))
	_on_sides(b, "auto_plate", _plate(0.41, 2.7, 1.14, 1.24))
	_on_sides(b, BLACK, _plate(-2.5, 2.7, 0.4, 0.5))
	for z: float in [-3.2, 2.7]:
		_arch(b, z, 0.48, 0.6)
		_wheels(1.27, z, 0.48, 0.3)
	_block("", Vector3(0.0, 3.03, -2.6), Vector3(1.7, 0.2, 2.4), true)
	_block("", Vector3(0.0, 3.03, 2.0), Vector3(1.5, 0.2, 1.6), true)
	_blocks(BLACK, Vector3(1.32, 2.2, 5.24), Vector3(0.14, 0.42, 0.14))
	# The front.
	_across(b, 4, GLASS, 0.17, 0.97, -0.93, 0.93)
	_across(b, 4, BLACK, 0.02, 0.15, -0.72, 0.72)
	_across(b, 4, "auto_sign", 0.045, 0.125, -0.58, 0.58, 2)
	_across_both(b, 5, LAMP, 0.32, 0.58, 0.62, 0.93)
	_across(b, 5, BLACK, 0.3, 0.6, -0.4, 0.4)
	_across(b, 5, BLACK, 0.8, 1.0, -1.0, 1.0)
	_across(b, 5, PLATE, 0.66, 0.77, -0.2, 0.2)
	# The back.
	_across(b, 0, GLASS, 0.52, 0.86, -0.82, 0.82)
	_across(b, 0, BLACK, 0.16, 0.4, -0.62, 0.62)
	_across_both(b, 0, TAIL, 0.14, 0.42, 0.78, 0.95)
	_across(b, 0, BLACK, 0.0, 0.08, -1.0, 1.0)
	_across(b, 0, PLATE, 0.1, 0.145, -0.2, 0.2)


func _lorry() -> void:
	var box := _body("", [Vector2(-5.6, 1.2), Vector2(-5.6, 3.8), Vector2(2.4, 3.8), Vector2(2.4, 1.2)], 1.25, 1.25)
	_on_sides(box, RIM, _plate(-5.6, 2.4, 1.2, 1.32))
	_on_sides(box, RIM, _plate(-5.6, 2.4, 3.7, 3.8))
	for i in 7:
		_seams(box, [-4.6 + i], 1.32, 3.7, 0.018)
	_across_both(box, 0, RIM, 0.0, 1.0, 0.95, 1.0)
	_across(box, 0, RIM, 0.96, 1.0, -0.95, 0.95)
	_across(box, 0, RIM, 0.0, 0.05, -0.95, 0.95)
	_across(box, 0, GAP, 0.05, 0.96, -0.012, 0.012)
	for u: float in [0.24, 0.68]:
		_across_both(box, 0, RIM, 0.05, 0.96, u - 0.014, u + 0.014)
		_across_both(box, 0, BLACK, 0.34, 0.37, u - 0.07, u + 0.07, 2)
	# Under it: the frame, the tank, a tool box, the bars along the sides.
	_block(BLACK, Vector3(0.0, 0.96, -1.6), Vector3(2.4, 0.48, 8.2), true)
	_block(RIM, Vector3(-0.92, 0.54, 1.2), Vector3(0.56, 0.36, 1.3), true)
	_block(BLACK, Vector3(0.92, 0.54, 1.2), Vector3(0.56, 0.36, 1.0), true)
	_blocks(RIM, Vector3(1.19, 0.5, -1.4), Vector3(0.05, 0.12, 3.4))
	_blocks(RIM, Vector3(1.19, 0.62, -3.0), Vector3(0.05, 0.36, 0.06))
	_block(RIM, Vector3(0.0, 0.62, -5.6), Vector3(2.3, 0.14, 0.1))
	_blocks(TAIL, Vector3(0.95, 0.85, -5.72), Vector3(0.36, 0.13, 0.05))
	_block(PLATE, Vector3(0.0, 0.85, -5.72), Vector3(0.5, 0.12, 0.05))
	for z: float in [-4.92, -3.86]:
		_wheels(1.22, z, 0.48, 0.42)
	# The cab.
	var cab := _body("", [Vector2(2.95, 0.55), Vector2(2.95, 3.02), Vector2(3.2, 3.12), Vector2(4.45, 3.12),
			Vector2(4.72, 2.95), Vector2(5.02, 1.7), Vector2(5.05, 0.95), Vector2(5.05, 0.55)], 1.2, 1.16)
	_body("", [Vector2(2.98, 3.05), Vector2(2.98, 3.68), Vector2(3.14, 3.72), Vector2(4.3, 3.08)], 1.05, 0.98)
	_across(cab, 4, GLASS, 0.12, 0.95, -0.92, 0.92)
	_across(cab, 4, BLACK, 0.0, 0.09, -0.96, 0.96)
	_on_sides(cab, GLASS, [Vector2(3.72, 1.85), Vector2(4.72, 1.85), Vector2(4.52, 2.72), Vector2(3.72, 2.72)])
	_seams(cab, [3.62, 4.84], 1.12, 1.8)
	_seams(cab, [3.62], 1.8, 2.86)
	_on_sides(cab, BLACK, _plate(3.7, 3.88, 1.66, 1.7))
	_on_sides(cab, BLACK, _plate(2.96, 5.04, 0.55, 0.7))
	_arch(cab, 3.95, 0.48, 0.6)
	_wheels(1.22, 3.95, 0.48, 0.32)
	_blocks(BLACK, Vector3(1.32, 2.3, 4.74), Vector3(0.18, 0.5, 0.1))
	_blocks(RIM, Vector3(1.0, 2.3, 2.7), Vector3(0.15, 2.7, 0.15))
	_across(cab, 5, BLACK, 0.08, 0.98, -0.66, 0.66)
	for t: float in [0.24, 0.46, 0.68]:
		_across(cab, 5, RIM, t, t + 0.06, -0.6, 0.6, 2)
	_across(cab, 6, RIM, 0.0, 1.0, -1.0, 1.0)
	_across_both(cab, 6, LAMP, 0.16, 0.72, 0.64, 0.92, 2)
	_across(cab, 6, PLATE, 0.36, 0.68, -0.22, 0.22, 2)


## An old truck with a canvas over the back.
func _truck() -> void:
	var cab := _body("", [Vector2(0.9, 0.5), Vector2(0.9, 2.1), Vector2(1.0, 2.2), Vector2(2.35, 2.2),
			Vector2(2.55, 2.08), Vector2(2.85, 1.3), Vector2(2.9, 1.15), Vector2(2.9, 0.5)], 1.14, 1.06)
	# Two panes in front, a window in each door, a small one behind.
	_across_both(cab, 4, GLASS, 0.1, 0.9, 0.05, 0.9)
	_on_sides(cab, GLASS, [Vector2(1.5, 1.36), Vector2(2.58, 1.36), Vector2(2.38, 1.98), Vector2(1.5, 1.98)])
	_seams(cab, [1.4], 0.8, 2.08)
	_seams(cab, [2.62], 0.96, 1.32)
	_on_sides(cab, BLACK, _plate(1.46, 1.6, 1.2, 1.24))
	_across(cab, 6, BLACK, 0.04, 0.62, -0.46, 0.46)
	for u: float in [-0.3, -0.1, 0.1, 0.3]:
		_across(cab, 6, "", 0.06, 0.6, u - 0.03, u + 0.03, 2)
	_across_both(cab, 6, LAMP, 0.16, 0.5, 0.6, 0.86)
	_block(BLACK, Vector3(0.0, 0.58, 2.95), Vector3(2.3, 0.2, 0.1))
	_blocks(BLACK, Vector3(1.2, 1.62, 2.55), Vector3(0.14, 0.3, 0.06))
	# The bed, planked, and the canvas on its hoops.
	var bed := _body(WOOD, [Vector2(-3.2, 0.78), Vector2(-3.2, 1.24), Vector2(0.86, 1.24), Vector2(0.86, 0.78)], 1.2, 1.2)
	_on_sides(bed, BARK, _plate(-3.2, 0.86, 0.99, 1.02))
	_seams(bed, [-2.9, -1.95, -1.0, -0.05, 0.7], 0.78, 1.24, 0.035, BLACK, 2)
	_across(bed, 0, BARK, 0.46, 0.52, -1.0, 1.0)
	_across_both(bed, 0, TAIL, 0.1, 0.36, 0.78, 0.92)
	_across(bed, 0, PLATE, 0.12, 0.36, -0.7, -0.35)
	var top := _body("auto_canvas", [Vector2(-3.16, 1.22), Vector2(-3.16, 2.5), Vector2(-3.0, 2.7), Vector2(0.66, 2.7),
			Vector2(0.82, 2.5), Vector2(0.82, 1.22)], 1.18, 1.06)
	for z: float in [-2.1, -1.16, -0.22]:
		_on_sides(top, BARK, _plate(z - 0.03, z + 0.03, 1.26, 2.68))
		_across(top, 2, BARK, (z + 2.97) / 3.66, (z + 3.03) / 3.66, -1.0, 1.0)
	_across(top, 0, BLACK, 0.06, 0.9, -0.74, 0.74)
	# Under it.
	_block(BLACK, Vector3(0.0, 0.61, -1.1), Vector3(1.0, 0.34, 3.96), true)
	_blocks(BARK, Vector3(0.88, 0.53, -0.55), Vector3(0.56, 0.5, 1.1), true)
	_arch(cab, 2.06, 0.46, 0.56)
	for z: float in [-2.1, 2.06]:
		_wheels(1.17, z, 0.46, 0.3, 0.55)


## The driver's end of a train, to go on the end of a carriage 4.6 m wide. Its
## floor is at 0 and the end of the carriage at z = 0.
func _train_front() -> void:
	var b := _body("", [Vector2(-0.02, -0.72), Vector2(-0.02, 2.72), Vector2(0.2, 2.62), Vector2(0.36, 1.2),
			Vector2(0.42, 0.86), Vector2(0.42, -0.72)], 2.28, 2.12)
	_across(b, 2, BLACK, 0.03, 0.14, -0.44, 0.44)
	_across(b, 2, "auto_sign", 0.055, 0.115, -0.34, 0.34, 2)
	_across_both(b, 2, GLASS, 0.18, 0.88, 0.24, 0.9)
	_across(b, 2, GLASS, 0.24, 0.8, -0.16, 0.16)
	for u: float in [-0.2, 0.2]:
		_across(b, 2, GAP, 0.16, 1.0, u - 0.006, u + 0.006)
		_across(b, 4, GAP, 0.0, 0.54, u - 0.006, u + 0.006, 2)
	_across(b, 4, "auto_band", 0.06, 0.24, -1.0, 1.0)
	_across_both(b, 4, LAMP, 0.32, 0.45, 0.56, 0.8)
	_across_both(b, 4, TAIL, 0.34, 0.43, 0.82, 0.92)
	_across(b, 4, BLACK, 0.58, 1.0, -1.0, 1.0)
	_block(RIM, Vector3(0.0, -0.4, 0.56), Vector3(0.42, 0.3, 0.3), true)
	_blocks(BLACK, Vector3(2.3, 1.75, 0.32), Vector3(0.16, 0.36, 0.1))


# ------------------------------------------------------------------ others

## A farm cart with hay in it, its shafts forward and propped up.
func _cart() -> void:
	var b := _body(WOOD, [Vector2(-1.32, 0.62), Vector2(-1.45, 1.28), Vector2(1.45, 1.28), Vector2(1.32, 0.62)], 0.6, 0.72)
	for y: float in [0.83, 1.05]:
		_on_sides(b, BARK, _plate(-1.35, 1.35, y - 0.014, y + 0.014))
		for end in [0, 2]:
			var t := (y - 0.62) / 0.66 if end == 0 else (1.28 - y) / 0.66
			_across(b, end, BARK, t - 0.02, t + 0.02, -1.0, 1.0)
	_seams(b, [-1.1, 0.0, 1.1], 0.62, 1.28, 0.05, BARK)
	_body("auto_hay", [Vector2(-1.3, 1.26), Vector2(-0.9, 1.44), Vector2(0.8, 1.46), Vector2(1.3, 1.26)], 0.62, 0.36, false)
	_wheels(0.88, 0.0, 0.56, 0.1, 0.8, BARK, WOOD)
	_block(BARK, Vector3(0.0, 0.56, 0.0), Vector3(1.6, 0.1, 0.12))
	_blocks(BARK, Vector3(0.36, 0.72, 2.1), Vector3(0.09, 0.09, 1.7), true)
	_block(BARK, Vector3(0.0, 0.72, 2.86), Vector3(0.63, 0.07, 0.07))
	_block(BARK, Vector3(0.0, 0.31, 1.24), Vector3(0.09, 0.62, 0.09))


func _forklift() -> void:
	var b := _body("", [Vector2(-1.48, 0.2), Vector2(-1.55, 0.6), Vector2(-1.45, 1.06), Vector2(-0.42, 1.1),
			Vector2(0.72, 0.64), Vector2(0.75, 0.2)], 0.6, 0.58)
	_on_sides(b, BLACK, [Vector2(-1.5, 0.26), Vector2(-1.55, 0.6), Vector2(-1.5, 0.84), Vector2(-1.14, 0.84)])
	_across(b, 0, BLACK, 0.1, 0.94, -1.0, 1.0)
	_across(b, 1, BLACK, 0.0, 0.5, -1.0, 1.0)
	_across_both(b, 1, TAIL, 0.6, 0.86, 0.66, 0.92)
	_on_sides(b, GAP, _plate(-0.34, -0.3, 0.3, 0.98))
	# The seat, the wheel, and the cage over them.
	_block(BLACK, Vector3(0.0, 1.17, -0.8), Vector3(0.52, 0.16, 0.5), true)
	_block(BLACK, Vector3(0.0, 1.5, -1.06), Vector3(0.52, 0.6, 0.12), true)
	_block(BLACK, Vector3(0.0, 1.12, 0.08), Vector3(0.07, 0.66, 0.07))
	_block(BLACK, Vector3(0.0, 1.45, 0.02), Vector3(0.36, 0.05, 0.34))
	_blocks(BLACK, Vector3(0.53, 1.62, -1.24), Vector3(0.07, 1.2, 0.07), true)
	_blocks(BLACK, Vector3(0.53, 1.44, 0.42), Vector3(0.07, 1.56, 0.07), true)
	_block(BLACK, Vector3(0.0, 2.22, -0.41), Vector3(1.13, 0.06, 1.74), true)
	_block("auto_sign", Vector3(0.0, 2.3, -1.1), Vector3(0.12, 0.12, 0.12))
	# The mast and the forks.
	_blocks(BLACK, Vector3(0.38, 1.52, 0.86), Vector3(0.12, 2.96, 0.16), true)
	for y: float in [0.3, 1.5, 2.9]:
		_block(BLACK, Vector3(0.0, y, 0.86), Vector3(0.66, 0.1, 0.1), true)
	_block(RIM, Vector3(0.0, 1.5, 0.9), Vector3(0.09, 2.7, 0.09))
	_block(RIM, Vector3(0.0, 0.42, 0.97), Vector3(1.0, 0.5, 0.06), true)
	_blocks(RIM, Vector3(0.28, 0.12, 1.6), Vector3(0.13, 0.06, 1.22), true)
	_wheels(0.62, 0.42, 0.3, 0.22)
	_wheels(0.6, -1.08, 0.24, 0.18)


func _pallet_truck() -> void:
	_blocks("", Vector3(0.22, 0.14, 0.34), Vector3(0.18, 0.08, 1.2), true)
	_block("", Vector3(0.0, 0.26, -0.36), Vector3(0.6, 0.34, 0.24), true)
	_block(BLACK, Vector3(0.0, 0.44, -0.56), Vector3(0.18, 0.44, 0.18), true)
	_block(BLACK, Vector3(0.0, 0.88, -0.6), Vector3(0.06, 0.56, 0.06), true)
	_block(BLACK, Vector3(0.0, 1.16, -0.6), Vector3(0.42, 0.06, 0.06), true)
	_wheels(0.13, -0.56, 0.1, 0.07, 0.0)
	_wheels(0.27, 0.76, 0.06, 0.09, 0.0)
