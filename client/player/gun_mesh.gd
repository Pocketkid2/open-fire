class_name GunMesh
extends RefCounted
## Collects shaped parts into one mesh. A gun drawn as thirty separate boxes
## costs thirty draw calls; collected here it costs one, however much detail
## it has, because the colour and finish of each part travel in its vertices
## (see gun.gdshader).
##
## Guns point down -Z with Y up. Most parts are a side view: an outline drawn
## in (z, y) and given a width, with its edges bevelled and the bevels a shade
## lighter, the way finish wears off an edge.
##
## A plain one is for a gun seen from across a room. It takes the same calls and
## leaves out what cannot be made out from there: bevels, bores, holes, anything
## the size of a pin, and corners that hardly turn.

## Finishes: how rough, how metallic.
const STEEL := Vector2(0.34, 0.45)
const METAL := Vector2(0.5, 0.25)
const POLYMER := Vector2(0.8, 0.0)
const WOOD := Vector2(0.58, 0.0)
const BRASS := Vector2(0.3, 0.55)

## Dark paint for a hole or a slot. Nothing sticks out, it only looks deep.
const HOLE := Color(0.02, 0.02, 0.024)
## What a plain gun does without: parts smaller than this seen from their
## biggest side, in square metres, and corners that stand out less than this
## from a straight line, in metres.
const TINY := 0.0002
const TINY_ROD := 0.0003
const BLUNT := 0.0045
const HOLE_SIDES := 10 ## of the small ones in bored()

## Turns an outline's own X, Y and depth into Z, Y and width.
const SIDE := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _color := Color.WHITE
var _edge := Color.WHITE
var _uv := Vector2.ZERO
var _plain := false
var _hole := false

static var _material: ShaderMaterial


func _init(plain := false) -> void:
	_plain = plain


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://client/player/gun.gdshader")
	return _material


func is_empty() -> bool:
	return _v.is_empty()


## Colour and finish of the parts added from here on.
func paint(color: Color, finish := METAL, glow := 0.0) -> GunMesh:
	_color = Color(color.r, color.g, color.b, finish.x)
	var worn := color.lerp(Color(0.75, 0.76, 0.78), 0.16)
	_edge = Color(worn.r, worn.g, worn.b, finish.x * 0.85)
	_uv = Vector2(finish.y, glow)
	_hole = color == HOLE
	return self


## Everything `other` has collected, on top of what is here.
func add(other: GunMesh) -> void:
	_v.append_array(other._v)
	_n.append_array(other._n)
	_c.append_array(other._c)
	_u.append_array(other._u)


func triangles() -> int:
	return _v.size() / 3


## A side view: `outline` in (z, y), `width` across the gun, centred on `x`.
func side(outline: Array, width: float, bevel := 0.0, x := 0.0) -> void:
	prism(outline, width, bevel, Transform3D(SIDE, Vector3(x, 0.0, 0.0)))


## The same seen from the front: `outline` in (x, y), raised by `y`, running
## from `z0` to `z1`.
func along(outline: Array, z0: float, z1: float, bevel := 0.0, y := 0.0) -> void:
	prism(outline, absf(z1 - z0), bevel, Transform3D(Basis.IDENTITY, Vector3(0.0, y, (z0 + z1) * 0.5)))


## A box, optionally turned about its own middle.
func box(at: Vector3, size: Vector3, bevel := 0.0, turned := Vector3.ZERO) -> void:
	var z := size.z * 0.5
	var y := size.y * 0.5
	prism([Vector2(-z, -y), Vector2(z, -y), Vector2(z, y), Vector2(-z, y)], size.x, bevel,
			Transform3D(Basis.from_euler(turned) * SIDE, at))


