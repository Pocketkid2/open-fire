extends PropMap
## Drydock: a shipyard, with a car ferry on the blocks in the dry dock.
##
## 320 x 256 m between the sea and the town. The west half is described here; the
## east half is the same turned round, so what lies north for one team lies south
## for the other. Orange comes in at the west end, Blue at the east end.
##
##   middle      the dock, 152 x 46 m, with the ferry in it: 120 m from bow to bow,
##               and a gantry crane over both, with stairs up either leg
##   north-west  the water side: the paint hall, the slipway with half a hull on it,
##               the net store, boats on cradles, and the basin at low tide with its
##               jetty and the harbour master's tower
##   south-west  the workshops: the plate shop, the steel yard under a crane, the
##               pump house, and the workers' street with the sail loft, the canteen
##               and the chandler's
##   below       a tunnel from the floor of the dock through the pump chamber up to
##               the pump house, and a slope for lorries
##
## The decks of the ferry: engine room -6, cars 0 (level with the quays), saloon
## 5.2, sun deck 9.2, bridge 12.6. Bridges go to it from the head of the dock, from
## both quays, and from the upper floor of the plate shop to the saloon. The floor
## of the dock is at -9.6, the ledge along its sides at -6, the crane at 18.

const DOCK := -9.6
const LEDGE := -6.0
const SALOON := 5.2
const SUN := 9.2
const BRIDGE := 12.6
const CRANE := 18.0
const BED := -1.2 ## of the basin, 0.3 m under water at low tide
const TIDE := -0.9
## Half the length and half the width of the dock.
const LONG := 76.0
const WIDE := 23.0
## The room a team starts in: x0, x1, z0, z1. It has a floor, so there is no ground there.
const BASE := [-160.0, -144.0, -30.0, 30.0]
## Half the width of the ship.
const BEAM := 11.0
const PLATES := 5.2 ## the upper floor of the plate shop


func build() -> void:
	display_name = "Drydock"
	twin = TURNED
	twin_colors = {"orange": "blue"}
	edges(-160, 160, -128, 128, -14.0)
	_ground()
	_base()
	_dock()
	_pumps()
	_hull()
	_car_deck()
	_saloon()
	_sun_deck()
	_crane()
	_plate_shop()
	_steel_yard()
	_street()
	_sail_loft()
	_chandler()
	_paint_hall()
	_slipway()
	_net_store()
	_basin()
	_quays()
	_outside()
	_places()

	# A bright morning by the sea, with a thin sheet of cloud.
	mood = DayLight.new()
	mood.own_hour = 9.6
	mood.sun_angles = Vector3(-40.0, 152.0, 0.0)
	mood.sun_color = Color(1.0, 0.97, 0.91)
	mood.sun_energy = 0.62
	mood.sky_top = Color(0.4, 0.53, 0.66)
	mood.sky_horizon = Color(0.82, 0.87, 0.9)
	mood.ground_bottom = Color(0.42, 0.5, 0.55)
	mood.sun_glow = 22.0
	mood.ambient_color = Color(0.72, 0.8, 0.88)
	mood.ambient_sky = 0.6
	mood.ambient_energy = 0.72
	mood.fog_color = Color(0.78, 0.84, 0.88)
	mood.fog_density = 0.0011
	mood.shadow_distance = 75.0
	mood.shadow_layers = 3
	mood.shadow_bias = 0.06
	mood.shadow_normal_bias = 1.4


# ------------------------------------------------------------------ the ground

func _height(x: float, z: float) -> float:
	var y := 0.0
	# The sea outside, to the north, and a green hill behind the base.
	if z > 130.0:
		y = -3.0
	return lerpf(y, 13.0 + 3.0 * sin(z * 0.05), smoothstep(-163.0, -186.0, x))


func _color(place: Vector3, up: Vector3) -> String:
	if up.y < 0.7:
		return "stone"
	if place.x < -161.0:
		return "grass"
	var x := place.x
	var z := place.z
	if place.y < DOCK + 0.5:
		return "cement_floor"
	if place.y < -0.05 and z > 80.0:
		return "gravel"
	if place.y < -0.05:
		return "asphalt"
	# Roads: from the base to the head of the dock, along both quays, the street,
	# and between them. They follow the lines of the grid, so that their edges are straight.
	if absf(z) < 5.0 and x < -108.0 or absf(z) > 32.0 and absf(z) < 40.0 and x > -144.0 \
			or z < -88.0 and z > -96.0 and x > -144.0 or beyond(x, z, -112, -104, -88, -40) == 0.0 \
			or beyond(x, z, -96, -88, 40, 96) == 0.0 or beyond(x, z, -144, -136, -96, 96) == 0.0:
		return "asphalt"
	if z < -96.0 and z > -116.0 or absf(z) < 32.0 and x > -112.0:
		return "paving"
	if z < -116.0 or x < -144.0:
		return "grass"
	return "yard"


func _ground() -> void:
	paint("yard", Color(0.255, 0.25, 0.235), Surface.GROUND)
	paint("sail", Color(0.62, 0.58, 0.5), Surface.GROUND)
	paint("stone", Color(0.2, 0.2, 0.195), Surface.GROUND)
	paint("cement_floor", Color(0.27, 0.275, 0.27), Surface.GROUND)
	var pits := [
		[-LONG, LONG, -WIDE, WIDE, DOCK],
		# The slope lorries come down by.
		[-108.0, -LONG, 5.0, 12.0, func(x: float, _z: float) -> float: return lerpf(0.0, DOCK, clampf((x + 108.0) / 32.0, 0.0, 1.0))],
		# The basin, the slipway and a slope for boats and trailers.
		[-141.0, -13.0, 100.0, 134.0, BED],
		[-84.0, -58.0, 84.0, 100.0, func(_x: float, z: float) -> float: return _slip(z)],
		[-128.0, -121.0, 92.0, 100.0, func(_x: float, z: float) -> float: return lerpf(0.0, BED, clampf((z - 92.0) / 8.0, 0.0, 1.0))],
	]
	var holes := [
		BASE,
		[-LONG - Terrain.LEAN, -LONG, -15.4, -11.6],
		[-101.2, -98.8, -35.5, -29.5],
	]
	terrain(-192, 192, -152, 152, 8.0, _height, _color, pits, holes)


## How far down the slipway has got there.
func _slip(z: float) -> float:
	return lerpf(0.0, BED, clampf((z - 84.0) / 16.0, 0.0, 1.0))


# ------------------------------------------------------------------ parts used more than once

## A strip light on two wires from a sloping roof whose underside is at `top` there.
func _hung(x: float, y: float, z: float, top: float, reach := 0.0) -> void:
	strip_light(x, y, z, true, reach, 0.5, 1.3)
	for off: float in [-0.7, 0.7]:
		detail(at(x + off, (y + top) * 0.5, z), Vector3(0.03, top - y, 0.03), "black")


## A stack of steel plates or beams on wooden battens. No bullet gets through.
func _steel(x: float, y: float, z: float, long: float, high: float, yaw := 0.0, wide := 1.7, color := "steel") -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, high * 0.5 + 0.06, 0), Vector3(wide, high - 0.12, long), color)
	for h: float in [0.36, 0.7]:
		detail(here * at(0, h * high, 0), Vector3(wide + 0.06, 0.07, long - 0.3), "black")
	for end: float in [-0.34, 0.34]:
		block(here * at(0, 0.06, end * long), Vector3(wide + 0.3, 0.12, 0.2), "timber")


## Baulks of timber, stacked.
func _baulks(x: float, y: float, z: float, long: float, high: float, yaw := 0.0, wide := 1.8) -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, high * 0.5, 0), Vector3(wide, high, long), "wood")
	for h: float in [0.33, 0.67]:
		detail(here * at(0, h * high, 0), Vector3(wide + 0.02, 0.05, long + 0.02), "bark")
	for off: float in [-0.25, 0.25]:
		detail(here * at(off * wide, high * 0.5, 0), Vector3(0.04, high + 0.02, long + 0.02), "bark")


## A small boat, `long` metres with its bow towards +Z, its keel at `y`; on a cradle
## unless it is afloat. A `cabin` has real windows.
func _boat(x: float, y: float, z: float, yaw: float, long: float, color: String, cabin := true, cradle := true) -> void:
	var here := at(x, y, z, yaw)
	var body := long * 0.66
	var back := here * at(0, 0, -long * 0.17)
	hollow(0.008, func() -> void:
		extrude(back, [Vector2(-0.25, 0.0), Vector2(0.25, 0.0), Vector2(1.15, 0.75), Vector2(1.25, 1.5), Vector2(-1.25, 1.5), Vector2(-1.15, 0.75)], body, color)
		# The bow, seen from above a wedge.
		var lay := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		extrude(here * at(0, 1.0, long * 0.16) * lay, [Vector2(-1.22, 0.0), Vector2(1.22, 0.0), Vector2(0.75, long * 0.2), Vector2(0.1, long * 0.34), Vector2(-0.1, long * 0.34), Vector2(-0.75, long * 0.2)], 1.0, color)
		extrude(here * at(0, 0.3, long * 0.16) * lay, [Vector2(-0.6, 0.0), Vector2(0.6, 0.0), Vector2(0.1, long * 0.24), Vector2(-0.1, long * 0.24)], 0.5, color))
	detail(here * at(0, 1.5, -long * 0.17), Vector3(2.56, 0.1, body + 0.04), "plank")
	if cabin:
		var room := here * at(0, 1.5, -long * 0.12)
		hollow(TIN, func() -> void:
			block(room * at(0, 0.35, 0), Vector3(1.8, 0.7, long * 0.32), "yellow" if color != "yellow" else "navy")
			block(room * at(0, 1.42, 0), Vector3(1.96, 0.1, long * 0.36), color)
			for sx: float in [-0.84, 0.84]:
				for sz: float in [-0.14, 0.14]:
					block(room * at(sx, 1.04, sz * long), Vector3(0.1, 0.68, 0.1), color))
		for s: float in [-1.0, 1.0]:
			pane(room * at(s * 0.84, 1.04, 0, 90.0), Vector3(long * 0.28 - 0.14, 0.64, 0.03))
			pane(room * at(0, 1.04, s * long * 0.14), Vector3(1.56, 0.64, 0.03))
	if cradle:
		for end: float in [-0.36, 0.04]:
			extrude(here * at(0, -0.28, end * long), [Vector2(-1.35, 0.0), Vector2(1.35, 0.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)], 0.24, "timber")


## Two flights of stairs up the inside of a wall at `x`, whose rooms are to the east
## of it: from `z` away to the south to the second floor, and back to the third.
## Returns the hole for each in the floor it comes out on.
const LANES := 4.1

func _two_flights(x: float, z: float, run: float, floors: Array, color: String, rail_color: String) -> Array:
	var far := z - run
	flight(Vector3(x + 1.0, floors[0], z), Vector3(x + 1.0, floors[1], far), 2.0, color, rail_color, [-1])
	flight(Vector3(x + 3.15, floors[1], far), Vector3(x + 3.15, floors[2], z), 1.9, color, rail_color)
	var holes := [[x, x + 2.0, far, z - 1.4], [x + 2.2, x + LANES, far + 1.4, z]]
	guard(holes[0], floors[1], rail_color, ["x0", "z0"])
	guard(holes[1], floors[2], rail_color, ["z1"])
	return holes


## A frame of scaffolding poles with a floor of boards at each of `levels` and rails of
## boards along the sides that are not `open`, with a gate 2 m wide at `gate`.
func _scaffold(x0: float, x1: float, y: float, z0: float, z1: float, levels: Array, open: Array, gate: float) -> void:
	var high: float = levels[-1]
	hollow(TIN, func() -> void:
		var n := maxi(roundi((z1 - z0) / 3.6), 1)
		for i in n + 1:
			for x: float in [x0 + 0.05, x1 - 0.05]:
				block(at(x, y + (high + 1.1) * 0.5, lerpf(z0 + 0.05, z1 - 0.05, float(i) / n)), Vector3(0.09, high + 1.1, 0.09), "yellow"))
	for h: float in levels:
		slab(x0, x1, z0, z1, y + h, "plank", 0.08)
		for side: String in ["x0", "x1"]:
			if open.has(side):
				continue
			for part: Vector2 in [Vector2(z0, gate - 1.0), Vector2(gate + 1.0, z1)]:
				if part.y > part.x:
					for up: float in [0.45, 0.95]:
						block(at(x0 - 0.02 if side == "x0" else x1 + 0.02, y + h + up, (part.x + part.y) * 0.5), Vector3(0.05, 0.16, part.y - part.x), "plank")


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(BASE[0], BASE[1], BASE[2], BASE[3], 5.0,
			[door(-22, 3.0, 2.8), door(0, 3.4, 2.8), door(21, 3.0, 2.8)],
			[door(-11, 3.0, 2.8), door(10.5, 3.0, 2.8)],
			{"wall": "pale", "inner": "cement", "floor": "slate", "roof": "navy", "trim": "orange"})
	for z in [-26.0, -18.0, -4.0, 4.0, 17.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	crates(-150, 0, -27.6)
	crates(-150, 0, 27.8, 180.0)
	bench(-155, 0, 0, 90.0, 3.0)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.0, -151.5]:
			spawn_to(x, z, -147.0, -11.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 10.5, 0.0)
	# Before each door a thick wall, so that nobody can watch it from afar.
	for z in [-22.0, 0.0, 21.0]:
		fill(-137.0, -136.3, -0.3, 2.7, z - 3.6, z + 3.6, "concrete")
		fill(-137.1, -136.2, 2.7, 2.85, z - 3.7, z + 3.7, "orange")
	# The gate house: glass on three sides.
	slab(-123.5, -117.5, -14.5, -9.5, 0.12, "slate", 0.5)
	hollow(SHED, func() -> void:
		storey(-123.5, -117.5, -14.5, -9.5, 0.12, 2.8, "yellow", {
			"w": [door(-12.6)], "e": [win(-12, 3.6, 2.2, 1.0)], "s": [win(-120.5, 4.0, 2.2, 1.0)], "n": [win(-120.5, 4.0, 2.2, 1.0)]}, 0.16))
	lid(-123.5, -117.5, -14.5, -9.5, 2.92, "dark", 0.2, 0.5)
	counter(-119.0, 0.12, -11.4, 2.4, 90, "navy")
	strip_light(-120.5, 2.92, -12, true)
	# The barrier across the road, up.
	for z in [-5.6, 5.6]:
		fill(-119.5, -118.7, -0.2, 1.1, z - 0.5, z + 0.5, "red")
	overhead = true
	strut(Vector3(-119.1, 1.0, 5.6), Vector3(-119.1, 5.6, 2.8), 0.14, "red")
	overhead = false
	container(-127, 0, 11.5, 0, "orange", true)
	container(-124.2, 0, 12.6, 8, "teal")
	container(-124.6, 2.6, 12.2, -4, "red")
	vehicle("truck", Vector3(-129, 0, -26), 40.0, "navy")
	vehicle("van", Vector3(-128.5, 0, 24.5), 160.0, "orange")
	vehicle("bus", Vector3(-119, 0, 26.5), 90.0, "yellow")
	vehicle("lorry", Vector3(-118, 0, -23.5), 268.0, "red")
	crates(-129, 0, -7.4, 80)
	drums(-131, 0, 6.8, 20, ["red", "navy", "yellow"])
	_steel(-112.6, 0, 16.6, 5.0, 1.2, 14)
	_baulks(-113, 0, -8.6, 4.6, 1.3, 80)
	barrier(-110.4, 0, 0, 0, 2.4)
	street_lamp(-140.6, 0, 11, 90)
	lookout(-140, 15, 36, -74)


