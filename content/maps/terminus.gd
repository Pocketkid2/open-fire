extends PropMap
## Terminus: a great railway station at nightfall, and the quarter round and over it.
##
## 320 x 250 m of city. The west half is described here; the east half is the same
## turned round, so what lies north for one team lies south for the other. Orange
## comes in at the west end, Blue at the east end.
##
##   middle      the station hall: 120 x 50 m under steel and glass, shops and ticket
##               windows under a gallery all round, a clock on the bridge across it
##   below       the concourse at -3.6 with light wells down to the platforms at -7:
##               an island between two tracks, a platform outside each, trains with
##               open doors, service tunnels behind the walls
##   west        the cutting the trains come in by, with a footbridge both ways across
##               it, the bus station north of it and the works yard with the signal
##               box south; a tunnel goes on under Orange's base
##   north       Station Square: a fountain, stalls, and arcades with shops upstairs,
##               which a glass footbridge joins to the gallery of the hall
##   south       the post office, joined to the hall by a parcel bridge above and a
##               tunnel below, and the hotel next door
##   north-west  a car park on three decks, lock-ups behind it
##   south-west  the park: a pond, a bandstand and a pavilion on a mound
##
## Heights: pavements 0, roads -0.12, galleries 5, concourse -3.6, platforms -7, the
## bed of the track -8.1.

const ROAD := -0.12
const GALLERY := 5.0
const CONCOURSE := -3.6
const PLATFORM := -7.0
const BED := -8.1
const VAULT := -0.5 ## the underside of the streets
## Half the width of the station below ground, and the middle of either track.
const WIDE := 19.0
const LINE := 9.5
## The lower edge of the hall's roof, where it turns to glass, and its ridge.
const EAVES := 10.0
const SHOULDER := 14.0
const RIDGE := 16.0
const DECKS := [0.0, 3.4, 6.8] ## of the car park

## Openings in the floor of the hall and of the concourse: [x0, x1, z0, z1].
const ESCALATORS := [-40.0, -32.6, -3.7, 3.7]
const WELL := [-24.0, -10.0, -5.0, 5.0]
const NORTH_WAY := [-22.0, -18.0, 29.0, 37.0]
const SOUTH_WAY := [-30.0, -26.0, -37.0, -29.0]
const BASE_STAIRS := [-160.0, -157.4, 0.4, 13.0]

var _park_ground: Terrain


func build() -> void:
	display_name = "Terminus"
	twin = TURNED
	twin_colors = {"orange": "blue", "red": "teal"}
	edges(-160, 160, -125, 125, -14.0)
	_streets()
	_base()
	_cutting()
	_underground()
	_concourse()
	_trains()
	_hall()
	_hall_roof()
	_hall_rooms()
	_forecourts()
	_bridges()
	_square()
	_arcades()
	_post_office()
	_hotel()
	_bus_station()
	_works_yard()
	_car_park()
	_park()
	_skyline()
	_lamps()
	_places()

	# The sun is about to go and the lamps are on.
	mood = DayLight.new()
	mood.own_hour = 17.4
	mood.sun_angles = Vector3(-14.0, -58.0, 0.0)
	mood.sun_color = Color(1.0, 0.72, 0.46)
	mood.sun_energy = 1.0
	mood.sky_top = Color(0.13, 0.17, 0.42)
	mood.sky_horizon = Color(0.98, 0.52, 0.3)
	mood.ambient_color = Color(0.7, 0.69, 0.82)
	mood.ambient_energy = 0.8
	mood.ambient_sky = 0.0
	mood.fog_color = Color(0.72, 0.5, 0.46)
	mood.fog_density = 0.0014
	mood.shadow_distance = 62.0
	mood.shadow_layers = 2
	mood.shadow_bias = 0.06
	mood.shadow_normal_bias = 1.4
	mood.night_ambient = 0.8
	# With a sun this low its shadows begin far away; else it shines on the platforms.
	mood.sun.directional_shadow_pancake_size = 200.0


# ------------------------------------------------------------------ fewer pieces

