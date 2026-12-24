extends PropMap
## Hothouse: a botanical garden, and the palm house in the middle of it.
##
## 320 x 256 m of lawns, woods and glasshouses inside a garden wall. The west half is
## described here; the east half is the same turned round, so what lies north for one
## team lies south for the other. Orange comes in at the west end, Blue at the east
## end, each out of a long potting shed.
##
##   middle      the palm house, 60 x 40 m of glass round a giant tree. A canopy
##               walk goes along its walls, with bridges to a deck round the tree and
##               a ladder on into the crown. Two more bridges lead out over the
##               avenue
##   below       the boiler room, with a tunnel to the cellar of the cafe and one to
##               the gully in the fernery
##   west        the avenue, with the fountain half way: the rose garden and the
##               butterfly house north of it, the orangery and the cafe south
##   north-west  a pine wood with a walk through the treetops, and the lake with its
##               boardwalk, island and boathouse
##   north       the fernery with a gully through it, and the rock garden with a
##               grotto under its hill
##   south-west  the gardeners' yard, two propagation houses, the kitchen garden and
##               the orchard
##   south       the visitors' centre, the desert house, and the maze with a lookout in
##               the middle of it
##
## Heights: the avenue and most houses 0, the south-west 0.5 to 1.2, the hill of the
## rock garden 4.2, the canopy walk 4.5, the crown 9, the boiler room -4.4.
##
## The glass is all of it real. Little of it lasts.

const FLOOR := 0.15 ## floors indoors, a step up
const WALK := 4.5
const CROWN := 9.0
const BOILERS := -4.4
const GULLY := -3.0
const DECK := 0.35 ## the boardwalk
const TREETOPS := 6.0
const NORTH := 128.0
const WEST := -160.0

const DOME := Vector2(-67, 18)
const LAKE := Vector2(-76, 79)
const PINES := Vector2(-136, 85)
const HILL := Vector2(-28, 105)
const ISLAND := Vector2(-76, 84)

## Level ground: [x0, x1, z0, z1, height, over how many metres it wears off].
const PLOTS := [
	[-46, 46, -36, 36, 0.0, 8],
	[-122, 0, -8, 8, 0.0, 6],
	[-81, -52, 5, 31, 0.0, 5],
	[-101, -52, -30, -5, 0.0, 5],
	[-136, -98, 9, 42, 0.0, 6],
	[-137, -100, -42, -8, 0.0, 6],
	[-46, -13, 45, 75, 0.0, 6],
	[-27, 0, -88, -46, 0.0, 6],
	[-61, -27, -87, -55, 0.5, 6],
	[-65, -23, -127, -93, 1.0, 6],
	[-102, -70, -96, -49, 0.8, 6],
	[-153, -105, -92, -50, 0.4, 6],
	[-153, -106, -127, -97, 1.2, 5],
	[-108, -96, 68, 82, 0.2, 3],
	[-108, -101, 54, 62, 0.6, 4],
	[-144, -136, 40, 48, 0.4, 4],
	[-17, -3, -105, -91, 0.4, 6],
	[-146, -122, -36, 36, -0.12, 10],
	[-164, -148, -33, 33, -0.6, 3],
]
## The paths. They run along the squares the ground is made of, so that they have
## straight edges: that is where the middle of one is at 2 more than a multiple of 4.
const PATHS := [
	[Vector2(-38, 34), Vector2(-38, 42), Vector2(-138, 42)],
	[Vector2(-50, 42), Vector2(-50, 118), Vector2(-110, 118), Vector2(-110, 42)],
	[Vector2(-50, 78), Vector2(-10, 78)],
	[Vector2(-10, 34), Vector2(-10, 122)],
	[Vector2(-38, -34), Vector2(-38, -46), Vector2(-138, -46)],
	[Vector2(-66, -46), Vector2(-66, -124)],
	[Vector2(-102, -46), Vector2(-102, -98), Vector2(-66, -98)],
	[Vector2(-26, -46), Vector2(-26, -98), Vector2(-18, -98)],
	[Vector2(-94, 6), Vector2(-94, 42)],
]

const MAZE := Vector2(-62, -124) ## its south-west corner
const MAZE_CELL := 4.0
## Its hedges along X, from the south up, and those along Z, from the west.
const MAZE_X := ["#########", ".#.####..", "..###.#..", ".........", ".........", "..#.###..", "..####.#.", "####.####"]
const MAZE_Z := ["#...#....#", "##..#...#.", "###.....##", "#.#....###", "##.....#.#", ".#...#..##", "#.....#..#"]

var frame := "green" ## what the glasshouse being built is framed with


func build() -> void:
	display_name = "Hothouse"
	twin = TURNED
	twin_colors = {"orange": "blue", "red": "navy", "teal": "olive"}
	paint("path", Color(0.36, 0.27, 0.17), Surface.GROUND)
	paint("needles", Color(0.15, 0.11, 0.05), Surface.GROUND)
	paint("flags", Color(0.3, 0.27, 0.22), Surface.GROUND)
	paint("moss", Color(0.09, 0.15, 0.035), Surface.GROUND)
	paint("lake", Color(0.03, 0.17, 0.24), Surface.GROUND)
	paint("rose", Color(0.55, 0.04, 0.09), Surface.PLANT)
	paint("lavender", Color(0.2, 0.11, 0.34), Surface.PLANT)
	paint("marigold", Color(0.75, 0.33, 0.02), Surface.PLANT)
	paint("fern", Color(0.12, 0.3, 0.04), Surface.PLANT)
	paint("agave", Color(0.16, 0.3, 0.2), Surface.PLANT)
	edges(WEST, -WEST, -NORTH, NORTH, -12.0)

	_ground()
	_garden_wall()
	_base()
	_avenue()
	_palm_house()
	_canopy_walk()
	_tree()
	_palm_beds()
	_boiler_room()
	_butterfly_house()
	_cafe()
	_rose_garden()
	_orangery()
	_fernery()
	_rock_garden()
	_lake()
	_pine_wood()
	_visitors()
	_desert_house()
	_maze()
	_bandstand()
	_propagation()
	_yard()
	_kitchen_garden()
	_orchard()
	_places()

	# Noon in early summer, with thin high cloud.
	mood = DayLight.new()
	mood.own_hour = 12.4
	mood.sun_angles = Vector3(-54.0, -32.0, 0.0)
	mood.sun_color = Color(1.0, 0.96, 0.86)
	mood.sun_energy = 0.78
	mood.sky_top = Color(0.27, 0.5, 0.78)
	mood.sky_horizon = Color(0.82, 0.88, 0.9)
	mood.ground_bottom = Color(0.27, 0.29, 0.22)
	mood.ambient_color = Color(0.95, 0.92, 0.86)
	mood.ambient_sky = 0.4
	mood.fog_color = Color(0.82, 0.86, 0.87)
	mood.fog_density = 0.0011
	mood.shadow_distance = 85.0
	mood.shadow_bias = 0.04
	mood.shadow_normal_bias = 0.8


# ------------------------------------------------------------------ the ground

static func _bump(x: float, z: float, middle: Vector2, top: float, foot: float) -> float:
	return 1.0 - smoothstep(top, foot, Vector2(x - middle.x, z - middle.y).length())


## Less than 1 in the lake.
static func _in_lake(x: float, z: float) -> float:
	var p := Vector2((x - LAKE.x) / 21.0, (z - LAKE.y) / 30.0)
	return p.length() + 0.07 * sin(p.angle() * 3.0 + 1.0)


var _plots := []

func _height(x: float, z: float) -> float:
	var y := 0.6 + 0.8 * sin(x * 0.05 + 0.6) * cos(z * 0.043) + 0.3 * sin(x * 0.12 + z * 0.1)
	y += 1.9 * _bump(x, z, PINES, 6.0, 34.0) + 0.9 * _bump(x, z, Vector2(-20, -100), 3.0, 14.0)
	y = lerpf(0.2, y, smoothstep(1.1, 1.5, _in_lake(x, z)))
	y = lerpf(-0.7, y, smoothstep(0.86, 1.12, _in_lake(x, z)))
	y = lerpf(y, DECK - 0.03, _bump(x, z, ISLAND, 6.0, 9.0))
	y = lerpf(y, 4.2, _bump(x, z, HILL, 6.0, 20.0))
	y = levelled(y, x, z, _plots)
	# The mound in the desert house.
	y += 2.2 * _bump(x, z, Vector2(-44, -71), 2.0, 7.0)
	# Outside the wall it goes up to where the trees stand.
	y = lerpf(y, 7.0, smoothstep(NORTH + 1.0, NORTH + 17.0, absf(z)))
	return lerpf(y, 7.0, smoothstep(WEST - 4.0, WEST - 18.0, x))


func _color(place: Vector3, up: Vector3) -> String:
	var x := place.x
	var z := place.z
	if absf(z) > NORTH or x < WEST:
		return "meadow"
	if up.y < 0.72:
		return "rock" if z > 80.0 else "dirt"
	if beyond(x, z, -98, -54, 46, 112) == 0.0 and place.y < 0.12 and _in_lake(x, z) < 1.2:
		return "lake" if place.y < -0.3 else "sand"
	if beyond(x, z, -58, -30, -84, -58) == 0.0:
		return "sand"
	if beyond(x, z, -44, -16, 48, 72) == 0.0:
		return "moss"
	if beyond(x, z, HILL.x - 17, HILL.x + 17, 103.4, 106.6) == 0.0 and place.y < 1.0:
		return "path"
	var square := Vector2(floorf(x / 4.0), floorf(z / 4.0)) * 4.0 + Vector2(2.0, 2.0)
	for line: Array in PATHS:
		if off_line(square.x, square.y, line) < 1.0:
			return "path"
	if beyond(x, z, -150, -108, -124, -99) == 0.0:
		return "dirt"
	if beyond(x, z, -150, -108, -92, -52) == 0.0 or beyond(x, z, -146, -138, -36, 36) == 0.0:
		return "gravel"
	if _bump(x, z, PINES, 30.0, 40.0) > 0.4:
		return "needles" if sin(x * 0.4) * sin(z * 0.31) < 0.5 else "moss"
	if _bump(x, z, HILL, 6.0, 20.0) > 0.12 and up.y < 0.965:
		return "rock" if sin(x * 0.9 + z * 0.5) > 0.1 else "moss"
	return "meadow" if sin(x * 0.09) * sin(z * 0.07 + 1.0) > 0.25 or z < -96.0 else "grass"


func _ground() -> void:
	_plots = PLOTS.duplicate()
	for p: Array in PLOTS:
		if p[1] > -SEAM - 6.0 and p[1] < 20.0:
			_plots.append([-p[1], -p[0], -p[3], -p[2], p[4], p[5]])
	var pits := [
		# The gully in the fernery, down from the north end ...
		[-34.6, -30.0, 50.0, 69.0, func(_x: float, z: float) -> float: return lerpf(GULLY, 0.0, clampf((z - 60.0) / 9.0, 0.0, 1.0))],
		# ... and the way under the hill.
		[HILL.x - 17.0, HILL.x + 17.0, 103.4, 106.6, 0.5],
	]
	var holes := [
		[-33.6, -31.0, 50.0 - Terrain.LEAN, 50.0],
		[-13.0, -5.4, 11.6, 14.0],
		[-63.6, -56.0, -12.7, -10.1],
	]
	# Where the ground changes colour in a straight line there has to be a line of the
	# grid it is made of. A hole with nothing in it makes two.
	for x: Vector2 in [Vector2(-58, -30), Vector2(-44, -16), Vector2(-150, -108), Vector2(-12, -8), Vector2(-146, -138), Vector2(-28, -24)]:
		holes.append([x.x, x.y, 0.0, 0.0])
	for z: Vector2 in [Vector2(-84, -58), Vector2(48, 72), Vector2(-124, -99), Vector2(-92, -52), Vector2(-36, 36)]:
		holes.append([0.0, 0.0, z.x, z.y])
	terrain(-184, 184, -152, 152, 4.0, _height, _color, pits, holes)


## Round the whole garden, with a wood behind it.
func _garden_wall() -> void:
	for i in 4:
		var x := WEST + i * 40.0
		for s in [-1.0, 1.0]:
			fill(x, x + 40.0, -1.2, 4.2, s * (NORTH - 0.5), s * NORTH, "concrete")
			overhead = true
			fill(x, x + 40.0, 4.2, 4.45, s * (NORTH - 0.65), s * (NORTH + 0.15), "slate")
			overhead = false
	for s in [-1.0, 1.0]:
		fill(WEST - 0.4, WEST, -1.2, 5.0, s * 30.4, s * NORTH, "concrete")
		for i in 10:
			var x := -152.0 + i * 16.0
			fill(x - 0.6, x + 0.6, -1.2, 4.7, s * (NORTH - 0.9), s * (NORTH - 0.5), "pale")
	overhead = true
	for i in 26:
		for s in [-1.0, 1.0]:
			var pick := fposmod(i * 0.618 + s * 0.23, 1.0)
			var also := fposmod(i * 0.377 + s * 0.41, 1.0)
			var x := -170.0 + i * 6.5 + also * 5.0
			var z: float = s * (134.0 + 13.0 * pick)
			pine(x, ground(x, z) - 0.2, z, 7.5 + 6.5 * also, 4.0 + 2.0 * pick)
	for i in 22:
		var pick := fposmod(i * 0.618, 1.0)
		var x := -167.0 - 12.0 * pick
		var z := -118.0 + i * 11.0 + 5.0 * fposmod(i * 0.377, 1.0)
		pine(x, ground(x, z) - 0.2, z, 8.0 + 6.0 * fposmod(i * 0.77, 1.0), 4.4 + 1.6 * pick)
	overhead = false


# ------------------------------------------------------------------ glass

## A wall of glass on a concrete foot, along X or along Z at `line`, from the ground
## at `foot` up. `tiers` are its rows of panes, one above another, as [from, to] above
## that, with a rail on each. `openings` are [middle, width, from, to] above it.
func _glazed(along_x: bool, line: float, a0: float, a1: float, foot: float, tiers: Array, openings: Array = [], each := 5.0) -> void:
	var fill_in := func(p0: float, p1: float, y0: float, y1: float, thick: float, color: String) -> void:
		if along_x:
			fill(p0, p1, y0, y1, line - thick * 0.5, line + thick * 0.5, color)
		else:
			fill(line - thick * 0.5, line + thick * 0.5, y0, y1, p0, p1, color)
	var below := openings.filter(func(o: Array) -> bool: return o[2] <= 0.0).map(func(o: Array) -> Array: return [o[0], o[1], o[3]])
	_wall(along_x, line, a0, a1, foot, foot + tiers[0][0], "pale", below, 0.4, "")
	for tier: Array in tiers:
		var y0: float = foot + tier[0]
		var y1: float = foot + tier[1]
		hollow(PARTITION, func() -> void: fill_in.call(a0, a1, y1, y1 + 0.15, 0.24, frame))
		var cuts := openings.filter(func(o: Array) -> bool: return o[2] < tier[1] and o[3] > tier[0])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var spans := [] # [from, to, from what height]
		var from := a0
		for o: Array in cuts:
			spans.append([from, o[0] - o[1] * 0.5, y0])
			if foot + o[3] < y1 - 0.3:
				hollow(PARTITION, func() -> void: fill_in.call(o[0] - o[1] * 0.5, o[0] + o[1] * 0.5, foot + o[3], foot + o[3] + 0.12, 0.2, frame))
				spans.append([o[0] - o[1] * 0.5, o[0] + o[1] * 0.5, foot + o[3] + 0.12])
			from = o[0] + o[1] * 0.5
		spans.append([from, a1, y0])
		for s: Array in spans:
			if s[1] - s[0] < 0.2:
				continue
			var n := maxi(ceili((s[1] - s[0]) / each - 0.15), 1)
			var wide: float = (s[1] - s[0]) / n
			for i in n:
				var p: float = s[0] + (i + 0.5) * wide
				var middle := Vector3(p, (s[2] + y1) * 0.5, line) if along_x else Vector3(line, (s[2] + y1) * 0.5, p)
				pane(Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI * 0.5), middle), Vector3(wide - 0.06, y1 - s[2], 0.03))
			for i in n + 1:
				var p: float = s[0] + i * wide
				hollow(PARTITION, func() -> void: fill_in.call(p - 0.07, p + 0.07, s[2], y1, 0.18, frame))