# ------------------------------------------------------------------ the dock

func _dock() -> void:
	# Its head: a thick wall with the mouth of the tunnel in it and the slope.
	wall_z(-LONG, -WIDE - 0.5, WIDE + 0.5, DOCK, 0.02, "cement", [[-13.5, 3.8, 3.0], [8.5, 7.0, 99.0]], 1.0)
	for side: float in [-1.0, 1.0]:
		fill(-LONG + 0.5, 0, LEDGE - 0.4, 0.02, side * (WIDE - 0.5), side * (WIDE + 0.5), "cement")
		fill(-LONG + 0.5, 0, DOCK, LEDGE, side * 18.5, side * (WIDE - 0.4), "concrete")
		# A step further up, that ships used to be propped from.
		for x: float in ([-54.0, -38.0, -14.0, -2.0] if side < 0.0 else [-68.0, -52.0, -36.0, -12.0]):
			fill(x - 0.5, x + 0.5, LEDGE, -0.6, side * (WIDE - 1.1), side * (WIDE - 0.4), "concrete")
	# From the quay to the ledge ...
	for s: Array in [[-1.0, -70.0], [1.0, -30.0]]:
		var side: float = s[0]
		var x: float = s[1]
		hollow(SHED, func() -> void:
			fill(x - 2.2, x, -0.18, 0.02, side * 20.5, side * 22.5, "steel"))
		flight(Vector3(x + 9.2, LEDGE, side * 21.5), Vector3(x, 0.02, side * 21.5), 2.0, "steel", "yellow", [-side])
		hollow(TIN, func() -> void:
			rail_z(x - 2.26, side * 21.5 - 1.0, side * 21.5 + 1.0, 0.02, "yellow")
			rail_x(side * 20.44, x - 2.2, x, 0.02, "yellow"))
		post(x - 1.9, LEDGE, side * 20.8, -LEDGE - 0.2, 0.2, "steel")
	# ... and from the ledge to the floor.
	for s: Array in [[-1.0, -49.6], [1.0, -13.6]]:
		var side: float = s[0]
		var x: float = s[1]
		hollow(SHED, func() -> void:
			fill(x - 2.0, x, LEDGE - 0.2, LEDGE, side * 16.5, side * 18.5, "steel"))
		flight(Vector3(x + 5.6, DOCK, side * 17.5), Vector3(x, LEDGE, side * 17.5), 2.0, "steel", "yellow", [-side])
		hollow(TIN, func() -> void:
			rail_z(x - 2.06, side * 17.5 - 1.0, side * 17.5 + 1.0, LEDGE, "yellow")
			rail_x(side * 16.44, x - 2.0, x, LEDGE, "yellow"))
		post(x - 1.7, DOCK, side * 16.8, 3.4, 0.2, "steel")
	# Rails round the edge, open where a bridge or a stair goes off.
	for r: Array in [[-1.0, -75.6, -72.3], [-1.0, -69.9, -32.0], [-1.0, -28.0, 0.0], [1.0, -75.6, -46.0], [1.0, -42.2, -32.3], [1.0, -29.9, -14.0], [1.0, -10.0, 0.0]]:
		_edge(Vector3(r[1], 0, r[0] * (WIDE + 0.2)), Vector3(r[2], 0, r[0] * (WIDE + 0.2)))
	for r: Array in [[-23.2, -15.6], [-15.6, -4.6], [12.3, 23.2]]:
		_edge(Vector3(-LONG, 0, r[0]), Vector3(-LONG, 0, r[1]))
	# The slope for lorries, with a bridge over it.
	_edge(Vector3(-107.6, 0, 12.5), Vector3(-97.2, 0, 12.5))
	_edge(Vector3(-91.0, 0, 12.5), Vector3(-LONG, 0, 12.5))
	_edge(Vector3(-107.6, 0, 4.6), Vector3(-97.2, 0, 4.6))
	_edge(Vector3(-91.0, 0, 4.6), Vector3(-LONG - 0.4, 0, 4.6))
	hollow(SHED, func() -> void: slab(-97.0, -91.2, 4.6, 12.4, 0.06, "steel", 0.3))
	_edge(Vector3(-97.0, 0.06, 4.8), Vector3(-97.0, 0.06, 12.2))
	_edge(Vector3(-91.2, 0.06, 4.8), Vector3(-91.2, 0.06, 12.2))
	vehicle("truck", Vector3(-84.0, lerpf(0, DOCK, 24.0 / 32.0) + 0.1, 8.6), 90.0, "yellow", -16.7)

	# The bridge to the bow, wide enough for a lorry.
	hollow(SHED, func() -> void:
		slab(-LONG - 0.4, -59.4, -4.2, 4.2, 0.05, "steel", 0.3)
		for z: float in [-4.26, 4.26]:
			rail_x(z, -LONG + 0.5, -59.4, 0.05, "yellow"))
	for z in [-3.2, 3.2]:
		post(-67.6, DOCK, z, -DOCK - 0.25, 0.6, "yellow")
	marking(Vector3(-68, 0.05, 0), 15.0, 0.16, "line")

	# On the floor: the blocks the ship stands on, and what people work with.
	for x in [-45.0, -37.5, -30.0, -22.5, -15.0, -7.5, 0.0]:
		for z: float in [-7.4, 0.0, 7.4]:
			fill(x - 0.7, x + 0.7, DOCK - 0.1, DOCK + 1.5, z - 0.9, z + 0.9, "concrete")
			fill(x - 0.6, x + 0.6, DOCK + 1.5, -7.2, z - 0.8, z + 0.8, "timber")
	for p: Array in [[-60.0, -11.5, 15.0], [-33.0, -14.4, 80.0], [-6.0, -14.8, 100.0], [-41.0, 14.2, 95.0], [-70.6, 15.4, 0.0]]:
		crates(p[0], DOCK, p[1], p[2], p[0] < -35.0)
	container(-66.5, DOCK, -7.6, 20, "teal", true)
	container(-24.0, DOCK, 15.6, 90, "orange")
	vehicle("forklift", Vector3(-54.6, DOCK, 9.6), 200.0, "yellow")
	vehicle("pickup", Vector3(-62.8, DOCK, 13.2), 110.0, "red")
	_steel(-34.6, DOCK, 15.4, 5.0, 1.0, 90)
	_steel(-18.0, DOCK, -15.6, 5.6, 1.2, 90)
	_baulks(-68.5, DOCK, -19.0, 4.5, 1.2, 0)
	_baulks(-56.0, DOCK, 17.0, 4.0, 1.1, 90)
	reel(-52.0, DOCK, -15.4, 30, 0.9)
	drums(-26.0, DOCK, -14.6, 0, ["red", "navy", "red", "yellow"])
	machine(-45.0, DOCK, -13.6, 2.2, 1.5, 1.3, 0, "green")
	marking(Vector3(-50, DOCK, -11.8), 9.0, 3.0, "water", 12.0)
	marking(Vector3(-12, DOCK, 13.8), 11.0, 2.6, "water", -8.0)
	# Working lights on the ledges.
	for p: Array in [[-46.0, -1.0], [-4.0, 1.0]]:
		wall_lamp(p[0], LEDGE + 3.4, p[1] * (WIDE - 0.55), 0.0 if p[1] < 0.0 else 180.0, 15.0, 1.5, 0.35)
	crate(-6, LEDGE, -21.4, 0.9, 0.9, 5)
	crate(-57.0, LEDGE, 21.6, 0.9, 0.9, 15)
	drum(-38.6, LEDGE, -21.6, "yellow")
	# From the ledges into the engine room, where plates have been taken off.
	for s: Array in [[-1.0, -22.0], [1.0, -40.0]]:
		var side: float = s[0]
		var x: float = s[1]
		hollow(PARTITION, func() -> void:
			fill(x - 1.0, x + 1.0, LEDGE - 0.18, LEDGE + 0.01, side * 10.72, side * 18.7, "steel")
			for off: float in [-1.06, 1.06]:
				rail_z(x + off, minf(side * 11.1, side * 18.5), maxf(side * 11.1, side * 18.5), LEDGE, "yellow"))


## A rail of steel tube along a drop: one can see and shoot between, and not walk
## through.
func _edge(a: Vector3, b: Vector3, color := "yellow") -> void:
	hollow(TIN, func() -> void: rails(a, b, color, color, 8.0))


# ------------------------------------------------------------------ the pumps

func _pumps() -> void:
	# The tunnel: level, up a slope, and into the chamber.
	fill(-79.6, -LONG, DOCK - 0.4, DOCK, -15.4, -11.6, "slate")
	ramp(Vector3(-79.5, DOCK, -13.5), Vector3(-90.2, LEDGE, -13.5), 3.8, "slate", 0.4)
	for z in [-15.55, -11.45]:
		fill(-91.0, -LONG - 0.5, DOCK - 0.6, -0.5, z - 0.15, z + 0.15, "wall")
	overhead = true
	fill(-80.5, -LONG - 0.5, -6.6, -6.2, -15.4, -11.6, "wall")
	ramp(Vector3(-80.5, -6.2, -13.5), Vector3(-91.0, -2.4, -13.5), 3.8, "wall", 0.4)
	overhead = false
	strip_light(-78.4, -6.6, -13.5, false, 9.0, 0.8, 1.0)
	# The chamber.
	var roof := -2.2
	slab(-106, -90.2, -28, -9, LEDGE, "slate", 0.4)
	overhead = true
	fill(-106.4, -90.6, roof, roof + 0.5, -28.4, -8.6, "wall")
	overhead = false
	wall_z(-90.8, -28, -9, LEDGE - 0.2, roof, "wall", [[-13.5, 3.8, 3.6]], 0.4)
	fill(-106.4, -106, LEDGE - 0.4, roof, -28.4, -8.6, "wall")
	fill(-106, -90.6, LEDGE - 0.4, roof, -9, -8.6, "wall")
	fill(-106, -101.2, LEDGE - 0.4, roof, -28.4, -28.0, "wall")
	fill(-98.8, -90.6, LEDGE - 0.4, roof, -28.4, -28.0, "wall")
	for z in [-24.0, -18.6, -12.6]:
		machine(-104.4, LEDGE, z, 3.2, 1.7, 1.9, 90, "teal")
		pipe(Vector3(-104.6, LEDGE + 1.7, z), Vector3(-104.6, roof - 0.5, z), 0.2, "red")
	pipe(Vector3(-104.6, roof - 0.5, -26.6), Vector3(-104.6, roof - 0.5, -10.2), 0.28, "red")
	pipe(Vector3(-91.7, LEDGE + 0.4, -27.4), Vector3(-91.7, LEDGE + 0.4, -17.6), 0.4, "navy")
	column(-98.4, -19.4, LEDGE, roof, 0.9, "concrete")
	crates(-94.6, LEDGE, -24.6, 80, false)
	lockers(-96.6, LEDGE, -9.6, 3.0, 180, "yellow", 1.9)
	drums(-95.4, LEDGE, -17.6, 0, ["navy", "navy", "red"])
	strip_light(-101, roof, -15.0, false, 12.0, 0.9, 1.1)
	strip_light(-96, roof, -23.6, true)
	# The stair up into the pump house.
	flight(Vector3(-100, LEDGE, -26.0), Vector3(-100, 0.15, -35.5), 2.4, "steel", "steel", [])
	for x in [-101.35, -98.65]:
		fill(x - 0.15, x + 0.15, LEDGE - 0.4, -0.45, -35.8, -28.4, "wall")
		fill(x - 0.15, x + 0.15, LEDGE, roof, -28.0, -25.9, "wall")
	fill(-101.2, -98.8, -1.4, -0.45, -35.8, -35.5, "wall")
	overhead = true
	fill(-101.2, -98.8, -1.4, -0.45, -29.5, -28.0, "wall")
	overhead = false
	# The pump house.
	slab(-108, -91, -46, -28, 0.15, "cement", 0.6, [[-101.2, -98.8, -35.5, -29.5]])
	storey(-108, -91, -46, -28, 0.15, 4.4, "concrete", {
		"w": [win(-42, 2.4, 2.4), win(-37, 2.4, 2.4), win(-32, 2.4, 2.4)],
		"e": [door(-42.6, 2.4, 2.6), win(-37, 3.0, 2.4), win(-31.6, 2.4, 2.4)],
		"s": [door(-105.4), win(-101, 3.0, 2.4), win(-95.6, 3.0, 2.4)],
		"n": [door(-94.0, 2.4, 2.6), win(-105, 2.2, 2.4)]}, 0.4, "slate")
	gable(-108, -91, -46, -28, 4.55, 2.2, false, "teal", "concrete")
	rail_z(-101.26, -35.5, -29.4, 0.15, "yellow")
	rail_z(-98.74, -35.5, -29.4, 0.15, "yellow")
	rail_x(-29.44, -101.2, -98.8, 0.15, "yellow")
	machine(-105.0, 0.15, -39.4, 3.4, 2.0, 1.8, 90, "green")
	machine(-94.4, 0.15, -36.4, 3.0, 1.4, 1.6, 90, "green")
	pipe(Vector3(-105.0, 1.9, -37.8), Vector3(-105.0, 1.9, -32.0), 0.26, "red")
	pipe(Vector3(-105.0, 0.1, -32.0), Vector3(-105.0, 2.1, -32.0), 0.26, "red")
	lockers(-98.0, 0.15, -45.2, 3.0, 0, "navy", 2.0)
	_hung(-100, 4.55, -41, 6.65, 13.0)
	_hung(-96, 4.55, -32, 5.85)


# ------------------------------------------------------------------ the ship, below

