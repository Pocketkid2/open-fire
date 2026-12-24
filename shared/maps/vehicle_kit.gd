class_name VehicleKit
## Cars, vans, buses, lorries, trucks, carts and forklifts for the blockout maps,
## made in code. A vehicle is a few convex bodies, which are what is solid about
## it, with lights and lines laid on them as flat patches, and glass in its
## windows. Each kind is made once and stands wherever a map wants one, in whatever
## colour.
##
## To a bullet it is thin sheet metal round nothing, except for the engine. Its
## windows are panes like any other (GlassPane): they break. Inside there is a floor
## at the height of the doors, with the seats sticking out of it, because no more
## than that is ever seen. Nobody gets in there.
##
## Its frame: +Z is forward, Y up, and the ground is at 0. Everything drawn is a
## face with four corners, like the rest of a blockout map, and goes into the same
## few meshes (BlockoutMap._merge_visuals).

## What they are painted with besides the colour a map gives them, which is "".
const PAINTS := {
	"auto_black": [Color(0.014, 0.014, 0.016), Surface.METAL],
	"auto_gap": [Color(0.022, 0.022, 0.025), Surface.METAL],
	"auto_rim": [Color(0.16, 0.17, 0.19), Surface.METAL],
	"auto_seat": [Color(0.05, 0.05, 0.056), Surface.PLANT],
	"auto_lamp": [Color(0.86, 0.85, 0.76), Surface.GLASS],
	"auto_tail": [Color(0.55, 0.03, 0.025), Surface.GLASS],
	"auto_plate": [Color(0.75, 0.7, 0.45), Surface.METAL],
	"auto_sign": [Color(0.85, 0.42, 0.04), Surface.METAL],
	"auto_wood": [Color(0.3, 0.17, 0.075), Surface.WOOD],
	"auto_bark": [Color(0.12, 0.07, 0.035), Surface.WOOD],
	"auto_cover": [Color(0.1, 0.14, 0.05), Surface.METAL],
	"auto_hay": [Color(0.6, 0.42, 0.12), Surface.PLANT],
	"auto_band": [Color(0.45, 0.03, 0.03), Surface.METAL],
}
const BLACK := "auto_black"
const GAP := "auto_gap"
const RIM := "auto_rim"
const SEAT := "auto_seat"
const LAMP := "auto_lamp"
const TAIL := "auto_tail"
const PLATE := "auto_plate"
const WOOD := "auto_wood"
const BARK := "auto_bark"

## How thick the sheet metal of a car is, that of what carries a load, a wheel, and
## the boards of a cart. In metres.
const SHEET := 0.006
const PANEL := 0.01
const TYRE := 0.015
const BOARD := 0.03
## How thick the glass is.
const PANE := 0.01

## A patch lies this far off what it is on, for each level it is above it. Two
## patches that overlap need different levels, or they flicker.
const LIFT := 0.008
## Half the width of the line round a door.
const LINE := 0.011
const WHEEL_SIDES := 10

## What is solid, what each of them is made of (see Surface.dress) and its faces.
var solids: Array[ConvexPolygonShape3D] = []
var made_of := PackedFloat32Array()
var planes: Array = []
## The glass: [place, size, lean] of every pane, and its tint. See GlassPane.
var panes: Array = []
var tint := GlassPane.GREY
## The room behind the glass, where bullets may go and players may not.
var cabins: Array[ConvexPolygonShape3D] = []
var faces := {} ## colour -> [corners, normals], four corners to a face
var patches := {} ## the same for what is laid flat on them, which throws no shadow
var meshes := {} ## [colour, whether of patches] -> the same as a mesh

var _cuts: Array[Plane] = [] # the faces of the body being made

static var _made := {}


static func make(kind: String) -> VehicleKit:
	if not _made.has(kind):
		var v := VehicleKit.new()
		v.call("_" + kind)
		_made[kind] = v
	return _made[kind]


static func kinds() -> Array[String]:
	return ["car", "estate", "pickup", "van", "bus", "lorry", "truck", "cart", "forklift", "pallet_truck", "train_front"]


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
		corners = [a, d, c, b]
	if lift == 0.0:
		_cuts.append(Plane(n, a))
	var where := faces if lift == 0.0 else patches
	if not where.has(color):
		where[color] = [PackedVector3Array(), PackedVector3Array()]
	for p: Vector3 in corners:
		where[color][0].append(p + n * lift)
		where[color][1].append(n)


## Make the body whose faces were just given solid.
func _solid(points: PackedVector3Array, material: int, skin: float) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	solids.append(shape)
	made_of.append(material)
	made_of.append(skin)
	planes.append(Surface.distinct(_cuts))


static func _material(color: String) -> int:
	return PAINTS[color][1] if PAINTS.has(color) else Surface.METAL


static func _outline(outline: Array, low: float, high: float) -> Body:
	var b := Body.new()
	b.low = low
	b.high = high
	for p: Vector2 in outline:
		b.outline.append(p)
		b.y0 = minf(b.y0, p.y)
		b.y1 = maxf(b.y1, p.y)
		b.middle += p / outline.size()
	return b