## A pane from the edge `a` to `b` up to the edge `c` to `d`, which lies over it and is
## shorter: a piece of a roof.
func _sheet(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var along := (b - a).normalized()
	var up := c - a - along * (c - a).dot(along)
	var high := up.length()
	up /= high
	var place := Transform3D(Basis(along, up, along.cross(up)), (a + b) * 0.5 + up * high * 0.5)
	var lean := Vector2((c - a).dot(along), (d - b).dot(along))
	var size := Vector3(a.distance_to(b), high, 0.03)
	add_pane_at(place, size, tint, lean)
	if _twinned(place.origin):
		add_pane_at(_other_place(place), size, tint, lean)


func _bar(a: Vector3, b: Vector3, thick := 0.14) -> void:
	hollow(PARTITION, func() -> void: block(between(a, b), Vector3(thick, a.distance_to(b), thick), frame))


## One side of a glass roof: `n` panes from the edge `a` to `b` up to `c` to `d`, with a
## bar along each but the last.
func _roof(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int) -> void:
	overhead = true
	for i in n:
		var s := float(i) / n
		var t := (i + 1.0) / n
		_sheet(a.lerp(b, s), a.lerp(b, t), c.lerp(d, s), c.lerp(d, t))
		_bar(a.lerp(b, s), c.lerp(d, s))
	if c.distance_to(d) > 0.3:
		_bar(c, d, 0.2)
	overhead = false


## A glass roof with two slopes over a rectangle, up to a ridge along Z in the middle,
## with glass in both gables.
func _ridged(x0: float, x1: float, z0: float, z1: float, y: float, rise: float, n: int) -> void:
	var m := (x0 + x1) * 0.5
	var top := y + rise
	_roof(Vector3(x0, y, z1), Vector3(x0, y, z0), Vector3(m, top, z1), Vector3(m, top, z0), n)
	_roof(Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(m, top, z0), Vector3(m, top, z1), n)
	overhead = true
	for z: float in [z0, z1]:
		_sheet(Vector3(x0, y, z), Vector3(m, y, z), Vector3(m - 0.08, top, z), Vector3(m, top, z))
		_sheet(Vector3(m, y, z), Vector3(x1, y, z), Vector3(m, top, z), Vector3(m + 0.08, top, z))
		_bar(Vector3(m, y, z), Vector3(m, top, z), 0.1)
	overhead = false


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-160, -144, -30, 30, 5.0,
			[door(-22, 3.0, 2.8), door(2, 3.4, 2.8), door(23, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(13, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "cement", "roof": "green", "trim": "orange"})
	# Benches to pot plants on, along the back, and sacks and pots under the lamps.
	for z in [-25.0, -13.0, -2.0, 8.0, 19.0]:
		counter(-159.4, 0, z, 4.0, 90.0, "wood", 0.95, 0.9)
		_pots(-159.4, 0.95, z, 3.4, 90.0)
	for z in [-19.0, 3.0, 25.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	crates(-149.6, 0, -27.4)
	crates(-149.8, 0, 27.6, 180.0)
	sandbags(-153.5, 0, -28.9, 4.0, 0, 0.9)
	bench(-153.4, 0, 1.5, 0.0, 3.0)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.0, -151.0]:
			spawn_to(x, z, -147.0, -10.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 13.0, 0.0)

	# In front: a wall with a hedge on it hides each door from afar.
	for z in [-22.0, 2.0, 23.0]:
		fill(-136.8, -136.0, -0.6, 1.5, z - 3.8, z + 3.8, "pale")
		hollow(LEAVES, func() -> void: fill(-136.7, -136.1, 1.5, 2.8, z - 3.7, z + 3.7, "hedge"))
		fill(-136.9, -135.9, 1.4, 1.56, z - 3.9, z + 3.9, "orange")
	vehicle("pickup", Vector3(-131, -0.12, -28), 70.0, "orange")
	vehicle("cart", Vector3(-140.4, -0.12, 11.5), 170.0, "wood")
	vehicle("van", Vector3(-141.5, -0.12, -32.6), 95.0, "red")
	pallet(-140.6, -0.12, -8.5, 10, 1.3)
	pallet(-139.2, -0.12, -6.4, 80, 0.9, "plank")
	drums(-141.0, -0.12, 30.5, 0, ["green", "green", "navy"])
	for z in [-14.0, 13.5]:
		planter(-131.0, -0.12, z, 4.0, 90, "marigold", 0.5)
	# The gate to the avenue.
	for z in [-5.4, 5.4]:
		fill(-126.7, -125.3, -0.6, 3.4, z - 0.7, z + 0.7, "pale")
		lathe(at(-126, 3.4, z), [Vector2(0.35, 0.0), Vector2(0.55, 0.45), Vector2(0.3, 0.85)], 8, "concrete")
		wall_z(-126, z + signf(z) * 0.7 if z > 0 else z - 8.7, z + 8.7 if z > 0 else z - 0.7, -0.6, 1.0, "pale", [], 0.4)
		hedge(-126, 0.9, z + signf(z) * 4.7, 7.9, 90, 1.0, 0.5)
	lookout(-137, 8.5, -44, -112)


## Flower pots and seed trays on a bench: only to be seen.
func _pots(x: float, y: float, z: float, long: float, yaw := 0.0) -> void:
	var here := at(x, y, z, yaw)
	var n := roundi(long / 0.55)
	for i in n:
		var pick := fposmod(sin(x * 3.1 + z * 7.7 + i * 5.3) * 91.7, 1.0)
		if pick < 0.2:
			continue
		var off := (i + 0.5) * long / n - long * 0.5
		detail(here * at(off, 0.1, (pick - 0.5) * 0.4), Vector3(0.24, 0.2, 0.24), "sack")
		detail(here * at(off, 0.2 + pick * 0.16, (pick - 0.5) * 0.4, pick * 90.0), Vector3(0.34, 0.12 + pick * 0.34, 0.34), ["fern", "leaf", "rose", "agave", "marigold"][i % 5])


# ------------------------------------------------------------------ the avenue

func _avenue() -> void:
	# In pieces, because no more than a dozen lamps can shine on any one thing.
	for i in 7:
		marking(Vector3(-120 + i * 12.0, 0, 0), 12.0, 8.0, "path")
	for i in 6:
		marking(Vector3(-39, 0, -30 + i * 12.0), 9.0, 12.0, "path")
		marking(Vector3(-28.75 + i * 11.5, 0, 29.5), 11.5, 9.0, "path")

	# Planes on both sides, and lamps and benches between them.
	for x in [-119.0, -109.0, -75.0, -64.0, -53.0]:
		for z in [-6.4, 6.4]:
			if x < -100.0 or z < 0.0:
				tree(x, 0, z, 8.5, 5.0, x)
	for x in [-114.0, -72.0]:
		_lantern(x, 0, 5.0, 180, x > -100.0)
		bench(x + 3.0, 0, 5.4, 180)
	for x in [-104.0, -58.0]:
		_lantern(x, 0, -5.0, 0, x < -100.0)
		bench(x - 3.0, 0, -5.4)
	# Beds in the middle, so that nobody looks down the length of it.
	for b: Array in [[-116.0, 1.2, "rose"], [-106.5, -1.4, "lavender"], [-71.0, 1.3, "marigold"], [-60.0, -1.3, "rose"], [-49.0, 0.6, "lavender"]]:
		planter(b[0], 0, b[1], 3.6, 90, b[2], 0.7)
	vehicle("pickup", Vector3(-111.4, 0, -2.2), 95.0, "green")
	vehicle("cart", Vector3(-65.4, 0, 2.7), 80.0, "wood")

	# The fountain.
	lathe(at(-90, -0.4, 0), [Vector2(9.4, 0.0), Vector2(9.4, 0.44)], 16, "paving")
	_ring(Vector3(-90, 0.04, 0), 4.0, 0.85, 0.5, 12, "pale")
	lathe(at(-90, 0, 0), [Vector2(3.8, 0.0), Vector2(3.8, 0.55)], 12, "lake")
	lathe(at(-90, 0.4, 0), [Vector2(1.1, 0.0), Vector2(0.8, 1.9)], 8, "concrete")
	lathe(at(-90, 2.3, 0), [Vector2(0.6, 0.0), Vector2(1.9, 0.5), Vector2(1.9, 0.7)], 12, "pale")
	lathe(at(-90, 3.0, 0), [Vector2(0.45, 0.0), Vector2(0.4, 1.1), Vector2(0.75, 1.5), Vector2(0.2, 1.9)], 8, "pale")
	for a in [45.0, 135.0, 225.0, 315.0]:
		var p := Vector3(-90, 0.04, 0) + Basis(Vector3.UP, deg_to_rad(a)) * Vector3(0, 0, 7.4)
		planter(p.x, 0.04, p.z, 3.0, a, "lavender", 0.6)
	# Round the palm house.
	for p: Array in [[-39.0, 24.0, 0, "rose"], [-39.4, -23.0, 0, "marigold"], [-35.0, 9.6, 90, "lavender"], [-43.6, -10.0, 90, "rose"], [-27.0, 30.0, 90, "marigold"], [-17.0, 27.6, 0, "rose"], [-4.0, 31.4, 0, "lavender"], [-24.0, -28.0, 0, "lavender"], [-7.0, -26.0, 0, "marigold"]]:
		planter(p[0], 0, p[1], 4.0, p[2], p[3], 0.65)
	for p: Array in [[-33.0, -19.0], [-33.0, 21.0], [-45.4, 0.0], [-14.0, 34.6], [-31.0, -33.0]]:
		_urn(p[0], 0, p[1])
	vehicle("cart", Vector3(-31.0, 0, 26.0), 40.0, "wood")
	vehicle("van", Vector3(-22.4, 0, -33.4), 82.0, "sky")
	for x in [-40.0, -10.0]:
		bench(x, 0, 36.0, 180, 2.4)
		_lantern(x + 6.0, 0, 35.0, 180, x < -20.0)
	# A lawn for croquet, with deckchairs, and hedges to lose the ball in.
	for h: Array in [[-94, -33, 6, 90], [-88, -38, 8, 0], [-78, -33, 6, 70], [-72, -40, 7, 10], [-96, -41, 5, 20]]:
		hedge(h[0], ground(h[0], h[1]) - 0.1, h[1], h[2], h[3], 1.35)
	for t: Array in [[-84, -32.6, 8.5], [-76, -42.4, 8.0], [-93, -38.4, 7.0]]:
		tree(t[0], ground(t[0], t[1]), t[1], t[2], t[2] * 0.6)
	for b: Array in [[-82, -36.6, 200], [-90, -35.0, 100]]:
		bench(b[0], ground(b[0], b[1]), b[1], b[2])
	_urn(-86.0, ground(-86, -42), -42.0, "rose")
	# Lawns between here and the next houses.
	for h: Array in [[-30, 40, 8, 12], [-18, 43, 7, 80], [-30, -42, 8, 100], [-44, -42, 7, 10], [-4, 44, 6, 0], [-52, 34, 6, 90], [-50, -34, 6, 60]]:
		hedge(h[0], ground(h[0], h[1]), h[1], h[2], h[3], 1.35, 0.8)
	for t: Array in [[-24, 41, 8.5], [-38, -44, 8.0], [-56, 38, 9.0], [-4, 38, 8.0], [-64, -36, 8.5]]:
		tree(t[0], ground(t[0], t[1]), t[1], t[2], t[2] * 0.6)


## A street lamp, brighter than most: grass and gravel give little of it back.
func _lantern(x: float, y: float, z: float, yaw := 0.0, shine := true) -> void:
	street_lamp(x, y, z, yaw, 5.2, false)
	if shine:
		light_up(at(x, y, z, yaw) * Vector3(0, 4.96, 1.15), 17.0, 0.0, 4.0, Color(1.0, 0.8, 0.55), Vector3(0.24, 0.1, 0.52))


## A lamp under a glass roof, on a rod from `top`.
func _hung(x: float, y: float, z: float, top: float, reach: float, bright: float, color := Color(1.0, 0.86, 0.62), by_day := 0.0) -> void:
	detail(at(x, (y + top) * 0.5, z), Vector3(0.05, top - y, 0.05), "black")
	detail(at(x, y + 0.2, z), Vector3(0.5, 0.1, 0.5), "dark")
	light_up(Vector3(x, y, z), reach, by_day, bright, color, Vector3(0.3, 0.24, 0.3))


## A strip light under a beam that goes from wall to wall below a roof, along X from
## `x0` to `x1`.
func _tied(x0: float, x1: float, y: float, z: float, reach := 0.0, by_day := 0.4) -> void:
	overhead = true
	for x: float in ([(x0 + x1) * 0.5] if x1 - x0 < 12.0 else [lerpf(x0, x1, 0.3), lerpf(x0, x1, 0.7)]):
		strip_light(x, y, z, true, reach, by_day, 1.2)
		reach = 0.0
	hollow(TIN, func() -> void: fill(x0, x1, y, y + 0.2, z - 0.1, z + 0.1, "dark"))
	overhead = false


## Blocks in a ring with nothing in the middle: a basin or a bed.
func _ring(middle: Vector3, r: float, high: float, thick: float, sides: int, color: String) -> void:
	var wide := 2.0 * (r + thick * 0.5) * tan(PI / sides) + 0.02
	for i in sides:
		var turn := TAU * i / sides
		block(Transform3D(Basis(Vector3.UP, turn), middle + Vector3(sin(turn), 0, cos(turn)) * r + Vector3.UP * (high - 0.3) * 0.5), Vector3(wide, high + 0.3, thick), color)


## A great stone vase with something in it.
func _urn(x: float, y: float, z: float, plant := "agave") -> void:
	block(at(x, y + 0.3, z), Vector3(1.1, 1.0, 1.1), "pale")
	lathe(at(x, y + 0.8, z), [Vector2(0.28, 0.0), Vector2(0.62, 0.55), Vector2(0.66, 0.7)], 8, "concrete")
	hollow(LEAVES, func() -> void: lathe(at(x, y + 1.5, z), [Vector2(0.5, 0.0), Vector2(0.62, 0.3), Vector2(0.15, 0.95)], 6, plant))


# ------------------------------------------------------------------ the palm house

func _palm_house() -> void:
	tint = Color(0.42, 0.72, 0.6, 0.26)
	frame = "green"
	slab(-30.2, 0, -20.2, 0, FLOOR, "flags", 1.1)
	slab(-30.2, 0, 0, 20.2, FLOOR, "flags", 1.1, [[-13.0, -5.4, 11.6, 14.0]])
	var tiers := [[0.9, 4.15], [4.3, 7.45]]
	_glazed(false, -30, -20, 20, FLOOR, tiers, [[0, 5.0, 0.0, 3.2], [-13.5, 2.4, 0.0, 2.6], [15, 2.4, WALK - FLOOR, WALK - FLOOR + 2.5]])
	_glazed(true, 20, -30, 30, FLOOR, tiers, [[-20, 2.6, 0.0, 2.6], [8, 3.2, 0.0, 2.8], [12, 2.4, WALK - FLOOR, WALK - FLOOR + 2.5]])
	for z in [-20.0, 20.0]:
		fill(-30.3, -29.7, FLOOR, 7.75, z - 0.3, z + 0.3, frame)
	# Steps up to the doors are not needed: the floor is a step above the path.
	# The lower roof, the lantern on columns, and the roof over that.
	var low := FLOOR + 7.6
	const HIGH := 10.6
	_roof(Vector3(-30, low, 20), Vector3(30, low, 20), Vector3(-20, HIGH, 10), Vector3(20, HIGH, 10), 12)
	_roof(Vector3(-30, low, -20), Vector3(-30, low, 20), Vector3(-20, HIGH, -10), Vector3(-20, HIGH, 10), 8)
	overhead = true
	_glazed_band(HIGH + 0.1, HIGH + 1.9)
	overhead = false
	const EAVES := HIGH + 2.05
	_roof(Vector3(-20, EAVES, 10), Vector3(20, EAVES, 10), Vector3(-10, 15.8, 0), Vector3(10, 15.8, 0), 8)
	_roof(Vector3(-20, EAVES, -10), Vector3(-20, EAVES, 10), Vector3(-10, 15.8, -0.2), Vector3(-10, 15.8, 0.2), 4)
	for p: Vector2 in [Vector2(-20, 10), Vector2(-20, -10), Vector2(-10, 10), Vector2(0, 10), Vector2(10, 10)]:
		post(p.x, FLOOR, p.y, HIGH - FLOOR, 0.44, frame, SHED)
		lathe(at(p.x, FLOOR, p.y), [Vector2(0.42, 0.0), Vector2(0.42, 0.5)], 8, "dark")
	_hung(-20.6, 6.6, 14.6, 9.0, 20.0, 7.0)
	_hung(-10.0, 6.6, -14.6, 9.1, 20.0, 7.0)
	tint = GlassPane.CLEAR


## The upright glass between the two roofs of the palm house.
func _glazed_band(y0: float, y1: float) -> void:
	for i in 8:
		var x := -17.5 + i * 5.0
		pane(at(x, (y0 + y1) * 0.5, 10), Vector3(4.86, y1 - y0, 0.03))
		_bar(Vector3(x + 2.5, y0, 10), Vector3(x + 2.5, y1, 10))
	for i in 4:
		var z := -7.5 + i * 5.0
		pane(at(-20, (y0 + y1) * 0.5, z, 90), Vector3(4.86, y1 - y0, 0.03))
		_bar(Vector3(-20, y0, z + 2.5), Vector3(-20, y1, z + 2.5))
	_bar(Vector3(-20, y1 + 0.08, 10), Vector3(20, y1 + 0.08, 10), 0.24)
	_bar(Vector3(-20, y1 + 0.08, -10), Vector3(-20, y1 + 0.08, 10), 0.24)


func _canopy_walk() -> void:
	var under := WALK - 0.2
	hollow(PARTITION, func() -> void:
		fill(-29.6, 0, under, WALK, 17.2, 19.6, "dark")
		fill(0, 29.6, under, WALK, 17.2, 19.6, "dark")
		fill(-29.6, -27.2, under, WALK, -17.2, 17.2, "dark")
		# Over to the tree.
		fill(-27.2, -6.2, under, WALK, -1.1, 1.1, "dark"))
	rail_x(17.14, -27.2, 0, WALK, "plank", [[-23.7, 2.2]])
	rail_x(17.14, 0, 27.2, WALK, "plank", [[20, Ladder.WIDTH + 0.3]])
	rail_z(-27.14, -17.2, 17.2, WALK, "plank", [[0, 2.2]])
	rail_x(19.54, -29.6, 0, WALK, "plank")
	rail_x(19.54, 0, 29.6, WALK, "plank", [[12, 2.4]])
	rail_z(-29.54, -19.6, 19.6, WALK, "plank", [[15, 2.4]])
	for z in [-1.16, 1.16]:
		rail_x(z, -27.2, -6.08, WALK, "plank")
	for p: Vector2 in [Vector2(-27.4, -9), Vector2(-27.4, 9), Vector2(-18, 17.6), Vector2(-9, 17.6), Vector2(0, 17.6), Vector2(9, 17.6), Vector2(16.5, 17.6), Vector2(-15.5, 0)]:
		post(p.x, FLOOR, p.y, under - FLOOR, 0.24, "dark")
	# Up to it: stairs in one corner, a ladder in the next.
	flight(Vector3(-15, FLOOR, 15.9), Vector3(-22.5, WALK, 15.9), 2.0, "steel", "plank")
	fill(-24.9, -22.5, under, WALK, 14.78, 17.2, "steel")
	rail_z(-24.84, 14.78, 17.08, WALK, "plank")
	rail_x(14.84, -24.78, -22.5, WALK, "plank")
	post(-24.6, FLOOR, 15.1, under - FLOOR, 0.2, "dark")
	ladder(Vector3(20, FLOOR, 17.16), WALK, Vector3(0, 0, -1), "steel")
	crate(-28.6, WALK, 5.0, 0.9, 0.9, 5)
	crate(10.0, WALK, 18.9, 0.8, 0.8, 12, "plank")

	# Out over the avenue to the butterfly house, and to the visitors' centre.
	hollow(PARTITION, func() -> void:
		fill(-56.4, -29.6, under, WALK, 13.8, 16.2, "dark")
		fill(-13.2, -10.8, under, WALK, -52, -19.6, "dark"))
	for z in [13.74, 16.26]:
		rail_x(z, -55.8, -30.2, WALK, "plank")
	for x in [-13.26, -10.74]:
		rail_z(x, -52, -20.2, WALK, "plank")
	for x in [-35.0, -44.0, -52.0]:
		for z in [14.2, 15.8]:
			post(x, 0, z, under, 0.22, "dark")
	for z in [-24.5, -34.0, -43.5]:
		for x in [-12.8, -11.2]:
			post(x, 0, z, under, 0.22, "dark")


## The tree is older than the garden. A deck goes round it on the level of the walk,
## and another sits in its crown.
func _tree() -> void:
	once(func() -> void:
		lathe(at(0, FLOOR, 0), [Vector2(2.7, -0.2), Vector2(1.5, 1.5)], 10, "bark")
		lathe(at(0, FLOOR, 0, 18), [Vector2(1.45, 0.0), Vector2(1.15, 6.0), Vector2(0.85, 11.0)], 10, "bark")
		_ring(Vector3(0, FLOOR, 0), 3.8, 0.9, 0.5, 10, "concrete")
		lathe(at(0, FLOOR, 0), [Vector2(3.6, 0.0), Vector2(3.6, 0.6)], 10, "dirt")
		hollow(PARTITION, func() -> void:
			slab(-6.2, 6.2, -6.2, 6.2, WALK, "dark", 0.2, [[-1.3, 1.3, -1.3, 1.3]])
			slab(-4.2, 4.2, -4.2, 4.2, CROWN, "dark", 0.2, [[-1.05, 1.05, -1.05, 1.05]])))
	rail_z(-6.14, -6.2, 6.2, WALK, "plank", [[0, 2.2]])
	rail_x(6.14, -6.08, 6.08, WALK, "plank", [[2.4, Ladder.WIDTH + 0.3]])
	rail_z(-4.14, -4.2, 4.2, CROWN, "plank", [[2.4, Ladder.WIDTH + 0.3]])
	rail_x(4.14, -4.08, 4.08, CROWN, "plank")
	ladder(Vector3(2.4, FLOOR, 6.24), WALK, Vector3(0, 0, 1), "steel")
	ladder(Vector3(-4.24, WALK, 2.4), CROWN, Vector3(-1, 0, 0), "steel")
	for z in [-5.7, 5.7]:
		post(-5.7, FLOOR, z, WALK - 0.2 - FLOOR, 0.24, "dark")
	overhead = true
	# Boughs, and the leaves on them.
	for b: Array in [[6.6, Vector3(-1.6, 8.7, 6.8)], [6.4, Vector3(-3.4, 8.7, -6.8)], [10.4, Vector3(-6.6, 12.0, -1.6)]]:
		var from := Vector3(0, b[0], 0)
		var half := from.distance_to(b[1]) * 0.5
		lathe(between(from, b[1]), [Vector2(0.4, -half), Vector2(0.16, half)], 6, "bark")
	hollow(LEAVES, func() -> void:
		for c: Array in [[-1.6, 8.5, 7.2, 2.5, 2.2], [-3.6, 8.5, -7.4, 2.7, 2.4], [-6.8, 11.5, -1.8, 2.6, 2.2], [-2.6, 11.8, 2.6, 3.4, 2.9]]:
			lathe(at(c[0], c[1], c[2], c[0] * 31.0), [Vector2(c[3] * 0.6, 0.0), Vector2(c[3], c[4] * 0.36), Vector2(c[3] * 0.72, c[4] * 0.76), Vector2(c[3] * 0.2, c[4])], 8, "leaf")
		once(func() -> void: lathe(at(0, 12.2, 0), [Vector2(1.6, 0.0), Vector2(3.0, 1.0), Vector2(1.6, 2.4), Vector2(0.4, 2.9)], 8, "fern")))
	overhead = false
	sandbags(0.9, CROWN, 3.5, 2.2, 0, 0.9)
	crate(-5.4, WALK, -4.6, 0.8, 0.8, 8)


func _palm_beds() -> void:
	# [x0, x1, z0, z1, what grows there]: thick walls with earth in them.
	for b: Array in [[-24.5, -17.0, 3.0, 8.6, "fern"], [-24.5, -17.0, -8.6, -3.4, "leaf"], [-13.6, -8.0, 3.2, 8.8, "marigold"], [-13.6, -7.4, -8.6, -3.2, "fern"],
			[-17.0, -11.6, -15.2, -11.4, "rose"], [-29.4, -27.9, -10.6, -3.4, "fern"], [-3.4, 3.4, 12.4, 15.4, "leaf"]]:
		fill(b[0], b[1], FLOOR, FLOOR + 0.9, b[2], b[3], "concrete")
		detail(at((b[0] + b[1]) * 0.5, FLOOR + 0.92, (b[2] + b[3]) * 0.5), Vector3(b[1] - b[0] - 0.5, 0.06, b[3] - b[2] - 0.5), "dirt")
		var many := maxi(roundi((b[1] - b[0]) / 2.2), 1)
		for i in many:
			var x: float = lerpf(b[0] + 0.9, b[1] - 0.9, (i + 0.5) / many)
			var z: float = lerpf(b[2] + 0.8, b[3] - 0.8, fposmod(i * 0.618 + b[0] * 0.3, 1.0))
			if i % 2 == 0 and b[3] - b[2] > 3.6:
				palm(x, FLOOR + 0.9, z, 4.6 + fposmod(x * 0.7, 1.6), x * 50.0)
			bush(x + 0.7, FLOOR + 0.9, z - 0.3, 1.5, b[4])
	bench(-15.3, FLOOR, 2.3, 0, 2.4)
	bench(-20.8, FLOOR, -2.4, 180, 2.4)
	_urn(-26.0, FLOOR, 12.6)
	_urn(-25.6, FLOOR, -17.6)
	crates(-19.0, FLOOR, 18.4, 0, false)
	stall(-25.4, FLOOR, -12.4, 90, "yellow", 2.6)


# ------------------------------------------------------------------ below

func _boiler_room() -> void:
	var y := BOILERS
	var roof := -0.95
	once(func() -> void: slab(-16.4, 16.4, -14.4, 14.4, y, "slate", 0.4))
	wall_z(-16.2, -14.4, 14.4, y, roof, "wall", [door(-11.4, 2.6, 2.8), door(9.0, 2.6, 2.8)], 0.4)
	wall_x(14.2, -16, 16, y, roof, "wall", [], 0.4)
	flight(Vector3(-5.4, y, 12.8), Vector3(-13, FLOOR, 12.8), 2.4, "steel", "yellow", [-1])
	guard([-13.0, -5.4, 11.6, 14.0], FLOOR, "plank", ["x0"])
	for p: Vector2 in [Vector2(-10, 6), Vector2(-10, -6), Vector2(0, 6)]:
		column(p.x, p.y, y, roof, 0.7, "concrete")
	# Three boilers, two of them on this side, and what feeds them.
	once(func() -> void: lying_tank(0, y, 0, 1.15, 5.0, 0, "red", 0.3))
	lying_tank(-5.4, y, 0, 1.15, 5.0, 0, "red", 0.3)
	for x in [-5.4, 0.0]:
		pipe(Vector3(x, y + 2.7, 1.2), Vector3(x, roof - 0.25, 1.2), 0.18, "yellow")
	pipe(Vector3(-15.4, roof - 0.3, 1.2), Vector3(15.4, roof - 0.3, 1.2), 0.2, "yellow")
	pipe(Vector3(-15.4, roof - 0.7, -8.8), Vector3(3.0, roof - 0.7, -8.8), 0.16, "red")
	machine(-13.8, y, -1.2, 1.6, 1.7, 3.0, 0, "green")
	machine(-3.6, y, -12.8, 3.2, 1.5, 1.4, 0, "teal")
	lockers(-9.4, y, -13.6, 2.4, 0, "steel")
	partition_z(-8.0, 6.35, 11.4, y, roof, "olive")
	crates(-12.6, y, 5.0, 90)
	drums(2.4, y, 10.6, 30, ["navy", "red", "navy"])
	# Coke for the stoves, against boards.
	fill(-15.9, -13.4, y, y + 1.1, -9.3, -6.3, "black")
	boards(Vector3(-13.3, y, -9.4), Vector3(-13.3, y, -6.2), 1.2)
	for p: Vector2 in [Vector2(-12, 9), Vector2(-10.6, -9.4), Vector2(-2.6, 4.6)]:
		strip_light(p.x, roof, p.y, true, 0.0 if p.x > -5.0 else 17.0, 1.5, 1.5)

	# To the cellar of the cafe, along z = -11.4.
	fill(-56.0, -16.4, y - 0.4, y, -13.1, -9.7, "slate")
	for z in [-12.9, -9.9]:
		fill(-64.0, -16.4, y - 0.4, FLOOR - 0.6, z - 0.2, z + 0.2, "wall")
	overhead = true
	fill(-55.4, -16.4, y + 2.8, y + 3.2, -12.7, -10.1, "wall")
	fill(-55.8, -55.4, y + 2.8, FLOOR - 0.6, -12.7, -10.1, "wall")
	overhead = false
	fill(-64.0, -63.6, y - 0.4, FLOOR - 0.6, -12.7, -10.1, "wall")
	flight(Vector3(-56.0, y, -11.4), Vector3(-63.6, FLOOR, -11.4), 2.6, "steel", "steel", [])
	pipe(Vector3(-55.0, y + 2.45, -12.4), Vector3(-16.6, y + 2.45, -12.4), 0.15, "yellow")
	for x in [-20.0, -27.0, -36.0, -45.0, -53.0]:
		strip_light(x, y + 2.8, -11.4, true, 14.0 if x == -27.0 or x == -45.0 else 0.0, 1.0, 1.1)
	crate(-29.0, y, -10.7, 1.0, 1.0, 6)
	crate(-43.0, y, -12.2, 0.9, 0.9, -8, "plank")

	# To the gully in the fernery: west out of the house, then north.
	fill(-33.6, -16.4, y - 0.4, y, 7.3, 10.7, "slate")
	fill(-34.0, -33.6, y - 0.4, -0.25, 7.7, 49.9, "wall")
	fill(-33.6, -16.4, y - 0.4, y + 3.2, 7.3, 7.7, "wall")
	fill(-31.0, -16.4, y - 0.4, y + 3.2, 10.3, 10.7, "wall")
	fill(-34.0, -33.6, y - 0.4, y + 3.2, 7.3, 7.7, "wall")
	fill(-31.0, -30.6, y - 0.4, -0.25, 10.7, 49.9, "wall")
	fill(-33.6, -31.0, y - 0.4, y, 10.7, 32.0, "slate")
	ramp(Vector3(-32.3, y, 32.0), Vector3(-32.3, GULLY, 41.0), 2.6, "slate", 0.4)
	fill(-33.6, -31.0, GULLY - 0.4, GULLY, 41.0, 50.0, "slate")
	overhead = true
	fill(-33.6, -16.4, y + 2.8, y + 3.2, 7.7, 10.3, "wall")
	fill(-33.6, -31.0, -0.6, -0.25, 10.3, 49.9, "wall")
	fill(-33.6, -31.0, y + 3.2, -0.6, 10.3, 10.7, "wall")
	overhead = false
	for p: Vector2 in [Vector2(-25, 9), Vector2(-32.3, 9)]:
		strip_light(p.x, y + 2.8, p.y, true, 12.0 if p.x > -30.0 else 0.0, 0.9, 1.1)
	for z in [15.0, 21.0, 32.0, 43.0]:
		strip_light(-32.3, -0.6, z, false, 14.0 if z == 21.0 or z == 43.0 else 0.0, 1.0, 1.1)
	pipe(Vector3(-33.3, -0.8, 11.0), Vector3(-33.3, -0.8, 49.0), 0.12, "yellow")
	crate(-31.6, y, 18.0, 0.9, 0.9, 5)
	drum(-33.1, y, 27.0, "green")


# ------------------------------------------------------------------ the butterfly house

## Eight sides, 22 m across, with a gallery the bridge from the palm house comes in on.
func _butterfly_house() -> void:
	const R := 11.0
	const SIDE := R * 0.41421 # half of one side
	frame = "teal"
	tint = Color(0.5, 0.75, 0.95, 0.24)
	var y := 0.12
	var c := DOME
	lathe(at(c.x, -0.5, c.y), [Vector2(R + 0.2, 0.0), Vector2(R + 0.2, 0.5 + y)], 8, "paving")
	var tiers := [[0.9, 4.1], [4.25, 7.1]]
	_glazed(false, c.x + R, c.y - SIDE, c.y + SIDE, y, tiers, [[20.4, 2.4, 0.0, 2.6], [15, 2.4, WALK - y, WALK - y + 2.45]], 9.2)
	_glazed(false, c.x - R, c.y - SIDE, c.y + SIDE, y, tiers, [[18, 2.8, 0.0, 2.6]], 9.2)
	_glazed(true, c.y - R, c.x - SIDE, c.x + SIDE, y, tiers, [[c.x, 3.2, 0.0, 2.6]], 9.2)
	_glazed(true, c.y + R, c.x - SIDE, c.x + SIDE, y, tiers, [[c.x, 2.4, 0.0, 2.6]], 9.2)
	var corner := func(i: int, r: float, high: float) -> Vector3:
		var turn := TAU * (i + 0.5) / 8.0
		return Vector3(c.x + sin(turn) * r / cos(PI / 8.0), high, c.y + cos(turn) * r / cos(PI / 8.0))
	for i in 8:
		var a: Vector3 = corner.call(i, R, y)
		var b: Vector3 = corner.call(i + 1, R, y)
		block(at(a.x, y + 3.55, a.z, 22.5 + 45.0 * i), Vector3(0.3, 7.5, 0.3), frame)
		if i % 2 == 0: # a side that does not run along X or Z
			var middle := (a + b) * 0.5
			var place := Transform3D(Basis(Vector3.UP, TAU * (i + 1) / 8.0), middle)
			block(place * at(0, 0.45, 0), Vector3(SIDE * 2.0, 0.9, 0.4), "pale")
			for t: Array in tiers:
				pane(place * at(0, (t[0] + t[1]) * 0.5, 0), Vector3(SIDE * 2.0 - 0.2, t[1] - t[0], 0.03))
				hollow(PARTITION, func() -> void: block(place * at(0, t[1] + 0.075, 0), Vector3(SIDE * 2.0, 0.15, 0.24), frame))
	var rings := [[R, y + 7.3], [8.4, y + 9.9], [4.6, y + 11.7], [0.9, y + 12.5]]
	for k in 3:
		for i in 8:
			_roof(corner.call(i, rings[k][0], rings[k][1]), corner.call(i + 1, rings[k][0], rings[k][1]), corner.call(i, rings[k + 1][0], rings[k + 1][1]), corner.call(i + 1, rings[k + 1][0], rings[k + 1][1]), 1)
	overhead = true
	lathe(at(c.x, y + 12.45, c.y), [Vector2(1.1, 0.0), Vector2(1.1, 0.2), Vector2(0.1, 1.1)], 8, frame)
	overhead = false
	tint = GlassPane.CLEAR

	# The gallery, and the stairs from it.
	hollow(PARTITION, func() -> void: fill(-61.5, -56.2, WALK - 0.2, WALK, 13.7, 22.3, "dark"))
	rail_z(-61.44, 15.95, 22.3, WALK, "plank")
	rail_x(22.24, -61.5, -56.3, WALK, "plank")
	rail_x(13.76, -61.5, -56.3, WALK, "plank")
	rail_z(-56.36, 16.3, 22.3, WALK, "plank")
	flight(Vector3(-69.0, y, 14.8), Vector3(-61.5, WALK, 14.8), 2.0, "steel", "plank")
	for p: Vector2 in [Vector2(-61.2, 22.0), Vector2(-61.2, 16.4)]:
		post(p.x, y, p.y, WALK - 0.2 - y, 0.22, "dark")
	crate(-57.4, WALK, 21.3, 0.9, 0.9, 6)

	# Flowers for them to sit on, a pond, and cages of net.
	_ring(Vector3(-68.0, y, 21.0), 2.3, 0.85, 0.4, 8, "concrete")
	lathe(at(-68.0, y, 21.0), [Vector2(2.2, 0.0), Vector2(2.2, 0.6)], 8, "lake")
	lathe(at(-68.0, y + 0.5, 21.0), [Vector2(0.6, 0.0), Vector2(0.4, 1.4)], 6, "rock")
	for p: Array in [[-74.6, 13.4, 45, "rose"], [-74.4, 23.2, 135, "marigold"], [-61.6, 26.0, 40, "lavender"], [-72.0, 26.2, 0, "marigold"], [-60.0, 11.4, 135, "rose"]]:
		planter(p[0], y, p[1], 2.8, p[2], p[3], 1.0)
	palm(-73.0, y, 19.6, 6.2, 30)
	palm(-64.4, y, 24.2, 5.8, 200)
	table(-58.6, y, 16.8, 2.2, 90)
	wall_lamp(-61.6, WALK - 0.5, 19.0, 270, 15.0, 3.0)


# ------------------------------------------------------------------ the cafe

## Sheet metal and large windows, with tables on the roof and before the fountain.
func _cafe() -> void:
	var y := FLOOR
	var top := y + 3.8
	slab(-78, -55, -24, -8, y, "tiles", 0.7, [[-63.6, -56.0, -12.7, -10.1]])
	tint = GlassPane.GREY
	hollow(SHED, func() -> void:
		storey(-78, -55, -24, -8, y, 3.6, "red", {
			"w": [door(-13.0, 2.6, 2.6), win(-19.0, 4.4, 2.7, 0.9)],
			"e": [door(-20.6, 2.0)],
			"n": [door(-73.4, 2.4, 2.6), win(-68.4, 3.6, 2.7, 0.9)],
			"s": [win(-73.0, 3.8, 2.6, 1.0), door(-66.4, 1.8), win(-60.4, 3.0, 2.6, 1.0)],
		}, 0.24, "black"))
	tint = GlassPane.CLEAR
	hollow(PARTITION, func() -> void: slab(-78.3, -54.7, -24.3, -7.7, top, "steel", 0.24))
	# Kitchen behind, with the stairs down to the tunnel.
	partition_z(-65.0, -23.76, -8.24, y, y + 3.56, "yellow", [door(-15.0), door(-20.8)])
	guard([-63.6, -56.0, -12.7, -10.1], y, "plank", ["x0"])
	counter(-68.2, y, -17.6, 6.6, 90)
	_pots(-68.2, y + 0.95, -17.6, 5.0, 90)
	machine(-61.6, y, -23.0, 3.4, 1.0, 1.0, 0, "steel")
	machine(-57.6, y, -23.1, 1.6, 1.9, 0.9, 0, "dark")
	counter(-60.0, y, -16.6, 4.0, 0, "steel")
	rack(-63.2, y, -8.9, 2.6, 180, 2.3, 0.7, "black", 3)
	for p: Array in [[-75.6, -11.0, 20], [-72.4, -15.2, 0], [-75.4, -20.6, 80], [-71.4, -20.4, 10]]:
		table(p[0], y, p[1], 1.5, p[2])
	for p: Vector2 in [Vector2(-72, -16), Vector2(-60, -18)]:
		strip_light(p.x, y + 3.56, p.y, true, 15.0 if p.x < -70.0 else 0.0, 0.5, 1.4)

	# The roof.
	parapet(-78.3, -54.7, -24.3, -7.7, top, "plank", {"e": [[-20.6, 2.2]]}, 1.0, 0.12)
	flight(Vector3(-53.5, 0, -11.0), Vector3(-53.5, top, -18.4), 2.0, "steel", "steel")
	fill(-54.7, -52.4, top - 0.2, top, -22.0, -18.4, "steel")
	rail_z(-52.46, -22.0, -18.4, top, "steel")
	rail_x(-21.94, -54.7, -52.52, top, "steel")
	post(-52.8, 0, -21.6, top - 0.2, 0.2, "steel")
	for p: Array in [[-74.6, -11.6, "yellow"], [-69.0, -19.6, "orange"], [-61.4, -12.4, "yellow"]]:
		_parasol(p[0], top, p[1], p[2])
	counter(-59.6, top, -19.2, 4.0, 90, "wood", 1.05)
	planter(-72.0, top, -22.0, 4.0, 0, "lavender", 0.5)

	# The terrace, down to the fountain.
	marking(Vector3(-84, 0, -16.5), 11.6, 15.0, "paving")
	for p: Array in [[-81.4, -11.4, "red"], [-86.4, -14.6, "yellow"], [-81.6, -19.4, "yellow"], [-87.0, -21.0, "red"]]:
		_parasol(p[0], 0, p[1], p[2])
	planter(-90.4, 0, -14.0, 4.0, 90, "marigold", 0.6)
	planter(-90.4, 0, -20.0, 4.0, 90, "rose", 0.6)
	planter(-84.6, 0, -24.6, 5.0, 0, "hedge", 0.8)
	vehicle("van", Vector3(-93.6, 0, -12.6), 28.0, "yellow")
	skip(-70.0, 0, -26.4, 0, "green")
	crates(-60.0, 0, -25.8, 10)
	bush(-52.0, 0, -26.0, 1.8)


## A table under a parasol, with something to sit on.
func _parasol(x: float, y: float, z: float, color: String) -> void:
	hollow(0.03, func() -> void: lathe(at(x, y, z), [Vector2(0.25, 0.0), Vector2(0.18, 0.72)], 6, "timber"))
	hollow(0.0, func() -> void: lathe(at(x, y + 0.72, z), [Vector2(0.75, 0.0), Vector2(0.75, 0.08)], 10, "plank"))
	post(x, y + 0.8, z, 1.9, 0.07, "steel")
	overhead = true
	hollow(0.002, func() -> void: lathe(at(x, y + 2.3, z), [Vector2(1.7, 0.0), Vector2(1.7, 0.05), Vector2(0.06, 0.6)], 8, color))
	overhead = false
	for a in [30.0, 170.0, 290.0]:
		var p: Vector3 = at(x, y, z, a) * Vector3(0, 0.2, 1.25)
		crate(p.x, y, p.z, 0.42, 0.4, a, "wood")


# ------------------------------------------------------------------ the rose garden

func _rose_garden() -> void:
	# A sunk square of beds with a pergola on two sides of it.
	marking(Vector3(-116, 0, 25), 34.0, 3.4, "path")
	marking(Vector3(-116, 0, 25), 3.4, 30.0, "path")
	_ring(Vector3(-116, 0, 25), 2.0, 0.85, 0.4, 8, "pale")
	lathe(at(-116, 0, 25), [Vector2(1.9, 0.0), Vector2(1.9, 0.6)], 8, "dirt")
	lathe(at(-116, 0.5, 25), [Vector2(0.5, 0.0), Vector2(0.5, 1.2), Vector2(0.75, 1.4), Vector2(0.75, 1.55)], 8, "pale")
	hollow(LEAVES, func() -> void: lathe(at(-116, 2.05, 25), [Vector2(0.5, 0.0), Vector2(0.9, 0.7), Vector2(0.3, 1.5)], 8, "rose"))
	var kinds := ["rose", "marigold", "lavender", "rose"]
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := -1.0 if i < 2 else 1.0
		for k in 2:
			var x := -116.0 + sx * 8.4
			var z := 25.0 + sz * (5.4 + k * 4.4)
			hollow(LEAVES, func() -> void: block(at(x, 0.45, z), Vector3(8.0 - k * 2.0, 1.1, 1.3), kinds[(i + k) % 4]))
			detail(at(x, 0.05, z), Vector3(8.4 - k * 2.0, 0.12, 1.8), "dirt")
	for z in [13.4, 36.6]:
		_pergola(-128.0, -104.0, z)
	for p: Array in [[-131.6, 20.0], [-131.6, 30.0], [-100.6, 19.4], [-100.6, 30.6]]:
		_urn(p[0], 0, p[1], "rose")
	for z in [21.0, 29.0]:
		bench(-100.4, 0, z + 4.0, 270)
		bench(-131.6, 0, z + 4.0, 90)
	hedge(-131.8, 0, 12.0, 6.0, 90, 1.6)
	hedge(-131.8, 0, 38.6, 6.0, 90, 1.6)
	hedge(-99.0, 0, 38.0, 7.0, 90, 1.6)
	hedge(-99.0, 0, 13.0, 6.0, 90, 1.6)
	hedge(-108, 0, 39.3, 12.0, 0, 1.5)
	vehicle("cart", Vector3(-122.2, 0, 27.4), 250.0, "wood")
	# The lawn between it and the butterfly house.
	for h: Array in [[-90, 18, 9, 0], [-85, 27, 8, 90], [-92, 32, 7, 20]]:
		hedge(h[0], ground(h[0], h[1]), h[1], h[2], h[3], 1.4)
	tree(-88, ground(-88, 23), 23, 9.0, 6.0)
	tree(-95, ground(-95, 38), 38, 8.0, 5.4)
	bench(-86, ground(-86, 14), 14, 0)


## Posts in two rows with beams across and roses over them, along X at `z`.
func _pergola(x0: float, x1: float, z: float) -> void:
	var n := roundi((x1 - x0) / 4.0)
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		for s in [-1.5, 1.5]:
			block(at(x, 1.15, z + s), Vector3(0.2, 2.7, 0.2), "timber")
		overhead = true
		block(at(x, 2.68, z), Vector3(0.14, 0.2, 4.0), "timber")
		overhead = false
	overhead = true
	for s in [-1.5, 1.5]:
		block(at((x0 + x1) * 0.5, 2.55, z + s), Vector3(x1 - x0 + 0.8, 0.16, 0.12), "plank")
	for i in n:
		if i % 3 == 2:
			continue
		var x := lerpf(x0, x1, (i + 0.5) / n)
		hollow(LEAVES, func() -> void: block(at(x, 2.95, z, 4.0 * (i % 3)), Vector3(3.4, 0.4, 3.2), ["leaf", "rose", "fern"][i % 3]))
	overhead = false
	# Some of it hangs down the sides.
	for i in n:
		if i % 2 == 0:
			var x := lerpf(x0, x1, (i + 0.5) / n)
			var s := 1.5 if i % 4 == 0 else -1.5
			hollow(LEAVES, func() -> void: block(at(x, 0.9, z + s), Vector3(3.6, 1.9, 0.36), "leaf"))
	bench(x0 + 6.0, 0, z, 0)


# ------------------------------------------------------------------ the orangery

## The only house here with walls, thick ones, and a gallery over one end.
func _orangery() -> void:
	var y := FLOOR
	slab(-134, -102, -38, -23, y, "tiles", 0.6)
	var tall := func(x: float) -> Array: return win(x, 2.6, 4.3, 0.95)
	tint = GlassPane.AMBER
	storey(-134, -102, -38, -23, y, 5.2, "pale", {
		"w": [door(-33.6, 2.2, 2.5), win(-27.4, 3.0, 2.5, 1.0)],
		"e": [door(-30.5, 3.0, 3.0)],
		"n": [tall.call(-122.0), door(-118.0, 2.6, 3.2), tall.call(-114.0), tall.call(-109.8), tall.call(-105.6)],
		"s": [tall.call(-117.8), door(-113.6, 2.2, 2.6), tall.call(-109.4), tall.call(-105.4)],
	}, 0.5)
	tint = GlassPane.CLEAR
	gable(-134, -102, -38, -23, y + 5.2, 2.6, true, "navy", "pale", 0.18, 0.7)
	for x in [-124.0, -120.0, -116.0, -112.0, -107.7, -103.4]:
		fill(x - 0.45, x + 0.45, -0.4, y + 5.1, -23.0, -22.7, "concrete")
	# The gallery, with the stairs up to it.
	hollow(PARTITION, func() -> void: fill(-133.5, -125.4, y + 2.75, y + 2.95, -37.5, -23.5, "dark"))
	flight(Vector3(-120.2, y, -36.4), Vector3(-125.4, y + 2.95, -36.4), 1.9, "steel", "plank", [1, -1])
	rail_z(-125.46, -35.36, -23.5, y + 2.95, "plank")
	for z in [-33.6, -24.2]:
		post(-125.7, y, z, 2.75, 0.24, "dark")
	lockers(-133.1, y + 2.95, -29.0, 3.0, 90, "red", 1.9)
	table(-129.4, y + 2.95, -26.0, 2.4)
	crate(-126.4, y + 2.95, -32.6, 0.9, 0.9, 10)
	counter(-130.4, y, -28.6, 3.4, 90)
	rack(-128.0, y, -24.2, 3.6, 180, 2.3, 0.8, "teal", 3)
	# Orange trees in boxes of boards.
	for p: Vector2 in [Vector2(-118.4, -28.2), Vector2(-114.0, -32.6), Vector2(-110.0, -27.6), Vector2(-109.6, -34.2), Vector2(-105.4, -32.0), Vector2(-105.8, -26.2), Vector2(-121.0, -32.0)]:
		_orange_tree(p.x, y, p.y)
	bench(-114.0, y, -28.8, 0)
	strip_light(-129.4, y + 2.75, -30.0)
	for x in [-124.0, -112.0]:
		overhead = true
		hollow(TIN, func() -> void: fill(x - 0.12, x + 0.12, y + 4.9, y + 5.15, -37.5, -23.5, "dark"))
		overhead = false
	_hung(-114.0, 4.0, -30.4, y + 5.6, 18.0, 2.6, Color(1.0, 0.84, 0.6), 0.5)
	# Before it: a lawn with the same trees put out for the summer.
	for p: Vector2 in [Vector2(-128, -17), Vector2(-122, -12.4), Vector2(-116, -17), Vector2(-110, -12.4), Vector2(-104, -17)]:
		_orange_tree(p.x, 0, p.y)
	for x in [-125.0, -113.0, -101.6]:
		hedge(x, 0, -13.6, 5.0, 90, 1.2)
	hedge(-119, 0, -20.4, 5.0, 0, 1.1)
	bush(-139, ground(-139, -39), -39, 2.0)
	planter(-98.6, 0, -27.0, 5.0, 90, "marigold", 0.6)
	planter(-98.4, 0, -36.0, 4.0, 90, "lavender", 0.6)


func _orange_tree(x: float, y: float, z: float) -> void:
	crate(x, y, z, 1.1, 0.95, x * 7.0, "plank")
	post(x, y + 0.9, z, 1.1, 0.12, "bark")
	hollow(LEAVES, func() -> void: lathe(at(x, y + 1.7, z, z * 20.0), [Vector2(0.55, 0.0), Vector2(0.95, 0.6), Vector2(0.6, 1.4), Vector2(0.15, 1.7)], 6, "leaf"))
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * i / 4.0 + x)
		detail(Transform3D(turn, Vector3(x, y + 2.15 + 0.26 * (i % 2), z) + turn * Vector3(0, 0, 0.88)), Vector3(0.16, 0.16, 0.16), "marigold")


# ------------------------------------------------------------------ the fernery

## Two dark roofs over a gully that the tunnel comes out in.
func _fernery() -> void:
	frame = "black"
	tint = GlassPane.GREEN
	var tiers := [[0.9, 4.3]]
	_glazed(false, -44, 48, 72, 0, tiers, [[53, 2.6, 0.0, 2.6]])
	_glazed(false, -16, 48, 72, 0, tiers, [[66, 2.6, 0.0, 2.6]])
	_glazed(true, 48, -44, -16, 0, tiers, [[-23, 3.0, 0.0, 2.7]], 5.4)
	_glazed(true, 72, -44, -16, 0, tiers, [[-38.6, 2.6, 0.0, 2.6]], 5.4)
	for x in [-44.0, -16.0]:
		for z in [48.0, 72.0]:
			fill(x - 0.25, x + 0.25, -0.4, 4.5, z - 0.25, z + 0.25, frame)
	_ridged(-44, -30, 48, 72, 4.45, 2.6, 4)
	_ridged(-30, -16, 48, 72, 4.45, 2.6, 4)
	overhead = true
	_bar(Vector3(-30, 4.4, 48), Vector3(-30, 4.4, 72), 0.24)
	overhead = false
	for z in [54.6, 63.4]:
		post(-29.5, 0, z, 4.3, 0.24, frame)
	tint = GlassPane.CLEAR

	# The mouth of the tunnel, and the bridge over the gully.
	fill(-34.9, -33.5, GULLY - 0.4, 0.9, 49.4, 50.1, "concrete")
	fill(-31.1, -29.7, GULLY - 0.4, 0.9, 49.4, 50.1, "concrete")
	fill(-33.5, -31.1, -0.6, 0.9, 49.4, 50.1, "concrete")
	hollow(PARTITION, func() -> void: fill(-35.4, -29.2, -0.1, 0.1, 55.0, 57.4, "steel"))
	for z in [54.94, 57.46]:
		rail_x(z, -35.4, -29.2, 0.1, "plank")
	for a: Array in [[-34.72, 58.6, 68.0], [-29.88, 58.6, 68.0], [-34.72, 50.2, 54.0], [-29.88, 50.2, 54.0]]:
		rails(Vector3(a[0], 0, a[1]), Vector3(a[0], 0, a[2]))
	for p: Array in [[-33.8, GULLY, 52.6, 1.6, 0.9], [-30.9, GULLY, 59.2, 1.5, 1.1], [-33.9, -2.2, 62.8, 1.5, 1.0]]:
		rock(p[0], p[1], p[2], p[3], p[4], p[0] * 9.0)
	# Rocks and ferns, tree ferns over them, and moss on everything.
	for r: Array in [[-40.6, 58.6, 3.4, 1.8], [-39.6, 66.4, 3.0, 1.6], [-24.8, 57.6, 3.6, 2.0], [-20.0, 60.8, 2.8, 1.5], [-25.4, 67.4, 3.0, 1.7]]:
		rock(r[0], -0.1, r[1], r[2], r[3], r[0] * 13.0, "slate")
	for b: Array in [[-41.8, 62.6, 2.2], [-37.6, 61.8, 1.8], [-38.0, 50.6, 2.0], [-42.0, 70.0, 2.0], [-26.6, 51.4, 2.0], [-18.4, 51.4, 2.2], [-22.6, 63.2, 2.0], [-18.0, 69.6, 2.2], [-27.4, 62.2, 1.8], [-22.0, 70.4, 1.8]]:
		bush(b[0], 0, b[1], b[2], "fern")
	for p: Vector2 in [Vector2(-42.0, 56.0), Vector2(-37.0, 69.0), Vector2(-20.0, 55.6), Vector2(-27.6, 70.4), Vector2(-24.6, 60.8)]:
		palm(p.x, 0, p.y, 3.3, p.x * 40.0)
	bench(-37.2, 0, 54.0, 90)
	# A path of flags through it, and small ferns beside that.
	for k in 9:
		marking(Vector3(-23.0 + 1.6 * sin(k * 0.8), 0, 49.6 + k * 1.75), 1.5, 1.1, "flags", k * 25.0)
		marking(Vector3(-38.6 + 1.0 * sin(k * 0.9 + 1.0), 0, 70.4 - k * 1.75), 1.5, 1.1, "flags", k * 31.0)
		detail(at(-26.4 + 7.0 * fposmod(k * 0.618, 1.0), 0.2, 50.0 + k * 2.4, k * 40.0), Vector3(0.7, 0.4, 0.6), "fern")
		detail(at(-42.6 + 6.0 * fposmod(k * 0.618, 1.0), 0.2, 50.0 + k * 2.4, k * 40.0), Vector3(0.6, 0.36, 0.7), "leaf")
	crates(-18.0, 0, 63.0, 90, false)
	_hung(-30, 3.7, 59.0, 4.4, 18.0, 3.4, Color(0.8, 1.0, 0.75))


# ------------------------------------------------------------------ the rock garden

func _rock_garden() -> void:
	# The grotto: the way through the hill has a roof of rock in the middle.
	fill(HILL.x - 6.0, HILL.x + 6.0, 2.9, 4.25, 102.9, 107.1, "rock")
	for r: Array in [[-34.6, 101.4, 4.2, 3.2], [-34.0, 109.2, 3.6, 2.6], [-21.8, 100.8, 3.6, 2.8], [-22.0, 109.6, 4.4, 3.2]]:
		rock(r[0], ground(r[0], r[1]) - 0.4, r[1], r[2], r[3], r[0] * 11.0)
	for p: Vector2 in [Vector2(-30.4, 104.0), Vector2(-24.8, 106.0)]:
		rock(p.x, 0.4, p.y, 1.3, 1.0, p.x * 20.0)
	light_up(Vector3(HILL.x, 2.5, 105), 9.0, 0.7, 1.0, Color(1.0, 0.8, 0.55), Vector3(0.2, 0.2, 0.2))
	# Boulders and cushions of flowers on the slopes.
	for r: Array in [[-44, 92, 4.6, 2.6], [-38, 97, 3.4, 1.9], [-46, 104, 3.6, 2.2], [-43, 113, 4.4, 2.6], [-34, 119, 5.0, 2.8], [-22, 118, 4.0, 2.2], [-15, 113, 4.4, 2.6], [-14.6, 100, 3.4, 2.0],
			[-16, 91, 4.8, 2.8], [-27, 90, 3.8, 2.0], [-31, 85, 3.0, 1.6], [-20, 97, 2.6, 1.5], [-37, 88, 2.4, 1.4], [-4, 107, 3.2, 1.8], [-28, 113, 2.4, 1.3]]:
		rock(r[0], ground(r[0], r[1]) - 0.25, r[1], r[2], r[3], r[0] * 17.0)
	var i := 0
	for b: Array in [[-41, 95], [-35, 94], [-40, 107], [-37, 115], [-29, 121], [-19, 113], [-16, 105], [-14, 95], [-22, 92], [-31, 96], [-24, 115], [-46, 98], [-5.6, 116], [-33, 111]]:
		bush(b[0], ground(b[0], b[1]) - 0.1, b[1], 1.4 + 0.25 * (i % 3), ["lavender", "rose", "marigold", "fern", "agave"][i % 5])
		i += 1
	for p: Vector2 in [Vector2(-48, 110), Vector2(-40, 121), Vector2(-14, 121), Vector2(-46, 86)]:
		pine(p.x, ground(p.x, p.y), p.y, 6.5, 3.4)
	# On top: stones in a circle, with a bench.
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var p := Vector2(HILL.x + 4.4 * cos(a), HILL.y + 4.4 * sin(a))
		if absf(p.y - HILL.y) > 2.4:
			block(at(p.x, ground(p.x, p.y) + 0.7, p.y, -rad_to_deg(a)), Vector3(0.6, 2.2, 1.1), "concrete")
	bench(HILL.x + 1.0, 4.25, HILL.y + 1.4, 180)


# ------------------------------------------------------------------ the lake

func _lake() -> void:
	# The boardwalk: from the south shore to the island and on to the east shore.
	var deck := func(x0: float, x1: float, z0: float, z1: float) -> void:
		fill(x0, x1, DECK - 0.12, DECK, z0, z1, "plank")
		var along_x := x1 - x0 > z1 - z0
		var n := roundi(maxf(x1 - x0, z1 - z0) / 4.0)
		for i in n + 1:
			for s in [0.0, 1.0]:
				var p := Vector2(lerpf(x0 + 0.2, x1 - 0.2, float(i) / n), lerpf(z0 + 0.1, z1 - 0.1, s)) if along_x else Vector2(lerpf(x0 + 0.1, x1 - 0.1, s), lerpf(z0 + 0.2, z1 - 0.2, float(i) / n))
				block(at(p.x, -0.4, p.y), Vector3(0.18, 1.2, 0.18), "timber")
	deck.call(-77.5, -74.5, 45.4, 78.4)
	deck.call(-70.4, -52.6, 82.6, 85.4)
	deck.call(-98.4, -82.0, 82.6, 85.4)
	deck.call(-74.5, -66.0, 60.0, 63.0)
	# Boards along one side and then the other, to hide behind.
	for b: Array in [[-77.4, 52.0, -77.4, 56.4], [-74.6, 57.0, -74.6, 60.0], [-77.4, 64.0, -77.4, 68.4], [-74.6, 70.0, -74.6, 74.0]]:
		boards(Vector3(b[0], DECK, b[1]), Vector3(b[2], DECK, b[3]), 1.1)
	for b: Array in [[-67.0, 85.3, -62.0], [-60.6, 82.7, -56.0], [-95.0, 85.3, -90.6], [-89.0, 82.7, -85.0]]:
		boards(Vector3(b[0], DECK, b[1]), Vector3(b[2], DECK, b[1]), 1.1)
	crate(-67.4, DECK, 62.0, 1.0, 1.0, 12)
	drum(-66.8, DECK, 60.6, "green")
	for b: Array in [[-68.6, 65.4, 80], [-79.6, 59.0, 8], [-86.6, 71.0, 130], [-62.4, 92.6, 40], [-84.0, 96.4, 300], [-64.0, 74.6, 150], [-73.0, 100.4, 95]]:
		_boat(b[0], b[1], b[2])

	# The island, with a pavilion on it.
	var c := ISLAND
	lathe(at(c.x, -0.8, c.y), [Vector2(4.2, 0.0), Vector2(4.2, 1.5)], 8, "pale")
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		var p := turn * Vector3(0, 0, 4.1)
		post(c.x + p.x, 0.7, c.y + p.z, 2.7, 0.18, "green")
		if i % 2 == 0:
			var q := Basis(Vector3.UP, TAU * (i + 1.0) / 8.0) * Vector3(0, 0, 3.8)
			block(at(c.x + q.x, 1.2, c.y + q.z, 45.0 * (i + 1)), Vector3(2.9, 1.0, 0.06), "plank")
	overhead = true
	hollow(SHED, func() -> void:
		lathe(at(c.x, 3.4, c.y), [Vector2(4.9, 0.0), Vector2(4.9, 0.12), Vector2(0.9, 1.8)], 8, "red")
		lathe(at(c.x, 5.1, c.y), [Vector2(1.0, 0.0), Vector2(0.1, 1.1)], 8, "dark"))
	overhead = false
	_ring(Vector3(c.x, 0.7, c.y), 0.9, 0.9, 0.4, 6, "concrete")
	hollow(LEAVES, func() -> void: lathe(at(c.x, 1.3, c.y), [Vector2(0.8, 0.0), Vector2(1.0, 0.5), Vector2(0.3, 1.2)], 6, "rose"))
	light_up(Vector3(c.x, 3.2, c.y), 15.0, 0.0, 3.0, Color(1.0, 0.8, 0.5), Vector3(0.3, 0.3, 0.3))
	for p: Array in [[-81.4, 88.8, 1.9], [-70.6, 89.0, 1.8], [-70.0, 79.4, 1.7]]:
		bush(p[0], ground(p[0], p[1]) - 0.1, p[1], p[2])
	rock(-81.2, 0.1, 80.0, 2.2, 1.2, 40)

	# Reeds, rocks and willows on the shore.
	for k in 26:
		var a := TAU * k / 26.0 + 0.1
		var p := LAKE + Vector2(cos(a) * 20.6, sin(a) * 29.4)
		if absf(p.x + 76.0) < 4.0 or absf(p.y - 84.0) < 3.4 or (p.x < -92.0 and p.y > 68.0 and p.y < 82.0):
			continue
		if k % 5 == 0:
			rock(p.x, ground(p.x, p.y) - 0.3, p.y, 2.4, 1.5, k * 50.0)
		else:
			hollow(LEAVES, func() -> void: lathe(at(p.x, ground(p.x, p.y) - 0.2, p.y, k * 33.0), [Vector2(0.7, 0.0), Vector2(1.0, 1.6), Vector2(0.75, 2.0)], 6, ["fern", "hay", "leaf"][k % 3]))
	for t: Array in [[-55.0, 66.0], [-58.0, 104.0], [-95.0, 104.0], [-94.0, 55.0]]:
		tree(t[0], ground(t[0], t[1]), t[1], 7.0, 7.0, 0, "fern")

	# The boathouse.
	hollow(SHED, func() -> void:
		storey(-107, -96.6, 69.6, 79.6, 0.2, 3.3, "red", {
			"e": [[74.6, 5.0, 2.8]], "w": [door(72.4, 1.8), win(76.6, 2.4)], "n": [win(-101.6, 3.0)], "s": [door(-104.6, 1.8)]}, 0.18))
	gable(-107, -96.6, 69.6, 79.6, 3.5, 1.9, true, "steel", "red")
	_boat(-101.0, 77.0, 90, 0.2)
	rack(-103.0, 0.2, 70.3, 2.0, 0, 2.2, 0.7, "black", 3)
	crates(-98.6, 0.2, 70.9, 0, false)
	_tied(-106.8, -96.8, 3.2, 74.6, 11.0)
	marking(Vector3(-101.8, 0.2, 74.6), 10.0, 9.6, "paving")

	# Meadows round it.
	for h: Array in [[-108, 96, 8, 80], [-90, 116, 9, 10], [-68, 117, 7, 170], [-56, 56, 7, 80], [-100, 52, 7, 60], [-64, 46.6, 7, 0], [-88, 47, 6, 20]]:
		hedge(h[0], ground(h[0], h[1]) - 0.1, h[1], h[2], h[3], 1.4)
	for b: Array in [[-54, 96, 100], [-99, 110, 200], [-84, 44.6, 0]]:
		bench(b[0], ground(b[0], b[1]), b[1], b[2])
	for t: Array in [[-94, 123.4, 8.0], [-64, 122.6, 8.5], [-54, 112.0, 7.5], [-106, 122.0, 9.0]]:
		tree(t[0], ground(t[0], t[1]), t[1], t[2], t[2] * 0.6)
	crates(-58.0, ground(-58, 121.6) - 0.05, 121.6, 30)
	hedge(-72, ground(-72, 125) - 0.1, 124.6, 7.0, 0, 1.4)
	# Beehives.
	for k in 5:
		var x := -84.0 + k * 3.2
		var z := 122.6 - 0.8 * (k % 2)
		var y := ground(x, z)
		crate(x, y, z, 0.8, 0.95, 5.0 * k, "plank")
		detail(at(x, y + 1.0, z, 5.0 * k), Vector3(0.95, 0.1, 0.95), "timber")


## A rowing boat, 4 m along Z, high enough to lie down behind.
func _boat(x: float, z: float, yaw: float, y := -0.75) -> void:
	var here := at(x, y, z, yaw)
	hollow(BOARD, func() -> void:
		extrude(here, [Vector2(-0.45, 0.0), Vector2(0.45, 0.0), Vector2(0.75, 0.85), Vector2(-0.75, 0.85)], 2.8, "wood")
		extrude(here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.45, 1.4)), [Vector2(-0.72, 0.0), Vector2(0.72, 0.0), Vector2(0.0, 1.2)], 0.8, "wood"))
	detail(here * at(0, 0.84, 0), Vector3(1.24, 0.06, 2.6), "timber")
	for off in [-0.8, 0.3]:
		detail(here * at(0, 0.88, off), Vector3(1.44, 0.05, 0.34), "plank")