func _hull() -> void:
	# The double bottom and the sides of the engine room.
	hollow(0.03, func() -> void:
		fill(-48, 0, -7.2, LEDGE - 0.1, -BEAM, BEAM, "red")
		fill(-48, 0, LEDGE - 0.1, LEDGE, -BEAM + 0.3, BEAM - 0.3, "steel"))
	hollow(0.02, func() -> void:
		wall_x(-BEAM + 0.15, -48, 48, LEDGE - 0.1, -2.2, "red", [[-22, 2.0, 2.5], [40, 2.0, 2.5], gap(8, 3.0, 2.8, 1.3)], 0.3)
		fill(-48, 48, -2.2, -0.3, -BEAM, -BEAM + 0.3, "navy")
		# Both ends of it, blunt, with the propeller under them.
		var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
		for piece: Array in [[-1.25, 1.9, "navy", 60.0, 5.6, 57.6, 8.6], [-2.9, 1.4, "red", 60.0, 5.6, 57.6, 8.6], [-5.4, 3.6, "red", 54.0, 3.0, 52.6, 7.2]]:
			var a: float = piece[3]
			var b: float = piece[4]
			var c: float = piece[5]
			var d: float = piece[6]
			extrude(Transform3D(Basis.IDENTITY, Vector3(0, piece[0], 0)) * up, [Vector2(-48, -BEAM), Vector2(-48, BEAM), Vector2(-c, d), Vector2(-a, b), Vector2(-a, -b), Vector2(-c, -d)], piece[1], piece[2]))
	hollow(0.0, func() -> void:
		pipe(Vector3(-53.5, -6.3, 0), Vector3(-55.6, -6.3, 0), 0.24, "steel")
		lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-55.8, -6.3, 0)), [Vector2(0.42, -0.4), Vector2(0.42, 0.3), Vector2(0.1, 0.7)], 8, "yellow"))
	for i in 4:
		var turn := Transform3D(Basis(Vector3.RIGHT, TAU * (i + 0.5) / 4.0), Vector3(-55.8, -6.3, 0))
		block(turn * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, 1.2, 0)), Vector3(0.12, 1.7, 0.95), "yellow")
	hollow(PARTITION, func() -> void: fill(-58.8, -57.0, -8.4, -3.6, -0.16, 0.16, "red"))

	# The engine room: two engines a side, a bridge between them, and a workshop
	# behind a bulkhead at the end.
	hollow(PARTITION, func() -> void:
		wall_z(-34.0, -10.7, 10.7, LEDGE, -0.3, "steel", [door(-5.6, 1.8, 2.4), door(4.2, 1.8, 2.4)], 0.16)
		fill(-48, -47.8, LEDGE, -0.3, -10.7, 10.7, "steel"))
	for z: float in [-5.0, 5.0]:
		_engine(-10.0, LEDGE, z)
	for x in [-24.0, -12.0, 0.0]:
		for z: float in [-8.6, 8.6]:
			if x != -24.0 or z < 0.0:
				hollow(PARTITION, func() -> void: fill(x - 0.2, x + 0.2, LEDGE, -0.3, z - 0.2, z + 0.2, "steel"))
	hollow(PARTITION, func() -> void:
		slab(-20.4, 0, -1.0, 1.0, -3.0, "steel", 0.12)
		for z in [-1.06, 1.06]:
			rail_x(z, -20.4, 0, -3.0, "yellow", [], 0.9))
	flight(Vector3(-25.2, LEDGE, 0), Vector3(-20.4, -3.0, 0), 1.8, "steel", "yellow")
	machine(-30.6, LEDGE, -7.6, 3.6, 2.2, 1.7, 0, "green")
	machine(-30.6, LEDGE, 2.4, 2.8, 1.8, 1.5, 90, "navy")
	lockers(-27.0, LEDGE, -10.3, 4.0, 0, "red", 2.1, 0.6)
	pipe(Vector3(-33.6, -1.0, -9.6), Vector3(0, -1.0, -9.6), 0.24, "green")
	pipe(Vector3(-33.6, -1.4, 8.0), Vector3(0, -1.4, 8.0), 0.18, "yellow")
	# The workshop.
	counter(-37.4, LEDGE, -9.6, 4.0, 0, "steel")
	rack(-46.8, LEDGE, -4.0, 6.0, 90, 2.6, 0.9, "yellow", 2)
	crates(-44.4, LEDGE, 7.6, 20)
	reel(-38.0, LEDGE, -0.6, 60, 0.7)
	drums(-46.0, LEDGE, 2.4, 0, ["red", "red", "navy"])
	strip_light(-41, -0.3, 1.0, false, 11.0, 0.9, 1.0)
	strip_light(-27, -0.3, 4.0, true)
	strip_light(-10, -0.3, -9.0, true)
	strip_light(-6, -0.3, 1.8, true, 13.0, 0.9, 1.0)
	# Up to the cars.
	flight(Vector3(-24.0, LEDGE, 9.7), Vector3(-33.4, 0, 9.7), 2.0, "steel", "yellow", [-1])


## An engine as large as a lorry. Nothing goes through it.
func _engine(x: float, y: float, z: float) -> void:
	fill(x - 4.6, x + 4.6, y, y + 1.0, z - 1.5, z + 1.5, "dark")
	fill(x - 4.2, x + 4.2, y + 1.0, y + 2.6, z - 1.1, z + 1.1, "green")
	for i in 6:
		detail(at(x - 3.5 + i * 1.4, y + 2.75, z), Vector3(0.9, 0.5, 1.5), "steel")
		for s: float in [-1.0, 1.0]:
			detail(at(x - 3.5 + i * 1.4, y + 1.7, z + s * 1.12), Vector3(0.8, 0.8, 0.08), "dark")
	hollow(SHED, func() -> void: lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x - 4.9, y + 1.2, z)), [Vector2(1.0, -0.2), Vector2(1.0, 0.2)], 12, "yellow"))
	pipe(Vector3(x + 2.0, y + 2.6, z), Vector3(x + 2.0, -0.3, z), 0.4, "steel")


# ------------------------------------------------------------------ the car deck

func _car_deck() -> void:
	hollow(0.015, func() -> void:
		slab(-48, 0, -BEAM, BEAM, 0, "dark", 0.3, [[-33.4, -27.2, 8.7, 10.7], [27.2, 33.4, -10.7, -8.7]]))
	# The sides, with ports to look out of and doors for the gangways.
	hollow(0.012, func() -> void:
		wall_x(-BEAM + 0.1, -48, 48, 0, 4.9, "sky", [door(-30, 3.0, 3.0), door(12, 3.0, 3.0)]
				+ [gap(-43, 3.4, 3.0, 1.2), gap(-37, 3.4, 3.0, 1.2), gap(-23, 3.4, 3.0, 1.2), gap(-17, 3.4, 3.0, 1.2), gap(-11, 3.4, 3.0, 1.2), gap(-2, 3.4, 3.0, 1.2), gap(4, 3.4, 3.0, 1.2), gap(19, 3.4, 3.0, 1.2), gap(37, 3.4, 3.0, 1.2), gap(43, 3.4, 3.0, 1.2)], 0.2))
	detail(at(0, 4.2, -BEAM), Vector3(96.0, 0.5, 0.06), "yellow")
	# The bow: a bulwark round it that is open in the middle.
	hollow(0.012, func() -> void:
		for s: float in [-1.0, 1.0]:
			for l: Array in [[Vector3(-48, 0, s * 10.9), Vector3(-57.5, 0, s * 8.5)], [Vector3(-57.5, 0, s * 8.5), Vector3(-59.9, 0, s * 5.5)]]:
				var a: Vector3 = l[0]
				var b: Vector3 = l[1]
				block(at((a.x + b.x) * 0.5, 0.6, (a.z + b.z) * 0.5, rad_to_deg(atan2(b.x - a.x, b.z - a.z))), Vector3(0.16, 1.2, a.distance_to(b)), "navy")
			fill(-59.95, -59.8, 0, 1.2, s * 4.3, s * 5.5, "navy")
			# Pillars where the deck above ends.
			fill(-51.8, -51.4, 0, 4.9, s * 8.6 - 0.2, s * 8.6 + 0.2, "sky"))
	# The casing in the middle: the stair to the saloon, and the uptakes behind it.
	hollow(PARTITION, func() -> void:
		fill(-11.9, 0, 0, 4.9, -1.5, 1.5, "yellow")
		for z in [-1.26, 1.26]:
			fill(-20.4, -11.9, 0, 4.9, z - 0.06, z + 0.06, "yellow"))
	flight(Vector3(-20.4, 0, 0), Vector3(-12.0, SALOON, 0), 2.4, "steel", "steel", [])
	hollow(PARTITION, func() -> void:
		rail_x(8.64, -33.4, -27.2, 0, "yellow")
		rail_z(-27.14, 8.6, 10.7, 0, "yellow")
		for x in [-44.0, -36.0, -26.0, -8.0]:
			for z: float in [-5.8, 5.8]:
				fill(x - 0.2, x + 0.2, 0, 4.9, z - 0.2, z + 0.2, "sky"))
	for z in [-5.8, 5.8]:
		marking(Vector3(-24, 0, z), 46.0, 0.12, "line")
	for z: float in [-2.6, 2.6]:
		marking(Vector3(-24, 0, z), 46.0, 0.12, "line_yellow")
	# The lanes, as they were left.
	for c: Array in [["van", -36.6, -8.2, 92, "yellow"], ["estate", -22.6, -8.4, 90, "teal"], ["lorry", -6.0, -8.2, 90, "green"],
			["lorry", -39.4, 4.2, 90, "navy"], ["bus", -17.6, 5.2, 90, "red"], ["car", -6.4, 4.0, 88, "yellow"],
			["car", -28.6, -3.9, 268, "red"], ["van", -45.4, 8.6, 97, "green"]]:
		vehicle(c[0], Vector3(c[1], 0, c[2]), c[3], c[4])
	crates(-1.6, 0, 9.4, 0, false)
	pallet(-36.6, 0, -4.4, 10, 1.3)
	# Gangways from both quays.
	for g: Array in [[-1.0, -30.0], [1.0, -12.0]]:
		var side: float = g[0]
		var x: float = g[1]
		hollow(PARTITION, func() -> void:
			fill(x - 1.5, x + 1.5, -0.2, 0.05, side * (BEAM - 0.2), side * (WIDE - 0.4), "steel")
			for off: float in [-1.56, 1.56]:
				rail_z(x + off, minf(side * (BEAM + 0.1), side * (WIDE + 0.4)), maxf(side * (BEAM + 0.1), side * (WIDE + 0.4)), 0.05, "yellow"))
	strip_light(-40, 4.9, 0, true, 14.0, 0.5, 1.1)
	strip_light(-24, 4.9, -5.0, true)
	strip_light(-5, 4.9, 4.0, true, 13.0, 0.5, 1.1)


# ------------------------------------------------------------------ the saloon

func _saloon() -> void:
	hollow(0.015, func() -> void:
		slab(-52, 0, -BEAM, BEAM, SALOON, "green", 0.3, [[-17.6, -12.0, -1.2, 1.2]]))
	hollow(TIN, func() -> void:
		rail_x(-BEAM + 0.06, -52, 52, SALOON, "sky", [[-38, 2.6], [44, 2.2]])
		rail_z(-51.94, -BEAM + 0.12, BEAM - 0.12, SALOON, "sky")
		for x in [-40.0, -30.0, -20.0, -10.0, 0.0]:
			for z: float in [-8.9, 8.9]:
				fill(x - 0.08, x + 0.08, SALOON, SUN - 0.3, z - 0.08, z + 0.08, "sky"))
	hollow(PARTITION, func() -> void:
		wall_x(-7.5, -39.8, 39.8, SALOON, SUN - 0.3, "yellow", [door(-34.4, 1.8), door(-9.6, 1.8), door(16.0, 1.8), door(34.4, 1.8)]
				+ [win(-30.6, 3.4, 2.4, 0.95), win(-18.0, 3.4, 2.4, 0.95), win(-13.4, 3.4, 2.4, 0.95)] + [win(12.0, 3.4, 2.4, 0.95)] + row(20.0, 30.6, 3, win(0, 3.8, 2.4, 0.95)), 0.2)
		wall_z(-39.9, -7.6, 7.6, SALOON, SUN - 0.3, "yellow", [door(-5.6, 1.8), win(-1.8, 3.8, 2.4, 0.95), win(2.6, 3.8, 2.4, 0.95), door(6.2, 1.8)], 0.2)
		# The cafe at the end, the lounge in the middle.
		wall_z(-22.0, -7.4, 7.4, SALOON, SUN - 0.3, "teal", [door(-4.4, 1.9), win(0.0, 3.6, 2.4, 0.95), door(4.6, 1.9)], 0.12)
		rail_x(-1.26, -17.6, -12.0, SALOON, "teal")
		rail_x(1.26, -17.6, -12.0, SALOON, "teal")
		rail_z(-17.66, -1.32, 1.32, SALOON, "teal"))
	for t: Array in [[-36.0, -4.4, 0.0], [-32.0, -1.0, 90.0], [-36.2, 2.4, 0.0], [-31.0, 4.8, 0.0], [-27.6, 1.4, 90.0]]:
		table(t[0], SALOON, t[1], 1.8, t[2], 0.9)
	counter(-26.4, SALOON, -5.4, 5.0, 0, "red")
	lockers(-26.4, SALOON, -7.1, 4.6, 0, "navy", 2.0, 0.5)
	for b: Array in [[-19.4, 6.4, 180.0], [-14.6, 6.4, 180.0], [-19.8, -6.4, 0.0], [-9.2, 4.2, 90.0], [-6.2, 4.2, 270.0], [-6.4, -2.6, 90.0], [-3.4, -2.6, 270.0]]:
		bench(b[0], SALOON, b[1], b[2], 2.4)
	hollow(TIN, func() -> void: fill(-2.6, 0, SALOON, SALOON + 1.25, -0.8, 0.8, "red"))
	planter(-9.4, SALOON, 0.0, 2.2, 90, "hedge", 0.6)
	strip_light(-31, SUN - 0.3, 0, true, 13.0, 0.5, 1.2)
	strip_light(-14, SUN - 0.3, 4.0, true)
	strip_light(-8, SUN - 0.3, 0.0, true, 14.0, 0.5, 1.2)
	# The deck before it: winches, and stairs to the sun deck on either side.
	for z: float in [-7.6, 7.6]:
		flight(Vector3(-50.6, SALOON, z), Vector3(-44.0, SUN, z), 1.8, "steel", "sky")
	hollow(SHED, func() -> void:
		for z: float in [-2.6, 2.6]:
			lathe(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-47.4, SALOON + 0.62, z)), [Vector2(0.6, -0.8), Vector2(0.6, 0.8)], 10, "red"))
	crate(-42.0, SALOON, 0.4, 1.0, 1.0, 8)
	lockers(-24.0, SALOON, 7.95, 3.0, 0, "sky", 1.0, 0.6)
	lockers(-5.0, SALOON, -7.95, 3.0, 0, "sky", 1.0, 0.6)
	# In the middle an inner stair to the sun deck.
	flight(Vector3(3.2, SALOON, -6.5), Vector3(-3.2, SUN, -6.5), 1.8, "steel", "teal", [1])
	# The bridge from the stairs on the quay.
	hollow(PARTITION, func() -> void:
		fill(-45.1, -42.9, SALOON - 0.24, SALOON + 0.01, BEAM - 0.1, 27.4, "steel")
		rail_z(-45.16, BEAM, 27.4, SALOON, "yellow")
		rail_z(-42.84, BEAM, 25.4, SALOON, "yellow")
		rail_x(27.46, -45.2, -42.9, SALOON, "yellow"))
	flight(Vector3(-34.6, 0, 26.4), Vector3(-42.9, SALOON, 26.4), 1.9, "steel", "yellow")
	post(-44.0, 0, 26.6, SALOON - 0.24, 0.5, "yellow")


# ------------------------------------------------------------------ the sun deck and the bridge

