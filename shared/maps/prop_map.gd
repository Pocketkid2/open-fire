class_name PropMap
extends KitMap
## A kit map with things to put in it: whole storeys of buildings, roofs, fences,
## crates, tanks, towers, trees, rocks, street furniture and machines.
##
## What each is made of follows from its colour (BlockoutMap.PAINTS): buildings of
## concrete or of sheet metal, crates, benches, poles and solid railings of wood,
## tanks, stairs and frames of metal. Nothing thin is ever concrete.
##
## Everything stands at (x, y, z), which is the middle of its foot, and is turned
## by `yaw` degrees. Unturned, a thing that has a front has it at +Z.

## How thick the sheets are that things are made of, as far as a bullet is concerned:
## the wall of a shed, a partition indoors, and a thing like a locker or a drum.
const SHED := 0.012
const PARTITION := 0.01
const TIN := 0.005


static func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, y, z))


## Something that lies along the line from `a` to `b`, with its Y that way.
static func between(a: Vector3, b: Vector3) -> Transform3D:
	var way := (b - a).normalized()
	var side := Vector3.UP.cross(way)
	side = Vector3.RIGHT if side.length() < 0.001 else side.normalized()
	return Transform3D(Basis(side, way, side.cross(way)), (a + b) * 0.5)


# ------------------------------------------------------------------ buildings

## Openings for walls, storeys and rails: a way through, a window with glass in it,
## a window without, and `n` alike with their middles evenly spread from `from` to
## `to`. Heights are from the floor. A door has to be 1.6 m wide for bots to find it.
static func door(middle: float, wide := 1.7, high := 2.3) -> Array:
	return [middle, wide, high]


static func win(middle: float, wide := 1.6, high := 2.2, sill := 1.0) -> Array:
	return [middle, wide, high, sill]


static func gap(middle: float, wide := 1.6, high := 2.2, sill := 1.0) -> Array:
	return [middle, wide, high, sill, false]


static func row(from: float, to: float, n: int, one: Array) -> Array:
	var out := []
	for i in n:
		var copy := one.duplicate()
		copy[0] = from if n == 1 else lerpf(from, to, float(i) / (n - 1))
		out.append(copy)
	return out


## The outer walls of one floor of a building. `sides` holds the openings in each
## of them by the way it faces: "w", "e" (along Z), "s", "n" (along X). A side that
## is `null` has no wall. The outside of the walls is at the measures given.
func storey(x0: float, x1: float, z0: float, z1: float, y: float, high: float, color: String, sides: Dictionary, thick := 0.3, trim := "") -> void:
	var h := thick * 0.5
	if sides.get("w", []) != null:
		wall_z(x0 + h, z0, z1, y, y + high, color, sides.get("w", []), thick, trim)
	if sides.get("e", []) != null:
		wall_z(x1 - h, z0, z1, y, y + high, color, sides.get("e", []), thick, trim)
	var from := x0 + (thick if sides.get("w", []) != null else 0.0)
	var to := x1 - (thick if sides.get("e", []) != null else 0.0)
	if sides.get("s", []) != null:
		wall_x(z0 + h, from, to, y, y + high, color, sides.get("s", []), thick, trim)
	if sides.get("n", []) != null:
		wall_x(z1 - h, from, to, y, y + high, color, sides.get("n", []), thick, trim)


## A partition indoors: sheet metal on a frame.
func partition_x(z: float, x0: float, x1: float, y0: float, y1: float, color: String, openings: Array = []) -> void:
	hollow(PARTITION, func() -> void: wall_x(z, x0, x1, y0, y1, color, openings, 0.12))


func partition_z(x: float, z0: float, z1: float, y0: float, y1: float, color: String, openings: Array = []) -> void:
	hollow(PARTITION, func() -> void: wall_z(x, z0, z1, y0, y1, color, openings, 0.12))


## A flat roof nobody walks on.
func lid(x0: float, x1: float, z0: float, z1: float, y: float, color: String, thick := 0.3, over := 0.3) -> void:
	overhead = true
	fill(x0 - over, x1 + over, y, y + thick, z0 - over, z1 + over, color)
	overhead = false


## A wall round the edge of a roof one can walk on, with gaps [centre, width] in
## each side as in storey().
func parapet(x0: float, x1: float, z0: float, z1: float, y: float, color: String, gaps: Dictionary = {}, high := 1.0, thick := 0.25) -> void:
	var sides := {}
	for side: String in ["w", "e", "s", "n"]:
		var ways: Variant = gaps.get(side, [])
		sides[side] = null if ways == null else ways.map(func(g: Array) -> Array: return [g[0], g[1], high])
	storey(x0, x1, z0, z1, y, high, color, sides, thick)


## A roof with two slopes that meet over the middle, from the top of the walls at
## `y` up to `rise` above, with a gable under either end. The ridge runs along X or
## along Z. Nobody walks on it.
func gable(x0: float, x1: float, z0: float, z1: float, y: float, rise: float, along_x: bool, color: String, wall: String, thick := 0.16, over := 0.5) -> void:
	overhead = true
	var middle := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	var half := (z1 - z0 if along_x else x1 - x0) * 0.5
	var long := (x1 - x0 if along_x else z1 - z0)
	var turn := Basis(Vector3.UP, PI * 0.5 if along_x else 0.0)
	var slope := Vector2(half, rise).normalized()
	var length := Vector2(half, rise).length() + over
	for side: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, -side * atan2(rise, half))
		var place := Transform3D(turn * lean, middle + Vector3.UP * rise + turn * (Vector3(side * slope.x, -slope.y, 0.0) * length * 0.5) + turn * lean * Vector3(0.0, thick * 0.5, 0.0))
		hollow(SHED if made_of.get(color, 0) == Surface.METAL else 0.0, func() -> void: block(place, Vector3(length, thick, long + over * 1.2), color))
	for end: float in [-1.0, 1.0]:
		extrude(Transform3D(turn, middle + turn * Vector3(0.0, 0.0, end * (long * 0.5 - 0.16))), [Vector2(-half, 0.0), Vector2(half, 0.0), Vector2(0.0, rise)], 0.3, wall)
	overhead = false