# ------------------------------------------------------------------ the pine wood

func _pine_wood() -> void:
	var top := TREETOPS
	# Four decks between the trunks with walks from one to the next.
	var decks := [Vector2(-116, 58), Vector2(-140, 58), Vector2(-140, 94), Vector2(-116, 94)]
	hollow(PARTITION, func() -> void:
		for d: Vector2 in decks:
			fill(d.x - 2.2, d.x + 2.2, top - 0.2, top, d.y - 2.2, d.y + 2.2, "dark")
		fill(-137.8, -118.2, top - 0.2, top, 57.0, 59.0, "dark")
		fill(-141.0, -139.0, top - 0.2, top, 60.2, 91.8, "dark")
		fill(-137.8, -118.2, top - 0.2, top, 93.0, 95.0, "dark"))
	for z in [56.94, 59.06, 92.94, 95.06]:
		rail_x(z, -137.8, -118.2, top, "plank")
	for x in [-141.06, -138.94]:
		rail_z(x, 60.2, 91.8, top, "plank")
	var way := Ladder.WIDTH + 0.3
	for d: Array in [
			[decks[0], {"w": [[58, 2.0]], "e": [[58, 2.0]]}],
			[decks[1], {"e": [[58, 2.0]], "n": [[-140, 2.0]], "s": [[-140, 2.0]]}],
			[decks[2], {"s": [[-140, 2.0]], "e": [[94, 2.0]]}],
			[decks[3], {"w": [[94, 2.0]], "n": [[-116, way]]}]]:
		var c: Vector2 = d[0]
		parapet(c.x - 2.2, c.x + 2.2, c.y - 2.2, c.y + 2.2, top, "plank", d[1], 1.0, 0.12)
	for d: Vector2 in decks:
		for s: Vector2 in [Vector2(-1.9, -1.9), Vector2(1.9, -1.9), Vector2(-1.9, 1.9), Vector2(1.9, 1.9)]:
			_trunk(d + s, top - 0.2)
	for p: Vector2 in [Vector2(-128, 58), Vector2(-140, 68), Vector2(-140, 76), Vector2(-140, 84), Vector2(-128, 94)]:
		_trunk(p, top - 0.2)
	# Up to them.
	flight(Vector3(-103.4, 0.6, 58), Vector3(-113.8, top, 58), 1.8, "steel", "plank")
	flight(Vector3(-140, 0.4, 44.6), Vector3(-140, top, 55.8), 1.8, "steel", "plank")
	ladder(Vector3(-116, ground(-116, 96.3), 96.24), top, Vector3(0, 0, 1), "steel")
	crate(-141.4, top, 95.3, 0.9, 0.9, 5)
	crate(-114.8, top, 56.8, 0.8, 0.8, 5, "plank")

	for ix in 7:
		for iz in 11:
			var pick := fposmod(sin(ix * 12.9 + iz * 78.2) * 437.5, 1.0)
			var also := fposmod(pick * 7.31, 1.0)
			var p := Vector2(-155.0 + ix * 7.4 + pick * 4.0, 46.0 + iz * 7.4 + also * 4.0)
			if p.x > -109.0 or p.y > 124.0 or pick > 0.86:
				continue
			if off_line(p.x, p.y, [decks[0], decks[1], decks[2], decks[3]]) < 4.6 or beyond(p.x, p.y, -144, -136, 38, 56) == 0.0 or beyond(p.x, p.y, -114, -100, 54, 62) == 0.0:
				continue
			if beyond(p.x, p.y, -134, -122, 70, 82) == 0.0 or beyond(p.x, p.y, -155, -145, 105, 118) == 0.0:
				continue
			pine(p.x, ground(p.x, p.y), p.y, 9.0 + 4.0 * also, 3.8 + 1.2 * pick)
	for l: Array in [[-148, 66, 20], [-124, 104, 100], [-132, 50, 80], [-112, 78, 10], [-132, 88, 60], [-150, 92, 170]]:
		logs(l[0], ground(l[0], l[1]) - 0.1, l[1], l[2], 4.4)
	for r: Array in [[-146, 78, 4.0, 2.2], [-122, 66, 3.4, 1.8], [-134, 106, 4.6, 2.6], [-113, 108, 4.0, 2.2], [-152, 52, 3.6, 2.0], [-126, 116, 3.4, 1.8], [-133, 66, 3.6, 2.1], [-121, 87, 3.8, 2.2]]:
		rock(r[0], ground(r[0], r[1]) - 0.25, r[1], r[2], r[3], r[0] * 13.0, "rock")
	for b: Array in [[-144, 86], [-130, 64], [-119, 84], [-126, 98], [-138, 112], [-120, 48], [-154, 84], [-142, 121], [-117, 120], [-153, 100], [-113, 68], [-134, 72], [-121, 74], [-133, 84]]:
		bush(b[0], ground(b[0], b[1]) - 0.1, b[1], 1.9, "fern")
	# A clearing to sit in, and the foresters' hut.
	table(-128, ground(-128, 76), 76, 2.4, 20)
	bench(-128.6, ground(-128.6, 77.5), 77.5, 200)
	bench(-127.2, ground(-127.2, 74.4), 74.4, 20)
	crates(-124.0, ground(-124, 79), 79, 40)
	var y := minf(ground(-153, 108), ground(-147, 114)) + 0.25
	slab(-154, -146, 107, 114.6, y, "paving", 1.0)
	hollow(SHED, func() -> void:
		storey(-154, -146, 107, 114.6, y, 2.7, "olive", {"e": [door(110.8)], "s": [door(-151.4), win(-148.4, 1.8)], "n": [win(-150, 2.6)]}, 0.16))
	gable(-154, -146, 107, 114.6, y + 2.7, 1.5, true, "dark", "olive")
	lockers(-153.5, y, 111.6, 2.4, 90, "navy", 1.9)
	table(-149.6, y, 113.6, 1.8)