## What is only there to be seen throws no shadow, unless it is thick: there is more
## of it here than on any other map.
func _add_detail(place: Transform3D, size: Vector3, color: String) -> void:
	super(place, size, color)
	if visual and size[size.min_axis_index()] < 0.3:
		_drawn[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A round pillar in one piece.
func column(x: float, z: float, y0: float, y1: float, width: float, color: String) -> void:
	lathe(at(x, y0, z), [Vector2(width * 0.5, 0.0), Vector2(width * 0.5, y1 - y0)], 8, color)


## Lamps that only glow. What gives light is in _lamps(): old machines want few.
func street_lamp(x: float, y: float, z: float, yaw := 0.0, high := 5.2, _shine := true) -> void:
	super(x, y, z, yaw, high, false)
	detail(at(x, y, z, yaw) * at(0, high - 0.2, 1.15), Vector3(0.26, 0.08, 0.54), "lamp")


func wall_lamp(x: float, y: float, z: float, yaw := 0.0, _reach := 0.0, _bright := 0.0, _by_day := 0.0) -> void:
	detail(at(x, y, z, yaw) * at(0, 0.12, 0.1), Vector3(0.4, 0.08, 0.24), "dark")
	detail(at(x, y, z, yaw) * at(0, 0, 0.12), Vector3(0.24, 0.16, 0.18), "lamp")


func track(a: Vector3, b: Vector3) -> void:
	var middle := (a + b) * 0.5
	var here := at(middle.x, middle.y, middle.z, rad_to_deg(atan2(b.x - a.x, b.z - a.z)))
	var long := a.distance_to(b)
	for s: float in [-0.72, 0.72]:
		detail(here * at(s, 0.05, 0), Vector3(0.08, 0.14, long), "steel")
	var n := maxi(roundi(long / 1.4), 1)
	for i in n:
		detail(here * at(0, 0.0, (i + 0.5) * long / n - long * 0.5), Vector3(2.4, 0.07, 0.34), "timber")


## Shelves with what is on them in larger lots.
func rack(x: float, y: float, z: float, long: float, yaw := 0.0, high := 3.0, deep := 1.0, color := "orange", levels := 3) -> void:
	var here := at(x, y, z, yaw)
	hollow(0.004, func() -> void:
		for end: float in [-0.5, 0.5]:
			block(here * at(end * (long - 0.08), high * 0.5, 0), Vector3(0.08, high, deep), color))
	for l in levels:
		var h := 0.12 + l * (high - 0.1) / levels
		block(here * at(0, h, 0), Vector3(long - 0.16, 0.06, deep - 0.04), "plank")
		var from := -long * 0.5 + 0.2
		for i in 2:
			var pick := fposmod(sin((x + i) * 12.9 + (z + l) * 78.2) * 437.5, 1.0)
			var wide := (long * 0.5 - 0.3) * (0.62 + 0.34 * pick)
			var tall := ((high - 0.1) / levels - 0.2) * (0.6 + 0.4 * fposmod(pick * 7.3, 1.0))
			var spot := here * at(from + wide * 0.5, h + 0.03 + tall * 0.5, 0)
			hollow(BOARD, func() -> void: block(spot, Vector3(wide, tall, deep * 0.84), ["wood", "plank", "timber"][(i + l) % 3]))
			for k in range(1, maxi(roundi(wide / 0.55), 1)):
				detail(spot * at(-wide * 0.5 + k * wide / maxi(roundi(wide / 0.55), 1), 0, 0), Vector3(0.03, tall + 0.01, deep * 0.86), "bark")
			from += long * 0.5 - 0.1


# ------------------------------------------------------------------ the streets

## A piece of street with its surface at `top`, in parts about `each` metres long:
## short ones where there is something below, or the evening sun shines through.
func _street(x0: float, x1: float, z0: float, z1: float, top: float, color: String, holes: Array = [], each := 34.0, thick := 0.5) -> void:
	var nx := maxi(roundi((x1 - x0) / each), 1)
	var nz := maxi(roundi((z1 - z0) / each), 1)
	for i in nx:
		for k in nz:
			var xa := lerpf(x0, x1, float(i) / nx)
			var xb := lerpf(x0, x1, (i + 1.0) / nx)
			slab(xa, xb, lerpf(z0, z1, float(k) / nz), lerpf(z0, z1, (k + 1.0) / nz), top, color, thick, holes)


## A floor covering indoors, hardly thicker than it looks.
func _cover(x0: float, x1: float, z0: float, z1: float, y: float, color: String) -> void:
	fill(x0, x1, y, y + 0.03, z0, z1, color)


func _streets() -> void:
	for s: float in [-1.0, 1.0]:
		_street(-160, 0, minf(44 * s, 56 * s), maxf(44 * s, 56 * s), ROAD, "asphalt")
		_street(-84, -72, minf(56 * s, 125 * s), maxf(56 * s, 125 * s), ROAD, "asphalt")
		_street(-7, 0, minf(56 * s, 125 * s), maxf(56 * s, 125 * s), ROAD, "asphalt")
		# In front of the base, beside the cutting, and round the hall.
		_street(-160, -144, minf(30.4 * s, 44 * s), maxf(30.4 * s, 44 * s), 0.0, "paving")
		_street(-134, -92, minf(WIDE * s, 44 * s), maxf(WIDE * s, 44 * s), 0.0, "paving" if s > 0.0 else "gravel")
	_street(-84, -72, -44, 44, ROAD, "asphalt", [], 11.0)
	_street(-144, -134, -44, 44, 0.0, "paving", [], 11.0)
	_street(-92, -84, -44, 44, 0.0, "paving", [], 11.0)
	_street(-72, -60, -44, 44, 0.0, "paving", [], 11.0)
	_street(-60, 0, 25, 44, 0.0, "paving", [NORTH_WAY], 12.0)
	_street(-60, 0, -44, -25, 0.0, "paving", [SOUTH_WAY], 12.0)
	# The blocks to the north and the south.
	_street(-72, -7, 56, 125, 0.0, "paving")
	_street(-160, -84, 56, 125, 0.0, "cement")
	_street(-72, -7, -125, -56, 0.0, "paving", [[-63.2, -56.0, -83.2, -81.2]])
	_street(-88, -84, -125, -56, 0.0, "paving")
	_street(-160, -88, -60, -56, 0.0, "paving")

	# Lines, crossings, and the rails of the tramway.
	for s: float in [-1.0, 1.0]:
		for i in 19:
			var x := -154.0 + i * 8.0
			if absf(x + 78.0) > 9.0 and x < -4.0:
				marking(Vector3(x, ROAD, 50 * s), 3.0, 0.16, "line")
		for off: float in [-0.72, 0.72]:
			detail(at(-80, ROAD, 53.0 * s + off), Vector3(160, 0.03, 0.09), "steel")
		for i in 7:
			marking(Vector3(-83.0 + i * 1.66, ROAD, 42.2 * s), 0.8, 3.0, "line")
			marking(Vector3(-83.0 + i * 1.66, ROAD, 58.2 * s), 0.8, 3.0, "line")
			marking(Vector3(-69.6, ROAD, (45.0 + i * 1.66) * s), 3.0, 0.8, "line")
			marking(Vector3(-10.0, ROAD, (45.0 + i * 1.66) * s), 3.0, 0.8, "line")
		for i in 6:
			marking(Vector3(-78, ROAD, (66.0 + i * 10.0) * s), 0.16, 3.0, "line")
	for i in 7:
		marking(Vector3(-78, ROAD, -33.0 + i * 11.0), 0.16, 3.0, "line")


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-160, -144, -30, 30, 5.0,
			[door(-21, 3.0, 2.8), door(1, 3.4, 2.8), door(20, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(11, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "tiles", "roof": "steel", "trim": "orange"}, [BASE_STAIRS])
	for z in [-26.0, -18.0, -6.0, 18.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	bench(-155, 0, -12, 90.0, 3.0)
	bench(-155, 0, 21.5, 90.0, 3.0)
	crates(-149.8, 0, -27.6)
	crates(-149.8, 0, 27.8, 180.0)
	for z in [-25.0, -21.0, -15.0, -8.0, -3.0, 16.0, 24.0]:
		for x in [-156.0, -151.8]:
			spawn_to(x, z, -147.0, -10.0 if z < 0.0 else 11.0, 0.0)

	# Down to the tunnel, by stairs along the back wall.
	guard(BASE_STAIRS, 0, "orange", ["x0", "z1"])
	flight(Vector3(-158.7, BED, 0.6), Vector3(-158.7, 0, 13), 2.6, "steel", "steel", [1])
	fill(-157.4, -157.1, -2.4, -0.4, 0.1, 13.3, "wall")
	fill(-160, -157.4, -2.4, -0.4, 0.1, 0.4, "wall")
	fill(-160, -157.1, -2.4, -0.4, 13.0, 13.3, "wall")
	slab(-160, -134, -12, 12, -2.2, "wall", 0.4, [[-160.0, -157.4, 0.4, 12.0]])
	fill(-160.5, -160, BED - 0.4, -0.4, -12.5, 13.3, "wall")
	fill(-160, -134, BED - 0.4, -2.2, 12, 12.5, "wall")
	fill(-160, -134, BED - 0.4, -2.2, -12.5, -12, "wall")
	fill(-160, -134, BED - 0.4, BED, -12, 12, "gravel")
	for s: float in [-1.0, 1.0]:
		track(Vector3(-159, BED, LINE * s), Vector3(-134, BED, LINE * s))
	column(-147, 0, BED, -2.6, 1.1, "concrete")
	column(-138, 0, BED, -2.6, 1.1, "concrete")
	wagon("open", -146, BED, -LINE, 90, "olive")
	crates(-150.6, BED, 3.6, 20)
	reel(-142.4, BED, 4.6, 40)
	lockers(-151.0, BED, 11.6, 3.0, 180, "steel", 1.9)
	pallet(-141.6, BED, -4.0, 10, 1.2)
	strip_light(-151.5, -2.6, 3.0, true)
	strip_light(-139.5, -2.6, -3.0, true)

	# In front of the base.
	for z in [-21.0, 20.0]:
		fill(-138.0, -137.4, 0, 2.6, z - 3.2, z + 3.2, "concrete")
		fill(-138.1, -137.3, 2.6, 2.75, z - 3.3, z + 3.3, "orange")
	planter(-137.4, 0, 7.4, 4.0, 90)
	planter(-137.4, 0, -6.6, 4.0, 90)
	street_lamp(-142.6, 0, 10.4, 90)
	street_lamp(-142.6, 0, -11.6, 90)
	van(-139.6, 0, -31, 12.0, "orange")
	vehicle("car", Vector3(-139.8, 0, 32), 172.0, "orange")
	# Beside it.
	vehicle("lorry", Vector3(-154, 0, 38.0), 88.0, "yellow")
	skip(-147.4, 0, 33.4, 0, "olive")
	skip(-156.4, 0, -33.2, 0, "olive")
	crates(-150.6, 0, -40.0, 14)
	lying_tank(-156.4, 0, -40.0, 0.9, 3.0, 90, "red")
	lookout(-141, 9, -38, -112)


# ------------------------------------------------------------------ the cutting

func _cutting() -> void:
	fill(-134, -92, BED - 0.4, BED, -WIDE, WIDE, "gravel")
	# Its walls, and one to look over along the street.
	for s: float in [-1.0, 1.0]:
		fill(-134, -92, BED - 0.4, VAULT + 0.3, WIDE * s, (WIDE + 0.5) * s, "concrete")
	var over := 0.2
	rail_x(WIDE + over, -134, -92, 0, "concrete", [[-113, 3.0], [-102.75, 2.5]], 1.0, 0.4)
	rail_x(-WIDE - over, -134, -92, 0, "concrete", [[-113, 3.0], [-123.25, 2.5]], 1.0, 0.4)
	rail_z(-134.2, -WIDE - 0.4, WIDE + 0.4, 0, "concrete", [[0, 5.0]], 1.0, 0.4)
	rail_z(-91.8, -WIDE - 0.4, WIDE + 0.4, 0, "concrete", [[0, 5.0]], 1.0, 0.4)
	# The mouth of the tunnel under the base.
	wall_z(-133.75, -WIDE, WIDE, BED - 0.4, VAULT, "concrete", [[0, 24.0, 5.9]], 0.5)
	fill(-133.5, -133.1, -2.6, -1.9, -12.6, 12.6, "pale")

	# Footbridges at the height of the street: on to the station, and across.
	slab(-134, -92, -2.5, 2.5, 0.0, "steel", 0.3)
	slab(-114.5, -111.5, 2.5, WIDE, 0.0, "steel", 0.3)
	slab(-114.5, -111.5, -WIDE, -2.5, 0.0, "steel", 0.3)
	rail_x(2.44, -134, -92, 0, "plank", [[-113, 3.0]])
	rail_x(-2.44, -134, -92, 0, "plank", [[-113, 3.0]])
	for x in [-114.44, -111.56]:
		rail_z(x, 2.5, WIDE, 0, "plank")
		rail_z(x, -WIDE, -2.5, 0, "plank")
	for x in [-123.0, -113.0, -102.0]:
		column(x, 0, BED, -0.3, 1.0, "concrete")
	fill(-127.4, -125.4, 0, 2.2, 0.5, 2.38, "navy")
	fill(-120.6, -118.0, 0, 1.0, -2.38, -1.2, "steel")
	fill(-107.4, -105.2, 0, 2.2, -2.38, -0.6, "red")
	planter(-98.6, 0, 1.75, 3.6, 0)
	for x in [-130.0, -96.0]:
		street_lamp(x, 0, 2.0, 180, 4.2)

	# A stair down along either wall.
	fill(-104, -101.5, -0.3, 0, 16.28, WIDE, "steel")
	flight(Vector3(-116.6, BED, 17.7), Vector3(-104, 0, 17.7), 2.6, "steel", "plank", [1])
	rail_x(16.34, -104, -101.5, 0, "plank")
	rail_z(-101.56, 16.4, WIDE, 0, "plank")
	post(-102.0, BED, 16.8, 7.8, 0.24, "steel")
	fill(-124.5, -122, -0.3, 0, -WIDE, -16.28, "steel")
	flight(Vector3(-109.4, BED, -17.7), Vector3(-122, 0, -17.7), 2.6, "steel", "plank", [1])
	rail_x(-16.34, -124.5, -122, 0, "plank")
	rail_z(-124.44, -WIDE, -16.4, 0, "plank")
	post(-124.0, BED, -16.8, 7.8, 0.24, "steel")

	# Tracks, and what stands on them.
	for s: float in [-1.0, 1.0]:
		track(Vector3(-134, BED, LINE * s), Vector3(-86, BED, LINE * s))
	track(Vector3(-132, BED, 4.0), Vector3(-94, BED, 4.0))
	wagon("box", -127, BED, 4.0, 90, "red")
	wagon("open", -107.4, BED, 4.0, 90, "olive")
	locomotive(-120.6, BED, LINE, 90, "yellow")
	wagon("tank", -99.6, BED, LINE, 90, "navy")
	fill(-95.0, -94.2, BED, BED + 1.2, 2.8, 5.2, "red")
	# Sleepers, rails and huts along the south side.
	hollow(BOARD, func() -> void:
		fill(-118.6, -115.0, BED, BED + 0.95, -5.6, -4.2, "timber")
		fill(-118.4, -115.2, BED + 0.95, BED + 1.5, -5.4, -4.4, "bark"))
	for i in 4:
		fill(-131.0, -122.0, BED + i * 0.24, BED + i * 0.24 + 0.2, -5.0 - i * 0.07, -4.0 + i * 0.07 - 0.1, "steel")
	reel(-104.6, BED, -4.4, 80, 0.85)
	crates(-98.2, BED, -4.6, 15)
	crates(-129.6, BED, -13.8, 100)
	hollow(SHED, func() -> void: storey(-101.4, -96.2, -18.9, -14.6, BED, 2.6, "yellow", {"w": [], "e": [], "s": null, "n": [door(-98.8)]}, 0.12))
	lid(-101.4, -96.2, -18.9, -14.6, BED + 2.6, "steel", 0.12, 0.15)
	lockers(-100.6, BED, -18.2, 1.4, 0, "teal", 1.9)
	machine(-131.2, BED, 15.6, 2.4, 1.7, 1.4, 90, "green")
	drums(-122.4, BED, 15.4, 0, ["navy", "red", "navy"])
	pipe(Vector3(-133.5, BED + 0.5, 18.4), Vector3(-119.4, BED + 0.5, 18.4), 0.24, "yellow")
	wall_lamp(-119, -2.4, 18.98, 180)
	wall_lamp(-105, -2.4, -18.98, 0)


# ------------------------------------------------------------------ the platforms

func _underground() -> void:
	fill(-92, 0, BED - 0.4, BED, -12.0, 12.0, "gravel")
	for x0 in [-86.0, -44.0]:
		var x1: float = -44.0 if x0 < -50.0 else 0.0
		fill(x0, x1, BED - 0.4, PLATFORM, -7.1, 7.1, "cement")
		for s: float in [-1.0, 1.0]:
			fill(x0, x1, BED - 0.4, PLATFORM, 11.9 * s, WIDE * s, "cement")
			for z: float in [6.7, 12.3]:
				detail(at((x0 + x1) * 0.5, PLATFORM, z * s), Vector3(x1 - x0, 0.025, 0.3), "line_yellow")
	# Where they slope down to the track, at the end towards the cutting.
	for p: Array in [[0.0, 14.2], [15.45, 7.1], [-15.45, 7.1]]:
		extrude(at(-89, 0, p[0]), [Vector2(-3, BED - 0.4), Vector2(3, BED - 0.4), Vector2(3, PLATFORM), Vector2(-3, BED)], p[1], "cement")
	for s: float in [-1.0, 1.0]:
		track(Vector3(-86, BED, LINE * s), Vector3(0, BED, LINE * s))
		fill(-92, -86, BED - 0.4, PLATFORM, WIDE * s, (WIDE + 0.5) * s, "slate")
	# The walls behind the platforms, and round the concourse above them.
	wall_x(WIDE + 0.25, -92, 0, PLATFORM, CONCOURSE, "slate", [door(-80, 1.8), door(-54, 1.8), door(-36, 1.8)], 0.5, "red")
	wall_x(-WIDE - 0.25, -92, 0, PLATFORM, CONCOURSE, "slate", [[-60, 4.0, 3.0], door(-42, 1.8), door(-23, 1.8)], 0.5, "red")
	# In short lengths: the shadow of a very long wall lets a low sun through.
	for i in 8:
		var from := -92.0 + i * 11.5
		wall_x(WIDE + 0.25, from, from + 11.5, CONCOURSE, VAULT + 0.3, "wall", [door(-20, 3.4, 2.6)] if i == 6 else [], 0.5)
		wall_x(-WIDE - 0.25, from, from + 11.5, CONCOURSE, VAULT + 0.3, "wall", [door(-28, 3.4, 2.6)] if i == 5 else [], 0.5)
	for s: float in [-1.0, 1.0]:
		# A band of colour, and the name of the place in dark letters on it.
		for x in [-74.0, -66.0, -47.0, -30.0, -14.0]:
			detail(at(x, PLATFORM + 1.9, (WIDE - 0.02) * s), Vector3(4.0, 0.7, 0.05), "red")
			detail(at(x, PLATFORM + 1.9, (WIDE - 0.05) * s), Vector3(2.8, 0.2, 0.05), "black")
		for x in [-82.0, -74.0, -66.0, -58.0]:
			column(x, 5.2 * s, PLATFORM, VAULT, 0.9, "concrete")
		for x in [-38.0, -27.0, -7.0]:
			column(x, 5.9 * s, PLATFORM, CONCOURSE - 0.3, 0.8, "concrete")
		for x in [-78.0, -62.0, -31.0, -10.0]:
			column(x, 14.0 * s, PLATFORM, VAULT if x < -44.0 else CONCOURSE - 0.3, 0.8, "concrete")

	# Plates over the empty track, with a slope off either side.
	for x in [-58.0, -33.0, -8.0]:
		fill(x - 1.6, x + 1.6, PLATFORM - 0.2, PLATFORM, -11.95, -7.05, "steel")
		ramp(Vector3(x - 4.8, BED, -LINE), Vector3(x - 1.6, PLATFORM, -LINE), 4.8, "steel", 0.2)
		ramp(Vector3(x + 4.8, BED, -LINE), Vector3(x + 1.6, PLATFORM, -LINE), 4.8, "steel", 0.2)
	pallet(-46.0, BED, -LINE, 80, 1.0)
	crates(-20.6, BED, -9.6, 30, false)

	# On the platforms.
	for x in [-78.0, -70.0]:
		bench(x, PLATFORM, 0.5)
		bench(x, PLATFORM, -0.5, 180)
	_kiosk(-63.0, PLATFORM, 0, 90, "red")
	crates(-84.0, PLATFORM, 1.6, 90, false)
	lockers(-53.4, PLATFORM, -4.6, 2.4, 90, "navy", 2.0, 0.8)
	_vending(-55.2, PLATFORM, 4.6, 90)
	hollow(SHED, func() -> void: storey(-6.4, 0, -2.2, 2.2, PLATFORM, 2.9, "navy", {"w": [door(0, 2.0)], "e": null, "s": [gap(-3.2, 2.6)], "n": [gap(-3.2, 2.6)]}, 0.12))
	tint = GlassPane.GREY
	for s: float in [-1.0, 1.0]:
		pane(at(-3.2, PLATFORM + 1.6, 2.14 * s), Vector3(2.6, 1.2, 0.03))
	tint = GlassPane.CLEAR
	table(-5.2, PLATFORM, -1.6, 1.5, 0, 0.7)
	for x in [-39.6, -28.4]:
		bench(x, PLATFORM, 0, 90)
	_vending(-32.0, PLATFORM, 2.6, 0)
	planter(-17, PLATFORM, 0, 6.0, 0, "leaf", 0.5)
	for s: float in [-1.0, 1.0]:
		bench(-70.0, PLATFORM, 18.4 * s, 180 if s > 0.0 else 0, 2.6)
		bench(-26.0, PLATFORM, 18.4 * s, 180 if s > 0.0 else 0, 2.6)
		_vending(-65.0 if s > 0.0 else -74.4, PLATFORM, 18.4 * s, 180 if s > 0.0 else 0)
		pallet(-84.0, PLATFORM, 16.6 * s, 80, 1.3)
		crates(-17.0, PLATFORM, 17.2 * s, 5)
		vehicle("pallet_truck", Vector3(-5.6, PLATFORM, 16.4 * s), 70.0, "yellow")
	for x in [-76.0, -58.0]:
		strip_light(x, VAULT, 13.2, true)
		strip_light(x + 9.0, VAULT, -13.2, true)
	for x in [-82.0, -50.0]:
		lamp(x, VAULT, 0, 5.0, 0.3)
	for x in [-34.0, -13.0]:
		strip_light(x, CONCOURSE - 0.3, 0 if x < -20.0 else 6.0, true)
		strip_light(x + 5.0, CONCOURSE - 0.3, 14.0, true)
		strip_light(x + 5.0, CONCOURSE - 0.3, -14.0, true)

	# Behind the north wall: the cable tunnel, which climbs to the way to the square.
	fill(-88.4, -32.5, PLATFORM - 0.4, PLATFORM, WIDE, 22.7, "cement")
	fill(-88.4, -22.4, PLATFORM - 0.4, VAULT, 22.7, 23.1, "pale")
	fill(-88.8, -88.4, PLATFORM - 0.4, VAULT, WIDE + 0.5, 23.1, "wall")
	fill(-88.4, -34.0, PLATFORM + 3.0, PLATFORM + 3.3, WIDE + 0.5, 22.7, "pale")
	flight(Vector3(-32.5, PLATFORM, 21.1), Vector3(-26.4, CONCOURSE, 21.1), 3.2, "steel", "steel", [])
	fill(-26.4, -22.4, CONCOURSE - 0.3, CONCOURSE, WIDE + 0.5, 22.7, "slate")
	for h: float in [2.0, 2.35]:
		pipe(Vector3(-88.4, PLATFORM + h, 22.45), Vector3(-34.2, PLATFORM + h, 22.45), 0.12, "red" if h > 2.1 else "yellow")
	lockers(-71.0, PLATFORM, 22.3, 2.6, 180, "steel", 1.9)
	crates(-62.6, PLATFORM, 21.8, 0, false)
	machine(-45.4, PLATFORM, 21.9, 2.4, 1.8, 1.2, 180, "green")
	drums(-86.6, PLATFORM, 20.8, 0, ["navy", "red"])
	for x in [-84.0, -75.5, -67.0, -58.5, -50.0, -41.5]:
		strip_light(x, PLATFORM + 3.0, 20.6, true)
	for x in [-79.0, -57.0, -50.4, -37.0]:
		detail(at(x, PLATFORM + 1.3, 22.62), Vector3(1.1, 1.6, 0.12), ["teal", "navy", "olive"][roundi(-x) % 3])
		detail(at(x + 0.3, PLATFORM + 1.7, 22.54), Vector3(0.24, 0.24, 0.05), "yellow")
	# Behind the south wall: the relay room.
	fill(-46.4, -19.6, PLATFORM - 0.4, PLATFORM, -27.4, -WIDE, "cement")
	fill(-46.4, -19.6, PLATFORM + 3.1, CONCOURSE, -27.4, -WIDE - 0.5, "pale")
	fill(-46.4, -19.6, PLATFORM - 0.4, PLATFORM + 3.1, -27.8, -27.4, "pale")
	for x in [-46.6, -19.4]:
		fill(x - 0.2, x + 0.2, PLATFORM - 0.4, PLATFORM + 3.1, -27.8, -WIDE - 0.5, "wall")
	partition_z(-33.0, -27.4, -WIDE - 0.5, PLATFORM, PLATFORM + 3.1, "yellow", [door(-25.6, 1.8)])
	for x in [-42.6, -37.6, -28.6]:
		lockers(x, PLATFORM, -24.2, 3.0, 0, "navy", 2.1, 0.7)
		for i in 5:
			detail(at(x - 1.0 + i * 0.5, PLATFORM + 1.6, -23.83), Vector3(0.12, 0.12, 0.03), ["lamp", "red", "green"][i % 3])
	machine(-24.2, PLATFORM, -26.6, 3.0, 1.6, 1.2, 0, "teal")
	table(-28.0, PLATFORM, -21.4, 2.0, 0)
	strip_light(-39.6, PLATFORM + 3.1, -22.4, true)
	strip_light(-26.4, PLATFORM + 3.1, -23.4, true)


## A box to sell papers from: sheet metal with a hatch and a wooden counter.
func _kiosk(x: float, y: float, z: float, yaw := 0.0, color := "green") -> void:
	var here := at(x, y, z, yaw)
	hollow(PARTITION, func() -> void:
		block(here * at(0, 0.5, 0.95), Vector3(3.0, 1.0, 0.1), color)
		block(here * at(0, 1.2, -0.95), Vector3(3.0, 2.4, 0.1), color)
		for s: float in [-1.0, 1.0]:
			block(here * at(s * 1.45, 1.2, 0), Vector3(0.1, 2.4, 1.8), color)
		overhead = true
		block(here * at(0, 2.46, 0.2), Vector3(3.5, 0.12, 2.8), "dark")
		overhead = false)
	block(here * at(0, 1.03, 1.05), Vector3(3.0, 0.06, 0.5), "plank")
	detail(here * at(0, 2.2, 1.0), Vector3(2.8, 0.36, 0.06), "black")
	for i in 4:
		detail(here * at(-1.05 + i * 0.7, 0.55, 1.02), Vector3(0.5, 0.6, 0.04), ["yellow", "sky", "red", "yellow"][i])


## A machine that sells drinks, its front lit up.
func _vending(x: float, y: float, z: float, yaw := 0.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(TIN, func() -> void: block(here * at(0, 0.95, 0), Vector3(1.1, 1.9, 0.8), "navy"))
	detail(here * at(-0.12, 1.15, 0.41), Vector3(0.7, 1.2, 0.04), "lamp")
	for i in 3:
		detail(here * at(-0.12, 0.8 + i * 0.36, 0.44), Vector3(0.62, 0.14, 0.03), ["red", "green", "orange"][i])
	detail(here * at(0.4, 1.1, 0.41), Vector3(0.16, 0.5, 0.04), "black")


# ------------------------------------------------------------------ the concourse

func _concourse() -> void:
	slab(-44, -22, -WIDE, WIDE, CONCOURSE, "tiles", 0.3, [WELL])
	slab(-22, 0, -WIDE, WIDE, CONCOURSE, "tiles", 0.3, [WELL])
	guard(WELL, CONCOURSE, "navy")
	# The end of it, with the stairs down to each platform.
	rail_z(-43.94, -WIDE, WIDE, CONCOURSE, "steel", [[0, 4.4], [17.7, 2.6], [-17.7, 2.6]])
	flight(Vector3(-50, PLATFORM, 0), Vector3(-44, CONCOURSE, 0), 4.0, "steel", "steel")
	flight(Vector3(-50, PLATFORM, 17.7), Vector3(-44, CONCOURSE, 17.7), 2.62, "steel", "steel", [1])
	flight(Vector3(-50, PLATFORM, -17.7), Vector3(-44, CONCOURSE, -17.7), 2.62, "steel", "steel", [-1])
	# Two moving stairs that have stopped, up to the hall.
	for s: float in [-1.0, 1.0]:
		flight(Vector3(-33.4, CONCOURSE, 2.35 * s), Vector3(-40, 0, 2.35 * s), 2.4, "dark", "steel")
	hollow(PARTITION, func() -> void: fill(-39.9, -36.4, CONCOURSE, -0.1, -0.98, 0.98, "steel"))
	for s: float in [-1.0, 1.0]:
		for x in [-38.0, -27.0, -7.0]:
			column(x, 5.9 * s, CONCOURSE, VAULT, 0.8, "pale")
		column(-31.0, 14.0 * s, CONCOURSE, VAULT, 0.8, "pale")
	# The two ways up to the street.
	for way: Array in [[NORTH_WAY, 1.0], [SOUTH_WAY, -1.0]]:
		var hole: Array = way[0]
		var s: float = way[1]
		var x: float = (hole[0] + hole[1]) * 0.5
		fill(x - 2, x + 2, CONCOURSE - 0.3, CONCOURSE, WIDE * s, 30.2 * s, "tiles")
		flight(Vector3(x, CONCOURSE, 30.2 * s), Vector3(x, 0, 37.0 * s), 4.0, "steel", "steel", [])
		fill(x + 2, x + 2.4, CONCOURSE - 0.3, VAULT, (WIDE + 0.5) * s, 37.3 * s, "wall")
		if s > 0.0:
			wall_z(x - 2.2, WIDE + 0.5, 37.3, CONCOURSE, VAULT, "wall", [door(21.1, 1.8, 2.4)], 0.4)
		else:
			fill(x - 2.4, x - 2, CONCOURSE - 0.3, VAULT, (WIDE + 0.5) * s, 37.3 * s, "wall")
		fill(x - 2, x + 2, CONCOURSE - 0.3, VAULT, 37.0 * s, 37.3 * s, "wall")
		guard(hole, 0, "red", ["z1" if s > 0.0 else "z0"])
		# A roof of glass over the top of the stairs.
		hollow(TIN, func() -> void:
			for px: float in [x - 2.2, x + 2.2]:
				for pz: float in [28.8, 36.6]:
					fill(px - 0.06, px + 0.06, 0, 2.9, pz * s - 0.06, pz * s + 0.06, "red")
				fill(px - 0.06, px + 0.06, 2.9, 3.02, 28.7 * s, 36.7 * s, "red"))
		tint = GlassPane.GREEN
		for i in 2:
			pane(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 3.05, (30.8 + i * 3.9) * s)), Vector3(4.6, 3.8, 0.04))
		tint = GlassPane.CLEAR
		detail(at(x, 3.3, 36.8 * s), Vector3(2.6, 0.5, 0.12), "navy")
		detail(at(x, 3.3, 36.88 * s), Vector3(1.6, 0.14, 0.03), "line")
		strip_light(x, VAULT, 24.6 * s, false)

	# The ticket office in the south, a café in the north, gates between the pillars.
	partition_x(-12.0, -24.0, -9.0, CONCOURSE, VAULT, "navy", [gap(-20.6, 4.0, 2.3, 1.0), gap(-15.6, 4.0, 2.3, 1.0), door(-11.0, 1.7)])
	partition_z(-24.0, -WIDE, -12.0, CONCOURSE, VAULT, "navy", [door(-15.8, 1.7)])
	partition_z(-9.0, -WIDE, -12.0, CONCOURSE, VAULT, "navy")
	for x in [-20.6, -15.6]:
		pane(at(x, CONCOURSE + 1.65, -12.0), Vector3(4.0, 1.3, 0.03))
		counter(x, CONCOURSE, -12.7, 3.8, 0, "wood", 0.95, 0.6)
	lockers(-14.0, CONCOURSE, -18.6, 4.0, 0, "steel", 1.9)
	table(-18.8, CONCOURSE, -16.0, 2.2, 0)
	partition_x(11.6, -17.0, -3.0, CONCOURSE, VAULT, "red", [door(-15.4, 1.8), gap(-11.6, 4.0, 2.4, 0.9), gap(-6.6, 4.4, 2.4, 0.9)])
	partition_z(-17.0, 11.6, 14.6, CONCOURSE, VAULT, "red")
	partition_z(-3.0, 11.6, WIDE, CONCOURSE, VAULT, "red", [door(17.0, 1.8)])
	pane(at(-11.6, CONCOURSE + 1.65, 11.6), Vector3(4.0, 1.5, 0.03))
	pane(at(-6.6, CONCOURSE + 1.65, 11.6), Vector3(4.4, 1.5, 0.03))
	counter(-9.0, CONCOURSE, 16.4, 6.0, 0, "wood", 1.05)
	for x in [-12.6, -8.4, -5.0]:
		table(x, CONCOURSE, 13.8, 1.2, 0, 0.8)
	for z: float in [-15.4, -11.6, -8.6, 8.6, 11.4, 14.6]:
		hollow(TIN, func() -> void: fill(-30.4, -28.8, CONCOURSE, CONCOURSE + 1.05, z - 0.18, z + 0.18, "dark"))
		detail(at(-29.6, CONCOURSE + 1.07, z), Vector3(1.2, 0.03, 0.2), "yellow")
	hollow(TIN, func() -> void:
		for z: float in [-6.9, 6.9]:
			fill(-29.7, -29.5, CONCOURSE, CONCOURSE + 1.1, z - 1.5, z + 1.5, "steel"))
	_kiosk(-36.0, CONCOURSE, 9.4, 180, "green")
	_vending(-41.6, CONCOURSE, 9.6, 90)
	_vending(-41.6, CONCOURSE, -8.4, 90)
	bench(-36.4, CONCOURSE, -9.6, 0, 3.0)
	lockers(-36.0, CONCOURSE, -13.6, 4.6, 0, "yellow", 1.9, 0.9)
	planter(-12.4, CONCOURSE, 8.6, 3.0, 90, "leaf", 0.5)
	bench(-5.6, CONCOURSE, -7.0, 180, 2.6)
	once(func() -> void:
		hollow(PARTITION, func() -> void:
			storey(-4.0, 4.0, -2.4, 2.4, CONCOURSE, 3.1, "dark", {"w": [], "e": [], "s": [door(-2.4, 1.7)], "n": [door(2.4, 1.7)]}, 0.14)))
	tint = GlassPane.AMBER
	pane(at(-4.05, CONCOURSE + 1.5, 0, 90), Vector3(3.6, 1.4, 0.04))
	tint = GlassPane.CLEAR
	counter(-1.6, CONCOURSE, 1.7, 3.6, 0, "wood", 0.95, 0.6)
	for x in [-36.0, -6.6]:
		strip_light(x, VAULT, 8.4, true)
		strip_light(x - 6.0, VAULT, -8.4, true)
	for x in [-41.0, -15.0, -10.0]:
		strip_light(x, VAULT, 15.0, true)
		strip_light(x - 5.0, VAULT, -15.4, true)


# ------------------------------------------------------------------ trains and trams

## A train or a tram that stands along X from `x0` to `x1` with its middle at `z` and
## its floor at `y`: sheet metal and windows on both sides, open doors at each of
## `doors`, windows at each of `windows` ([middle, width]), and walls across it at
## each of `walls` ([x, on which side the way through is]).
func _train(x0: float, x1: float, z: float, y: float, half: float, doors: Array, windows: Array, walls: Array, color: String, band: String) -> void:
	var middle := (x0 + x1) * 0.5
	var openings := []
	for d: float in doors:
		openings.append(door(d, 1.9, 2.2))
	for w: Array in windows:
		openings.append(gap(w[0], w[1], 2.15, 0.95))
	hollow(SHED, func() -> void: fill(x0, x1, y - 0.3, y, z - half, z + half, "dark"))
	for s: float in [-1.0, 1.0]:
		hollow(0.006, func() -> void: wall_x(z + s * (half - 0.06), x0, x1, y, y + 2.6, color, openings, 0.12))
		detail(at(middle, y + 2.42, z + s * half), Vector3(x1 - x0, 0.14, 0.03), band)
		var last := x0
		for d: float in doors + [x1 + 0.95]:
			detail(at((last + d - 0.95) * 0.5, y + 0.55, z + s * half), Vector3(d - 0.95 - last, 0.3, 0.03), band)
			last = d + 0.95
		for w: Array in windows:
			pane(at(w[0], y + 1.55, z + s * (half - 0.06)), Vector3(w[1], 1.2, 0.03))
			fill(w[0] - w[1] * 0.5, w[0] + w[1] * 0.5, y, y + 0.4, z + s * (half - 0.12), z + s * (half - 0.56), "plank")
	for w: Array in walls:
		hollow(0.006, func() -> void: wall_z(w[0], z - half + 0.12, z + half - 0.12, y, y + 2.6, color, [door(z + w[1] * (half - 1.15), 1.8, 2.2)], 0.1))
	overhead = true
	hollow(0.006, func() -> void: fill(x0, x1, y + 2.6, y + 2.76, z - half, z + half, "dark"))
	overhead = false


func _trains() -> void:
	# On the north track, from the end of the platform to under the concourse.
	var doors := []
	var windows := []
	for i in 3:
		var from := -70.8 + i * 17.6
		doors.append_array([from + 4.4, from + 13.2])
		windows.append_array([[from + 1.9, 2.0], [from + 8.8, 5.4], [from + 15.7, 2.0]])
	_train(-70.8, -18, LINE, PLATFORM, 2.3, doors, windows, [[-53.2, 1.0], [-35.6, -1.0]], "red", "yellow")
	_ends_of_train(-70.8, -18, LINE, "red")
	# On the south one, half out in the cutting.
	doors = []
	windows = []
	for i in 2:
		var from := -104.0 + i * 17.6
		doors.append_array([from + 4.4, from + 13.2])
		windows.append_array([[from + 1.9, 2.0], [from + 8.8, 5.4], [from + 15.7, 2.0]])
	_train(-104, -68.8, -LINE, PLATFORM, 2.3, doors, windows, [[-86.4, 1.0]], "navy", "yellow")
	_ends_of_train(-104, -68.8, -LINE, "navy")
	for x in [-66.4, -57.6, -48.8, -40.0, -31.2, -22.4]:
		hollow(TIN, func() -> void: fill(x - 1.6, x + 1.6, BED, PLATFORM - 0.3, LINE - 1.1, LINE + 1.1, "black"))
	for x in [-99.6, -90.8, -82.0, -73.2]:
		hollow(TIN, func() -> void: fill(x - 1.6, x + 1.6, BED, PLATFORM - 0.3, -LINE - 1.1, -LINE + 1.1, "black"))
	for x in [-62.0, -44.4, -26.8]:
		lamp(x, PLATFORM + 2.6, LINE, 7.0, 0.3)
	for x in [-95.2, -77.6]:
		lamp(x, PLATFORM + 2.6, -LINE, 7.0, 0.3)

	# A tram in the street at either side of the station.
	_train(-46, -26, 53.0, ROAD + 0.35, 1.35, [-42.6, -36.0, -29.4], [[-39.3, 3.2], [-32.7, 3.2]], [], "yellow", "black")
	_train(-52, -32, -53.0, ROAD + 0.35, 1.35, [-48.6, -42.0, -35.4], [[-45.3, 3.2], [-38.7, 3.2]], [], "green", "black")
	for tram: Array in [[-46.0, 53.0, "yellow"], [-26.0, 53.0, "yellow"], [-52.0, -53.0, "green"], [-32.0, -53.0, "green"]]:
		var x: float = tram[0]
		hollow(SHED, func() -> void: fill(x - 0.06, x + 0.06, ROAD + 0.35, 1.2, tram[1] - 1.23, tram[1] + 1.23, tram[2]))
		pane(at(x, 1.78, tram[1], 90), Vector3(2.4, 1.16, 0.04))
		detail(at(x, 0.62, tram[1] + 0.8), Vector3(0.2, 0.18, 0.3), "lamp")
		detail(at(x, 0.62, tram[1] - 0.8), Vector3(0.2, 0.18, 0.3), "lamp")
	for tram: Array in [[-36.0, 53.0], [-42.0, -53.0]]:
		for off: float in [-6.4, 6.4]:
			hollow(TIN, func() -> void: fill(tram[0] + off - 1.3, tram[0] + off + 1.3, ROAD, ROAD + 0.1, tram[1] - 1.0, tram[1] + 1.0, "black"))
		lamp(tram[0], ROAD + 2.95, tram[1], 12.0, 0.2)


func _ends_of_train(x0: float, x1: float, z: float, color: String) -> void:
	for end: Array in [[x0, 1.0, -90.0], [x1, -1.0, 90.0]]:
		hollow(0.006, func() -> void: fill(end[0], end[0] + end[1] * 0.12, PLATFORM, PLATFORM + 2.6, z - 2.18, z + 2.18, color))
		vehicle("train_front", Vector3(end[0], PLATFORM, z), end[2], color)


# ------------------------------------------------------------------ the hall

func _hall() -> void:
	_street(-60, 0, -25, 25, 0, "tiles", [ESCALATORS, WELL], 12.5)
	guard(ESCALATORS, 0, "navy", ["x0"])
	guard(WELL, 0, "navy")
	# The front: five doors, and a wall of glass over them.
	wall_z(-59.75, -25, 25, 0, 4.7, "pale", row(-16, 16, 5, door(0, 3.4, 3.2)), 0.5, "red")
	hollow(SHED, func() -> void:
		fill(-59.9, -59.6, 4.7, 5.0, -25, 25, "steel")
		fill(-59.9, -59.6, 9.7, 10.1, -25, 25, "steel")
		fill(-59.9, -59.6, 13.6, 14.0, -15, 15, "steel")
		for i in 11:
			var z := -25.0 + i * 5.0
			var top := _roof_at(z)
			fill(-59.9, -59.6, 5.0, top - 0.1, clampf(z, -24.85, 24.85) - 0.15, clampf(z, -24.85, 24.85) + 0.15, "steel")
		for s: float in [-1.0, 1.0]:
			extrude(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-59.75, 0, 0)), [Vector2(25 * s, 10.1), Vector2(15 * s, 10.1), Vector2(15 * s, 13.6)], 0.16, "steel")
			extrude(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-59.75, 0, 0)), [Vector2(14 * s, 14.0), Vector2(5 * s, 14.0), Vector2(5 * s, 15.9)], 0.16, "steel"))
	for i in 10:
		pane(at(-59.75, 7.35, -22.5 + i * 5.0, 90), Vector3(4.7, 4.7, 0.05))
	tint = GlassPane.AMBER
	for i in 6:
		pane(at(-59.75, 11.85, -12.5 + i * 5.0, 90), Vector3(4.7, 3.5, 0.05))
	for i in 2:
		pane(at(-59.75, 14.95, -2.5 + i * 5.0, 90), Vector3(4.7, 1.9, 0.05))
	tint = GlassPane.CLEAR

	# Its long sides.
	wall_x(24.75, -59.5, 0, 0, 5.0, "pale", [door(-52.6, 1.9), win(-46.0, 3.0, 3.0, 1.0), win(-37.0, 3.0, 3.0, 1.0), door(-28.0, 3.4, 3.0), win(-20.6, 3.0, 3.0, 1.0), door(-14.4, 1.9), [-1.0, 2.0, 3.0]], 0.5, "red")
	wall_x(-24.75, -59.5, 0, 0, 5.0, "pale", [door(-57.0, 1.9), win(-48.0, 3.0, 3.0, 1.0), door(-38.4, 1.9), win(-31.0, 3.0, 3.0, 1.0), win(-24.0, 3.0, 3.0, 1.0), door(-16.6, 1.9), [-1.0, 2.0, 3.0]], 0.5, "red")
	wall_x(24.75, -59.5, 0, 5.0, EAVES, "pale", [door(-57.5, 2.2, 2.4)] + row(-50, -4, 7, win(0, 3.2, 4.2, 1.0)), 0.5)
	wall_x(-24.75, -59.5, 0, 5.0, EAVES, "pale", [door(-50, 2.4, 2.4)] + row(-42, -4, 6, win(0, 3.2, 4.2, 1.0)) + [win(-56.4, 2.4, 4.2, 1.0)], 0.5)

	# The gallery all round, and the bridge under the clock.
	for s: float in [-1.0, 1.0]:
		slab(-59.5, -30, minf(17 * s, 24.5 * s), maxf(17 * s, 24.5 * s), GALLERY, "tiles", 0.3)
		slab(-30, 0, minf(17 * s, 24.5 * s), maxf(17 * s, 24.5 * s), GALLERY, "tiles", 0.3)
		for x in [-54.0, -42.0, -30.0, -18.0, -6.0]:
			column(x, 17.0 * s, 0, _roof_at(17.0) - 0.2, 0.46, "red")
			detail(at(x, 0.3, 17.0 * s), Vector3(0.9, 0.6, 0.9), "dark")
			detail(at(x, 4.4, 17.0 * s), Vector3(0.8, 0.4, 0.8), "dark")
	slab(-59.5, -55, -17, 17, GALLERY, "tiles", 0.3)
	rail_z(-55.06, -17, 17, GALLERY, "plank")
	rail_x(17.06, -55, -2.5, GALLERY, "plank", [[-50.0, 2.6]])
	rail_x(-17.06, -55, -2.5, GALLERY, "plank", [[-24.0, 2.6]])
	hollow(SHED, func() -> void: slab(-2.5, 0, -17, 17, GALLERY, "steel", 0.3))
	rail_z(-2.44, -17.06, 17.06, GALLERY, "plank")
	flight(Vector3(-40.2, 0, 15.5), Vector3(-48.7, GALLERY, 15.5), 2.4, "steel", "plank")
	flight(Vector3(-14.2, 0, -15.5), Vector3(-22.7, GALLERY, -15.5), 2.4, "steel", "plank")
	for l: Array in [[-51.3, 1.0], [-25.3, -1.0]]:
		var s: float = l[1]
		fill(l[0], l[0] + 2.6, 4.8, GALLERY, 14.18 * s, 17.0 * s, "steel")
		rail_x(14.24 * s, l[0], l[0] + 2.6, GALLERY, "plank")
		rail_z(l[0] + 0.06, minf(14.3 * s, 17.0 * s), maxf(14.3 * s, 17.0 * s), GALLERY, "plank")
		post(l[0] + 0.3, 0, 14.5 * s, 4.8, 0.2, "steel")

	once(_clock)
	# What stands in the hall.
	_kiosk(-49.6, 0, 7.2, 200, "green")
	stall(-49.0, 0, -8.4, 20, "red", 2.6)
	_board(-44.0, 7.6)
	for z in [-9.4, 9.4]:
		bench(-34.0, 0, z, 0, 3.0)
		bench(-34.0, 0, z - 0.9, 180, 3.0)
		planter(-28.6, 0, z, 3.0, 90, "leaf", 0.6)
	_trolley(-54.4, 0, 1.6, 20)
	_trolley(-44.0, 0, 11.8, 100)
	_trolley(-26.8, 0, -10.6, 60)
	_trolley(-7.4, 0, 11.0, 10)
	counter(-15.4, 0, 10.6, 4.6, 0, "navy", 1.1, 1.0)
	lockers(-15.4, 0, 12.6, 4.6, 0, "navy", 2.0, 0.6)
	crates(-19.0, 0, -9.2, 25)
	bench(-10.6, 0, -9.4, 180, 3.0)
	bench(-10.6, 0, -8.5, 0, 3.0)
	_vending(-52.6, 0, -13.2, 90)
	once(func() -> void:
		# The desk that knows when the next one leaves.
		for i in 8:
			if i % 4 == 1:
				continue
			var turn := TAU * i / 8.0
			hollow(BOARD, func() -> void: block(Transform3D(Basis(Vector3.UP, turn), Vector3(sin(turn), 0, cos(turn)) * 3.2 + Vector3(0, 0.55, 0)), Vector3(2.74, 1.1, 0.6), "wood"))
			detail(Transform3D(Basis(Vector3.UP, turn), Vector3(sin(turn), 0, cos(turn)) * 3.2 + Vector3(0, 1.12, 0)), Vector3(2.84, 0.06, 0.76), "timber"))
	for x in [-46.0, -28.0, -10.0]:
		var z := 7.0 if x < -40.0 or x > -20.0 else -7.0
		detail(at(x, 9.6, z), Vector3(0.9, 0.5, 0.9), "lamp")
		detail(at(x, 9.95, z), Vector3(1.2, 0.2, 1.2), "dark")
		detail(at(x, 12.4, z), Vector3(0.06, 4.8, 0.06), "black")