## Any flat outline given a depth.
func prism(outline: Array, depth: float, bevel: float, xf: Transform3D) -> void:
	var pts := PackedVector2Array(outline)
	if _plain:
		bevel = 0.0
		if _hole or _is_tiny(pts, depth):
			return
		pts = _blunted(pts)
	var area := 0.0
	var n := pts.size()
	for i in n:
		area += pts[i].cross(pts[(i + 1) % n])
	if area < 0.0:
		pts.reverse()
	var half := depth * 0.5
	bevel = minf(bevel, half * 0.9)
	var inner := _shrunk(pts, bevel) if bevel > 0.0 else pts
	var tris := Geometry2D.triangulate_polygon(inner)
	# Where a side is shorter than the bevel needs, use a finer one.
	while tris.is_empty() and bevel > 0.0:
		bevel = bevel * 0.6 if bevel > 0.0006 else 0.0
		inner = _shrunk(pts, bevel)
		tris = Geometry2D.triangulate_polygon(inner)
	if tris.is_empty():
		push_error("GunMesh: an outline crosses itself: %s" % str(outline))
	var hb := half - bevel
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var way := (b - a).normalized()
		var out := Vector3(way.y, -way.x, 0.0)
		_quad(xf * Vector3(a.x, a.y, hb), xf * Vector3(b.x, b.y, hb), xf * Vector3(b.x, b.y, -hb), xf * Vector3(a.x, a.y, -hb),
				xf.basis * out, _color)
		if bevel > 0.0:
			var c := inner[i]
			var d := inner[(i + 1) % n]
			for s: float in [1.0, -1.0]:
				_quad(xf * Vector3(a.x, a.y, s * hb), xf * Vector3(b.x, b.y, s * hb), xf * Vector3(d.x, d.y, s * half), xf * Vector3(c.x, c.y, s * half),
						xf.basis * Vector3(out.x * 0.7071, out.y * 0.7071, s * 0.7071), _edge)
	for s: float in [1.0, -1.0]:
		var face := xf.basis * Vector3(0.0, 0.0, s)
		for i in range(0, tris.size(), 3):
			_tri(xf * Vector3(inner[tris[i]].x, inner[tris[i]].y, s * half), xf * Vector3(inner[tris[i + 1]].x, inner[tris[i + 1]].y, s * half),
					xf * Vector3(inner[tris[i + 2]].x, inner[tris[i + 2]].y, s * half), face, _color)


## A round bar from `a` to `b`. With `bore` it is a pipe you can see through.
func rod(a: Vector3, b: Vector3, r: float, sides := 10, r_end := -1.0, bore := 0.0) -> void:
	if _plain:
		if _hole or 2.0 * maxf(r, r_end) * maxf(a.distance_to(b), 2.0 * r) < TINY_ROD:
			return
		sides = 4 if sides <= 8 else (6 if sides <= 14 else 8)
		bore = 0.0
	var r1 := r if r_end < 0.0 else r_end
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := axis.cross(u)
	var slope := axis * ((r - r1) / maxf(a.distance_to(b), 0.0001))
	for i in sides:
		var a0 := TAU * (i + 0.5) / sides
		var a1 := TAU * (i + 1.5) / sides
		var d0 := u * cos(a0) + w * sin(a0)
		var d1 := u * cos(a1) + w * sin(a1)
		_smooth(a + d0 * r, a + d1 * r, b + d1 * r1, b + d0 * r1, (d0 + slope).normalized(), (d1 + slope).normalized())
		if bore > 0.0:
			_smooth(a + d0 * bore, a + d1 * bore, b + d1 * bore, b + d0 * bore, -d0, -d1)
			_quad(a + d0 * bore, a + d1 * bore, a + d1 * r, a + d0 * r, -axis, _edge)
			_quad(b + d0 * bore, b + d1 * bore, b + d1 * r1, b + d0 * r1, axis, _edge)
		elif i > 0 and i < sides - 1:
			var d := u * cos(TAU * 0.5 / sides) + w * sin(TAU * 0.5 / sides)
			_tri(a + d * r, a + d0 * r, a + d1 * r, -axis, _color)
			_tri(b + d * r1, b + d0 * r1, b + d1 * r1, axis, _color)