func _trunk(p: Vector2, top: float) -> void:
	var y := ground(p.x, p.y)
	post(p.x, y, p.y, top - y, 0.3, "timber")


# ------------------------------------------------------------------ the visitors' centre

func _visitors() -> void:
	var y := FLOOR
	slab(-23, -3, -72, -52, y, "tiles", 0.6)
	tint = GlassPane.GREY
	storey(-23, -3, -72, -52, y, 4.05, "pale", {
		"n": [win(-19.4, 3.6, 3.0, 0.95), door(-13.6, 3.4, 2.8), win(-8.8, 2.8, 3.0, 0.95)],
		"s": [win(-18.4, 4.0, 2.8, 1.0), door(-9.0, 2.4, 2.6)],
		"w": [door(-57.0, 2.2, 2.6), win(-65.4, 4.0, 2.8, 1.0)],
		"e": [door(-68.4, 2.2, 2.6)],
	}, 0.35, "red")
	slab(-23, -3, -72, -52, WALK, "cement", 0.3, [[-5.55, -3.35, -63.6, -56.0]])
	storey(-23, -3, -72, -52, WALK, 3.2, "pale", {
		"n": [door(-12.0, 2.4, 2.5), win(-18.4, 4.2, 2.6, 1.0), win(-6.6, 3.4, 2.6, 1.0)],
		"s": [door(-18.6, 2.4, 2.4), win(-9.6, 5.0, 2.6, 1.0)],
		"w": [win(-57.4, 3.6, 2.6, 1.0), win(-66.0, 3.6, 2.6, 1.0)],
		"e": [win(-68.0, 3.6, 2.6, 1.0)],
	}, 0.35, "red")
	tint = GlassPane.CLEAR
	lid(-23, -3, -72, -52, WALK + 3.2, "steel", 0.3, 0.6)
	overhead = true
	hollow(SHED, func() -> void: fill(-17.0, -10.2, 3.1, 3.3, -52.0, -49.6, "red"))
	overhead = false
	flight(Vector3(-4.45, y, -56.0), Vector3(-4.45, WALK, -63.6), 2.2, "steel", "plank", [1])
	rail_z(-5.61, -63.6, -55.94, WALK, "plank")
	rail_x(-55.94, -5.55, -3.35, WALK, "plank")
	# Below: tickets, a shop, a lecture room.
	counter(-14.4, y, -58.6, 5.0)
	partition_x(-63.0, -22.65, -7.6, y, y + 3.75, "yellow", [door(-19.6), door(-10.4)])
	rack(-20.6, y, -53.6, 3.0, 0, 2.2, 0.7, "red", 3)
	rack(-8.4, y, -56.8, 3.0, 90, 2.2, 0.7, "red", 3)
	rack(-19.8, y, -60.0, 3.6, 0, 1.9, 0.8, "red", 2)
	for x in [-19.6, -16.4, -13.2]:
		bench(x, y, -66.0, 180, 2.2)
		bench(x, y, -68.2, 180, 2.2)
	lockers(-7.2, y, -64.0, 2.6, 180, "teal", 1.9)
	# Above: glass cases with seeds and shells in them.
	for p: Array in [[-18.4, -60.4, 0], [-13.0, -60.4, 0], [-9.6, -66.6, 90], [-20.0, -66.4, 90], [-9.0, -57.0, 90]]:
		_show_case(p[0], WALK, p[1], p[2])
	partition_x(-63.6, -18.4, -10.0, WALK, WALK + 3.2, "teal")
	for p: Array in [[-14.0, y + 3.75, -57.0, 17.0], [-15.0, y + 3.75, -68.0, 0.0], [-14.0, WALK + 3.2, -57.6, 0.0], [-14.0, WALK + 3.2, -68.0, 17.0]]:
		strip_light(p[0], p[1], p[2], true, p[3], 0.6, 1.4)
	# The balcony, and the stairs down from it.
	hollow(PARTITION, func() -> void: fill(-23, -6, WALK - 0.2, WALK, -76.4, -72.0, "dark"))
	rail_x(-76.34, -23, -6, WALK, "plank", [[-20.0, 2.2]])
	rail_z(-6.06, -76.4, -72.0, WALK, "plank")
	rail_z(-22.94, -76.28, -72.0, WALK, "plank")
	flight(Vector3(-20.0, 0, -84.0), Vector3(-20.0, WALK, -76.4), 2.2, "steel", "plank")
	for x in [-22.6, -14.5, -6.4]:
		post(x, 0, -76.0, WALK - 0.2, 0.24, "dark")
	_parasol(-15.4, WALK, -74.4, "yellow")
	_parasol(-9.6, WALK, -74.6, "red")
	vehicle("bus", Vector3(-30.0, ground(-30, -64), -62.0), 4.0, "yellow")
	vehicle("estate", Vector3(-28.2, 0, -51.0), 76.0, "red")
	sign_post(-24.6, 0, -49.0, 0, "green", 1.6, 0.9)
	planter(-19.0, 0, -49.6, 5.0, 0, "rose", 0.6)
	planter(-5.4, 0, -49.4, 4.0, 0, "marigold", 0.6)
	skip(-1.4, 0, -60.0, 90, "green")