func _sun_deck() -> void:
	hollow(0.015, func() -> void:
		slab(-44, 0, -9.2, 9.2, SUN, "green", 0.3, [[-3.2, 1.2, -7.4, -5.6], [-1.2, 3.2, 5.6, 7.4]]))
	hollow(TIN, func() -> void:
		rail_x(-7.46, -3.2, 1.3, SUN, "yellow")
		rail_x(-5.54, -3.2, 1.3, SUN, "yellow")
		rail_z(1.26, -7.4, -5.6, SUN, "yellow"))
	_edge(Vector3(-44, SUN, -9.1), Vector3(44, SUN, -9.1), "sky")
	_edge(Vector3(-43.9, SUN, -6.5), Vector3(-43.9, SUN, 6.5), "sky")
	# Cabins, with the bridge on top of them: glass all round.
	hollow(PARTITION, func() -> void:
		storey(-38, -25, -4.8, 4.8, SUN, 3.1, "red", {
			"w": [win(-2.4, 2.6, 2.3, 1.0), win(2.4, 2.6, 2.3, 1.0)],
			"e": [door(0, 1.8), win(-3.2, 1.8, 2.3, 1.0), win(3.2, 1.8, 2.3, 1.0)],
			"s": [door(-34.4, 1.8), win(-30.2, 2.6, 2.3, 1.0)],
			"n": [door(-28.0, 1.8), win(-32.8, 2.6, 2.3, 1.0)]}, 0.16)
		slab(-38.6, -24.6, -5.2, 5.2, BRIDGE, "dark", 0.3, [[-32.8, -28.4, -0.95, 0.95]])
		storey(-38.4, -25, -4.9, 4.9, BRIDGE, 2.7, "red", {
			"w": [win(0, 9.0, 2.3, 1.0)],
			"e": [door(-2.8, 1.8), win(1.6, 5.2, 2.3, 1.0)],
			"s": [door(-36.2, 1.8), win(-30.0, 8.6, 2.3, 1.0)],
			"n": [door(-36.2, 1.8), win(-30.0, 8.6, 2.3, 1.0)]}, 0.16)
		lid(-38.4, -25, -4.9, 4.9, BRIDGE + 2.7, "navy", 0.2, 0.4)
		# The wings, a ladder up to each, and a balcony at the back.
		for s: float in [-1.0, 1.0]:
			fill(-38.6, -34.0, BRIDGE - 0.3, BRIDGE, s * 5.2, s * 8.4, "dark")
			rail_x(s * 8.34, -38.6, -34.0, BRIDGE, "red")
			rail_z(-38.54, minf(s * 4.9, s * 8.4), maxf(s * 4.9, s * 8.4), BRIDGE, "red")
			rail_z(-34.06, minf(s * 4.9, s * 8.4), maxf(s * 4.9, s * 8.4), BRIDGE, "red", [[s * 6.6, 1.1]])
			fill(-37.0, -36.8, SUN, BRIDGE - 0.3, s * 7.9 - 0.1, s * 7.9 + 0.1, "red")
		fill(-24.6, -22.8, BRIDGE - 0.3, BRIDGE, -4.4, 4.4, "dark")
		rail_z(-22.86, -4.4, 4.4, BRIDGE, "red")
		rail_x(-4.34, -24.9, -22.9, BRIDGE, "red")
		rail_x(4.34, -24.9, -22.9, BRIDGE, "red")
		guard([-32.8, -28.4, -0.95, 0.95], BRIDGE, "yellow", ["x0"]))
	for s: float in [-1.0, 1.0]:
		ladder(Vector3(-33.96, SUN, s * 6.6), BRIDGE, Vector3.RIGHT, "steel")
	flight(Vector3(-26.8, SUN, 0), Vector3(-32.8, BRIDGE, 0), 1.9, "steel", "yellow")
	machine(-37.4, BRIDGE, 0.0, 5.4, 1.05, 0.8, 90, "navy")
	lockers(-26.0, BRIDGE, 3.0, 2.4, 90, "navy", 1.0, 0.6)
	lockers(-37.4, SUN, 0.0, 3.0, 90, "teal", 2.0, 0.6)
	table(-35.2, SUN, 3.4, 1.8)
	crate(-26.0, SUN, -3.9, 0.9, 0.9, 5)
	strip_light(-30, BRIDGE + 2.7, 2.6, true, 10.0, 0.3, 1.0)
	strip_light(-35, BRIDGE - 0.3, -2.4, false)
	overhead = true
	mast(-31.6, BRIDGE + 2.9, 0, 5.0, 1.2, "yellow")
	overhead = false
	# The funnel, lifeboats, vents and seats.
	hollow(SHED, func() -> void:
		lathe(Transform3D(Basis.from_scale(Vector3(1.5, 1.0, 1.0)), Vector3(-15.0, SUN, 0)), [Vector2(2.0, 0.0), Vector2(1.8, 4.6)], 12, "red")
		lathe(Transform3D(Basis.from_scale(Vector3(1.5, 1.0, 1.0)), Vector3(-15.0, SUN + 4.6, 0)), [Vector2(1.9, 0.0), Vector2(1.85, 1.3)], 12, "black"))
	for b: Array in [[-18.4, -7.4], [-9.6, -7.4], [-20.4, 7.4], [-11.6, 7.4]]:
		_lifeboat(b[0], b[1])
	for v: Array in [[-22.0, -2.6], [-8.4, 2.4], [-41.0, 0.0], [-5.6, -1.8]]:
		hollow(TIN, func() -> void:
			lathe(at(v[0], SUN, v[1]), [Vector2(0.42, 0.0), Vector2(0.42, 1.3)], 10, "yellow")
			lathe(Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(v[0], SUN + 1.45, v[1])), [Vector2(0.45, -0.4), Vector2(0.72, 0.5)], 10, "yellow"))
	for b: Array in [[-24.0, 6.2, 0.0], [-8.0, -3.4, 0.0]]:
		bench(b[0], SUN, b[1], b[2], 2.4)
	lockers(-4.6, SUN, 8.2, 2.6, 0, "sky", 1.0, 0.7)
	lockers(-40.0, SUN, -7.6, 2.6, 90, "sky", 1.0, 0.7)


func _lifeboat(x: float, z: float) -> void:
	hollow(0.006, func() -> void:
		lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.9, 1.0, 1.0)), Vector3(x, SUN + 1.25, z)), [Vector2(0.35, -2.9), Vector2(1.05, -1.9), Vector2(1.05, 1.9), Vector2(0.35, 2.9)], 10, "orange"))
	detail(at(x, SUN + 1.25, z), Vector3(4.4, 0.14, 2.16), "black")
	for off: float in [-1.5, 1.5]:
		block(at(x + off, SUN + 0.2, z), Vector3(0.2, 0.42, 1.5), "dark")
		detail(at(x + off, SUN + 1.4, z + signf(z) * 1.2), Vector3(0.14, 2.8, 0.14), "dark")


# ------------------------------------------------------------------ the crane

## It stands in the middle, on both quays. Everybody can be seen from up there, and
## everybody can see who is up there.
func _crane() -> void:
	hollow(PARTITION, func() -> void:
		for sx: float in [-1.0, 1.0]:
			fill(sx * 6.4 - 1.4, sx * 6.4 + 1.4, 0.1, 1.2, 29.2, 30.8, "dark")
			block(between(Vector3(sx * 6.4, 0.9, 30.0), Vector3(sx * 2.5, 16.6, 30.0)), Vector3(1.0, 15.9, 1.1), "yellow")
			overhead = true
			fill(0.0, sx * 5.0, 6.9, 7.4, 29.75, 30.25, "yellow")
			overhead = false
		# The bridge: a floor between two girders.
		fill(-2.2, 2.2, CRANE - 0.2, CRANE, 0, 37.0, "dark")
		for sx: float in [-1.0, 1.0]:
			fill(sx * 2.2, sx * 2.8, CRANE - 1.8, CRANE, 0, 37.0, "yellow")
			wall_z(sx * 2.5, 0, 37.0, CRANE, CRANE + 1.05, "yellow", [[4.8, 1.1, 9.0]] if sx < 0.0 else [], 0.6)
		# The hoist, with a way through on one side.
		fill(-2.2, 0.2, CRANE, CRANE + 2.6, 0, 3.4, "red")
		fill(-0.8, 0.8, 13.2, 14.4, 0, 0.8, "red"))
	for sx: float in [-0.5, 0.5]:
		detail(at(sx, 16.1, 0.3), Vector3(0.06, 3.6, 0.06), "black")
	detail(at(0, CRANE - 1.85, 20), Vector3(5.6, 0.1, 0.4), "black")
	machine(1.0, CRANE, 12.0, 1.6, 1.1, 1.4, 90, "navy")
	machine(-1.2, CRANE, 24.0, 1.6, 1.1, 1.4, 270, "navy")
	crate(1.4, CRANE, 32.0, 0.9, 0.9, 5)
	# The driver's cab under it.
	var cab := at(-3.9, CRANE - 2.9, 20.0)
	overhead = true
	hollow(TIN, func() -> void:
		block(cab * at(0, -1.2, 0), Vector3(2.0, 0.12, 2.4), "dark")
		block(cab * at(0, 1.1, 0), Vector3(2.0, 0.12, 2.4), "red")
		block(cab * at(0.95, 0, 0), Vector3(0.1, 2.2, 2.4), "red"))
	overhead = false
	pane(cab * at(-0.98, -0.05, 0, 90), Vector3(2.3, 2.1, 0.03))
	for sz: float in [-1.18, 1.18]:
		pane(cab * at(-0.05, -0.05, sz), Vector3(1.8, 2.1, 0.03))
	# The stairs, five flights with a landing at each end.
	var levels := [0.0, 3.6, 7.2, 10.8, 14.4, CRANE]
	stairwell(Vector3(-1.1, 0, 42.4), levels, 5.4, 1.9, 2.2, -1, "steel", "yellow", 1.8)
	hollow(TIN, func() -> void:
		for i in range(1, 6):
			var y: float = levels[i]
			if i % 2 == 0:
				rail_x(44.26, -2.17, 2.17, y, "yellow")
			elif i < 5:
				rail_x(35.14, -2.17, 2.17, y, "yellow")
			var z0 := 42.4 if i % 2 == 0 else 35.2
			for x in [-2.11, 2.11]:
				if i < 5:
					rail_z(x, z0, z0 + 1.8, y, "yellow")
		rail_x(37.06, 0.0, 2.2, CRANE, "yellow")
		for x in [-2.36, 2.36]:
			for z in [35.2, 44.2]:
				fill(x - 0.12, x + 0.12, 0, 16.2 if z < 40.0 else 15.4, z - 0.12, z + 0.12, "dark"))
	# A ladder from the sun deck.
	ladder(Vector3(-2.84, SUN, 4.8), CRANE, Vector3.LEFT, "steel")
	# The rails it runs on, let into the quay.
	for z in [29.7, 30.3]:
		marking(Vector3(-46, 0, z), 92.0, 0.1, "stone")
		marking(Vector3(34, 0, z), 68.0, 0.1, "stone")
	light_up(Vector3(0, CRANE - 2.2, 10), 26.0, 0.0, 1.6, Color(0.9, 0.95, 1.0), Vector3(1.2, 0.2, 0.6))


# ------------------------------------------------------------------ the plate shop

func _plate_shop() -> void:
	var y := 0.06
	slab(-66, -16, -80, -42, y, "wall", 0.5)
	var low := PLATES - 0.2 - y
	hollow(SHED, func() -> void:
		storey(-66, -16, -80, -42, y, low, "teal", {
			"n": [[-58.0, 6.0, 4.2], win(-50.0, 5.0, 3.2, 1.0), door(-42.0, 2.0), win(-33.0, 5.0, 3.2, 1.0), [-24.0, 6.0, 4.2]],
			"s": [[-52.0, 6.0, 4.2], win(-43.0, 5.0, 3.2, 1.0), win(-35.0, 5.0, 3.2, 1.0), door(-28.0, 2.0), win(-21.6, 4.0, 3.2, 1.0)],
			"w": [[-61.0, 6.0, 4.2], win(-71.0, 5.0, 3.2, 1.0), door(-49.0, 2.0)],
			"e": [[-66.0, 6.0, 4.2], win(-74.6, 4.0, 3.2, 1.0), door(-46.6, 2.0)],
		}, 0.2)
		storey(-66, -16, -80, -42, PLATES - 0.2, 5.6, "teal", {
			"n": row(-61.0, -45.0, 3, win(0, 4.2, 3.0, 1.2)) + [door(-38.0, 2.4, 2.8)] + row(-31.0, -21.0, 2, win(0, 4.2, 3.0, 1.2)),
			"s": row(-61.0, -21.0, 6, win(0, 4.6, 3.4, 1.6)),
			"w": [win(-75.0, 4.2, 3.0, 1.2), win(-68.0, 4.2, 3.0, 1.2), win(-58.0, 4.2, 3.0, 1.2), win(-48.0, 4.2, 3.0, 1.2)],
			"e": [win(-74.0, 4.2, 3.4, 1.6), win(-64.0, 4.2, 3.4, 1.6), door(-49.0, 2.0, 2.5)],
		}, 0.2))
	gable(-66, -16, -80, -42, PLATES + 5.4, 3.0, true, "dark", "teal", 0.2)
	# The upper floor goes along the north and the west side.
	hollow(PARTITION, func() -> void:
		slab(-65.8, -16.2, -53, -42.2, PLATES, "steel", 0.2)
		slab(-65.8, -56, -79.8, -53, PLATES, "steel", 0.2)
		rail_x(-53.06, -56.0, -16.2, PLATES, "yellow", [[-36.0, 2.0]])
		rail_z(-55.94, -79.8, -53.0, PLATES, "yellow", [[-73.0, 2.0]])
		for x in [-56.0, -46.0, -36.4, -27.0, -17.0]:
			fill(x - 0.2, x + 0.2, y, PLATES - 0.2, -53.0, -52.6, "steel")
		for z in [-62.5, -71.4, -79.4]:
			fill(-56.4, -56.0, y, PLATES - 0.2, z - 0.2, z + 0.2, "steel")
		# Landings for the stairs.
		fill(-37.0, -35.0, PLATES - 0.2, PLATES, -55.2, -53.0, "steel")
		rail_z(-37.06, -55.2, -53.0, PLATES, "yellow")
		rail_x(-55.26, -37.0, -35.0, PLATES, "yellow"))
	flight(Vector3(-26.6, y, -54.2), Vector3(-35.0, PLATES, -54.2), 2.0, "steel", "yellow")
	flight(Vector3(-47.4, y, -73.0), Vector3(-55.8, PLATES, -73.0), 2.0, "steel", "yellow")
	# A stair outside to the east door, and the bridge to the saloon.
	hollow(PARTITION, func() -> void:
		fill(-16.0, -13.6, PLATES - 0.2, PLATES, -50.4, -47.6, "steel")
		rail_z(-13.66, -50.4, -47.6, PLATES, "yellow")
		rail_x(-47.66, -15.9, -13.7, PLATES, "yellow")
		fill(-39.2, -36.8, PLATES - 0.24, PLATES, -42.0, -BEAM + 0.1, "steel")
		for x in [-39.26, -36.74]:
			rail_z(x, -41.9, -BEAM - 0.02, PLATES, "yellow")
		for z in [-40.0, -26.0]:
			for x in [-38.9, -37.1]:
				fill(x - 0.15, x + 0.15, -0.2, PLATES - 0.24, z - 0.15, z + 0.15, "yellow"))
	flight(Vector3(-14.8, 0, -58.8), Vector3(-14.8, PLATES, -50.4), 2.0, "steel", "yellow", [1, -1])
	post(-13.9, 0, -47.9, PLATES - 0.2, 0.24, "steel")

	# The shop floor: rolls, a press, a cutting table, welding bays, half a bulkhead.
	machine(-44.0, y, -62.0, 6.0, 1.9, 2.2, 0, "green")
	hollow(0.0, func() -> void:
		for h: float in [2.15, 2.6]:
			lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-44.0, y + h, -62.0)), [Vector2(0.24, -2.6), Vector2(0.24, 2.6)], 8, "steel"))
	machine(-22.0, y, -60.0, 2.6, 3.4, 2.4, 270, "yellow")
	machine(-40.0, y, -76.6, 4.0, 1.4, 1.8, 0, "navy")
	_steel(-50.6, y, -57.0, 5.0, 1.0, 90)
	_steel(-33.6, y, -64.6, 5.4, 0.9, 90)
	_steel(-30.0, y, -73.6, 4.6, 1.3, 0)
	_steel(-19.6, y, -72.0, 5.0, 1.0, 0)
	for x in [-62.0, -57.0]:
		hollow(TIN, func() -> void: wall_z(x + 2.4, -52.6, -46.0, y, y + 2.2, "yellow", [], 0.1))
	tint = GlassPane.GREEN
	pane(at(-52.0, y + 1.3, -49.0, 90), Vector3(4.0, 2.0, 0.03))
	tint = GlassPane.AMBER
	pane(at(-46.0, y + 1.3, -48.0, 90), Vector3(4.0, 2.0, 0.03))
	tint = GlassPane.CLEAR
	table(-49.0, y, -47.4, 2.4, 90)
	table(-60.6, y, -48.2, 2.4, 90)
	crates(-33.0, y, -46.0, 0)
	pallet(-25.4, y, -67.4, 10, 1.3)
	crates(-50.6, y, -66.4, 30)
	crates(-61.6, y, -76.4, 90)
	rack(-38.0, y, -44.0, 6.0, 0, 3.4, 1.0, "orange", 3)
	drums(-19.0, y, -53.0, 0, ["red", "navy", "red", "navy", "yellow"])
	vehicle("forklift", Vector3(-28.6, y, -58.4), 40.0, "orange")
	vehicle("lorry", Vector3(-58.0, y, -66.6), 0.0, "sky")
	# Frames for the next ship, standing in a row.
	for i in 3:
		var x := -42.0 + i * 2.6
		hollow(0.0, func() -> void:
			fill(x - 0.08, x + 0.08, y, y + 0.5, -72.4, -67.4, "red")
			for z: float in [-72.2, -67.6]:
				fill(x - 0.08, x + 0.08, y + 0.5, y + 3.0, z - 0.25, z + 0.25, "red"))
	# The travelling crane under the roof.
	overhead = true
	hollow(SHED, func() -> void:
		fill(-46.6, -45.8, 9.2, 10.0, -79.6, -42.4, "yellow")
		fill(-44.6, -43.8, 9.2, 10.0, -79.6, -42.4, "yellow")
		fill(-46.4, -44.0, 10.0, 10.5, -68.0, -65.4, "red"))
	overhead = false
	detail(at(-45.2, 7.4, -66.6), Vector3(0.06, 4.8, 0.06), "black")
	# Upstairs: the template loft and an office.
	hollow(PARTITION, func() -> void:
		wall_z(-46.0, -52.9, -42.2, PLATES, PLATES + 3.0, "navy", [door(-47.6, 2.0), win(-51.0, 2.4, 2.3, 1.0), win(-44.2, 2.4, 2.3, 1.0)], 0.12)
		wall_x(-62.0, -65.8, -56.0, PLATES, PLATES + 3.0, "navy", [door(-58.0, 2.0), win(-62.4, 4.0, 2.3, 1.0)], 0.12))
	table(-52.0, PLATES, -46.4, 4.0, 0, 1.4)
	table(-62.0, PLATES, -56.0, 4.0, 90, 1.4)
	table(-60.4, PLATES, -67.0, 2.4, 90)
	lockers(-64.0, PLATES, -78.8, 3.0, 0, "red", 2.0)
	crates(-31.0, PLATES, -44.4, 0, false)
	pallet(-22.0, PLATES, -46.0, 5, 1.2)
	lockers(-41.0, PLATES, -52.4, 3.0, 0, "red", 1.2)
	crate(-62.8, PLATES, -71.0, 1.1, 1.0, 10)
	strip_light(-55, PLATES - 0.2, -47, true)
	strip_light(-24, PLATES - 0.2, -47, true, 12.0, 0.5, 1.2)
	_hung(-52, 8.6, -61, 13.6)
	_hung(-34, 8.6, -61, 13.6, 24.0)
	wall_lamp(-28.0, 4.6, -41.9, 0, 14.0, 1.4)