## Not solid with a `skin` below 0.
func _body(color: String, outline: Array, low: float, high: float, skin := SHEET) -> Body:
	var b := _outline(outline, low, high)
	var n := outline.size()
	var points := PackedVector3Array()
	_cuts.clear()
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
	if skin >= 0.0:
		_solid(points, _material(color), skin)
	return b


## The room behind the glass. Nothing of it is drawn.
func _cabin(outline: Array, low: float, high: float) -> Body:
	var b := _outline(outline, low, high)
	var points := PackedVector3Array()
	for p in b.outline:
		points.append(b.at(-1.0, p))
		points.append(b.at(1.0, p))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	cabins.append(shape)
	return b


## Glass between four corners, the lower two first and the upper two above them.
func _glass(a: Vector3, b: Vector3, over_a: Vector3, over_b: Vector3) -> void:
	var u := (b - a).normalized()
	var n := u.cross(over_a - a).normalized()
	var v := n.cross(u)
	var size := Vector3(a.distance_to(b), (over_a - a).dot(v), PANE)
	panes.append([Transform3D(Basis(u, v, n), a + u * size.x * 0.5 + v * size.y * 0.5), size, Vector2((over_a - a).dot(u), (over_b - b).dot(u))])


## A window on one side of a cabin (-1 or 1), or on both (0): from `z0` to `z1` at
## its lower edge `y0` and from `z2` to `z3` at its upper edge `y1`.
func _side_glass(b: Body, side: float, z0: float, z1: float, y0: float, z2: float, z3: float, y1: float) -> void:
	for s: float in ([-1.0, 1.0] if side == 0.0 else [side]):
		_glass(b.at(s, Vector2(z0, y0)), b.at(s, Vector2(z1, y0)), b.at(s, Vector2(z2, y1)), b.at(s, Vector2(z3, y1)))


## A window in the front or the back of a cabin. See _across().
func _cross_glass(b: Body, i: int, t0: float, t1: float, u0 := -0.94, u1 := 0.94) -> void:
	var p := b.outline[i]
	var q := b.outline[(i + 1) % b.outline.size()]
	var low := p.lerp(q, t0)
	var high := p.lerp(q, t1)
	if low.y > high.y:
		var other := low
		low = high
		high = other
	_glass(b.at(u0, low), b.at(u1, low), b.at(u0, high), b.at(u1, high))


## A post on either side of a cabin, between four corners (z, y), going round. It
## stands out a little and goes `deep` metres in.
func _posts(b: Body, corners: Array, color := "", deep := 0.07) -> void:
	for side: float in [-1.0, 1.0]:
		var outer := []
		var inner := []
		var middle := Vector3.ZERO
		for p: Vector2 in corners:
			var at := b.at(side, p)
			outer.append(at + Vector3(side * 0.012, 0.0, 0.0))
			inner.append(at - Vector3(side * deep, 0.0, 0.0))
			middle += (outer[-1] + inner[-1]) / 8.0
		_cuts.clear()
		_face(color, outer[0], outer[1], outer[2], outer[3], Vector3(side, 0.0, 0.0))
		_face(color, inner[0], inner[1], inner[2], inner[3], Vector3(-side, 0.0, 0.0))
		for i in 4:
			var j := (i + 1) % 4
			_face(color, outer[i], outer[j], inner[j], inner[i], (outer[i] + outer[j] + inner[i] + inner[j]) * 0.25 - middle)
		_solid(PackedVector3Array(outer + inner), _material(color), SHEET)


## Not solid with a `skin` below 0.
func _block(color: String, center: Vector3, size: Vector3, skin := -1.0) -> void:
	var h := size * 0.5
	_cuts.clear()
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
	if skin >= 0.0:
		_solid(_corners(center, h), _material(color), skin)


static func _corners(center: Vector3, half: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in 8:
		points.append(center + half * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0))
	return points


## The engine: solid metal, and out of sight.
func _engine(center: Vector3, size: Vector3) -> void:
	_cuts.clear()
	for axis in 3:
		for end: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = end
			_cuts.append(Plane(n, center + n * size * 0.5))
	_solid(_corners(center, size * 0.5), Surface.METAL, 0.0)


## A seat, as far as it sticks out above the doors.
func _seats(xs: Array, y: float, z: float, high := 0.3, wide := 0.48) -> void:
	for x: float in xs:
		_block(SEAT, Vector3(x, y + high * 0.5, z), Vector3(wide, high, 0.12))
		_block(SEAT, Vector3(x, y + high + 0.05, z - 0.01), Vector3(wide * 0.5, 0.12, 0.09))