## How high the roof of the hall is at a distance from its middle.
func _roof_at(z: float) -> float:
	var off := absf(z)
	if off > 14.0:
		return lerpf(SHOULDER, EAVES, (off - 14.0) / 11.0)
	return lerpf(RIDGE, SHOULDER, maxf(off - 5.0, 0.0) / 9.0)


func _clock() -> void:
	var y := 8.6
	overhead = true
	hollow(TIN, func() -> void:
		fill(-1.1, 1.1, y - 1.1, y + 1.1, -1.1, 1.1, "dark")
		fill(-1.25, 1.25, y + 1.1, y + 1.3, -1.25, 1.25, "yellow")
		fill(-0.5, 0.5, y - 1.5, y - 1.1, -0.5, 0.5, "yellow")
		fill(-0.08, 0.08, y + 1.3, RIDGE, -0.08, 0.08, "dark"))
	overhead = false
	for i in 4:
		var face := Transform3D(Basis(Vector3.UP, TAU * i / 4.0), Vector3(0, y, 0)) * at(0, 0, 1.12)
		for k in 6:
			detail(face * Transform3D(Basis(Vector3.BACK, PI * k / 6.0), Vector3.ZERO), Vector3(1.8, 0.5, 0.03), "lamp")
		for k in 12:
			detail(face * Transform3D(Basis(Vector3.BACK, TAU * k / 12.0), Vector3.ZERO) * at(0, 0.76, 0.025), Vector3(0.05, 0.14, 0.02), "black")
		detail(face * Transform3D(Basis(Vector3.BACK, -2.6), Vector3.ZERO) * at(0, 0.24, 0.04), Vector3(0.09, 0.5, 0.02), "black")
		detail(face * Transform3D(Basis(Vector3.BACK, 2.1), Vector3.ZERO) * at(0, 0.34, 0.05), Vector3(0.06, 0.74, 0.02), "black")