## A solid wooden railing or a board fence, `high` metres, between two places on the
## ground that lie in line along X or Z, or on the way from one to the other.
func boards(a: Vector3, b: Vector3, high := 1.1, color := "plank", thick := 0.05) -> void:
	var long := Vector2(b.x - a.x, b.z - a.z).length()
	var n := maxi(roundi(long / 2.4), 1)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var y := minf(p.y, q.y)
		var yaw := rad_to_deg(atan2(q.x - p.x, q.z - p.z))
		block(at((p.x + q.x) * 0.5, y + high * 0.5, (p.z + q.z) * 0.5, yaw), Vector3(thick, high + maxf(p.y, q.y) - y, long / n), color)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		detail(at(p.x, p.y + high * 0.5, p.z, rad_to_deg(atan2(b.x - a.x, b.z - a.z))), Vector3(0.12, high + 0.12, 0.12), "timber")


## Posts and two rails one can see and shoot between, and not walk through.
func rails(a: Vector3, b: Vector3, color := "plank", post := "timber", each := 3.0) -> void:
	var long := Vector2(b.x - a.x, b.z - a.z).length()
	var n := maxi(roundi(long / each), 1)
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		block(at(p.x, p.y + 0.55, p.z, yaw), Vector3(0.12, 1.3, 0.12), post)
		if i == n:
			break
		var q := a.lerp(b, float(i + 1) / n)
		for h: float in [0.5, 1.0]:
			var lie := between(p + Vector3.UP * h, q + Vector3.UP * h)
			block(lie, Vector3(0.05, p.distance_to(q), 0.14), color)


## A fence of wire netting on metal posts.
func fence(a: Vector3, b: Vector3, high := 2.4, each := 3.0) -> void:
	netting(a, b, high)
	var n := maxi(roundi(a.distance_to(b) / each), 1)
	hollow(TIN, func() -> void:
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			lathe(at(p.x, p.y, p.z), [Vector2(0.04, -0.2), Vector2(0.04, high + 0.08)], 6, "steel"))


# ------------------------------------------------------------------ for cover

## A pallet, with `load` metres of boxes on it if there is a colour for them.
func pallet(x: float, y: float, z: float, yaw := 0.0, load := 0.0, color := "wood") -> void:
	var here := at(x, y, z, yaw)
	hollow(0.02, func() -> void: block(here * at(0, 0.07, 0), Vector3(1.2, 0.14, 1.0), "plank"))
	if load > 0.0:
		var wooden: bool = made_of.get(color, 0) == Surface.WOOD
		hollow(BOARD if wooden else TIN, func() -> void: block(here * at(0, 0.14 + load * 0.5, 0), Vector3(1.12, load, 0.94), color))
		for h in range(1, maxi(roundi(load / 0.45), 1)):
			detail(here * at(0, 0.14 + h * 0.45, 0), Vector3(1.14, 0.03, 0.96), "timber" if wooden else "black")


## Crates in a heap as high as somebody can hide behind, a little askew.
func crates(x: float, y: float, z: float, yaw := 0.0, tall := true) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var a := turn * Vector3(-0.62, 0, 0)
	var b := turn * Vector3(0.6, 0, 0.12)
	crate(x + a.x, y, z + a.z, 1.15, 1.15, yaw + 3.0)
	crate(x + b.x, y, z + b.z, 1.1, 1.1, yaw - 6.0, "plank")
	if tall:
		var c := turn * Vector3(-0.5, 0, 0.05)
		crate(x + c.x, y + 1.15, z + c.z, 0.9, 0.85, yaw + 12.0, "plank")


func drum(x: float, y: float, z: float, color := "navy") -> void:
	hollow(TIN, func() -> void: lathe(at(x, y, z), [Vector2(0.3, 0.0), Vector2(0.3, 0.9)], 10, color))


## A few drums together.
func drums(x: float, y: float, z: float, yaw := 0.0, colors: Array = ["navy", "red", "navy"]) -> void:
	var spots := [Vector3(-0.32, 0, 0), Vector3(0.32, 0, 0.06), Vector3(0.02, 0, 0.6), Vector3(0.66, 0, 0.66), Vector3(-0.62, 0, 0.6)]
	for i in colors.size():
		var p: Vector3 = at(x, y, z, yaw) * (spots[i] as Vector3)
		drum(p.x, p.y, p.z, colors[i])


## Sandbags, `long` metres along X before they are turned: something to kneel
## behind at 0.9 m high, or to stand behind at 1.4.
func sandbags(x: float, y: float, z: float, long: float, yaw := 0.0, high := 0.9) -> void:
	var here := at(x, y, z, yaw)
	var rows := roundi(high / 0.24)
	block(here * at(0, high * 0.5 - 0.1, 0), Vector3(long, high + 0.2, 0.55), "sack")
	for i in rows:
		var wide := 0.72 - 0.12 * i / rows
		var n := maxi(roundi(long / 0.62), 1)
		for k in n:
			var from := (k + (0.62 if i % 2 else 0.38)) * long / n - long * 0.5
			detail(here * at(from, (i + 0.5) * high / rows, 0), Vector3(long / n - 0.05, high / rows * 0.86, wide), "sack")


## A block of concrete to keep lorries out, with a hoop to lift it by.
func dragon(x: float, y: float, z: float, yaw := 0.0) -> void:
	extrude(at(x, y, z, yaw), [Vector2(-0.6, -0.2), Vector2(0.6, -0.2), Vector2(0.32, 1.05), Vector2(-0.32, 1.05)], 1.1, "concrete")


