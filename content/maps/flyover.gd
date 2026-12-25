extends PropMap
## Flyover: a quarter of the city where two freeways cross, one above the other.
##
## 320 x 256 m of streets. The west half is described here; the east half is the same
## turned round, so what lies north for one team lies south for the other. Orange comes
## in at the bus depot in the west, Blue at the one in the east.
##
##   12 m     the upper freeway, west to east: a long ramp up from each depot and a flat
##            stretch over everything
##    6 m     the lower one, north to south, with a slip road down to the street on
##            either side
##    0 m     the street: a market under the lower freeway, a boulevard under the upper
##   -4 m     a pedestrian subway under the foot of each ramp, and a storm drain that
##            comes together in a chamber under the crossing
##
## Blocks, from the depot to the middle. North of the boulevard: a car park on three
## levels, with a bridge to the ramp, and a block of shops with a bridge from roof to
## roof and on to the slip road. Behind them a school with its court, and a park. South:
## a filling station with a car wash and a workshop, and a shopping arcade. Behind them
## a house half pulled down, and flats round a yard.

const TOP := 12.0
const FREEWAY := 6.0
const KERB := 0.14 ## pavements and yards
const IN := 0.22 ## floors indoors
const UP1 := 3.82
const UP2 := 7.42
const UP3 := 11.02
const ROOM := 3.3 ## from a floor to the ceiling
const PARK1 := 3.4
const PARK2 := 6.6
const SUBWAY := -3.7
const DRAIN := -4.6

## The ramp of the upper freeway.
const FOOT := Vector3(-130, 0.02, 0)
const HEAD := Vector3(-62, TOP, 0)
const SLOPE := 9.99 ## degrees


func build() -> void:
	display_name = "Flyover"
	twin = TURNED
	twin_colors = {"orange": "blue", "red": "teal", "olive": "navy"}
	edges(-160, 160, -128, 128, -12.0)
	_ground()
	_streets()
	_upper()
	_lower()
	_market()
	_boulevard()
	_subway()
	_drain()
	_base()
	_bus_park()
	_merchant()
	_car_park()
	_shops()
	_station()
	_arcade()
	_school()
	_park()
	_ruin()
	_flats()
	_skyline()
	_places()

	# Late on a warm afternoon: long shadows down the streets.
	mood = DayLight.new()
	mood.own_hour = 16.4
	mood.sun_angles = Vector3(-35.0, -58.0, 0.0)
	mood.sun_color = Color(1.0, 0.84, 0.62)
	mood.sun_energy = 1.0
	mood.sky_top = Color(0.22, 0.4, 0.7)
	mood.sky_horizon = Color(0.97, 0.8, 0.6)
	mood.ground_bottom = Color(0.42, 0.36, 0.31)
	mood.ambient_color = Color(0.95, 0.87, 0.82)
	mood.ambient_energy = 0.5
	mood.ambient_sky = 0.45
	mood.fog_color = Color(0.93, 0.78, 0.62)
	mood.fog_density = 0.0011
	mood.night_ambient = 0.85
	mood.shadow_distance = 64.0
	mood.shadow_layers = 2
	mood.shadow_bias = 0.1
	mood.shadow_normal_bias = 2.0


# ------------------------------------------------------------------ the ground

func _ground() -> void:
	paint("asphalt", Color(0.115, 0.113, 0.115), Surface.GROUND)
	paint("court", Color(0.24, 0.07, 0.045), Surface.GROUND)
	paint("key", Color(0.06, 0.16, 0.12), Surface.GROUND)
	terrain(-160, 160, -128, 128, 8.0,
			func(_x: float, _z: float) -> float: return 0.0,
			func(_place: Vector3, _up: Vector3) -> String: return "asphalt",
			[], [
				[-160.0, -144.0, -32.0, 32.0],
				[-123.0, -119.6, 14.9, 22.0], [-123.0, -119.6, -22.0, -14.9],
				[-53.0, -46.4, -3.2, 0.0],
				[-3.2, 0.0, 32.0, 38.6],
				[-10.4, -8.6, 4.4, 6.2],
			])
	overhead = true
	fill(-420, 420, -0.5, 0.0, 128, 420, "asphalt")
	fill(-420, -160, -0.5, 0.0, -128, 128, "asphalt")
	overhead = false
	for x: float in [-118.0, -60.0]:
		for z: float in [14.0, 70.0, -58.0, -118.0]:
			slab(x, x + 44.0, z, z + (44.0 if absf(z) < 60.0 else 48.0), KERB, "paving", 0.5)


func _zebra(x: float, z: float, across_x: bool) -> void:
	for i in 7:
		var off := (i - 3) * 1.5
		marking(Vector3(x, 0, z) + (Vector3(off, 0, 0) if across_x else Vector3(0, 0, off)), 0.7 if across_x else 3.0, 3.0 if across_x else 0.7, "line")


func _streets() -> void:
	# The lines down the middle.
	for i in 25:
		var z := -112.0 + i * 9.4
		if absf(absf(z) - 64.0) > 8.0 and absf(z) > 17.0:
			marking(Vector3(-67, 0, z), 0.16, 3.2, "line")
			if absf(z) > 24.0:
				marking(Vector3(-124, 0, z), 0.16, 3.2, "line")
	for z: float in [64.0, -64.0]:
		for i in 11:
			var x := -114.0 + i * 9.4
			if absf(x + 67.0) > 9.0:
				marking(Vector3(x, 0, z), 3.2, 0.16, "line")
	for z: float in [123.0, -123.0]:
		for i in 14:
			marking(Vector3(-152.0 + i * 10.6, 0, z), 3.0, 0.16, "line")
	for z: float in [10.6, -10.6]:
		for i in 9:
			marking(Vector3(-106.0 + i * 9.8, 0, z), 3.0, 0.16, "line")
	for z: float in [56.0, 72.0, -56.0, -72.0, 16.2, -16.2]:
		_zebra(-67, z, true)
	for z: float in [64.0, -64.0]:
		_zebra(-76, z, false)
		_zebra(-58, z, false)
		_zebra(-18, z, false)
	# Parked along the kerbs, and left standing.
	van(-61.6, 0, 26, 0, "yellow")
	car(-61.5, 0, 44, 2, "green")
	car(-68.6, 0, 82, 196, "sky")
	van(-72.4, 0, 106, 180, "olive")
	bus(-68, 0, -36, 176, "red")
	car(-61.5, 0, -27, 0, "yellow")
	lorry(-71.6, 0, -88, 180, "yellow")
	lorry(-101, 0, 64.8, 84, "yellow")
	van(-41, 0, 63.4, 100, "red")
	lorry(-100, 0, -64.4, 97, "red")
	car(-85, 0, -68.4, -90, "yellow")
	van(-28, 0, -63.2, 70, "yellow")
	for c: Array in [[-120.6, 56, 180, "red"], [-126.0, 82, 14, "navy"], [-127.6, -40, 0, "red"], [-122.6, -78, 160, "green"]]:
		car(c[0], 0, c[1], c[2], c[3])
	# Somebody meant to keep the traffic out: walls and blocks across the lanes.
	for b: Array in [[-124.6, 34, 84], [-127.0, 66, 10], [-121.6, 71, 80], [-124.0, 100, 95], [-122.0, 111, 20], [-125.6, -57, 88], [-120.8, -66, 5], [-125.0, -92, 80],
			[-67.4, 60, 90], [-64.0, 72, 84], [-68.0, 92, 100], [-66.8, -56, 88], [-70.6, -68, 10], [-65.4, -98, 86], [-50, 66.6, 5], [-50, -66.0, 176], [-108, 61.6, 0], [-22, 61.4, 8], [-112, -62.0, 170]]:
		barrier(b[0], 0, b[1], b[2], 3.6)
	for d: Array in [[-129.0, 28.0], [-119.6, 45.0], [-128.4, 93.0], [-119.8, -46.0], [-128.6, -72.0], [-79.6, 64.6], [-80.4, -62.4], [-62.0, 62.0], [-72.6, -62.0]]:
		dragon(d[0], 0, d[1], d[0] * 7.0)
	for c: Array in [[-138.6, 34.6], [-131.0, 101.0], [-137.0, -36.4], [-131.6, -114.0], [-90, 66.8], [-36, -66.6]]:
		crates(c[0], 0, c[1], c[0] * 5.0)
	# Where the streets end: blocks, and what was stopped in front of them.
	van(-124.5, 0, 125.0, 82, "yellow")
	lorry(-66.5, 0, 125.2, 97, "red")
	lorry(-124.5, 0, -125.0, -82, "red")
	container(-66.5, 0, -125.2, 97, "yellow")
	for x: float in [-129.4, -118.5, -73.6, -60.5]:
		dragon(x, 0, 124.4, x)
		dragon(x, 0, -124.4, -x)
	van(-88, 0, 125.4, 90, "navy")
	car(-32, 0, 125, 90, "yellow")
	lorry(-96, 0, -125, 90, "green")
	for l: Array in [[-59, 20, -90], [-75, 40, 90], [-59, 74, -90], [-75, 112, 90], [-75, -22, 90], [-59, -46, -90], [-117, 56, -90], [-117, -48, -90]]:
		street_lamp(l[0], KERB, l[1], l[2], 5.6, not l[1] in [74, 112, -48])
	for t: Array in [[-58.6, 36], [-58.6, 50], [-75.4, 54], [-58.6, -22], [-58.6, -52], [-75.4, -76], [-75.4, -110]]:
		tree(t[0], KERB, t[1], 6.4, 4.2, t[1])


# ------------------------------------------------------------------ the freeways

## There is a lot in this map, so its pillars, crates and lockers are made of fewer
## pieces than those of the kit.
func column(x: float, z: float, y0: float, y1: float, width: float, color: String) -> void:
	lathe(at(x, 0, z), [Vector2(width * 0.52, y0), Vector2(width * 0.52, y1)], 8, color)


func crate(x: float, y: float, z: float, wide: float, high: float, yaw_deg := 0.0, color := "wood", deep := 0.0) -> void:
	var size := Vector3(wide, high, deep if deep > 0.0 else wide)
	hollow(BOARD, func() -> void: block(at(x, y + high * 0.5, z, yaw_deg), size, color))
	if high >= 0.6:
		detail(at(x, y + high - 0.05, z, yaw_deg), Vector3(size.x + 0.03, 0.1, size.z + 0.03), "timber")


func lockers(x: float, y: float, z: float, long: float, yaw := 0.0, color := "teal", high := 2.0, deep := 0.55) -> void:
	var here := at(x, y, z, yaw)
	hollow(TIN, func() -> void: block(here * at(0, high * 0.5, 0), Vector3(long, high, deep), color))
	var n := maxi(roundi(long / 1.3), 2)
	for i in n - 1:
		detail(here * at(-long * 0.5 + (i + 1) * long / n, high * 0.5, 0), Vector3(0.05, high - 0.1, deep + 0.02), "black")


## How high the ramp of the upper one is.
func _ramp_at(x: float) -> float:
	return lerpf(FOOT.y, HEAD.y, (x - FOOT.x) / (HEAD.x - FOOT.x))


## The parapet along a sloping edge, from x to x at one z or along Z likewise.
func _parapet_up(from: Vector3, to: Vector3) -> void:
	rail(from, to, "concrete", 1.0, 0.95, 0.3)


func _upper() -> void:
	var half := (FOOT + HEAD) * 0.5
	ramp(FOOT, half, 14.0, "asphalt", 0.8)
	ramp(half, HEAD, 14.0, "asphalt", 0.8)
	embank(FOOT, Vector3(-111, _ramp_at(-111), 0), 14.0, "concrete", -0.65, 7, 0.3)
	fill(-62, 62, TOP - 0.8, TOP - 0.1, -7, 7, "concrete")
	fill(-62, 62, TOP - 0.1, TOP, -7, 7, "asphalt")
	# Its edges, open to the bridge from the car park and to the stairs.
	_parapet_up(Vector3(-130, 0.02, -7.15), Vector3(-62, TOP, -7.15))
	_parapet_up(Vector3(-130, 0.02, 7.15), Vector3(-93.8, _ramp_at(-93.8), 7.15))
	_parapet_up(Vector3(-91.4, _ramp_at(-91.4), 7.15), Vector3(-62, TOP, 7.15))
	fill(-62, 62, TOP - 0.95, TOP, -7.3, -7.0, "concrete")
	rail_x(-7.15, -62, 62, TOP, "concrete", [[-9.57, 4.5]], 1.0, 0.3)
	# What it stands on.
	for x: float in [-103, -85, -67, -49, -31, -13]:
		var under := (_ramp_at(x) if x < -62.0 else TOP) - 0.75
		for z: float in [-4.5, 4.5]:
			column(x, z, -0.5, under, 1.2, "concrete")
		overhead = true
		fill(x - 0.7, x + 0.7, under - 0.8, under + 0.05, -6.6, 6.6, "concrete")
		overhead = false
	# Walls between the lanes, with ways through. The middle itself is free.
	for run: Array in [[-122, -110, 1.2], [-104, -95, -1.2], [-88, -79, 1.2], [-74, -66, -1.2]]:
		rail(Vector3(run[0], _ramp_at(run[0]), run[2]), Vector3(run[1], _ramp_at(run[1]), run[2]), "concrete", 0.95, 0.3, 0.36)
	for x: float in [-58, -53.8, -42, -37.8, -26, -21.8, -8]:
		barrier(x, TOP, 0, 90, 4.0)
	for i in 11:
		for z: float in [-3.6, 3.6]:
			marking(Vector3(-55.0 + i * 11.0, TOP, z), 3.0, 0.14, "line")
	# A standstill in both directions.
	for v: Array in [["car", -123, -3.4, "red"], ["van", -113, -5, "yellow"], ["lorry", -100, -3.2, "sky"], ["van", -75, -3.0, "red"],
			["car", -118, 3.4, "sky"], ["truck", -105, 4.8, "olive"], ["car", -83, 3.0, "yellow"]]:
		var up: bool = v[2] < 0.0
		vehicle(v[0], Vector3(v[1], _ramp_at(v[1]), v[2]), 90.0 if up else -90.0, v[3], SLOPE if up else -SLOPE)
	for v: Array in [["car", -55, -3.2, 92, "yellow"], ["bus", -43, -4.2, 84, "red"], ["van", -29, -3.4, 90, "green"], ["lorry", -17, -2.8, 97, "navy"],
			["car", -52, 4.4, -84, "navy"], ["truck", -36, 4.2, -96, "olive"], ["car", -23, 3.6, -90, "yellow"]]:
		vehicle(v[0], Vector3(v[1], TOP, v[2]), v[3], v[4])
	crate(-10.6, TOP, 2.6, 1.0, 0.9, 20)
	crates(-13, TOP, 1.4, 10, false)
	for x: float in [-36, -14]:
		street_lamp(x, TOP + 0.9, -7.15, 0, 5.0, false)
	overhead = true
	for x: float in [-50.0]:
		# A sign across it.
		for z: float in [-7.15, 7.15]:
			fill(x - 0.15, x + 0.15, TOP, TOP + 6.4, z - 0.15, z + 0.15, "steel")
		fill(x - 0.12, x + 0.12, TOP + 5.6, TOP + 5.9, -7, 7, "steel")
		hollow(TIN, func() -> void: fill(x - 0.2, x - 0.12, TOP + 4.6, TOP + 6.4, -6.2, -1.0, "green"))
		detail(at(x - 0.23, TOP + 5.9, -4.4), Vector3(0.03, 0.24, 2.6), "line")
		detail(at(x - 0.23, TOP + 5.2, -3.8), Vector3(0.03, 0.24, 3.6), "line")
	overhead = false


