class_name KitMap
extends BlockoutMap
## A blockout map with a kit of larger parts: blocks given by their extents,
## floors with holes in them, walls with doors and windows, stairs with rails,
## stairwells, cars and containers. Every part is added for one half of the map
## and turns up in the other by itself (`twin`), so both teams get the same.
##
## Directions in maps built with it: west is -X, east +X, north +Z, south -Z.
##
## Furniture is either 0.4 m high or less (players and bots walk over it) or
## 0.8 m and more (cover; players vault it, the navmesh goes round). Heights in
## between are avoided: the navmesh would climb what the player motor cannot.

## What becomes of a part in the other half of the map.
enum { ALONE, TURNED, MIRRORED }
## ALONE: nothing. TURNED: again, half a turn round the centre. MIRRORED: again,
## reflected in the plane x = 0.
var twin := TURNED
## Colours that change on the way to the other half: name -> name. The two sides
## are told apart by them.
var twin_colors := {}

const RAIL_HIGH := 1.0
const RAIL_WIDE := 0.12

var _laid := {}
## Every opening one can walk through in a wall or a rail, for the tests:
## [middle of its sill, width, height, whether the wall runs along X].
var doorways: Array = []


func _other(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, -p.z if twin == TURNED else p.z)


# ------------------------------------------------------------------ the two halves

func box(center: Vector3, size: Vector3, color: String, yaw_deg := 0.0) -> void:
	_lay(center, size, color, yaw_deg)
	if twin != ALONE:
		_lay(_other(center), size, twin_colors.get(color, color), yaw_deg if twin == TURNED else -yaw_deg)


## One in the middle of the map is its own twin and is only wanted once.
func _lay(center: Vector3, size: Vector3, color: String, yaw_deg: float) -> void:
	var key := [(center * 100.0).round(), (size * 100.0).round(), fposmod(roundf(yaw_deg), 180.0)]
	if not _laid.has(key):
		_laid[key] = true
		super.box(center, size, color, yaw_deg)


func ramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness := 0.3) -> void:
	super(bottom, top, width, color, thickness)
	if twin != ALONE:
		super(_other(bottom), _other(top), width, twin_colors.get(color, color), thickness)


func stairs(bottom: Vector3, top: Vector3, width: float, color: String, thickness := 0.3) -> void:
	super(bottom, top, width, color, thickness)
	if twin != ALONE:
		super(_other(bottom), _other(top), width, twin_colors.get(color, color), thickness)


func ladder(foot: Vector3, top: float, out: Vector3, color: String, wall := 0.0) -> void:
	super(foot, top, out, color, wall)
	if twin != ALONE:
		super(_other(foot), top, _other(out), twin_colors.get(color, color), wall)


func window(center: Vector3, size: Vector3) -> void:
	super(center, size)
	if twin != ALONE and not _other(center).is_equal_approx(center):
		super(_other(center), size)


func hotspot(pos: Vector3) -> void:
	super(pos)
	if twin != ALONE and _other(pos).distance_to(pos) > 0.5:
		super(_other(pos))


func counterpart(pos: Vector3) -> Vector3:
	return _other(pos) if twin != ALONE else pos


## A place for the west team to come in, and the same for the east team.
func spawn(x: float, y: float, z: float, yaw_deg := -90.0) -> void:
	add_spawn(0, Vector3(x, y, z), yaw_deg)
	add_spawn(1, _other(Vector3(x, y, z)), yaw_deg + 180.0 if twin == TURNED else -yaw_deg)


## The same, facing the place (`to_x`, `to_z`) on the floor: the nearest way out.
func spawn_to(x: float, z: float, to_x: float, to_z: float, y := 0.0) -> void:
	spawn(x, y, z, rad_to_deg(atan2(x - to_x, z - to_z)))