## A low wall of blocks with earth and a hedge in it, `long` metres along X.
func planter(x: float, y: float, z: float, long: float, yaw := 0.0, plant := "hedge", high := 0.55) -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, 0.25, 0), Vector3(long, 0.5, 1.0), "pale")
	hollow(LEAVES, func() -> void: block(here * at(0, 0.5 + high * 0.5, 0), Vector3(long - 0.24, high, 0.74), plant))


func hedge(x: float, y: float, z: float, long: float, yaw := 0.0, high := 1.3, thick := 0.8) -> void:
	hollow(LEAVES, func() -> void: block(at(x, y + high * 0.5 - 0.1, z, yaw), Vector3(long, high + 0.2, thick), "hedge"))


func bush(x: float, y: float, z: float, wide := 1.6, color := "leaf") -> void:
	var turn := Basis(Vector3.UP, x + z * 2.0) * Basis.from_scale(Vector3(wide, wide * 0.8, wide * 0.86))
	hollow(LEAVES, func() -> void: lathe(Transform3D(turn, Vector3(x, y, z)), [Vector2(0.34, -0.1), Vector2(0.5, 0.3), Vector2(0.38, 0.7), Vector2(0.12, 0.95)], 6, color))


## A boulder, `wide` metres across and `high` above the ground.
func rock(x: float, y: float, z: float, wide: float, high: float, yaw := 0.0, color := "rock") -> void:
	var pick := fposmod(x * 0.37 + z * 0.73, 1.0)
	var shape := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, (pick - 0.5) * 0.3) * Basis.from_scale(Vector3(wide, high, wide * (0.65 + 0.3 * pick)))
	lathe(Transform3D(shape, Vector3(x, y, z)), [Vector2(0.44, -0.35), Vector2(0.5, 0.15), Vector2(0.41, 0.62), Vector2(0.22, 0.95), Vector2(0.06, 1.0)], 8 if wide > 4.0 else 6, color)


func bale(x: float, y: float, z: float, yaw := 0.0) -> void:
	hollow(0.0, func() -> void: lathe(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, PI * 0.5), Vector3(x, y + 0.6, z)), [Vector2(0.62, -0.6), Vector2(0.62, 0.6)], 10, "hay"))


## Trunks laid on each other, `long` metres along Z.
func logs(x: float, y: float, z: float, yaw := 0.0, long := 4.0) -> void:
	var here := at(x, y, z, yaw)
	for p: Vector2 in [Vector2(-0.62, 0.28), Vector2(0.0, 0.28), Vector2(0.62, 0.28), Vector2(-0.31, 0.8), Vector2(0.31, 0.8)]:
		lathe(here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(p.x, p.y, 0)), [Vector2(0.3, -long * 0.5), Vector2(0.3, long * 0.5)], 8, "bark")


# ------------------------------------------------------------------ poles, tanks and towers

## A round post from the ground up.
func post(x: float, y: float, z: float, high: float, thick: float, color: String, sheet := TIN) -> void:
	hollow(0.0 if made_of.get(color, 0) == Surface.WOOD else sheet, func() -> void:
		lathe(at(x, y, z), [Vector2(thick * 0.5, -0.3), Vector2(thick * 0.42, high)], 8, color))


## A wooden pole with a cross-piece to hang wires from, turned like them.
func utility_pole(x: float, y: float, z: float, yaw := 0.0, high := 8.0) -> void:
	post(x, y, z, high, 0.3, "timber")
	detail(at(x, y + high - 0.7, z, yaw), Vector3(2.2, 0.14, 0.14), "timber")
	for off: float in [-0.95, 0.0, 0.95]:
		detail(at(x, y + high - 0.55, z, yaw) * at(off, 0, 0), Vector3(0.1, 0.18, 0.1), "steel")


## A wire that hangs between two places. Nothing but a line.
func wire(a: Vector3, b: Vector3, sag := 0.8, thick := 0.03, color := "black") -> void:
	const PIECES := 6
	var last := a
	for i in PIECES:
		var t := (i + 1.0) / PIECES
		var next := a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
		detail(between(last, next), Vector3(thick, last.distance_to(next) + 0.02, thick), color)
		last = next


## Three wires from the top of one utility_pole() to that of the next. Both are
## given as the foot of the pole and are turned by `yaw`.
func wires(a: Vector3, b: Vector3, yaw := 0.0, high := 8.0) -> void:
	for off: float in [-0.95, 0.0, 0.95]:
		var side := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(off, high - 0.45, 0.0)
		wire(a + side, b + side)


## A street lamp that leans out over +Z. It comes on at dusk if it is to `shine`.
func street_lamp(x: float, y: float, z: float, yaw := 0.0, high := 5.2, shine := true) -> void:
	post(x, y, z, high, 0.16, "steel")
	var here := at(x, y, z, yaw)
	detail(here * at(0, high - 0.05, 0.55), Vector3(0.09, 0.09, 1.3), "steel")
	detail(here * at(0, high - 0.1, 1.15), Vector3(0.3, 0.12, 0.6), "steel")
	if shine:
		light_up(here * Vector3(0, high - 0.22, 1.15), 15.0, 0.0, 1.5, Color(1.0, 0.8, 0.55), Vector3(0.22, 0.08, 0.5))
	else:
		detail(here * at(0, high - 0.18, 1.15), Vector3(0.22, 0.05, 0.5), "steel")


## A lamp on a wall that faces +Z, or under a ceiling with a `drop`.
func wall_lamp(x: float, y: float, z: float, yaw := 0.0, reach := 12.0, bright := 1.3, by_day := 0.0) -> void:
	var here := at(x, y, z, yaw)
	detail(here * at(0, 0.12, 0.1), Vector3(0.4, 0.08, 0.24), "dark")
	light_up(here * Vector3(0, 0, 0.16), reach, by_day, bright, Color(1.0, 0.82, 0.58), Vector3(0.22, 0.16, 0.16))