## The same block on the left and on the right.
func _blocks(color: String, center: Vector3, size: Vector3, skin := -1.0) -> void:
	_block(color, center, size, skin)
	_block(color, Vector3(-center.x, center.y, center.z), size, skin)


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
		_cuts.clear()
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
		_solid(points, _material(tyre), TYRE if tyre == BLACK else BOARD)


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
	var cabin := _cabin([back, top, Vector2(0.28, 1.47), Vector2(1.1, 0.9)], 0.82, 0.68)
	var roof_back := top.x - 0.02
	_body("", [Vector2(roof_back, 1.44), Vector2(roof_back + 0.05, 1.495), Vector2(0.24, 1.495), Vector2(0.32, 1.44)], 0.7, 0.67)
	# The glass, and the posts between.
	_cross_glass(cabin, 2, 0.06, 0.97)
	_cross_glass(cabin, 0, 0.04, 0.94)
	_side_glass(cabin, 0.0, -0.29, 0.98, 0.94, -0.29, 0.22, 1.44)
	_posts(cabin, [Vector2(1.12, 0.9), Vector2(0.98, 0.9), Vector2(0.2, 1.45), Vector2(0.31, 1.45)])
	_posts(cabin, [Vector2(-0.28, 0.92), Vector2(-0.38, 0.92), Vector2(-0.38, 1.45), Vector2(-0.28, 1.45)])
	var rear := back.x + (0.14 if estate else 0.3)
	_posts(cabin, [Vector2(back.x, 0.92), Vector2(rear, 0.92), Vector2(top.x + 0.12, 1.45), Vector2(top.x - 0.02, 1.45)])
	if estate:
		_posts(cabin, [Vector2(-1.17, 0.92), Vector2(-1.26, 0.92), Vector2(-1.26, 1.45), Vector2(-1.17, 1.45)])
		_side_glass(cabin, 0.0, -1.16, -0.39, 0.94, -1.16, -0.39, 1.44)
		_side_glass(cabin, 0.0, rear, -1.27, 0.94, top.x + 0.12, -1.27, 1.44)
	else:
		_side_glass(cabin, 0.0, rear, -0.39, 0.94, top.x + 0.12, -0.39, 1.44)
	# Inside.
	_across(low, 3, GAP, 0.0, 0.92, -0.86, 0.86)
	_across(low, 2, GAP, 0.1 if estate else 0.5, 1.0, -0.86, 0.86)
	_seats([-0.36, 0.36], 0.94, -0.28)
	_seats([-0.4, 0.0, 0.4], 0.94, -1.12, 0.22, 0.38)
	_block(BLACK, Vector3(0.0, 0.97, 0.86), Vector3(1.4, 0.08, 0.26))
	_block(BLACK, Vector3(-0.36, 1.05, 0.52), Vector3(0.34, 0.3, 0.04))
	_engine(Vector3(0.0, 0.56, 1.5), Vector3(0.7, 0.38, 0.6))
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


## One with four seats' worth of cab and an open bed behind.
func _pickup() -> void:
	var low := _body("", [Vector2(-0.55, 0.42), Vector2(-0.55, 1.08), Vector2(1.2, 1.08), Vector2(2.3, 0.98), Vector2(2.42, 0.84), Vector2(2.42, 0.42)], 0.95, 0.93)
	var cabin := _cabin([Vector2(-0.52, 1.08), Vector2(-0.42, 1.74), Vector2(0.5, 1.74), Vector2(1.14, 1.08)], 0.88, 0.74)
	_body("", [Vector2(-0.46, 1.71), Vector2(-0.4, 1.78), Vector2(0.46, 1.78), Vector2(0.54, 1.71)], 0.77, 0.74)
	_cross_glass(cabin, 2, 0.06, 0.97)
	_cross_glass(cabin, 0, 0.06, 0.94)
	_side_glass(cabin, 0.0, -0.34, 1.03, 1.1, -0.34, 0.42, 1.71)
	_posts(cabin, [Vector2(1.17, 1.07), Vector2(1.03, 1.07), Vector2(0.41, 1.72), Vector2(0.53, 1.72)])
	_posts(cabin, [Vector2(-0.53, 1.07), Vector2(-0.35, 1.07), Vector2(-0.35, 1.72), Vector2(-0.45, 1.72)])
	_across(low, 1, GAP, 0.0, 0.94, -0.86, 0.86)
	_seats([-0.4, 0.4], 1.08, -0.18)
	_block(BLACK, Vector3(0.0, 1.12, 0.94), Vector3(1.5, 0.08, 0.24))
	_block(BLACK, Vector3(-0.4, 1.21, 0.62), Vector3(0.34, 0.3, 0.04))
	_engine(Vector3(0.0, 0.7, 1.72), Vector3(0.75, 0.42, 0.7))
	# The bed: a floor, two sides and a tailgate.
	_block("", Vector3(0.0, 0.64, -1.52), Vector3(1.88, 0.24, 1.94), PANEL)
	_blocks("", Vector3(0.9, 0.92, -1.52), Vector3(0.09, 0.32, 1.94), PANEL)
	_block("", Vector3(0.0, 0.92, -2.45), Vector3(1.71, 0.32, 0.08), PANEL)
	_block(GAP, Vector3(0.0, 0.77, -1.5), Vector3(1.7, 0.03, 1.82))
	_blocks(TAIL, Vector3(0.82, 0.72, -2.5), Vector3(0.18, 0.14, 0.03))
	_block(BLACK, Vector3(0.0, 0.5, -2.52), Vector3(1.8, 0.14, 0.12))
	_block(PLATE, Vector3(0.0, 0.66, -2.5), Vector3(0.44, 0.12, 0.03))
	_seams(low, [1.05, -0.48], 0.5, 1.06)
	_on_sides(low, GAP, _plate(-0.4, -0.22, 0.94, 0.98))
	_on_sides(low, BLACK, _plate(-0.54, 1.1, 0.422, 0.5))
	_arch(low, 1.55, 0.4, 0.5)
	for z: float in [-1.5, 1.55]:
		_wheels(0.98, z, 0.4, 0.26)
	_blocks(BLACK, Vector3(1.0, 1.22, 1.0), Vector3(0.18, 0.18, 0.08))
	_across(low, 4, BLACK, 0.1, 0.52, -0.5, 0.5)
	_across_both(low, 4, LAMP, 0.08, 0.5, 0.58, 0.95)
	_block(BLACK, Vector3(0.0, 0.5, 2.46), Vector3(1.86, 0.18, 0.12))