## Where the west team looks at the map from while it is not in it, and the same
## for the east team. `y` is the height of the eye.
func lookout(x: float, y: float, z: float, yaw_deg: float) -> void:
	lookouts[0] = [Vector3(x, y, z), deg_to_rad(yaw_deg)]
	lookouts[1] = [_other(Vector3(x, y, z)), deg_to_rad(yaw_deg + 180.0 if twin == TURNED else -yaw_deg)]


## Players cannot go here, bullets can.
func clip(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var center := Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5
	var size := Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	add_clip(center, size)
	if twin != ALONE and not _other(center).is_equal_approx(center):
		add_clip(_other(center), size)


# ------------------------------------------------------------------ blocks and floors

## A block given by its extents instead of its centre and size.
func fill(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: String) -> void:
	box(Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), color)


## A floor whose surface is at `top`, with rectangular holes: [x0, x1, z0, z1]
## each. It is laid in as few pieces as go round them.
func slab(x0: float, x1: float, z0: float, z1: float, top: float, color: String, thick := 0.3, holes: Array = []) -> void:
	var cuts := [z0, z1]
	for h: Array in holes:
		for z: float in [h[2], h[3]]:
			if z > z0 and z < z1 and not cuts.has(z):
				cuts.append(z)
	cuts.sort()
	# What is left of each strip between two cuts, and strips that are alike
	# next to each other as one.
	var open := [] # [spans, from z]
	for i in cuts.size() - 1:
		var middle: float = (cuts[i] + cuts[i + 1]) * 0.5
		var gaps := holes.filter(func(h: Array) -> bool: return h[2] < middle and h[3] > middle)
		gaps.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var spans := []
		var at := x0
		for h: Array in gaps:
			if h[0] > at:
				spans.append([at, minf(h[0], x1)])
			at = maxf(at, h[1])
		if at < x1:
			spans.append([at, x1])
		if open.is_empty() or open[-1][0] != spans:
			open.append([spans, cuts[i]])
	for i in open.size():
		var to: float = open[i + 1][1] if i + 1 < open.size() else z1
		for span: Array in open[i][0]:
			fill(span[0], span[1], top - thick, top, open[i][1], to, color)


# ------------------------------------------------------------------ walls

## A wall along X at depth z. An opening is [centre, width, head] for a doorway,
## [centre, width, head, sill] for a window with glass in it, and the same with
## `false` after that for one without. Heights are from the foot of the wall.
## A trim colour, if there is one, goes over the openings.
func wall_x(z: float, x0: float, x1: float, y0: float, y1: float, color: String, openings: Array = [], thick := 0.3, trim := "") -> void:
	_wall(true, z, x0, x1, y0, y1, color, openings, thick, trim)


## The same along Z, at a given x.
func wall_z(x: float, z0: float, z1: float, y0: float, y1: float, color: String, openings: Array = [], thick := 0.3, trim := "") -> void:
	_wall(false, x, z0, z1, y0, y1, color, openings, thick, trim)


func _wall(along_x: bool, at: float, a0: float, a1: float, y0: float, y1: float, color: String, openings: Array, thick: float, trim: String) -> void:
	var piece := func(p0: float, p1: float, low: float, high: float, paint: String) -> void:
		if p1 - p0 < 0.01 or high - low < 0.01:
			return
		if along_x:
			fill(p0, p1, low, high, at - thick * 0.5, at + thick * 0.5, paint)
		else:
			fill(at - thick * 0.5, at + thick * 0.5, low, high, p0, p1, paint)
	var sorted := openings.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var from := a0
	for o: Array in sorted:
		var lo: float = o[0] - o[1] * 0.5
		var hi: float = o[0] + o[1] * 0.5
		piece.call(from, lo, y0, y1, color)
		piece.call(lo, hi, y0 + o[2], y1, trim if trim != "" else color)
		if o.size() <= 3:
			var sill := Vector3(o[0], y0, at) if along_x else Vector3(at, y0, o[0])
			for p: Vector3 in ([sill] if twin == ALONE else [sill, _other(sill)]):
				doorways.append([p, o[1], o[2], along_x])
		else:
			piece.call(lo, hi, y0, y0 + o[3], color)
			if o.size() == 4:
				var middle := Vector3(o[0], y0 + (o[2] + o[3]) * 0.5, at)
				var gap := Vector3(o[1], o[2] - o[3], thick)
				window(middle if along_x else Vector3(middle.z, middle.y, middle.x), gap if along_x else Vector3(gap.z, gap.y, gap.x))
		from = hi
	piece.call(from, a1, y0, y1, color)