## A board with the departures on it, hung across the hall.
func _board(x: float, y: float) -> void:
	overhead = true
	hollow(TIN, func() -> void: fill(x - 0.15, x + 0.15, y - 1.2, y + 1.2, -5.0, 5.0, "black"))
	overhead = false
	for s: float in [-1.0, 1.0]:
		for i in 7:
			for part: Array in [[-3.6, 1.6], [-1.0, 2.6], [2.4, 1.0], [4.1, 0.6]]:
				var short := 0.7 + 0.3 * absf(sin(i * 5.1 + float(part[0])))
				detail(at(x + s * 0.16, y + 0.86 - i * 0.29, part[0] * s), Vector3(0.02, 0.12, float(part[1]) * short), "lamp" if part[0] < 2.0 else "yellow")
		detail(at(x, (y + 1.2 + RIDGE) * 0.5, 4.0 * s), Vector3(0.06, RIDGE - y - 1.2, 0.06), "black")


## A trolley with suitcases on it.
func _trolley(x: float, y: float, z: float, yaw := 0.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(TIN, func() -> void:
		block(here * at(0, 0.3, 0), Vector3(0.9, 0.12, 1.7), "steel")
		block(here * at(0, 0.68, -0.8), Vector3(0.9, 0.9, 0.06), "steel"))
	hollow(0.004, func() -> void:
		block(here * at(0, 0.6, -0.2), Vector3(0.78, 0.5, 0.9), "navy")
		block(here * at(0.04, 1.02, -0.24), Vector3(0.7, 0.34, 0.74), "red")
		block(here * at(0, 0.52, 0.5), Vector3(0.66, 0.34, 0.4), "olive"))
	for sx: float in [-0.36, 0.36]:
		for sz: float in [-0.6, 0.6]:
			detail(here * at(sx, 0.12, sz), Vector3(0.08, 0.24, 0.24), "black")


func _hall_roof() -> void:
	overhead = true
	for s: float in [-1.0, 1.0]:
		# Sheet metal up to the shoulder, glass from there to the ridge.
		var low := Vector3(-30.3, EAVES - 0.25, 25.7 * s)
		var shoulder := Vector3(-30.3, SHOULDER, 14.0 * s)
		var ridge := Vector3(-30.3, RIDGE, 5.0 * s)
		_sheet(low, shoulder, 60.6, 0.14, "dark")
		fill(-60.6, 0, EAVES - 0.1, EAVES + 0.2, 25.0 * s, 25.6 * s, "steel")
		var way := (ridge - shoulder).normalized()
		var steep := shoulder.distance_to(ridge)
		var turn := Basis(Vector3.RIGHT, way, Vector3.RIGHT.cross(way))
		for i in 10:
			var x := -57.0 + i * 6.0
			pane(Transform3D(turn, shoulder + way * steep * 0.5 + Vector3(x + 30.3, 0.02, 0)), Vector3(5.8, steep - 0.1, 0.05))
			hollow(TIN, func() -> void: strut(Vector3(x - 3.0, SHOULDER - 0.16, 14.0 * s), Vector3(x - 3.0, RIDGE - 0.16, 5.0 * s), 0.2, "red"))
		hollow(TIN, func() -> void: _sheet(shoulder.lerp(ridge, 0.49) - Vector3.UP * 0.06, shoulder.lerp(ridge, 0.51) - Vector3.UP * 0.06, 60.6, 0.1, "dark"))
		# The great arches it hangs on.
		for x in [-54.0, -42.0, -30.0, -18.0, -6.0]:
			hollow(TIN, func() -> void:
				strut(Vector3(x, EAVES - 0.7, 24.5 * s), Vector3(x, SHOULDER - 0.5, 14.0 * s), 0.36, "red")
				strut(Vector3(x, SHOULDER - 0.5, 14.0 * s), Vector3(x, RIDGE - 0.6, 5.0 * s), 0.36, "red"))
		fill(-60.3, 0, SHOULDER - 0.28, SHOULDER + 0.06, 13.8 * s, 14.2 * s, "steel")
	hollow(TIN, func() -> void:
		for x in [-54.0, -42.0, -30.0, -18.0, -6.0]:
			fill(x - 0.18, x + 0.18, RIDGE - 0.8, RIDGE - 0.4, -5.1, 5.1, "red")
			fill(x - 0.08, x + 0.08, SHOULDER - 0.5, SHOULDER - 0.34, -14.0, 14.0, "dark"))
	fill(-60.6, 0, RIDGE - 0.06, RIDGE + 0.12, -5.2, 5.2, "dark")
	fill(-58, 0, RIDGE + 0.12, RIDGE + 1.1, -2.0, 2.0, "steel")
	overhead = false


## A sheet `long` metres along X that slopes from one line to another.
func _sheet(from: Vector3, to: Vector3, long: float, thick: float, color: String) -> void:
	var way := (to - from).normalized()
	hollow(SHED, func() -> void: block(Transform3D(Basis(Vector3.RIGHT, way.cross(Vector3.RIGHT), way), (from + to) * 0.5), Vector3(long, thick, from.distance_to(to)), color))


## What is under the gallery and on it.
func _hall_rooms() -> void:
	# North: a bookshop, a café, the way out to the taxis, luggage, flowers.
	partition_x(18.4, -59.5, -30.4, 0, 4.7, "navy", [door(-57.0, 1.9, 2.6), gap(-52.0, 4.0, 3.0, 0.8), gap(-44.4, 4.4, 3.0, 0.8), door(-39.6, 1.9, 2.6), gap(-35.0, 4.4, 3.0, 0.8)])
	partition_x(18.4, -25.6, -2.0, 0, 4.7, "navy", [gap(-21.6, 4.4, 3.0, 0.8), door(-17.2, 1.9, 2.6), gap(-12.4, 4.0, 3.0, 0.8), door(-7.8, 1.9, 2.6), gap(-4.6, 2.4, 3.0, 0.8)])
	for w: Array in [[-52.0, 4.0], [-44.4, 4.4], [-35.0, 4.4], [-21.6, 4.4], [-12.4, 4.0], [-4.6, 2.4]]:
		pane(at(w[0], 1.9, 18.4), Vector3(w[1], 2.2, 0.03))
	partition_z(-48.2, 18.4, 24.5, 0, 4.7, "sky", [door(22.6, 1.8, 2.6)])
	partition_z(-30.4, 18.4, 24.5, 0, 4.7, "sky")
	partition_z(-25.6, 18.4, 24.5, 0, 4.7, "sky")
	partition_z(-10.0, 18.4, 24.5, 0, 4.7, "sky", [door(22.6, 1.8, 2.6)])
	partition_z(-2.0, 18.4, 24.5, 0, 4.7, "sky")
	rack(-54.6, 0, 20.6, 3.0, 90, 2.2, 0.7, "navy", 3)
	rack(-50.4, 0, 20.8, 3.0, 90, 2.2, 0.7, "navy", 3)
	counter(-41.0, 0, 22.0, 4.6, 0, "wood", 1.1)
	for x in [-45.0, -35.4, -32.6]:
		table(x, 0, 20.6, 1.4, 90, 0.8)
	hollow(BOARD, func() -> void: fill(-20.6, -17.6, 0, 1.3, 22.0, 23.0, "wood"))
	crates(-23.4, 0, 20.8, 0)
	counter(-13.0, 0, 20.6, 2.6, 90, "wood")
	planter(-6.0, 0, 22.4, 3.6, 0, "leaf", 0.7)
	planter(-4.0, 0, 20.4, 1.8, 90, "hedge", 0.6)
	# South: tickets, the waiting room, left luggage.
	partition_x(-21.4, -54.4, -41.4, 0, 4.7, "green", [gap(-51.4, 4.0, 2.4, 1.05), gap(-46.0, 4.0, 2.4, 1.05)])
	partition_z(-54.4, -24.5, -21.4, 0, 4.7, "green")
	partition_z(-41.4, -24.5, -21.4, 0, 4.7, "green", [door(-23.0, 1.7)])
	for x in [-51.4, -46.0]:
		pane(at(x, 1.75, -21.4), Vector3(4.0, 1.35, 0.03))
		counter(x, 0, -21.0, 4.0, 0, "wood", 1.05, 0.5)
	partition_z(-35.8, -24.5, -18.4, 0, 4.7, "green", [door(-20.2, 1.8, 2.6)])
	partition_x(-18.4, -35.8, -12.4, 0, 4.7, "green", [gap(-31.4, 4.4, 3.0, 0.8), door(-27.0, 1.9, 2.6), gap(-22.4, 4.4, 3.0, 0.8), door(-15.0, 1.9, 2.6)])
	pane(at(-31.4, 1.9, -18.4), Vector3(4.4, 2.2, 0.03))
	pane(at(-22.4, 1.9, -18.4), Vector3(4.4, 2.2, 0.03))
	partition_z(-12.4, -24.5, -18.4, 0, 4.7, "green", [door(-22.6, 1.8, 2.6)])
	for x in [-32.4, -21.4]:
		bench(x, 0, -21.6, 0, 3.4)
		bench(x, 0, -22.4, 180, 3.4)
	machine(-26.8, 0, -22.4, 1.4, 1.8, 0.9, 0, "dark")
	for z in [-19.4, -22.0]:
		lockers(-7.0, 0, z, 6.0, 0, "yellow", 2.0, 0.7)
	partition_z(-2.0, -24.5, -21.0, 0, 4.7, "green")
	for x in [-54.0, -40.0, -18.0, -7.0]:
		strip_light(x, 4.7, 21.4, true)
		strip_light(x + 5.0, 4.7, -20.0, true)
	# Upstairs: tables along the north side, offices in the south-east of it.
	for x in [-45.0, -33.0, -21.0, -9.0]:
		table(x, GALLERY, 20.4, 1.6, 0, 0.9)
		bench(x, GALLERY, 21.8, 180, 1.8)
	counter(-27.0, GALLERY, 22.6, 5.0, 0, "wood", 1.05)
	_vending(-37.8, GALLERY, 23.6, 180)
	for x in [-52.0, -39.0, -14.0]:
		planter(x, GALLERY, 18.4, 3.0, 0, "leaf", 0.5)
	partition_x(-20.0, -25.4, -6.0, GALLERY, 8.3, "navy", [door(-23.6, 1.8), gap(-18.4, 5.0, 2.2, 1.0), door(-13.4, 1.8), gap(-9.4, 3.4, 2.2, 1.0)])
	pane(at(-18.4, GALLERY + 1.6, -20.0), Vector3(5.0, 1.2, 0.03))
	pane(at(-9.4, GALLERY + 1.6, -20.0), Vector3(3.4, 1.2, 0.03))
	partition_z(-25.4, -24.5, -20.0, GALLERY, 8.3, "navy")
	partition_z(-6.0, -24.5, -20.0, GALLERY, 8.3, "navy", [door(-22.4, 1.8)])
	partition_z(-15.6, -24.5, -20.0, GALLERY, 8.3, "navy", [door(-22.8, 1.8)])
	lid(-25.4, -6.0, -24.5, -20.0, 8.3, "dark", 0.12, 0.0)
	table(-20.0, GALLERY, -22.4, 2.0)
	lockers(-9.8, GALLERY, -20.6, 2.4, 0, "steel", 1.8)
	rack(-39.0, GALLERY, -21.6, 4.6, 0, 2.2, 0.8, "yellow", 2)
	crates(-45.0, GALLERY, -20.4, 0)
	crates(-57.8, GALLERY, 8.4, 90, false)
	bench(-58.6, GALLERY, 0, 90, 3.0)
	crates(-57.6, GALLERY, -9.0, 90, false)


# ------------------------------------------------------------------ round the hall

func _forecourts() -> void:
	# A roof along the front, and cabs waiting under it.
	hollow(TIN, func() -> void:
		for z in [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0]:
			fill(-67.4, -67.1, 0, 4.4, z - 0.15, z + 0.15, "red")
			fill(-67.8, -60.0, 4.4, 4.62, z - 0.1, z + 0.1, "red"))
	overhead = true
	hollow(TIN, func() -> void:
		fill(-68.0, -67.6, 4.3, 4.75, -21, 21, "dark")
		fill(-60.4, -60.0, 4.5, 4.75, -21, 21, "dark"))
	overhead = false
	tint = GlassPane.GREY
	for i in 5:
		pane(Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(-64.0, 4.68, -16.0 + i * 8.0)), Vector3(7.8, 7.0, 0.04))
	tint = GlassPane.CLEAR
	detail(at(-68.02, 5.2, 0), Vector3(0.1, 0.8, 11.0), "navy")
	for i in 8:
		detail(at(-68.09, 5.2, -4.2 + i * 1.2), Vector3(0.04, 0.44, 0.7 if i % 3 else 0.4), "lamp")
	for z in [-16.0, -1.0, 13.0]:
		vehicle("car", Vector3(-74.2, ROAD, z), 180.0 if z < 0.0 else 176.0, "yellow")
	vehicle("bus", Vector3(-81.8, ROAD, 17), 0.0, "red")
	for z in [-8.0, 8.0]:
		planter(-68.6, 0, z, 3.6, 90)
	dragon(-70.6, 0, 22.6, 10)
	dragon(-70.6, 0, -22.6, -10)
	for z in [-34.0, 34.0]:
		tree(-66.0, 0, z, 8.0, 5.0)
		street_lamp(-70.8, 0, z, -90)
	# The bookstall at the corner and what stands along the pavement by the cutting.
	_kiosk(-88.0, 0, 12.6, -90, "green")
	bench(-88.6, 0, -9.0, 90, 2.4)
	planter(-87.6, 0, 27.0, 4.0, 90)
	planter(-87.6, 0, -30.0, 4.0, 90)
	crates(-88.8, 0, -15.6, 80)
	sign_post(-85.0, 0, 6.0, 90, "navy")
	sign_post(-85.0, 0, -20.0, 90, "yellow")

	# North of the hall: the taxi rank, bicycles, trees.
	for p: Array in [[-50.0, 41.4, 88.0, "yellow"], [-43.4, 41.2, 90.0, "yellow"], [-10.0, 40.8, 92.0, "yellow"], [-36.0, 41.6, 94.0, "navy"]]:
		vehicle("car", Vector3(p[0], 0, p[1]), p[2], p[3])
	for x in [-52.0, -36.0, -10.0]:
		tree(x, 0, 32.6, 7.4, 4.8, x)
		planter(x + 3.6, 0, 32.6, 3.0)
	_bicycles(-46.0, 0, 28.6)
	_bicycles(-29.4, 0, 33.8)
	bench(-41.4, 0, 27.0, 0)
	street_lamp(-32.0, 0, 38.6, 0)
	street_lamp(-5.0, 0, 38.6, 0)
	stall(-13.6, 0, 29.4, 180, "yellow")
	# South of it: mail vans and the backs of things.
	van(-41.0, 0, -34.0, 96.0, "red")
	for x in [-56.0, -38.0]:
		skip(x, 0, -27.0, 0, "green")
	crates(-46.6, 0, -28.4, 15)
	pallet(-51.6, 0, -37.8, 25, 1.3)
	drums(-34.4, 0, -27.4, 10, ["navy", "yellow", "navy"])
	tree(-12.0, 0, -33.6, 7.6, 5.0)
	planter(-15.4, 0, -29.4, 3.4)
	container(-9.6, 0, -39.8, 88, "red")
	fill(-62.6, -57.4, 0, 1.1, -36.2, -35.8, "concrete")
	street_lamp(-24.0, 0, -40.8, 0)
	street_lamp(-52.0, 0, -42.0, 0)
	machine(-22.6, 0, -27.0, 2.6, 1.9, 1.4, 180, "green")
	# On the roads.
	vehicle("car", Vector3(-18.6, ROAD, 47.2), 84.0, "red")
	vehicle("van", Vector3(-98.0, ROAD, 47.6), 90.0, "navy")
	vehicle("lorry", Vector3(-124.0, ROAD, 52.4), 268.0, "green")
	vehicle("bus", Vector3(-15.0, ROAD, -47.6), 268.0, "sky")
	vehicle("van", Vector3(-100.0, ROAD, -47.4), 280.0, "yellow")
	vehicle("pickup", Vector3(-140.0, ROAD, -48.6), 60.0, "green")
	vehicle("van", Vector3(-74.6, ROAD, 94.0), 181.0, "green")
	vehicle("car", Vector3(-81.6, ROAD, 114.0), 176.0, "sky")
	vehicle("lorry", Vector3(-74.8, ROAD, -92.0), 180.0, "red")
	vehicle("estate", Vector3(-81.4, ROAD, -76.0), 0.0, "yellow")
	vehicle("car", Vector3(-4.6, ROAD, 70.0), 180.0, "navy")
	vehicle("car", Vector3(-4.6, ROAD, -84.0), 178.0, "yellow")