func _lower() -> void:
	fill(-7, 7, FREEWAY - 0.8, FREEWAY - 0.1, -128, 128, "concrete")
	fill(-7, 7, FREEWAY - 0.1, FREEWAY, -128, 128, "asphalt")
	fill(-7.3, -7.0, FREEWAY - 0.95, FREEWAY, -128, 128, "concrete")
	rail_z(-7.15, -128, 128, FREEWAY, "concrete", [[-8.2, 1.8], [17.5, 6.2]], 1.0, 0.3)
	overhead = true
	fill(-7, 7, FREEWAY - 0.8, FREEWAY - 0.1, 128, 181, "concrete")
	fill(-7, 7, FREEWAY - 0.1, FREEWAY, 128, 181, "asphalt")
	fill(-7.3, -7.0, FREEWAY - 0.95, FREEWAY + 1.0, 128, 181, "concrete")
	fill(7.0, 7.3, FREEWAY - 0.95, FREEWAY + 1.0, 128, 181, "concrete")
	overhead = false
	for z: float in [16, 34, 52, 76, 94, 112, 134, 156]:
		column(-4.6, z, -0.5, FREEWAY - 0.75, 1.1, "concrete")
		column(-4.6, -z, -0.5, FREEWAY - 0.75, 1.1, "concrete")
		overhead = true
		fill(-6.6, 6.6, FREEWAY - 1.5, FREEWAY - 0.75, z - 0.6, z + 0.6, "concrete")
		overhead = false
	for z: float in [110, 105.8, 92, 87.8, 72, 67.8, 50, 45.8, 30, 25.8, 7]:
		barrier(0.0, FREEWAY, z, 0, 4.0)
	for i in 12:
		for x: float in [-3.6, 3.6]:
			marking(Vector3(x, FREEWAY, 5.0 + i * 10.6), 0.14, 3.0, "line")
	for v: Array in [["van", -4, 107, 4, "sky"], ["lorry", -3.4, 90, 0, "yellow"], ["truck", -3.6, 61, 3, "olive"], ["car", -3.6, 9, 0, "yellow"],
			["truck", -4.4, -21, -3, "olive"], ["car", -3.6, -36, 5, "red"], ["lorry", -3.4, -53, -4, "yellow"], ["van", -5, -70, 0, "green"], ["pickup", -4.6, -98, 3, "red"]]:
		vehicle(v[0], Vector3(v[1], FREEWAY, v[2]), v[3], v[4])
	bus(-2.4, FREEWAY, 123.6, 80, "yellow")
	for z: float in [44.0, 92.0, -66.0]:
		street_lamp(-7.15, FREEWAY + 0.9, z, 90, 4.6, z == 92.0)

	# The slip road, down to the north on this side.
	fill(-12.6, -7.3, FREEWAY - 0.8, FREEWAY - 0.1, 14, 21, "concrete")
	fill(-12.6, -7.3, FREEWAY - 0.1, FREEWAY, 14, 21, "asphalt")
	ramp(Vector3(-10.1, 0.02, 57), Vector3(-10.1, FREEWAY, 21), 5.0, "asphalt", 0.7)
	embank(Vector3(-10.1, 0.02, 57), Vector3(-10.1, 3.3, 37.25), 5.0, "concrete", -0.65, 7, 0.3)
	_parapet_up(Vector3(-12.75, 0.02, 57), Vector3(-12.75, FREEWAY, 21))
	_parapet_up(Vector3(-7.45, 0.02, 57), Vector3(-7.45, FREEWAY, 21))
	fill(-12.9, -12.6, FREEWAY - 0.95, FREEWAY, 13.7, 21, "concrete")
	fill(-12.6, -7.3, FREEWAY - 0.95, FREEWAY, 13.7, 14.0, "concrete")
	rail_z(-12.75, 13.7, 21, FREEWAY, "concrete", [[18.0, 2.0]], 1.0, 0.3)
	rail_x(13.85, -12.6, -7.3, FREEWAY, "concrete", [], 1.0, 0.3)
	for x: float in [-11.8, -8.4]:
		column(x, 23.0, -0.5, 5.0, 0.8, "concrete")
	for b: Array in [[-8.85, 28.0], [-11.35, 34.0], [-8.85, 40.0], [-11.35, 46.0]]:
		block(at(b[0], lerpf(FREEWAY, 0.0, (b[1] - 21.0) / 36.0) + 0.4, b[1]), Vector3(0.7, 1.4, 1.8), "concrete")

	# Stairs from the street to both, on the other side of the crossing.
	_stair_tower(Vector3(-10.72, 0, -9.1), [0.0, 3.0, FREEWAY, 9.0, TOP], 5.0, 2.0, 2.3, -1, "red", {2: ["e"], 4: ["end"]})


## A stairwell out in the open, with rails round its landings and posts under them.
## The way out on level i, a landing at the end where it starts, is on the sides
## `open[i]`: "w", "e" or "end".
func _stair_tower(foot: Vector3, levels: Array, run: float, width: float, over: float, way: int, rail_color: String, open: Dictionary) -> void:
	const PAD := 1.8
	stairwell(foot, levels, run, width, over, way, "steel", rail_color, PAD)
	var x0 := minf(foot.x, foot.x + over) - width * 0.5 - RAIL_WIDE
	var x1 := maxf(foot.x, foot.x + over) + width * 0.5 + RAIL_WIDE
	for i in range(1, levels.size()):
		var far := i % 2 == 1
		var inner := foot.z + (run * way if far else 0.0)
		var outer := inner + PAD * way * (1.0 if far else -1.0)
		var ways: Array = open.get(i, [])
		if not ways.has("w"):
			rail_z(x0 + 0.06, minf(inner, outer), maxf(inner, outer), levels[i], rail_color)
		if not ways.has("e"):
			rail_z(x1 - 0.06, minf(inner, outer), maxf(inner, outer), levels[i], rail_color)
		if not ways.has("end"):
			rail_x(outer + signf(inner - outer) * 0.06, x0, x1, levels[i], rail_color)
	# Nothing goes on up from the last one.
	rail_x(foot.z - way * 0.06, foot.x - width * 0.5 - RAIL_WIDE, foot.x + width * 0.5 + RAIL_WIDE, levels[-1], rail_color)
	var last: float = levels[levels.size() - 2]
	for x: float in [x0 + 0.1, x1 - 0.1]:
		post(x, 0, foot.z + (run + PAD + 0.12) * way, last + 1.0, 0.2, "steel")


# ------------------------------------------------------------------ under them

func _market() -> void:
	# North of the crossing the slip road is on this side, and the stair of the drain
	# comes up in the middle.
	for s: Array in [[-3.4, 24.6, 0, "yellow"], [3.2, 44.4, 90, "sky"], [-3.4, 46.0, -90, "red"], [-14.6, 28.0, 90, "green"], [-14.6, 36.0, 90, "red"], [-14.6, 45.0, 90, "yellow"]]:
		stall(s[0], 0, s[1], s[2], s[3])
	for c: Array in [[-1.4, 20.6, 0], [3.8, 38.8, 40], [-14.6, 52.0, 80]]:
		crates(c[0], 0, c[1], c[2])
	pallet(-5.4, 0, 29.6, 5, 1.2)
	pallet(3.6, 0, 30.2, 80, 0.9)
	pallet(-14.7, 0, 32.2, 80, 1.2)
	# South of it.
	for s: Array in [[-13.6, -22.4, 0, "red"], [-9.0, -24.8, 180, "yellow"], [-13.4, -33.0, 90, "green"], [-8.6, -36.4, 180, "red"], [-9.2, -48.0, 90, "yellow"], [-3.4, -42.6, 0, "green"]]:
		stall(s[0], 0, s[1], s[2], s[3])
	crates(-14.0, 0, -28.0, 30)
	crates(-6.0, 0, -30.4, 0, false)
	crates(-13.4, 0, -51.8, 90)
	pallet(-10.4, 0, -41.0, 20, 1.2)
	bench(-6.6, 0, -40.0, 90)
	van(-10.8, 0, -55.0, 74, "red")
	planter(-15.2, 0, -38.4, 3.4, 90)
	table(-6.0, 0, -51.4, 2.2, 20)
	table(-10.6, 0, -30.6, 2.2, 95)
	# Strings of bulbs between the piers.
	wire(Vector3(-4.6, 4.2, 16.4), Vector3(4.6, 4.2, 33.6), 0.7, 0.03)
	wall_lamp(-2, 4.3, 42, 0, 14.0, 1.6, 0.35)
	wall_lamp(-6.0, 4.3, -34, 90, 13.0, 1.6, 0.35)

	# Further north: ramps to skate on, and a bus stop.
	for r: Array in [[-13.6, 84.0, 90.0], [-13.6, 104.0, 90.0]]:
		hollow(PARTITION, func() -> void: extrude(at(r[0], 0, r[1], r[2] + 90.0), [Vector2(-1.8, 0.0), Vector2(1.8, 0.0), Vector2(1.8, 1.5), Vector2(1.0, 1.5)], 6.0, "sky"))
	block(at(-9.4, 0.5, 94, 0), Vector3(1.4, 1.0, 6.0), "concrete")
	detail(at(-9.4, 1.02, 94, 0), Vector3(1.44, 0.06, 6.04), "yellow")
	hollow(TIN, func() -> void: fill(-11.6, -11.5, 0.75, 0.85, 98, 102, "red"))
	for z: float in [98.3, 101.7]:
		post(-11.55, 0, z, 0.8, 0.1, "red")
	pallet(-2.0, 0, 84, 30, 1.3)
	skip(-1.8, 0, 98.6, 90, "red")
	crates(-1.4, 0, 106, 20)
	drums(-8.6, 0, 80.6, 0, ["red", "yellow", "red"])
	container(-11.6, 0, 113.6, 84, "olive")
	bench(-14.8, 0, 94, 90)
	barrier(-8, 0, 74.4, 90)
	barrier(-13, 0, 74.4, 86)
	# And further south: where the city keeps its bins and its blocks.
	container(-12.6, 0, -78.6, 4, "red", true)
	container(-9.4, 0, -80.4, 96, "sky")
	skip(-14.4, 0, -88.6, 90, "green")
	skip(-14.4, 0, -91.4, 90, "yellow")
	truck(-9.4, 0, -100.0, 8)
	pallet(-13.6, 0, -106.0, 10, 1.3, "wood")
	pallet(-12.2, 0, -106.6, 95, 0.9, "wood")
	reel(-6.4, 0, -108.6, 50)
	dragon(-14.0, 0, -112.6, 12)
	dragon(-10.4, 0, -114.0, 60)
	dragon(-7.0, 0, -89.0, 30)
	tank(-1.6, 0, -86.0, 1.4, 3.2, "yellow", 10)
	container(-3.6, 0, -121.4, 94, "red")


func truck(x: float, y: float, z: float, yaw: float, color := "olive") -> void:
	vehicle("truck", Vector3(x, y, z), yaw, color)


## The street under the upper freeway.
func _boulevard() -> void:
	bus(-92, 0, 11.4, 90, "yellow")
	shelter(-84, KERB, 15.6, 180)
	shelter(-40, KERB, 15.2, 180, 5.0)
	car(-78, 0, 9.4, 96, "red")
	van(-52, 0, 11.6, 90, "sky")
	lorry(-84, 0, -10.6, -86, "yellow")
	bus(-37, 0, -11.0, -93, "red")
	barrier(-54, 0, -11.6, 84, 4)
	# Between the piers.
	planter(-94, 0, 4.5, 5.0)
	planter(-94, 0, -4.5, 5.0)
	planter(-76, 0, 4.5, 6.0)
	planter(-76, 0, -4.5, 6.0)
	stall(-58, 0, 2.0, 0, "red")
	planter(-58, 0, -4.6, 5.0)
	planter(-40, 0, 4.5, 6.0)
	planter(-40, 0, -4.5, 6.0)
	crates(-34.6, 0, 0.6, 15)
	stall(-24, 0, 3.4, 0, "yellow")
	stall(-22, 0, -4.0, 180, "green")
	bench(-26.6, 0, -2.4, 90)
	container(-104, 0, 1.6, 86, "red")
	crates(-88, 0, 0.4, 20)
	car(-79, 0, -0.4, -80, "sky")
	drums(-100, 0, -3.0, 0, ["yellow", "navy", "yellow"])
	pallet(-109, 0, -9.6, 70, 1.2)
	barrier(-70.6, 0, 0, 0, 5)
	barrier(-63.4, 0, 0, 0, 5)
	container(-1.5, 0, -11.0, 82, "sky")
	car(-14.6, 0, 10.8, 60, "red")
	crates(-4.6, 0, 1.4, 60)
	sandbags(-8.6, 0, -2.4, 3.0, 90, 1.2)
	wall_lamp(-40, 4.6, 0, 0, 16.0, 1.5, 0.2)


# ------------------------------------------------------------------ below