## A round bar from `a` to `b` with holes of radius `hole` bored right through it:
## one down the middle, or a ring of six `around` metres out from there. What goes
## in there is seen going in, and it gets darker further inside. On a plain one
## the holes are only painted on, at the end that rounds go in by, which is `a`.
func bored(a: Vector3, b: Vector3, r: float, hole: float, sides := 16, around := 0.0, r_end := -1.0) -> void:
	var r1 := r if r_end < 0.0 else r_end
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := axis.cross(u)
	var middles: Array[Vector2] = [Vector2.ZERO]
	if around > 0.0:
		middles.clear()
		for i in 6:
			middles.append(Vector2.from_angle(TAU * i / 6.0) * around)
	var paint_ := [_color, _uv]
	if _plain:
		rod(a, b, r, sides, r_end)
		_uv = Vector2.ZERO
		for c in middles:
			var at := a + u * c.x + w * c.y - axis * 0.0002
			var ring: Array[Vector3] = []
			for i in 6:
				ring.append(at + (u * cos(TAU * i / 6.0) + w * sin(TAU * i / 6.0)) * hole)
			for i in range(1, 5):
				_tri(ring[0], ring[i], ring[i + 1], -axis, Color(HOLE, 0.8))
		_uv = paint_[1]
		return
	for i in sides:
		var d0 := u * cos(TAU * i / sides) + w * sin(TAU * i / sides)
		var d1 := u * cos(TAU * (i + 1) / sides) + w * sin(TAU * (i + 1) / sides)
		_smooth(a + d0 * r, a + d1 * r, b + d1 * r1, b + d0 * r1, d0, d1)
	# Both ends, with the holes left out.
	for end: Array in [[a, -axis, r], [b, axis, r1]]:
		for piece in _around_holes(end[2], hole, sides, around):
			for t in range(0, piece.size(), 3):
				var p: Array = range(3).map(func(k: int) -> Vector3: return end[0] + u * piece[t + k].x + w * piece[t + k].y)
				_tri(p[0], p[1], p[2], end[1], _edge)
	# Down inside.
	var length := a.distance_to(b)
	var lit := minf(hole * 3.0, length * 0.4)
	var mouth := Color(paint_[0].darkened(0.55), 0.7)
	var deep := Color(HOLE, 0.8)
	var steps := [[0.0, lit, mouth, deep], [lit, length - lit, deep, deep], [length - lit, length, deep, mouth]]
	var round_ := sides if around <= 0.0 else HOLE_SIDES
	_uv = Vector2.ZERO
	for c in middles:
		var at := a + u * c.x + w * c.y
		for i in round_:
			var d0 := u * cos(TAU * i / round_) + w * sin(TAU * i / round_)
			var d1 := u * cos(TAU * (i + 1) / round_) + w * sin(TAU * (i + 1) / round_)
			for step: Array in steps:
				var from: Vector3 = at + axis * float(step[0])
				var to: Vector3 = at + axis * float(step[1])
				_color = step[2]
				_smooth(from + d0 * hole, from + d1 * hole, to + d1 * hole, to + d0 * hole, -d0, -d1, step[3])
	_color = paint_[0]
	_uv = paint_[1]