func _van() -> void:
	var low := _body("", [Vector2(-2.5, 0.38), Vector2(-2.5, 1.38), Vector2(2.22, 1.38), Vector2(2.32, 1.28), Vector2(2.52, 1.0), Vector2(2.55, 0.38)], 1.0, 0.97)
	var load := _body("", [Vector2(-2.5, 1.37), Vector2(-2.5, 2.28), Vector2(-2.38, 2.42), Vector2(-1.0, 2.42), Vector2(0.5, 2.42), Vector2(0.5, 1.37)], 0.97, 0.94, PANEL)
	var cabin := _cabin([Vector2(0.5, 1.38), Vector2(0.5, 2.4), Vector2(1.42, 2.26), Vector2(2.24, 1.36)], 0.965, 0.935)
	_body("", [Vector2(0.48, 2.3), Vector2(0.48, 2.418), Vector2(1.0, 2.418), Vector2(1.47, 2.2)], 0.945, 0.94)
	_cross_glass(cabin, 2, 0.06, 0.97)
	_side_glass(cabin, 0.0, 0.76, 2.08, 1.41, 0.76, 1.46, 2.2)
	_posts(cabin, [Vector2(0.48, 1.36), Vector2(0.75, 1.36), Vector2(0.75, 2.32), Vector2(0.48, 2.32)])
	_posts(cabin, [Vector2(2.26, 1.35), Vector2(2.09, 1.35), Vector2(1.37, 2.22), Vector2(1.47, 2.22)])
	_across(low, 1, GAP, 0.62, 0.99, -0.92, 0.92)
	_seats([-0.45, 0.45], 1.38, 0.78, 0.4)
	_block(BLACK, Vector3(0.0, 1.43, 1.94), Vector3(1.7, 0.1, 0.4))
	_block(BLACK, Vector3(-0.45, 1.53, 1.6), Vector3(0.4, 0.34, 0.05))
	_engine(Vector3(0.0, 0.82, 1.95), Vector3(0.7, 0.5, 0.7))
	# The driver's door, the sliding door and its rail.
	_seams(low, [0.6, 1.24, -0.72], 0.5, 1.36)
	_seams(load, [-0.72], 1.4, 2.2)
	_on_sides(low, GAP, _plate(-2.2, -0.74, 1.27, 1.32))
	for z: float in [0.66, 0.36]:
		_on_sides(low, BLACK, _plate(z, z + 0.18, 1.2, 1.24))
	_on_sides(low, BLACK, _plate(-1.1, 1.2, 0.382, 0.5))
	for z: float in [-1.55, 1.68]:
		_arch(low, z, 0.36, 0.45)
		_wheels(1.03, z, 0.36, 0.24)
	_blocks(BLACK, Vector3(1.09, 1.52, 1.84), Vector3(0.2, 0.28, 0.1))
	# The front.
	_across(low, 3, BLACK, 0.06, 0.6, -0.88, 0.88)
	_across(low, 4, BLACK, 0.1, 0.46, -0.5, 0.5)
	_across_both(low, 4, LAMP, 0.08, 0.44, 0.57, 0.95)
	_across(low, 4, BLACK, 0.66, 0.99, -1.0, 1.0)
	_across(low, 4, PLATE, 0.7, 0.86, -0.26, 0.26, 2)
	# The doors at the back.
	_across(low, 0, GAP, 0.17, 0.99, -0.013, 0.013)
	_across(load, 0, GAP, 0.01, 0.95, -0.013, 0.013)
	_across_both(low, 0, TAIL, 0.45, 0.98, 0.87, 0.98)
	_across(low, 0, BLACK, 0.0, 0.16, -1.0, 1.0)
	_across(low, 0, PLATE, 0.38, 0.52, 0.2, 0.7)
	_across(low, 0, BLACK, 0.7, 0.76, 0.06, 0.24)


# ------------------------------------------------------------------ large ones