## Under the foot of the ramp, from one pavement to the other.
func _subway() -> void:
	var x0 := -123.0
	var x1 := -119.6
	var roof := -1.0
	slab(x0, x1, -14.4, 14.4, SUBWAY, "tiles", 0.4)
	for x: float in [x0 - 0.15, x1 + 0.15]:
		fill(x - 0.15, x + 0.15, SUBWAY - 0.4, -0.05, -22.3, 22.3, "pale")
	overhead = true
	fill(x0, x1, roof, -0.45, -14.9, 14.9, "pale")
	overhead = false
	for end: float in [-1.0, 1.0]:
		stairs(Vector3(x0 + 1.7, SUBWAY, 14.4 * end), Vector3(x0 + 1.7, 0.02, 22.0 * end), 3.4, "steel")
		fill(x0, x1, SUBWAY - 0.4, -0.35, minf(22.0 * end, 22.3 * end), maxf(22.0 * end, 22.3 * end), "pale")
		var hole := [x0, x1, minf(14.9 * end, 22.0 * end), maxf(14.9 * end, 22.0 * end)]
		guard(hole, 0.0, "red", ["z1" if end > 0.0 else "z0"])
		# A roof of glass over it.
		for x: float in [x0 - 0.06, x1 + 0.06]:
			for z: float in [15.0, 18.4, 21.6]:
				hollow(TIN, func() -> void: fill(x - 0.05, x + 0.05, 1.0, 2.7, z * end - 0.05, z * end + 0.05, "red"))
		overhead = true
		hollow(TIN, func() -> void:
			for z: float in [15.0, 18.4, 21.6]:
				fill(x0 - 0.1, x1 + 0.1, 2.66, 2.76, z * end - 0.05, z * end + 0.05, "red"))
		overhead = false
		tint = GlassPane.GREY
		for z: float in [16.7, 20.0]:
			pane(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x0 + 1.7, 2.8, z * end)), Vector3(3.6, 3.2, 0.04))
		tint = GlassPane.CLEAR
	machine(-122.5, SUBWAY, -5.0, 1.0, 1.9, 0.8, 90, "red")
	bench(-122.6, SUBWAY, 4.6, 90, 1.8)
	crate(-120.2, SUBWAY, 1.0, 0.9, 0.9, 6)
	for z: float in [-9.0, 0.0, 9.0]:
		strip_light(-121.3, roof, z, false, 9.0 if z == 0.0 else 0.0, 0.9, 1.1)
	for z: float in [-7.0, 0.6, 8.0]:
		detail(at(-119.62, SUBWAY + 1.5, z), Vector3(0.05, 1.3, 1.9), "yellow" if z > 0.0 else "sky")


## Tunnels from the street into a chamber under the crossing.
func _drain() -> void:
	var y := DRAIN
	var roof := -1.1
	once(func() -> void:
		slab(-12.4, 12.4, -8.4, 8.4, y, "slate", 0.5)
		overhead = true
		slab(-12, 12, -8, 8, roof + 0.5, "wall", 0.5, [[-10.4, -8.6, 4.4, 6.2], [8.6, 10.4, -6.2, -4.4]])
		overhead = false)
	wall_z(-12.2, -8.4, 8.4, y, roof + 0.5, "wall", [[-1.6, 3.2, 3.0]], 0.4)
	wall_x(8.2, -12, 12, y, roof + 0.5, "wall", [[-1.6, 3.2, 3.0]], 0.4)
	# To the west, and up between the piers.
	_tunnel(false, -3.2, 0.0, -44.0, -12.4, -46.4)
	stairs(Vector3(-44, y, -1.6), Vector3(-53, 0.02, -1.6), 3.2, "steel")
	guard([-53.0, -46.4, -3.2, 0.0], 0.0, "yellow", ["x0"])
	# To the north, and up in the market.
	_tunnel(true, -3.2, 0.0, 8.4, 29.6, 32.0)
	stairs(Vector3(-1.6, y, 29.6), Vector3(-1.6, 0.02, 38.6), 3.2, "steel")
	guard([-3.2, 0.0, 32.0, 38.6], 0.0, "yellow", ["z1"])
	# Rungs up to the boulevard.
	for side: Array in [[-10.7, -10.4, 4.1, 6.5], [-8.6, -8.3, 4.1, 6.5], [-10.4, -8.6, 4.1, 4.4], [-10.4, -8.6, 6.2, 6.5]]:
		fill(side[0], side[1], roof, -0.05, side[2], side[3], "concrete")
	ladder(Vector3(-10.36, y, 5.3), 0.0, Vector3.RIGHT, "steel", 0.03)
	guard([-10.4, -8.6, 4.4, 6.2], 0.0, "yellow", ["x0"])
	# What is in it: thick pillars, a channel, and what the water left.
	for p: Vector2 in [Vector2(-5.6, -4.4), Vector2(-5.6, 3.4)]:
		column(p.x, p.y, y, roof, 1.0, "concrete")
	fill(-1.6, 1.6, y, y + 1.3, -0.5, 0.5, "concrete")
	pipe(Vector3(-11.4, y + 2.7, -7.6), Vector3(4.0, y + 2.7, -7.6), 0.28, "red")
	machine(-9.8, y, -6.9, 2.0, 1.5, 1.2, 0, "green")
	crates(-3.2, y, 6.6, 0, false)
	drums(-11.2, y, 1.6, 0, ["navy", "red"])
	strip_light(-6, roof, 0, false, 12.0, 0.9, 1.1)


## A tunnel of the drain, along Z or along X, from `a0` to `a1`, between two sides.
## The walls go on to `mouth`, where it is open to the sky.
func _tunnel(along_z: bool, s0: float, s1: float, a0: float, a1: float, mouth: float) -> void:
	var piece := func(p0: float, p1: float, low: float, high: float, q0: float, q1: float, color: String) -> void:
		if along_z:
			fill(q0, q1, low, high, p0, p1, color)
		else:
			fill(p0, p1, low, high, q0, q1, color)
	var top := DRAIN + 3.0
	piece.call(a0, a1, DRAIN - 0.4, DRAIN, s0, s1, "slate")
	var far := 38.9 if along_z else -53.3
	var from := minf(a0, far) if not along_z else a0
	var to := maxf(a1, far) if along_z else a1
	piece.call(from, to, DRAIN - 0.4, -0.05, s0 - 0.3, s0, "wall")
	piece.call(from, to, DRAIN - 0.4, -0.05, s1, s1 + 0.3, "wall")
	if along_z:
		fill(s0, s1, DRAIN, -0.4, 38.6, 38.9, "wall")
	else:
		fill(-53.3, -53.0, DRAIN, -0.4, s0, s1, "wall")
	overhead = true
	piece.call(minf(a0, a1), maxf(a0, a1), top, top + 0.4, s0, s1, "wall")
	# Over the foot of the stair the ceiling is higher.
	var step := a1 if along_z else a0
	piece.call(minf(step, mouth), maxf(step, mouth), -0.9, -0.5, s0, s1, "wall")
	if along_z:
		fill(s0, s1, top, -0.5, step - 0.3, step, "wall")
	else:
		fill(step, step + 0.3, top, -0.5, s0, s1, "wall")
	overhead = false
	var n := 3
	for i in n:
		var a := lerpf(a0, a1, (i + 0.5) / n)
		var side := s0 + 0.5 if i % 2 else s1 - 0.5
		if along_z:
			strip_light(-1.6, top, a, true, 9.0 if i == 1 else 0.0, 0.8, 1.0)
		else:
			strip_light(a, top, -1.6, false, 9.0 if i == 1 else 0.0, 0.8, 1.0)
		if i != 1:
			crate(side if along_z else a, DRAIN, a if along_z else side, 0.9, 0.9, i * 9.0)


# ------------------------------------------------------------------ the depots

func _base() -> void:
	hall(-160, -144, -32, 32, 5.4,
			[door(-25, 3.0, 2.8), door(-8.5, 3.0, 2.8), door(9, 3.0, 2.8), door(26, 3.0, 2.8)],
			[door(-17, 3.0, 2.8), door(0, 3.0, 2.8), door(17.5, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "cement", "roof": "steel", "trim": "orange"})
	for z: float in [-26.0, -9.0, 9.0, 26.0]:
		lockers(-159.6, 0, z, 3.6, 90, "orange")
	for z: float in [-21.0, 4.6, 21.6]:
		bench(-157, 0, z, 90, 2.6)
	crates(-149.6, 0, -29.4)
	crates(-149.6, 0, 30.0, 180)
	for z: float in [-27.0, -21.0, -13.0, -5.0, 5.0, 13.0, 27.0]:
		for x: float in [-155.0, -150.6]:
			spawn_to(x, z, -147.2, (-17.0 if z < -9.0 else (0.0 if z < 9.0 else 17.5)), 0.0)
	# What stands before the doors, so that nobody shoots in from the ramp.
	for z: float in [-25.0, 26.0]:
		fill(-137.4, -136.8, -0.4, 2.8, z - 3.4, z + 3.4, "concrete")
		fill(-137.5, -136.7, 2.8, 2.95, z - 3.5, z + 3.5, "orange")
	bus(-138.4, 0, -8.6, 2, "orange")
	bus(-138.0, 0, 9.6, 176, "orange")
	barrier(-134.6, 0, -8.5, 0, 5.0)
	barrier(-134.6, 0, 9.4, 0, 5.0)
	dragon(-133.4, 0, 0, 20)
	container(-134.0, 0, -17.0, 8, "orange")
	van(-133.6, 0, 18.4, 14, "yellow")
	shelter(-133.2, 0, 28.6, -90)
	crates(-134.6, 0, -30.6, 80)
	drums(-139.4, 0, 18.4, 0, ["red", "red", "navy"])
	pallet(-139.6, 0, -17.6, 80, 1.2)
	for z: float in [-31.0, 31.5]:
		street_lamp(-143.2, 0, z, 90, 5.6, z > 0.0)
	lookout(-139, 10, 40, -124)


## Buses in rows behind the depot, and the shed they are mended in.
func _bus_park() -> void:
	for b: Array in [[-154.5, 42, "red"], [-149.6, 43, "yellow"], [-149.4, 116, "yellow"]]:
		bus(b[0], 0, b[1], 0.0 if int(b[0]) % 2 else 180.0, b[2])
	for x: float in [-152, -147, -142, -137]:
		for z: float in [42.0, 57.5]:
			marking(Vector3(x, 0, z), 0.14, 11, "line")
	slab(-157, -136, 76, 100, 0.12, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-157, -136, 76, 100, 0.12, 5.4, "red", {
			"w": [], "e": [[82, 4.4, 4.2], [94, 4.4, 4.2]],
			"s": [[-152, 4.2, 4.2], [-141, 4.2, 4.2]],
			"n": [door(-154), win(-146, 7.0, 2.8, 1.1)]}, 0.16))
	gable(-157, -136, 76, 100, 5.52, 1.9, false, "steel", "red", 0.16, 0.4)
	for z: float in [84.0, 92.0]:
		overhead = true
		hollow(SHED, func() -> void: strut(Vector3(-157, 5.35, z), Vector3(-136, 5.35, z), 0.24, "steel"))
		overhead = false
	lorry(-152, 0.12, 84, 0, "yellow")
	fill(-145.4, -144.8, 0.12, 1.1, 82, 90, "concrete")
	lockers(-156.5, 0.12, 95.0, 4.0, 90, "navy")
	counter(-149, 0.12, 97.4, 4.0, 0, "red")
	machine(-139.0, 0.12, 88, 2.2, 1.6, 1.4, -90, "green")
	drums(-143.6, 0.12, 97, 0, ["navy", "navy", "yellow", "navy"])
	crates(-155.0, 0.12, 78.8, 0)
	strip_light(-147, 5.2, 88, true, 17.0, 0.5, 1.4)
	# The pump, and a hut for whoever minds it all.
	fill(-134.4, -133.2, 0, 0.2, 64, 70, "concrete")
	machine(-133.8, 0.2, 67, 0.8, 1.6, 1.6, 0, "yellow")
	for z: float in [64.6, 69.4]:
		post(-133.8, 0, z, 1.0, 0.18, "yellow")
	hollow(TIN, func() -> void: storey(-158, -153, 66, 71, 0, 2.7, "yellow", {"e": [door(69.4, 1.7), win(67, 1.4, 2.0, 1.0)], "s": [win(-155.5, 2.6, 2.0, 1.0)]}, 0.12))
	lid(-158, -153, 66, 71, 2.7, "steel", 0.14)
	crates(-147, 0, 71, 25)
	lorry(-139.6, 0, 43, 0, "sky")
	container(-155.4, 0, 58, 0, "olive")
	container(-139.4, 0, 57, 4, "yellow", true)
	container(-139.6, 0, 119, 0, "sky")
	container(-133.4, 0, 106.0, 0, "navy")
	container(-133.4, 0, 112.8, 3, "red")
	skip(-151, 0, 103, 0)
	pallet(-145.6, 0, 104.4, 15, 1.3)
	crates(-156.0, 0, 122.0, 0)
	dragon(-143.0, 0, 109.6, 30)
	dragon(-134.8, 0, 50, 15)
	drums(-134, 0, 82, 0, ["red", "navy"])
	street_lamp(-131.4, 0, 60, -90, 5.6, false)
	rails(Vector3(-131.2, 0, 72), Vector3(-131.2, 0, 90), "yellow", "steel")


