extends PropMap
## Deepwell: a pumping station in the desert, and what is dug under it.
##
## 320 x 260 m of sand, shut in by cliffs. The west half is described here; the
## east half is the same turned round, so what lies north for one team lies south
## for the other. Orange comes in at the west end, Blue at the east end.
##
##   middle     the station: a walled yard on a rise with a pumphouse in it, whose
##              well goes down to the cistern
##   below      the cistern, with a tunnel out to the dry river, a stair up into the
##              barracks and the ladder in the well
##   round it   the wadi, a dry river bed that goes right round the station. A
##              bridge takes the road over it
##   west       two lines of trenches between Orange's base and the wadi
##   north-west a village of four plain houses round a square
##   south-west a lookout post on a hill: a bunker, a mast and solar panels
##   south      the tank farm, and beyond the wadi the ruins of a fort
##
## Heights: the plain 0, the station 2, the lookout post 3.2, the bed of the wadi
## -2.6, the cistern -5.

const STATION := 2.0
const YARD := STATION + 0.15 ## floors indoors, a step up
const POST := 3.2
const VILLAGE := 0.4
const BED := -2.6
const CISTERN := -5.0
const TRENCH := -1.35

## The middle of the dry river, once round the station and out to the north and
## the south.
const WADI := [Vector2(-34, 130), Vector2(-36, 100), Vector2(-41, 60), Vector2(-45, 20), Vector2(-46, -12), Vector2(-40, -44), Vector2(-20, -66), Vector2(14, -80), Vector2(36, -100)]
const ROAD := [Vector2(-146, 0), Vector2(-60, 0), Vector2(0, 0)]
const TRACK_NORTH := [Vector2(-128, 4), Vector2(-108, 44), Vector2(-92, 66), Vector2(-62, 68)]
const TRACK_SOUTH := [Vector2(-128, -6), Vector2(-110, -52), Vector2(-90, -74), Vector2(-66, -72), Vector2(-46, -88), Vector2(-26, -98)]

## Level ground: [x0, x1, z0, z1, height, over how many metres it wears off].
const PLOTS := [
	[-122, -66, -44, 36, 0.0, 14],
	[-90, -50, 46, 94, VILLAGE, 12],
	[-86, -50, -98, -60, POST, 13],
	[-44, -10, -118, -88, 0.0, 10],
	[-61, -56, -5, 5, 0.0, 5],
	[-32, 32, -26, 26, STATION, 9],
	[-16, -4, -62, -51, 0.0, 6],
	[4, 16, 51, 62, 0.0, 6],
	[-146, -122, -36, 36, -0.12, 10],
	[-164, -148, -33, 33, -0.6, 3],
]


func build() -> void:
	display_name = "Deepwell"
	twin = TURNED
	twin_colors = {"orange": "blue"}
	edges(-160, 160, -130, 130, -12.0)
	_ground()
	_base()
	_trenches()
	_bridge()
	_station()
	_cistern()
	_village()
	_post()
	_tank_farm()
	_ruins()
	_desert()
	_places()

	# A white-hot afternoon with a little dust in the air.
	mood = DayLight.new()
	mood.own_hour = 14.2
	mood.sun_angles = Vector3(-46.0, -124.0, 0.0)
	mood.sun_color = Color(1.0, 0.94, 0.82)
	mood.sun_energy = 0.8
	mood.sky_top = Color(0.23, 0.44, 0.74)
	mood.sky_horizon = Color(0.92, 0.82, 0.66)
	mood.ground_bottom = Color(0.5, 0.4, 0.28)
	mood.ambient_color = Color(0.95, 0.85, 0.7)
	mood.ambient_sky = 0.45
	mood.fog_color = Color(0.9, 0.8, 0.64)
	mood.fog_density = 0.0016
	mood.shadow_distance = 150.0
	mood.shadow_bias = 0.04
	mood.shadow_normal_bias = 0.8


# ------------------------------------------------------------------ the ground

func _height(x: float, z: float) -> float:
	# Dunes with a sharp crest, higher to the north and the south.
	var wave := 1.0 - absf(sin(x * 0.046 + z * 0.022 + 0.7 * sin(z * 0.045)))
	var swell := 1.3 + 3.4 * smoothstep(40.0, 105.0, absf(z))
	var y := swell * pow(wave, 1.5) + 0.35 * sin(x * 0.13 + 1.0) * sin(z * 0.11) - 0.3
	y = lerpf(BED, y, smoothstep(5.0, 15.0, off_line(x, z, WADI)))
	y = levelled(y, x, z, PLOTS)
	# The cliffs all round.
	y = lerpf(y, 15.0 + 3.0 * sin(x * 0.09) * sin(z * 0.07 + 1.0), smoothstep(120.0, 131.0, absf(z)))
	if absf(z) > 33.0:
		y = lerpf(y, 15.0 + 2.0 * sin(z * 0.08), smoothstep(-142.0, -153.0, x))
	elif x < -161.0:
		y = 15.0
	return y


func _color(place: Vector3, up: Vector3) -> String:
	if up.y < 0.72:
		return "rock" if place.y > -1.0 or place.y < -1.4 else "dirt"
	if beyond(place.x, place.z, -121, -70, -36, 32) == 0.0 and place.y < -0.2:
		return "dirt"
	for line: Array in [ROAD, TRACK_NORTH, TRACK_SOUTH]:
		if off_line(place.x, place.z, line) < 2.6:
			return "track"
	if place.y < -1.6:
		return "bed"
	return "dune" if place.y > 1.6 or up.y < 0.985 else "sand"