## A strip light under a ceiling at `y`. It gives light of its own only if it has
## some `by_day`; there should not be many that do.
func strip_light(x: float, y: float, z: float, along_x := true, reach := 0.0, by_day := 0.9, at_night := 1.1, color := Color(0.95, 0.97, 1.0)) -> void:
	lamp(x, y, z, 1.6 if along_x else 0.2, 0.2 if along_x else 1.6)
	if reach > 0.0:
		light_up(Vector3(x, y - 0.35, z), reach, by_day, at_night, color)


## An upright tank of sheet metal with a shallow cone on top.
func tank(x: float, y: float, z: float, r: float, high: float, color: String, sides := 12, sheet := SHED) -> void:
	hollow(sheet, func() -> void: lathe(at(x, y, z), [Vector2(r, 0.0), Vector2(r, high)], sides, color))
	overhead = true
	hollow(sheet, func() -> void: lathe(at(x, y, z), [Vector2(r * 1.03, high), Vector2(r * 1.03, high + 0.06), Vector2(r * 0.12, high + r * 0.32)], sides, "steel"))
	overhead = false
	for h: float in [high * 0.33, high * 0.66]:
		if visual:
			detail_ring(x, y + h, z, r + 0.02, 0.1, sides, "dark")


## A band round something round, to be seen only.
func detail_ring(x: float, y: float, z: float, r: float, high: float, sides: int, color: String) -> void:
	var wide := 2.0 * r * tan(PI / sides) + 0.01
	for i in sides:
		var turn := TAU * i / sides
		detail(Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z) + Vector3(sin(turn), 0, cos(turn)) * r), Vector3(wide, high, 0.03), color)


## A tank lying down on two feet, `long` metres along Z.
func lying_tank(x: float, y: float, z: float, r: float, long: float, yaw: float, color: String, foot := 0.5) -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void:
		lathe(here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, foot + r, 0)), [Vector2(r * 0.7, -long * 0.5 - r * 0.35), Vector2(r, -long * 0.5), Vector2(r, long * 0.5), Vector2(r * 0.7, long * 0.5 + r * 0.35)], 10, color))
	for end: float in [-0.32, 0.32]:
		block(here * at(0, (foot + r * 0.4) * 0.5, end * long), Vector3(r * 1.5, foot + r * 0.4, 0.4), "concrete")


## A pipe from `a` to `b`.
func pipe(a: Vector3, b: Vector3, r: float, color: String, sheet := SHED) -> void:
	var half := a.distance_to(b) * 0.5
	hollow(sheet, func() -> void: lathe(between(a, b), [Vector2(r, -half), Vector2(r, half)], 8, color))


## A water tower: a tank `r` metres in radius on four legs, its floor at `high`. With
## a `way` out ("w", "e", "s", "n") a ladder goes up that side to the walk round it.
func water_tower(x: float, y: float, z: float, r: float, high: float, tank_high: float, color: String, way := "") -> void:
	var foot := r * 0.95
	var head := r * 0.8
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			hollow(PARTITION, func() -> void: strut(Vector3(x + sx * foot, y - 0.4, z + sz * foot), Vector3(x + sx * head, y + high - 0.2, z + sz * head), 0.24, "steel"))
	for h: float in [0.36, 0.7]:
		var o := lerpf(foot, head, h)
		for s: float in [-1.0, 1.0]:
			overhead = true
			hollow(TIN, func() -> void:
				fill(x - o, x + o, y + high * h - 0.06, y + high * h + 0.06, z + s * o - 0.06, z + s * o + 0.06, "steel")
				fill(x + s * o - 0.06, x + s * o + 0.06, y + high * h - 0.06, y + high * h + 0.06, z - o, z + o, "steel"))
			overhead = false
	var walk := r + (1.1 if way == "" else 1.6)
	hollow(PARTITION, func() -> void: slab(x - walk, x + walk, z - walk, z + walk, y + high, "dark", 0.2))
	hollow(0.004, func() -> void:
		for side: String in ["w", "e", "s", "n"]:
			var s := -1.0 if side in ["w", "s"] else 1.0
			var gaps := [[z if side in ["w", "e"] else x, Ladder.WIDTH + 0.3]] if side == way else []
			if side in ["w", "e"]:
				rail_z(x + s * (walk - 0.05), z - walk, z + walk, y + high, "steel", gaps)
			else:
				rail_x(z + s * (walk - 0.05), x - walk + 0.1, x + walk - 0.1, y + high, "steel", gaps))
	hollow(SHED, func() -> void: lathe(at(x, y + high, z), [Vector2(r, 0.0), Vector2(r, tank_high)], 12, color))
	overhead = true
	hollow(SHED, func() -> void: lathe(at(x, y + high, z), [Vector2(r * 1.06, tank_high), Vector2(r * 1.06, tank_high + 0.08), Vector2(0.1, tank_high + r * 0.5)], 12, "steel"))
	overhead = false
	if way != "":
		var out := Vector3(-1 if way == "w" else (1 if way == "e" else 0), 0, -1 if way == "s" else (1 if way == "n" else 0))
		ladder(Vector3(x, y, z) + out * (walk + 0.04), y + high, out, "steel")


## A lattice mast, for looks. `foot` metres wide at the bottom.
func mast(x: float, y: float, z: float, high: float, foot := 1.6, color := "red") -> void:
	overhead = true
	var o := foot * 0.5
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			hollow(TIN, func() -> void: strut(Vector3(x + sx * o, y - 0.3, z + sz * o), Vector3(x + sx * 0.12, y + high, z + sz * 0.12), 0.1, color))
	var n := maxi(roundi(high / 2.2), 2)
	for i in n:
		var h := (i + 0.5) / n
		var w := lerpf(o, 0.12, h)
		for s: float in [-1.0, 1.0]:
			detail(at(x, y + high * h, z + s * w), Vector3(w * 2.0, 0.06, 0.06), "dark" if i % 2 else color)
			detail(at(x + s * w, y + high * h, z), Vector3(0.06, 0.06, w * 2.0), "dark" if i % 2 else color)
	overhead = false