## A builders' merchant: racks, heaps and a long shed.
func _merchant() -> void:
	slab(-157, -139, -104, -72, 0.12, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-157, -139, -104, -72, 0.12, 4.6, "olive", {
			"w": [], "e": [[-78, 4.0, 3.4], [-88, 1.8, 2.3], [-98, 4.0, 3.4]],
			"s": [door(-154)], "n": [door(-142.4), win(-150, 5.0, 2.6, 1.1)]}, 0.16))
	lid(-157, -139, -104, -72, 4.72, "steel", 0.2)
	for z: float in [-79.0, -98.0]:
		rack(-148.4, 0.12, z, 7.0, 0, 3.2, 1.1, "yellow")
	rack(-155.9, 0.12, -84, 7.0, 90, 3.2, 1.0, "yellow")
	logs(-150.4, 0.12, -90.0, 90, 5.0)
	counter(-143.4, 0.12, -76.0, 4.0, 90)
	pallet(-142.0, 0.12, -91.6, 10, 1.3)
	pallet(-145.0, 0.12, -85.0, 60, 1.0)
	crates(-154.0, 0.12, -101.4, 0)
	vehicle("forklift", Vector3(-144.6, 0.12, -94.4), 40.0, "yellow")
	partition_x(-94.4, -156.84, -149.0, 0.12, 3.0, "yellow", [door(-152.0)])
	strip_light(-148, 4.7, -82, false, 14.0, 0.5, 1.2)
	strip_light(-148, 4.7, -96, false)
	# The yard: timber, blocks, sand and gravel in bays.
	for i in 4:
		var x := -156.0 + i * 6.2
		fill(x - 0.2, x + 0.2, -0.3, 1.5, -48, -41, "concrete")
	fill(-156.2, -137.2, -0.3, 1.5, -41, -40.6, "concrete")
	for h: Array in [[-153.0, "sand"], [-146.7, "gravel"], [-140.4, "dirt"]]:
		lathe(Transform3D(Basis.from_scale(Vector3(1, 1, 1.1)), Vector3(h[0], -0.1, -44.2)), [Vector2(2.5, 0.0), Vector2(1.4, 1.2), Vector2(0.3, 1.8)], 8, h[1])
	for p: Array in [[-155, -56, 1.3], [-152.6, -56.4, 0.9], [-150.4, -55.6, 1.3], [-155, -61, 0.9], [-152.4, -61.2, 1.3]]:
		pallet(p[0], 0, p[1], p[0] * 3.0, p[2])
	for l: Array in [[-143.6, -55.0, 88], [-143.2, -58.4, 92]]:
		logs(l[0], 0, l[1], l[2], 5.0)
	for z: float in [-54.0, -61.0]:
		block(at(-136.4, 0.6, z), Vector3(1.6, 1.2, 4.6), "concrete")
	lorry(-135.4, 0, -78, 4, "green")
	container(-134.8, 0, -96, 4, "yellow")
	container(-146, 0, -112, 86, "sky")
	container(-153, 0, -110.6, 74, "yellow", true)
	crates(-136, 0, -108, 20)
	reel(-139.4, 0, -109.4, 10, 0.9)
	reel(-138.4, 0, -113.0, 70, 0.75)
	pipe(Vector3(-156, 0.5, -118), Vector3(-146, 0.5, -118), 0.5, "teal")
	pipe(Vector3(-156, 0.5, -119.1), Vector3(-146, 0.5, -119.1), 0.5, "teal")
	pipe(Vector3(-156, 1.38, -118.5), Vector3(-146, 1.38, -118.5), 0.5, "teal")
	skip(-150, 0, -68.6, 0, "yellow")
	street_lamp(-131.6, 0, -66, -90, 5.6, false)
	boards(Vector3(-131.2, 0, -52), Vector3(-131.2, 0, -40), 1.8, "plank", 0.04)
	boards(Vector3(-131.2, 0, -90), Vector3(-131.2, 0, -74), 1.8, "plank", 0.04)


# ------------------------------------------------------------------ the car park

func _car_park() -> void:
	var x0 := -112.0
	var x1 := -80.0
	var z0 := 18.0
	var z1 := 54.0
	var up1 := [-111.6, -106.4, 27.0, 40.0]
	var up2 := [-85.6, -80.4, 30.0, 43.0]
	slab(x0, x1, z0, z1, IN, "cement", 0.4)
	slab(x0, x1, z0, z1, PARK1, "cement", 0.35, [up1])
	slab(x0, x1, z0, z1, PARK2, "cement", 0.35, [up2])
	parapet(x0, x1, z0, z1, IN, "concrete", {"w": [[48, 6.0]], "e": [[21, 3.6], [50, 5.0]], "s": [[-96, 7.0]], "n": [[-90, 6.0]]}, 1.0, 0.4)
	parapet(x0, x1, z0, z1, PARK1, "concrete", {"e": [[20.5, 1.8]]}, 1.0, 0.4)
	parapet(x0, x1, z0, z1, PARK2, "concrete", {"e": [[20.5, 1.8]], "s": [[-92.6, 2.4]]}, 1.0, 0.4)
	incline(Vector3(-109, IN, 24), Vector3(-109, PARK1, 40), 5.2, "cement", "yellow")
	guard(up1, PARK1, "yellow", ["x0", "z1"])
	incline(Vector3(-83, PARK1, 46), Vector3(-83, PARK2, 30), 5.2, "cement", "yellow")
	guard(up2, PARK2, "yellow", ["x1", "z0"])
	for x: float in [-111.6, -104, -96, -88, -80.4]:
		for z: float in [18.4, 24.0, 36.0, 48.0, 53.6]:
			var edge := x < -110.0 or x > -82.0 or z < 20.0 or z > 52.0
			if edge and (absf(x + 96.0) < 16.5 and z > 20.0 and z < 52.0 and x > -110.0 and x < -82.0):
				continue
			if (x < -110.0 and z > 20.0 and z < 44.0) or (x > -82.0 and z > 20.0 and z < 46.5) or (x > -82.0 and z < 20.0):
				continue
			column(x, z, IN, PARK1 - 0.35, 0.5, "concrete")
			column(x, z, PARK1, PARK2 - 0.35, 0.5, "concrete")
	for i in 5:
		for y: float in [IN, PARK1, PARK2]:
			marking(Vector3(-103.0 + i * 3.6, y, 21.4), 0.12, 5.0, "line")
			marking(Vector3(-103.0 + i * 3.6, y, 50.6), 0.12, 5.0, "line")
	for c: Array in [[-101.2, 21.4, 0, "red", 0], [-89.6, 21.6, 180, "navy", 0], [-98, 36, 90, "yellow", 0],
			[-101.2, 50.4, 180, "yellow", 1],
			[-101.2, 21.6, 0, "green", 2], [-90.4, 50.6, 0, "sky", 2]]:
		car(c[0], [IN, PARK1, PARK2][c[4]], c[1], c[2], c[3])
	pallet(-92.4, PARK1, 38, 20, 1.3)
	pallet(-91.0, PARK1, 38.4, 5, 0.9)
	van(-104.4, PARK2, 34, 0, "yellow")
	lorry(-90.6, IN, 43, 90, "olive")
	crates(-102, PARK1, 32, 30)
	crates(-88.4, PARK2, 24.6, 0)
	sandbags(-100, PARK2, 19.2, 4.0, 0, 1.2)
	drums(-86.8, IN, 52, 0, ["red", "yellow", "red"])
	machine(-103, PARK2, 45, 2.6, 1.6, 1.8, 0, "steel")
	lockers(-93.4, IN, 53.2, 2.4, 180, "red")
	# The hut on the roof, where the lift would come out.
	fill(-99, -95, PARK2, PARK2 + 2.6, 40.6, 44.6, "pale")
	fill(-99.2, -94.8, PARK2 + 2.6, PARK2 + 2.8, 40.4, 44.8, "slate")
	for y: float in [PARK1 - 0.35, PARK2 - 0.35]:
		strip_light(-96, y, 36, true, 17.0, 0.5, 1.3)
	_stair_tower(Vector3(-78.93, KERB, 21.4), [KERB, 1.77, PARK1, 5.0, PARK2], 3.2, 1.9, 2.2, 1, "yellow", {2: ["w"], 4: ["w"]})
	# Over to the ramp of the freeway, which is as high here.
	fill(-93.8, -91.4, PARK2 - 0.2, PARK2, 7.0, 18.0, "steel")
	for x: float in [-93.74, -91.46]:
		rail_z(x, 7.3, 18.0, PARK2, "plank")
	tree(-116, KERB, 30, 6.0, 4.0)
	tree(-116, KERB, 42, 6.6, 4.4)
	skip(-114.6, KERB, 56, 0)
	bench(-100, KERB, 56.4, 0)


# ------------------------------------------------------------------ the shops

func _shops() -> void:
	# On the corner a cafe, with a flat over it and a terrace on the roof.
	var steps := [-43.35, -41.35, 20.6, 26.0]
	slab(-57, -41, 17, 33, IN, "tiles", 0.4)
	storey(-57, -41, 17, 33, IN, ROOM, "pale", {
		"w": [win(21.5, 4.0, 2.7, 0.9), win(27, 3.0, 2.7, 0.9)], "e": [door(29.2)],
		"s": [win(-53.6, 4.2, 2.7, 0.9), door(-49.6, 1.8), win(-46.0, 3.4, 2.7, 0.9)], "n": [door(-55), win(-50, 2.4)]}, 0.35, "red")
	slab(-57, -41, 17, 33, UP1, "carpet", 0.3, [steps])
	storey(-57, -41, 17, 33, UP1, ROOM, "pale", {
		"w": [win(21, 2.0), win(29, 2.0)], "e": [], "s": [win(-53.4, 2.4), win(-48, 2.4)], "n": [win(-53, 2.0), win(-44, 1.8)]}, 0.35)
	slab(-57.2, -40.8, 16.8, 33.2, UP2, "concrete", 0.3, [steps])
	parapet(-57.2, -40.8, 16.8, 33.2, UP2, "pale", {"e": [[29.5, 2.1]]}, 0.9)
	for y: Array in [[IN, UP1], [UP1, UP2]]:
		flight(Vector3(-42.35, y[0], 26.0), Vector3(-42.35, y[1], 20.6), 2.0, "steel", "steel", [1])
		rail_z(-43.41, 20.5, 26.0, y[1], "steel")
	rail_x(26.06, -43.35, -41.35, UP2, "steel")
	fill(-41.35, -41.05, UP2, UP2 + 0.9, 20.6, 26.12, "pale")
	partition_x(28.4, -56.65, -45.4, IN, UP1 - 0.3, "red", [door(-47.6)])
	counter(-50.6, IN, 26.6, 4.4)
	table(-54.4, IN, 23.6, 1.8, 90)
	table(-50.6, IN, 21.6, 1.8, 0)
	table(-46.4, IN, 22.6, 1.8, 90)
	lockers(-51.6, IN, 29.0, 3.0, 0, "steel", 1.9)
	partition_z(-46.0, 17.35, 32.65, UP1, UP2 - 0.3, "yellow", [door(22.4), door(30.4)])
	partition_x(25.6, -56.65, -46.06, UP1, UP2 - 0.3, "yellow", [door(-54.6)])
	counter(-50.0, UP1, 31.9, 2.4)
	table(-51.4, UP1, 21.4, 2.0, 0)
	lockers(-47.0, UP1, 24.8, 1.6, 180, "red", 1.9)
	crate(-55.4, UP1, 18.6, 0.9, 0.9, 10)
	table(-51, UP2, 22, 2.2, 0)
	table(-51, UP2, 27, 2.2, 90)
	planter(-55.4, UP2, 25, 5.0, 90)
	planter(-48.6, UP2, 18.6, 5.0, 0)
	tank(-46.6, UP2, 31.2, 0.9, 1.7, "red", 10)
	strip_light(-51, UP1 - 0.3, 23, true, 11.0, 0.5, 1.2)
	strip_light(-51, UP2 - 0.3, 21, true)

	# From roof to roof, and on to the slip road.
	fill(-40.8, -35.2, UP2 - 0.2, UP2, 28.4, 30.6, "steel")
	for z: float in [28.46, 30.54]:
		rail_x(z, -40.8, -35.2, UP2, "plank")
	ramp(Vector3(-12.9, FREEWAY, 18.0), Vector3(-18.8, UP2, 18.0), 2.0, "steel", 0.2)
	for z: float in [16.94, 19.06]:
		rail(Vector3(-12.9, FREEWAY, z), Vector3(-18.8, UP2, z), "plank")

	# A shop for tools and paint, of sheet metal.
	var shed := [-34.8, -32.8, 20.6, 26.0]
	slab(-35, -19, 17, 33, IN, "cement", 0.4)
	hollow(SHED, func() -> void:
		storey(-35, -19, 17, 33, IN, ROOM, "navy", {
			"w": [door(29.2)], "e": [[28.4, 3.4, 2.8]], "s": [win(-30.6, 4.4, 2.7, 0.9), door(-26.6, 1.8), win(-22.4, 4.2, 2.7, 0.9)], "n": [door(-22)]}, 0.2, "yellow"))
	slab(-35, -19, 17, 33, UP1, "cement", 0.3, [shed])
	hollow(SHED, func() -> void:
		storey(-35, -19, 17, 33, UP1, ROOM, "navy", {
			"w": [], "e": [win(21.4, 2.4), win(28.4, 2.4)], "s": [win(-29, 3.0), win(-23, 3.0)], "n": [win(-32, 2.0), win(-22, 2.4)]}, 0.2))
	slab(-35.2, -18.8, 16.8, 33.2, UP2, "steel", 0.3)
	hollow(SHED, func() -> void:
		parapet(-35.2, -18.8, 16.8, 33.2, UP2, "navy", {"w": [[29.5, 2.1]], "e": [[18.0, 2.0]], "n": [[-27.0, Ladder.WIDTH + 0.3]]}, 0.95, 0.16))
	flight(Vector3(-33.8, IN, 26.0), Vector3(-33.8, UP1, 20.6), 2.0, "steel", "steel", [-1])
	rail_z(-32.74, 20.5, 26.0, UP1, "steel")
	rail_x(26.06, -34.8, -32.68, UP1, "steel")
	ladder(Vector3(-27.0, KERB, 33.24), UP2, Vector3.BACK, "steel", 0.04)
	rack(-28.4, IN, 23.0, 5.2, 90, 2.4, 0.9, "yellow")
	lockers(-24.6, IN, 23.0, 5.2, 90, "yellow", 1.9, 0.8)
	counter(-28.6, IN, 30.6, 3.4)
	pallet(-21.0, IN, 23.2, 0, 1.2)
	partition_x(27.0, -32.0, -19.2, UP1, UP2 - 0.3, "steel", [door(-29.6)])
	partition_z(-26.0, 17.2, 26.94, UP1, UP2 - 0.3, "steel", [door(22.0)])
	table(-22.6, UP1, 21.4, 2.4, 0)
	lockers(-27.4, UP1, 26.6, 1.8, 180, "steel", 1.9)
	table(-23, UP1, 30.4, 2.4, 90)
	crates(-29.4, UP1, 31.6, 0, false)
	machine(-24.0, UP2, 22.6, 2.4, 1.5, 2.0, 0, "steel")
	machine(-30.6, UP2, 24.4, 2.0, 1.3, 1.6, 90, "steel")
	solar(-28.6, UP2, 20.0, 180, 4.0)
	strip_light(-26.4, UP1 - 0.3, 25, true)

	# Behind them, along the back street: a laundry and a bakery under one low roof.
	slab(-57, -30, 43, 55, IN, "tiles", 0.4)
	storey(-57, -30, 43, 55, IN, ROOM, "cement", {
		"w": [win(49, 3.0, 2.4, 0.9)], "e": [door(46.4)],
		"s": [door(-52), win(-46.4, 2.6), door(-36.6)], "n": [win(-53.4, 4.0, 2.7, 0.9), door(-48.6, 1.8), win(-40.0, 4.2, 2.7, 0.9), door(-34.0, 1.8)]}, 0.35, "yellow")
	partition_z(-43.6, 43.35, 54.65, IN, UP1 - 0.3, "sky", [door(46.4)])
	slab(-57.2, -29.8, 42.8, 55.2, UP1, "concrete", 0.3)
	parapet(-57.2, -29.8, 42.8, 55.2, UP1, "cement", {"s": [[-40.0, Ladder.WIDTH + 0.3]]}, 0.9)
	ladder(Vector3(-40.0, KERB, 42.76), UP1, Vector3.FORWARD, "steel", 0.04)
	lockers(-50.6, IN, 48.8, 5.0, 0, "steel", 1.1, 0.8)
	lockers(-50.6, IN, 49.7, 5.0, 180, "steel", 1.1, 0.8)
	counter(-38.6, IN, 49.6, 5.0)
	machine(-32.6, IN, 49.6, 2.2, 1.8, 1.4, -90, "steel")
	rack(-41.4, IN, 45.0, 2.6, 0, 2.2, 0.7, "yellow")
	solar(-52, UP1, 49, 180, 5.0)
	solar(-46, UP1, 49, 180, 5.0)
	machine(-36, UP1, 50, 2.0, 1.5, 1.6, 0, "steel")
	crates(-32.0, UP1, 45, 0, false)
	strip_light(-50, UP1 - 0.3, 46, true)
	strip_light(-36, UP1 - 0.3, 52, true)

	# The yard.
	wall_z(-59.4, 34, 42, KERB, 2.4, "cement", [[38.2, 3.4, 9.0]], 0.3)
	skip(-55, KERB, 40.6, 0)
	skip(-47.6, KERB, 34.4, 0, "yellow")
	van(-44.6, KERB, 38.4, 96, "red")
	pallet(-36.6, KERB, 34.8, 0, 1.3)
	crates(-34.0, KERB, 41.0, 0)
	tree(-51.6, KERB, 37.6, 6.4, 4.0)
	lorry(-22, KERB, 45, 182, "red")
	container(-20.4, KERB, 54, 90, "yellow")
	pallet(-26, KERB, 41, 30, 1.2)
	pallet(-26.4, KERB, 50.4, 80, 0.9)
	crates(-19.4, KERB, 37.2, 90)
	boards(Vector3(-16.4, KERB, 34.4), Vector3(-16.4, KERB, 42), 1.8, "plank", 0.04)
	bench(-38.0, KERB, 24.0, 90)
	drums(-37.4, KERB, 19.6, 0, ["yellow", "navy"])
	wall_lamp(-38, UP1 - 0.6, 42.7, 180)