func _ground() -> void:
	paint("track", Color(0.4, 0.29, 0.17), Surface.GROUND)
	paint("bed", Color(0.44, 0.33, 0.21), Surface.GROUND)
	var pits := [
		# The front line, in three pieces out of line with each other ...
		[-96.0, -93.6, -34.0, -10.0, func(_x: float, z: float) -> float: return lerpf(0.0, TRENCH, clampf((z + 34.0) / 6.0, 0.0, 1.0))],
		[-98.4, -96.0, -12.4, 8.0, _under_road],
		[-96.0, -93.6, 5.6, 26.0, func(_x: float, z: float) -> float: return lerpf(0.0, TRENCH, clampf((26.0 - z) / 6.0, 0.0, 1.0))],
		# ... the second one ...
		[-76.0, -73.6, -28.0, -6.0, func(_x: float, z: float) -> float: return lerpf(0.0, TRENCH, clampf((z + 28.0) / 6.0, 0.0, 1.0))],
		[-73.6, -71.2, -8.4, 12.0, _under_road],
		[-76.0, -73.6, 9.6, 32.0, func(_x: float, z: float) -> float: return lerpf(0.0, TRENCH, clampf((32.0 - z) / 6.0, 0.0, 1.0))],
		# ... and the ways between them, to the rear and out to the front.
		[-93.6, -76.0, -20.0, -17.6, TRENCH],
		[-93.6, -76.0, 14.0, 16.4, TRENCH],
		[-116.0, -98.4, -8.4, -6.0, func(x: float, _z: float) -> float: return lerpf(0.0, TRENCH, clampf((x + 116.0) / 6.0, 0.0, 1.0))],
		[-73.6, -66.0, -20.0, -17.6, func(x: float, _z: float) -> float: return lerpf(0.0, TRENCH, clampf((-66.0 - x) / 6.0, 0.0, 1.0))],
		[-73.6, -66.0, 14.0, 16.4, func(x: float, _z: float) -> float: return lerpf(0.0, TRENCH, clampf((-66.0 - x) / 6.0, 0.0, 1.0))],
		# From the wadi into the tunnel.
		[-42.0, -32.0, -16.0, -12.0, BED],
	]
	var holes := [
		[-32.0, -32.0 + Terrain.LEAN, -16.0, -12.0],
		[-22.6, -15.4, 8.8, 11.2],
		[-1.5, 1.5, -1.2, 1.2],
	]
	terrain(-184, 184, -154, 154, 4.0, _height, _color, pits, holes)