## A wind pump: a small mast with a wheel of blades that faces +Z.
func wind_pump(x: float, y: float, z: float, yaw := 0.0, high := 8.5) -> void:
	mast(x, y, z, high, 1.9, "dark")
	var hub := at(x, y + high + 0.1, z, yaw) * at(0, 0, 0.5)
	detail(hub * at(0, 0, -0.5), Vector3(0.24, 0.24, 1.2), "steel")
	for i in 10:
		var turn := Transform3D(Basis(Vector3.BACK, TAU * i / 10.0), Vector3.ZERO)
		detail(hub * turn * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, 0.95, 0)), Vector3(0.42, 1.2, 0.03), "steel")
	detail(at(x, y + high + 0.1, z, yaw) * at(0, 0.1, -1.5), Vector3(0.04, 0.9, 1.3), "red")


# ------------------------------------------------------------------ plants

func pine(x: float, y: float, z: float, high: float, wide: float, leaf := "hedge") -> void:
	lathe(at(x, y, z), [Vector2(0.2, -0.3), Vector2(0.14, high * 0.35)], 6, "bark")
	hollow(LEAVES, func() -> void:
		for i in 3:
			var low := high * (0.22 + i * 0.24)
			lathe(at(x, y + low, z, x * 30.0 + i * 25.0), [Vector2(wide * (0.5 - i * 0.12), 0.0), Vector2(0.05, high * (0.42 - i * 0.03))], 6, leaf))


func cactus(x: float, y: float, z: float, high := 2.6, yaw := 0.0) -> void:
	hollow(0.05, func() -> void:
		var here := at(x, y, z, yaw)
		lathe(here, [Vector2(0.2, -0.2), Vector2(0.23, high * 0.5), Vector2(0.19, high - 0.12), Vector2(0.08, high)], 8, "cactus")
		for side: float in [-1.0, 1.0]:
			var low := high * (0.42 if side > 0.0 else 0.55)
			lathe(here * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * 0.36, low, 0)), [Vector2(0.12, -0.24), Vector2(0.12, 0.24)], 6, "cactus")
			lathe(here * at(side * 0.55, low - 0.1, 0), [Vector2(0.12, 0.0), Vector2(0.13, high * 0.24), Vector2(0.05, high * 0.3)], 6, "cactus"))


func palm(x: float, y: float, z: float, high := 5.5, yaw := 0.0) -> void:
	var top := Vector3(x, y + high, z) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.5, 0, 0)
	var place := between(Vector3(x, y - 0.3, z), top)
	var half := (top - Vector3(x, y - 0.3, z)).length() * 0.5
	lathe(place, [Vector2(0.2, -half), Vector2(0.13, half)], 6, "bark")
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * i / 8.0 + yaw)
		detail(Transform3D(turn * Basis(Vector3.RIGHT, -0.25), top + turn * Vector3(0, 0.12, 0.7)), Vector3(0.42, 0.04, 1.5), "leaf")
		detail(Transform3D(turn * Basis(Vector3.RIGHT, 0.6), top + turn * Vector3(0, -0.12, 1.85)), Vector3(0.34, 0.04, 1.2), "leaf")


# ------------------------------------------------------------------ furniture and machines

func bench(x: float, y: float, z: float, yaw := 0.0, long := 2.0) -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, 0.42, 0), Vector3(long, 0.07, 0.44), "plank")
	block(here * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.78, -0.26)), Vector3(long, 0.36, 0.05), "plank")
	for end: float in [-1.0, 1.0]:
		block(here * at(end * (long * 0.5 - 0.2), 0.2, -0.02), Vector3(0.08, 0.4, 0.4), "dark")


## A table or a counter: a wooden top on a wooden or metal body.
func counter(x: float, y: float, z: float, long: float, yaw := 0.0, color := "wood", high := 0.95, deep := 0.7) -> void:
	var here := at(x, y, z, yaw)
	hollow(BOARD if made_of.get(color, 0) == Surface.WOOD else TIN, func() -> void: block(here * at(0, high * 0.5 - 0.02, 0), Vector3(long, high - 0.04, deep), color))
	detail(here * at(0, high - 0.02, 0), Vector3(long + 0.08, 0.05, deep + 0.08), "timber" if made_of.get(color, 0) == Surface.WOOD else "black")


func table(x: float, y: float, z: float, long: float, yaw := 0.0, wide := 0.9) -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, 0.8, 0), Vector3(long, 0.06, wide), "plank")
	for sx: float in [-1.0, 1.0]:
		block(here * at(sx * (long * 0.5 - 0.15), 0.385, 0), Vector3(0.08, 0.77, wide - 0.2), "timber")


## Tall metal cupboards side by side along X: lockers, cabinets, switchgear.
func lockers(x: float, y: float, z: float, long: float, yaw := 0.0, color := "teal", high := 2.0, deep := 0.55) -> void:
	var here := at(x, y, z, yaw)
	hollow(TIN, func() -> void: block(here * at(0, high * 0.5, 0), Vector3(long, high, deep), color))
	var n := maxi(roundi(long / 0.6), 1)
	for i in n - 1:
		detail(here * at(-long * 0.5 + (i + 1) * long / n, high * 0.5, 0), Vector3(0.03, high - 0.1, deep + 0.02), "black")