## A case with something in it, on legs of metal: glass all round.
func _show_case(x: float, y: float, z: float, yaw: float) -> void:
	var here := at(x, y, z, yaw)
	hollow(BOARD, func() -> void: block(here * at(0, 0.45, 0), Vector3(2.0, 0.9, 0.9), "timber"))
	for s in [-1.0, 1.0]:
		pane(here * at(0, 1.25, s * 0.42), Vector3(1.9, 0.66, 0.03))
	hollow(TIN, func() -> void: block(here * at(0, 1.61, 0), Vector3(2.0, 0.06, 0.9), "dark"))
	detail(here * at(-0.5, 1.1, 0), Vector3(0.4, 0.4, 0.3), "hay")
	detail(here * at(0.4, 1.06, 0), Vector3(0.5, 0.3, 0.4), "rose")


# ------------------------------------------------------------------ the desert house

func _desert_house() -> void:
	var y := 0.5
	frame = "yellow"
	tint = Color(0.9, 0.85, 0.6, 0.2)
	var tiers := [[0.9, 4.7]]
	_glazed(false, -58, -84, -58, y, tiers, [[-66, 2.6, 0.0, 2.6]], 5.6)
	_glazed(false, -30, -84, -58, y, tiers, [[-76, 2.6, 0.0, 2.6]], 5.6)
	_glazed(true, -84, -58, -30, y, tiers, [[-50, 2.6, 0.0, 2.6]], 5.6)
	_glazed(true, -58, -58, -30, y, tiers, [[-38, 3.0, 0.0, 2.7]], 5.6)
	for x in [-58.0, -30.0]:
		for z in [-84.0, -58.0]:
			fill(x - 0.25, x + 0.25, 0.0, y + 4.9, z - 0.25, z + 0.25, frame)
	_ridged(-58, -44, -84, -58, y + 4.85, 2.6, 4)
	_ridged(-44, -30, -84, -58, y + 4.85, 2.6, 4)
	overhead = true
	_bar(Vector3(-44, y + 4.8, -84), Vector3(-44, y + 4.8, -58), 0.24)
	overhead = false
	for z in [-79.0, -63.0]:
		post(-44, y, z, 4.7, 0.24, frame)
	tint = GlassPane.CLEAR
	# Rocks on the mound and round it, and what grows between them.
	for r: Array in [[-46.4, -69.4, 3.0, 2.4], [-41.8, -72.8, 2.8, 2.0], [-52.4, -76.6, 3.6, 2.0], [-35.6, -66.2, 3.4, 1.9], [-53.6, -62.0, 2.8, 1.5], [-34.6, -80.6, 3.2, 1.8], [-49.8, -72.8, 2.2, 1.4]]:
		rock(r[0], ground(r[0], r[1]) - 0.2, r[1], r[2], r[3], r[0] * 9.0, "dune")
	var i := 0
	for c: Vector2 in [Vector2(-55.6, -70.4), Vector2(-54.6, -80.6), Vector2(-46.6, -81.4), Vector2(-39.6, -78.0), Vector2(-33.0, -71.6), Vector2(-40.6, -61.4), Vector2(-48.4, -62.6), Vector2(-44.4, -66.2), Vector2(-38.0, -69.6), Vector2(-50.6, -66.6), Vector2(-32.6, -62.0)]:
		cactus(c.x, ground(c.x, c.y), c.y, 1.7 + 0.5 * (i % 4), i * 50.0)
		i += 1
	for b: Vector2 in [Vector2(-56.0, -75.0), Vector2(-41.6, -82.0), Vector2(-36.6, -74.6), Vector2(-46.0, -60.4), Vector2(-52.4, -69.4), Vector2(-33.4, -76.6 + 9.0)]:
		bush(b.x, ground(b.x, b.y) - 0.1, b.y, 1.3, "agave")
	bench(-39.8, y, -64.6, 200)
	crates(-31.8, y, -82.4, 0, false)
	_hung(-44, y + 4.2, -71, y + 4.8, 18.0, 2.6, Color(1.0, 0.82, 0.55))
	# Outside.
	for h: Array in [[-62, -72, 7, 90], [-44, -54.6, 7, 0], [-27, -78, 5, 80], [-52, -88.6, 6, 0]]:
		hedge(h[0], ground(h[0], h[1]) - 0.1, h[1], h[2], h[3], 1.3)
	palm(-61.4, ground(-61.4, -57), -57, 5.6, 70)
	palm(-61.0, ground(-61, -84), -84, 6.2, 190)
	_urn(-41.6, y - 0.1, -55.2)