## The trenches go deeper where the road is laid across them on plates.
func _under_road(_x: float, z: float) -> float:
	return TRENCH - 0.75 * (1.0 - smoothstep(2.6, 5.4, absf(z)))


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-160, -144, -30, 30, 5.0,
			[door(-21, 3.0, 2.8), door(1, 3.4, 2.8), door(20, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(11, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "cement", "roof": "steel", "trim": "orange"})
	for z in [-26.0, -18.0, -3.0, 4.0, 18.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	crates(-150, 0, -27.6)
	crates(-150, 0, 27.8, 180.0)
	bench(-155, 0, 0, 90.0, 3.0)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.0, -151.5]:
			spawn_to(x, z, -147.0, -10.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 11.0, 0.0)
	# In front of it: a wall that hides each door from afar, and what is parked there.
	for z in [-21.0, 1.0, 20.0]:
		fill(-136.6, -136.0, -0.6, 2.6, z - 3.6, z + 3.6, "concrete")
		fill(-136.7, -135.9, 2.6, 2.75, z - 3.7, z + 3.7, "orange")
	vehicle("truck", Vector3(-130, -0.12, -28), 60.0, "olive")
	vehicle("pickup", Vector3(-131, -0.12, 9.5), 100.0, "orange")
	vehicle("lorry", Vector3(-132, -0.12, 30), 20.0, "red")
	lying_tank(-139.5, -0.12, -32.5, 1.1, 4.5, 90.0, "red")
	container(-128, -0.12, -13, 80.0, "orange")
	container(-124, -0.12, 16, 12.0, "green", true)
	drums(-133, -0.12, -9.5, 20.0, ["red", "navy", "red", "navy"])
	sandbags(-125, -0.12, -4.4, 3.6, 90.0, 1.2)
	sandbags(-125, -0.12, 5.4, 3.6, 90.0, 1.2)
	dragon(-121.5, -0.05, -3.6)
	dragon(-121.5, -0.05, 3.6)
	for z in [-22.0, 21.0]:
		street_lamp(-140.6, -0.12, z + 8.0, 90.0)
	lookout(-138, 9, -40, -108)


# ------------------------------------------------------------------ trenches

func _trenches() -> void:
	# The road goes over them on steel plates.
	for x in [-97.2, -72.4]:
		slab(x - 2.0, x + 2.0, -2.6, 2.6, 0.1, "steel", 0.12)
	# Bags along the front of each line, with gaps to shoot through.
	for x: float in [-92.9, -72.9]:
		for z: float in ([-31.0, -26.0, -14.0, 9.0, 12.4, 20.0] if x < -80.0 else [-25.0, -12.0, 19.5, 25.0, 29.0]):
			sandbags(x, 0, z, 2.6, 90.0, 0.55)
	for z in [-5.4, 6.4]:
		sandbags(-70.5, 0, z, 2.6, 90.0, 0.55)
	for z in [-10.6, -4.4, 4.4]:
		sandbags(-95.3, 0, z, 2.2, 90.0, 0.55)
	# Dugouts: a steel roof on bags over a piece of trench, with a slit to the front.
	for spot: Array in [[-94.8, -23.0], [-94.8, 13.4], [-74.8, -12.0], [-74.8, 22.0]]:
		var x: float = spot[0]
		var z: float = spot[1]
		block(at(x - 1.75, 0.3, z), Vector3(0.5, 0.8, 5.6), "sack")
		for end in [-2.55, 2.55]:
			block(at(x + 1.75, 0.3, z + end), Vector3(0.5, 0.8, 0.5), "sack")
		slab(x - 2.2, x + 2.2, z - 3.0, z + 3.0, 0.84, "steel", 0.14)
		sandbags(x, 0.84, z - 2.6, 4.2, 0.0, 0.42)
		sandbags(x, 0.84, z + 2.6, 4.2, 0.0, 0.42)
		wall_lamp(x - 1.48, 0.35, z, 90.0, 7.0, 0.9)
	# Boards against the sides, and things left lying about.
	for run: Array in [[-94.8, -27.0, -20.4], [-94.8, -17.2, -12.6], [-94.8, 8.2, 13.8], [-94.8, 16.6, 19.6], [-74.8, -21.6, -20.2], [-74.8, -17.4, -8.6], [-74.8, 12.2, 13.8], [-74.8, 16.6, 25.6]]:
		for side in [-1.0, 1.0]:
			detail(at(run[0] + side * 1.19, TRENCH * 0.5 - 0.06, (run[1] + run[2]) * 0.5), Vector3(0.06, -TRENCH - 0.16, run[2] - run[1]), "timber")
	for x in [-91.0, -84.0]:
		for z: float in [-18.8, 15.2]:
			for side in [-1.0, 1.0]:
				detail(at(x + 2.6, TRENCH * 0.5 - 0.06, z + side * 1.19), Vector3(5.6, -TRENCH - 0.16, 0.06), "timber")
	crate(-97.8, TRENCH, 7.2, 0.8, 0.8, 4.0)
	crate(-75.4, TRENCH, 11.0, 0.8, 0.8, 12.0, "plank")
	drum(-82.0, TRENCH, -18.0, "red")
	# Between and behind the lines.
	dragon(-104, 0, 12, 20)
	dragon(-101, 0, 18, -10)
	dragon(-88, 0, -8, 30)
	dragon(-84, 0, 4.5, -15)
	dragon(-66, 0, 8, 10)
	dragon(-65, 0, -10, 40)
	crates(-108, 0, -22, 30)
	crates(-107, 0, 26, -20)
	crates(-85, 0, 26, 45, false)
	vehicle("truck", Vector3(-86, 0, -29), 118.0, "olive")
	vehicle("car", Vector3(-83, 0, 8.6), 72.0, "navy")
	rock(-114, 0, 8, 4.4, 2.4, 30)
	rock(-103, 0, -30, 5.0, 2.8, 80)
	rock(-67, 0, 27, 4.6, 2.6, 10)
	rock(-66, 0, -29, 4.2, 2.3, 55)
	pallet(-109, 0, -4, 10, 1.2)


# ------------------------------------------------------------------ the bridge

func _bridge() -> void:
	incline(Vector3(-58, 0.02, 0), Vector3(-31.4, STATION + 0.02, 0), 5.0, "steel", "plank", [1, -1], 0.26)
	for x in [-50.0, -40.0]:
		for z in [-2.0, 2.0]:
			column(x, z, BED - 1.0, lerpf(0.02, STATION, (x + 58.0) / 26.6) - 0.24, 0.8, "concrete")
	barrier(-47, BED, 7.5, 70)
	rock(-49, BED, -9, 3.0, 1.8, 20)
	vehicle("pickup", Vector3(-43.5, BED, 11), 170.0, "yellow")
	utility_pole(-118, 0, 5, 90)
	utility_pole(-88, 0, 5, 90)
	utility_pole(-60.5, ground(-60.5, 5.2), 5.2, 90)
	wires(Vector3(-118, 0, 5), Vector3(-88, 0, 5), 90)
	wires(Vector3(-88, 0, 5), Vector3(-60.5, ground(-60.5, 5.2), 5.2), 90)
	utility_pole(-31.6, STATION, 6.6, 90)
	wires(Vector3(-60.5, ground(-60.5, 5.2), 5.2), Vector3(-31.6, STATION, 6.6), 90)


# ------------------------------------------------------------------ the station

func _station() -> void:
	# The wall round the yard. Its twin closes the other two sides.
	wall_z(-29, -23, 23, STATION, STATION + 2.6, "pale", [[0, 6.0, 9.0], [-15.6, 2.6, 9.0], [15.5, 4.0, 2.8, 1.9, false]], 0.35)
	wall_x(23, -29.175, 29.175, STATION, STATION + 2.6, "pale", [[-10, 5.0, 9.0], [17, 2.8, 9.0], [5, 4.0, 2.8, 1.9, false]], 0.35)
	for z in [-3.3, 3.3]:
		fill(-29.4, -28.6, STATION - 0.5, STATION + 3.4, z - 0.4, z + 0.4, "concrete")
	for x in [-12.8, -7.2]:
		fill(x - 0.4, x + 0.4, STATION - 0.5, STATION + 3.4, 22.6, 23.4, "concrete")

	_pumphouse()
	_barracks()
	_guard_tower(-25.4, -20.0)

	# The yard.
	container(-19, STATION, -18.6, 90, "teal")
	container(-20.4, STATION, -6.6, 0, "yellow", true)
	container(-3, STATION, 19, 90, "red")
	container(-3.4, STATION + 2.6, 19.2, 96, "navy")
	vehicle("lorry", Vector3(-12.6, STATION, -12.6), 90.0, "sky")
	crates(-24, STATION, 1.8, 90)
	crates(-13.2, STATION, 18.6, 10)
	drums(-26.6, STATION, -8.6, 0, ["yellow", "yellow", "navy", "yellow"])
	machine(-6.6, STATION, 13.4, 2.6, 1.9, 1.3, 180, "green")
	pallet(-24.6, STATION, -11.8, 15, 1.4)
	sandbags(-23.6, STATION, -2.8, 3.0, 90, 1.2)
	sandbags(-14, STATION, 2.2, 2.6, 90, 1.2)
	reel(-9.8, STATION, 11.4, 30)
	street_lamp(-27.8, STATION, 5.2, 90)
	street_lamp(-13.8, STATION, 21.8, 180)


## The well is in the middle of it, with rails on two sides and a ladder on each of
## the others. A tank stands over the roof, which one gets to by stairs outside.
func _pumphouse() -> void:
	var y := YARD
	var top := y + 4.0
	once(func() -> void:
		slab(-9, 9, -7, 7, y, "cement", 0.75, [[-1.5, 1.5, -1.2, 1.2]])
		slab(-9.3, 9.3, -7.3, 7.3, top, "concrete", 0.35)
		water_tower(0, top, 0, 3.0, 2.7, 3.8, "red"))
	storey(-9, 9, -7, 7, y, 3.65, "concrete", {
		"w": [door(3.4, 2.4, 2.6), win(-2.6, 3.0, 2.4, 1.0)],
		"e": null,
		"s": [door(5.4, 2.4, 2.6), win(2.0, 2.4, 2.4, 1.0)],
		"n": null,
	}, 0.35, "orange")
	for x in [-1.5 - RAIL_WIDE]:
		rail_x(1.26, x, 1.5 + RAIL_WIDE, y, "yellow")
	# Pumps, with their pipes going down the well.
	machine(-2.4, y, -5.8, 2.4, 1.3, 1.5, 0, "green")
	machine(-6.6, y, 5.4, 2.4, 1.5, 1.4, 180, "teal")
	pipe(Vector3(-2.4, y + 1.0, -5.4), Vector3(-2.4, y + 3.2, -5.4), 0.16, "red")
	pipe(Vector3(-2.4, y + 3.2, -5.4), Vector3(-1.0, y + 3.2, -1.3), 0.16, "red")
	lockers(-8.35, y, 0.2, 2.4, 90, "steel")
	strip_light(-4.5, y + 3.65, 0, false, 11.0, 0.5, 1.2)
	# Up to the roof, along the north side.
	flight(Vector3(6.4, STATION, 8.3), Vector3(0.0, top, 8.3), 1.9, "steel", "steel")
	fill(-2.6, 0.0, top - 0.2, top, 7.3, 9.4, "steel")
	rail_x(9.32, -2.6, 0.0, top, "steel")
	rail_z(-2.55, 7.3, 9.2, top, "steel")
	post(-2.3, STATION, 9.0, top - STATION - 0.2, 0.24, "steel")
	parapet(-9.3, 9.3, -7.3, 7.3, top, "concrete", {"w": [], "n": [[-1.3, 2.2]], "e": null, "s": null}, 0.9)
	sandbags(-6.4, top, -3.6, 2.6, 0, 0.9)


func _barracks() -> void:
	var y := YARD
	slab(-28, -13, 4.2, 16, y, "cement", 0.7, [[-22.6, -15.4, 8.8, 11.2]])
	hollow(SHED, func() -> void:
		storey(-28, -13, 4.2, 16, y, 3.3, "green", {
			"w": [],
			"e": [door(6.2, 1.8), win(13.0, 2.4, 2.1, 1.0)],
			"s": [door(-24.8, 1.8), win(-19.0, 3.0, 2.1, 1.0)],
			"n": [door(-25.8, 1.6), win(-17.0, 3.0, 2.1, 1.0)],
		}, 0.16, "yellow"))
	gable(-28, -13, 4.2, 16, y + 3.3, 1.9, true, "steel", "green")
	# The stair down to the cistern.
	rail_x(8.74, -22.6, -15.4, y, "yellow")
	rail_x(11.26, -22.6, -15.4, y, "yellow")
	rail_z(-15.34, 8.7, 11.3, y, "yellow")
	for x in [-27.2]:
		for z in [6.0, 14.0]:
			lockers(x, y, z, 2.0, 90, "steel", 1.9)
	table(-20.4, y, 13.8, 2.6)
	bench(-20.4, y, 15.2, 180, 2.2)
	rack(-16.6, y, 5.4, 4.4, 0, 2.3, 0.8, "yellow", 2)
	strip_light(-20.0, y + 3.3, 7.0, true, 12.0, 0.6, 1.2)


## A platform on four legs to keep watch from.
func _guard_tower(x: float, z: float) -> void:
	var top := STATION + 4.2
	hollow(PARTITION, func() -> void:
		for sx in [-1.3, 1.3]:
			for sz in [-1.3, 1.3]:
				strut(Vector3(x + sx * 1.15, STATION - 0.3, z + sz * 1.15), Vector3(x + sx, top + 2.4, z + sz), 0.18, "steel")
		slab(x - 1.6, x + 1.6, z - 1.6, z + 1.6, top, "dark", 0.14))
	boards(Vector3(x - 1.55, top, z - 1.5), Vector3(x + 1.55, top, z - 1.5), 1.0)
	boards(Vector3(x - 1.55, top, z - 1.5), Vector3(x - 1.55, top, z + 1.5), 1.0)
	boards(Vector3(x - 1.55, top, z + 1.5), Vector3(x + 1.55, top, z + 1.5), 1.0)
	overhead = true
	hollow(TIN, func() -> void: block(at(x, top + 2.45, z), Vector3(3.8, 0.08, 3.8), "orange"))
	overhead = false
	ladder(Vector3(x + 1.64, STATION, z), top, Vector3.RIGHT, "steel")


# ------------------------------------------------------------------ below

func _cistern() -> void:
	var y := CISTERN
	var roof := y + 3.6
	once(func() -> void:
		slab(-12.4, 12.4, -16.3, 16.3, y, "slate", 0.4)
		slab(-12, 12, -16.3, 16.3, roof + 0.4, "wall", 0.4, [[-1.5, 1.5, -1.2, 1.2]]))
	# Walls, with the tunnel at one end and the foot of the stair at the other.
	wall_z(-12.2, -16.7, 16.7, y - 0.4, roof + 0.4, "wall", [[-14, 3.4, 3.2], [10, 2.4, 3.6]], 0.4)
	fill(-12, 12, y - 0.4, roof + 0.4, 16.3, 16.7, "wall")
	# The shaft of the well, up to the floor of the pumphouse.
	fill(-1.9, -1.5, roof, YARD - 0.75, -1.6, 1.6, "concrete")
	fill(-1.5, 1.5, roof, YARD - 0.75, 1.2, 1.6, "concrete")
	ladder(Vector3(-1.46, y, 0), YARD, Vector3.RIGHT, "steel", 0.03)
	# Pillars, basins that have run dry, and the pipes that fed the pumps.
	for p: Vector2 in [Vector2(-7, -9), Vector2(-7, 0), Vector2(-7, 9), Vector2(0, 9.5)]:
		column(p.x, p.y, y, roof, 0.8, "concrete")
	fill(-6.0, 6.0, y, y + 0.9, 5.4, 5.8, "cement")
	machine(-10.6, y, -5.0, 1.6, 1.6, 2.6, 0, "teal")
	pipe(Vector3(-10.6, y + 2.6, -4.6), Vector3(-10.6, y + 2.6, 7.4), 0.22, "red")
	pipe(Vector3(-10.6, y + 1.5, -4.6), Vector3(-10.6, y + 2.6, -4.6), 0.22, "red")
	crates(-3.6, y, 14.6, 0)
	crates(-3.4, y, -6.6, 80, false)
	drums(-10.8, y, 13.6, 0, ["navy", "navy", "red"])
	strip_light(-7, roof, -4.6, false, 12.0, 0.9, 1.1)
	strip_light(-4, roof, 12.4, true, 12.0, 0.9, 1.1)

	# The tunnel from the bed of the wadi: level, down a slope, level.
	var portal := -32.0
	fill(portal, -25, BED - 0.4, BED, -16.0, -12.0, "slate")
	ramp(Vector3(-25, BED, -14), Vector3(-17.5, CISTERN, -14), 3.4, "slate", 0.4)
	fill(-17.5, -12.4, CISTERN - 0.4, CISTERN, -16.0, -12.0, "slate")
	for z in [-15.85, -12.15]:
		fill(portal, -12.4, CISTERN - 0.8, 0.4, z - 0.15, z + 0.15, "wall")
	overhead = true
	fill(portal, -23.5, 0.1, 0.5, -16.0, -12.0, "wall")
	ramp(Vector3(-23.5, 0.5, -14), Vector3(-16.0, roof + 0.2, -14), 4.0, "wall", 0.4)
	fill(-16.0, -12.4, roof - 0.2, roof + 0.2, -16.0, -12.0, "wall")
	overhead = false
	fill(portal - 0.7, portal + 0.1, BED - 0.4, STATION + 0.4, -17.0, -15.7, "concrete")
	fill(portal - 0.7, portal + 0.1, BED - 0.4, STATION + 0.4, -12.3, -11.0, "concrete")
	fill(portal - 0.7, portal + 0.3, 0.1, STATION + 0.4, -15.7, -12.3, "concrete")
	strip_light(-28, 0.1, -14, true, 10.0, 0.8, 1.0)
	strip_light(-15.4, roof - 0.2, -14, true, 10.0, 0.8, 1.0)
	crate(-29.4, BED, -15.1, 0.9, 0.9, 8)

	# The stair up to the barracks.
	flight(Vector3(-12.4, CISTERN, 10), Vector3(-22.6, YARD, 10), 2.4, "steel", "steel", [])
	for z in [8.65, 11.35]:
		fill(-23.0, -12.4, CISTERN - 0.4, YARD - 0.7, z - 0.15, z + 0.15, "wall")
	fill(-23.0, -22.6, 0.0, YARD - 0.7, 8.8, 11.2, "wall")
	overhead = true
	fill(-15.4, -12.0, 1.0, 1.4, 8.5, 11.5, "wall")
	fill(-12.4, -12.0, roof + 0.4, 1.0, 8.5, 11.5, "wall")
	overhead = false


# ------------------------------------------------------------------ the village

func _village() -> void:
	var y := VILLAGE + 0.15
	# A house with a roof to stand on.
	slab(-86, -73, 51, 62, y, "cement", 0.5)
	storey(-86, -73, 51, 62, y, 3.1, "pale", {
		"w": [win(56.5, 1.6)], "e": [], "s": [win(-82.4, 1.6), door(-76.4)], "n": [door(-82.6), win(-77.6, 1.8)]}, 0.35)
	partition_z(-79.4, 51.35, 61.65, y, y + 3.1, "teal", [door(53.6)])
	slab(-86.2, -72.8, 50.8, 62.2, y + 3.4, "concrete", 0.3)
	parapet(-86.2, -72.8, 50.8, 62.2, y + 3.4, "pale", {"e": [[60.4, 2.0]]}, 0.9)
	flight(Vector3(-71.7, VILLAGE, 53.6), Vector3(-71.7, y + 3.4, 59.2), 1.8, "steel", "steel")
	fill(-72.8, -70.7, y + 3.2, y + 3.4, 59.2, 61.6, "steel")
	rail_z(-70.75, 59.2, 61.6, y + 3.4, "steel")
	rail_x(61.55, -72.8, -70.8, y + 3.4, "steel")
	post(-71.0, VILLAGE, 61.2, 3.3, 0.2, "steel")
	table(-83.4, y, 53.4, 1.8)
	lockers(-79.0, y, 60.0, 1.8, 90, "navy", 1.9)
	crate(-74.4, y, 52.6, 0.9, 0.9, 10)
	crates(-83.6, y + 3.4, 58.6, 0, false)

	# One with an upper floor.
	slab(-85, -72, 76, 88, y, "cement", 0.5)
	storey(-85, -72, 76, 88, y, 3.2, "concrete", {
		"w": [win(82, 1.6)], "e": [door(78.4), win(84.6, 2.0)], "s": [door(-81.6), win(-76, 1.8)], "n": [win(-74.6, 1.8)]}, 0.35)
	slab(-85, -72, 76, 88, y + 3.5, "cement", 0.3, [[-82.8, -78.0, 85.6, 87.65]])
	storey(-85, -72, 76, 88, y + 3.5, 2.9, "concrete", {
		"w": [win(80, 1.8)], "e": [win(78.6, 1.8), win(85, 1.8)], "s": [win(-81.4, 2.2), win(-75.6, 2.2)], "n": [win(-76, 1.8)]}, 0.35)
	lid(-85, -72, 76, 88, y + 6.4, "steel", 0.25, 0.25)
	flight(Vector3(-77.6, y, 86.675), Vector3(-82.8, y + 3.5, 86.675), 1.95, "steel", "steel", [-1])
	rail_x(85.54, -82.8, -78.0, y + 3.5, "plank")
	rail_z(-77.94, 85.5, 87.65, y + 3.5, "plank")
	partition_x(81.6, -84.65, -72.35, y + 3.5, y + 6.4, "yellow", [door(-77.0)])
	lockers(-84.3, y, 78.4, 2.0, 90, "red", 1.9)
	lockers(-74.0, y + 3.5, 82.1, 2.2, 0, "navy", 1.9)
	crate(-83.6, y + 3.5, 77.2, 0.9, 0.9, 5)

	# A shop on the square and a shed behind a yard wall.
	slab(-62, -52, 78, 88, y, "tiles", 0.5)
	storey(-62, -52, 78, 88, y, 3.1, "pale", {
		"w": [door(81.0, 1.8), win(85.4, 2.0)], "e": [], "s": [win(-59.0, 3.4, 2.3, 0.9), door(-54.4, 1.8)], "n": [door(-57.0)]}, 0.35, "red")
	lid(-62, -52, 78, 88, y + 3.1, "concrete", 0.3, 0.2)
	counter(-58.6, y, 82.2, 4.0)
	rack(-52.8, y, 84.0, 5.0, 90, 2.2, 0.7, "red", 3)
	hollow(SHED, func() -> void:
		storey(-62, -52, 49, 57.4, VILLAGE, 3.0, "teal", {
			"w": [[53.2, 3.4, 2.7]], "e": [win(53, 2.4, 2.2, 1.0)], "s": [], "n": [[-55.0, 1.8, 2.3]]}, 0.16))
	lid(-62, -52, 49, 57.4, VILLAGE + 3.0, "steel", 0.16)
	vehicle("pickup", Vector3(-56.8, VILLAGE, 52.6), 90.0, "red")
	crates(-53.4, VILLAGE, 56.2, 90, false)

	# Yard walls: what is left of some of them is only good to kneel behind.
	wall_z(-88.6, 64, 78, VILLAGE, VILLAGE + 1.9, "pale", [[71, 3.0, 9.0]], 0.3)
	wall_x(92, -84, -64, VILLAGE, VILLAGE + 1.9, "pale", [[-70, 2.6, 9.0]], 0.3)
	wall_z(-51.4, 60, 74, VILLAGE, VILLAGE + 1.1, "pale", [[67, 4.0, 9.0]], 0.3)
	wall_x(65.0, -84, -76, VILLAGE, VILLAGE + 1.1, "pale", [], 0.3)
	# The square.
	well(-70.4, VILLAGE, 70.6, 0.6)
	stall(-64.4, VILLAGE, 75.6, 0, "red")
	stall(-59.4, VILLAGE, 60.4, 180, "yellow")
	palm(-67.4, VILLAGE, 65.0, 5.8, 40)
	palm(-55.2, VILLAGE, 73.6, 6.4, 160)
	palm(-90.4, VILLAGE, 68.4, 5.4, 280)
	vehicle("cart", Vector3(-66.6, VILLAGE, 58.0), 200.0, "wood")
	bench(-73.0, VILLAGE, 74.4, 150)
	utility_pole(-69.0, VILLAGE, 84.0, 20)
	utility_pole(-66.0, VILLAGE, 48.0, 20)
	wires(Vector3(-69.0, VILLAGE, 84.0), Vector3(-66.0, VILLAGE, 48.0), 0)
	wall_lamp(-72.95, y + 2.5, 56.8, 90)
	wall_lamp(-56.6, y + 2.6, 77.95, 180)
	wall_lamp(-79.0, y + 2.6, 75.95, 180)
	strip_light(-56.6, y + 3.1, 83.6, true, 10.0, 0.5, 1.2)


# ------------------------------------------------------------------ the lookout post

func _post() -> void:
	var y := POST + 0.15
	# The bunker: thick walls with slits, and more bags on the roof.
	slab(-82, -67, -88, -77, y, "cement", 0.6)
	storey(-82, -67, -88, -77, y, 2.9, "wall", {
		"w": [gap(-85, 2.2, 1.85, 1.25), gap(-80, 2.2, 1.85, 1.25)],
		"e": [door(-79.0, 1.7)],
		"s": [door(-79.4, 1.7), gap(-73, 2.4, 1.85, 1.25)],
		"n": [gap(-79, 2.4, 1.85, 1.25), gap(-74, 2.4, 1.85, 1.25), gap(-69.6, 2.4, 1.85, 1.25)]}, 0.6)
	slab(-82.3, -66.7, -88.3, -76.7, y + 3.4, "concrete", 0.5)
	partition_z(-74.6, -87.4, -77.6, y, y + 2.9, "olive", [door(-82.6)])
	flight(Vector3(-65.5, POST, -80.8), Vector3(-65.5, y + 3.4, -86.4), 2.0, "steel", "steel")
	fill(-66.7, -64.4, y + 3.2, y + 3.4, -88.6, -86.4, "steel")
	rail_z(-64.45, -88.6, -86.4, y + 3.4, "steel")
	rail_x(-88.55, -66.7, -64.5, y + 3.4, "steel")
	post(-64.8, POST, -88.2, 3.3, 0.22, "steel")
	sandbags(-81.6, y + 3.4, -82.4, 9.0, 90, 0.9)
	sandbags(-74.6, y + 3.4, -77.2, 12.0, 0, 0.9)
	sandbags(-74.0, y + 3.4, -87.6, 6.0, 0, 0.9)
	machine(-70.6, y + 3.4, -82.4, 1.6, 1.4, 1.4, 90, "dark")
	table(-71.0, y, -86.0, 2.6)
	lockers(-80.9, y, -82.6, 2.4, 90, "olive", 1.9)
	crates(-69.2, y, -84.4, 90, false)
	strip_light(-78.4, y + 2.9, -82.6, true, 9.0, 0.6, 1.1)
	strip_light(-70.6, y + 2.9, -82.6, true, 9.0, 0.6, 1.1)
	# A hut, a mast, a dish and panels.
	slab(-62, -52, -95, -87, y, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-62, -52, -95, -87, y, 2.8, "olive", {
			"w": [door(-91.0, 1.8)], "e": [win(-91, 2.4, 2.0, 1.0)], "s": [win(-57, 3.0, 2.0, 1.0)], "n": [door(-54.4, 1.8), win(-58.6, 2.4, 2.0, 1.0)]}, 0.16))
	gable(-62, -52, -95, -87, y + 2.8, 1.5, true, "steel", "olive")
	lockers(-57.0, y, -94.4, 3.0, 0, "steel", 1.6)
	table(-59.6, y, -88.2, 1.8)
	mast(-85.0, ground(-85, -92), -92, 17.0, 1.8)
	solar(-60.4, POST, -78.6, 180)
	solar(-53.8, POST, -78.6, 180)
	solar(-60.4, POST, -72.6, 180)
	solar(-53.8, POST, -72.6, 180)
	hollow(SHED, func() -> void: lathe(Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(-66.0, POST + 2.3, -93.0)), [Vector2(0.5, -0.5), Vector2(1.6, -0.2), Vector2(2.1, 0.15)], 12, "yellow"))
	post(-66.0, POST, -93.0, 1.9, 0.4, "steel")
	# Bags and netting round it, open where the tracks come in.
	sandbags(-82.0, POST, -68.0, 4.0, 20, 1.2)
	sandbags(-74.0, POST, -64.6, 4.0, 0, 1.2)
	sandbags(-58.0, POST, -63.6, 4.0, -10, 1.2)
	crates(-70.0, POST, -72.4, 20)
	container(-78.6, POST, -72.6, 70, "olive")
	vehicle("truck", Vector3(-55.0, POST, -67.4), 100.0, "olive")
	fence(Vector3(-86, POST, -96), Vector3(-66, POST, -96.6), 2.2)
	fence(Vector3(-50.6, POST, -96), Vector3(-50.6, POST, -82), 2.2)
	lying_tank(-64.0, POST, -68.4, 0.9, 2.6, 90, "olive")
	wall_lamp(-66.95, y + 2.4, -78.0, 90)