## Open shelves of boards on a metal frame, `long` metres along X, with boxes on
## them, so that one can see and shoot through here and there.
func rack(x: float, y: float, z: float, long: float, yaw := 0.0, high := 3.0, deep := 1.0, color := "orange", levels := 3) -> void:
	var here := at(x, y, z, yaw)
	hollow(0.004, func() -> void:
		var n := maxi(roundi(long / 2.6), 1)
		for i in n + 1:
			for s: float in [-1.0, 1.0]:
				block(here * at(-long * 0.5 + i * long / n, high * 0.5, s * (deep * 0.5 - 0.05)), Vector3(0.09, high, 0.09), color))
	for l in levels:
		var h := 0.12 + l * (high - 0.1) / levels
		block(here * at(0, h, 0), Vector3(long - 0.02, 0.06, deep), "plank")
		var i := 0
		var from := -long * 0.5 + 0.25
		while from < long * 0.5 - 0.9:
			var pick := fposmod(sin((x + from) * 12.9 + (z + l) * 78.2) * 437.5, 1.0)
			var wide := 0.7 + pick * 0.7
			if pick > 0.22 and from + wide < long * 0.5 - 0.1:
				var tall := minf((high - 0.1) / levels - 0.24, 0.45 + 0.6 * fposmod(pick * 7.3, 1.0))
				hollow(BOARD, func() -> void: block(here * at(from + wide * 0.5, h + 0.03 + tall * 0.5, 0), Vector3(wide, tall, deep * 0.86), ["wood", "plank", "wood", "timber"][i % 4]))
			from += wide + 0.14
			i += 1


## A machine: a metal block with a darker foot, a panel of switches and a vent.
func machine(x: float, y: float, z: float, wide: float, high: float, deep: float, yaw := 0.0, color := "green") -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void: block(here * at(0, high * 0.5, 0), Vector3(wide, high, deep), color))
	detail(here * at(0, 0.08, 0), Vector3(wide + 0.06, 0.16, deep + 0.06), "black")
	detail(here * at(-wide * 0.2, high * 0.66, deep * 0.5), Vector3(wide * 0.4, high * 0.3, 0.05), "dark")
	detail(here * at(wide * 0.28, high * 0.6, deep * 0.5), Vector3(wide * 0.24, high * 0.4, 0.04), "black")


## A shelter to wait for a bus in: glass on a metal frame, open towards +Z.
func shelter(x: float, y: float, z: float, yaw := 0.0, long := 4.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(TIN, func() -> void:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-0.7, 0.7]:
				block(here * at(sx * long * 0.5, 1.2, sz), Vector3(0.09, 2.4, 0.09), "dark")
		block(here * at(0, 2.44, 0), Vector3(long + 0.4, 0.1, 1.8), "dark"))
	pane(here * at(-long * 0.25, 1.25, -0.7), Vector3(long * 0.5 - 0.1, 1.9, 0.03))
	pane(here * at(long * 0.25, 1.25, -0.7), Vector3(long * 0.5 - 0.1, 1.9, 0.03))
	for sx: float in [-1.0, 1.0]:
		pane(here * at(sx * long * 0.5, 1.25, 0, 90.0), Vector3(1.24, 1.9, 0.03))
	block(here * at(0, 0.45, -0.4), Vector3(long - 0.6, 0.06, 0.4), "plank")
	for sx: float in [-1.0, 1.0]:
		block(here * at(sx * (long * 0.5 - 0.6), 0.21, -0.4), Vector3(0.07, 0.42, 0.3), "dark")


## A stall: a counter under a roof of metal on four posts, open all round.
func stall(x: float, y: float, z: float, yaw := 0.0, color := "red", long := 3.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(BOARD, func() -> void: block(here * at(0, 0.46, 0.55), Vector3(long, 0.92, 0.7), "plank"))
	hollow(TIN, func() -> void:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				block(here * at(sx * long * 0.5, 1.2, sz * 1.0), Vector3(0.08, 2.4, 0.08), "steel"))
	overhead = true
	hollow(0.003, func() -> void: block(here * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 2.5, 0.1)), Vector3(long + 0.5, 0.06, 2.7), color))
	overhead = false
	for i in 3:
		detail(here * at((i - 1) * long * 0.3, 1.02, 0.55), Vector3(long * 0.24, 0.2, 0.5), ["orange", "green", "yellow"][i])


## Panels that catch the sun, on a frame, leaning back from +Z: `wide` metres along
## X. Somebody can hide behind them, and see under them.
func solar(x: float, y: float, z: float, yaw := 0.0, wide := 5.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(0.004, func() -> void:
		block(here * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38.0)), Vector3(0, 1.35, 0)), Vector3(wide, 0.07, 2.5), "navy")
		for sx: float in [-0.36, 0.36]:
			block(here * at(sx * wide, 0.9, -0.55), Vector3(0.1, 2.0, 0.1), "steel")
			block(here * at(sx * wide, 0.35, 0.62), Vector3(0.1, 0.9, 0.1), "steel"))
	for i in range(1, maxi(roundi(wide / 1.25), 2)):
		detail(here * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38.0)), Vector3(0, 1.35, 0)) * at(-wide * 0.5 + i * 1.25, 0.03, 0), Vector3(0.05, 0.03, 2.5), "steel")


## A drum for cable, of wood, standing on its rim.
func reel(x: float, y: float, z: float, yaw := 0.0, r := 0.75) -> void:
	var here := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, PI * 0.5), Vector3(x, y + r, z))
	hollow(BOARD, func() -> void:
		for end: float in [-0.42, 0.42]:
			lathe(here, [Vector2(r, end - 0.04), Vector2(r, end + 0.04)], 12, "plank")
		lathe(here, [Vector2(r * 0.55, -0.38), Vector2(r * 0.55, 0.38)], 10, "timber"))


## A rubbish container with its lid shut, 2 m along X.
func skip(x: float, y: float, z: float, yaw := 0.0, color := "green") -> void:
	var here := at(x, y, z, yaw)
	hollow(TIN, func() -> void:
		extrude(here * at(0, 0.1, 0) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.62, 1.1), Vector2(-0.62, 1.2)], 2.0, color)
		block(here * at(0, 1.27, 0), Vector3(2.06, 0.08, 1.3), "black"))


## A pole with a sign on it, for looks: a board `wide` by `high` in some colour.
func sign_post(x: float, y: float, z: float, yaw := 0.0, color := "yellow", wide := 0.9, high := 0.6) -> void:
	post(x, y, z, 2.5, 0.08, "steel")
	detail(at(x, y + 2.3, z, yaw) * at(0, 0, 0.06), Vector3(wide, high, 0.04), color)
	detail(at(x, y + 2.3, z, yaw) * at(0, 0, 0.09), Vector3(wide * 0.7, high * 0.16, 0.02), "black")