func _bus() -> void:
	var low := _body("", [Vector2(-5.3, 0.4), Vector2(-5.3, 1.4), Vector2(5.28, 1.4), Vector2(5.3, 0.4)], 1.25, 1.23)
	var cabin := _cabin([Vector2(-5.3, 1.4), Vector2(-5.3, 2.5), Vector2(5.22, 2.5), Vector2(5.28, 1.4)], 1.23, 1.205)
	_body("", [Vector2(-5.31, 2.46), Vector2(-5.31, 2.8), Vector2(-5.18, 2.94), Vector2(5.0, 2.94), Vector2(5.2, 2.8), Vector2(5.24, 2.46)], 1.215, 1.19)
	# Windows with posts between, and on the right two doors.
	for i in 7:
		var z := -5.02 + i * 1.44
		_side_glass(cabin, 0.0, z, z + 1.34, 1.42, z, z + 1.34, 2.46)
		_posts(cabin, [Vector2(z - 0.11, 1.38), Vector2(z + 0.01, 1.38), Vector2(z + 0.01, 2.48), Vector2(z - 0.11, 2.48)])
	_posts(cabin, [Vector2(-5.31, 1.38), Vector2(-5.12, 1.38), Vector2(-5.12, 2.48), Vector2(-5.31, 2.48)])
	_posts(cabin, [Vector2(5.05, 1.38), Vector2(5.29, 1.38), Vector2(5.23, 2.48), Vector2(5.05, 2.48)])
	_cross_glass(cabin, 2, 0.04, 0.98)
	_cross_glass(cabin, 0, 0.04, 0.96)
	_across(low, 1, GAP, 0.01, 0.99, -0.95, 0.95)
	for i in 6:
		_seats([-0.64, 0.64], 1.4, -4.3 + i * 1.44, 0.34, 0.88)
	_seats([-0.7], 1.4, 4.1, 0.42)
	_block(BLACK, Vector3(0.0, 1.46, 5.0), Vector3(2.2, 0.12, 0.44))
	_block(BLACK, Vector3(-0.7, 1.58, 4.62), Vector3(0.5, 0.4, 0.05))
	_engine(Vector3(0.0, 0.9, -4.6), Vector3(1.4, 0.7, 0.9))
	for z: float in [-0.7, 3.62]:
		_on_side(low, 1.0, BLACK, _plate(z - 0.04, z + 1.26, 0.44, 1.39))
		_on_side(low, 1.0, GAP, _plate(z + 0.6, z + 0.63, 0.46, 1.38), 2)
	_on_side(low, -1.0, PLATE, _plate(-5.2, 5.0, 1.14, 1.24))
	_on_side(low, 1.0, PLATE, _plate(-5.2, -0.78, 1.14, 1.24))
	_on_side(low, 1.0, PLATE, _plate(0.6, 3.54, 1.14, 1.24))
	for z: float in [-3.2, 2.4]:
		_arch(low, z, 0.48, 0.6)
		_wheels(1.27, z, 0.48, 0.3)
	_block("", Vector3(0.0, 3.03, -2.6), Vector3(1.7, 0.2, 2.4), SHEET)
	_block("", Vector3(0.0, 3.03, 2.0), Vector3(1.5, 0.2, 1.6), SHEET)
	_blocks(BLACK, Vector3(1.32, 2.2, 5.24), Vector3(0.14, 0.42, 0.14))
	# The front, with its sign.
	_block(BLACK, Vector3(0.0, 2.64, 5.24), Vector3(1.8, 0.24, 0.06))
	_block("auto_sign", Vector3(0.0, 2.64, 5.27), Vector3(1.4, 0.16, 0.03))
	_across_both(low, 2, LAMP, 0.32, 0.58, 0.62, 0.93)
	_across(low, 2, BLACK, 0.3, 0.6, -0.4, 0.4)
	_across(low, 2, BLACK, 0.82, 1.0, -1.0, 1.0)
	_across(low, 2, PLATE, 0.66, 0.78, -0.2, 0.2)
	# The back.
	_across(low, 0, BLACK, 0.44, 0.9, -0.62, 0.62)
	_across_both(low, 0, TAIL, 0.4, 0.94, 0.78, 0.95)
	_across(low, 0, BLACK, 0.0, 0.16, -1.0, 1.0)
	_across(low, 0, PLATE, 0.24, 0.36, -0.2, 0.2)