# ------------------------------------------------------------------ the filling station

func _station() -> void:
	# The shop, with a ladder up to its roof.
	slab(-115, -101, -38, -20, IN, "tiles", 0.4)
	hollow(SHED, func() -> void:
		storey(-115, -101, -38, -20, IN, ROOM, "green", {
			"w": [win(-26, 3.0)], "e": [win(-34.6, 4.4, 2.7, 0.9), door(-30.4, 1.9), win(-25.2, 6.4, 2.7, 0.9)], "s": [door(-112)], "n": [win(-105, 3.4, 2.7, 0.9)]}, 0.16, "yellow"))
	slab(-115.2, -100.8, -38.2, -19.8, UP1, "steel", 0.3)
	hollow(SHED, func() -> void: parapet(-115.2, -100.8, -38.2, -19.8, UP1, "yellow", {"s": [[-107, Ladder.WIDTH + 0.3]]}, 0.85, 0.14))
	ladder(Vector3(-107, KERB, -38.24), UP1, Vector3.FORWARD, "steel", 0.04)
	partition_x(-34.0, -114.84, -106.0, IN, UP1 - 0.3, "red", [door(-108.6)])
	rack(-110.6, IN, -24.4, 5.0, 0, 1.8, 0.8, "red", 3)
	lockers(-110.6, IN, -28.4, 5.0, 0, "red", 1.7, 0.7)
	counter(-104.0, IN, -35.0, 3.0, 90)
	lockers(-114.4, IN, -30.6, 3.0, 90, "red", 2.1, 0.7)
	crate(-113.8, IN, -36.8, 0.9, 0.9)
	machine(-111, UP1, -26, 2.0, 1.4, 1.6, 0, "steel")
	crates(-104, UP1, -30, 0, false)
	strip_light(-108, UP1 - 0.3, -27, true, 12.0, 0.6, 1.3)
	# The canopy, on two pillars, with the pumps under it.
	overhead = true
	hollow(SHED, func() -> void:
		fill(-97, -78, 5.0, 5.6, -35, -19.6, "yellow")
		fill(-97.1, -77.9, 5.15, 5.45, -35.1, -19.5, "green"))
	overhead = false
	for x: float in [-92.4, -82.6]:
		fill(x - 0.3, x + 0.3, 0, 5.0, -27.8, -27.2, "steel")
		fill(x - 0.7, x + 0.7, KERB, KERB + 0.2, -32, -22.6, "concrete")
		for z: float in [-30.4, -24.6]:
			machine(x, KERB + 0.2, z, 0.8, 1.7, 1.3, 90, "red")
		strip_light(x, 5.0, -30, false)
		strip_light(x, 5.0, -24, false, 14.0 if x < -90.0 else 0.0, 0.4, 1.8)
	car(-95.4, KERB, -26, 4, "sky")
	van(-87.4, KERB, -30, 176, "red")
	lying_tank(-98.4, KERB, -41.0, 1.0, 4.4, 90, "yellow")
	rails(Vector3(-102, KERB, -43), Vector3(-94, KERB, -43), "yellow", "steel")
	sign_post(-76, KERB, -17, 90, "yellow", 1.6, 1.0)
	pallet(-99.0, KERB, -18.4, 0, 1.0)
	# The car wash.
	hollow(SHED, func() -> void:
		wall_x(-46.4, -116, -103, KERB, 3.6, "sky", [win(-109.5, 6.0, 2.4, 1.0)], 0.16)
		wall_x(-54.0, -116, -103, KERB, 3.6, "sky", [win(-109.5, 6.0, 2.4, 1.0)], 0.16))
	lid(-116, -103, -54.1, -46.3, 3.6, "steel", 0.16, 0.2)
	for x: float in [-112.0, -107.0]:
		for z: float in [-47.7, -52.7]:
			hollow(0.002, func() -> void: lathe(at(x, KERB, z), [Vector2(0.55, 0.1), Vector2(0.55, 2.9)], 10, "red"))
	car(-109.6, KERB, -50.2, 90, "yellow")
	# The workshop.
	slab(-98, -77, -56, -45, IN, "cement", 0.4)
	hollow(SHED, func() -> void:
		storey(-98, -77, -56, -45, IN, 4.0, "red", {
			"w": [door(-53)], "e": [win(-50.5, 4.0, 2.6, 1.0)], "n": [[-93, 4.0, 3.2], [-86, 4.0, 3.2], [-79.6, 1.8, 2.3]], "s": [win(-94, 3.0), door(-88), win(-84.6, 2.4)]}, 0.16))
	lid(-98, -77, -56, -45, IN + 4.0, "steel", 0.2)
	car(-93, IN, -50, 0, "green")
	vehicle("pickup", Vector3(-85.8, IN, -51.0), 180.0, "yellow")
	partition_z(-81.6, -55.84, -45.16, IN, IN + 4.0, "steel", [door(-48.0)])
	lockers(-89.4, IN, -46.2, 1.8, 180, "red", 1.9)
	counter(-79.4, IN, -53.6, 3.0, 0, "red")
	for t: Array in [[-97, -46.4], [-96.2, -46.6], [-90.2, -55.0]]:
		for i in 4:
			hollow(TIN, func() -> void: lathe(at(t[0], IN + i * 0.24, t[1]), [Vector2(0.36, 0.0), Vector2(0.36, 0.22)], 10, "black"))
	strip_light(-89, IN + 4.0, -50, true)
	skip(-100.6, KERB, -56.4, 90, "green")
	crates(-100.8, KERB, -48.6, 90)
	tree(-116.4, KERB, -16.4, 6.0, 4.0)
	planter(-88, KERB, -16.0, 8.0)


# ------------------------------------------------------------------ the arcade

func _arcade() -> void:
	var north := [-41.0, -35.0, -34.6, -22.0]
	var south := [-41.0, -35.0, -50.0, -37.4]
	slab(-56, -20, -54, -18, IN, "tiles", 0.4)
	storey(-56, -20, -54, -18, IN, ROOM, "concrete", {
		"w": [win(-49, 5.0, 2.7, 0.9), door(-36, 2.0), win(-24, 5.0, 2.7, 0.9)],
		"e": [door(-49, 2.0), win(-21.5, 4.0, 2.7, 0.9)],
		"s": [win(-50, 6.0, 2.7, 0.9), door(-38, 4.0, 2.7), win(-26, 6.0, 2.7, 0.9)],
		"n": [win(-50, 6.0, 2.7, 0.9), door(-38, 4.0, 2.7), win(-26, 6.0, 2.7, 0.9)]}, 0.35, "teal")
	slab(-56, -20, -54, -18, UP1, "tiles", 0.3, [north, south])
	storey(-56, -20, -54, -18, UP1, ROOM, "concrete", {
		"w": [win(-49, 4.0), win(-36, 4.0), win(-24, 4.0)],
		"e": [win(-49, 4.0), door(-33.0, 1.9)],
		"s": [win(-50, 5.0), win(-38, 4.0), win(-26, 5.0)],
		"n": [win(-50, 5.0), win(-38, 4.0), win(-26, 5.0)]}, 0.35)
	# Shops on both sides behind glass, below and above.
	for x: float in [-43.0, -33.0]:
		hollow(PARTITION, func() -> void:
			wall_z(x, -53.65, -18.35, IN, UP1 - 0.3, "dark", [door(-51.6, 1.9), win(-47.2, 5.0, 2.7, 0.9), door(-39.0, 1.9), win(-34.8, 5.0, 2.7, 0.9), win(-26.0, 5.0, 2.7, 0.9), door(-20.8, 1.9)], 0.16)
			wall_z(x, -53.65, -18.35, UP1, UP2 - 0.3, "dark", [win(-49.0, 5.0, 2.7, 0.9), door(-43.0, 1.9), win(-31.0, 5.0, 2.7, 0.9), door(-26.0, 1.9)], 0.16))
	for side: Array in [[-55.65, -43.08], [-32.92, -20.35]]:
		partition_x(-42.0, side[0], side[1], IN, UP1 - 0.3, "red")
		partition_x(-30.0, side[0], side[1], IN, UP1 - 0.3, "yellow", [door(side[0] + 3.0)])
		partition_x(-37.0, side[0], side[1], UP1, UP2 - 0.3, "green", [door(side[0] + (9.6 if side[0] < -50.0 else 2.4))])
	# Two stairs up to the bridge in the middle.
	flight(Vector3(-38, IN, -29.0), Vector3(-38, UP1, -34.6), 2.2, "steel", "red")
	flight(Vector3(-38, IN, -43.0), Vector3(-38, UP1, -37.4), 2.2, "steel", "red")
	guard(north, UP1, "plank", ["z0"])
	guard(south, UP1, "plank", ["z1"])
	for z: float in [-34.66, -37.34]:
		rail_x(z, -41.12, -39.1, UP1, "plank")
		rail_x(z, -36.9, -34.88, UP1, "plank")
	# The roof, with a skylight over the middle.
	overhead = true
	slab(-56.3, -19.7, -54.3, -17.7, UP2, "slate", 0.3, [[-41.0, -35.0, -50.0, -22.0]])
	for i in 8:
		var z := -50.0 + i * 4.0
		hollow(TIN, func() -> void: fill(-41, -35, UP2 - 0.24, UP2 - 0.02, z - 0.06, z + 0.06, "steel"))
	overhead = false
	for i in 7:
		pane(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-38, UP2 - 0.04, -48.0 + i * 4.0)), Vector3(6.0, 3.9, 0.04))
	# What they sell.
	counter(-47.0, IN, -46.0, 3.0, 90, "red")
	rack(-52.4, IN, -48.0, 6.0, 90, 2.2, 0.8, "red")
	lockers(-49.6, IN, -35.6, 5.0, 90, "green", 2.1, 0.8)
	counter(-46.0, IN, -32.6, 2.6)
	table(-50.4, IN, -24.0, 2.2, 90)
	table(-47.0, IN, -26.6, 2.2, 0)
	counter(-53.6, IN, -22.6, 4.0, 90)
	lockers(-26.6, IN, -42.5, 5.0, 180, "steel", 2.1, 0.7)
	counter(-28.0, IN, -46.0, 4.0)
	rack(-26.0, IN, -36.0, 6.0, 90, 2.2, 0.8, "yellow")
	lockers(-29.4, IN, -35.2, 5.0, 90, "yellow", 1.9, 0.7)
	counter(-24.4, IN, -26.0, 4.0, 90, "teal")
	crates(-27.6, IN, -20.4, 0, false)
	lockers(-50.0, UP1, -45.6, 5.0, 0, "red", 1.9, 0.6)
	counter(-47.6, UP1, -50.4, 3.4)
	crates(-54.0, UP1, -39.4, 90, false)
	table(-50.4, UP1, -31.4, 2.2, 0)
	table(-47.6, UP1, -22.4, 2.2, 90)
	lockers(-55.2, UP1, -30.0, 4.0, 90, "red", 1.9)
	rack(-26.6, UP1, -44.6, 5.0, 90, 2.2, 0.8, "green")
	counter(-29.8, UP1, -49.4, 3.4, 90)
	table(-26.4, UP1, -24.0, 2.4, 0)
	crates(-22.4, UP1, -20.4, 0, false)
	# On the floor between them.
	planter(-39.8, IN, -24.4, 3.0, 90)
	planter(-41.4, IN, -51.0, 3.0, 90)
	bench(-36.0, IN, -25.0, -90)
	stall(-38.0, IN, -36.0, 90, "yellow", 2.4)
	for z: float in [-27.0, -45.0]:
		strip_light(-49.4, UP1 - 0.3, z, true)
		strip_light(-26.6, UP1 - 0.3, z, true)
		strip_light(-49.4, UP2 - 0.3, z, true)
		strip_light(-26.6, UP2 - 0.3, z, true)
	light_up(Vector3(-38, 3.4, -45), 17.0, 0.5, 1.5, Color(0.95, 0.97, 1.0))
	light_up(Vector3(-38, 3.4, -25), 17.0, 0.5, 1.5, Color(0.95, 0.97, 1.0))
	# The back way in, from the market: a balcony with a stair.
	fill(-20.0, -17.88, UP1 - 0.2, UP1, -34.2, -30.6, "steel")
	flight(Vector3(-19.0, KERB, -25.0), Vector3(-19.0, UP1, -30.6), 2.0, "steel", "steel", [-1])
	rail_z(-17.94, -34.2, -30.6, UP1, "steel")
	rail_x(-34.14, -20.0, -18.0, UP1, "steel")
	post(-18.3, KERB, -33.8, UP1 - KERB - 0.2, 0.2, "steel")
	# Outside.
	pallet(-17.6, KERB, -40.0, 90, 1.2)
	crates(-18.0, KERB, -45.4, 90)
	skip(-18.2, KERB, -52.8, 90)
	bench(-48, KERB, -16.2, 180)
	planter(-44, KERB, -56.2, 5.0)
	planter(-30, KERB, -56.2, 5.0)