## A rack with bicycles in it, five metres along X.
func _bicycles(x: float, y: float, z: float) -> void:
	hollow(TIN, func() -> void:
		fill(x - 2.6, x + 2.6, y, y + 0.06, z - 0.5, z + 0.5, "steel")
		fill(x - 2.6, x + 2.6, y + 0.72, y + 0.8, z - 0.04, z + 0.04, "steel")
		for end: float in [-2.56, 0.0, 2.56]:
			fill(x + end - 0.04, x + end + 0.04, y, y + 0.8, z - 0.04, z + 0.04, "steel"))
	for i in 7:
		var here := at(x - 2.2 + i * 0.72, y + 0.06, z, 6.0 * sin(i * 2.0))
		var color: String = ["red", "sky", "yellow", "green", "black", "orange", "navy"][i]
		for end: float in [-0.52, 0.52]:
			for k in 3:
				detail(here * at(0, 0.34, end) * Transform3D(Basis(Vector3.RIGHT, PI * k / 3.0), Vector3.ZERO), Vector3(0.03, 0.66, 0.05), "black")
		detail(here * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.6, 0.1)), Vector3(0.04, 0.05, 0.7), color)
		detail(here * Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0, 0.56, -0.2)), Vector3(0.04, 0.05, 0.6), color)
		detail(here * at(0, 0.92, 0.42), Vector3(0.5, 0.04, 0.04), "black")
		detail(here * at(0, 0.88, -0.24), Vector3(0.12, 0.06, 0.24), "black")


## The way from the gallery to the arcades, all glass, and the one to the post office,
## a tin tube with a belt for parcels.
func _bridges() -> void:
	# Over the north street.
	hollow(SHED, func() -> void:
		slab(-59, -56, 25, 60, GALLERY, "steel", 0.3)
		for x in [-59.0, -56.0]:
			fill(x - 0.06, x + 0.06, GALLERY, GALLERY + 0.95, 25, 60, "red")
			fill(x - 0.06, x + 0.06, GALLERY + 2.4, GALLERY + 2.6, 25, 60, "red")
			for i in 8:
				fill(x - 0.07, x + 0.07, GALLERY + 0.95, GALLERY + 2.4, 25.0 + i * 4.95, 25.16 + i * 4.95, "red"))
	overhead = true
	hollow(SHED, func() -> void: fill(-59.3, -55.7, GALLERY + 2.6, GALLERY + 2.72, 25, 60, "dark"))
	overhead = false
	for x in [-59.0, -56.0]:
		for i in 7:
			pane(at(x, GALLERY + 1.67, 27.6 + i * 4.95, 90), Vector3(4.7, 1.4, 0.03))
	for z in [34.0, 42.6, 57.4]:
		for x in [-58.6, -56.4]:
			post(x, 0, z, 4.7, 0.36, "red")
	partition_x(37.0, -58.94, -56.06, GALLERY, GALLERY + 2.6, "dark", [door(-56.96, 1.7)])
	partition_x(48.0, -58.94, -56.06, GALLERY, GALLERY + 2.6, "dark", [door(-58.04, 1.7)])
	crate(-58.4, GALLERY, 31.0, 0.85, 0.95, 4)
	_vending(-56.6, GALLERY, 43.0, -90)
	for z in [30.0, 42.4, 54.0]:
		strip_light(-57.5, GALLERY + 2.6, z, false)

	# Over the south street.
	hollow(SHED, func() -> void:
		slab(-51.7, -48.3, -72, -25, GALLERY, "steel", 0.3)
		for x in [-51.7, -48.3]:
			wall_z(x, -72, -25, GALLERY, GALLERY + 2.7, "yellow", row(-66, -31, 6, gap(0, 3.4, 2.1, 1.0)), 0.12))
	overhead = true
	hollow(SHED, func() -> void: fill(-52.0, -48.0, GALLERY + 2.7, GALLERY + 2.82, -72, -25, "steel"))
	overhead = false
	for z in [-34.0, -43.4, -56.8, -66.0]:
		for x in [-51.3, -48.7]:
			post(x, 0, z, 4.7, 0.36, "dark")
	for part: Array in [[-70.0, -51.6], [-45.4, -29.0]]:
		_belt(-51.0, GALLERY, part[0], part[1])
	partition_x(-48.5, -51.64, -48.36, GALLERY, GALLERY + 2.7, "dark", [door(-49.3, 1.8)])
	for z in [-32.0, -50.4, -64.0]:
		strip_light(-49.4, GALLERY + 2.7, z, false)


## A conveyor belt a metre wide along Z, with parcels on it.
func _belt(x: float, y: float, z0: float, z1: float, high := 0.9) -> void:
	hollow(TIN, func() -> void:
		fill(x - 0.5, x + 0.5, y + high - 0.3, y + high, z0, z1, "dark")
		var n := maxi(roundi((z1 - z0) / 2.6), 1)
		for i in n + 1:
			var z := clampf(lerpf(z0, z1, float(i) / n), z0 + 0.1, z1 - 0.1)
			fill(x - 0.46, x + 0.46, y, y + high - 0.3, z - 0.08, z + 0.08, "yellow"))
	detail(at(x, y + high + 0.005, (z0 + z1) * 0.5), Vector3(0.8, 0.02, z1 - z0 - 0.1), "black")
	var from := z0 + 0.8
	var i := 0
	while from < z1 - 0.6:
		var pick := fposmod(sin(from * 12.9 + x) * 437.5, 1.0)
		hollow(0.01, func() -> void: block(at(x + (pick - 0.5) * 0.2, y + high + 0.14 + pick * 0.12, from, pick * 40.0), Vector3(0.5 + pick * 0.2, 0.28 + pick * 0.24, 0.42), ["wood", "plank", "wood"][i % 3]))
		from += 1.3 + pick * 2.2
		i += 1


# ------------------------------------------------------------------ Station Square

func _square() -> void:
	# The fountain: a ring of concrete, water in it, a column with a bowl on top.
	var c := Vector3(-32, 0, 84)
	for i in 12:
		var turn := TAU * i / 12.0
		block(Transform3D(Basis(Vector3.UP, turn), c + Vector3(sin(turn), 0, cos(turn)) * 6.0 + Vector3(0, 0.36, 0)), Vector3(3.36, 0.72, 0.6), "pale")
	lathe(at(c.x, 0, c.z), [Vector2(5.9, 0.0), Vector2(5.9, 0.1)], 12, "water")
	lathe(at(c.x, 0, c.z), [Vector2(1.5, 0.0), Vector2(1.1, 1.0), Vector2(0.7, 1.4)], 8, "concrete")
	lathe(at(c.x, 0, c.z), [Vector2(0.5, 1.4), Vector2(0.4, 2.6), Vector2(1.9, 3.1), Vector2(2.0, 3.3)], 8, "green")
	lathe(at(c.x, 0, c.z), [Vector2(0.35, 3.3), Vector2(0.24, 4.4), Vector2(0.6, 4.8), Vector2(0.1, 5.6)], 6, "yellow")
	# Rings of paler stone round it.
	for i in 24:
		var turn := TAU * i / 24.0
		detail(Transform3D(Basis(Vector3.UP, turn), c + Vector3(sin(turn), 0, cos(turn)) * 10.0), Vector3(2.6, 0.02, 0.4), "tiles")
	# Trees in rows, benches between them.
	for x in [-50.0, -14.0]:
		for z in [64.0, 74.0, 94.0, 103.0]:
			tree(x, 0, z, 8.4, 5.4, x + z)
			hollow(0.0, func() -> void: prop(Vector3(x, 0, z), 0.0, [[Vector3(0, 0.25, 0.9), Vector3(2.2, 0.5, 0.4), ""], [Vector3(0, 0.25, -0.9), Vector3(2.2, 0.5, 0.4), ""], [Vector3(0.9, 0.25, 0), Vector3(0.4, 0.5, 1.4), ""], [Vector3(-0.9, 0.25, 0), Vector3(0.4, 0.5, 1.4), ""]], "concrete"))
	for p: Array in [[-50.4, 69.0, 90], [-50.4, 98.6, 90], [-13.6, 69.0, -90], [-13.6, 98.6, -90], [-32, 73.4, 180], [-32, 95.6, 0]]:
		bench(p[0], 0, p[1], p[2], 2.6)
	# The market.
	for p: Array in [[-42.6, 70.4, 20, "red"], [-37.0, 67.4, 5, "yellow"], [-25.4, 68.0, -10, "green"], [-20.6, 73.0, -40, "red"], [-43.0, 97.2, 160, "sky"], [-23.0, 98.4, 200, "yellow"]]:
		stall(p[0], 0, p[1], p[2], p[3], 3.0)
	crates(-39.6, 0, 71.6, 40, false)
	crates(-19.4, 0, 78.6, 70)
	crates(-45.2, 0, 86.4, 10)
	pallet(-22.6, 0, 65.4, 15, 1.1)
	pallet(-40.6, 0, 101.0, 60, 1.2, "plank")
	vehicle("cart", Vector3(-18.6, 0, 90.4), 200.0, "wood")
	vehicle("van", Vector3(-46.4, 0, 79.4), 170.0, "sky")
	planter(-32.0, 0, 103.0, 6.0)
	planter(-26.0, 0, 60.8, 4.0)
	# The tram stop, and a round pillar for posters.
	shelter(-42.0, 0, 58.6, 180, 5.0)
	shelter(-31.0, 0, 58.6, 180, 5.0)
	shelter(-46.0, 0, -58.6, 0, 5.0)
	for p: Array in [[-49.0, 60.0], [-11.0, 84.0]]:
		hollow(TIN, func() -> void: lathe(at(p[0], 0, p[1]), [Vector2(0.62, 0.0), Vector2(0.62, 2.9)], 12, "navy"))
		overhead = true
		hollow(TIN, func() -> void: lathe(at(p[0], 0, p[1]), [Vector2(0.8, 2.9), Vector2(0.8, 3.05), Vector2(0.1, 3.7)], 12, "green"))
		overhead = false
		for i in 4:
			detail(at(p[0], 1.6, p[1], 15.0 + i * 90.0) * at(0, 0, 0.62), Vector3(0.6, 1.5, 0.04), ["yellow", "red", "orange", "sky"][i])
	for p: Array in [[-44.0, 77.0, 200], [-20.6, 84.0, 90], [-32.0, 100.4, 0], [-34.6, 62.6, 0]]:
		street_lamp(p[0], 0, p[1], p[2])


func _arcades() -> void:
	# The west side: shops behind pillars, and a floor over all of it.
	_cover(-71.7, -60.3, 60.3, 103.7, 0, "tiles")
	storey(-72, -60, 60, 104, 0, 4.7, "pale", {
		"w": [win(65.5, 3.0, 3.0), door(76.0, 1.9), win(88.0, 3.0, 3.0)],
		"e": [win(63.6, 3.6, 3.2, 0.9), door(68.0, 1.9, 2.6), win(73.8, 4.0, 3.2, 0.9), door(79.4, 1.9, 2.6), win(85.6, 4.0, 3.2, 0.9), door(89.4, 1.9, 2.6), win(96.4, 3.6, 3.2, 0.9), door(101.0, 1.9, 2.6)],
		"s": [door(-66.0, 1.9, 2.6)], "n": [door(-65.0, 1.9, 2.6)]}, 0.3, "red")
	partition_x(71.0, -71.7, -60.3, 0, 4.7, "yellow", [door(-69.0, 1.8)])
	partition_x(82.0, -71.7, -60.3, 0, 4.7, "sky", [door(-63.6, 1.8)])
	partition_x(91.4, -71.7, -60.3, 0, 4.7, "yellow", [door(-65.4, 1.8)])
	for z in [62.0, 70.6, 82.0, 93.4, 102.0]:
		column(-56.6, z, 0, 4.7, 0.8, "pale")
	slab(-72, -56, 60, 104, GALLERY, "tiles", 0.3, [[-71.7, -69.8, 96.0, 101.4]])
	flight(Vector3(-70.75, 0, 94.2), Vector3(-70.75, GALLERY, 101.4), 1.9, "steel", "steel", [1])
	rail_z(-69.74, 96.0, 101.4, GALLERY, "plank")
	rail_x(95.94, -71.7, -69.8, GALLERY, "plank")
	storey(-72, -56, 60, 104, GALLERY, 3.3, "pale", {
		"w": [win(66, 2.6), win(77, 2.6), win(90, 2.6)],
		"e": [win(64.0, 2.6), win(71.0, 2.6), win(80.0, 2.6), win(89.0, 2.6), win(98.0, 2.6)],
		"s": [door(-57.5, 2.4, 2.4), win(-67.0, 2.6)], "n": [door(-58.0, 2.0, 2.4), win(-65.0, 2.6)]}, 0.3)
	lid(-72, -56, 60, 104, 8.3, "slate", 0.35, 0.4)
	partition_z(-61.0, 60.3, 103.7, GALLERY, 8.3, "navy", [door(63.0, 1.8), door(76.6, 1.8), door(91.0, 1.8), door(100.4, 1.8)])
	partition_x(73.0, -71.7, -61.0, GALLERY, 8.3, "red", [door(-68.6, 1.8)])
	partition_x(87.0, -71.7, -61.0, GALLERY, 8.3, "red", [door(-64.6, 1.8)])
	partition_x(82.4, -61.0, -56.3, GALLERY, 8.3, "navy", [door(-58.0, 1.9)])
	# A grocer, a cobbler, a chemist, and where the stairs are.
	rack(-65.4, 0, 64.0, 4.0, 90, 2.2, 0.8, "green", 3)
	counter(-68.6, 0, 66.0, 3.4, 90, "wood")
	crates(-62.2, 0, 65.4, 80, false)
	counter(-66.6, 0, 75.4, 3.0, 0, "wood")
	lockers(-70.6, 0, 80.0, 1.8, 90, "navy")
	bench(-62.6, 0, 74.2, 90)
	counter(-66.0, 0, 87.4, 5.0, 90, "wood", 1.05)
	rack(-70.8, 0, 84.4, 3.0, 90, 2.2, 0.7, "red", 3)
	crates(-63.4, 0, 97.4, 0)
	for p: Array in [[-66.6, 66.0], [-65.6, 78.4], [-66.0, 98.6]]:
		table(p[0], GALLERY, p[1], 2.2, 90 if p[1] > 90.0 else 0)
	lockers(-70.0, GALLERY, 72.4, 0.0 + 1.6, 180, "teal", 1.9)
	lockers(-63.4, GALLERY, 81.4, 2.4, 0, "navy", 1.9)
	lockers(-61.5, GALLERY, 69.0, 3.0, 90, "green", 1.9)
	marking(Vector3(-66.6, GALLERY, 66.0), 5.0, 3.6, "rug")
	bench(-66.6, GALLERY, 64.6, 0, 2.2)
	crates(-70.2, GALLERY, 62.0, 0, false)
	marking(Vector3(-65.6, GALLERY, 78.4), 5.0, 3.6, "rug")
	machine(-70.4, GALLERY, 84.8, 2.0, 1.3, 1.0, 90, "teal")
	bench(-70.9, GALLERY, 80.7, 90, 2.2)
	crates(-62.8, GALLERY, 101.6, 0, false)
	rack(-67.4, GALLERY, 90.6, 4.0, 90, 2.1, 0.8, "yellow", 3)
	planter(-57.0, GALLERY, 75.0, 2.4, 90, "leaf", 0.5)
	crates(-57.4, GALLERY, 94.4, 90, false)
	for z in [65.6, 76.6, 87.4, 98.4]:
		strip_light(-66.0, 4.7, z, true)
		strip_light(-58.4, 4.7, z + 2.0, false)
		strip_light(-66.0 if z < 80.0 else -58.6, 8.3, z, true)
	for z in [66.0, 77.0, 88.0, 98.6]:
		detail(at(-59.96, 3.75, z), Vector3(0.12, 0.6, 7.0), "navy" if roundi(z) % 2 == 0 else "green")
		detail(at(-59.88, 3.75, z), Vector3(0.04, 0.22, 4.2), "lamp")

	# The north side: a covered market under a picture house, with a balcony.
	_cover(-59.7, -20.3, 111.3, 124.7, 0, "tiles")
	storey(-60, -20, 111, 125, 0, 4.7, "concrete", {
		"w": [door(118.0, 1.9)], "e": [door(119.0, 2.4, 2.8)], "n": [],
		"s": [[-55.0, 3.6, 3.2], win(-49.4, 3.4, 3.2, 0.9), [-43.6, 3.6, 3.2], win(-37.8, 3.4, 3.2, 0.9), [-32.0, 3.6, 3.2], win(-26.4, 3.4, 3.2, 0.9)]}, 0.4, "red")
	slab(-60, -20, 111, 125, GALLERY, "cement", 0.3)
	_cover(-59.6, -20.4, 111.4, 124.6, GALLERY, "carpet")
	slab(-56, -19, 107.6, 111, GALLERY, "steel", 0.3)
	slab(-60, -56, 104, 111, GALLERY, "steel", 0.3)
	rail_z(-59.94, 104, 111, GALLERY, "plank")
	rail_z(-56.06, 104, 107.6, GALLERY, "plank")
	rail_x(107.66, -56, -19, GALLERY, "plank")
	for x in [-55.4, -47.0, -38.0, -29.0, -20.0]:
		post(x, 0, 108.0, 4.7, 0.34, "red")
	post(-59.4, 0, 107.4, 4.7, 0.34, "red")
	flight(Vector3(-10.4, 0, 109.3), Vector3(-19, GALLERY, 109.3), 3.2, "steel", "plank")
	storey(-60, -20, 111, 125, GALLERY, 4.4, "concrete", {
		"w": [], "e": [win(118.0, 3.0, 2.6)], "n": [],
		"s": [door(-58.2, 1.9, 2.4), win(-52.0, 3.4, 2.6), door(-45.0, 1.9, 2.4), win(-38.0, 3.4, 2.6), win(-31.0, 3.4, 2.6), door(-24.0, 1.9, 2.4)]}, 0.4)
	lid(-60, -20, 111, 125, GALLERY + 4.4, "slate", 0.4, 0.4)
	detail(at(-40, GALLERY + 4.9, 110.9), Vector3(14.0, 1.6, 0.3), "red")
	for i in 7:
		detail(at(-45.4 + i * 1.8, GALLERY + 4.9, 110.72), Vector3(1.0 if i % 3 else 1.4, 0.8, 0.06), "lamp")
	for p: Array in [[-51.0, 115.6, 0, "yellow"], [-51.0, 121.0, 180, "red"], [-39.6, 116.0, 0, "green"], [-39.6, 121.4, 180, "sky"], [-27.4, 118.6, 90, "yellow"]]:
		stall(p[0], 0, p[1], p[2], p[3], 3.0)
	crates(-46.0, 0, 122.6, 0)
	crates(-33.0, 0, 121.8, 90)
	pallet(-22.8, 0, 122.6, 5, 1.2)
	drums(-57.6, 0, 122.8, 0, ["navy", "navy", "yellow"])
	partition_z(-48.6, 111.4, 124.6, GALLERY, GALLERY + 4.4, "navy", [door(114.0, 1.9)])
	partition_z(-27.6, 111.4, 124.6, GALLERY, GALLERY + 4.4, "navy", [door(122.0, 1.9)])
	# Rows of seats, and the picture on the wall.
	for x in [-45.4, -42.4, -39.4, -36.4]:
		for z in [115.6, 121.4]:
			block(at(x, GALLERY + 0.2, z), Vector3(0.6, 0.4, 3.6), "wood")
			block(at(x - 0.3, GALLERY + 0.6, z), Vector3(0.1, 1.0, 3.6), "timber")
			detail(at(x + 0.04, GALLERY + 0.43, z), Vector3(0.5, 0.06, 3.5), "red")
	hollow(TIN, func() -> void: fill(-28.4, -28.2, GALLERY + 1.0, GALLERY + 4.0, 113.0, 119.6, "black"))
	detail(at(-28.42, GALLERY + 2.5, 116.3), Vector3(0.04, 2.7, 6.2), "lamp")
	counter(-54.4, GALLERY, 121.0, 4.0, 90, "wood", 1.05)
	_vending(-58.9, GALLERY, 116.4, 90)
	table(-23.4, GALLERY, 116.0, 2.0, 90)
	lockers(-22.0, GALLERY, 124.0, 2.6, 180, "teal", 1.9)
	for x in [-51.0, -39.6, -27.4]:
		strip_light(x, 4.7, 118.4, true)
	strip_light(-38.0, GALLERY + 4.4, 118.0, true)
	strip_light(-54.0, GALLERY + 4.4, 117.0, true)
	# Behind the arcades and at the corner by the road.
	skip(-63.4, 0, 122.6, 90, "green")
	crates(-69.0, 0, 110.6, 30)
	pallet(-64.0, 0, 112.6, 70, 1.3)
	container(-69.6, 0, 119.4, 0, "navy")
	for x in [-14.6]:
		planter(x, 0, 116.0, 4.0, 90)
		skip(x, 0, 122.8, 0, "olive")