# ------------------------------------------------------------------ the maze

func _maze() -> void:
	var y := 1.0
	const HIGH := 2.2
	const THICK := 0.7
	# A run of hedge is one piece as far as it goes.
	var runs := func(lines: Array, along_x: bool) -> void:
		for j in lines.size():
			var line: String = lines[j]
			var from := -1
			for i in line.length() + 1:
				var there := i < line.length() and line[i] == "#"
				if there and from < 0:
					from = i
				elif not there and from >= 0:
					var a := from * MAZE_CELL - THICK * 0.5
					var b := i * MAZE_CELL + THICK * 0.5
					var off := j * MAZE_CELL
					if along_x:
						hedge(MAZE.x + (a + b) * 0.5, y, MAZE.y + off, b - a, 0, HIGH, THICK)
					else:
						hedge(MAZE.x + off, y, MAZE.y + (a + b) * 0.5, b - a - 0.06, 90, HIGH - 0.03, THICK - 0.04)
					from = -1
	runs.call(MAZE_X, true)
	# The same along Z, column by column.
	var columns := []
	for i in 10:
		var line := ""
		for r: String in MAZE_Z:
			line += r[i]
		columns.append(line)
	runs.call(columns, false)
	# The lookout in the middle.
	var top := y + 3.3
	hollow(PARTITION, func() -> void: fill(-47.0, -41.0, top - 0.2, top, -109.4, -104.8, "dark"))
	flight(Vector3(-52.6, y, -107.1), Vector3(-47.0, top, -107.1), 1.9, "steel", "plank")
	rail_x(-109.34, -47, -41, top, "plank")
	rail_x(-104.86, -47, -41, top, "plank")
	rail_z(-41.06, -109.4, -104.8, top, "plank")
	rail_z(-46.94, -109.4, -108.12, top, "plank")
	rail_z(-46.94, -106.08, -104.8, top, "plank")
	for x in [-46.6, -41.4]:
		for z in [-109.0, -105.2]:
			post(x, y, z, 5.7, 0.2, "green")
	overhead = true
	hollow(SHED, func() -> void: lathe(at(-44, top + 2.4, -107.1), [Vector2(3.4, 0.0), Vector2(3.4, 0.1), Vector2(0.3, 1.2)], 8, "red"))
	overhead = false
	_urn(-37.0, y, -114.0, "marigold")
	_urn(-51.0, y, -114.0, "rose")
	bench(-44.0, y, -114.8, 0)
	bench(-37.4, y, -106.0, 270)
	crates(-43.6, y, -106.6, 0, false)
	for p: Vector2 in [Vector2(-45.4, -94.0), Vector2(-69.6, -101.6)]:
		_urn(p.x, y - 0.05, p.y)
	_lantern(-48.6, y, -112.6)