## A round well with a roof on two posts. `deep` metres down is the bottom, for a
## map to do something with; the ground needs a hole [x-1, x+1, z-1, z+1] there.
func well(x: float, y: float, z: float, deep: float, r := 1.0) -> void:
	const STONES := 8
	var wide := 2.0 * (r + 0.32) * tan(PI / STONES) + 0.02
	for i in STONES:
		var turn := TAU * i / STONES
		block(Transform3D(Basis(Vector3.UP, turn), Vector3(x, y + (0.85 - deep) * 0.5, z) + Vector3(sin(turn), 0, cos(turn)) * (r + 0.16)), Vector3(wide, 0.85 + deep, 0.32), "concrete")
	for s: float in [-1.0, 1.0]:
		block(at(x + s * (r + 0.42), y + 1.2, z), Vector3(0.16, 2.6, 0.16), "timber")
		overhead = true
		block(Transform3D(Basis(Vector3.RIGHT, s * 0.6), Vector3(x, y + 2.62, z + s * 0.62)), Vector3(r * 2.0 + 1.5, 0.06, 1.6), "plank")
		overhead = false
	detail(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, y + 2.0, z)), Vector3(0.12, r * 2.0 + 0.9, 0.12), "wood")


# ------------------------------------------------------------------ railways and cranes

## A railway track from `a` to `b`: rails and sleepers let into the ground, so that
## there is nothing to stumble over.
func track(a: Vector3, b: Vector3) -> void:
	var middle := (a + b) * 0.5
	var here := at(middle.x, middle.y, middle.z, rad_to_deg(atan2(b.x - a.x, b.z - a.z)))
	var long := a.distance_to(b)
	for s: float in [-0.72, 0.72]:
		detail(here * at(s, 0.05, 0), Vector3(0.08, 0.14, long), "steel")
	var n := maxi(roundi(long / 0.95), 1)
	for i in n:
		detail(here * at(0, 0.0, (i + 0.5) * long / n - long * 0.5), Vector3(2.3, 0.07, 0.26), "timber")


## A goods wagon on a track, `long` metres along Z, its floor at 1.1 m: a "box" of
## sheet metal with its doors open on both sides, an "open" one with low sides, a
## "tank", or a "flat" one with nothing on it (put a container at WAGON_FLOOR).
const WAGON_FLOOR := 1.1

func wagon(kind: String, x: float, y: float, z: float, yaw := 0.0, color := "red", long := 10.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void:
		block(here * at(0, 0.93, 0), Vector3(2.6, 0.34, long), "dark")
		for end: float in [-1.0, 1.0]:
			block(here * at(0, 0.44, end * (long * 0.5 - 1.7)), Vector3(1.26, 0.64, 2.3), "black"))
	for end: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			for off: float in [-0.75, 0.75]:
				var hub := here * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.71, 0.56, end * (long * 0.5 - 1.7) + off))
				hollow(TIN, func() -> void: lathe(hub, [Vector2(0.44, -0.06), Vector2(0.44, 0.06)], 10, "steel"))
			detail(here * at(s * 0.85, 0.95, end * (long * 0.5 + 0.16)), Vector3(0.34, 0.34, 0.4), "black")
	match kind:
		"box":
			var side := long * 0.5 - 1.3
			hollow(0.004, func() -> void:
				for s: float in [-1.0, 1.0]:
					for end: float in [-1.0, 1.0]:
						block(here * at(s * 1.33, 2.4, end * (1.3 + side * 0.5)), Vector3(0.08, 2.6, side), color)
						detail(here * at(s * 1.36, 2.4, end * (1.3 + side * 0.5)), Vector3(0.08, 2.2, 0.1), "black")
				for end: float in [-1.0, 1.0]:
					block(here * at(0, 2.4, end * (long * 0.5 - 0.04)), Vector3(2.58, 2.6, 0.08), color)
				overhead = true
				block(here * at(0, 3.76, 0), Vector3(2.84, 0.12, long + 0.1), "dark")
				overhead = false)
		"open":
			hollow(0.004, func() -> void:
				for s: float in [-1.0, 1.0]:
					block(here * at(s * 1.27, 1.65, 0), Vector3(0.07, 1.1, long), color)
					block(here * at(0, 1.65, s * (long * 0.5 - 0.04)), Vector3(2.47, 1.1, 0.07), color))
			var n := roundi(long / 1.6)
			for i in n + 1:
				for s: float in [-1.0, 1.0]:
					detail(here * at(s * 1.31, 1.65, (float(i) / n - 0.5) * (long - 0.12)), Vector3(0.07, 1.14, 0.12), "black")
		"tank":
			hollow(SHED, func() -> void:
				lathe(here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.35, 0)), [Vector2(0.8, -long * 0.5 + 0.2), Vector2(1.2, -long * 0.5 + 0.7), Vector2(1.2, long * 0.5 - 0.7), Vector2(0.8, long * 0.5 - 0.2)], 12, color)
				lathe(here * at(0, 3.45, 0), [Vector2(0.36, 0.0), Vector2(0.36, 0.34)], 8, "dark"))
			for end: float in [-1.0, 1.0]:
				block(here * at(0, 1.3, end * (long * 0.5 - 1.7)), Vector3(1.9, 0.5, 0.3), "dark")