# ------------------------------------------------------------------ the post office

func _post_office() -> void:
	_cover(-69.6, -34.4, -80.3, -72.4, 0, "tiles")
	storey(-70, -34, -114, -72, 0, 5.0, "concrete", {
		"n": [door(-65.0, 2.4, 2.8), win(-57.4, 4.0, 3.2, 1.0), win(-46.0, 4.0, 3.2, 1.0), door(-38.4, 2.4, 2.8)],
		"e": [win(-77.0, 3.0, 3.0), door(-90.0, 2.4, 2.8), win(-104.0, 4.0, 3.0)],
		"s": [[-64.0, 3.6, 3.6], [-52.0, 3.6, 3.6], [-41.0, 3.6, 3.6]],
		"w": [door(-86.6, 1.9), win(-95.0, 3.6, 3.0), win(-105.0, 3.6, 3.0)]}, 0.4, "red")
	storey(-70, -34, -114, -72, GALLERY, 5.0, "concrete", {
		"n": [win(-65.0, 3.0, 3.2), win(-57.0, 3.0, 3.2), door(-50.0, 2.4, 2.4), win(-43.0, 3.0, 3.2), win(-37.6, 3.0, 3.2)],
		"e": [win(-77.0, 3.0, 3.2), win(-92.0, 4.0, 3.6, 1.4), win(-104.0, 4.0, 3.6, 1.4)],
		"s": [win(-64.0, 3.0, 3.2), win(-52.0, 4.0, 3.6, 1.4), win(-41.0, 4.0, 3.6, 1.4)],
		"w": [win(-80.0, 3.0, 3.2), win(-92.0, 3.0, 3.2), win(-104.0, 3.0, 3.2)]}, 0.4)
	lid(-70, -34, -114, -72, 10.0, "steel", 0.3, 0.5)
	hollow(TIN, func() -> void:
		overhead = true
		for z in [-79.0, -86.0, -93.0, -100.0, -107.0]:
			fill(-69.6, -34.4, 9.4, 10.0, z - 0.14, z + 0.14, "red")
		overhead = false)
	detail(at(-52, 10.9, -71.6), Vector3(12.0, 1.4, 0.3), "red")
	for i in 5:
		detail(at(-55.6 + i * 1.8, 10.9, -71.42), Vector3(1.1, 0.8, 0.06), "lamp")

	# The counters, with glass over them, and the sorting hall behind.
	partition_x(-80.4, -69.6, -34.4, 0, 4.7, "red", [door(-67.6, 1.8), gap(-61.0, 4.4, 2.5, 1.05), gap(-55.0, 4.4, 2.5, 1.05), gap(-49.0, 4.4, 2.5, 1.05), door(-36.6, 1.9)])
	for x in [-61.0, -55.0, -49.0]:
		pane(at(x, 1.78, -80.4), Vector3(4.4, 1.4, 0.03))
		counter(x, 0, -79.9, 4.4, 0, "wood", 1.05, 0.6)
	bench(-57.4, 0, -75.0, 0, 3.0)
	bench(-46.0, 0, -75.0, 0, 3.0)
	lockers(-42.6, 0, -79.9, 3.6, 0, "red", 1.9, 0.7)
	for x in [-60.0, -44.0]:
		column(x, -76.6, 0, 4.7, 0.8, "pale")

	# The floor that goes round two sides of it.
	slab(-69.6, -34.4, -84, -72.4, GALLERY, "tiles", 0.3)
	slab(-69.6, -58, -113.6, -84, GALLERY, "tiles", 0.3)
	rail_x(-84.06, -58, -34.4, GALLERY, "steel")
	rail_z(-57.94, -113.6, -84.12, GALLERY, "steel", [[-85.36, 2.36], [-105.0, 1.3]])
	flight(Vector3(-49.4, 0, -85.36), Vector3(-58, GALLERY, -85.36), 2.2, "steel", "steel")
	ladder(Vector3(-57.84, 0, -105.0), GALLERY, Vector3.RIGHT, "yellow")
	for z in [-92.0, -100.0, -110.0]:
		column(-58.6, z, 0, 4.7, 0.7, "concrete")
	for x in [-46.0, -38.0]:
		column(x, -83.4, 0, 4.7, 0.7, "concrete")
	partition_z(-61.6, -113.6, -88.0, GALLERY, 8.4, "navy", [door(-91.0, 1.8), gap(-96.4, 5.0, 2.2, 1.0), door(-101.4, 1.8), gap(-107.0, 5.0, 2.2, 1.0)])
	for z in [-96.4, -107.0]:
		pane(at(-61.6, GALLERY + 1.6, z, 90), Vector3(5.0, 1.2, 0.03))
	partition_x(-88.0, -69.6, -61.6, GALLERY, 8.4, "navy")
	partition_x(-101.0 - 2.0, -69.6, -61.6, GALLERY, 8.4, "navy", [door(-66.0, 1.8)])
	lid(-69.6, -61.54, -113.6, -87.94, 8.4, "dark", 0.12, 0.0)
	table(-66.0, GALLERY, -94.0, 2.4, 90)
	table(-66.0, GALLERY, -109.0, 2.4, 90)
	lockers(-68.4, GALLERY, -89.0, 2.0, 0, "steel", 1.9)
	_belt(-53.0, GALLERY, -83.4, -74.4)
	rack(-40.0, GALLERY, -78.0, 5.0, 90, 2.2, 0.8, "yellow", 2)
	crates(-64.6, GALLERY, -78.6, 10)
	crates(-45.4, GALLERY, -81.0, 80, false)

	# Sorting: belts, frames of pigeon-holes, cages and parcels.
	_belt(-54.4, 0, -109.0, -89.0)
	_belt(-43.6, 0, -106.0, -88.0)
	for z in [-91.0, -97.0, -103.0]:
		rack(-49.0, 0, z, 4.4, 90 if z > -95.0 else 0, 2.3, 0.8, "red", 3)
	for z in [-93.0, -101.0]:
		rack(-38.2, 0, z, 5.0, 90, 2.3, 0.8, "navy", 3)
	pallet(-46.6, 0, -110.4, 10, 1.3)
	crates(-58.6, 0, -111.4, 0, false)
	pallet(-36.4, 0, -109.0, 90, 1.5, "plank")
	vehicle("forklift", Vector3(-47.4, 0, -107.0), 40.0, "yellow")
	lockers(-64.6, 0, -99.6, 4.0, 90, "red", 2.0, 0.7)
	crates(-65.6, 0, -92.0, 10)
	machine(-66.4, 0, -108.8, 2.4, 1.6, 1.4, 90, "teal")
	strip_light(-52.0, 4.7, -76.6, true)
	strip_light(-64.0, 4.7, -95.0, false)
	strip_light(-48.0, 9.4, -93.0, true)
	strip_light(-42.0, 9.4, -107.0, true)
	strip_light(-60.0, 10.0, -79.0, true)

	# The cellar, and the tunnel the mail goes to the trains by.
	var y := -4.0
	flight(Vector3(-63.2, y, -82.2), Vector3(-56, 0, -82.2), 2.0, "steel", "steel")
	guard([-63.2, -56.0, -83.2, -81.2], 0, "steel", ["x1"])
	slab(-68, -46, -88, -73, y, "cement", 0.4)
	fill(-68.4, -68, y - 0.4, VAULT, -88.4, -72.6, "wall")
	fill(-46, -45.6, y - 0.4, VAULT, -88.4, -72.6, "wall")
	fill(-68, -46, y - 0.4, VAULT, -88.4, -88, "wall")
	wall_x(-72.8, -68, -46, y, VAULT, "wall", [[-60, 3.0, 2.8]], 0.4)
	rack(-50.0, y, -84.6, 5.0, 0, 2.2, 0.8, "red", 2)
	crates(-66.0, y, -76.0, 0)
	crates(-49.0, y, -76.4, 90)
	vehicle("pallet_truck", Vector3(-54.4, y, -75.6), 60.0, "yellow")
	column(-55.0, -79.4, y, VAULT, 0.8, "concrete")
	strip_light(-59.6, VAULT, -78.0, true)
	fill(-62, -58, y - 0.4, y, -73, -46, "cement")
	ramp(Vector3(-60, PLATFORM, -36), Vector3(-60, y, -46), 4.0, "slate", 0.4)
	fill(-62, -58, PLATFORM - 0.4, PLATFORM, -36, -WIDE, "slate")
	for s: float in [-1.0, 1.0]:
		fill(-60 + 2.0 * s, -60 + 2.4 * s, PLATFORM - 0.4, VAULT, -72.6, -WIDE - 0.5, "wall")
	pallet(-61.2, y, -66.0, 90, 1.3)
	pallet(-58.8, y, -56.6, 90, 1.3)
	crates(-61.0, y, -49.4, 90, false)
	pallet(-58.8, PLATFORM, -30.6, 90, 1.3)
	pallet(-61.2, PLATFORM, -24.4, 90, 1.2)
	strip_light(-60, VAULT, -62.0, false)
	strip_light(-60, VAULT, -36.0, false)

	# The yard behind it.
	vehicle("van", Vector3(-64.4, 0, -119.4), 178.0, "red")
	vehicle("lorry", Vector3(-50.4, 0, -120.6), 92.0, "red")
	pallet(-57.0, 0, -118.0, 20, 1.3)
	crates(-34.8, 0, -121.6, 30)
	skip(-70.0, 0, -122.6, 0, "green")
	wall_lamp(-58.0, 4.2, -114.0, 180)
	wall_lamp(-46.6, 4.2, -114.0, 180)
	# In front of it.
	for x in [-66.0, -36.0]:
		tree(x, 0, -63.4, 7.6, 4.8, x)
	planter(-61.6, 0, -66.0, 4.0)
	planter(-43.0, 0, -66.0, 4.0)
	for x in [-55.0, -53.6]:
		hollow(TIN, func() -> void: block(at(x, 0.8, -70.6), Vector3(0.7, 1.6, 0.6), "red"))
	vehicle("van", Vector3(-56.0, 0, -61.0), 88.0, "red")
	crates(-39.0, 0, -60.4, 60, false)
	street_lamp(-60.6, 0, -58.0, 0)
	street_lamp(-37.0, 0, -69.0, 0)


# ------------------------------------------------------------------ the hotel