# ------------------------------------------------------------------ the bandstand

func _bandstand() -> void:
	var c := Vector2(-10, -98)
	var y := 0.4
	lathe(at(c.x, y - 0.6, c.y), [Vector2(4.8, 0.0), Vector2(4.8, 1.5)], 8, "concrete")
	ramp(Vector3(-17.0, y, c.y), Vector3(-14.8, y + 0.9, c.y), 2.4, "steel", 0.2)
	ramp(Vector3(c.x, y, -90.8), Vector3(c.x, y + 0.9, -93.2), 2.4, "steel", 0.2)
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * (i + 0.5) / 8.0)
		var p := turn * Vector3(0, 0, 4.7)
		post(c.x + p.x, y + 0.9, c.y + p.z, 3.0, 0.18, "dark")
		if i in [0, 1, 2, 3, 4, 6]:
			var q := Basis(Vector3.UP, TAU * (i + 1.0) / 8.0) * Vector3(0, 0, 4.4)
			if not (i == 7 or i == 5):
				block(at(c.x + q.x, y + 1.4, c.y + q.z, 45.0 * (i + 1)), Vector3(3.3, 1.0, 0.06), "plank")
	overhead = true
	hollow(SHED, func() -> void: lathe(at(c.x, y + 3.9, c.y), [Vector2(5.6, 0.0), Vector2(5.6, 0.14), Vector2(0.3, 2.2)], 8, "teal"))
	overhead = false
	light_up(Vector3(c.x, y + 3.6, c.y), 15.0, 0.0, 3.0, Color(1.0, 0.8, 0.5), Vector3(0.3, 0.3, 0.3))
	for p: Array in [[-18.4, -91.4, 140], [-3.0, -90.0, 200], [-20.4, -104.4, 60], [-8.0, -107.6, 0]]:
		bench(p[0], ground(p[0], p[1]), p[1], p[2])
	for h: Array in [[-22, -92, 6, 40], [-4, -84, 7, 10], [-3, -112, 7, 80], [-14, -118, 8, 0], [-20, -112, 6, 70], [-2, -103, 5, 90]]:
		hedge(h[0], ground(h[0], h[1]) - 0.1, h[1], h[2], h[3], 1.35)
	for t: Array in [[-16, -84, 9.5], [-20, -121, 8.5], [-8, -114, 9.0], [-3, -122, 8.0], [-3, -94, 8.0]]:
		tree(t[0], ground(t[0], t[1]), t[1], t[2], t[2] * 0.64)


# ------------------------------------------------------------------ the propagation houses

func _propagation() -> void:
	var y := 0.8
	slab(-98, -74, -58, -50, y + 0.1, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-98, -74, -58, -50, y + 0.1, 3.3, "olive", {
			"w": [door(-54.0, 2.2, 2.5)], "e": [door(-54.0, 2.2, 2.5)],
			"n": [win(-94.0, 2.6), door(-90.0, 2.0), win(-84.6, 3.0), win(-78.0, 3.0)],
			"s": [door(-93.5, 2.4, 2.5), win(-86.0, 3.0), door(-78.5, 2.4, 2.5)]}, 0.18))
	gable(-98, -74, -58, -50, y + 3.4, 1.7, true, "dark", "olive")
	counter(-86.0, y + 0.1, -51.0, 5.0)
	_pots(-86.0, y + 1.05, -51.0, 4.4)
	machine(-96.6, y + 0.1, -57.0, 2.4, 1.7, 1.2, 0, "red")
	lockers(-82.6, y + 0.1, -57.5, 1.8, 0, "navy", 1.9)
	crates(-96.4, y + 0.1, -51.4, 0, false)
	partition_z(-89.0, -57.8, -50.2, y + 0.1, y + 3.4, "steel", [door(-54.0)])
	_tied(-97.8, -89.1, y + 3.15, -54.0, 14.0)
	_tied(-88.9, -74.2, y + 3.15, -54.0)

	frame = "steel"
	tint = Color(0.6, 0.8, 0.8, 0.22)
	for x0: float in [-98.0, -83.0]:
		var x1 := x0 + 9.0
		var m := x0 + 4.5
		var tiers := [[0.85, 2.9]]
		_glazed(false, x0, -93, -58.1, y, tiers, [[-76.0 if x0 > -90.0 else -84.0, 2.0, 0.0, 2.4]], 5.8)
		_glazed(false, x1, -93, -58.1, y, tiers, [[-76.0 if x0 < -90.0 else -86.0, 2.0, 0.0, 2.4]], 5.8)
		_glazed(true, -93, x0, x1, y, tiers, [[m, 2.4, 0.0, 2.5]])
		_ridged(x0, x1, -93, -58.1, y + 3.05, 1.9, 6)
		# Benches down both sides and the middle, with a wall across half way.
		for run: Array in [[-91.0, -86.4], [-82.0, -78.0], [-73.4, -68.4], [-66.6, -60.6]]:
			var long: float = run[1] - run[0]
			var z: float = (run[0] + run[1]) * 0.5
			for off: float in [-3.45, 3.45, 0.0]:
				if off == 0.0 and run[0] == -91.0:
					continue
				var wide := 1.1 if off != 0.0 else 1.5
				_bench_of_plants(m + off, y, z, long if off != 0.0 else long - 1.0, wide)
		hollow(PARTITION, func() -> void: wall_x(-75.0, x0 + 0.2, x1 - 0.2, y, y + 2.4, "teal", [[m + (2.1 if x0 < -90.0 else -2.1), 1.8, 2.4]], 0.1))
		marking(Vector3(m, y, -75.5), 8.5, 34.4, "gravel")
	tint = GlassPane.CLEAR
	# The strip between them.
	_lantern(-88.3, y, -74.0, 90)
	marking(Vector3(-86, y, -75.5), 5.4, 34.0, "gravel")
	crates(-86.4, y, -64.0, 20)
	pallet(-85.2, y, -71.6, 10, 1.2)
	drums(-87.0, y, -80.6, 0, ["green", "navy", "green"])
	vehicle("cart", Vector3(-86.2, y, -88.4), 12.0, "wood")
	for h: Array in [[-70.4, -62.0, 6], [-70.6, -76.0, 6], [-70.4, -90.0, 5]]:
		hedge(h[0], ground(h[0], h[1]) - 0.1, h[1], h[2], 90, 1.3)