# ------------------------------------------------------------------ the tank farm

func _tank_farm() -> void:
	for p: Array in [[-38.0, -110.0, "sky"], [-26.0, -111.0, "red"], [-14.4, -109.6, "sky"]]:
		tank(p[0], 0, p[1], 4.4, 5.6, p[2], 16)
		pipe(Vector3(p[0], 0.55, p[1] + 4.2), Vector3(p[0], 0.55, -101.4), 0.28, "yellow")
	pipe(Vector3(-41.0, 0.55, -101.4), Vector3(-11.6, 0.55, -101.4), 0.36, "yellow")
	for x in [-36.0, -20.0]:
		# Steps over the pipe.
		ramp(Vector3(x, 0, -98.6), Vector3(x, 1.1, -100.4), 1.8, "steel", 0.12)
		fill(x - 0.9, x + 0.9, 1.0, 1.1, -102.4, -100.4, "steel")
		ramp(Vector3(x, 0, -104.2), Vector3(x, 1.1, -102.4), 1.8, "steel", 0.12)
	# The shed the pumps are in.
	slab(-42, -28, -97, -88.6, 0.15, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-42, -28, -97, -88.6, 0.15, 3.6, "red", {
			"w": [[-93, 2.6, 2.8]], "e": [[-93, 2.6, 2.8]], "s": [win(-38, 2.6), win(-32, 2.6)], "n": [win(-35, 5.0, 2.4, 1.0), door(-30.2)]}, 0.16))
	lid(-42, -28, -97, -88.6, 3.75, "steel", 0.2)
	machine(-37.4, 0.15, -94.8, 3.0, 1.5, 1.5, 0, "green")
	machine(-32.4, 0.15, -91.0, 2.6, 1.5, 1.4, 180, "green")
	strip_light(-35, 3.75, -93, true, 12.0, 0.6, 1.2)
	container(-16, 0, -92.4, 74, "navy")
	container(-21.4, 0, -90.8, 100, "orange")
	vehicle("lorry", Vector3(-25.0, 0, -96.4), 86.0, "yellow")
	drums(-43.2, 0, -100, 0, ["red", "red", "navy", "red", "navy"])
	pallet(-26.4, 0, -103.6, 20, 1.2)
	crates(-12.6, 0, -97.6, 20)
	pipe(Vector3(-41.0, 0.55, -101.4), Vector3(-52.0, ground(-52, -104) + 0.6, -104.0), 0.36, "yellow")
	pipe(Vector3(-52.0, ground(-52, -104) + 0.6, -104.0), Vector3(-72.0, ground(-72, -110) + 0.6, -110.0), 0.36, "yellow")
	pipe(Vector3(-72.0, ground(-72, -110) + 0.6, -110.0), Vector3(-92.0, ground(-92, -112) + 0.6, -112.0), 0.36, "yellow")
	street_lamp(-24.0, 0, -87.0, 180)