## A rail along the edge of a floor at `y`, with gaps [centre, width] in it.
func rail_x(z: float, x0: float, x1: float, y: float, color: String, gaps: Array = [], high := RAIL_HIGH, thick := RAIL_WIDE) -> void:
	_wall(true, z, x0, x1, y, y + high, color, gaps.map(func(g: Array) -> Array: return [g[0], g[1], high]), thick, "")


func rail_z(x: float, z0: float, z1: float, y: float, color: String, gaps: Array = [], high := RAIL_HIGH, thick := RAIL_WIDE) -> void:
	_wall(false, x, z0, z1, y, y + high, color, gaps.map(func(g: Array) -> Array: return [g[0], g[1], high]), thick, "")


## Rails round a hole [x0, x1, z0, z1] in a floor at `y`, except on the sides
## named in `open`: "x0", "x1", "z0" or "z1", where one steps in or out.
func guard(hole: Array, y: float, color: String, open: Array = []) -> void:
	var o := RAIL_WIDE * 0.5
	if not open.has("x0"):
		rail_z(hole[0] - o, hole[2] - RAIL_WIDE, hole[3] + RAIL_WIDE, y, color)
	if not open.has("x1"):
		rail_z(hole[1] + o, hole[2] - RAIL_WIDE, hole[3] + RAIL_WIDE, y, color)
	if not open.has("z0"):
		rail_x(hole[2] - o, hole[0], hole[1], y, color)
	if not open.has("z1"):
		rail_x(hole[3] + o, hole[0], hole[1], y, color)


# ------------------------------------------------------------------ bases

## How far behind the front of a hall its second wall stands.
const LOBBY := 3.2

## Where a team comes in: a long building outside the west edge of the map, with
## its front at `x1`, a lobby behind that and the room to come in at behind the
## lobby. `doors` are the openings in the front and `gaps` those in the wall
## between lobby and room, both as for wall_z(). Keep them well apart along Z: it
## is because no door is in line with a gap that nobody sees in from outside.
## `paint` says what it is made of: "wall", "inner", "floor", "roof" and "trim".
func hall(x0: float, x1: float, z0: float, z1: float, high: float, doors: Array, gaps: Array, paint: Dictionary, holes: Array = []) -> void:
	slab(x0, x1, z0, z1, 0.0, paint.floor, 0.4, holes)
	fill(x0 - 0.4, x0, -0.4, high, z0 - 0.4, z1 + 0.4, paint.wall)
	fill(x0, x1, -0.4, high, z0 - 0.4, z0, paint.wall)
	fill(x0, x1, -0.4, high, z1, z1 + 0.4, paint.wall)
	wall_z(x1 - 0.2, z0, z1, 0, high, paint.wall, doors, 0.4, paint.trim)
	wall_z(x1 - LOBBY, z0, z1, 0, high, paint.inner, gaps, 0.3, paint.trim)
	overhead = true
	fill(x0 - 0.7, x1 + 0.3, high, high + 0.4, z0 - 0.7, z1 + 0.7, paint.roof)
	overhead = false
	clip(x0 - 0.4, x1, high + 0.4, 40.0, z0 - 0.4, z1 + 0.4)
	var n := maxi(roundi((z1 - z0) / 9.0), 1)
	for i in n:
		var z := z0 + (i + 0.5) * (z1 - z0) / n
		lamp((x0 + x1 - LOBBY) * 0.5, high, z, 0.3, 3.0)
		lamp(x1 - LOBBY * 0.5, high, z, 0.3, 3.0)
	# Beams under the roof, and a stripe in the team's colour round the room.
	overhead = true
	for i in n - 1:
		var z := z0 + (i + 1.0) * (z1 - z0) / n
		fill(x0, x1 - 0.4, high - 0.35, high, z - 0.12, z + 0.12, paint.roof)
	fill(x0, x0 + 0.03, 1.95, 2.25, z0, z1, paint.trim)
	fill(x0 + 0.03, x1 - LOBBY - 0.15, 1.95, 2.25, z0, z0 + 0.03, paint.trim)
	fill(x0 + 0.03, x1 - LOBBY - 0.15, 1.95, 2.25, z1 - 0.03, z1, paint.trim)
	overhead = false