func _hotel() -> void:
	var up := 4.5
	var top := 7.9
	_cover(-28.65, -9.35, -92.5, -72.35, 0, "carpet")
	_cover(-28.65, -9.35, -113.65, -92.5, 0, "tiles")
	storey(-29, -9, -114, -72, 0, 4.2, "pale", {
		"n": [win(-25.4, 3.6, 3.2, 0.8), door(-19.0, 3.0, 2.8), win(-12.6, 3.6, 3.2, 0.8)],
		"w": [win(-78.0, 3.0, 2.8), door(-88.6, 1.9), win(-99.0, 3.0, 2.8), win(-108.0, 3.0, 2.8)],
		"e": [win(-75.6, 3.0, 2.8), door(-91.0, 1.9), win(-97.0, 3.0, 2.8), win(-104.0, 3.0, 2.8), win(-110.0, 3.0, 2.8)],
		"s": [door(-24.0, 2.0), win(-15.0, 3.0, 2.8)]}, 0.35, "navy")
	var stairs_up := [-11.35, -9.35, -87.0, -79.8]
	var stairs_roof := [-11.35, -9.35, -104.4, -99.0]
	slab(-29, -9, -114, -72, up, "pale", 0.3, [stairs_up])
	_cover(-28.65, -11.4, -113.65, -72.35, up, "carpet")
	flight(Vector3(-10.35, 0, -79.0), Vector3(-10.35, up, -87.0), 2.0, "steel", "plank", [1])
	guard(stairs_up, up, "plank", ["x1", "z0"])
	storey(-29, -9, -114, -72, up, 3.1, "pale", {
		"n": row(-26, -12, 3, win(0, 2.6, 2.3)),
		"w": row(-109.4, -76.6, 5, win(0, 2.4, 2.3)),
		"e": [win(-76.0, 2.4, 2.3), win(-92.6, 2.4, 2.3), win(-109.4, 2.4, 2.3)],
		"s": [win(-24.8, 2.4, 2.3), win(-13.2, 2.4, 2.3)]}, 0.35)
	slab(-29.2, -8.8, -114.2, -71.8, top, "concrete", 0.3, [stairs_roof])
	flight(Vector3(-10.35, up, -98.2), Vector3(-10.35, top, -104.4), 2.0, "steel", "plank", [1])
	guard(stairs_roof, top, "plank", ["x1", "z0"])
	parapet(-29.2, -8.8, -114.2, -71.8, top, "pale", {}, 1.0, 0.55)
	# The lobby.
	counter(-26.4, 0, -84.0, 5.0, 90, "wood", 1.1, 0.8)
	lockers(-28.2, 0, -84.0, 4.0, 90, "yellow", 2.0, 0.4)
	for x in [-23.0, -15.0]:
		column(x, -80.0, 0, 4.2, 0.8, "pale")
		column(x, -88.6, 0, 4.2, 0.8, "pale")
	marking(Vector3(-19, 0.03, -80), 4.4, 9.0, "rug")
	for p: Array in [[-19.0, -83.4, 0], [-14.4, -76.4, -90], [-23.6, -76.0, 90]]:
		bench(p[0], 0.03, p[1], p[2], 2.4)
	planter(-13.4, 0, -85.6, 2.2, 90, "leaf", 0.8)
	partition_x(-92.5, -28.65, -9.35, 0, 4.2, "navy", [door(-25.6, 1.9), gap(-19.0, 5.0, 2.8, 1.0), door(-13.0, 1.9)])
	pane(at(-19.0, 1.9, -92.5), Vector3(5.0, 1.8, 0.03))
	# The restaurant, with its kitchen at the back.
	for p: Vector2 in [Vector2(-25.4, -97.0), Vector2(-19.0, -96.4), Vector2(-13.6, -98.6), Vector2(-20.6, -101.0), Vector2(-13.4, -103.4)]:
		table(p.x, 0, p.y, 1.8, 0, 1.0)
	partition_x(-105.4, -28.65, -16.4, 0, 4.2, "steel", [door(-26.6, 1.8), gap(-21.0, 3.6, 2.2, 1.0)])
	partition_z(-16.4, -113.65, -105.4, 0, 4.2, "steel", [door(-111.4, 1.8)])
	counter(-20.6, 0, -109.4, 4.0, 0, "steel", 0.95, 1.0)
	machine(-27.6, 0, -110.2, 2.2, 1.9, 1.0, 90, "dark")
	# Bedrooms on either side of a corridor.
	partition_z(-20.8, -113.65, -72.35, up, top - 0.3, "navy", [door(-75.0, 1.8), door(-83.4, 1.8), door(-93.6, 1.8), door(-101.0, 1.8), door(-109.6, 1.8)])
	partition_z(-17.2, -98.2, -72.35, up, top - 0.3, "navy", [door(-75.0, 1.8), door(-88.6, 2.0), door(-95.6, 1.8)])
	partition_z(-17.2, -113.65, -98.2, up, top - 0.3, "navy", [door(-105.6, 1.8)])
	for z in [-80.0, -88.2, -97.2, -105.4]:
		partition_x(z, -28.65, -20.8, up, top - 0.3, "red")
	for z in [-79.0, -91.4]:
		partition_x(z, -17.2, -9.35 if z < -80.0 else -11.35, up, top - 0.3, "red")
	for z in [-77.6, -85.4, -91.4, -103.0, -108.6]:
		_bed(-27.3, up, z, 90)
	_bed(-13.6, up, -73.6, 0)
	_bed(-10.8, up, -94.4, -90)
	lockers(-23.6, up, -79.3, 2.0, 0, "timber", 1.9)
	lockers(-23.6, up, -98.0, 2.0, 0, "timber", 1.9)
	lockers(-14.0, up, -112.9, 3.0, 0, "timber", 1.9)
	table(-14.6, up, -101.6, 1.6, 90)
	for z in [-79.0, -100.0]:
		strip_light(-19.0, 4.2, z, true)
	strip_light(-19.0, top - 0.3, -86.0, false)
	strip_light(-19.0, top - 0.3, -106.0, false)
	# The terrace on the roof.
	for p: Vector2 in [Vector2(-24.6, -78.0), Vector2(-16.0, -80.6), Vector2(-24.0, -90.0)]:
		table(p.x, top, p.y, 1.6, 20, 1.0)
	planter(-19.0, top, -85.4, 5.0, 0, "leaf", 0.6)
	# Under a roof of slats with a sail over it: the bar.
	for x in [-27.2, -19.4]:
		for z in [-83.6, -76.0]:
			post(x, top, z, 2.7, 0.16, "timber")
	for z in [-83.6, -79.8, -76.0]:
		detail(at(-23.3, top + 2.78, z), Vector3(8.2, 0.16, 0.12), "timber")
	overhead = true
	hollow(PARTITION, func() -> void: fill(-27.4, -19.2, top + 2.86, top + 2.9, -83.8, -78.4, "green"))
	overhead = false
	counter(-26.2, top, -80.0, 4.4, 90, "wood", 1.05, 0.7)
	bench(-22.2, top, -73.4, 0, 3.0)
	bench(-12.0, top, -74.6, 0, 2.4)
	planter(-13.0, top, -88.4, 0.0 + 3.0, 90, "leaf", 0.6)
	machine(-21.0, top, -101.4, 4.0, 1.8, 2.4, 0, "steel")
	machine(-24.6, top, -109.0, 2.6, 1.5, 2.0, 90, "steel")
	crates(-13.6, top, -92.4, 40, false)
	# At the door, in the lane and behind it.
	hollow(TIN, func() -> void:
		for x in [-21.4, -16.6]:
			fill(x - 0.08, x + 0.08, 0, 3.3, -67.4, -67.24, "navy"))
	overhead = true
	hollow(TIN, func() -> void: fill(-21.8, -16.2, 3.3, 3.5, -72, -67, "navy"))
	overhead = false
	marking(Vector3(-19, 0, -69.4), 2.6, 5.0, "rug")
	vehicle("car", Vector3(-20.6, 0, -62.8), 86.0, "black")
	for x in [-25.8, -12.6]:
		planter(x, 0, -69.4, 3.0)
	_trolley(-22.6, 0, -70.6, 70)
	skip(-31.4, 0, -99.0, 90, "olive")
	crates(-32.0, 0, -84.4, 90)
	pallet(-31.0, 0, -108.6, 80, 1.3)
	for x in [-27.0, -20.0]:
		skip(x, 0, -122.8, 0, "green")
	fill(-15.6, -15.2, 0, 1.9, -124.6, -118.0, "concrete")


## A bed with its head at +Z: a wooden frame, covers, a pillow.
func _bed(x: float, y: float, z: float, yaw := 0.0) -> void:
	var here := at(x, y, z, yaw)
	hollow(BOARD, func() -> void: block(here * at(0, 0.17, 0), Vector3(1.6, 0.34, 2.2), "wood"))
	detail(here * at(0, 0.36, -0.2), Vector3(1.64, 0.1, 1.8), "rug")
	detail(here * at(0, 0.4, 0.82), Vector3(1.3, 0.12, 0.4), "line")
	block(here * at(0, 0.5, 1.12), Vector3(1.7, 1.0, 0.08), "timber")


# ------------------------------------------------------------------ beside the cutting

func _bus_station() -> void:
	# Three stands under roofs, and buses at two of them.
	for i in 3:
		var x := -127.0 + i * 14.0
		shelter(x, 0, 26.0, 0, 5.0)
		marking(Vector3(x, 0, 32.4), 10.0, 0.14, "line_yellow")
		marking(Vector3(x, 0, 36.6), 10.0, 0.14, "line_yellow")
		sign_post(x + 4.6, 0, 29.6, 0, "sky")
	vehicle("bus", Vector3(-126.0, 0, 34.4), 90.0, "red")
	vehicle("bus", Vector3(-99.4, 0, 34.8), 90.0, "sky")
	# The waiting room: glass all round, with a flat roof.
	_cover(-119.6, -109.4, 36.6, 42.4, 0, "tiles")
	hollow(PARTITION, func() -> void:
		storey(-120, -109, 36.2, 42.8, 0, 3.0, "navy", {
			"w": [gap(39.5, 4.0, 2.5, 0.9)], "e": [door(39.6, 1.8)],
			"s": [gap(-117.0, 3.6, 2.5, 0.9), door(-113.0, 1.9)], "n": [gap(-115.6, 5.0, 2.5, 0.9)]}, 0.16))
	pane(at(-119.92, 1.7, 39.5, 90), Vector3(4.0, 1.6, 0.03))
	pane(at(-117.0, 1.7, 36.28), Vector3(3.6, 1.6, 0.03))
	pane(at(-115.6, 1.7, 42.72), Vector3(5.0, 1.6, 0.03))
	lid(-120, -109, 36.2, 42.8, 3.0, "dark", 0.2, 0.5)
	bench(-116.4, 0, 39.4, 0, 3.0)
	_vending(-110.4, 0, 37.2, 0)
	counter(-112.2, 0, 41.6, 1.8, 0, "wood")
	strip_light(-114.6, 3.0, 39.4, true)
	for p: Array in [[-131.6, 23.4], [-97.0, 23.0], [-108.4, 22.8]]:
		tree(p[0], 0, p[1], 7.2, 4.6, p[0])
	planter(-120.0, 0, 22.6, 4.0)
	planter(-103.0, 0, 39.8, 4.0)
	crates(-129.4, 0, 41.0, 20)
	barrier(-106.0, 0, 31.6, 80, 3.0)
	street_lamp(-120.0, 0, 30.0, 0)
	street_lamp(-93.6, 0, 40.0, -90)
	planter(-140.0, 0, 41.8, 4.0)
	_kiosk(-96.4, 0, 28.0, 90, "yellow")


func _works_yard() -> void:
	# The signal box: a store below, and glass all round upstairs.
	var up := 3.6
	storey(-106, -94, -29.4, -20.6, 0, 3.3, "concrete", {"w": [door(-27.4, 1.8)], "e": [win(-25.0, 2.4)], "n": [door(-97.0, 1.8), win(-102.0, 2.4)], "s": [win(-100.0, 2.4)]}, 0.35, "red")
	slab(-106, -94, -29.4, -20.6, up, "steel", 0.3)
	hollow(SHED, func() -> void:
		storey(-106, -94, -29.4, -20.6, up, 2.9, "green", {
			"w": [gap(-25.0, 6.4, 2.4, 1.0)], "e": [gap(-26.0, 5.0, 2.4, 1.0), door(-22.0, 1.7, 2.3)],
			"n": [gap(-103.0, 4.4, 2.4, 1.0), gap(-97.8, 4.4, 2.4, 1.0)], "s": [gap(-100.0, 5.0, 2.4, 1.0)]}, 0.16))
	for p: Array in [[-105.92, -25.0, 90, 6.4], [-94.08, -26.0, 90, 5.0], [-103.0, -20.68, 0, 4.4], [-97.8, -20.68, 0, 4.4], [-100.0, -29.32, 0, 5.0]]:
		pane(at(p[0], up + 1.7, p[1], p[2]), Vector3(p[3], 1.4, 0.03))
	gable(-106, -94, -29.4, -20.6, up + 2.9, 1.7, true, "red", "green")
	flight(Vector3(-92.95, 0, -30.4), Vector3(-92.95, up, -24.0), 1.8, "steel", "plank", [1, -1])
	fill(-94, -92.05, up - 0.2, up, -24.0, -20.6, "steel")
	rail_z(-92.0, -24.0, -20.6, up, "plank")
	rail_x(-20.66, -94, -92.05, up, "plank")
	post(-92.3, 0, -21.0, up - 0.2, 0.2, "steel")
	_cover(-105.8, -94.2, -29.2, -20.8, up, "tiles")
	# The levers.
	hollow(TIN, func() -> void: fill(-104.4, -99.0, up, up + 0.9, -23.4, -22.8, "dark"))
	for i in 14:
		detail(Transform3D(Basis(Vector3.RIGHT, 0.24 if i % 5 else -0.24), Vector3(-104.0 + i * 0.36, up + 1.2, -23.1)), Vector3(0.05, 0.8, 0.05), ["red", "yellow", "sky"][i % 3])
	table(-97.0, up, -27.4, 1.8)
	lockers(-104.8, 0, -24.0, 2.4, 90, "teal", 1.9)
	rack(-101.0, 0, -25.4, 4.0, 0, 2.2, 0.8, "yellow", 2)
	strip_light(-100.0, up + 2.9, -25.0, true)
	strip_light(-100.0, 3.3, -27.0, true)

	# A shed open at both ends, and heaps of what a railway needs.
	hollow(SHED, func() -> void:
		storey(-131, -117, -42, -32, 0, 4.2, "yellow", {"w": [[-37.0, 4.0, 3.4]], "e": [[-37.0, 4.0, 3.4]], "s": [win(-124.0, 4.0, 3.0, 1.2)], "n": [win(-127.0, 3.0, 3.0, 1.2), door(-120.4, 1.8)]}, 0.16))
	gable(-131, -117, -42, -32, 4.2, 1.8, true, "steel", "yellow")
	machine(-128.0, 0, -33.6, 2.6, 1.6, 1.2, 0, "green")
	counter(-124.0, 0, -40.6, 5.0, 0, "steel", 0.95)
	rack(-119.4, 0, -40.8, 3.0, 0, 2.6, 0.9, "orange", 3)
	reel(-128.6, 0, -40.0, 40)
	strip_light(-124.0, 4.2, -37.0, true)
	hollow(BOARD, func() -> void:
		for i in 3:
			fill(-131.0 + i * 0.1, -127.0 - i * 0.1, i * 0.44, i * 0.44 + 0.4, -26.6, -24.2, "timber" if i % 2 else "bark"))
	reel(-120.0, 0, -24.0, 20, 0.9)
	reel(-117.4, 0, -25.6, 70, 0.9)
	container(-111.4, 0, -36.6, 20, "red")
	crates(-113.0, 0, -25.6, 40)
	pallet(-109.6, 0, -30.8, 15, 1.3)
	vehicle("truck", Vector3(-102.0, 0, -37.0), 96.0, "olive")
	drums(-108.6, 0, -41.8, 0, ["yellow", "navy", "yellow", "red"])
	lying_tank(-95.6, 0, -40.0, 1.0, 3.4, 60, "sky")
	fence(Vector3(-134, 0, -44), Vector3(-114, 0, -44), 2.2)
	fence(Vector3(-107, 0, -44), Vector3(-92, 0, -44), 2.2)
	street_lamp(-112.0, 0, -42.0, 0)
	barrier(-132.4, 0, -29.6, 0, 3.0)


# ------------------------------------------------------------------ the car park

func _car_park() -> void:
	var x0 := -138.0
	var x1 := -98.0
	var z0 := 66.0
	var z1 := 100.0
	var ramp_up := [-126.0, -112.0, z0 + 0.3, 71.6]
	var ramp_top := [-125.0, -111.0, 94.4, z1 - 0.3]
	for i in [1, 2]:
		var y: float = DECKS[i]
		var holes := [ramp_up] if i == 1 else [ramp_top]
		slab(x0, -118, z0, z1, y, "cement", 0.3, holes)
		slab(-118, x1, z0, z1, y, "cement", 0.3, holes)
		parapet(x0, x1, z0, z1, y, "concrete", {"e": [[84.5, 2.0]]}, 1.0, 0.3)
	# Pillars, and a wall here and there.
	for i in 2:
		for x in [-137.5, -124.6, -111.4, -98.5]:
			for z in [66.5, 77.6, 88.8, 99.5]:
				column(x, z, DECKS[i], DECKS[i + 1] - 0.3, 0.7, "concrete")
	wall_z(-137.85, 72.0, 94.0, 0, 3.1, "concrete", [[83.0, 4.0, 2.7]], 0.3)
	wall_x(83.2, -124.2, -111.8, 0, 3.1, "concrete", [door(-115.0, 2.0)], 0.3)
	wall_x(83.2, -137.7, -124.9, DECKS[1], DECKS[1] + 3.1, "concrete", [door(-133.0, 2.0)], 0.3)
	# The slopes from deck to deck.
	incline(Vector3(-129.4, 0, 68.95), Vector3(-112, DECKS[1], 68.95), 5.3, "cement", "yellow", [1, -1], 0.3)
	rail_z(-126.06, 66.3, 71.6, DECKS[1], "yellow")
	rail_x(71.66, -126.0, -112.0, DECKS[1], "yellow")
	incline(Vector3(-107.6, DECKS[1], 97.05), Vector3(-125, DECKS[2], 97.05), 5.3, "cement", "yellow", [1, -1], 0.3)
	rail_z(-110.94, 94.4, 99.7, DECKS[2], "yellow")
	rail_x(94.34, -125.0, -111.0, DECKS[2], "yellow")
	# The stairs on the outside.
	stairwell(Vector3(-94.4, 0, 76.6), DECKS, 6.4, 1.8, -2.1, 1, "steel", "steel", 2.4)
	for i in [1, 2]:
		fill(-98.0, -97.4, DECKS[i] - 0.2, DECKS[i], 83.4, 85.6, "steel")
	for i in [1]:
		rail_z(-93.36, 83.0, 85.4, DECKS[1], "steel")
		rail_x(85.46, -97.5, -93.3, DECKS[1], "steel")
	fill(-97.52, -93.3, DECKS[2] - 0.2, DECKS[2], 83.0, 85.4, "steel")
	# Lines, cars.
	for i in 3:
		for k in 9:
			if i == 0 or k > 1:
				marking(Vector3(-134.0 + k * 3.0 + (0.0 if k < 5 else 7.0), DECKS[i], 80.4), 0.1, 4.6, "line")
	for c: Array in [[-132.4, 0, 80.2, 0, "red"], [-126.6, 0, 80.4, 182, "navy"], [-107.0, 0, 80.2, 4, "green"], [-120.0, 0, 91.4, 90, "yellow"], 
			[-120.4, 1, 80.2, 180, "sky"], [-132.2, 1, 90.6, 92, "navy"],
			[-131.8, 2, 73.4, 0, "yellow"], [-117.0, 2, 80.2, 182, "navy"], [-129.0, 2, 90.0, 84, "sky"]]:
		vehicle("estate" if int(c[0] * 10.0) % 3 == 0 else "car", Vector3(c[0], DECKS[c[1]], c[2]), c[3], c[4])
	vehicle("van", Vector3(-106.0, DECKS[2], 74.4), 12.0, "orange")
	crates(-100.4, 0, 90.0, 90)
	crates(-101.0, DECKS[2], 98.0, 0, false)
	machine(-134.6, DECKS[2], 97.0, 3.0, 1.8, 2.2, 0, "steel")
	barrier(-117.6, DECKS[2], 86.6, 90, 4.0)
	barrier(-124.6, DECKS[1], 74.6, 90, 3.0)
	for i in 2:
		strip_light(-131.0, DECKS[i + 1] - 0.3, 86.0, true)
		strip_light(-106.0, DECKS[i + 1] - 0.3, 78.0, true)
		strip_light(-118.0, DECKS[i + 1] - 0.3, 92.0, true)
	street_lamp(-118.0, DECKS[2], 84.0, 0, 4.0)
	hollow(TIN, func() -> void: block(at(-97.9, 5.4, 70.0), Vector3(0.2, 2.6, 2.6), "sky"))
	detail(at(-97.76, 5.4, 69.7), Vector3(0.06, 1.8, 0.36), "line")
	detail(at(-97.76, 6.1, 70.2), Vector3(0.06, 0.36, 1.2), "line")
	detail(at(-97.76, 5.3, 70.2), Vector3(0.06, 0.36, 1.2), "line")
	detail(at(-97.76, 5.7, 70.7), Vector3(0.06, 1.1, 0.36), "line")

	# Between it and the road.
	for z in [63.0, 72.0, 92.0, 104.0]:
		tree(-89.0, 0, z, 7.4, 4.8, z)
	planter(-91.6, 0, 97.0, 4.0, 90)
	bench(-87.4, 0, 86.0, 90)
	_bicycles(-91.0, 0, 67.6)
	planter(-120.0, 0, 61.0, 5.0)
	planter(-106.0, 0, 61.0, 5.0)
	barrier(-131.6, 0, 61.6, 60, 3.0)
	street_lamp(-112.0, 0, 59.0, 0)

	# Lock-ups behind it: sheet metal, some with the door up.
	hollow(SHED, func() -> void:
		wall_x(124.8, -152, -92, 0, 3.0, "green", [], 0.2)
		for i in 11:
			fill(-152.1 + i * 6.0, -151.9 + i * 6.0, 0, 3.0, 116.0, 124.7, "green")
		for i in 10:
			var x := -152.0 + i * 6.0
			if i % 3 != 1:
				wall_x(116.1, x + 0.1, x + 5.9, 0, 3.0, "green", [[x + 3.0, 3.6, 2.6]], 0.14)
			else:
				wall_x(116.1, x + 0.1, x + 5.9, 0, 3.0, "red", [], 0.14))
	lid(-152, -92, 116, 125, 3.0, "steel", 0.16, 0.25)
	for g: Array in [[-131.0, "van", "orange"], [-107.0, "estate", "yellow"]]:
		vehicle(g[1], Vector3(g[0], 0, 121.6), 180.0, g[2])
	rack(-137.0, 0, 123.8, 4.4, 0, 2.2, 0.9, "yellow", 3)
	crates(-119.4, 0, 122.4, 0)
	drums(-150.6, 0, 123.2, 0, ["navy", "red", "navy"])
	table(-147.4, 0, 122.6, 1.8, 90)
	crates(-113.4, 0, 122.8, 90)
	machine(-101.4, 0, 123.4, 2.6, 1.4, 1.2, 180, "teal")
	reel(-95.0, 0, 122.4, 20)
	for p: Array in [[-142.0, 111.6, 0], [-124.0, 112.6, 90], [-99.6, 111.0, 0]]:
		skip(p[0], 0, p[1], p[2], "olive")
	container(-133.6, 0, 107.0, 84, "red")
	container(-109.4, 0, 106.6, 96, "navy", true)
	crates(-117.4, 0, 106.4, 20)
	pallet(-103.0, 0, 113.0, 40, 1.2)
	vehicle("pickup", Vector3(-90.0, 0, 111.0), 160.0, "red")
	wall_lamp(-122.0, 2.8, 116.0, 180)
	wall_lamp(-140.0, 2.8, 116.0, 180)

	# The substation in the corner.
	fence(Vector3(-154, 0, 66), Vector3(-144, 0, 66), 2.4)
	fence(Vector3(-144, 0, 66), Vector3(-144, 0, 74), 2.4)
	fence(Vector3(-144, 0, 78), Vector3(-144, 0, 88), 2.4)
	fence(Vector3(-158, 0, 88), Vector3(-144, 0, 88), 2.4)
	for z in [71.6, 82.4]:
		machine(-151.6, 0, z, 3.4, 2.4, 2.4, 90, "green")
		for off: float in [-0.9, 0.0, 0.9]:
			hollow(TIN, func() -> void: lathe(at(-151.6, 2.4, z + off), [Vector2(0.14, 0.0), Vector2(0.2, 0.3), Vector2(0.14, 0.6), Vector2(0.06, 0.8)], 6, "red"))
	lockers(-157.6, 0, 77.0, 4.0, 90, "steel", 2.2, 0.8)
	storey(-159.6, -148, 94, 104, 0, 3.4, "concrete", {"w": [], "e": [door(97.0, 1.8), win(101.0, 2.0)], "s": [door(-157.0, 1.8)], "n": [win(-153.4, 2.4)]}, 0.35, "red")
	lid(-159.6, -148, 94, 104, 3.4, "slate", 0.3)
	lockers(-149.8, 0, 103.2, 1.8, 0, "red", 1.9)
	machine(-155.6, 0, 99.6, 2.0, 1.7, 1.4, 90, "teal")
	strip_light(-153.8, 3.4, 98.4, true)
	crates(-142.0, 0, 92.0, 0)
	pallet(-146.8, 0, 62.0, 10, 1.3)
	container(-153.6, 0, 60.6, 90, "sky")