func _lorry() -> void:
	var box := _body("", [Vector2(-5.6, 1.2), Vector2(-5.6, 3.8), Vector2(2.4, 3.8), Vector2(2.4, 1.2)], 1.25, 1.25, PANEL)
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
	_block(BLACK, Vector3(0.0, 0.96, -1.6), Vector3(2.4, 0.48, 8.2), PANEL)
	_block(RIM, Vector3(-0.92, 0.54, 1.2), Vector3(0.56, 0.36, 1.3), SHEET)
	_block(BLACK, Vector3(0.92, 0.54, 1.2), Vector3(0.56, 0.36, 1.0), SHEET)
	_blocks(RIM, Vector3(1.19, 0.5, -1.4), Vector3(0.05, 0.12, 3.4))
	_blocks(RIM, Vector3(1.19, 0.62, -3.0), Vector3(0.05, 0.36, 0.06))
	_block(RIM, Vector3(0.0, 0.62, -5.6), Vector3(2.3, 0.14, 0.1))
	_blocks(TAIL, Vector3(0.95, 0.85, -5.72), Vector3(0.36, 0.13, 0.05))
	_block(PLATE, Vector3(0.0, 0.85, -5.72), Vector3(0.5, 0.12, 0.05))
	for z: float in [-4.92, -3.86]:
		_wheels(1.22, z, 0.48, 0.42)
	# The cab.
	var cab := _body("", [Vector2(2.95, 0.55), Vector2(2.95, 1.8), Vector2(5.0, 1.8), Vector2(5.02, 1.7), Vector2(5.05, 0.95), Vector2(5.05, 0.55)], 1.2, 1.18)
	var cabin := _cabin([Vector2(3.05, 1.8), Vector2(3.05, 3.0), Vector2(4.7, 2.92), Vector2(4.99, 1.8)], 1.18, 1.165)
	_body("", [Vector2(2.95, 2.86), Vector2(2.95, 3.02), Vector2(3.2, 3.12), Vector2(4.45, 3.12), Vector2(4.72, 2.97), Vector2(4.74, 2.86)], 1.172, 1.16)
	_block("", Vector3(0.0, 2.33, 3.0), Vector3(2.33, 1.08, 0.1), SHEET)
	_body("", [Vector2(2.98, 3.05), Vector2(2.98, 3.68), Vector2(3.14, 3.72), Vector2(4.3, 3.08)], 1.05, 0.98)
	_cross_glass(cabin, 2, 0.06, 0.97)
	_side_glass(cabin, 0.0, 3.74, 4.84, 1.84, 3.74, 4.6, 2.84)
	_posts(cabin, [Vector2(3.04, 1.78), Vector2(3.73, 1.78), Vector2(3.73, 2.88), Vector2(3.04, 2.88)])
	_posts(cabin, [Vector2(5.01, 1.78), Vector2(4.85, 1.78), Vector2(4.61, 2.88), Vector2(4.74, 2.88)])
	_across(cab, 1, GAP, 0.06, 0.98, -0.94, 0.94)
	_seats([-0.6, 0.6], 1.8, 3.6, 0.5)
	_block(BLACK, Vector3(0.0, 1.86, 4.72), Vector3(2.1, 0.12, 0.42))
	_block(BLACK, Vector3(-0.6, 2.0, 4.36), Vector3(0.46, 0.4, 0.05))
	_engine(Vector3(0.0, 1.15, 4.05), Vector3(0.9, 0.7, 1.3))
	_seams(cab, [3.62, 4.84], 1.12, 1.78)
	_on_sides(cab, BLACK, _plate(3.7, 3.88, 1.66, 1.7))
	_on_sides(cab, BLACK, _plate(2.96, 5.04, 0.55, 0.7))
	_arch(cab, 3.95, 0.48, 0.6)
	_wheels(1.22, 3.95, 0.48, 0.32)
	_blocks(BLACK, Vector3(1.32, 2.3, 4.74), Vector3(0.18, 0.5, 0.1))
	_blocks(RIM, Vector3(1.0, 2.3, 2.7), Vector3(0.15, 2.7, 0.15))
	_across(cab, 3, BLACK, 0.08, 0.98, -0.66, 0.66)
	for t: float in [0.24, 0.46, 0.68]:
		_across(cab, 3, RIM, t, t + 0.06, -0.6, 0.6, 2)
	_across(cab, 4, RIM, 0.0, 1.0, -1.0, 1.0)
	_across_both(cab, 4, LAMP, 0.16, 0.72, 0.64, 0.92, 2)
	_across(cab, 4, PLATE, 0.36, 0.68, -0.22, 0.22, 2)