# ------------------------------------------------------------------ the school

func _school() -> void:
	var hole := [-80.35, -78.35, 104.5, 110.0]
	slab(-114, -78, 100, 115, IN, "tiles", 0.4)
	slab(-114, -78, 100, 115, UP1, "carpet", 0.3, [hole])
	storey(-114, -78, 100, 115, IN, ROOM, "pale", {
		"w": [door(102.0)], "e": [door(102.0)],
		"s": [win(-110, 3.4), door(-105.0, 1.8), win(-99.4, 4.0), win(-93.4, 4.0), door(-87.6, 2.2), win(-83, 3.0)],
		"n": [win(-108, 5.0), win(-96, 5.0), win(-87, 2.4)]}, 0.35, "yellow")
	storey(-114, -78, 100, 115, UP1, ROOM, "pale", {
		"w": [door(110.4)], "e": [win(101.9, 1.8)],
		"s": [win(-109, 4.4), win(-101, 4.4), win(-93, 4.4), win(-84, 4.4)],
		"n": [win(-108, 5.0), win(-96, 5.0), win(-87, 2.4)]}, 0.35)
	lid(-114, -78, 100, 115, UP2 - 0.3, "slate", 0.35, 0.4)
	for y: float in [IN, UP1]:
		partition_x(103.6, -113.65, -84.0, y, y + ROOM, "yellow", [door(-110.4), door(-98.2 if y < 1.0 else -100.0), door(-87.0)])
		partition_z(-102.0, 103.66, 114.65, y, y + ROOM, "red", [] if y < 1.0 else [door(112.6)])
		partition_z(-90.0, 103.66, 114.65, y, y + ROOM, "red", [door(112.6)] if y < 1.0 else [])
		partition_z(-84.0, 103.54, 114.65, y, y + ROOM, "yellow", [door(112.6)])
		for x: float in [-108.6, -95.4]:
			for z: float in [107.4, 110.4]:
				table(x - 1.6, y, z, 1.8)
				table(x + 1.6, y, z, 1.8)
			counter(x, y, 104.7, 1.8)
		lockers(-93.0, y, 103.2, 4.0, 180, "red", 1.8, 0.5)
		lockers(-105.4, y, 103.2, 4.0, 180, "red", 1.8, 0.5)
		strip_light(-96, y + ROOM, 102, true, 15.0 if y < 1.0 else 0.0, 0.5, 1.3)
		strip_light(-108, y + ROOM, 109, true)
		strip_light(-95, y + ROOM, 109, true)
	lockers(-89.4, IN, 108.0, 3.0, 90, "steel", 1.9)
	table(-86.6, UP1, 108.4, 2.0, 90)
	crates(-82.6, IN, 114.0, 0, false)
	# Stairs at one end, and outside at the other.
	flight(Vector3(-79.35, IN, 104.5), Vector3(-79.35, UP1, 110.0), 2.0, "steel", "steel", [-1])
	rail_z(-80.41, 104.4, 110.0, UP1, "steel")
	rail_x(104.44, -80.47, -78.35, UP1, "steel")
	flight(Vector3(-115.0, KERB, 103.8), Vector3(-115.0, UP1, 109.3), 2.0, "steel", "yellow", [-1])
	fill(-116.12, -114.0, UP1 - 0.2, UP1, 109.3, 111.6, "steel")
	rail_z(-116.06, 109.3, 111.6, UP1, "yellow")
	rail_x(111.54, -116.0, -114.0, UP1, "yellow")
	post(-115.7, KERB, 111.3, UP1 - KERB - 0.2, 0.2, "steel")

	# The court, behind netting.
	fill(-108, -84, KERB - 0.3, KERB + 0.04, 73.5, 91.5, "court")
	for l: Array in [[-96, 74.2, 22.6, 0.1], [-96, 90.8, 22.6, 0.1], [-107.3, 82.5, 0.1, 16.7], [-84.7, 82.5, 0.1, 16.7], [-96, 82.5, 0.1, 16.5]]:
		marking(Vector3(l[0], KERB + 0.04, l[1]), l[2], l[3], "line")
	for end: float in [-1.0, 1.0]:
		marking(Vector3(-96 + end * 8.6, KERB + 0.04, 82.5), 5.0, 4.4, "key")
		post(-96 + end * 11.6, KERB, 82.5, 3.7, 0.2, "steel")
		detail(at(-96 + end * 11.0, 3.6, 82.5), Vector3(1.3, 0.1, 0.1), "steel")
		pane(at(-96 + end * 10.4, 3.5, 82.5, 90), Vector3(1.8, 1.1, 0.04))
		detail(at(-96 + end * 10.1, 3.15, 82.5), Vector3(0.5, 0.04, 0.5), "orange")
	fence(Vector3(-109, KERB, 72.4), Vector3(-98, KERB, 72.4), 3.0, 5.5)
	fence(Vector3(-94, KERB, 72.4), Vector3(-83, KERB, 72.4), 3.0, 5.5)
	fence(Vector3(-109, KERB, 72.4), Vector3(-109, KERB, 80), 3.0, 5.5)
	fence(Vector3(-109, KERB, 85), Vector3(-109, KERB, 92.4), 3.0, 5.5)
	fence(Vector3(-83, KERB, 72.4), Vector3(-83, KERB, 80), 3.0, 5.5)
	fence(Vector3(-83, KERB, 85), Vector3(-83, KERB, 92.4), 3.0, 5.5)
	# Wooden steps to sit on along it, and benches and things left on it.
	for i in 3:
		hollow(BOARD, func() -> void: fill(-104, -90, KERB, KERB + 0.4 + i * 0.4, 92.6 + i * 0.7, 93.3 + i * 0.7, "plank"))
	hollow(BOARD, func() -> void: block(at(-99.0, 0.7, 80.4, 24), Vector3(2.2, 1.0, 1.0), "wood"))
	skip(-91.0, KERB + 0.04, 85.6, 40, "yellow")
	crates(-103.4, KERB + 0.04, 87.0, 10, false)
	# The yard: bicycles under a roof, trees, a wall to play against.
	hollow(TIN, func() -> void:
		for x: float in [-115.6, -112.4]:
			for z: float in [84.0, 88.0, 92.0]:
				fill(x - 0.05, x + 0.05, KERB, 2.4, z - 0.05, z + 0.05, "steel"))
	overhead = true
	hollow(TIN, func() -> void: fill(-116, -112, 2.4, 2.5, 83.6, 92.4, "yellow"))
	overhead = false
	hollow(TIN, func() -> void:
		for z: float in [85.4, 87.4, 89.4, 91.0]:
			fill(-115.2, -113.4, KERB, KERB + 0.85, z - 0.04, z + 0.04, "red"))
	fill(-81.4, -81.0, 0, 2.6, 88, 96, "cement")
	for t: Array in [[-116, 76], [-111.4, 96.6], [-79, 92.4], [-78.6, 78], [-86, 96]]:
		tree(t[0], KERB, t[1], 6.8, 4.6, t[0])
	bench(-80.4, KERB, 84, 90)
	planter(-106, KERB, 98.0, 5.0)
	planter(-94, KERB, 98.0, 5.0)


# ------------------------------------------------------------------ the park

func _park() -> void:
	slab(-58, -18, 72, 116, KERB + 0.06, "grass", 0.4)
	var y := KERB + 0.06
	# Paths, from corner to corner and round the pond.
	for p: Array in [[-49, 81.5, 3.0, 26, 45], [-27, 103.5, 3.0, 30, 45], [-27, 82, 3.0, 26, -45], [-49, 105.5, 3.0, 24, -45], [-38, 100.6, 14, 3.0, 0], [-38, 86.4, 14, 3.0, 0], [-45.4, 93.4, 3.0, 12, 0], [-30.6, 93.4, 3.0, 12, 0]]:
		marking(Vector3(p[0], y, p[1]), p[2], p[3], "gravel", p[4])
	marking(Vector3(-38, y + 0.02, 93.4), 9.0, 8.0, "water")
	for r: Array in [[-42.6, 90.0, 1.6, 0.9], [-42.8, 97.0, 2.2, 1.3], [-33.6, 97.6, 1.7, 1.0], [-33.2, 89.6, 2.4, 1.5], [-38.4, 98.0, 1.5, 0.85]]:
		rock(r[0], y, r[1], r[2], r[3], r[0] * 9.0)
	# Somebody on a plinth, in the middle of it.
	fill(-39.2, -36.8, y - 0.3, y + 1.6, 92.2, 94.6, "concrete")
	fill(-38.8, -37.2, y + 1.6, y + 1.9, 92.6, 94.2, "pale")
	hollow(SHED, func() -> void:
		lathe(at(-38, y + 1.9, 93.4), [Vector2(0.42, 0.0), Vector2(0.3, 1.1), Vector2(0.44, 1.7), Vector2(0.2, 1.95)], 8, "olive")
		lathe(at(-38, y + 3.85, 93.4), [Vector2(0.16, 0.0), Vector2(0.2, 0.2), Vector2(0.1, 0.42)], 8, "olive"))
	# The playground: a tower with a slide, swings, a climbing frame.
	marking(Vector3(-50, y + 0.02, 94), 11, 12, "sand")
	_playground(-50, y, 94)
	# A cafe of glass.
	slab(-33, -22, 74, 82, IN + 0.04, "tiles", 0.4)
	hollow(TIN, func() -> void:
		for x: float in [-32.9, -27.5, -22.1]:
			for z: float in [74.1, 81.9]:
				fill(x - 0.1, x + 0.1, IN, 3.2, z - 0.1, z + 0.1, "dark")
		for x: float in [-32.9, -22.1]:
			fill(x - 0.1, x + 0.1, IN, 3.2, 77.9, 78.1, "dark"))
	tint = GlassPane.GREEN
	for x: float in [-30.2, -24.8]:
		pane(at(x, 1.72, 74.1), Vector3(5.1, 2.9, 0.04))
	pane(at(-24.8, 1.72, 81.9), Vector3(5.1, 2.9, 0.04))
	pane(at(-22.1, 1.72, 76.0, 90), Vector3(3.5, 2.9, 0.04))
	pane(at(-32.9, 1.72, 80.0, 90), Vector3(3.5, 2.9, 0.04))
	tint = GlassPane.CLEAR
	overhead = true
	hollow(SHED, func() -> void: fill(-33.8, -21.2, 3.2, 3.4, 73.2, 82.8, "red"))
	overhead = false
	counter(-25.0, IN + 0.04, 76.4, 3.6)
	table(-30.4, IN + 0.04, 76.6, 1.8, 90)
	table(-28.6, IN + 0.04, 80.0, 1.8, 0)
	strip_light(-27.5, 3.2, 78, true, 12.0, 0.4, 1.3)
	for t: Array in [[-24, 85, 20], [-19.8, 80, 100]]:
		table(t[0], y, t[1], 1.8, t[2])
	# A round stand for the band: wood on a base of blocks.
	lathe(at(-26, y, 109), [Vector2(4.2, -0.2), Vector2(4.2, 0.38)], 12, "pale")
	for i in 6:
		var turn := TAU * (i + 0.5) / 6.0
		post(-26 + sin(turn) * 3.8, y + 0.38, 109 + cos(turn) * 3.8, 2.7, 0.16, "timber")
	overhead = true
	hollow(SHED, func() -> void: lathe(at(-26, y + 3.05, 109), [Vector2(4.6, 0.0), Vector2(4.6, 0.12), Vector2(0.3, 1.6)], 12, "green"))
	overhead = false
	crate(-26.6, y + 0.38, 109.4, 1.1, 0.9, 20)
	# Hedges, trees, benches.
	for h: Array in [[-55.6, 78, 9.0, 90], [-55.6, 108, 12.0, 90], [-42, 74.0, 8.0, 0], [-46, 113.6, 12.0, 0], [-20.0, 96, 10.0, 90], [-36.4, 107, 7.0, 0], [-40, 81, 6.0, 0]]:
		hedge(h[0], y, h[1], h[2], h[3])
	for t: Array in [[-54, 85], [-54, 103], [-46, 77.6], [-43, 110], [-34, 112], [-21, 88.4], [-20.4, 103.4], [-33.6, 85.0], [-42, 103.4], [-49, 109.6]]:
		tree(t[0], y, t[1], 6.4 + fposmod(t[1], 3.0), 4.4 + fposmod(-t[0], 1.6), t[1] * 7.0)
	for b: Array in [[-38, 88.4, 180], [-38, 99.0, 0], [-46.6, 88, 110], [-29.4, 99.4, -60], [-24.6, 93.6, -90]]:
		bench(b[0], y, b[1], b[2])
	for b: Array in [[-51.6, 74.6], [-20.6, 113.6], [-56, 98.6], [-30.8, 103]]:
		bush(b[0], y, b[1], 2.0)
	fill(-46.6, -43.4, y - 0.3, y + 1.0, 85.4, 85.9, "concrete")
	fill(-33.2, -29.6, y - 0.3, y + 1.0, 102.0, 102.5, "concrete")
	vehicle("cart", Vector3(-22.4, y, 90.2), 30.0, "yellow")
	street_lamp(-44.0, y, 87.6, 45, 4.2)
	street_lamp(-32.0, y, 100.0, 225, 4.2, false)