## A row of lockers or shelves against something, `high` metres, with uprights
## `each` metres apart along Z.
func shelves(x0: float, x1: float, y: float, z0: float, z1: float, high: float, color: String, frame: String, each := 1.2) -> void:
	fill(x0, x1, y, y + high, z0, z1, color)
	var n := maxi(roundi((z1 - z0) / each), 1)
	overhead = true
	for i in n + 1:
		var z := z0 + i * (z1 - z0) / n
		fill(x0 - 0.03, x1 + 0.03, y, y + high + 0.03, z - 0.04, z + 0.04, frame)
	overhead = false


# ------------------------------------------------------------------ slopes and stairs

## The rail down one side of a slope: its two ends, moved sideways to the edge.
## A slope needs one on every side where its foot can be reached from beside it,
## because the navmesh lets bots step on there and the player motor does not.
func rail(bottom: Vector3, top: Vector3, color: String, above := RAIL_HIGH, below := 0.35, thick := RAIL_WIDE) -> void:
	var parts := balustrade(bottom, top, thick, above, below)
	ramp(parts[0][0], parts[0][1], thick, color, parts[0][2])
	box(parts[1][0], parts[1][1], color)
	box(parts[2][0], parts[2][1], color)


## Stairs with a rail down either side. `sides` holds 1 for the left of somebody
## going up and -1 for the right; leave one out where there is a wall.
func flight(bottom: Vector3, top: Vector3, width: float, color: String, rail_color: String, sides: Array = [1, -1]) -> void:
	stairs(bottom, top, width, color)
	_rails(bottom, top, width, rail_color, sides)


## A smooth slope with the same.
func incline(bottom: Vector3, top: Vector3, width: float, color: String, rail_color: String, sides: Array = [1, -1], thickness := 0.3) -> void:
	ramp(bottom, top, width, color, thickness)
	_rails(bottom, top, width, rail_color, sides)


func _rails(bottom: Vector3, top: Vector3, width: float, color: String, sides: Array) -> void:
	var way := Vector3(top.x - bottom.x, 0.0, top.z - bottom.z).normalized()
	for side: int in sides:
		var off := Vector3.UP.cross(way) * side * (width + RAIL_WIDE) * 0.5
		rail(bottom + off, top + off, color)


## Stairs going back and forth between floors, in two lanes side by side along
## Z. The first flight starts at `foot` and climbs `run` metres towards `way`
## (1 or -1), the next comes back in the lane `over` metres to the side (either
## sign), and so on up to the last of `levels`. With `pads` metres of landing,
## each end gets a floor of its own; without, there have to be floors there.
func stairwell(foot: Vector3, levels: Array, run: float, width: float, over: float, way: int, color: String, rail_color: String, pads := 0.0) -> void:
	for i in levels.size() - 1:
		var x := foot.x + (over if i % 2 == 1 else 0.0)
		var from := foot.z + (run * way if i % 2 == 1 else 0.0)
		var to := foot.z + (0.0 if i % 2 == 1 else run * way)
		flight(Vector3(x, levels[i], from), Vector3(x, levels[i + 1], to), width, color, rail_color)
		if pads > 0.0:
			var out := pads * way * (-1.0 if i % 2 == 1 else 1.0)
			var x0 := minf(foot.x, foot.x + over) - width * 0.5 - RAIL_WIDE
			var x1 := maxf(foot.x, foot.x + over) + width * 0.5 + RAIL_WIDE
			fill(x0, x1, levels[i + 1] - 0.2, levels[i + 1], to, to + out, color)