# ------------------------------------------------------------------ the steel yard

func _steel_yard() -> void:
	portal_crane(-85.0, 0, -66.0, 0, 22.0, 10.0, "red", -0.1)
	for s: Array in [[-92.0, -58.0, 6.0, 1.3, 0.0], [-88.0, -57.4, 6.0, 0.95, 0.0], [-80.0, -56.6, 5.6, 1.4, 4.0], [-91.0, -74.0, 6.0, 1.0, 0.0], [-86.6, -73.6, 5.4, 1.5, -3.0], [-78.6, -72.6, 6.0, 1.2, 0.0], [-83.4, -65.4, 5.0, 0.95, 90.0]]:
		_steel(s[0], 0, s[1], s[2], s[3], s[4], 1.9, "steel" if int(s[0]) % 2 else "dark")
	# Pipes on edge, a crane truck and an office for whoever counts it all.
	for p: Vector2 in [Vector2(-0.8, 0.4), Vector2(0.0, 0.4), Vector2(0.8, 0.4), Vector2(-0.4, 1.1), Vector2(0.4, 1.1)]:
		pipe(Vector3(-76.0 + p.x, p.y, -66.4), Vector3(-76.0 + p.x, p.y, -60.4), 0.38, "navy")
	vehicle("lorry", Vector3(-72.6, 0, -73.6), 4.0, "yellow")
	container(-98.0, 0, -77.4, 90, "navy", true)
	container(-91.0, 0, -80.4, 90, "teal")
	crates(-97.6, 0, -64.0, 90)
	reel(-99.0, 0, -57.0, 20, 0.9)
	fence(Vector3(-100.6, 0, -73.6), Vector3(-100.6, 0, -60.0), 2.4)
	# The lorry park to the west of it.
	vehicle("lorry", Vector3(-116.0, 0, -52.0), 92.0, "sky")
	vehicle("lorry", Vector3(-117.0, 0, -60.0), 88.0, "red")
	vehicle("van", Vector3(-130.0, 0, -50.0), 184.0, "navy")
	vehicle("pickup", Vector3(-130.6, 0, -60.0), 176.0, "yellow")
	container(-117.0, 0, -70.0, 80, "orange")
	container(-124.0, 0, -76.0, 12, "sky")
	container(-124.0, 2.6, -76.4, 8, "red")
	shelter(-112.6, 0, -78.6, 0, 5.0)
	crates(-129.0, 0, -70.0, 30)
	dragon(-124, 0, -44, 20)
	dragon(-119, 0, -41.6, 0)
	fence(Vector3(-143.4, 0, -78.0), Vector3(-143.4, 0, -40.0), 2.4)
	bush(-141.8, 0, -48.0, 1.8)
	bush(-141.6, 0, -62.0, 2.2)
	pallet(-126.0, 0, -36.0, 15, 1.3)


# ------------------------------------------------------------------ the street

func _street() -> void:
	# The canteen, with a terrace before it and a roof to sit on.
	var y := 0.15
	slab(-64, -38, -114, -98, y, "tiles", 0.5)
	storey(-64, -38, -114, -98, y, 3.4, "pale", {
		"n": [win(-60.4, 4.0, 2.5, 0.9), door(-56.0, 2.0), win(-50.4, 6.0, 2.5, 0.9), door(-45.0, 2.0), win(-41.4, 3.6, 2.5, 0.9)],
		"s": [door(-60.0), win(-54.0, 2.4), win(-46.0, 2.4), door(-41.0)],
		"w": [win(-101.6, 3.6, 2.5, 0.9), win(-105.8, 2.4), win(-111.2, 2.4)],
		"e": [door(-101.0)]}, 0.35, "red")
	slab(-64.3, -37.7, -114.3, -97.7, y + 3.7, "cement", 0.3)
	parapet(-64.3, -37.7, -114.3, -97.7, y + 3.7, "pale", {"e": [[-112.6, 1.9]]}, 0.95)
	flight(Vector3(-36.6, 0, -104.0), Vector3(-36.6, y + 3.7, -110.4), 1.8, "steel", "steel")
	hollow(PARTITION, func() -> void:
		fill(-37.7, -35.6, y + 3.5, y + 3.7, -113.8, -110.4, "steel")
		rail_z(-35.66, -113.8, -110.4, y + 3.7, "steel")
		rail_x(-113.74, -37.7, -35.7, y + 3.7, "steel"))
	post(-35.9, 0, -113.4, y + 3.5, 0.2, "steel")
	partition_x(-108.4, -63.65, -38.35, y, y + 3.4, "teal", [door(-60.6), gap(-51.0, 7.0, 2.3, 1.05), door(-41.0)])
	counter(-51.0, y, -106.8, 8.0, 0, "red", 0.95, 0.8)
	machine(-57.2, y, -112.6, 2.4, 1.1, 1.0, 0, "dark")
	machine(-49.6, y, -112.6, 2.4, 1.9, 1.0, 0, "steel")
	lockers(-44.2, y, -113.2, 2.6, 0, "sky", 2.0)
	for t: Array in [[-60.6, -101.4], [-60.6, -104.8], [-51.6, -101.4], [-46.0, -103.8], [-40.6, -104.0]]:
		table(t[0], y, t[1], 2.4)
		block(at(t[0], y + 0.4, t[1] + 0.85), Vector3(2.2, 0.08, 0.34), "plank")
		block(at(t[0], y + 0.18, t[1] + 0.85), Vector3(1.6, 0.36, 0.1), "timber")
	for t: Array in [[-60.0, -95.6], [-51.0, -95.4], [-41.6, -95.6]]:
		table(t[0], 0, t[1], 2.0)
	planter(-64.0, 0, -95.6, 2.6, 90)
	planter(-47.0, 0, -94.0, 3.0, 0)
	hedge(-67.0, 0, -105.0, 8.0, 90)
	strip_light(-51, y + 3.4, -102.4, true, 15.0, 0.4, 1.3)
	strip_light(-51, y + 3.4, -111, true)
	solar(-58.0, y + 3.7, -108.6, 0, 5.0)
	crates(-44.0, y + 3.7, -101.6, 0, false)
	lockers(-50.4, y + 3.7, -104.6, 3.0, 0, "steel", 1.4, 1.2)

	# Two houses at the west end.
	for h: Array in [[-134.0, "wall", "red", "navy"], [-117.0, "pale", "navy", "red"]]:
		var x: float = h[0]
		slab(x, x + 13.0, -112, -100, y, "tiles", 0.5)
		storey(x, x + 13.0, -112, -100, y, 3.0, h[1], {
			"n": [win(x + 2.8, 2.0), door(x + 6.4), win(x + 10.2, 2.0)], "s": [door(x + 3.0), win(x + 9.4, 2.4)],
			"w": [win(-105.6, 1.8)], "e": [win(-106.8, 1.8)]}, 0.35, h[2])
		gable(x, x + 13.0, -112, -100, y + 3.0, 2.8, true, h[3], h[1])
		partition_z(x + 7.8, -111.65, -100.35, y, y + 3.0, "yellow", [door(-104.4)])
		table(x + 3.4, y, -106.4, 1.8)
		lockers(x + 12.2, y, -110.0, 2.0, 270, "navy", 1.9)
		counter(x + 9.8, y, -102.8, 2.2, 0, "wood")
		boards(Vector3(x, 0, -118.6), Vector3(x + 9.6, 0, -118.6), 1.5)
	# What stands about in it.
	vehicle("bus", Vector3(-104.0, 0, -88.0), 91.0, "red")
	car(-80.0, 0, -86.0, 88.0, "sky")
	car(-66.4, 0, -94.0, 272.0, "yellow")
	van(-33.0, 0, -86.2, 94.0, "navy")
	car(-126.6, 0, -92.4, 268.0, "teal")
	vehicle("cart", Vector3(-122.0, 0, -86.4), 70.0, "wood")
	stall(-97.0, 0, -96.6, 0, "red")
	stall(-18.0, 0, -88.4, 0, "yellow")
	shelter(-112.0, 0, -96.8, 0, 4.0)
	bench(-85.6, 0, -96.6, 0)
	bench(-31.4, 0, -96.6, 0)
	planter(-90.0, 0, -86.0, 3.0, 0)
	planter(-55.6, 0, -84.6, 3.4, 0)
	crates(-43.4, 0, -84.4, 0)
	skip(-73.0, 0, -83.4, 0, "olive")
	sandbags(-22.4, 0, -94.0, 2.6, 80, 0.9)
	for x in [-126.0, -100.0, -74.0, -48.0, -22.0]:
		utility_pole(x, 0, -97.2, 90)
		if x < -30.0:
			wire(Vector3(x, 7.55, -97.2), Vector3(x + 26.0, 7.55, -97.2))
	street_lamp(-68.0, 0, -82.9, 180)
	marking(Vector3(-70, 0, -92), 130.0, 0.14, "line")
	# The lane behind: yards, bins, a shed and a wall to the outside.
	fill(-160.0, 0, -0.4, 2.8, -128.0, -127.4, "concrete")
	hollow(SHED, func() -> void:
		storey(-82.0, -72.0, -127.2, -121.4, 0, 2.7, "olive", {"n": [door(-79.6), win(-75.0, 2.0)], "s": null, "e": [door(-124.4)], "w": []}, 0.12))
	lid(-82, -72, -127.2, -121.4, 2.7, "dark", 0.12)
	crates(-80.6, 0, -125.6, 0)
	skip(-63.0, 0, -118.4, 0, "green")
	skip(-60.2, 0, -118.2, 6, "olive")
	container(-49.0, 0, -122.6, 90, "teal")
	container(-34.0, 0, -121.0, 80, "yellow", true)
	crates(-56.4, 0, -124.8, 10)
	pallet(-41.6, 0, -118.0, 5, 1.4)
	car(-99.0, 0, -122.6, 86.0, "green")
	crates(-90.0, 0, -121.6, 0)
	hedge(-106.0, 0, -122.0, 6.0, 90)
	tree(-138.6, 0, -120.0, 6.5, 4.2)
	tree(-121.0, 0, -122.8, 7.0, 4.6)
	tree(-93.6, 0, -125.0, 6.0, 4.0)
	bush(-130.0, 0, -123.6, 2.0)
	bush(-112.0, 0, -125.4, 1.8)
	logs(-114.6, 0, -119.6, 80, 3.6)
	_boat(-24.6, 0.28, -120.4, 82.0, 6.0, "red", false)
	drums(-14.0, 0, -121.0, 0, ["navy", "red", "navy"])


# ------------------------------------------------------------------ the sail loft