func _playground(x: float, y: float, z: float) -> void:
	# The tower is 1.5 m high: up over the slide, or with a jump.
	hollow(BOARD, func() -> void: fill(x - 1.2, x + 1.2, y + 1.36, y + 1.5, z - 3.6, z - 1.2, "plank"))
	for sx: float in [-1.1, 1.1]:
		for sz: float in [-3.5, -1.3]:
			fill(x + sx - 0.08, x + sx + 0.08, y - 0.2, y + 3.2, z + sz - 0.08, z + sz + 0.08, "timber")
	overhead = true
	hollow(TIN, func() -> void:
		block(Transform3D(Basis(Vector3.BACK, 0.6), Vector3(x - 0.72, y + 3.45, z - 2.4)), Vector3(1.8, 0.05, 2.9), "red")
		block(Transform3D(Basis(Vector3.BACK, -0.6), Vector3(x + 0.72, y + 3.45, z - 2.4)), Vector3(1.8, 0.05, 2.9), "yellow"))
	overhead = false
	hollow(TIN, func() -> void: ramp(Vector3(x, y, z + 1.9), Vector3(x, y + 1.5, z - 1.2), 1.2, "yellow", 0.06))
	for s: float in [-0.66, 0.66]:
		hollow(TIN, func() -> void: ramp(Vector3(x + s, y + 0.3, z + 1.9), Vector3(x + s, y + 1.8, z - 1.2), 0.08, "red", 0.4))
	boards(Vector3(x - 1.16, y + 1.5, z - 3.5), Vector3(x + 1.16, y + 1.5, z - 3.5), 0.8)
	# Swings.
	for end: float in [-1.6, 1.6]:
		for lean: float in [-0.8, 0.8]:
			hollow(TIN, func() -> void: strut(Vector3(x - 4.0 + lean, y, z + 1.0 + end), Vector3(x - 4.0, y + 2.4, z + 1.0 + end), 0.09, "sky"))
	overhead = true
	hollow(TIN, func() -> void: fill(x - 4.05, x - 3.95, y + 2.38, y + 2.48, z - 0.7, z + 2.7, "sky"))
	overhead = false
	for off: float in [-0.75, 0.75]:
		for s: float in [-0.22, 0.22]:
			detail(at(x - 4.0, y + 1.42, z + 1.0 + off + s), Vector3(0.02, 1.9, 0.02), "black")
		detail(at(x - 4.0, y + 0.48, z + 1.0 + off), Vector3(0.26, 0.05, 0.5), "plank")
	# A dome of bars.
	for i in 4:
		var turn := Basis(Vector3.UP, PI * i / 4.0)
		for s: float in [-1.0, 1.0]:
			detail(between(Vector3(x + 3.6, y, z + 3.4) + turn * Vector3(1.5 * s, 0, 0), Vector3(x + 3.6, y, z + 3.4) + turn * Vector3(1.05 * s, 1.1, 0)), Vector3(0.06, 1.2, 0.06), "red")
			detail(between(Vector3(x + 3.6, y, z + 3.4) + turn * Vector3(1.05 * s, 1.1, 0), Vector3(x + 3.6, y + 1.55, z + 3.4)), Vector3(0.06, 1.15, 0.06), "red")
	# A box for sand, of logs.
	for s: Array in [[0, -1.3, 3.0, 0.3], [0, 1.3, 3.0, 0.3], [-1.35, 0, 0.3, 2.3], [1.35, 0, 0.3, 2.3]]:
		fill(x + 3.4 + s[0] - s[2] * 0.5, x + 3.4 + s[0] + s[2] * 0.5, y, y + 0.3, z - 3.4 + s[1] - s[3] * 0.5, z - 3.4 + s[1] + s[3] * 0.5, "timber")
	hollow(BOARD, func() -> void: block(at(x - 3.6, y + 0.55, z + 4.8, 14), Vector3(2.4, 1.1, 0.9), "wood"))


# ------------------------------------------------------------------ the house half pulled down

func _ruin() -> void:
	var x0 := -112.0
	slab(x0, -88, -110, -92, IN, "cement", 0.4)
	# West of x = -101 it still stands; from there the floors break off in steps.
	var hole := [-111.65, -109.65, -104.0, -98.4]
	slab(x0, -97, -110, -92, UP1, "cement", 0.3, [hole])
	fill(-97, -94, UP1 - 0.3, UP1, -110, -102, "cement")
	fill(-97, -95.2, UP1 - 0.3, UP1, -96, -92, "cement")
	fill(-94, -92.4, UP1 - 0.3, UP1, -110, -106.4, "cement")
	slab(x0, -101.6, -110, -92, UP2, "cement", 0.3, [hole])
	fill(-101.6, -99.2, UP2 - 0.3, UP2, -110, -104, "cement")
	fill(-101.6, -100.4, UP2 - 0.3, UP2, -95.4, -92, "cement")
	storey(x0, -98, -110, -92, IN, ROOM, "wall", {
		"w": [win(-107, 2.0), door(-95.0)], "e": null, "s": [win(-108, 2.4), door(-102.6)], "n": [win(-108, 2.4), gap(-102, 2.4)]}, 0.35)
	storey(x0, -100, -110, -92, UP1, ROOM, "wall", {
		"w": [win(-107, 2.0), gap(-95, 1.8)], "e": null, "s": [win(-108, 2.4), gap(-103, 2.4)], "n": [gap(-108, 2.4), win(-103, 2.4)]}, 0.35)
	for w: Array in [[-100, -97.6, 5.6, -92.35], [-98, -95, 3.0, -92.35], [-95, -92.6, 1.6, -92.35], [-98, -93.6, 3.5, -110], [-93.6, -90.4, 2.2, -110], [-90.4, -88, 1.0, -110]]:
		var low := UP1 if w[0] == -100 else IN
		fill(w[0], w[1], low, w[2] if low == IN else low + 1.6, w[3], w[3] + 0.35, "wall")
	fill(x0, x0 + 0.35, UP2, UP2 + 2.2, -110, -104.2, "wall")
	fill(x0, x0 + 0.35, UP2, UP2 + 1.1, -104.2, -92, "wall")
	fill(x0 + 0.35, -105, UP2, UP2 + 1.5, -110, -109.65, "wall")
	fill(-105, -100, UP2, UP2 + 0.9, -110, -109.65, "wall")
	fill(x0 + 0.35, -103, UP2, UP2 + 1.0, -92.35, -92, "wall")
	for x: float in [-98.6, -92.0]:
		for z: float in [-107.0, -101.0, -95.0]:
			var high: float = UP1 - 0.3 if x < -97.0 or z < -106.0 else (1.2 if z < -100.0 else 2.4)
			column(x, z, IN, high, 0.55, "concrete")
	for z: float in [-107.0, -95.0]:
		column(-102.6, z, UP1, UP2 - 0.3, 0.55, "concrete")
	for y: Array in [[IN, UP1], [UP1, UP2]]:
		flight(Vector3(-110.65, y[0], -98.4), Vector3(-110.65, y[1], -104.0), 2.0, "steel", "steel", [-1])
		rail_z(-109.59, -104.0, -98.4, y[1], "steel")
	rail_x(-98.34, -111.65, -109.53, UP2, "steel")
	# Rooms with nothing in front of them, papered in the colours of whoever lived there.
	partition_x(-101.0, -107.6, -98.0, IN, UP1 - 0.3, "red", [door(-104.4)])
	partition_x(-101.0, -107.6, -97.0, UP1, UP2 - 0.3, "yellow", [door(-105.6)])
	partition_z(-107.6, -109.65, -92.35, UP1, UP2 - 0.3, "sky", [door(-106.6), door(-96.6)])
	partition_z(-104.6, -109.65, -103.6, UP2, UP2 + 2.2, "green", [door(-106.2)])
	table(-103, UP1, -105.6, 2.0, 0)
	lockers(-101.4, UP1, -100.6, 2.0, 0, "red", 1.9)
	lockers(-100.4, IN, -108.9, 2.4, 0, "steel", 1.9)
	crate(-99.6, UP1, -94.0, 0.9, 0.9, 20)
	crates(-104.0, IN, -94.6, 0)
	crates(-103.4, UP2, -98.0, 15)
	sandbags(-102.6, UP2, -93.6, 3.0, 0, 0.9)
	# What came down: a slope of it leads up to the first floor.
	ramp(Vector3(-86.6, 0.16, -98.6), Vector3(-97.0, UP1, -98.6), 3.6, "cement", 0.5)
	for r: Array in [[-94.6, -96.0, 2.8, 2.2], [-91.6, -96.2, 2.4, 1.5], [-94.4, -101.4, 3.0, 2.5], [-91.2, -101.2, 2.4, 1.6], [-88.6, -101.0, 2.0, 0.9], [-88.8, -96.3, 1.8, 0.85], [-89.6, -106.8, 3.0, 1.4], [-85.6, -104.4, 2.2, 1.0], [-84.6, -93.0, 2.4, 1.1], [-93.0, -89.6, 2.2, 1.0]]:
		rock(r[0], KERB, r[1], r[2], r[3], r[0] * 13.0, "concrete" if int(r[2] * 10.0) % 4 else "cement")
	for b: Array in [[-90.4, 0.9, -104.2, 30, 0.5], [-87.4, 0.7, -104.8, 100, 0.4], [-95.6, 1.5, -90.6, 60, 0.35]]:
		block(Transform3D(Basis(Vector3.UP, deg_to_rad(b[3])) * Basis(Vector3.RIGHT, b[4]), Vector3(b[0], b[1], b[2])), Vector3(1.8, 0.3, 3.2), "concrete")
	for b: Array in [[-86.4, -96.0, 40], [-90.6, -91.4, 100]]:
		block(at(b[0], 0.32, b[1], b[2]), Vector3(0.24, 0.3, 4.0), "steel")
	# Who is doing it.
	_digger(-80.0, KERB, -99.0, 80)
	truck(-81.0, KERB, -110.0, 10, "yellow")
	skip(-88.6, KERB, -86.6, 20, "yellow")
	skip(-85.0, KERB, -87.0, -8, "red")
	container(-103, KERB, -84.6, 90, "sky")
	container(-111.6, KERB, -83.4, 0, "yellow", true)
	container(-103.2, KERB + 2.6, -84.4, 93, "red")
	lathe(at(-79.6, KERB - 0.1, -88.6), [Vector2(3.6, 0.0), Vector2(2.0, 1.4), Vector2(0.5, 2.3)], 10, "gravel")
	lathe(at(-96.4, KERB - 0.1, -76.6), [Vector2(4.2, 0.0), Vector2(2.4, 1.5), Vector2(0.6, 2.5)], 10, "dirt")
	pallet(-107.6, KERB, -78.0, 15, 1.2)
	pallet(-109.4, KERB, -75.4, 80, 0.9)
	crates(-86.6, KERB, -78.0, 30)
	reel(-90.4, KERB, -80.4, 60)
	drums(-104.6, KERB, -75.4, 0, ["red", "red", "yellow", "navy"])
	pipe(Vector3(-99.4, 0.6, -80.6), Vector3(-93.0, 0.6, -80.6), 0.45, "red")
	for f: Array in [[-117, -72, -106, -72], [-101, -72, -88, -72], [-82, -72, -75.4, -72], [-75.4, -72, -75.4, -86], [-75.4, -92, -75.4, -112], [-117, -72, -117, -88], [-117, -98, -117, -116], [-117, -116.6, -100, -116.6], [-94, -116.6, -76, -116.6]]:
		fence(Vector3(f[0], KERB, f[1]), Vector3(f[2], KERB, f[3]), 2.2, 5.0)
	dragon(-103.4, KERB, -72.6, 8)
	dragon(-90, KERB, -114.0, 20)
	wall_lamp(-100.6, 6.0, -101.2, 180, 13.0, 1.3)
	strip_light(-104, UP1 - 0.3, -97, true)


## An excavator with its arm out, in metal and with a cab of glass.
func _digger(x: float, y: float, z: float, yaw: float) -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void:
		for s: float in [-1.0, 1.0]:
			block(here * at(s * 1.05, 0.42, 0), Vector3(0.6, 0.84, 3.8), "black")
		block(here * at(0, 1.02, 0), Vector3(1.6, 0.36, 2.0), "dark")
		block(here * at(0.3, 1.75, -0.9), Vector3(2.0, 1.1, 1.9), "yellow")
		block(here * at(0.85, 1.55, 0.75), Vector3(0.9, 0.7, 1.4), "yellow")
		block(here * at(-0.7, 1.4, 0.75), Vector3(1.15, 0.4, 1.5), "yellow")
		block(here * at(-0.7, 2.95, 0.75), Vector3(1.2, 0.1, 1.55), "yellow")
		for sx: float in [-1.22, -0.18]:
			for sz: float in [0.06, 1.44]:
				block(here * at(sx, 2.25, sz), Vector3(0.09, 1.3, 0.09), "yellow"))
	block(here * at(0.3, 1.6, -1.2), Vector3(1.4, 0.7, 1.0), "black")
	for sx: float in [-1.24, -0.16]:
		pane(here * at(sx, 2.25, 0.75, 90), Vector3(1.28, 1.26, 0.03))
	pane(here * at(-0.7, 2.25, 1.46), Vector3(0.94, 1.26, 0.03))
	overhead = true
	hollow(PARTITION, func() -> void:
		block(here * Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0.4, 2.9, 2.6)), Vector3(0.4, 0.5, 3.6), "yellow")
		block(here * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0.4, 3.0, 5.0)), Vector3(0.34, 0.42, 3.4), "yellow"))
	overhead = false
	hollow(PARTITION, func() -> void: extrude(here * at(0.4, 0.75, 6.2, 90), [Vector2(-0.6, 0.0), Vector2(0.5, -0.5), Vector2(0.7, 0.6), Vector2(-0.3, 0.9)], 1.1, "black"))


# ------------------------------------------------------------------ the flats