# ------------------------------------------------------------------ the park

const MOUND := Vector2(-140.0, -101.0)
const POND := Vector2(-110.0, -80.0)
const PATHS := [
	[Vector2(-88, -66), Vector2(-100, -68), Vector2(-122, -70), Vector2(-128, -80), Vector2(-124, -94), Vector2(-108, -96), Vector2(-88, -94)],
	[Vector2(-108, -96), Vector2(-106, -110), Vector2(-88, -118)],
	[Vector2(-124, -94), Vector2(-134, -98)],
	[Vector2(-122, -70), Vector2(-142, -68), Vector2(-150, -60)],
]

func _park_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var y := 3.4 * (1.0 - smoothstep(5.0, 19.0, p.distance_to(MOUND)))
	y += 1.1 * (1.0 - smoothstep(0.0, 13.0, p.distance_to(Vector2(-98, -106))))
	y -= 1.0 * (1.0 - smoothstep(6.0, 12.0, p.distance_to(POND)))
	return y * smoothstep(0.0, 6.0, minf(minf(-88.0 - x, x + 160.0), minf(-60.0 - z, z + 125.0) + 2.0))


func _park_paint(place: Vector3, up: Vector3) -> String:
	if place.y < -0.8:
		return "water"
	for line: Array in PATHS:
		if off_line(place.x, place.z, line) < 2.2:
			return "gravel"
	return "meadow" if up.y < 0.97 or fposmod(place.x * 0.13 + place.z * 0.21, 1.0) > 0.7 else "grass"


## How high the ground is in the park.
func _lawn(x: float, z: float) -> float:
	return _park_ground.height(x, z)


func _park() -> void:
	once(func() -> void:
		terrain(-160, -88, -125, -60, 3.0, _park_height, _park_paint)
		_park_ground = land
		terrain(88, 160, 60, 125, 3.0, func(x: float, z: float) -> float: return _park_height(-x, -z),
				func(place: Vector3, up: Vector3) -> String: return _park_paint(Vector3(-place.x, place.y, -place.z), up)))
	# The pavilion on the mound: thick round pillars and a dome of copper.
	var top := _lawn(MOUND.x, MOUND.y)
	lathe(at(MOUND.x, top, MOUND.y), [Vector2(4.6, -0.6), Vector2(4.6, 0.18)], 8, "concrete")
	for i in 8:
		var turn := TAU * (i + 0.5) / 8.0
		column(MOUND.x + sin(turn) * 3.9, MOUND.y + cos(turn) * 3.9, top + 0.18, top + 3.2, 0.5, "pale")
	overhead = true
	lathe(at(MOUND.x, top, MOUND.y), [Vector2(4.7, 3.2), Vector2(4.7, 3.7)], 8, "pale")
	hollow(SHED, func() -> void: lathe(at(MOUND.x, top, MOUND.y), [Vector2(4.4, 3.7), Vector2(3.6, 4.9), Vector2(1.6, 5.8), Vector2(0.2, 6.2)], 8, "green"))
	overhead = false
	hollow(TIN, func() -> void: lathe(at(MOUND.x, top + 0.18, MOUND.y), [Vector2(0.7, 0.0), Vector2(0.5, 1.0), Vector2(0.36, 1.1), Vector2(0.24, 2.2)], 8, "dark"))
	# The bandstand.
	var b := Vector2(-98, -106)
	var floor_y := _lawn(b.x, b.y)
	hollow(BOARD, func() -> void: lathe(at(b.x, floor_y, b.y), [Vector2(4.2, -0.6), Vector2(4.2, 0.3)], 8, "plank"))
	for i in 8:
		var turn := TAU * (i + 0.5) / 8.0
		post(b.x + sin(turn) * 4.0, floor_y + 0.3, b.y + cos(turn) * 4.0, 2.8, 0.16, "red")
		if i % 2 == 0:
			var a := Vector3(b.x + sin(turn) * 4.0, floor_y + 0.3, b.y + cos(turn) * 4.0)
			var n := Vector3(b.x + sin(turn + TAU / 8.0) * 4.0, floor_y + 0.3, b.y + cos(turn + TAU / 8.0) * 4.0)
			block(at((a.x + n.x) * 0.5, floor_y + 0.8, (a.z + n.z) * 0.5, rad_to_deg(atan2(n.x - a.x, n.z - a.z))), Vector3(0.06, 1.0, a.distance_to(n)), "plank")
	overhead = true
	hollow(SHED, func() -> void: lathe(at(b.x, floor_y, b.y), [Vector2(4.9, 3.05), Vector2(4.9, 3.2), Vector2(0.4, 4.9), Vector2(0.1, 5.6)], 8, "red"))
	overhead = false
	# The keeper's house.
	_cover(-157.65, -148.35, -81.65, -72.35, 0.02, "tiles")
	fill(-158, -148, -0.8, 0.02, -82, -72, "cement")
	storey(-158, -148, -82, -72, 0.0, 3.0, "pale", {"w": [], "e": [door(-79.0, 1.8), win(-75.0, 2.0)], "n": [win(-154.6, 2.0), door(-150.6, 1.8)], "s": [win(-151.2, 2.4)]}, 0.35, "green")
	gable(-158, -148, -82, -72, 3.0, 2.2, true, "red", "pale")
	partition_z(-153.4, -81.65, -72.35, 0.0, 3.0, "teal", [door(-76.0, 1.8)])
	table(-150.6, 0.05, -77.0, 1.6)
	lockers(-156.6, 0.05, -81.0, 2.0, 0, "green", 1.8)
	strip_light(-151.0, 3.0, -77.0, true)
	# Hedges, trees, benches and boulders.
	for h: Array in [[-94.0, -62.4, 9.0, 0], [-108.0, -62.4, 10.0, 0], [-122.0, -62.4, 8.0, 0], [-140.0, -62.6, 8.0, 0], [-90.0, -76.0, 10.0, 90], [-90.0, -104.0, 10.0, 90], [-118.0, -104.0, 7.0, 20], [-117.0, -110.0, 7.0, 20], [-101.0, -90.0, 6.0, 75], [-134.0, -82.0, 7.0, 100], [-147.0, -88.0, 6.0, 30], [-126.0, -117.0, 9.0, 0], [-144.0, -118.0, 8.0, 10]]:
		hedge(h[0], _lawn(h[0], h[1]) - 0.2, h[1], h[2], h[3], 1.5)
	for t: Array in [[-94, -68], [-97, -82], [-104, -88], [-119, -88], [-130, -66], [-137, -74], [-146, -66], [-120, -76], [-130, -90], [-150, -92], [-154, -106], [-128, -110], [-136, -120], [-112, -118], [-102, -120], [-92, -112], [-150, -118], [-114, -66]]:
		if int(absf(t[0] + t[1])) % 3 == 0:
			pine(t[0], _lawn(t[0], t[1]) - 0.1, t[1], 8.0, 4.4)
		else:
			tree(t[0], _lawn(t[0], t[1]) - 0.1, t[1], 7.4 + (int(absf(t[0])) % 3), 5.4, t[1])
	for r: Array in [[-103, -76, 2.6, 1.4], [-116, -84, 3.0, 1.6], [-110, -71.4, 2.4, 1.2], [-146, -108, 3.4, 1.8], [-131, -104, 3.2, 1.7], [-124, -101, 2.6, 1.3], [-155, -89, 3.0, 1.7]]:
		rock(r[0], _lawn(r[0], r[1]) - 0.2, r[1], r[2], r[3], r[0] * 9.0)
	for p: Array in [[-104.6, -70.2, 200], [-124.6, -84.0, 100], [-101.6, -97.8, 0], [-137.0, -66.4, 0], [-91.6, -96.6, 0], [-109.4, -104.0, 90]]:
		bench(p[0], _lawn(p[0], p[1]), p[1], p[2], 2.4)
	for b2: Array in [[-107.0, -88.4], [-126.0, -74.0], [-142.0, -86.0], [-95.0, -99.0]]:
		bush(b2[0], _lawn(b2[0], b2[1]) - 0.1, b2[1], 2.2)
	# An ice-cream van that never got away, and the gardeners' things.
	vehicle("van", Vector3(-96.4, _lawn(-96.4, -73.0) - 0.04, -73.0), 120.0, "sky")
	vehicle("cart", Vector3(-134.0, _lawn(-134, -112.6) - 0.05, -112.6), 60.0, "wood")
	logs(-122.6, _lawn(-122.6, -122.0), -122.0, 80)
	crates(-144.6, _lawn(-144.6, -74.6), -74.6, 20)
	stall(-114.6, _lawn(-114.6, -99.4), -99.4, 0, "yellow")
	for p: Array in [[-119.4, -72.6, 0], [-103.0, -99.4, 180]]:
		street_lamp(p[0], _lawn(p[0], p[1]), p[1], p[2], 4.2)
	street_lamp(-88.0, 0, -86.0, 90)


# ------------------------------------------------------------------ the city beyond

func _skyline() -> void:
	for t: Array in [[-125, -98, 27, "wall"], [-97, -66, 38, "concrete"], [-65, -30, 21, "cement"], [-29, 2, 32, "wall"], [3, 32, 24, "concrete"], [33, 70, 41, "cement"], [71, 98, 28, "slate"], [99, 125, 35, "concrete"]]:
		tower_block(-176, -160.5, t[0], t[1], 0, t[2], t[3], "e")
	for t: Array in [[-160, -130, 31, "cement"], [-129, -102, 24, "concrete"], [-101, -70, 40, "wall"], [-69, -38, 22, "concrete"], [-37, 0, 30, "cement"]]:
		tower_block(t[0], t[1], 125, 140, 0, t[2], t[3], "s")
	for t: Array in [[-160, -124, 26, "concrete"], [-123, -92, 34, "wall"], [-91, -56, 23, "cement"], [-55, -28, 39, "slate"], [-27, 0, 26, "wall"]]:
		tower_block(t[0], t[1], -140, -125, 0, t[2], t[3], "n")


# ------------------------------------------------------------------ the lamps

func _lamps() -> void:
	var warm := Color(1.0, 0.74, 0.44)
	var tube := Color(1.0, 0.9, 0.72)
	# [where, how far, how bright, colour]. The renderer takes 32 at a time in view, so
	# there are no more than that on the whole map, the twins counted.
	for l: Array in [
			# Below ground.
			[Vector3(-64, -2.0, 0), 27.0, 15.0, tube],
			[Vector3(-20, -4.6, 0), 21.0, 7.0, tube],
			[Vector3(-36, -1.1, 6), 20.0, 4.4, tube],
			[Vector3(-12, -1.1, -9), 20.0, 4.4, tube],
			[Vector3(-60, -1.2, -62), 34.0, 8.0, tube],
			# The hall.
			[Vector3(-44, 8.4, 0), 32.0, 12.0, warm],
			[Vector3(-14, 8.4, 0), 32.0, 12.0, warm],
			[Vector3(-28, 3.9, 21.4), 24.0, 5.0, warm],
			# The quarter.
			[Vector3(-32, 7.4, 84), 34.0, 14.0, warm],
			[Vector3(-62, 4.0, 82), 26.0, 5.0, warm],
			[Vector3(-40, 4.0, 117), 24.0, 5.0, warm],
			[Vector3(-50, 8.6, -92), 30.0, 11.0, tube],
			[Vector3(-19, 3.6, -82), 18.0, 5.0, warm],
			[Vector3(-19, 3.6, -101), 16.0, 4.6, warm],
			[Vector3(-118, 2.6, 82), 26.0, 5.0, tube],
			[Vector3(MOUND.x, 6.0, MOUND.y), 24.0, 5.0, warm]]:
		light_up(l[0], l[1], l[2], l[2], l[3])


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-50, 0, 0))
	hotspot(Vector3(-28, 0, 12))
	hotspot(Vector3(-20, GALLERY, 19))
	hotspot(Vector3(0, GALLERY, 6))
	hotspot(Vector3(-26, CONCOURSE, 9))
	hotspot(Vector3(-12, PLATFORM, 3))
	hotspot(Vector3(-56, PLATFORM, LINE))
	hotspot(Vector3(-79, PLATFORM, -LINE))
	hotspot(Vector3(-60, PLATFORM, 21))
	hotspot(Vector3(-113, BED, 0.0 - 2.0))
	hotspot(Vector3(-113, 0, 1))
	hotspot(Vector3(-28, 0, 92))
	hotspot(Vector3(-58, GALLERY, 70))
	hotspot(Vector3(-40, GALLERY, 118))
	hotspot(Vector3(-52, 0, -88))
	hotspot(Vector3(-64, GALLERY, -82))
	hotspot(Vector3(-57, -4, -77))
	hotspot(Vector3(-19, 0, -88))
	hotspot(Vector3(-19, 4.5, -90))
	hotspot(Vector3(-20, 7.9, -95))
	hotspot(Vector3(-120, 0, 31))
	hotspot(Vector3(-100, 3.6, -26))
	hotspot(Vector3(-116, DECKS[1], 86))
	hotspot(Vector3(-112, DECKS[2], 84))
	hotspot(Vector3(-122, 0, 109))
	hotspot(Vector3(MOUND.x + 2.4, _lawn(MOUND.x, MOUND.y) + 0.18, MOUND.y))
	hotspot(Vector3(-104, _lawn(-104, -96), -96))

	point_spot(Vector3(-40, 0, 90)) # the square
	point_spot(Vector3(-49, 0, -98)) # the sorting hall
	point_spot(Vector3(-46, 0, 12)) # the west end of the hall
	point_spot(Vector3(-44, PLATFORM, 0)) # the island
	point_spot(Vector3(-19, 0, -76)) # the hotel
	point_spot(Vector3(-20, CONCOURSE, 9)) # the concourse
	point_spot(Vector3(-14, 0, 14.8)) # the hall
	point_spot(Vector3(-22, GALLERY, 110)) # the picture house
	hill_spot(Vector3(-5, 0, -9))
	hill_spot(Vector3(-6, CONCOURSE, 7.6))
	once(func() -> void: hill_spot(Vector3(0, PLATFORM, 0)))