## Lockers below, the drawing office over them, and on top one long room with windows
## all round where sails and covers are cut.
func _sail_loft() -> void:
	var floors := [0.15, 3.65, 7.15]
	slab(-98, -72, -116, -100, floors[0], "slate", 0.5)
	var holes := _two_flights(-97.65, -104.4, 5.2, floors, "steel", "yellow")
	storey(-98, -72, -116, -100, floors[0], 3.2, "wall", {
		"n": [door(-90.0, 2.0), win(-85.0, 3.0), win(-80.4, 3.0), door(-75.0, 1.8)],
		"s": [door(-83.0), win(-90.0, 2.6), win(-76.4, 2.6)],
		"e": [win(-104.0, 2.4), win(-111.0, 2.4)], "w": []}, 0.35, "red")
	slab(-98, -72, -116, -100, floors[1], "cement", 0.3, [holes[0]])
	storey(-98, -72, -116, -100, floors[1], 3.2, "wall", {
		"n": [win(-91.0, 3.0), win(-85.0, 3.6), win(-79.0, 3.6), win(-74.4, 2.4)],
		"s": [win(-85.4, 3.0), win(-80.4, 3.0), win(-75.4, 3.0)],
		"e": [win(-104.0, 3.0), win(-111.0, 3.0)], "w": []}, 0.35)
	slab(-98, -72, -116, -100, floors[2], "cement", 0.3, [holes[1]])
	hollow(SHED, func() -> void:
		storey(-98, -72, -116, -100, floors[2], 3.4, "red", {
			"n": [win(-90.0, 4.0, 2.6, 0.9), win(-85.0, 4.0, 2.6, 0.9), win(-80.0, 4.0, 2.6, 0.9), win(-75.0, 4.0, 2.6, 0.9)],
			"s": [win(-90.0, 4.0, 2.6, 0.9), win(-85.0, 4.0, 2.6, 0.9), win(-80.0, 4.0, 2.6, 0.9), win(-75.0, 4.0, 2.6, 0.9)],
			"e": [win(-104.0, 4.0, 2.6, 0.9), win(-111.0, 4.0, 2.6, 0.9)],
			"w": [win(-102.4, 2.4, 2.6, 0.9), win(-113.4, 2.4, 2.6, 0.9)]}, 0.2))
	gable(-98, -72, -116, -100, floors[2] + 3.4, 2.6, true, "dark", "red")
	# Below.
	partition_z(-88.0, -115.65, -100.35, floors[0], floors[0] + 3.2, "teal", [door(-106.0, 1.9)])
	lockers(-84.0, floors[0], -107.4, 5.0, 0, "navy", 2.0)
	lockers(-84.0, floors[0], -108.1, 5.0, 180, "navy", 2.0)
	bench(-84.0, floors[0], -104.4, 0, 3.0)
	crates(-75.4, floors[0], -113.6, 0)
	crates(-90.8, floors[0], -113.8, 90, false)
	# The drawing office.
	partition_x(-108.0, -88.0, -72.35, floors[1], floors[1] + 3.2, "yellow", [door(-85.6, 1.9), win(-81.0, 3.4), door(-75.0, 1.9)])
	for p: Array in [[-84.6, -103.0], [-79.6, -103.4], [-83.4, -111.6], [-77.4, -112.0]]:
		table(p[0], floors[1], p[1], 2.4)
	lockers(-90.6, floors[1], -115.3, 4.0, 0, "steel", 1.9)
	lockers(-73.0, floors[1], -105.0, 2.4, 270, "steel", 1.4)
	# The loft.
	for p: Array in [[-88.0, -107.0, 5.0], [-80.0, -110.6, 5.0], [-80.6, -104.0, 5.0]]:
		table(p[0], floors[2], p[1], p[2], 0, 1.6)
		detail(at(p[0], floors[2] + 0.86, p[1]), Vector3(p[2] - 0.8, 0.05, 1.3), "rug" if p[1] > -106.0 else "carpet")
	hollow(0.004, func() -> void:
		block(at(-85.0, floors[2] + 1.9, -113.0, 8), Vector3(5.0, 3.0, 0.06), "sail")
		block(at(-76.4, floors[2] + 1.9, -107.4, 84), Vector3(4.0, 3.0, 0.06), "sail"))
	reel(-74.0, floors[2], -112.8, 90, 0.7)
	reel(-74.0, floors[2], -110.6, 90, 0.7)
	crates(-91.0, floors[2], -113.6, 0, false)
	strip_light(-84, floors[0] + 3.2, -105.6, true)
	strip_light(-82, floors[1] + 3.2, -103.4, true)
	_hung(-84, floors[2] + 3.4, -108, floors[2] + 6.0, 15.0)


# ------------------------------------------------------------------ the chandler's

func _chandler() -> void:
	var y := 0.15
	slab(-31, -11, -114, -99, y, "tiles", 0.5)
	storey(-31, -11, -114, -99, y, 3.3, "concrete", {
		"n": [win(-27.6, 4.0, 2.5, 0.8), door(-23.0, 2.0), win(-17.0, 6.0, 2.5, 0.8)],
		"s": [door(-28.0), win(-22.0, 2.4)],
		"w": [win(-103.0, 3.0), win(-109.0, 2.4)], "e": [door(-102.0)]}, 0.35, "yellow")
	slab(-31, -11, -114, -99, y + 3.6, "cement", 0.3, [[-19.4, -14.4, -113.65, -111.65]])
	hollow(SHED, func() -> void:
		storey(-31, -11, -114, -99, y + 3.6, 3.1, "navy", {
			"n": row(-28.0, -14.0, 4, win(0, 2.6, 2.3, 0.95)), "s": [win(-28.0, 2.6, 2.3, 0.95), win(-23.0, 2.6, 2.3, 0.95)],
			"w": [win(-103.0, 3.0, 2.3, 0.95), win(-109.0, 3.0, 2.3, 0.95)], "e": [win(-103.0, 3.0, 2.3, 0.95)]}, 0.35))
	lid(-31, -11, -114, -99, y + 6.7, "dark", 0.25, 0.4)
	flight(Vector3(-13.6, y, -112.65), Vector3(-19.4, y + 3.6, -112.65), 2.0, "steel", "yellow", [1])
	rail_x(-111.59, -19.4, -14.4, y + 3.6, "yellow")
	rail_z(-14.34, -113.65, -111.53, y + 3.6, "yellow")
	counter(-20.0, y, -106.6, 5.0, 0, "wood")
	rack(-27.4, y, -105.6, 5.0, 90, 2.6, 0.9, "red", 2)
	rack(-24.4, y, -110.4, 5.0, 0, 2.6, 0.9, "red", 2)
	rack(-14.0, y, -106.0, 3.6, 90, 2.4, 0.8, "red", 2)
	reel(-20.6, y, -102.6, 0, 0.6)
	drums(-29.6, y, -100.8, 0, ["sky", "red", "yellow"])
	crates(-28.0, y + 3.6, -110.6, 0)
	crates(-21.0, y + 3.6, -103.6, 90, false)
	rack(-24.6, y + 3.6, -107.0, 5.0, 0, 2.2, 0.8, "yellow", 2)
	lockers(-12.0, y + 3.6, -106.0, 3.0, 270, "red", 1.9)
	strip_light(-20, y + 3.3, -104.6, true, 13.0, 0.4, 1.2)
	strip_light(-21, y + 6.7, -106, true)


# ------------------------------------------------------------------ the paint hall

func _paint_hall() -> void:
	var y := 0.06
	slab(-132, -102, 42, 80, y, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-132, -102, 42, 80, y, 4.6, "red", {
			"s": [[-118.0, 9.0, 4.4], win(-127.0, 4.0, 2.8, 1.0), door(-106.0, 2.0)],
			"n": [[-116.0, 9.0, 4.4], door(-128.0, 2.0), win(-106.4, 4.0, 2.8, 1.0)],
			"w": [door(48.0, 2.0), win(56.0, 5.0, 2.8, 1.0), win(66.0, 5.0, 2.8, 1.0), door(74.0, 2.0)],
			"e": [door(50.0, 2.4), win(57.0, 5.0, 2.8, 1.0), [64.6, 4.0, 3.4], win(70.6, 4.0, 2.8, 1.0)]}, 0.2)
		storey(-132, -102, 42, 80, y + 4.6, 5.6, "red", {
			"s": row(-127.0, -107.0, 3, win(0, 5.0, 3.6, 1.6)), "n": row(-127.0, -107.0, 3, win(0, 5.0, 3.6, 1.6)),
			"w": row(48.0, 74.0, 4, win(0, 4.4, 3.6, 1.6)), "e": row(48.0, 74.0, 4, win(0, 4.4, 3.6, 1.6))}, 0.2))
	gable(-132, -102, 42, 80, y + 10.2, 3.4, false, "dark", "red", 0.2)
	# A section of hull on stands, painted as far as the gallery.
	for z in [52.0, 58.0, 64.0, 70.0]:
		for x in [-120.0, -114.0]:
			fill(x - 0.6, x + 0.6, -0.1, 1.0, z - 0.7, z + 0.7, "concrete")
	hollow(0.03, func() -> void:
		extrude(at(-117.0, 1.0, 61.0), [Vector2(-3.6, 0.0), Vector2(3.6, 0.0), Vector2(5.0, 1.4), Vector2(5.0, 3.0), Vector2(-5.0, 3.0), Vector2(-5.0, 1.4)], 22.0, "red")
		fill(-122, -112, 4.0, 5.2, 50, 72, "navy")
		fill(-122, -112, 5.2, 5.35, 50, 72, "steel"))
	# Up on it, by scaffolding on the east side; the gallery on the west side.
	hollow(PARTITION, func() -> void:
		slab(-131.8, -128.2, 52, 79.8, 5.35, "steel", 0.16)
		rail_z(-128.26, 52, 79.8, 5.35, "yellow", [[61.0, 2.2]])
		rail_x(52.06, -131.8, -128.2, 5.35, "yellow", [[-129.6, 2.0]])
		slab(-128.2, -122.0, 59.9, 62.1, 5.35, "steel", 0.16)
		rail_x(59.84, -128.2, -122.0, 5.35, "yellow")
		rail_x(62.16, -128.2, -122.0, 5.35, "yellow")
		for z in [54.0, 66.0, 77.0]:
			fill(-128.5, -128.3, y, 5.2, z - 0.1, z + 0.1, "steel"))
	flight(Vector3(-129.6, y, 44.4), Vector3(-129.6, 5.35, 52.0), 1.9, "steel", "yellow")
	_scaffold(-111.9, -110.2, y, 52.0, 70.0, [5.29], ["x0"], 67.8)
	flight(Vector3(-109.1, y, 58.0), Vector3(-109.1, 5.35, 66.6), 1.8, "steel", "yellow")
	hollow(PARTITION, func() -> void:
		fill(-110.2, -108.1, 5.2, 5.35, 66.6, 69.0, "steel")
		rail_z(-108.16, 66.6, 69.0, 5.35, "yellow")
		rail_x(68.94, -110.1, -108.2, 5.35, "yellow"))
	boards(Vector3(-121.9, 5.35, 50.1), Vector3(-112.1, 5.35, 50.1), 1.0)
	boards(Vector3(-121.9, 5.35, 71.9), Vector3(-112.1, 5.35, 71.9), 1.0)
	machine(-118.6, 5.35, 55.0, 1.6, 1.2, 1.4, 0, "yellow")
	crates(-114.4, 5.35, 58.6, 80, false)
	drums(-119.0, 5.35, 67.4, 0, ["yellow", "red", "navy"])
	# Where the paint is mixed, behind glass.
	tint = GlassPane.AMBER
	hollow(PARTITION, func() -> void:
		wall_x(74.0, -112.0, -102.2, y, y + 2.8, "yellow", [door(-104.6, 1.8), win(-109.0, 4.0, 2.3, 1.0)], 0.12)
		wall_z(-112.0, 74.0, 79.8, y, y + 2.8, "yellow", [win(77.0, 3.4, 2.3, 1.0)], 0.12))
	tint = GlassPane.CLEAR
	rack(-102.8, y, 77.4, 4.0, 270, 2.4, 0.8, "navy", 2)
	counter(-108.6, y, 75.4, 3.0, 0, "steel")
	drums(-104.6, y, 54.6, 0, ["red", "red", "yellow", "navy", "sky"])
	drums(-125.6, y, 73.6, 0, ["sky", "yellow", "sky", "red"])
	pallet(-125.6, y, 46.8, 0, 1.4, "yellow")
	pallet(-124.0, y, 47.0, 8, 1.0, "red")
	crates(-105.0, y, 47.2, 0)
	vehicle("forklift", Vector3(-108.6, y, 47.6), 220.0, "yellow")
	_hung(-117, 9.8, 52, 13.6)
	_hung(-117, 9.8, 68, 13.6, 24.0)
	strip_light(-125.4, 5.1, 66, false)
	# Beside it.
	container(-97.0, 0, 48.0, 0, "sky")
	container(-97.4, 0, 72.0, 5, "red", true)
	container(-136.6, 0, 60.0, 0, "navy")
	vehicle("van", Vector3(-95.0, 0, 60.6), 170.0, "red")
	crates(-98.0, 0, 56.0, 90)
	drums(-100.0, 0, 82.0, 0, ["yellow", "red", "sky"])
	pallet(-91.0, 0, 79.0, 10, 1.3)
	hedge(-142.6, 0, 50.0, 14.0, 90, 1.6)
	tree(-140.8, 0, 72.0, 7.0, 4.6)
	tree(-140.4, 0, 84.0, 6.0, 4.2)
	bush(-137.8, 0, 78.0, 2.0)

	# The smokehouse by the water.
	slab(-139, -127, 84, 94, 0.15, "slate", 0.5)
	storey(-139, -130, 84, 94, 0.15, 3.0, "concrete", {"w": [win(89, 2.0)], "e": [door(87.0, 1.8), win(91.4, 1.8)], "s": [door(-136.0)], "n": [win(-134.6, 3.0)]}, 0.35, "navy")
	lid(-139, -130, 84, 94, 3.15, "slate", 0.35, 0.2)
	overhead = true
	fill(-138.6, -137.2, 3.5, 6.0, 92.0, 93.6, "wall")
	overhead = false
	rack(-134.6, 0.15, 89.4, 4.0, 90, 2.2, 0.8, "dark", 2)
	counter(-137.8, 0.15, 90.6, 3.0, 90)
	bench(-127.8, 0.15, 91.4, 90)
	strip_light(-134.6, 3.15, 86.4, true)


# ------------------------------------------------------------------ the slipway