## A diesel locomotive, 13 m along Z with its cab towards -Z.
func locomotive(x: float, y: float, z: float, yaw := 0.0, color := "yellow") -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void:
		block(here * at(0, 1.0, 0), Vector3(2.8, 0.4, 13.0), "dark")
		for end: float in [-1.0, 1.0]:
			block(here * at(0, 0.45, end * 4.2), Vector3(1.26, 0.66, 3.6), "black"))
	for end: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			for off: float in [-1.3, 0.0, 1.3]:
				hollow(TIN, func() -> void: lathe(here * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.71, 0.6, end * 4.2 + off)), [Vector2(0.48, -0.06), Vector2(0.48, 0.06)], 10, "steel"))
		detail(here * at(0, 1.0, end * 6.54), Vector3(2.5, 0.34, 0.08), "red")
	# The engine, solid, under a long hood, and a short one behind the cab.
	block(here * at(0, 1.95, 2.2), Vector3(1.0, 1.2, 5.0), "black")
	hollow(PARTITION, func() -> void:
		block(here * at(0, 2.2, 2.0), Vector3(1.9, 2.0, 8.4), color)
		block(here * at(0, 1.8, -5.1), Vector3(1.9, 1.2, 2.2), color)
		block(here * at(0, 1.75, -2.95), Vector3(2.6, 1.1, 2.1), color)
		overhead = true
		block(here * at(0, 3.62, -2.95), Vector3(2.76, 0.16, 2.3), "dark")
		overhead = false
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				block(here * at(sx * 1.22, 2.92, -2.95 + sz * 0.97), Vector3(0.14, 1.24, 0.14), color))
	for i in 6:
		for s: float in [-1.0, 1.0]:
			detail(here * at(s * 0.95, 2.3, -1.2 + i * 1.25), Vector3(0.05, 1.3, 0.8), "black")
	detail(here * at(0, 3.24, 2.6), Vector3(0.7, 0.2, 2.6), "black")
	for s: float in [-1.0, 1.0]:
		pane(here * at(s * 1.25, 2.9, -2.95, 90), Vector3(1.8, 1.1, 0.03))
		pane(here * at(0, 2.9, -2.95 + s * 1.0), Vector3(2.3, 1.1, 0.03))


## A crane on four legs that stands over things, `span` metres along X between its
## legs and `high` metres under its beams, with a cab hanging from it. For looks and
## for cover behind its feet: there is no way up.
func portal_crane(x: float, y: float, z: float, yaw := 0.0, span := 22.0, high := 13.0, color := "yellow", trolley := 0.2) -> void:
	var here := at(x, y, z, yaw)
	var half := span * 0.5
	hollow(PARTITION, func() -> void:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-3.6, 3.6]:
				block(here * at(sx * half, 0.55, sz), Vector3(0.9, 1.1, 1.6), "dark")
				block(here * at(sx * half, (high + 1.1) * 0.5, sz), Vector3(0.6, high - 1.1, 0.7), color)
			overhead = true
			block(here * at(sx * half, 2.6, 0), Vector3(0.45, 0.6, 6.5), color)
			block(here * at(sx * half, high - 0.5, 0), Vector3(0.45, 0.8, 6.5), color)
			overhead = false
		overhead = true
		for sz: float in [-1.7, 1.7]:
			block(here * at(0, high + 0.7, sz), Vector3(span + 7.0, 1.4, 0.8), color)
		block(here * at(trolley * span, high + 1.7, 0), Vector3(3.6, 0.8, 5.0), "dark")
		block(here * at(trolley * span, high * 0.62, 0), Vector3(1.0, 0.4, 5.6), "yellow" if color != "yellow" else "red")
		overhead = false)
	for sx: float in [-0.4, 0.4]:
		for sz: float in [-1.6, 1.6]:
			detail(here * at(trolley * span + sx, high * 0.81 + 0.5, sz), Vector3(0.05, high * 0.38 + 0.6, 0.05), "black")
	# The cab.
	var cab := here * at(-half + 2.4, high - 1.15, 0)
	overhead = true
	hollow(TIN, func() -> void:
		block(cab * at(0, -1.2, 0), Vector3(1.8, 0.12, 2.0), "dark")
		block(cab * at(0, 1.1, 0), Vector3(1.8, 0.12, 2.0), "dark")
		block(cab * at(-0.85, 0, 0), Vector3(0.1, 2.2, 2.0), color))
	overhead = false
	pane(cab * at(0.88, -0.05, 0, 90), Vector3(1.9, 2.1, 0.03))
	for sz: float in [-1.0, 1.0]:
		pane(cab * at(0.05, -0.05, sz * 0.98), Vector3(1.6, 2.1, 0.03))


# ------------------------------------------------------------------ outside the map

## A tall building outside the map, for a street to end at: storeys of `floor_high`
## metres with their shutters down. Nobody gets there. `sides` are those that can be
## seen from the map.
func tower_block(x0: float, x1: float, z0: float, z1: float, y: float, high: float, color: String, sides := "wesn", floor_high := 3.4, shutters := "dark") -> void:
	overhead = true
	fill(x0, x1, y, y + high, z0, z1, color)
	fill(x0 - 0.3, x1 + 0.3, y + high, y + high + 0.6, z0 - 0.3, z1 + 0.3, "slate" if color != "slate" else "cement")
	overhead = false
	var middle := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	for side in sides:
		var along_x := side == "s" or side == "n"
		var out := -1.0 if side == "w" or side == "s" else 1.0
		var wide := (x1 - x0 if along_x else z1 - z0) - 1.6
		var here := at((x0 if side == "w" else x1), 0, middle.z) if not along_x else at(middle.x, 0, (z0 if side == "s" else z1))
		var floors := int((high - 1.0) / floor_high)
		for i in range(1 if floors > 1 else 0, floors):
			var h := y + (i + 0.55) * floor_high
			detail(here * at(0, h, 0), Vector3(wide, floor_high * 0.46, 0.08) if along_x else Vector3(0.08, floor_high * 0.46, wide), shutters)
		var ribs := maxi(roundi(wide / 3.4), 1)
		for i in range(1, ribs):
			var off := (float(i) / ribs - 0.5) * wide
			var size := Vector3(1.1, high - floor_high, 0.24)
			detail(here * (at(off, y + (high + floor_high) * 0.5, out * 0.02) if along_x else at(out * 0.02, y + (high + floor_high) * 0.5, off)), size if along_x else Vector3(size.z, size.y, size.x), color)