## An old truck with a metal cover over the back.
func _truck() -> void:
	var cab := _body("", [Vector2(0.9, 0.5), Vector2(0.9, 1.32), Vector2(2.84, 1.32), Vector2(2.9, 1.15), Vector2(2.9, 0.8), Vector2(2.9, 0.5)], 1.14, 1.1)
	var cabin := _cabin([Vector2(0.98, 1.32), Vector2(0.98, 2.14), Vector2(2.53, 2.1), Vector2(2.84, 1.3)], 1.1, 1.06)
	_body("", [Vector2(0.9, 2.04), Vector2(1.0, 2.2), Vector2(2.35, 2.2), Vector2(2.56, 2.04)], 1.075, 1.06)
	_block("", Vector3(0.0, 1.69, 0.94), Vector3(2.12, 0.76, 0.08), SHEET)
	# Two panes in front, a window in each door.
	_cross_glass(cabin, 2, 0.08, 0.95, -0.94, -0.03)
	_cross_glass(cabin, 2, 0.08, 0.95, 0.03, 0.94)
	_side_glass(cabin, 0.0, 1.5, 2.7, 1.34, 1.5, 2.46, 2.04)
	_posts(cabin, [Vector2(0.9, 1.3), Vector2(1.49, 1.3), Vector2(1.49, 2.06), Vector2(0.9, 2.06)])
	_posts(cabin, [Vector2(2.86, 1.29), Vector2(2.71, 1.29), Vector2(2.47, 2.06), Vector2(2.58, 2.06)])
	_across(cab, 1, GAP, 0.05, 0.98, -0.94, 0.94)
	_seats([-0.55, 0.0, 0.55], 1.32, 1.42, 0.36)
	_block(BLACK, Vector3(-0.55, 1.46, 2.3), Vector3(0.44, 0.4, 0.05))
	_engine(Vector3(0.0, 0.85, 2.35), Vector3(0.8, 0.5, 0.8))
	_seams(cab, [1.4], 0.8, 1.3)
	_seams(cab, [2.62], 0.96, 1.3)
	_on_sides(cab, BLACK, _plate(1.46, 1.6, 1.2, 1.24))
	_across(cab, 3, BLACK, 0.0, 0.9, -0.46, 0.46)
	for u: float in [-0.3, -0.1, 0.1, 0.3]:
		_across(cab, 3, "", 0.04, 0.86, u - 0.03, u + 0.03, 2)
	_across_both(cab, 3, LAMP, 0.2, 0.8, 0.6, 0.86)
	_block(BLACK, Vector3(0.0, 0.58, 2.95), Vector3(2.3, 0.2, 0.1))
	_blocks(BLACK, Vector3(1.2, 1.62, 2.55), Vector3(0.14, 0.3, 0.06))
	# The bed, planked, and the cover on its hoops.
	var bed := _body(WOOD, [Vector2(-3.2, 0.78), Vector2(-3.2, 1.24), Vector2(0.86, 1.24), Vector2(0.86, 0.78)], 1.2, 1.2, BOARD)
	_on_sides(bed, BARK, _plate(-3.2, 0.86, 0.99, 1.02))
	_seams(bed, [-2.9, -1.95, -1.0, -0.05, 0.7], 0.78, 1.24, 0.035, BLACK, 2)
	_across(bed, 0, BARK, 0.46, 0.52, -1.0, 1.0)
	_across_both(bed, 0, TAIL, 0.1, 0.36, 0.78, 0.92)
	_across(bed, 0, PLATE, 0.12, 0.36, -0.7, -0.35)
	var top := _body("auto_cover", [Vector2(-3.16, 1.22), Vector2(-3.16, 2.5), Vector2(-3.0, 2.7), Vector2(0.66, 2.7),
			Vector2(0.82, 2.5), Vector2(0.82, 1.22)], 1.18, 1.06, 0.004)
	for z: float in [-2.1, -1.16, -0.22]:
		_on_sides(top, BLACK, _plate(z - 0.03, z + 0.03, 1.26, 2.68))
		_across(top, 2, BLACK, (z + 2.97) / 3.66, (z + 3.03) / 3.66, -1.0, 1.0)
	_across(top, 0, BLACK, 0.06, 0.9, -0.74, 0.74)
	# Under it.
	_block(BLACK, Vector3(0.0, 0.61, -1.1), Vector3(1.0, 0.34, 3.96), PANEL)
	_blocks(BARK, Vector3(0.88, 0.53, -0.55), Vector3(0.56, 0.5, 1.1), BOARD)
	_arch(cab, 2.06, 0.46, 0.56)
	for z: float in [-2.1, 2.06]:
		_wheels(1.17, z, 0.46, 0.3, 0.55)


## The driver's end of a train, to go on the open end of a carriage 4.6 m wide. Its
## floor is at 0 and the end of the carriage at z = 0.
func _train_front() -> void:
	var low := _body("", [Vector2(-0.02, -0.72), Vector2(-0.02, 1.0), Vector2(0.38, 1.0), Vector2(0.42, 0.86), Vector2(0.42, 0.2), Vector2(0.42, -0.72)], 2.28, 2.18, 0.02)
	var cabin := _cabin([Vector2(-0.02, 1.0), Vector2(-0.02, 2.4), Vector2(0.23, 2.4), Vector2(0.38, 1.0)], 2.18, 2.13)
	_body("", [Vector2(-0.02, 2.38), Vector2(-0.02, 2.72), Vector2(0.2, 2.62), Vector2(0.235, 2.38)], 2.14, 2.12, 0.02)
	_cross_glass(cabin, 2, 0.02, 0.98, -0.95, -0.24)
	_cross_glass(cabin, 2, 0.02, 0.98, -0.2, 0.2)
	_cross_glass(cabin, 2, 0.02, 0.98, 0.24, 0.95)
	_posts(cabin, [Vector2(-0.02, 0.98), Vector2(0.385, 0.98), Vector2(0.24, 2.4), Vector2(-0.02, 2.4)], "", 0.14)
	for x: float in [-0.475, 0.475]:
		_block(BLACK, Vector3(x, 1.7, 0.14), Vector3(0.1, 1.4, 0.22), SHEET)
	_block(BLACK, Vector3(0.0, 2.55, 0.225), Vector3(1.4, 0.2, 0.05))
	_block("auto_sign", Vector3(0.0, 2.55, 0.25), Vector3(1.1, 0.12, 0.03))
	_across(low, 3, "auto_band", 0.06, 0.4, -1.0, 1.0)
	_across_both(low, 3, LAMP, 0.5, 0.8, 0.56, 0.8)
	_across_both(low, 3, TAIL, 0.55, 0.75, 0.82, 0.92)
	_across(low, 4, BLACK, 0.3, 1.0, -1.0, 1.0)
	_block(RIM, Vector3(0.0, -0.4, 0.56), Vector3(0.42, 0.3, 0.3), PANEL)
	_blocks(BLACK, Vector3(2.3, 1.75, 0.32), Vector3(0.16, 0.36, 0.1))


# ------------------------------------------------------------------ others