## The middle of the next ship, up on blocks at the head of the slip: open at both
## ends, plated on one side and hardly at all on the other.
func _slipway() -> void:
	const FLOOR := 1.3
	const DECK := 5.4
	for z in [46.0, 53.0, 60.0, 67.0, 74.0, 81.0]:
		for x in [-77.0, -71.0, -65.0]:
			fill(x - 0.7, x + 0.7, -0.2, FLOOR - 0.5, z - 0.6, z + 0.6, "concrete")
	hollow(0.03, func() -> void:
		fill(-79, -63, FLOOR - 0.5, FLOOR, 44, 83, "red"))
	ramp(Vector3(-71, 0, 39.6), Vector3(-71, FLOOR, 44), 5.0, "steel", 0.16)
	ramp(Vector3(-71, _slip(87.6), 87.6), Vector3(-71, FLOOR, 83), 5.0, "steel", 0.16)
	# Frames.
	hollow(0.0, func() -> void:
		for i in 13:
			var z := 44.2 + i * 3.2
			var top := 8.6 if i < 9 else (6.6 if i < 11 else 4.2)
			for x: float in [-78.8, -63.2]:
				fill(x - 0.2, x + 0.2, FLOOR, top, z - 0.1, z + 0.1, "red")
			if i < 9:
				overhead = true
				fill(-78.6, -63.4, DECK - 0.5, DECK - 0.2, z - 0.1, z + 0.1, "red")
				overhead = false)
	# Plates.
	hollow(0.02, func() -> void:
		fill(-79.1, -78.95, FLOOR, 3.4, 44, 83, "red")
		fill(-79.1, -78.95, 3.4, DECK, 44, 63.4, "red")
		fill(-79.1, -78.95, 3.4, DECK, 69.8, 76.2, "navy")
		fill(-79.1, -78.95, DECK, DECK + 1.1, 44, 57.0, "navy")
		fill(-63.05, -62.9, FLOOR, 2.6, 44, 60.2, "red")
		fill(-63.05, -62.9, FLOOR, DECK, 63.4, 73.0, "red")
		fill(-63.05, -62.9, 2.6, DECK, 47.4, 53.8, "navy")
		slab(-78.95, -63.05, 44, 69.9, DECK, "steel", 0.2, [[-70.8, -65.8, 60.8, 62.8]]))
	hollow(PARTITION, func() -> void:
		wall_z(-71.0, 47.4, 57.0, FLOOR, DECK - 0.2, "yellow", [door(52.2, 2.0)], 0.12)
		wall_x(66.6, -78.6, -63.4, FLOOR, DECK - 0.2, "steel", [door(-74.6, 2.0), door(-67.0, 2.0)], 0.12)
		rail_x(60.74, -70.8, -65.8, DECK, "yellow")
		rail_x(62.86, -70.8, -65.8, DECK, "yellow")
		rail_z(-65.74, 60.7, 62.9, DECK, "yellow"))
	flight(Vector3(-65.0, FLOOR, 61.8), Vector3(-70.8, DECK, 61.8), 1.8, "steel", "yellow")
	boards(Vector3(-63.2, DECK, 44.0), Vector3(-63.2, DECK, 69.6), 1.0)
	boards(Vector3(-78.6, DECK, 69.8), Vector3(-63.4, DECK, 69.8), 1.0)
	boards(Vector3(-78.6, DECK, 44.1), Vector3(-63.4, DECK, 44.1), 1.0)
	crates(-75.6, DECK, 47.0, 0)
	crates(-66.0, DECK, 55.0, 90, false)
	reel(-75.8, DECK, 61.4, 0, 0.8)
	machine(-71.4, DECK, 52.4, 2.0, 1.3, 1.4, 90, "green")
	crates(-76.4, FLOOR, 58.6, 0, false)
	crates(-65.4, FLOOR, 50.0, 90)
	drums(-75.6, FLOOR, 63.6, 0, ["red", "yellow", "navy"])
	_steel(-66.2, FLOOR, 77.6, 4.0, 0.9)
	crate(-75.0, FLOOR, 78.0, 1.1, 1.1, 10)
	strip_light(-75, DECK - 0.2, 52, false)
	strip_light(-67, DECK - 0.2, 57, false, 10.0, 0.6, 1.1)
	# Scaffolding along the plated side, with stairs from the ground to the deck.
	_scaffold(-81.4, -79.3, 0, 58.0, 75.0, [DECK], ["x1"], 67.6)
	hollow(PARTITION, func() -> void:
		fill(-79.3, -78.95, DECK - 0.1, DECK, 57.2, 63.3, "steel")
		fill(-84.0, -81.4, DECK - 0.12, DECK, 66.4, 68.8, "steel")
		rail_z(-83.94, 66.4, 68.8, DECK, "yellow")
		rail_x(68.74, -83.9, -81.5, DECK, "yellow"))
	flight(Vector3(-82.8, 0, 57.8), Vector3(-82.8, DECK, 66.4), 1.9, "steel", "yellow")
	# About it.
	_steel(-58.6, 0, 50.0, 6.0, 1.2, 4)
	_steel(-58.0, 0, 60.0, 5.0, 0.95, -6)
	_baulks(-59.0, 0, 70.0, 5.0, 1.4, 0)
	_baulks(-86.6, 0, 47.0, 5.0, 1.2, 0)
	vehicle("truck", Vector3(-55.6, 0, 80.6), 30.0, "olive")
	crates(-86.6, 0, 73.0, 0)
	portal_crane(-71.0, 0, 77.0, 0, 30.0, 14.0, "yellow", 0.1)
	for x in [-80.0, -62.0]:
		_baulks(x, _slip(92.0) - 0.1, 91.0, 7.0, 0.9, 0, 0.8)


# ------------------------------------------------------------------ the net store

func _net_store() -> void:
	var y := 0.1
	var loft := 4.0
	slab(-46, -20, 44, 74, y, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-46, -20, 44, 74, y, loft - 0.2 - y, "green", {
			"s": [[-36.0, 6.0, 3.5], win(-27.0, 5.0, 2.6, 1.0), win(-42.8, 3.4, 2.6, 1.0)],
			"n": [[-28.0, 6.0, 3.5], win(-37.0, 5.0, 2.6, 1.0), door(-43.0, 2.0)],
			"w": [door(49.0, 2.0), win(56.0, 5.0, 2.6, 1.0), [66.0, 5.0, 3.5]],
			"e": [[52.0, 5.0, 3.5], door(70.0, 2.0)]}, 0.2)
		storey(-46, -20, 44, 74, loft - 0.2, 3.8, "green", {
			"s": row(-41.0, -25.0, 3, win(0, 4.0, 2.5, 1.15)), "n": row(-41.0, -25.0, 3, win(0, 4.0, 2.5, 1.15)),
			"w": row(48.0, 70.0, 3, win(0, 4.0, 2.5, 1.15)), "e": [win(48.0, 4.0, 2.5, 1.15), door(59.0, 2.0, 2.5), win(70.0, 4.0, 2.5, 1.15)]}, 0.2))
	gable(-46, -20, 44, 74, loft + 3.6, 3.0, false, "navy", "green", 0.2)
	# The loft is over the north half and along the east side.
	hollow(PARTITION, func() -> void:
		slab(-45.8, -20.2, 60, 73.8, loft, "steel", 0.2)
		slab(-24.4, -20.2, 44.2, 60, loft, "steel", 0.2)
		rail_x(59.94, -45.8, -24.4, loft, "yellow", [[-41.2, 2.0]])
		rail_z(-24.46, 44.2, 59.9, loft, "yellow")
		for x in [-45.0, -38.0, -31.0, -24.4]:
			fill(x - 0.15, x + 0.15, y, loft - 0.2, 60.0, 60.3, "steel")
		fill(-24.5, -24.2, y, loft - 0.2, 47.6, 47.9, "steel"))
	flight(Vector3(-41.2, y, 53.4), Vector3(-41.2, loft, 60.0), 2.0, "steel", "yellow")
	hollow(PARTITION, func() -> void:
		fill(-20.0, -17.6, loft - 0.2, loft, 57.6, 60.4, "steel")
		rail_z(-17.66, 57.6, 60.4, loft, "yellow")
		rail_x(57.66, -19.9, -17.7, loft, "yellow"))
	flight(Vector3(-18.8, 0, 67.0), Vector3(-18.8, loft, 60.4), 2.0, "steel", "yellow")
	post(-17.9, 0, 57.9, loft - 0.2, 0.22, "steel")
	_boat(-33.0, y + 0.28, 53.0, 14.0, 7.0, "sky")
	_boat(-36.4, y + 0.28, 67.0, 95.0, 6.0, "yellow", false)
	rack(-26.4, y, 55.4, 5.0, 90, 3.0, 0.9, "orange", 2)
	rack(-32.0, y, 72.8, 6.0, 180, 3.0, 0.9, "orange", 2)
	reel(-43.8, y, 62.0, 90, 0.8)
	reel(-43.8, y, 70.2, 90, 0.8)
	drums(-22.0, y, 66.0, 0, ["sky", "sky", "red"])
	crates(-23.4, y, 46.6, 90)
	table(-28.4, y, 63.6, 2.6)
	crates(-34.6, y, 59.2, 15)
	pallet(-42.6, y, 58.4, 0, 1.3)
	crates(-34.0, loft, 63.0, 0)
	crates(-22.4, loft, 47.0, 90, false)
	rack(-29.0, loft, 70.6, 6.0, 0, 2.2, 0.9, "orange", 2)
	table(-39.4, loft, 70.0, 3.0, 0, 1.2)
	reel(-24.6, loft, 65.0, 0, 0.7)
	strip_light(-34, loft - 0.2, 66.6, true)
	_hung(-33, loft + 2.6, 52, loft + 6.6, 15.0)
	_hung(-33, loft + 2.6, 66, loft + 6.6)
	wall_lamp(-36.0, 3.95, 43.95, 180, 13.0, 1.3)

	# Boats waiting for the summer.
	_boat(-50.0, 0.28, 86.0, 10.0, 8.0, "navy")
	_boat(-43.6, 0.28, 87.4, -6.0, 7.0, "red")
	_boat(-37.0, 0.28, 85.6, 4.0, 6.0, "wood", false)
	_boat(-29.6, 0.28, 87.0, 8.0, 8.0, "yellow")
	_boat(-22.0, 0.28, 86.0, -5.0, 7.0, "teal")
	_boat(-47.6, 0.28, 95.6, 84.0, 6.0, "sky", false)
	_boat(-33.0, 0.28, 95.8, 98.0, 7.0, "red")
	crates(-40.4, 0, 94.6, 20)
	crates(-19.0, 0, 95.0, 70, false)
	rack(-52.4, 0, 72.4, 5.0, 90, 2.4, 0.9, "navy", 2)
	pallet(-49.6, 0, 47.0, 0, 1.3)
	crates(-50.4, 0, 60.0, 90)
	drums(-24.6, 0, 79.0, 0, ["red", "navy", "yellow"])


# ------------------------------------------------------------------ the basin

func _basin() -> void:
	# The water is a sheet one wades through. It goes on out to sea.
	detail(at(-150.0, TIDE - 0.03, 250.0), Vector3(320.0, 0.06, 307.0), "water")
	# The quay wall, of thick blocks, open at both slips.
	for r: Array in [[-141.0, -128.0], [-121.0, -84.0], [-58.0, -13.0]]:
		fill(r[0], r[1], BED - 0.4, 0.03, 99.3, 100.2, "cement")
	fill(-13.4, -12.6, BED - 0.4, 0.03, 99.3, 128.0, "cement")
	fill(-141.4, -140.6, BED - 0.4, 0.03, 99.3, 128.0, "cement")
	# The jetty: planks on piles, with a head across its end.
	slab(-108.6, -105.4, 99.6, 118.0, 0.24, "plank", 0.14)
	slab(-122.0, -90.0, 118.0, 122.0, 0.24, "plank", 0.14)
	for z in [103.0, 108.0, 113.0]:
		for x in [-108.4, -105.6]:
			post(x, BED, z, 2.4 if z == 108.0 else 1.7, 0.3, "timber")
	for x in [-121.6, -114.0, -100.0, -90.4]:
		for z in [118.4, 121.6]:
			post(x, BED, z, 2.5, 0.3, "timber")
	rails(Vector3(-122.0, 0.24, 121.9), Vector3(-90.0, 0.24, 121.9), "plank", "timber", 4.0)
	crates(-118.6, 0.24, 120.0, 0, false)
	crates(-94.0, 0.24, 120.4, 90)
	crate(-105.9, 0.24, 110.4, 0.8, 0.8, 4)
	_net(-111.0, 0.24, 120.8)
	ramp(Vector3(-85.3, BED, 120.0), Vector3(-90.0, 0.24, 120.0), 2.0, "plank", 0.12)
	# A floating stage of steel, aground at this hour.
	hollow(SHED, func() -> void:
		fill(-44.6, -41.0, BED, -0.35, 101.4, 120.0, "steel")
		fill(-54.0, -31.0, BED, -0.35, 120.0, 123.6, "steel"))
	hollow(PARTITION, func() -> void: ramp(Vector3(-42.8, -0.35, 103.6), Vector3(-42.8, 0.03, 100.1), 2.2, "steel", 0.1))
	ramp(Vector3(-46.8, BED, 111.0), Vector3(-44.6, -0.35, 111.0), 3.0, "steel", 0.1)
	drums(-51.6, -0.35, 121.6, 0, ["red", "yellow", "red"])
	crates(-34.0, -0.35, 121.8, 90)
	# What lies in it.
	_boat(-100.0, BED - 0.1, 107.0, 8.0, 9.0, "red", true, false)
	_boat(-117.6, BED - 0.1, 110.0, -12.0, 8.0, "sky", true, false)
	_boat(-134.0, BED - 0.1, 116.0, 30.0, 7.0, "yellow", false, false)
	_boat(-49.6, BED - 0.1, 106.4, 172.0, 8.0, "teal", true, false)
	_boat(-36.4, BED - 0.1, 109.0, 6.0, 9.0, "navy", true, false)
	_boat(-25.0, BED - 0.1, 117.0, 60.0, 7.0, "red", false, false)
	_boat(-22.0, BED - 0.1, 104.6, 95.0, 7.0, "yellow", true, false)
	_barge(-73.0, 109.0)
	for b: Array in [[-90.0, 111.0, 2.6, 1.5], [-130.0, 104.0, 2.2, 1.3], [-57.6, 113.0, 2.4, 1.3], [-17.4, 111.6, 2.8, 1.6]]:
		rock(b[0], BED - 0.2, b[1], b[2], b[3], b[0] * 9.0)
	for x in [-124.6, -96.0, -78.0, -62.0, -30.0]:
		post(x, BED, 125.6, 3.4, 0.3, "timber")
	fill(-141.0, -13.0, BED - 0.4, 0.3, 127.0, 128.0, "concrete")
	# Bollards and ladders of the quay, a crane for the small boats.
	for x in [-137.0, -114.0, -92.0, -53.0, -27.0]:
		hollow(0.0, func() -> void: lathe(at(x, 0, 98.6), [Vector2(0.2, 0.0), Vector2(0.17, 0.26), Vector2(0.3, 0.32), Vector2(0.3, 0.4)], 8, "black"))
	street_lamp(-56.0, 0, 98.6, 0)
	container(-116.0, 0, 95.6, 90, "yellow")
	container(-109.6, 0, 95.4, 88, "teal")
	crates(-103.4, 0, 96.4, 10)
	stall(-93.4, 0, 95.6, 180, "sky")

	# The harbour master's tower, on the mole between the basin and the town.
	var floors := [0.15, 3.65, 7.15]
	slab(-10.6, -1.4, 104, 114, floors[0], "slate", 0.5)
	var holes := _two_flights(-10.25, 111.8, 5.2, floors, "steel", "yellow")
	storey(-10.6, -1.4, 104, 114, floors[0], 3.2, "pale", {
		"e": [door(110.4, 1.8), win(106.6, 1.8)], "s": [door(-4.0)], "n": [win(-4.4, 2.0)], "w": []}, 0.35, "red")
	slab(-10.6, -1.4, 104, 114, floors[1], "cement", 0.3, [holes[0]])
	storey(-10.6, -1.4, 104, 114, floors[1], 3.2, "pale", {
		"e": [win(106.6, 2.0), win(111.0, 2.0)], "s": [win(-4.0, 2.0)], "n": [win(-4.0, 2.0)], "w": []}, 0.35)
	slab(-10.9, -1.1, 103.7, 114.3, floors[2], "cement", 0.3, [holes[1]])
	hollow(SHED, func() -> void:
		storey(-10.6, -1.4, 104, 114, floors[2], 2.8, "red", {
			"e": [win(109, 8.6, 2.4, 0.95)], "w": [win(109, 8.6, 2.4, 0.95)], "s": [win(-6, 7.8, 2.4, 0.95)], "n": [win(-6, 7.8, 2.4, 0.95)]}, 0.2))
	lid(-10.6, -1.4, 104, 114, floors[2] + 2.8, "dark", 0.25, 0.6)
	overhead = true
	mast(-4.0, floors[2] + 3.05, 107.0, 6.0, 1.0, "red")
	overhead = false
	table(-3.0, floors[0], 106.2, 1.8, 90)
	lockers(-2.05, floors[1], 108.8, 1.8, 270, "navy", 1.9, 0.5)
	machine(-3.4, floors[2], 107.4, 3.0, 1.0, 0.8, 270, "navy")
	strip_light(-3.6, floors[0] + 3.2, 109.0, false)
	strip_light(-3.6, floors[2] + 2.8, 109.0, false, 11.0, 0.3, 1.1)
	crates(-6.0, 0, 119.6, 20)
	sandbags(-3.0, 0, 123.6, 3.0, 0, 0.9)
	bench(-10.4, 0, 101.4, 0)
	fill(-13.0, 0, -0.4, 1.2, 127.2, 128.0, "concrete")