## The end of a bar of radius `r` with its holes left out, in triangles.
static func _around_holes(r: float, hole: float, sides: int, around: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if around <= 0.0:
		for i in sides:
			var d0 := Vector2.from_angle(TAU * i / sides)
			var d1 := Vector2.from_angle(TAU * (i + 1) / sides)
			out.append(PackedVector2Array([d0 * hole, d0 * r, d1 * r, d0 * hole, d1 * r, d1 * hole]))
		return out
	# Cut like a cake, through the middle of every hole and between every two.
	var arc := maxi(sides / 12, 1)
	for i in 6:
		var way := TAU * i / 6.0
		for turn: float in [1.0, -1.0]:
			var piece := PackedVector2Array([Vector2.ZERO])
			for k in HOLE_SIDES / 2 + 1: # from the near side of the hole to the far one
				piece.append(Vector2.from_angle(way) * around + Vector2.from_angle(way + turn * PI * (1.0 - 2.0 * k / HOLE_SIDES)) * hole)
			for k in arc + 1:
				piece.append(Vector2.from_angle(way + turn * PI / 6.0 * k / arc) * r)
			var cut := PackedVector2Array()
			for index in Geometry2D.triangulate_polygon(piece):
				cut.append(piece[index])
			out.append(cut)
	return out


## A flat bar bent through `points`, in (z, y): trigger guards, wire stocks.
func strip(points: Array, width: float, thick: float) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var way := (b - a).normalized() * thick * 0.5
		var off := Vector2(-way.y, way.x)
		side([a - way + off, b + way + off, b + way - off, a - way - off], width)


## Enlarge everything collected so far about the origin.
func scaled(by: float) -> GunMesh:
	for i in _v.size():
		_v[i] *= by
	return self


## Shift everything collected so far.
func moved(by: Vector3) -> GunMesh:
	for i in _v.size():
		_v[i] += by
	return self


## Everything collected so far as one mesh.
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _v.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _u
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh


## Whether the biggest side of a part is too small to be worth drawing.
static func _is_tiny(pts: PackedVector2Array, depth: float) -> bool:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var sizes := [box.size.x, box.size.y, depth]
	sizes.sort()
	return sizes[1] * sizes[2] < TINY


## The outline without the corners that hardly stand out, the flattest first.
static func _blunted(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	while out.size() > 4:
		var least := BLUNT
		var which := -1
		for i in out.size():
			var from := out[(i + out.size() - 1) % out.size()]
			var to := out[(i + 1) % out.size()]
			var off := out[i].distance_to(Geometry2D.get_closest_point_to_segment(out[i], from, to))
			if off < least:
				least = off
				which = i
		if which < 0:
			break
		var fewer := out.duplicate()
		fewer.remove_at(which)
		if Geometry2D.triangulate_polygon(fewer).is_empty():
			break
		out = fewer
	return out


## The outline with every side moved in by `by`.
static func _shrunk(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var e0 := (pts[i] - pts[(i + n - 1) % n]).normalized()
		var e1 := (pts[(i + 1) % n] - pts[i]).normalized()
		var n0 := Vector2(e0.y, -e0.x)
		var n1 := Vector2(e1.y, -e1.x)
		out.append(pts[i] - (n0 + n1) * (by / maxf(1.0 + n0.dot(n1), 0.35)))
	return out


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	_tri(a, b, c, normal, color)
	_tri(a, c, d, normal, color)


func _tri(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	_v.append(a)
	# Godot's front faces are clockwise.
	if (b - a).cross(c - a).dot(normal) > 0.0:
		_v.append(c)
		_v.append(b)
	else:
		_v.append(b)
		_v.append(c)
	for i in 3:
		_n.append(normal)
		_c.append(color)
		_u.append(_uv)


## A quad whose two long edges (a-d and b-c) have their own normals. `far` is the
## colour at c and d, if that is another.
func _smooth(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, far := Color(0, 0, 0, -1)) -> void:
	var flip := (b - a).cross(c - a).dot(na) > 0.0
	var vs := [a, c, b, a, d, c] if flip else [a, b, c, a, c, d]
	var ns := [na, nb, nb, na, na, nb] if flip else [na, nb, nb, na, nb, na]
	for i in 6:
		_v.append(vs[i])
		_n.append(ns[i])
		_c.append(far if far.a >= 0.0 and i in ([1, 4, 5] if flip else [2, 4, 5]) else _color)
		_u.append(_uv)