# ------------------------------------------------------------------ the ruins

func _ruins() -> void:
	# Two broken corners of a fort and a tower without a top, all of concrete.
	var wall := func(x0: float, x1: float, z0: float, z1: float, high: float) -> void:
		var low := minf(minf(ground(x0, z0), ground(x1, z1)), minf(ground(x0, z1), ground(x1, z0)))
		fill(x0, x1, low - 0.6, low + high, z0, z1, "concrete")
	wall.call(-19, -18.2, 36, 47, 2.6)
	wall.call(-19, -18.2, 47, 51, 1.1)
	wall.call(-18.2, -11, 36, 36.8, 2.0)
	wall.call(-11, -7, 36, 36.8, 1.0)
	wall.call(-19, -11, 58, 58.8, 2.4)
	wall.call(-4, 2, 61, 61.8, 1.1)
	wall.call(2, 8, 61, 61.8, 2.6)
	wall.call(13, 13.8, 44, 52, 1.1)
	wall.call(13, 13.8, 38, 44, 2.8)
	wall.call(6, 13, 37.2, 38, 2.2)
	wall.call(-6, -5.2, 45, 49, 1.0)
	wall.call(3.6, 7.6, 50.6, 51.4, 1.1)
	storey(7, 13, 53.6, 59.6, 0, 4.6, "wall", {"w": [door(56.6)], "e": [gap(56.6, 1.8, 3.6, 1.1)], "s": [door(10)], "n": []}, 0.7)
	rock(-14.6, ground(-14.6, 52), 52, 2.6, 1.3, 30)
	rock(-1, ground(-1, 39), 39, 3.0, 1.5, 70)
	palm(17.4, ground(17.4, 50), 50, 5.6, 90)
	crate(-16.6, ground(-16.6, 38.6), 38.6, 1.1, 1.0, 20)
	vehicle("cart", Vector3(5.0, ground(5, 43), 43), 60.0, "wood")