func _bench_of_plants(x: float, y: float, z: float, long: float, wide: float) -> void:
	table(x, y, z, long, 90, wide)
	var n := roundi(long / 1.3)
	for i in n:
		var pick := fposmod(sin(x * 4.3 + z * 9.1 + i * 7.7) * 133.7, 1.0)
		var at_z := z + ((i + 0.5) / n - 0.5) * (long - 0.2)
		detail(at(x, y + 0.88, at_z), Vector3(wide - 0.16, 0.1, long / n - 0.16), "sack")
		if pick > 0.25:
			var high := 0.16 + 0.42 * pick
			hollow(LEAVES * 0.5, func() -> void: block(at(x, y + 0.92 + high * 0.5, at_z), Vector3(wide - 0.3, high, long / n - 0.3), ["fern", "leaf", "rose", "marigold", "agave", "lavender"][int(pick * 97.0) % 6]))


# ------------------------------------------------------------------ the gardeners' yard

func _yard() -> void:
	var y := 0.4
	# The machine shed, open to the yard.
	slab(-151, -133, -91, -81, y + 0.05, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-151, -133, -91, -81, y + 0.05, 3.8, "red", {
			"n": [[-147.0, 4.6, 3.2], [-140.0, 4.6, 3.2]], "e": [door(-88.0, 1.8)], "w": [], "s": [win(-142, 4.0, 2.4, 1.2)]}, 0.18))
	gable(-151, -133, -91, -81, y + 3.85, 2.0, true, "dark", "red")
	vehicle("forklift", Vector3(-140.2, y + 0.05, -86.6), 20.0, "yellow")
	vehicle("pickup", Vector3(-147.0, y + 0.05, -86.0), 4.0, "green")
	rack(-136.0, y + 0.05, -90.2, 4.4, 0, 2.6, 0.8, "orange", 3)
	partition_x(-85.6, -143.8, -143.0, y + 0.05, y + 3.8, "dark")
	drums(-134.6, y + 0.05, -83.2, 0, ["red", "green", "red"])
	_tied(-150.8, -133.2, y + 3.6, -86.0, 13.0)

	# The workshop, with a loft over it and stairs outside.
	var top := y + 3.35
	slab(-124, -110, -90, -78, y + 0.05, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-124, -110, -90, -78, y + 0.05, 3.1, "teal", {
			"n": [door(-120.4, 2.4, 2.5), win(-114.6, 3.0)], "e": [win(-87.0, 2.4)], "w": [win(-84.0, 3.0)], "s": [door(-113.0)]}, 0.18)
		slab(-124.1, -109.9, -90.1, -77.9, top, "steel", 0.2)
		storey(-124, -110, -90, -78, top, 2.7, "teal", {
			"n": [win(-120.0, 2.6), win(-114.0, 2.6)], "e": [door(-87.4)], "w": [win(-86.0, 2.4), win(-81.0, 2.0)], "s": [win(-117.0, 4.0)]}, 0.18))
	gable(-124, -110, -90, -78, top + 2.7, 1.6, true, "dark", "teal")
	flight(Vector3(-108.8, y, -78.6), Vector3(-108.8, top, -85.0), 1.8, "steel", "steel")
	fill(-109.9, -107.8, top - 0.2, top, -88.8, -85.0, "steel")
	rail_z(-107.86, -88.8, -85.0, top, "steel")
	rail_x(-88.74, -109.9, -107.92, top, "steel")
	post(-108.1, y, -88.4, top - 0.2 - y, 0.2, "steel")
	counter(-117.0, y + 0.05, -85.0, 4.0)
	lockers(-119.0, y + 0.05, -89.4, 3.6, 0, "navy", 1.9)
	machine(-111.6, y + 0.05, -84.4, 1.4, 1.4, 1.4, 270, "yellow")
	crates(-122.4, y + 0.05, -87.0, 90, false)
	partition_x(-83.6, -123.8, -110.2, top, top + 2.7, "yellow", [door(-119.6)])
	rack(-114.0, top, -82.6, 4.0, 0, 2.2, 0.8, "black", 2)
	table(-121.4, top, -88.8, 2.0)
	crate(-116.0, top, -79.2, 1.0, 1.0, 6)
	strip_light(-117, y + 3.15, -84, true, 11.0, 0.4, 1.2)
	_tied(-123.8, -110.2, top + 2.45, -86.4)

	# Compost, in bays of concrete.
	for i in 5:
		var x := -148.0 + i * 5.0
		fill(x - 0.2, x + 0.2, -0.2, y + 1.7, -61.0, -55.4, "concrete")
	fill(-148.2, -127.8, -0.2, y + 1.7, -55.4, -55.0, "concrete")
	for i in 4:
		var x := -145.5 + i * 5.0
		hollow(0.0, func() -> void: lathe(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3(x, y - 0.2, -57.6)), [Vector2(2.2, 0.0), Vector2(1.2, 1.0 + 0.2 * (i % 2)), Vector2(0.4, 1.3 + 0.2 * (i % 2))], 8, ["dirt", "bark", "sand", "hay"][i]))
	# And everything that never gets put away.
	vehicle("truck", Vector3(-131.0, y, -72.0), 105.0, "olive")
	vehicle("lorry", Vector3(-113.0, y, -61.6), 84.0, "green")
	vehicle("cart", Vector3(-139.0, y, -68.4), 300.0, "wood")
	container(-148.6, y, -71.0, 0, "yellow", true)
	container(-124.6, y, -56.4, 86, "navy")
	pallet(-142.0, y, -75.0, 12, 1.4)
	pallet(-140.4, y, -75.4, -8, 0.9, "plank")
	pallet(-120.4, y, -70.0, 30, 1.2, "green")
	crates(-126.4, y, -76.4, 30)
	crates(-134.6, y, -64.2, -20)
	reel(-117.0, y, -73.0, 40)
	logs(-108.6, y, -70.4, 0, 4.4)
	drums(-106.6, y, -76.0, 0, ["green", "navy", "green", "navy"])
	water_tower(-146.4, y, -45.6, 1.7, 4.2, 2.4, "olive")
	boards(Vector3(-152, y, -52.0), Vector3(-132, y, -52.0), 1.5)
	boards(Vector3(-126, y, -52.0), Vector3(-112, y, -52.0), 1.5)
	_lantern(-128.0, y, -53.4, 180)
	_lantern(-127.4, y, -84.0, 90, false)


# ------------------------------------------------------------------ the kitchen garden

## Inside walls of its own, for pears to be trained on.
func _kitchen_garden() -> void:
	var y := 1.2
	fill(-152, -107.8, y - 1.0, y - 0.02, -98.2, -97.8, "slate")
	fill(-108.2, -107.8, y - 1.0, y - 0.02, -127.5, -98.2, "slate")
	wall_x(-98, -152, -108, y, y + 2.1, "concrete", [[-141, 3.0, 9.0], [-118, 3.0, 9.0], [-129.5, 3.0, 1.9, 1.0, false]], 0.45)
	wall_z(-108, -127.5, -98.2, y, y + 2.1, "concrete", [[-113, 3.4, 9.0], [-122, 2.6, 1.9, 1.0, false]], 0.45)
	for x in [-142.9, -139.1, -119.9, -116.1]:
		fill(x - 0.35, x + 0.35, y - 0.6, y + 2.5, -98.45, -97.55, "pale")
	for x in [-149.0, -135.0, -124.0, -112.0]:
		hollow(LEAVES, func() -> void: block(at(x, y + 1.0, -98.42), Vector3(4.0, 1.6, 0.36), "leaf"))
	# Beds in frames of boards one can step over, and beans on poles one cannot.
	for ix in 5:
		for iz in 3:
			var x := -147.0 + ix * 8.0
			var z := -121.6 + iz * 7.6
			if ix == 2 and iz == 1:
				continue
			crate(x, y - 0.1, z, 5.0, 0.4, 0, "plank", 2.4)
			detail(at(x, y + 0.31, z), Vector3(4.8, 0.04, 2.2), "dirt")
			var kind := (ix * 2 + iz) % 5
			for k in 4:
				var px := x - 1.8 + k * 1.2
				if kind == 0:
					hollow(LEAVES * 0.5, func() -> void: lathe(at(px, y + 0.3, z, k * 40.0), [Vector2(0.5, 0.0), Vector2(0.55, 0.4), Vector2(0.2, 0.62)], 6, "agave"))
				elif kind == 1:
					detail(at(px, y + 0.45, z), Vector3(0.7, 0.3, 1.7), "fern")
				elif kind == 2:
					detail(at(px, y + 0.42, z), Vector3(0.5, 0.22, 1.8), "marigold")
				elif kind == 3:
					hollow(LEAVES * 0.5, func() -> void: block(at(px, y + 0.7, z), Vector3(0.8, 0.8, 1.7), "leaf"))
			if kind == 4:
				hollow(LEAVES, func() -> void: block(at(x, y + 1.25, z), Vector3(4.4, 1.9, 0.5), "leaf"))
				for k in 5:
					block(at(x - 2.2 + k * 1.1, y + 1.3, z), Vector3(0.07, 2.3, 0.07), "timber")
	# A well in the middle, cold frames, a shed, and somebody to keep the birds off.
	well(-131.0, y, -114.0, 0.5)
	tint = Color(0.6, 0.8, 0.8, 0.22)
	for z in [-118.4, -106.0]:
		for x in [-111.4]:
			crate(x, y, z, 2.0, 0.82, 0, "wood", 4.0)
			for k in 2:
				pane(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -1.35), Vector3(x, y + 1.0, z - 1.0 + k * 2.0)), Vector3(1.9, 1.9, 0.03))
	tint = GlassPane.CLEAR
	hollow(SHED, func() -> void: storey(-152, -146, -107.6, -101, y, 2.6, "green", {"e": [door(-104.2)], "s": [win(-149, 2.0)]}, 0.16))
	lid(-152, -146, -107.6, -101, y + 2.6, "dark", 0.16)
	rack(-151.2, y, -104.2, 3.6, 90, 2.0, 0.7, "black", 3)
	post(-121.0, y, -106.4, 2.0, 0.1, "timber")
	block(at(-121.0, y + 1.5, -106.4, 20), Vector3(1.7, 0.1, 0.1), "timber")
	detail(at(-121.0, y + 1.25, -106.4, 20), Vector3(0.5, 0.7, 0.24), "rose")
	lathe(at(-121.0, y + 1.9, -106.4), [Vector2(0.16, 0.0), Vector2(0.2, 0.2), Vector2(0.1, 0.38)], 6, "hay")
	crates(-134.6, y, -103.4, 15, false)
	bale(-126.0, y, -102.0, 30)
	bale(-124.4, y, -102.6, 80)


# ------------------------------------------------------------------ the orchard

func _orchard() -> void:
	for ix in 5:
		for iz in 3:
			var x := -102.0 + ix * 7.6
			var z := -120.0 + iz * 8.4
			if x > -72.0:
				x = -73.0
			tree(x, ground(x, z), z, 5.4, 4.4, x * 9.0, "leaf" if (ix + iz) % 3 else "fern")
			for k in 3:
				var turn := Basis(Vector3.UP, TAU * k / 3.0 + ix)
				detail(Transform3D(turn, Vector3(x, ground(x, z) + 3.1 + k * 0.3, z) + turn * Vector3(0, 0, 2.25)), Vector3(0.18, 0.18, 0.18), "rose")
	for c: Array in [[-94.4, -116.0, 20], [-79.0, -111.6, 70], [-87.0, -101.6, 10], [-98.6, -107.0, 120]]:
		crates(c[0], ground(c[0], c[1]) - 0.05, c[1], c[2], false)
	vehicle("pickup", Vector3(-83.0, ground(-83, -116), -116.0), 60.0, "red")
	for b: Array in [[-91.0, -110.4, 10], [-75.6, -118.4, 60], [-104.6, -113.0, 90]]:
		bale(b[0], ground(b[0], b[1]) - 0.05, b[1], b[2])
	for h: Array in [[-104, -102, 7, 90], [-90, -124.6, 9, 0], [-70.4, -110, 7, 90]]:
		hedge(h[0], ground(h[0], h[1]) - 0.1, h[1], h[2], h[3], 1.4)


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-15.5, FLOOR, 0.0 + 1.6)) # the palm house
	hotspot(Vector3(-28.4, WALK, -2)) # the canopy walk
	hotspot(Vector3(-2.6, CROWN, -2.6)) # the crown
	hotspot(Vector3(-12, BOILERS, -4)) # the boiler room
	hotspot(Vector3(-84, 0, 2)) # the fountain
	hotspot(Vector3(-70.4, 0.12, 17.6)) # the butterfly house
	hotspot(Vector3(-70, FLOOR, -14)) # the cafe
	hotspot(Vector3(-66, FLOOR + 3.8, -16)) # its roof
	hotspot(Vector3(-116, 0, 30.6)) # the rose garden
	hotspot(Vector3(-116, FLOOR, -30)) # the orangery
	hotspot(Vector3(-24, 0, 54)) # the fernery
	hotspot(Vector3(-28, 4.25, 105)) # the hill
	hotspot(Vector3(-76, 0.7, 86.4)) # the island
	hotspot(Vector3(-140, TREETOPS, 74)) # the treetops
	hotspot(Vector3(-128, ground(-128, 80), 80)) # the clearing under them
	hotspot(Vector3(-14, WALK, -57)) # upstairs in the visitors' centre
	hotspot(Vector3(-16, FLOOR, -61)) # and below
	hotspot(Vector3(-52, ground(-52, -74), -74)) # the desert house
	hotspot(Vector3(-42, 1.0, -112)) # the maze
	hotspot(Vector3(-10, 1.3, -96)) # the bandstand
	hotspot(Vector3(-86, 0.9, -54)) # the propagation houses
	hotspot(Vector3(-128, 0.4, -67)) # the yard
	hotspot(Vector3(-131, 1.2, -110)) # the kitchen garden
	hotspot(Vector3(-86, ground(-86, -108), -108)) # the orchard

	point_spot(Vector3(-36.4, ground(-36.4, -79), -79)) # the desert house
	point_spot(Vector3(-39.5, 0, 17)) # west of the palm house
	point_spot(Vector3(-45.6, 1.0, -114)) # the maze
	point_spot(Vector3(-28, 4.25, 105)) # the hill
	point_spot(Vector3(-24, 0, 54.5)) # the fernery
	point_spot(Vector3(-15, FLOOR, -56)) # the visitors' centre
	point_spot(Vector3(-12, BOILERS, -8)) # the boiler room
	point_spot(Vector3(-22, FLOOR, 12)) # the palm house
	point_spot(Vector3(-10, 0, 31)) # north of it
	hill_spot(Vector3(-16, FLOOR, 0)) # the palm house
	hill_spot(Vector3(-10, 0, 30)) # the walk before it
	hill_spot(Vector3(-10, ground(-10, -88), -87)) # the lawn by the bandstand