## A farm cart with hay in it, its shafts forward and propped up.
func _cart() -> void:
	var b := _body(WOOD, [Vector2(-1.32, 0.62), Vector2(-1.45, 1.28), Vector2(1.45, 1.28), Vector2(1.32, 0.62)], 0.6, 0.72, BOARD)
	for y: float in [0.83, 1.05]:
		_on_sides(b, BARK, _plate(-1.35, 1.35, y - 0.014, y + 0.014))
		for end in [0, 2]:
			var t := (y - 0.62) / 0.66 if end == 0 else (1.28 - y) / 0.66
			_across(b, end, BARK, t - 0.02, t + 0.02, -1.0, 1.0)
	_seams(b, [-1.1, 0.0, 1.1], 0.62, 1.28, 0.05, BARK)
	_body("auto_hay", [Vector2(-1.3, 1.26), Vector2(-0.9, 1.44), Vector2(0.8, 1.46), Vector2(1.3, 1.26)], 0.62, 0.36, 0.02)
	_wheels(0.88, 0.0, 0.56, 0.1, 0.8, BARK, WOOD)
	_block(BARK, Vector3(0.0, 0.56, 0.0), Vector3(1.6, 0.1, 0.12))
	_blocks(BARK, Vector3(0.36, 0.72, 2.1), Vector3(0.09, 0.09, 1.7), 0.0)
	_block(BARK, Vector3(0.0, 0.72, 2.86), Vector3(0.63, 0.07, 0.07))
	_block(BARK, Vector3(0.0, 0.31, 1.24), Vector3(0.09, 0.62, 0.09))


## What it lifts with is balanced by solid metal behind.
func _forklift() -> void:
	var b := _body("", [Vector2(-1.48, 0.2), Vector2(-1.55, 0.6), Vector2(-1.45, 1.06), Vector2(-0.42, 1.1),
			Vector2(0.72, 0.64), Vector2(0.75, 0.2)], 0.6, 0.58)
	_engine(Vector3(0.0, 0.6, -1.0), Vector3(1.0, 0.7, 0.8))
	_on_sides(b, BLACK, [Vector2(-1.5, 0.26), Vector2(-1.55, 0.6), Vector2(-1.5, 0.84), Vector2(-1.14, 0.84)])
	_across(b, 0, BLACK, 0.1, 0.94, -1.0, 1.0)
	_across(b, 1, BLACK, 0.0, 0.5, -1.0, 1.0)
	_across_both(b, 1, TAIL, 0.6, 0.86, 0.66, 0.92)
	_on_sides(b, GAP, _plate(-0.34, -0.3, 0.3, 0.98))
	# The seat, the wheel, and the cage over them.
	_block(SEAT, Vector3(0.0, 1.17, -0.8), Vector3(0.52, 0.16, 0.5), 0.0)
	_block(SEAT, Vector3(0.0, 1.5, -1.06), Vector3(0.52, 0.6, 0.12), 0.0)
	_block(BLACK, Vector3(0.0, 1.12, 0.08), Vector3(0.07, 0.66, 0.07))
	_block(BLACK, Vector3(0.0, 1.45, 0.02), Vector3(0.36, 0.05, 0.34))
	_blocks(BLACK, Vector3(0.53, 1.62, -1.24), Vector3(0.07, 1.2, 0.07), SHEET)
	_blocks(BLACK, Vector3(0.53, 1.44, 0.42), Vector3(0.07, 1.56, 0.07), SHEET)
	_block(BLACK, Vector3(0.0, 2.22, -0.41), Vector3(1.13, 0.06, 1.74), SHEET)
	_block("auto_sign", Vector3(0.0, 2.3, -1.1), Vector3(0.12, 0.12, 0.12))
	# The mast and the forks.
	_blocks(BLACK, Vector3(0.38, 1.52, 0.86), Vector3(0.12, 2.96, 0.16), PANEL)
	for y: float in [0.3, 1.5, 2.9]:
		_block(BLACK, Vector3(0.0, y, 0.86), Vector3(0.66, 0.1, 0.1), PANEL)
	_block(RIM, Vector3(0.0, 1.5, 0.9), Vector3(0.09, 2.7, 0.09))
	_block(RIM, Vector3(0.0, 0.42, 0.97), Vector3(1.0, 0.5, 0.06), 0.0)
	_blocks(RIM, Vector3(0.28, 0.12, 1.6), Vector3(0.13, 0.06, 1.22), 0.0)
	_wheels(0.62, 0.42, 0.3, 0.22)
	_wheels(0.6, -1.08, 0.24, 0.18)


func _pallet_truck() -> void:
	_blocks("", Vector3(0.22, 0.14, 0.34), Vector3(0.18, 0.08, 1.2), SHEET)
	_block("", Vector3(0.0, 0.26, -0.36), Vector3(0.6, 0.34, 0.24), SHEET)
	_block(BLACK, Vector3(0.0, 0.44, -0.56), Vector3(0.18, 0.44, 0.18), SHEET)
	_block(BLACK, Vector3(0.0, 0.88, -0.6), Vector3(0.06, 0.56, 0.06), SHEET)
	_block(BLACK, Vector3(0.0, 1.16, -0.6), Vector3(0.42, 0.06, 0.06), SHEET)
	_wheels(0.13, -0.56, 0.1, 0.07, 0.0)
	_wheels(0.27, 0.76, 0.06, 0.09, 0.0)