## Solid ground under a slope, in steps hidden by the thickness of the slope.
func embank(bottom: Vector3, top: Vector3, width: float, color: String, foot: float, steps := 8, hidden := 0.15) -> void:
	for i in steps:
		var a := bottom.lerp(top, float(i) / steps)
		var b := bottom.lerp(top, float(i + 1) / steps)
		var high := minf(a.y, b.y) - hidden
		if high - foot < 0.05:
			continue
		if absf(top.x - bottom.x) > absf(top.z - bottom.z):
			fill(a.x, b.x, foot, high, a.z - width * 0.5, a.z + width * 0.5, color)
		else:
			fill(a.x - width * 0.5, a.x + width * 0.5, foot, high, a.z, b.z, color)


## A beam from one point to another, as thick as it is wide.
func strut(from: Vector3, to: Vector3, thick: float, color: String) -> void:
	if absf(from.x - to.x) + absf(from.z - to.z) < 0.01:
		box((from + to) * 0.5, Vector3(thick, absf(to.y - from.y), thick), color)
	else:
		ramp(from + Vector3(0.0, thick * 0.5, 0.0), to + Vector3(0.0, thick * 0.5, 0.0), thick, color, thick)


## A column that reads as round: two square blocks, one turned 45 degrees.
func column(x: float, z: float, y0: float, y1: float, width: float, color: String) -> void:
	var c := Vector3(x, (y0 + y1) * 0.5, z)
	box(c, Vector3(width, y1 - y0, width), color)
	box(c, Vector3(width, y1 - y0, width), color, 45.0)


# ------------------------------------------------------------------ things to put about

## A thing made of blocks, [offset, size, colour] each in its own frame with +Z
## forward, standing at `at`. The colour "" is the one given here.
func prop(at: Vector3, yaw_deg: float, parts: Array, color := "") -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	for p: Array in parts:
		box(at + turn * (p[0] as Vector3), p[1], p[2] if p[2] != "" else color, yaw_deg)


const CAR := [
	[Vector3(0, 0.62, 0), Vector3(1.8, 0.64, 4.3), ""],
	[Vector3(0, 1.18, -0.25), Vector3(1.55, 0.5, 2.2), "dark"],
	[Vector3(0, 1.46, -0.25), Vector3(1.5, 0.08, 1.9), ""],
	[Vector3(0, 0.31, 1.35), Vector3(1.84, 0.62, 0.66), "tyre"],
	[Vector3(0, 0.31, -1.35), Vector3(1.84, 0.62, 0.66), "tyre"],
]
const VAN := [
	[Vector3(0, 1.4, -0.5), Vector3(2.0, 2.0, 4.0), ""],
	[Vector3(0, 0.95, 2.0), Vector3(1.96, 1.1, 1.1), ""],
	[Vector3(0, 1.8, 1.9), Vector3(1.8, 0.7, 0.8), "dark"],
	[Vector3(0, 0.35, 1.7), Vector3(2.04, 0.7, 0.74), "tyre"],
	[Vector3(0, 0.35, -1.6), Vector3(2.04, 0.7, 0.74), "tyre"],
]
const BUS := [
	[Vector3(0, 0.95, 0), Vector3(2.5, 1.3, 10.6), ""],
	[Vector3(0, 2.05, 0), Vector3(2.44, 0.9, 10.5), "dark"],
	[Vector3(0, 2.72, 0), Vector3(2.5, 0.44, 10.6), ""],
	[Vector3(0, 0.48, 3.4), Vector3(2.54, 0.96, 1.0), "tyre"],
	[Vector3(0, 0.48, -3.2), Vector3(2.54, 0.96, 1.0), "tyre"],
]
const LORRY := [
	[Vector3(0, 2.5, -1.6), Vector3(2.5, 2.6, 8.0), ""],
	[Vector3(0, 0.95, -1.6), Vector3(2.4, 0.5, 8.2), "tyre"],
	[Vector3(0, 0.45, -4.4), Vector3(2.4, 0.9, 1.9), "tyre"],
	[Vector3(0, 1.75, 4.0), Vector3(2.4, 2.5, 2.0), "dark"],
	[Vector3(0, 0.45, 3.4), Vector3(2.4, 0.9, 1.0), "tyre"],
	[Vector3(0, 0.75, 4.95), Vector3(2.3, 0.6, 0.2), "steel"],
]