# ------------------------------------------------------------------ out in the sand

func _desert() -> void:
	for r: Array in [
			[-132, 48, 7.0, 4.2], [-126, 58, 4.4, 2.6], [-112, 92, 8.0, 5.0], [-104, 98, 4.0, 2.2], [-128, 100, 6.0, 3.6], [-100, 46, 4.2, 2.0],
			[-126, -50, 7.0, 4.4], [-118, -58, 4.0, 2.4], [-108, -92, 8.0, 5.4], [-100, -100, 4.4, 2.6], [-130, -96, 6.0, 3.4], [-98, -58, 5.0, 2.6],
			[-60, -42, 5.4, 3.0], [-54, -36, 3.2, 1.6], [-58, 34, 5.0, 2.6], [-60, 106, 7.0, 4.0], [-50, 112, 4.0, 2.2],
			[-24, 40, 4.6, 2.4], [-26, 74, 4.4, 2.4], [-20, 100, 5.0, 2.8], [-2, 88, 6.4, 3.6], [6, 100, 3.6, 1.8],
			[-62, -118, 5.0, 3.0], [-8, -38, 4.4, 2.2], [-26, -40, 5.0, 2.8], [-30, -78, 4.0, 2.0], [-6, -100, 3.6, 2.0]]:
		rock(r[0], ground(r[0], r[1]) - 0.15, r[1], r[2], r[3], r[0] * 7.0)
	for c: Array in [[-116, 40], [-120, 74], [-98, 82], [-110, -40], [-120, -80], [-94, -112], [-70, 104], [-46, 40], [-62, -52], [-24, 60], [-30, 112], [-16, -56], [-6, -64], [-46, -58]]:
		cactus(c[0], ground(c[0], c[1]), c[1], 2.0 + 0.3 * (int(absf(c[0])) % 5), c[0] * 11.0)
	for p: Array in [[-50, 28, 5.6], [-40, 38, 6.2], [-52, -22, 5.8], [-36, -52, 6.0], [-30, 84, 6.4], [-44, 78, 5.6]]:
		palm(p[0], ground(p[0], p[1]), p[1], p[2], p[0] * 9.0)
	for w: Array in [["car", -108, 56, 30, "red"], ["estate", -106, -70, 200, "sky"], ["pickup", -30, -58, 320, "red"], ["bus", -112, 74, 62, "yellow"], ["truck", -122, -66, 24, "olive"], ["van", -20, 66, 110, "navy"]]:
		vehicle(w[0], Vector3(w[1], ground(w[1], w[2]) - 0.06, w[2]), w[3], w[4])
	for c: Array in [[-116, 62, 40], [-100, -84, 70], [-28, 52, 20], [-36, -70, 10]]:
		crates(c[0], ground(c[0], c[1]) - 0.05, c[1], c[2])
	for c: Array in [[-98, 60, 20, "teal"], [-114, -100, 65, "red"], [-26, -48, 120, "yellow"]]:
		container(c[0], ground(c[0], c[1]) - 0.15, c[1], c[2], c[3])
	wind_pump(-104, ground(-104, 72), 72, 130)
	wind_pump(-48, ground(-48, 104), 104, 60)
	# Low walls round fields that have long gone back to sand.
	for l: Array in [[-112, 34, 9, 80], [-100, 90, 8, 20], [-118, -36, 8, 95], [-94, -50, 9, 10], [-30, 90, 7, 60], [-24, -60, 8, 40], [-68, 42, 8, 5], [-56, -54, 7, 100]]:
		var here := at(l[0], ground(l[0], l[1]), l[1], l[3])
		block(here * at(0, 0.2, 0), Vector3(l[2], 1.8, 0.4), "concrete")


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-74.8, TRENCH, 4.0))
	hotspot(Vector3(-94.8, TRENCH, -14.0))
	hotspot(Vector3(-62, VILLAGE, 68))
	hotspot(Vector3(-78, VILLAGE + 3.65, 79))
	hotspot(Vector3(-60, POST, -70))
	hotspot(Vector3(-76, POST + 3.55, -82))
	hotspot(Vector3(-28, 0, -106.6))
	hotspot(Vector3(-22, STATION, 0))
	hotspot(Vector3(-5, YARD, 1))
	hotspot(Vector3(-5, YARD + 4.0, 3))
	hotspot(Vector3(-8, CISTERN, -12))
	hotspot(Vector3(-45, BED, 0))
	hotspot(Vector3(-4, ground(-4, 54), 54))
	hotspot(Vector3(-104, ground(-104, 80), 80))
	hotspot(Vector3(-108, ground(-108, -78), -78))

	point_spot(Vector3(-60, VILLAGE, 68.6))
	point_spot(Vector3(-56, POST, -75.6))
	point_spot(Vector3(-23, 0, -105.6))
	point_spot(Vector3(-45, BED, 3))
	point_spot(Vector3(-1, ground(-1, 55), 55))
	point_spot(Vector3(-18, STATION, 0.4))
	point_spot(Vector3(-5.6, YARD, 1.6))
	point_spot(Vector3(-4, CISTERN, -12))
	once(func() -> void:
		hill_spot(Vector3(0, CISTERN, -8)))
	hill_spot(Vector3(-18, STATION, -1.0))
	hill_spot(Vector3(-1, ground(-1, 54), 54))