## Nets hung up to dry over a pole.
func _net(x: float, y: float, z: float) -> void:
	for s: float in [-1.8, 1.8]:
		post(x + s, y, z, 1.7, 0.12, "timber")
	detail(at(x, y + 1.6, z), Vector3(3.8, 0.08, 0.08), "timber")
	hollow(0.02, func() -> void: block(at(x, y + 1.05, z), Vector3(3.4, 1.0, 0.1), "olive"))


## A lighter with sand in it, aground at the foot of the slip.
func _barge(x: float, z: float) -> void:
	hollow(0.012, func() -> void:
		fill(x - 3.0, x + 3.0, BED - 0.2, 0.1, z - 4.6, z + 5.0, "navy")
		for s: float in [-1.0, 1.0]:
			fill(x + s * 2.94 - 0.06, x + s * 2.94 + 0.06, 0.1, 0.9, z - 4.6, z + 5.0, "navy")
		fill(x - 2.88, x + 2.88, 0.1, 0.9, z + 4.88, z + 5.0, "navy"))
	lathe(Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 2.4)), Vector3(x, 0.05, z + 1.6)), [Vector2(1.0, 0.0), Vector2(0.75, 0.7), Vector2(0.2, 1.25)], 8, "sand")
	ramp(Vector3(x, BED, z - 9.0), Vector3(x, 0.1, z - 4.6), 2.4, "plank", 0.12)


# ------------------------------------------------------------------ along the quays

func _quays() -> void:
	for x in [-66.0, -52.0, -24.0, -4.0]:
		for z: float in [-24.6, 24.6]:
			hollow(0.0, func() -> void: lathe(at(x, 0, z), [Vector2(0.26, 0.0), Vector2(0.22, 0.24), Vector2(0.36, 0.3), Vector2(0.36, 0.4)], 8, "black"))
	# South: outside the plate shop.
	_steel(-62.0, 0, -28.0, 6.0, 1.3, 90)
	_steel(-49.0, 0, -36.0, 6.0, 1.0, 88)
	_steel(-16.6, 0, -27.4, 6.0, 1.2, 90)
	_steel(-8.6, 0, -36.6, 5.4, 1.4, 92)
	crates(-55.6, 0, -32.0, 0)
	crates(-22.0, 0, -36.0, 90)
	reel(-43.6, 0, -27.0, 40, 0.95)
	container(-70.6, 0, -36.0, 90, "orange")
	container(-79.0, 0, -28.0, 78, "red", true)
	vehicle("forklift", Vector3(-31.0, 0, -36.0), 100.0, "yellow")
	vehicle("lorry", Vector3(-83.0, 0, -36.4), 92.0, "green")
	machine(-76.0, 0, -44.6, 3.0, 2.0, 1.8, 0, "yellow")
	crates(-74.0, 0, -50.4, 0)
	pallet(-26.4, 0, -29.0, 20, 1.3)
	_propeller(-88.0, 0, -45.4)
	# North: before the paint hall, the slip and the net store.
	_baulks(-84.0, 0, 27.6, 5.0, 1.3, 90)
	_baulks(-57.0, 0, 29.4, 5.0, 1.5, 92)
	_steel(-66.6, 0, 27.0, 5.6, 1.1, 90)
	container(-52.0, 0, 38.0, 90, "teal")
	container(-30.0, 0, 38.8, 90, "red", true)
	container(-24.0, 0, 38.6, 88, "yellow")
	container(-24.2, 2.6, 38.6, 92, "navy")
	crates(-18.6, 0, 28.6, 90)
	crates(-74.0, 0, 35.4, 30)
	crates(-94.0, 0, 36.6, 0)
	vehicle("truck", Vector3(-105.0, 0, 35.0), 84.0, "yellow")
	vehicle("van", Vector3(-42.0, 0, 33.0), 268.0, "sky")
	vehicle("pickup", Vector3(-64.6, 0, 34.4), 95.0, "navy")
	vehicle("car", Vector3(-122.0, 0, 36.6), 88.0, "yellow")
	drums(-25.0, 0, 27.6, 0, ["red", "navy", "navy"])
	_anchor(-90.0, 0, 27.0)
	machine(-101.0, 0, 27.0, 2.6, 1.8, 1.6, 180, "navy")
	crates(-106.0, 0, 18.0, 30)
	container(-99.0, 0, 18.6, 84, "sky")
	vehicle("estate", Vector3(-88.0, 0, 18.4), 96.0, "red")
	pallet(-81.0, 0, 16.6, 0, 1.3)
	crates(-80.0, 0, -17.6, 45)
	# At the head of the dock, between it and the gate.
	container(-101.0, 0, -4.8, 86, "yellow")
	vehicle("lorry", Vector3(-88.0, 0, -1.4), 92.0, "red")
	vehicle("car", Vector3(-104.0, 0, 1.8), 268.0, "navy")
	crates(-81.0, 0, -8.0, 0)
	_steel(-94.0, 0, -20.6, 5.0, 1.2, 90)
	drums(-112.6, 0, -18.0, 0, ["navy", "navy", "red", "yellow"])
	_baulks(-84.6, 0, -23.0, 4.6, 1.3, 0)
	crates(-114.0, 0, -34.6, 20)
	# In the middle, on the way inland: timber for the slip, plates for the shop.
	_baulks(-9.0, 0, 50.0, 6.0, 1.5, 0, 2.2)
	_baulks(-5.0, 0, 52.0, 6.0, 1.0, 4, 2.2)
	_baulks(-9.6, 0, 62.0, 6.0, 1.7, -3, 2.2)
	_steel(-4.0, 0, 64.0, 5.0, 1.2, 90, 2.0)
	container(-11.0, 0, 74.0, 6, "red")
	container(-5.0, 0, 77.6, 80, "sky", true)
	vehicle("truck", Vector3(-6.6, 0, 86.4), 200.0, "green")
	crates(-13.4, 0, 82.4, 0)
	crates(-3.4, 0, 94.6, 30)
	reel(-10.8, 0, 92.6, 10, 0.95)
	logs(-15.0, 0, 77.6, 4, 4.4)
	dragon(-1.2, 0, 70.4, 15)
	street_lamp(-13.6, 0, 47.4, 90)
	for p: Array in [[-14.0, -39.6, 180.0], [-55.0, 41.6, 180.0]]:
		street_lamp(p[0], 0, p[1], p[2])


## A spare propeller, taller than a man, on its stand.
func _propeller(x: float, y: float, z: float) -> void:
	fill(x - 0.9, x + 0.9, y - 0.2, y + 0.5, z - 1.1, z + 1.1, "concrete")
	hollow(0.0, func() -> void:
		lathe(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y + 2.3, z)), [Vector2(0.45, -0.6), Vector2(0.5, 0.2), Vector2(0.15, 0.7)], 8, "yellow")
		fill(x - 0.2, x + 0.2, y + 0.5, y + 1.9, z - 0.3, z + 0.3, "dark"))
	for i in 4:
		var turn := Transform3D(Basis(Vector3.BACK, TAU * i / 4.0 + 0.7), Vector3(x, y + 2.3, z))
		block(turn * Transform3D(Basis(Vector3.UP, 0.45), Vector3(0, 1.25, 0)), Vector3(1.0, 1.8, 0.12), "yellow")


func _anchor(x: float, y: float, z: float) -> void:
	hollow(0.0, func() -> void:
		block(at(x, y + 1.2, z) * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), Vector3(0.36, 2.6, 0.3), "black")
		block(at(x, y + 0.25, z), Vector3(2.4, 0.5, 0.5), "black"))
	for s: float in [-1.0, 1.0]:
		block(at(x + s * 1.1, y + 0.6, z) * Transform3D(Basis(Vector3.BACK, s * 0.4), Vector3.ZERO), Vector3(0.3, 1.1, 0.7), "black")
	detail(at(x, y + 2.2, z), Vector3(1.4, 0.18, 0.18), "black")


# ------------------------------------------------------------------ outside

func _outside() -> void:
	overhead = true
	# The breakwater, a light at the end of it, and a ship waiting to come in.
	for i in 13:
		var x := -152.0 + i * 11.5
		rock(x, -3.0, 160.0 + 2.0 * sin(i * 2.3), 13.0, 5.0 + sin(i * 1.7), i * 47.0)
	fill(-150.0, -14.0, -3.0, 1.4, 157.4, 160.6, "concrete")
	lathe(at(-10.0, -3.0, 159.0), [Vector2(5.0, 0.0), Vector2(4.4, 5.0)], 12, "concrete")
	lathe(at(-10.0, 2.0, 159.0), [Vector2(2.4, 0.0), Vector2(1.9, 7.0)], 12, "pale")
	lathe(at(-10.0, 9.0, 159.0), [Vector2(2.6, 0.0), Vector2(2.6, 0.4)], 12, "red")
	lathe(at(-10.0, 11.6, 159.0), [Vector2(1.9, 0.0), Vector2(0.3, 1.4)], 12, "red")
	light_up(Vector3(-10.0, 10.5, 159.0), 30.0, 0.4, 2.0, Color(1.0, 0.92, 0.75), Vector3(1.6, 1.8, 1.6))
	fill(-128.0, -52.0, -2.0, 7.0, 204.0, 218.0, "navy")
	fill(-128.1, -51.9, -2.0, 1.4, 203.9, 218.1, "red")
	fill(-124.0, -112.0, 7.0, 21.0, 205.0, 217.0, "yellow")
	for i in 6:
		fill(-107.0 + i * 8.6, -100.0 + i * 8.6, 7.0, 9.6 + 2.6 * ((i * 2) % 3), 205.0, 217.0, ["red", "teal", "orange", "sky", "green", "yellow"][i])
	overhead = false
	# The town behind the street.
	for b: Array in [[-150.0, -126.0, 14.0, "wall"], [-119.0, -98.0, 20.4, "concrete"], [-90.0, -64.0, 13.0, "pale"], [-56.0, -34.0, 17.0, "cement"], [-27.0, -4.0, 13.0, "wall"]]:
		tower_block(b[0], b[1], -148.0, -134.0, 0, b[2], b[3], "n", 4.0, "dark")
	# Sheds behind the base, and trees on the hill.
	for i in 9:
		var z := -96.0 + i * 24.0
		pine(-170.0 - 4.0 * (i % 3), ground(-170.0 - 4.0 * (i % 3), z), z, 9.0 + 2.0 * (i % 2), 5.0)
	# What closes the west side north and south of the customs shed.
	for r: Array in [[30.4, 127.4], [-127.4, -30.4]]:
		fill(-160.0, -159.2, -0.4, 3.0, r[0], r[1], "concrete")
	fill(-160.0, -141.4, -0.4, 2.6, 127.4, 128.0, "concrete")
	for t: Array in [[-152.0, 44.0], [-148.0, 62.0], [-153.0, 80.0], [-150.0, -46.0], [-153.0, -66.0], [-149.0, -88.0], [-152.0, -110.0]]:
		tree(t[0], 0, t[1], 7.5, 5.0, t[1] * 3.0)
	for t: Array in [[-147.0, 52.0], [-155.0, 70.0], [-149.0, 90.0], [-146.0, -56.0], [-155.0, -80.0], [-146.6, -100.0], [-155.0, -120.0]]:
		bush(t[0], 0, t[1], 2.4)
	for t: Array in [[-150.0, 36.0, 10.0], [-148.0, 72.0, 90.0], [-149.0, -38.0, 0.0], [-148.6, -74.0, 95.0], [-147.0, -118.0, 20.0]]:
		crates(t[0], 0, t[1], t[2])
	container(-152.0, 0, 54.0, 20, "teal")
	container(-151.0, 0, -100.0, 70, "navy")


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-68, DOCK, 0))
	hotspot(Vector3(-20, DOCK, 13))
	hotspot(Vector3(-28, LEDGE, 0))
	hotspot(Vector3(-24, 0, 2.4))
	hotspot(Vector3(-30, SALOON, -3))
	hotspot(Vector3(-10, SUN, -4.4))
	hotspot(Vector3(-35.6, BRIDGE, 2.4))
	hotspot(Vector3(0.9, CRANE, 6))
	hotspot(Vector3(-50, 0.06, -67))
	hotspot(Vector3(-28, PLATES, -48))
	hotspot(Vector3(-84, 0, -61))
	hotspot(Vector3(-99, LEDGE, -13))
	hotspot(Vector3(-55, 0.15, -103.4))
	hotspot(Vector3(-84, 7.15, -109))
	hotspot(Vector3(-24, 0.15, -101.6))
	hotspot(Vector3(-124.8, 0.06, 61))
	hotspot(Vector3(-117, 5.35, 63))
	hotspot(Vector3(-71, 1.3, 62))
	hotspot(Vector3(-72, 5.4, 56.6))
	hotspot(Vector3(-32, 0.1, 58.6))
	hotspot(Vector3(-107, 0.24, 116))
	hotspot(Vector3(-60, BED, 106))
	hotspot(Vector3(-5, 7.15, 111))
	hotspot(Vector3(-7, 0, 57))

	point_spot(Vector3(-54, 0, -89.6))
	point_spot(Vector3(-37, 0.06, -58.4))
	point_spot(Vector3(-51.6, 0, 44.8))
	point_spot(Vector3(-40.6, 0, 80.0))
	point_spot(Vector3(-60, BED, 108.0))
	point_spot(Vector3(-48, DOCK, 13.4))
	point_spot(Vector3(-34, SALOON, 0.6))
	point_spot(Vector3(-13.6, 0, 70.0))
	point_spot(Vector3(-14, 0, 33.4))
	point_spot(Vector3(-10, DOCK, -13.6))
	point_spot(Vector3(-7, SALOON, 1.8))
	point_spot(Vector3(-12, 0, -89.6))
	hill_spot(Vector3(-9, SALOON, -3.4))
	hill_spot(Vector3(-13, 0, 33.4))
	hill_spot(Vector3(-20, DOCK, 13.8))