func car(x: float, y: float, z: float, yaw_deg: float, color: String) -> void:
	prop(Vector3(x, y, z), yaw_deg, CAR, color)


func van(x: float, y: float, z: float, yaw_deg: float, color: String) -> void:
	prop(Vector3(x, y, z), yaw_deg, VAN, color)


func bus(x: float, y: float, z: float, yaw_deg: float, color: String) -> void:
	prop(Vector3(x, y, z), yaw_deg, BUS, color)


func lorry(x: float, y: float, z: float, yaw_deg: float, color: String) -> void:
	prop(Vector3(x, y, z), yaw_deg, LORRY, color)


## A shipping container, 6 m long, along Z before it is turned. An open one can
## be walked through.
func container(x: float, y: float, z: float, yaw_deg: float, color: String, open := false) -> void:
	if not open:
		box(Vector3(x, y + 1.3, z), Vector3(2.5, 2.6, 6.0), color, yaw_deg)
		return
	prop(Vector3(x, y, z), yaw_deg, [
		[Vector3(0, 0.05, 0), Vector3(2.5, 0.1, 6.0), "dark"],
		[Vector3(-1.2, 1.3, 0), Vector3(0.1, 2.4, 6.0), ""],
		[Vector3(1.2, 1.3, 0), Vector3(0.1, 2.4, 6.0), ""],
		[Vector3(0, 2.55, 0), Vector3(2.5, 0.1, 6.0), ""],
	], color)


## A crate, as deep as it is wide.
func crate(x: float, y: float, z: float, wide: float, high: float, yaw_deg := 0.0, color := "wood") -> void:
	box(Vector3(x, y + high * 0.5, z), Vector3(wide, high, wide), color, yaw_deg)


## A concrete road barrier, `long` metres, along Z before it is turned.
func barrier(x: float, y: float, z: float, yaw_deg: float, long := 3.0, color := "concrete") -> void:
	prop(Vector3(x, y, z), yaw_deg, [
		[Vector3(0, 0.15, 0), Vector3(0.6, 0.3, long), ""],
		[Vector3(0, 0.6, 0), Vector3(0.3, 0.6, long), ""],
	], color)


## A tree: a trunk and two blocks of leaves.
func tree(x: float, y: float, z: float, high: float, wide: float, yaw_deg := 0.0, leaf := "leaf", bark := "bark") -> void:
	box(Vector3(x, y + high * 0.3, z), Vector3(0.45, high * 0.6, 0.45), bark, yaw_deg)
	box(Vector3(x, y + high * 0.68, z), Vector3(wide, high * 0.4, wide), leaf, yaw_deg)
	box(Vector3(x, y + high * 0.86, z), Vector3(wide * 0.66, high * 0.28, wide * 0.66), leaf, yaw_deg + 30.0)


## A flat lamp under a ceiling. It gives no light by itself.
func lamp(x: float, y: float, z: float, long_x: float, long_z: float, color := "lamp") -> void:
	overhead = true
	fill(x - long_x * 0.5, x + long_x * 0.5, y - 0.08, y, z - long_z * 0.5, z + long_z * 0.5, color)
	overhead = false