## Three floors over one another with an open walk along the yard side, a stair at the
## end of it, and a roof to stand on.
func _flats() -> void:
	const X0 := -57.0
	const X1 := -46.0
	const Z0 := -116.0
	const Z1 := -82.0
	const WALK := -44.1
	slab(X0, X1, Z0, Z1, IN, "cement", 0.4)
	# The ground floor: a way through to the yard, stores and a laundry.
	storey(X0, X1, Z0, Z1, IN, ROOM, "wall", {
		"w": [win(-111, 3.0), [-99.4, 3.6, 2.7], win(-87, 3.0)], "e": [door(-112), [-99.4, 3.6, 2.7], door(-93.4), door(-85)], "s": [door(-51)], "n": [win(-53, 2.4)]}, 0.35, "red")
	fill(X0 + 0.35, X1 - 0.35, IN, UP1 - 0.3, -102.4, -102.0, "wall")
	fill(X0 + 0.35, X1 - 0.35, IN, UP1 - 0.3, -96.8, -96.4, "wall")
	partition_x(-89.4, X0 + 0.35, X1 - 0.35, IN, UP1 - 0.3, "steel", [door(-54.0)])
	partition_z(-51.6, -115.65, -107.6, IN, UP1 - 0.3, "steel")
	lockers(-55.8, IN, -104.4, 3.0, 90, "red", 1.9)
	crates(-48.4, IN, -104.6, 0)
	crates(-53.4, IN, -114.4, 0, false)
	lockers(-50.4, IN, -95.8, 4.0, 0, "steel", 1.1, 0.8)
	rack(-55.8, IN, -93.4, 4.0, 90, 2.2, 0.8, "red")
	counter(-50.6, IN, -83.4, 2.6)
	for i in 2:
		var y: float = [UP1, UP2][i]
		var last := i == 1
		slab(X0, WALK, Z0, Z1, y, "cement", 0.3)
		storey(X0, X1, Z0, Z1, y, ROOM, "wall", {
			"w": [win(-110, 3.0), win(-99, 3.0), win(-87.6, 3.0)],
			"e": [door(-113.4), win(-108, 2.0), door(-102.4), win(-97, 2.0), door(-91.4), win(-86, 2.0)], "s": [], "n": []}, 0.35)
		rail_z(WALK - 0.06, Z0, Z1, y, "yellow" if last else "red")
		rail_x(Z0 + 0.06, X1, WALK - 0.12, y, "yellow" if last else "red")
		for z: float in [-104.6, -93.4]:
			fill(X0 + 0.35, X1 - 0.35, y, y + ROOM, z - 0.15, z + 0.15, "cement")
		partition_z(-51.8, -115.65, -104.75, y, y + ROOM, "yellow", [door(-110.0)])
		partition_z(-51.8, -104.45, -93.55, y, y + ROOM, "sky", [door(-99.6)])
		partition_z(-51.8, -93.25, -82.35, y, y + ROOM, "green", [door(-87.8)])
		# Somebody got from one to the next through the wardrobe.
		table(-54.6, y, -107.6, 1.8, 90)
		counter(-48.6, y, -106.0, 2.4)
		lockers(-54.4, y, -94.2, 2.4, 180, "red", 1.9)
		table(-49.0, y, -96.4, 1.8, 0)
		counter(-54.0, y, -83.0, 2.4)
		crate(-47.4, y, -83.4, 0.9, 0.9, 8)
		strip_light(-49, y + ROOM, -99, false, 13.0 if last else 0.0, 0.4, 1.2)
		strip_light(-49, y + ROOM, -110, false)
		strip_light(-49, y + ROOM, -88, false)
		for z: float in [-104.6, -93.4]:
			fill(WALK - 0.24, WALK, UP1 + 1.0 if last else KERB, y - 0.3, z - 0.12, z + 0.12, "steel")
	slab(X0 - 0.2, X1 + 0.2, Z0 - 0.2, Z1, UP3, "concrete", 0.3)
	parapet(X0 - 0.2, X1 + 0.2, Z0 - 0.2, Z1, UP3, "wall", {"n": [[-47.1, 2.1]]}, 0.95)
	fill(-54.6, -50.6, UP3, UP3 + 2.4, -102, -97, "wall")
	fill(-54.8, -50.4, UP3 + 2.4, UP3 + 2.6, -102.2, -96.8, "slate")
	tank(-52.6, UP3, -108.4, 1.5, 2.2, "red", 12)
	solar(-52.4, UP3, -90.4, 180, 5.0)
	solar(-52.4, UP3, -86.0, 180, 5.0)
	mast(-55.4, UP3, -112.6, 6.0, 0.9)
	crates(-48.4, UP3, -105.0, 0, false)
	_stair_tower(Vector3(-47.4, KERB, -80.2), [KERB, 2.0, UP1, 5.62, UP2, 9.22, UP3], 3.4, 1.9, 2.23, 1, "red", {2: ["end"], 4: ["end"], 6: ["end"]})

	# Across the yard a house with a bar in it.
	var hole := [-22.35, -20.35, -86.0, -80.4]
	slab(-36, -20, -90, -74, IN, "carpet", 0.4)
	storey(-36, -20, -90, -74, IN, ROOM, "pale", {
		"w": [door(-86.4), win(-79.4, 3.0)], "e": [door(-77.4)], "s": [win(-32, 3.0), door(-26.4)], "n": [win(-32.4, 3.6, 2.7, 0.9), door(-28.4, 1.8), win(-24.6, 3.0, 2.7, 0.9)]}, 0.35, "green")
	slab(-36, -20, -90, -74, UP1, "carpet", 0.3, [hole])
	storey(-36, -20, -90, -74, UP1, 2.8, "pale", {
		"w": [win(-86, 1.8), win(-78, 1.8)], "e": [win(-76, 1.8)], "s": [win(-32, 2.0), win(-26, 2.0)], "n": [win(-32, 2.0), win(-25, 2.0)]}, 0.35)
	gable(-36, -20, -90, -74, UP1 + 2.8, 3.0, true, "red", "pale")
	flight(Vector3(-21.35, IN, -86.0), Vector3(-21.35, UP1, -80.4), 2.0, "steel", "plank", [-1])
	rail_z(-22.41, -86.1, -80.4, UP1, "plank")
	rail_x(-86.06, -22.35, -20.35, UP1, "plank")
	counter(-31.0, IN, -84.0, 5.0, 0, "timber", 1.1)
	rack(-31.0, IN, -87.4, 5.0, 0, 2.0, 0.6, "dark")
	table(-33.6, IN, -77.2, 1.8, 90)
	table(-29.0, IN, -78.6, 1.8, 0)
	table(-25.0, IN, -80.0, 1.8, 90)
	partition_z(-28.0, -89.65, -74.35, UP1, UP1 + 2.8, "yellow", [door(-76.6), door(-87.6)])
	partition_x(-82.0, -35.65, -28.06, UP1, UP1 + 2.8, "yellow", [door(-30.6)])
	table(-32.6, UP1, -77.4, 2.0, 90)
	lockers(-33.0, UP1, -82.6, 2.2, 180, "red", 1.9)
	lockers(-27.6, UP1, -82.6, 2.2, 90, "red", 1.9)
	strip_light(-29, UP1 - 0.3, -80, true, 11.0, 0.4, 1.1)
	strip_light(-25, UP1 + 2.8, -79, true)

	# Garages at the back, some of them open.
	hollow(SHED, func() -> void:
		wall_x(-117.4, -38, -18, KERB, 2.9, "steel", [], 0.16)
		for i in 6:
			wall_z(-38.0 + i * 4.0, -117.32, -111.0, KERB, 2.9, "steel", [], 0.12)
		for i in [1, 4]:
			wall_x(-111.06, -37.94 + i * 4.0, -34.06 + i * 4.0, KERB, 2.6, "red", [], 0.12))
	lid(-38, -18, -117.4, -111, 2.9, "slate", 0.2, 0.2)
	car(-36, KERB, -114.4, 0, "sky")
	crates(-23.8, KERB, -115.4, 0)
	# The yard: washing, a tree, a wall to sit on.
	for z: float in [-104.0, -99.0]:
		for x: float in [-40.6, -33.4]:
			post(x, KERB, z, 2.0, 0.1, "steel")
		wire(Vector3(-40.6, KERB + 1.95, z), Vector3(-33.4, KERB + 1.95, z), 0.1, 0.02)
	for s: Array in [[-39.4, -104.0, 1.4], [-37.4, -104.0, 1.8], [-35.0, -104.0, 1.2], [-38.6, -99.0, 1.8], [-35.8, -99.0, 1.6]]:
		hollow(0.001, func() -> void: block(at(s[0], KERB + 1.3, s[1]), Vector3(s[2], 1.2, 0.03), ["red", "yellow", "sky"][int(-s[0]) % 3]))
	fill(-30.4, -30.0, -0.2, 1.1, -106, -98, "cement")
	fill(-24.0, -20.0, -0.2, 1.1, -96.4, -96.0, "cement")
	tree(-26.4, KERB, -101.6, 7.2, 5.0)
	tree(-40.6, KERB, -91.6, 6.4, 4.4)
	tree(-19.0, KERB, -106.0, 6.2, 4.2)
	bench(-27.6, KERB, -97.6, 160)
	car(-22.4, KERB, -101.0, 24, "red")
	crates(-41.0, KERB, -108.6, 6)
	skip(-38.4, KERB, -84.4, 90, "green")
	skip(-38.4, KERB, -87.4, 90, "green")
	crates(-33.6, KERB, -93.6, 30)
	pallet(-19.0, KERB, -92.0, 90, 1.2)
	table(-37.6, KERB, -95.4, 2.0, 30)
	street_lamp(-31.6, KERB, -96.4, 180, 4.6, false)


# ------------------------------------------------------------------ the city outside

func _skyline() -> void:
	for b: Array in [
			[-160, -132, 128.4, 148, 27, "concrete", "s"], [-116, -76, 128.4, 150, 33, "wall", "s"], [-57, -36, 128.4, 148, 24, "cement", "s"], [-36, -17, 128.4, 150, 41, "pale", "s"],
			[-160, -132, -150, -128.4, 22, "wall", "n"], [-116, -90, -148, -128.4, 36, "cement", "n"], [-90, -76, -150, -128.4, 20, "pale", "n"], [-57, -17, -148, -128.4, 28, "concrete", "n"],
			[-182, -161, 33, 84, 24, "pale", "e"], [-184, -161, 84, 128.4, 36, "wall", "e"],
			[-182, -161, -84, -33, 21, "cement", "e"], [-184, -161, -128.4, -84, 38, "pale", "e"],
			[-190, -168, -26, 26, 44, "cement", "e"],
			# What stands at the far end of the streets.
			[-84, -50, 166, 178, 42, "concrete", "s"], [-140, -108, -180, -168, 40, "pale", "n"]]:
		tower_block(b[0], b[1], b[2], b[3], -0.4, b[4], b[5], b[6], 5.0)
	overhead = true
	once(func() -> void:
		for s: float in [-1.0, 1.0]:
			fill(-9, 9, FREEWAY - 0.8, FREEWAY + 22.0, minf(181 * s, 183 * s), maxf(181 * s, 183 * s), "wall"))
	overhead = false
	# Awnings and shutters along the edge, so that it is a street and not a wall.
	for s: Array in [[-152, 1, "red"], [-141, 1, "yellow"], [-107, 1, "green"], [-87, 1, "red"], [-46, 1, "sky"], [-27, 1, "yellow"], [-146, -1, "yellow"], [-105, -1, "red"], [-85, -1, "green"], [-49, -1, "yellow"], [-28, -1, "red"]]:
		var z: float = 128.4 * s[1]
		detail(at(s[0], 1.5, z), Vector3(5.0, 2.8, 0.1), "steel")
		detail(Transform3D(Basis(Vector3.RIGHT, 0.4 * s[1]), Vector3(s[0], 3.3, z - 0.5 * s[1])), Vector3(5.6, 0.06, 1.2), s[2])
	for s: Array in [[48, "red"], [74, "yellow"], [108, "green"], [-48, "yellow"], [-80, "red"], [-112, "sky"]]:
		detail(at(-161.0, 1.5, s[0]), Vector3(0.1, 2.8, 5.0), "steel")
		detail(Transform3D(Basis(Vector3.BACK, -0.4), Vector3(-160.5, 3.3, s[0])), Vector3(1.2, 0.06, 5.6), s[1])


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-40, TOP, 1.8))
	hotspot(Vector3(-96, _ramp_at(-96), 2.6))
	hotspot(Vector3(-2.0, FREEWAY, 31))
	hotspot(Vector3(-2.4, FREEWAY, -90))
	hotspot(Vector3(-10.4, 0, -28))
	hotspot(Vector3(-1.6, 0, 42.4))
	hotspot(Vector3(-6, DRAIN, 0.4))
	hotspot(Vector3(-121.6, SUBWAY, -1.6))
	hotspot(Vector3(-97, PARK1, 34))
	hotspot(Vector3(-99, PARK2, 27))
	hotspot(Vector3(-51, UP1, 28.6))
	hotspot(Vector3(-52, UP2, 24.6))
	hotspot(Vector3(-46, KERB, 41))
	hotspot(Vector3(-103, IN, -31.6))
	hotspot(Vector3(-88, KERB, -40))
	hotspot(Vector3(-38, UP1, -36))
	hotspot(Vector3(-36, IN, -51))
	hotspot(Vector3(-96, IN, 101.9))
	hotspot(Vector3(-105, UP1, 109))
	hotspot(Vector3(-96, KERB + 0.04, 84.6))
	hotspot(Vector3(-36, KERB + 0.06, 87.4))
	hotspot(Vector3(-52, KERB + 0.06, 100))
	hotspot(Vector3(-104, UP2, -101.4))
	hotspot(Vector3(-99.6, UP1, -98))
	hotspot(Vector3(-36, KERB, -101.4))
	hotspot(Vector3(-49, UP3, -94))
	hotspot(Vector3(-48.4, UP2, -99))
	hotspot(Vector3(-147, 0.12, 93))
	hotspot(Vector3(-147, 0.12, -87))

	point_spot(Vector3(-49.6, KERB, 37))
	point_spot(Vector3(-38, IN, -47.6))
	point_spot(Vector3(-28, KERB + 0.06, 94))
	point_spot(Vector3(-36, KERB, -101.4))
	point_spot(Vector3(-11.4, 0, -28.4))
	point_spot(Vector3(-10, 0, 90))
	point_spot(Vector3(-10.6, 0, -84.0))
	point_spot(Vector3(-22, 0, 8))
	point_spot(Vector3(-32, TOP, 0))
	once(func() -> void:
		hill_spot(Vector3(0, FREEWAY, 0)))
	hill_spot(Vector3(-6, DRAIN, 0))
	hill_spot(Vector3(-18, 0, 0))
