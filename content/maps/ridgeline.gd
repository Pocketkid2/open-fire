extends PropMap
## Ridgeline: green hill country with a long rocky ridge across the middle of it.
##
## 344 x 280 m, shut in by steep wooded banks. The west half is described here; the
## east half is the same turned round, so what lies north for one team lies south
## for the other. Orange comes in at the west end, Blue at the east end.
##
##   middle     the ridge, from north to south in a long S. On its highest point the
##              ruins of a castle with two towers, from each of which stairs go down
##              through the rock to the railway tunnel underneath. North and south
##              of it a road goes over a pass, and beyond those lies a knoll with a
##              line of old bunkers and a mast
##   west       the quarry, cut into the foot of the ridge, with a gallery to the
##              tunnel; a signal box and a lime kiln on the other side of the line
##   north-west the hamlet: a street with an inn, a chapel with a tower to climb and
##              three houses. A cellar passage leads from the inn to the crypt
##   south-west the farm: a barn with a hayloft, a farmhouse, a cow shed and pens
##   between    the stream, right across from north to south, with a mill and a stone
##              bridge, the railway bridge and a ford
##   the rest   a wood with a logging camp in the north, hedged fields in the south
##
## Heights: the railway 0, the fields 0 to 3, the bed of the stream -3, the hamlet
## 1.6, the farm 1, the passes 6.6, the knolls 12, the castle 15.

const BALLAST := -0.1 ## the ground along the railway, in the quarry and the tunnel
const BED := -3.0
const HAMLET := 1.6
const CELLAR := -2.4
const FARM := 1.0
const PASS := 6.6
const KNOLL := 12.0
const CASTLE := 15.0
const PORTAL := -26.0 ## where the tunnel begins
const UPSTAIRS := 3.3
const FLIGHT := 1.7

const STREAM := [Vector2(-70, 150), Vector2(-84, 112), Vector2(-97, 82), Vector2(-94, 56), Vector2(-95, 40), Vector2(-97, 18), Vector2(-95, 0), Vector2(-99, -26), Vector2(-92, -54), Vector2(-95, -88), Vector2(-106, -118), Vector2(-104, -150)]
## The road past the mill to the hamlet and over the northern pass, and the one
## through the ford to the farm and over the southern one. Each comes down on the
## other side as the other.
const ROAD_NORTH := [Vector2(-154, 20), Vector2(-138, 22), Vector2(-116, 40), Vector2(-108, 44), Vector2(-82, 44), Vector2(-74, 56), Vector2(-79, 72), Vector2(-76, 86), Vector2(-30, 86), Vector2(-16, 68), Vector2(0, 56)]
const ROAD_SOUTH := [Vector2(-154, -21), Vector2(-138, -24), Vector2(-118, -46), Vector2(-104, -52), Vector2(-80, -52), Vector2(-60, -60), Vector2(-54, -72), Vector2(-52, -92), Vector2(-46, -92), Vector2(-28, -86), Vector2(-26, -66), Vector2(-12, -48), Vector2(0, -56)]
const PATHS := [
	[Vector2(-3, -16), Vector2(-9, -32), Vector2(-12, -48), Vector2(-4, -70), Vector2(0, -78)],
	[Vector2(0, 78), Vector2(-6, 90), Vector2(-10, 100), Vector2(-26, 96), Vector2(-34, 86)],
	[Vector2(-72, 50), Vector2(-68, 24), Vector2(-68, -26), Vector2(-62, -46), Vector2(-60, -60)],
	[Vector2(-116, 40), Vector2(-122, 62), Vector2(-124, 84), Vector2(-104, 104), Vector2(-86, 104), Vector2(-76, 88)],
]
## Fields: [x0, x1, z0, z1, what grows there].
const FIELDS := [
	[-150, -112, -88, -58, "barley"], [-150, -112, -122, -92, "dirt"], [-84, -36, 10, 40, "meadow"],
]

const PLOTS := [
	[-74, -56, -38, -12, BALLAST, 9],
	[-113.6, -104, 53, 70, 1.2, 4],
	[-114, -106, 39, 49, 0.9, 5],
	[-84, -76, 39, 49, 0.9, 5],
	[-104, -82, -57, -47, -1.0, 6],
	[-80, -26, 63, 117, HAMLET, 9],
	[-84, -28, -116, -62, FARM, 9],
	[-144, -118, 78, 104, 2.2, 9],
	[-50, -30, 14, 34, 1.4, 6],
	[-81, -72, 6, 16, 0.3, 4],
	[-140, -115, 1, 15, 0.0, 6],
	[-18, -6, -54, -42, PASS, 9],
	[6, 18, 42, 54, PASS, 9],
	[-21, 2, 90, 111, KNOLL, 10],
	[-2, 21, -111, -90, KNOLL, 10],
	[-18, 18, -16, 16, CASTLE, 16],
	[-156, -140, -36, 36, BALLAST, 8],
	[-140, -115, -42, -26, 0.4, 6],
	[-176, -160, -33, 33, -0.6, 3],
]


func build() -> void:
	display_name = "Ridgeline"
	twin = TURNED
	twin_colors = {"orange": "blue"}
	edges(-172, 172, -140, 140, -8.0)
	_ground()
	_base()
	_railway()
	_tunnel()
	_castle()
	_pass()
	_knoll()
	_quarry()
	_bridge()
	_mill()
	_hamlet()
	_chapel()
	_cellars()
	_farm()
	_meadow()
	_fields()
	_wood()
	_trees()
	_places()

	# Early on a clear morning in June, with a little mist left in the valley.
	mood = DayLight.new()
	mood.own_hour = 8.4
	mood.sun_angles = Vector3(-37.0, 62.0, 0.0)
	mood.sun_color = Color(1.0, 0.93, 0.78)
	mood.sun_energy = 0.84
	mood.sky_top = Color(0.2, 0.42, 0.78)
	mood.sky_horizon = Color(0.82, 0.88, 0.92)
	mood.ground_bottom = Color(0.2, 0.26, 0.14)
	mood.ambient_color = Color(0.95, 0.93, 0.84)
	mood.ambient_sky = 0.4
	mood.ambient_energy = 0.52
	mood.fog_color = Color(0.74, 0.83, 0.9)
	mood.fog_density = 0.0008
	mood.shadow_distance = 90.0
	mood.shadow_bias = 0.04
	mood.shadow_normal_bias = 0.8


# ------------------------------------------------------------------ the ground

## Where the crest of the ridge is, and how high.
static func _crest(z: float) -> float:
	return 13.0 * sin(z * 0.04)


static func _crest_high(z: float) -> float:
	return PASS + 8.4 * exp(-pow(z / 24.0, 2.0)) + 5.4 * exp(-pow((absf(z) - 100.0) / 20.0, 2.0))


## The hills are the same turned round (only cosines), so the halves meet by themselves.
func _height(x: float, z: float) -> float:
	var y := 1.5 + 1.2 * cos(x * 0.045 + z * 0.032) + 0.8 * cos(x * 0.022 - z * 0.06) + 0.35 * cos(x * 0.13) * cos(z * 0.12)
	var up := 1.0 - minf(absf(x - _crest(z)) / 33.0, 1.0)
	y = lerpf(y, maxf(_crest_high(z) + 0.5 * cos(x * 0.3) * cos(z * 0.27), y), smoothstep(0.0, 0.86, up))
	# The railway, level all the way to the cutting before the tunnel.
	y = lerpf(y, lerpf(BALLAST, y, smoothstep(5.0, 15.0, absf(z))), smoothstep(-44.0, -56.0, x))
	# The lane to the ford lies between its banks.
	var lane := off_line(x, z, [Vector2(-140, -25), Vector2(-118, -46), Vector2(-104, -52)])
	y -= 1.5 * (1.0 - smoothstep(2.6, 6.4, lane)) * smoothstep(-142.0, -130.0, x)
	y = lerpf(BED, y, smoothstep(3.0, 14.0, off_line(x, z, STREAM)))
	y = levelled(y, x, z, PLOTS)
	# The banks all round.
	y += (15.0 + 1.6 * sin(x * 0.08)) * clampf((absf(z) - 128.0) / 8.0, 0.0, 1.0)
	if absf(z) > 33.0:
		y += (13.5 + 1.5 * sin(z * 0.1)) * clampf((-160.0 - x) / 8.0, 0.0, 1.0)
	elif x < -176.0:
		y = 11.0
	return y


func _color(p: Vector3, up: Vector3) -> String:
	if up.y < 0.72:
		return "rock"
	if absf(p.z) < 3.4 and p.x < -20.0 and p.x > -153.0 and p.y > -1.0:
		return "gravel"
	var wet := off_line(p.x, p.z, STREAM)
	if wet < 5.0 and p.y < BED + 0.45:
		return "water"
	if wet < 8.0 and p.y < BED + 1.3 or beyond(p.x, p.z, -101, -84, -55, -49) == 0.0:
		return "gravel"
	if beyond(p.x, p.z, -62, -18, -41, -12) == 0.0 and up.y > 0.97 and (p.y < 0.3 or absf(p.y - LEDGE) < 0.2):
		return "gravel"
	if beyond(p.x, p.z, -68, -30, 83, 89.4) == 0.0:
		return "paving"
	for line: Array in [ROAD_NORTH, ROAD_SOUTH]:
		if off_line(p.x, p.z, line) < 2.7:
			return "dirt"
	for line: Array in PATHS:
		if off_line(p.x, p.z, line) < 1.9:
			return "dirt"
	if beyond(p.x, p.z, -62, -44, -100, -82) == 0.0 or beyond(p.x, p.z, -140, -121, 82, 100) == 0.0:
		return "dirt"
	for f: Array in FIELDS:
		if beyond(p.x, p.z, f[0], f[1], f[2], f[3]) == 0.0:
			return f[4]
	if up.y < 0.82:
		return "heath" if p.y < 9.0 else "rock"
	if p.y > 5.5:
		return "heath" if cos(p.x * 0.3) + sin(p.z * 0.24) > -0.3 else "grass"
	return "meadow" if sin(p.x * 0.09 + 1.0) + sin(p.z * 0.11) > 0.2 else "grass"


const LEDGE := 5.0 ## the upper floor of the quarry

func _ground() -> void:
	paint("barley", Color(0.44, 0.37, 0.09), Surface.GROUND)
	paint("heath", Color(0.23, 0.23, 0.09), Surface.GROUND)
	var pits := [
		# The cutting to the tunnel.
		[-48.0, PORTAL, -5.0, 5.0, BALLAST],
		# The quarry, its upper ledge and the mouth of the gallery.
		[-58.0, -28.0, -40.0, -12.0, BALLAST],
		[-28.0, -20.0, -21.0, -12.0, BALLAST],
		[-28.0, -20.0, -40.0, -21.0, LEDGE],
		# The trench along the bunkers.
		[-11.8, -9.4, 90.0, 110.0, func(_x: float, z: float) -> float: return KNOLL - 1.4 * clampf((10.0 - absf(z - 100.0)) / 5.0, 0.0, 1.0)],
	]
	var holes := [
		[PORTAL, PORTAL + Terrain.LEAN, -5.0, 5.0],
		[-23.0, -20.0, -12.0, -12.0 + Terrain.LEAN],
		[-12.2, -7.8, 4.4, 13.0],
		[-70.4, -64.2, 67.35, 69.25],
		[-40.25, -38.35, 99.8, 105.9],
	]
	terrain(-190, 190, -155, 155, 5.0, _height, _color, pits, holes)


## The lowest ground along a piece of something that stands on it, and how much
## higher the highest is.
func _foot(ax: float, az: float, bx: float, bz: float) -> Vector2:
	var low := INF
	var high := -INF
	for i in 5:
		var y := ground(lerpf(ax, bx, i * 0.25), lerpf(az, bz, i * 0.25))
		low = minf(low, y)
		high = maxf(high, y)
	return Vector2(low, high - low)


## A hedge from one place to another, up hill and down.
func hedgerow(ax: float, az: float, bx: float, bz: float, high := 1.5, thick := 1.0) -> void:
	_along(ax, az, bx, bz, func(x: float, z: float, long: float, yaw: float, foot: Vector2) -> void:
		hedge(x, foot.x, z, long, yaw, high + foot.y, thick))


## A thick low wall, the same way.
func field_wall(ax: float, az: float, bx: float, bz: float, high := 1.1, color := "concrete") -> void:
	_along(ax, az, bx, bz, func(x: float, z: float, long: float, yaw: float, foot: Vector2) -> void:
		var tall := high + foot.y + 0.5
		block(at(x, foot.x - 0.5 + tall * 0.5, z, yaw), Vector3(long, tall, 0.45), color))


## As in PropMap, of larger sacks: there are many here, and seen from far away.
func sandbags(x: float, y: float, z: float, long: float, yaw := 0.0, high := 0.9) -> void:
	var here := at(x, y, z, yaw)
	var rows := maxi(roundi(high / 0.3), 2)
	block(here * at(0, high * 0.5 - 0.1, 0), Vector3(long, high + 0.2, 0.55), "sack")
	var n := maxi(roundi(long / 0.85), 1)
	for i in rows:
		for k in n:
			var from := (k + (0.62 if i % 2 else 0.38)) * long / n - long * 0.5
			detail(here * at(from, (i + 0.5) * high / rows, 0), Vector3(long / n - 0.06, high / rows * 0.86, 0.72 - 0.12 * i / rows), "sack")


func _along(ax: float, az: float, bx: float, bz: float, piece: Callable) -> void:
	var a := Vector2(ax, az)
	var b := Vector2(bx, bz)
	var n := maxi(roundi(a.distance_to(b) / 5.0), 1)
	var yaw := rad_to_deg(atan2(az - bz, bx - ax))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var m := (p + q) * 0.5
		piece.call(m.x, m.y, p.distance_to(q), yaw, _foot(p.x, p.y, q.x, q.y))


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-172, -156, -30, 30, 5.0,
			[door(-21, 3.0, 2.8), door(1, 3.4, 2.8), door(20, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(11, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "cement", "roof": "olive", "trim": "orange"})
	for z in [-26.0, -18.0, -3.0, 4.0, 18.0, 26.0]:
		lockers(-171.6, 0, z, 3.0, 90.0, "orange")
	crates(-162, 0, -27.6)
	crates(-162, 0, 27.8, 180.0)
	bench(-167, 0, 0, 90.0, 3.0)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-168.0, -163.5]:
			spawn_to(x, z, -159.0, -10.0 if z < 0.0 or (z == 0.0 and x < -165.0) else 11.0, 0.0)
	# In front of it: a platform with a goods shed, and walls that hide the doors.
	for z in [-21.0, 20.0]:
		fill(-147.4, -146.7, -0.6, 2.5, z - 3.4, z + 3.4, "concrete")
		fill(-147.5, -146.6, 2.5, 2.65, z - 3.5, z + 3.5, "orange")
	wagon("box", -144.5, 0, 0, 90, "orange", 9.0)
	fill(-150.6, -149.9, -0.4, 1.1, -1.5, 1.5, "red")
	vehicle("truck", Vector3(-150, BALLAST, -30), 68.0, "olive")
	vehicle("lorry", Vector3(-141, BALLAST, 31), 100.0, "green")
	vehicle("pickup", Vector3(-150.4, BALLAST, 11.0), 12.0, "orange")
	container(-140.5, BALLAST, -14.5, 84.0, "orange")
	drums(-152.6, BALLAST, -11.0, 20.0, ["red", "navy", "red", "navy"])
	pallet(-137.8, BALLAST, -9.4, 12, 1.3)
	pallet(-136.0, BALLAST, -8.2, 80, 0.9, "teal")
	sandbags(-137.4, BALLAST, 15.0, 3.6, 90.0, 1.2)
	sandbags(-138.0, BALLAST, -24.6, 3.6, 70.0, 1.2)
	# The goods shed on its platform.
	hollow(SHED, func() -> void:
		storey(-136, -122, 5.4, 12.6, 0.9, 3.4, "green", {
			"w": [door(9.0, 2.2, 2.6)], "e": [door(8.6, 2.2, 2.6)],
			"s": [door(-129, 3.4, 2.7), win(-133.8, 2.2, 2.2, 1.0), win(-124.2, 2.2, 2.2, 1.0)],
			"n": [win(-132, 2.4, 2.4, 1.2), win(-126, 2.4, 2.4, 1.2)]}, 0.16))
	fill(-138.6, -119.4, -0.6, 0.9, 3.2, 12.8, "concrete")
	gable(-136, -122, 5.4, 12.6, 4.3, 1.7, true, "red", "green")
	ramp(Vector3(-142.6, BALLAST, 8.0), Vector3(-138.6, 0.9, 8.0), 4.0, "steel", 0.2)
	ramp(Vector3(-115.4, ground(-115.4, 8.0), 8.0), Vector3(-119.4, 0.9, 8.0), 4.0, "steel", 0.2)
	crates(-134.2, 0.9, 10.8, 0)
	crate(-124.0, 0.9, 11.2, 1.1, 1.1, 6, "plank")
	rack(-129.0, 0.9, 12.0, 5.0, 0, 2.4, 0.8, "yellow", 2)
	strip_light(-129, 4.3, 9.0)
	street_lamp(-140.0, BALLAST, 5.0, 180)
	sign_post(-118.0, ground(-118, 4.4), 4.4, 180, "yellow", 1.6, 0.5)
	lookout(-146, 10, -42, -114)


# ------------------------------------------------------------------ the railway

## A track along X. Its sleepers are only painted on: there are hundreds.
func _line(x0: float, x1: float, z: float) -> void:
	for s in [-0.72, 0.72]:
		detail(at((x0 + x1) * 0.5, 0.0, z + s), Vector3(x1 - x0, 0.24, 0.08), "steel")
	var n := roundi((x1 - x0) / 1.0)
	for i in n:
		var x := x0 + (i + 0.5) * (x1 - x0) / n
		marking(Vector3(x, 0.0 if x > -109.0 and x < -82.0 else -0.05, z), 0.3, 2.3, "timber")


func _railway() -> void:
	_line(-149, 0, 0)
	# The bridge: a trough of steel plates, open at both ends.
	fill(-108.5, -82.5, -0.55, 0.0, -3.0, 3.0, "dark")
	hollow(SHED, func() -> void:
		for z in [-3.06, 3.06]:
			fill(-107.4, -83.6, -0.75, 1.05, z - 0.08, z + 0.08, "teal"))
	for x in [-106.0, -101.5, -97.0, -92.5, -88.0, -84.6]:
		for z in [-3.18, 3.18]:
			detail(at(x, 0.15, z), Vector3(0.14, 1.8, 0.1), "teal")
	for x in [-103.4, -87.4]:
		fill(x - 0.6, x + 0.6, BED - 1.0, -0.55, -2.6, 2.6, "concrete")
	wagon("open", -98.5, 0, 0, 90, "green")
	wagon("tank", -118.0, 0, 0, 90, "navy", 9.0)
	wagon("box", -72.0, 0, 0, 90, "red")
	locomotive(-37.6, 0, 0, -90, "yellow")

	# The signal box, glazed all round upstairs.
	var y := 0.3 + 0.15
	var top := y + 3.1
	slab(-81, -73, 7.4, 13.4, y, "cement", 0.6)
	storey(-81, -73, 7.4, 13.4, y, 2.8, "concrete", {"w": [win(10.4, 1.4)], "e": [door(11.8)], "s": [win(-77, 2.4)], "n": []}, 0.35)
	slab(-81.3, -72.7, 7.1, 13.7, top, "concrete", 0.3)
	hollow(SHED, func() -> void:
		storey(-81.2, -72.8, 7.2, 13.6, top, 2.6, "red", {
			"w": [win(10.4, 4.6, 2.2, 1.0)], "e": [win(9.6, 3.2, 2.2, 1.0), door(12.4)],
			"s": [win(-77, 7.0, 2.2, 1.0)], "n": [win(-75.6, 3.0, 2.2, 1.0)]}, 0.16))
	gable(-81.2, -72.8, 7.2, 13.6, top + 2.6, 1.4, true, "dark", "red")
	flight(Vector3(-71.6, ground(-71.6, 6.0) + 0.02, 6.4), Vector3(-71.6, top, 11.4), 1.8, "steel", "steel")
	fill(-72.7, -70.6, top - 0.2, top, 11.4, 13.6, "steel")
	rail_z(-70.66, 11.4, 13.6, top, "plank")
	rail_x(13.54, -72.7, -70.72, top, "plank")
	post(-70.9, 0.2, 13.2, 3.0, 0.2, "steel")
	lockers(-79.6, top, 13.1, 1.8, 180, "steel", 1.9)
	counter(-77.0, top, 8.2, 4.6, 0, "green", 0.9, 0.6)
	table(-78.6, y, 12.4, 1.8)
	crate(-80.0, y, 8.4, 0.9, 0.9, 6)
	strip_light(-77, top + 2.6, 10.4, true, 9.0, 0.4, 1.2)
	# A signal and what lies along the line.
	for p: Array in [[-86.0, 4.6, 5.6], [-53.0, -4.4, 5.2]]:
		var g := ground(p[0], p[1])
		post(p[0], g, p[1], p[2], 0.16, "dark")
		detail(at(p[0], g + p[2] - 0.5, p[1] + 0.5), Vector3(0.06, 0.24, 1.1), "red")
	crates(-66.8, ground(-66.8, 5.2), 5.2, 10, false)
	reel(-88.6, ground(-88.6, 6.0), 6.0, 40)
	pallet(-111.4, ground(-111.4, -5.0), -5.0, 85, 0.8, "timber")
	fill(-58.0, -54.0, -0.3, 0.9, 3.4, 4.6, "timber")


# ------------------------------------------------------------------ under the ridge

func _tunnel() -> void:
	var y := BALLAST
	var roof := 5.2
	once(func() -> void:
		slab(PORTAL, -PORTAL, -4.0, 4.0, y, "gravel", 0.4)
		overhead = true
		fill(PORTAL, -PORTAL, roof, roof + 0.5, -4.4, 4.4, "wall")
		overhead = false)
	# With the foot of the tower's stairs in one wall, and the gallery in the other.
	wall_x(4.2, PORTAL, -PORTAL, y - 0.4, roof, "wall", [[-11.1, 1.9, 3.0], [21.5, 2.6, 3.2]], 0.4)
	fill(-12.05, -10.15, y - 0.4, y, 4.0, 4.4, "slate")
	fill(20.2, 22.8, y - 0.4, y, 4.0, 4.4, "slate")
	# The portal.
	for z in [-4.9, 4.9]:
		fill(PORTAL - 0.8, PORTAL + 0.1, y - 0.4, 10.6, z - 0.9, z + 0.9, "concrete")
	fill(PORTAL - 0.8, PORTAL + 0.3, roof, 10.6, -4.0, 4.0, "concrete")
	fill(PORTAL - 1.0, PORTAL + 0.3, 10.6, 11.1, -6.1, 6.1, "pale")
	fill(PORTAL - 1.0, PORTAL - 0.8, roof + 0.6, roof + 1.0, -5.8, 5.8, "pale")
	# Lamps, a wagon, and what the navvies left.
	wagon("box", -17.6, 0, -0.4, 90, "teal", 9.0)
	crates(-24.2, y, 2.8, 0)
	crates(-6.4, y, -3.0, 90)
	fill(-3.6, -0.8, y, y + 1.0, 2.6, 3.8, "timber")
	reel(-9.0, y, 1.8, 80)
	rock(-1.6, y - 0.1, -3.0, 2.2, 1.4, 20)
	drum(-23.4, y, -3.2, "red")
	for x in [-21.0, -4.0]:
		strip_light(x, roof, 0.0, true, 12.0, 0.85, 1.1)

	# The gallery from the quarry.
	for x in [-23.15, -19.85]:
		fill(x - 0.15, x + 0.15, y - 0.4, 4.0, -12.5, -4.4, "wall")
	slab(-23.0, -20.0, -12.0, -4.4, y, "gravel", 0.4)
	overhead = true
	fill(-23.3, -19.7, 3.1, 3.7, -12.0, -4.4, "wall")
	overhead = false
	fill(-23.9, -23.0, y - 0.4, 3.9, -12.9, -11.9, "timber")
	fill(-20.0, -19.3, y - 0.4, 3.9, -12.9, -11.9, "timber")
	fill(-24.1, -19.1, 3.1, 4.0, -12.8, -11.7, "timber")
	# The rock over its mouth, where the hill has a hole.
	fill(-23.2, -19.8, 4.0, maxf(ground(-23.0, -11.8), ground(-20.0, -11.8)) + 0.3, -12.3, -11.6, "wall")
	wall_lamp(-21.5, 2.7, -5.2, 180, 8.0, 0.9, 0.6)

	# The stairs up to the tower, in a shaft of their own.
	stairwell(Vector3(-11.1, y, 6.0), [y, 3.7, 7.5, 11.3, CASTLE + 0.15], 5.2, 1.9, 2.2, 1, "steel", "steel")
	for i in 3:
		var at_z := [11.2, 4.4, 11.2][i] as float
		fill(-12.2, -7.8, [3.7, 7.5, 11.3][i] - 0.2, [3.7, 7.5, 11.3][i], at_z, at_z + [1.8, 1.6, 1.8][i], "steel")
	slab(-12.2, -7.8, 4.4, 13.0, y, "slate", 0.4)
	for x in [-12.4, -7.6]:
		fill(x - 0.2, x + 0.2, y - 0.4, CASTLE - 0.45, 4.4, 13.4, "wall")
	fill(-12.2, -7.8, y - 0.4, CASTLE - 0.45, 13.0, 13.4, "wall")
	fill(-12.2, -7.8, roof + 0.5, CASTLE - 0.45, 4.0, 4.4, "wall")
	wall_lamp(-10.0, 7.0, 12.96, 180, 12.0, 1.0, 0.8)


# ------------------------------------------------------------------ the castle

func _castle() -> void:
	var y := CASTLE + 0.15
	var first := y + 3.9
	var roof := first + 3.7
	# The north-west tower, over the stairs. Its twin stands in the south-east.
	slab(-17, -5.5, 3, 15, y, "cement", 0.6, [[-10.05, -7.8, 6.0, 11.7]])
	storey(-17, -5.5, 3, 15, y, 3.55, "concrete", {
		"w": [gap(9.0, 1.4, 2.4, 1.3)], "e": [door(13.1, 1.8, 2.4)],
		"s": [door(-13.6, 2.0, 2.5)], "n": [gap(-10.0, 1.4, 2.4, 1.3)]}, 0.8)
	guard([-10.05, -7.8, 6.0, 11.7], y, "steel", ["z0"])
	flight(Vector3(-15.25, y, 5.6), Vector3(-15.25, first, 11.2), 1.9, "steel", "steel", [1])
	slab(-17, -5.5, 3, 15, first, "cement", 0.35, [[-16.2, -14.18, 7.0, 11.2]])
	rail_z(-14.12, 6.9, 11.2, first, "plank")
	rail_x(6.94, -16.2, -14.18, first, "plank")
	storey(-17, -5.5, 3, 15, first, 3.4, "concrete", {
		"w": [gap(8.0, 1.8, 2.3, 1.0), gap(12.6, 1.4, 2.3, 1.0)], "e": [gap(8.0, 3.0, 3.0, 1.0)],
		"s": [gap(-14.0, 1.4, 2.3, 1.0), gap(-9.0, 2.6, 2.6, 1.0)], "n": [gap(-13.0, 1.4, 2.3, 1.0), gap(-9.0, 1.4, 2.3, 1.0)]}, 0.8)
	# The top, broken off on one side, with a ladder to it.
	slab(-17, -5.5, 3, 15, roof, "cement", 0.3, [[-8.0, -6.3, 11.6, 13.2]])
	ladder(Vector3(-8.0 + 0.04, first, 12.4), roof, Vector3.RIGHT, "steel")
	rail_x(11.54, -8.0, -6.3, roof, "steel")
	rail_x(13.26, -8.0, -6.3, roof, "steel")
	for b: Array in [[-17, -16.2, 3, 5.4, 1.9], [-17, -16.2, 5.4, 7.0, 1.0], [-17, -16.2, 7.0, 9.2, 1.9], [-17, -16.2, 9.2, 10.8, 1.0], [-17, -16.2, 10.8, 15, 2.4],
			[-16.2, -13.0, 14.2, 15, 2.4], [-13.0, -11.2, 14.2, 15, 1.0], [-11.2, -9.0, 14.2, 15, 1.9], [-9.0, -5.5, 14.2, 15, 1.0],
			[-6.3, -5.5, 9.4, 14.2, 1.0], [-6.3, -5.5, 3, 9.4, 1.0], [-16.2, -13.4, 3, 3.8, 1.9], [-13.4, -11.4, 3, 3.8, 1.0], [-11.4, -6.3, 3, 3.8, 1.4]]:
		fill(b[0], b[1], roof, roof + b[4], b[2], b[3], "concrete")
	crate(-11.4, y, 13.4, 0.9, 0.9, 8)
	crates(-8.6, first, 5.2, 0, false)
	wall_lamp(-13.0, y + 2.9, 14.14, 180, 9.0, 1.0, 0.7)
	wall_lamp(-11.0, first + 2.8, 14.14, 180, 9.0, 1.0)

	# The walls round the yard, higher here and lower there, with a gate in each of
	# the long ones.
	var foot := CASTLE - 1.2
	for w: Array in [
			[-17.6, -16.6, -15.6, -10, 3.4], [-17.6, -16.6, -10, -8.2, 1.0], [-17.6, -16.6, -8.2, -5.4, 2.2], [-17.6, -16.6, -5.4, -3.6, 1.0], [-17.6, -16.6, -3.6, -1.6, 2.2], [-17.6, -16.6, -1.6, 0.4, 1.0], [-17.6, -16.6, 0.4, 3, 3.0],
			[-5.5, -1.0, 14.4, 15.4, 3.2], [-1.0, 0.0, 14.2, 15.6, 4.2], [5.0, 6.0, 14.2, 15.6, 4.2], [6.0, 9.6, 14.4, 15.4, 2.6], [12.4, 14.4, 14.4, 15.4, 1.2], [14.4, 17.6, 14.4, 15.4, 3.4]]:
		fill(w[0], w[1], foot, CASTLE + w[4], w[2], w[3], "concrete" if w[4] < 4.0 else "wall")
	fill(-0.2, 5.2, CASTLE + 4.2, CASTLE + 5.2, 14.3, 15.5, "wall")
	# What is left of the great hall in the north-east corner of the yard.
	for w: Array in [[2.0, 2.8, 5.0, 8.4, 2.8], [2.8, 6.0, 4.6, 5.4, 1.1], [9.0, 12.6, 4.6, 5.4, 2.4], [12.6, 16.6, 4.6, 5.4, 1.1]]:
		fill(w[0], w[1], foot, CASTLE + w[4], w[2], w[3], "concrete")
	column(8.6, 9.6, CASTLE - 0.4, CASTLE + 2.6, 0.9, "pale")
	column(13.0, 9.6, CASTLE - 0.4, CASTLE + 1.2, 0.9, "pale")
	rock(9.4, CASTLE - 0.2, 12.4, 2.4, 1.3, 40)
	crates(15.0, CASTLE, 7.4, 90)
	# The yard.
	sandbags(-12.6, CASTLE, -4.6, 3.4, 90, 1.2)
	sandbags(-4.4, CASTLE, -6.6, 3.0, 10, 0.9)
	rock(-13.4, CASTLE - 0.2, -11.6, 3.0, 1.8, 70)
	drums(-15.4, CASTLE, -6.0, 90, ["navy", "red", "navy"])
	pallet(-8.6, CASTLE, -0.6, 30, 1.2)
	crates(-6.0, CASTLE, -11.8, 40)
	street_lamp(-4.6, CASTLE, 3.6, 120, 4.4)
	bench(-15.6, CASTLE, 1.2, 90)


# ------------------------------------------------------------------ over the ridge

## The southern pass. The northern one is its twin.
func _pass() -> void:
	var y := PASS
	field_wall(-20, -57, -13, -58.4, 1.5)
	field_wall(-7.6, -40, -3.4, -46, 1.2)
	field_wall(-19.6, -39.6, -14.6, -38.4, 1.2)
	sandbags(-18.2, y, -48.6, 4.0, 80, 1.2)
	sandbags(-6.4, y, -53.4, 3.6, 35, 1.2)
	dragon(-15.2, y, -52.0, 20)
	dragon(-9.0, y, -43.4, -30)
	vehicle("van", Vector3(-12.4, y, -40.4), 74.0, "sky")
	crates(-7.4, y, -47.6, 60)
	# A toll house from when somebody paid to come over.
	slab(-26.4, -20.2, -46.6, -39.4, y + 0.15, "cement", 2.4)
	storey(-26.4, -20.2, -46.6, -39.4, y + 0.15, 2.9, "pale", {"w": [win(-43, 2.0)], "e": [door(-41.4), win(-44.6, 1.4)], "s": [win(-23.4, 1.6)], "n": []}, 0.35)
	gable(-26.4, -20.2, -46.6, -39.4, y + 3.05, 1.6, false, "red", "pale")
	counter(-23.6, y + 0.15, -43.4, 2.4, 90)
	lockers(-24.6, y + 0.15, -40.1, 1.8, 180, "teal", 1.9)
	sign_post(-10.4, y, -51.8, 200, "yellow", 1.2, 0.4)
	street_lamp(-19.0, y, -41.0, 130, 4.6)
	rock(-2.0, ground(-2, -51) - 0.2, -51, 3.4, 2.2, 15)
	rock(-24.6, ground(-24.6, -52) - 0.2, -52, 3.6, 2.4, 50)


## The northern knoll: two bunkers joined by a trench, a mast and netting.
func _knoll() -> void:
	var y := KNOLL
	# One looks out over the hamlet, the other over the farm on the far side.
	for b: Array in [[-20.4, -13.4, 91.4, 98.6, "w"], [-7.6, -0.6, 99.4, 106.6, "e"]]:
		var x0: float = b[0]
		var x1: float = b[1]
		var z0: float = b[2]
		var z1: float = b[3]
		var middle := (x0 + x1) * 0.5
		var depth := (z0 + z1) * 0.5
		var front := [gap(z0 + 2.2, 2.0, 1.85, 1.25), gap(z1 - 2.2, 2.0, 1.85, 1.25)]
		var way := [door(z1 - 1.9 if b[4] == "w" else z0 + 1.9, 1.7)]
		slab(x0, x1, z0, z1, y + 0.1, "cement", 0.9)
		storey(x0, x1, z0, z1, y + 0.1, 2.5, "wall", {
			"w": front if b[4] == "w" else way, "e": way if b[4] == "w" else front,
			"s": [gap(middle, 2.0, 1.85, 1.25)], "n": [gap(middle, 2.0, 1.85, 1.25)]}, 0.7)
		slab(x0 - 0.2, x1 + 0.2, z0 - 0.2, z1 + 0.2, y + 3.1, "concrete", 0.5)
		sandbags(x0 + 0.9 if b[4] == "w" else x1 - 0.9, y + 3.1, depth, 5.0, 90, 0.9)
		crate(x1 - 1.6 if b[4] == "w" else x0 + 1.6, y + 0.1, z0 + 1.4 if b[4] == "w" else z1 - 1.4, 0.9, 0.9, 6)
		strip_light(middle, y + 2.6, depth, false, 8.0, 0.5, 1.0)
	# A bank of earth-filled bags to climb up on the roofs by.
	ramp(Vector3(-17.0, y, 104.4), Vector3(-17.0, y + 3.1, 98.8), 1.8, "steel", 0.16)
	ramp(Vector3(-4.0, y, 93.6), Vector3(-4.0, y + 3.1, 99.2), 1.8, "steel", 0.16)
	# The trench, with a steel cover over the middle of it.
	slab(-12.4, -8.6, 103.4, 107.4, y + 0.14, "steel", 0.14)
	slab(-12.4, -8.6, 98.0, 99.6, y + 0.14, "steel", 0.14)
	for z in [96.0, 102.0]:
		for side in [-1.0, 1.0]:
			detail(at(-10.6 + side * 1.19, y - 0.72, z), Vector3(0.06, 1.2, 2.6), "timber")
	for p: Array in [[-13.2, 105.6, 90], [-7.9, 93.6, 90], [-14.6, 90.4, 0]]:
		sandbags(p[0], y, p[1], 2.6, p[2], 0.6 if p[2] == 90 else 0.9)
	mast(-15.4, y, 108.6, 20.0, 1.8)
	machine(-18.6, y, 108.4, 1.8, 1.5, 1.3, 90, "olive")
	pipe(Vector3(-18.0, y + 0.2, 108.6), Vector3(-16.2, y + 0.2, 108.6), 0.08, "black")
	fence(Vector3(-21.6, ground(-21.6, 106), 106), Vector3(-21.6, ground(-21.6, 111), 111), 2.0)
	fence(Vector3(-21.6, ground(-21.6, 111), 111), Vector3(-12.6, ground(-12.6, 111), 111), 2.0)
	crates(-3.4, y, 109.0, 10)
	drums(-13.6, y, 100.0 - 1.0, 0, ["olive", "olive"])


# ------------------------------------------------------------------ the quarry

func _quarry() -> void:
	var y := BALLAST
	paint("stone", Color(0.4, 0.39, 0.37), Surface.CONCRETE)
	# Its own line to load on, and a hopper over it.
	_line(-70, -25, -17)
	wagon("open", -58.4, 0, -17, 90, "olive", 9.0)
	wagon("open", -29.8, 0, -17, 90, "red", 9.0)
	var top := y + 5.0
	hollow(PARTITION, func() -> void:
		for x in [-49.6, -44.4]:
			for z in [-19.8, -14.4]:
				strut(Vector3(x, y - 0.3, z), Vector3(x, top - 0.16, z), 0.3, "steel")
		slab(-50.2, -43.8, -20.4, -13.8, top, "dark", 0.16)
		extrude(at(-47, top + 0.6, -18.6), [Vector2(-1.4, -0.6), Vector2(1.4, -0.6), Vector2(2.4, 1.6), Vector2(-2.4, 1.6)], 3.0, "yellow"))
	rail_x(-13.86, -50.2, -43.8, top, "steel")
	rail_z(-50.14, -20.4, -13.92, top, "steel")
	rail_x(-20.34, -50.08, -43.8, top, "steel")
	rail_z(-43.86, -20.28, -13.92, top, "steel", [[-15.3, 2.2]])
	flight(Vector3(-36.4, y, -15.3), Vector3(-43.8, top, -15.3), 2.2, "steel", "steel")
	# A belt that brings the stone up, on trestles.
	hollow(SHED, func() -> void: strut(Vector3(-47, top + 1.5, -20.8), Vector3(-47, y + 0.6, -32.6), 0.5, "navy"))
	for z in [-24.0, -28.0]:
		post(-47, y, z, lerpf(0.6, 5.6, (z + 32.6) / 11.8), 0.2, "dark")
	machine(-47, y, -34.8, 3.2, 2.2, 2.6, 0, "yellow")
	# The ledge above, and a way up to it.
	flight(Vector3(-36.0, y, -36.6), Vector3(-28.0, LEDGE, -36.6), 1.9, "steel", "steel")
	sandbags(-27.2, LEDGE, -30.6, 4.0, 90, 0.9)
	crates(-22.6, LEDGE, -25.0, 80)
	machine(-22.0, LEDGE, -34.0, 1.8, 1.5, 1.4, -90, "orange")
	rails(Vector3(-27.8, LEDGE, -27.0), Vector3(-27.8, LEDGE, -21.4))
	# Blocks cut from it, stacked to be taken away.
	for b: Array in [[-40.4, -26.6, 2.6, 1.3, 1.6, 8], [-38.0, -29.0, 2.2, 1.0, 1.5, 60], [-40.2, -26.4, 1.8, 1.0, 1.3, 20, 1.3], [-54.0, -26.6, 2.4, 1.2, 1.6, 30], [-32.6, -21.6, 2.4, 1.5, 1.8, -12], [-30.6, -30.4, 2.2, 1.1, 1.6, 45], [-24.6, -18.4, 1.9, 1.2, 1.5, 15], [-63.6, -34.4, 2.6, 1.4, 1.7, 75]]:
		block(at(b[0], y + (b[6] if b.size() > 6 else 0.0) + b[3] * 0.5, b[1], b[5]), Vector3(b[2], b[3], b[4]), "stone")
	vehicle("lorry", Vector3(-56.0, y, -35.6), 72.0, "yellow")
	vehicle("forklift", Vector3(-35.4, y, -25.6), 210.0, "orange")
	rock(-31.6, y - 0.1, -25.6, 2.6, 1.6, 30)
	rock(-52.4, y - 0.1, -39.0, 3.0, 1.8, 80)
	rock(-19.6, y - 0.1, -19.6, 1.8, 1.0, 10)
	# The office: a hut of sheet metal with a bench in it.
	slab(-72.6, -64.6, -37.4, -30.6, y + 0.15, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-72.6, -64.6, -37.4, -30.6, y + 0.15, 2.7, "sky", {"w": [win(-34, 2.4, 2.0, 1.0)], "e": [door(-32.2), win(-35.4, 2.0, 2.0, 1.0)], "s": [], "n": [door(-71.0), win(-67.4, 2.6, 2.0, 1.0)]}, 0.16))
	lid(-72.6, -64.6, -37.4, -30.6, y + 2.85, "dark", 0.16)
	table(-68.6, y + 0.15, -36.4, 2.4)
	lockers(-72.1, y + 0.15, -35.6, 2.4, 90, "navy", 1.9)
	drums(-62.4, y, -30.0, 0, ["red", "yellow", "red"])
	pallet(-74.2, y, -27.0, 5, 1.3)
	strip_light(-68.6, y + 2.85, -34)
	street_lamp(-51.8, y, -22.0, 60)
	street_lamp(-29.2, y, -13.4, 200)


# ------------------------------------------------------------------ the stream

func _bridge() -> void:
	# Stone, with a hump, on two piers. One can go underneath along the stream.
	var g := 0.9
	var top := 2.3
	for s: Array in [[-107.0, -98.6], [-83.0, -91.4]]:
		ramp(Vector3(s[0], g + 0.02, 44), Vector3(s[1], top, 44), 5.2, "concrete", 0.6)
		for z in [41.15, 46.85]:
			rail(Vector3(s[0], g + 0.02, z), Vector3(s[1], top, z), "concrete", 0.95, 0.8, 0.5)
	fill(-98.6, -91.4, top - 0.6, top, 41.4, 46.6, "concrete")
	for z in [41.15, 46.85]:
		fill(-98.6, -91.4, top - 0.8, top + 0.95, z - 0.25, z + 0.25, "concrete")
	for x in [-99.6, -90.4]:
		fill(x - 0.8, x + 0.8, BED - 1.0, top - 0.9, 41.8, 46.2, "wall")
	vehicle("cart", Vector3(-95.6, top, 45.0), 96.0, "wood")
	# A footbridge upstream, by the wood, and stepping stones downstream.
	var x := -87.0
	var z := 104.0
	fill(x - 10.0, x + 10.0, 1.05, 1.2, z - 0.9, z + 0.9, "steel")
	for side in [-0.96, 0.96]:
		rail_x(z + side, x - 9.0, x + 9.0, 1.2, "plank")
	for end in [-10.0, 10.0]:
		var low := ground(x + end * 1.4, z)
		ramp(Vector3(x + end * 1.4, low, z), Vector3(x + end, 1.2, z), 1.8, "steel", 0.15)
	for off in [-4.0, 4.0]:
		fill(x + off - 0.3, x + off + 0.3, BED - 1.0, 1.05, z - 0.5, z + 0.5, "concrete")
	# Along the bed: rocks, reeds and what has been thrown in.
	for r: Array in [[-94.6, 34, 3.0, 1.7], [-97.6, 24, 2.4, 1.2], [-94.0, 10, 2.8, 1.6], [-97.4, -9, 2.6, 1.5], [-99.6, -20, 3.2, 1.8], [-97.6, -34, 2.6, 1.5], [-92.6, -64, 3.0, 1.7], [-94.6, -76, 2.6, 1.4], [-95.4, -90, 3.4, 2.0], [-100.6, -103, 2.8, 1.6], [-105.0, -114, 3.2, 1.8], [-96.6, 74, 2.8, 1.6], [-93.0, 92, 3.2, 1.8], [-81.6, 117, 3.0, 1.7]]:
		rock(r[0], ground(r[0], r[1]) - 0.2, r[1], r[2], r[3], r[0] * 9.0)
	for b: Array in [[-89.6, 16], [-102.6, 12], [-104.6, -16], [-92.0, -34], [-86.4, -68], [-100.6, -80], [-88.0, -98], [-88.6, 62], [-89.6, 72], [-101.4, 92], [-79.0, 108]]:
		bush(b[0], ground(b[0], b[1]) - 0.1, b[1], 2.0)
	vehicle("pickup", Vector3(-93.0, -1.06, -51.6), 74.0, "red")
	dragon(-103.0, ground(-103, -47.4), -47.4, 10)
	crates(-84.4, ground(-84.4, -47.6), -47.6, 30)


func _mill() -> void:
	var y := 1.2 + 0.15
	var hole := _stairs_in(-112.4, 66.8, -112.4, 61.6, y, 1)
	slab(-113.6, -103.2, 55, 69, y, "cement", 1.6)
	storey(-113.6, -103.2, 55, 69, y, 3.0, "concrete", {
		"w": [door(58.4)], "e": [win(66.0, 1.8)], "s": [door(-106.0), win(-110.2, 1.8)], "n": [win(-107.4, 1.8)]}, 0.35)
	slab(-113.6, -103.2, 55, 69, y + UPSTAIRS, "cement", 0.3, [hole])
	storey(-113.6, -103.2, 55, 69, y + UPSTAIRS, 2.9, "concrete", {
		"w": [win(60.0, 1.8)], "e": [win(58.4, 2.2), win(66.2, 2.2)], "s": [win(-110.4, 1.8), win(-106.2, 1.8)], "n": [win(-108.4, 2.4)]}, 0.35)
	gable(-113.6, -103.2, 55, 69, y + UPSTAIRS + 2.9, 3.0, false, "orange", "concrete")
	# The stones and the gear, and sacks of flour.
	hollow(0.0, func() -> void: lathe(at(-106.6, y, 62.0), [Vector2(1.1, 0.0), Vector2(1.1, 0.9)], 12, "cement"))
	post(-106.6, y + 0.9, 62.0, 2.1, 0.24, "timber")
	hollow(BOARD, func() -> void: lathe(at(-106.6, y + UPSTAIRS, 62.0), [Vector2(0.9, 0.0), Vector2(0.9, 1.1)], 10, "plank"))
	sandbags(-106.6, y, 68.0, 3.0, 0, 0.9)
	sandbags(-104.4, y + UPSTAIRS, 62.4, 2.4, 90, 0.9)
	crates(-105.2, y + UPSTAIRS, 56.8, 0, false)
	partition_x(59.8, -113.25, -109.9, y, y + 3.0, "teal")
	rack(-110.8, y + UPSTAIRS, 68.1, 2.6, 0, 2.2, 0.7, "red", 2)
	strip_light(-107, y + 3.0, 58.6, true, 9.0, 0.5, 1.2)
	# The wheel.
	var hub := Vector3(-102.1, 0.5, 62.0)
	const R := 2.9
	pipe(hub + Vector3(-1.1, 0, 0), hub + Vector3(0.8, 0, 0), 0.14, "dark")
	for i in 12:
		var turn := Transform3D(Basis(Vector3.RIGHT, TAU * i / 12.0), hub)
		block(turn * at(0, 0, R - 0.32), Vector3(1.3, 0.06, 0.62), "plank")
		for side in [-0.66, 0.66]:
			detail(turn * Transform3D(Basis(Vector3.RIGHT, PI / 12.0), Vector3(side, 0, 0)) * at(0, 0, (R - 0.1) * cos(PI / 12.0)), Vector3(0.08, 2.0 * R * tan(PI / 12.0), 0.2), "timber")
			if i % 2 == 0:
				detail(turn * at(side, 0, R * 0.5), Vector3(0.07, 0.12, R), "timber")
	# Around it.
	field_wall(-115, 52.4, -108.8, 52.4, 1.1)
	pallet(-114.6, 1.2, 66.4, 4, 1.2, "plank")
	vehicle("van", Vector3(-116.6, ground(-116.6, 58), 58), 172.0, "sky")
	bench(-109.6, 1.2, 53.8, 180)


# ------------------------------------------------------------------ houses

## A flight indoors from (ax, az) to (bx, bz), one storey up from the floor at `y`,
## with a wall on its left (1) or its right (-1), and a railing upstairs. Returns the
## hole it needs in the floor above.
func _stairs_in(ax: float, az: float, bx: float, bz: float, y: float, side: int, rise := UPSTAIRS) -> Array:
	flight(Vector3(ax, y, az), Vector3(bx, y + rise, bz), FLIGHT, "steel", "steel", [-side])
	var way := Vector2(bx - ax, bz - az).normalized()
	var open := Vector2(way.y, -way.x) * -side
	var a := Vector2(ax, az).lerp(Vector2(bx, bz), 0.2)
	var b := Vector2(bx, bz)
	var near := a - open * FLIGHT * 0.5
	var far := b + open * (FLIGHT * 0.5 + RAIL_WIDE)
	var o := RAIL_WIDE * 0.5
	var edge := far + open * o
	if absf(way.x) > 0.5:
		rail_x(edge.y, minf(a.x, b.x) - (RAIL_WIDE if way.x > 0.0 else 0.0), maxf(a.x, b.x) + (RAIL_WIDE if way.x < 0.0 else 0.0), y + rise, "plank")
		rail_z(a.x - way.x * o, minf(near.y, far.y), maxf(near.y, far.y), y + rise, "plank")
	else:
		rail_z(edge.x, minf(a.y, b.y) - (RAIL_WIDE if way.y > 0.0 else 0.0), maxf(a.y, b.y) + (RAIL_WIDE if way.y < 0.0 else 0.0), y + rise, "plank")
		rail_x(a.y - way.y * o, minf(near.x, far.x), maxf(near.x, far.x), y + rise, "plank")
	return [minf(near.x, far.x), maxf(near.x, far.x), minf(near.y, far.y), maxf(near.y, far.y)]


## A house of two storeys and a roof. `low` and `high` are the openings as in
## storey(), `hole` what _stairs_in() gave.
func _house(x0: float, x1: float, z0: float, z1: float, g: float, color: String, roof: String, low: Dictionary, high: Dictionary, hole: Array, along_x: bool, down: Array = []) -> void:
	var y := g + 0.15
	slab(x0, x1, z0, z1, y, "cement", 0.6, down)
	storey(x0, x1, z0, z1, y, UPSTAIRS - 0.3, color, low, 0.35)
	slab(x0, x1, z0, z1, y + UPSTAIRS, "cement", 0.3, [hole])
	storey(x0, x1, z0, z1, y + UPSTAIRS, 2.8, color, high, 0.35)
	gable(x0, x1, z0, z1, y + UPSTAIRS + 2.8, 2.3, along_x, roof, color)


func _hamlet() -> void:
	var g := HAMLET
	var y := g + 0.15
	var up := y + UPSTAIRS

	# The inn, on the corner where the road comes in, with a cellar.
	var hole := _stairs_in(-74.8, 77.6, -74.8, 72.4, y, 1)
	_house(-76, -62, 67, 80, g, "pale", "red", {
		"w": [win(71.0, 1.8)], "e": [door(77.6), win(72.6, 2.4)], "s": [win(-73.0, 1.6)],
		"n": [win(-73.4, 1.8), door(-69.8, 2.0), win(-65.6, 3.0, 2.3, 0.9)]}, {
		"w": [win(70.0, 1.6)], "e": [win(70.4, 1.8), win(76.6, 1.8)], "s": [win(-72.4, 1.8), win(-66.0, 1.8)],
		"n": [win(-72.0, 1.8), win(-66.0, 1.8)]}, hole, true, [[-70.4, -64.2, 67.35, 69.25]])
	flight(Vector3(-64.2, CELLAR, 68.3), Vector3(-70.4, y, 68.3), 1.9, "steel", "steel", [])
	rail_x(69.31, -70.4, -64.2, y, "plank")
	rail_z(-64.14, 67.35, 69.37, y, "plank")
	counter(-66.0, y, 71.6, 4.2, 0, "wood", 1.05, 0.7)
	for t: Array in [[-65.4, 76.0], [-71.4, 73.4]]:
		table(t[0], y, t[1], 1.6)
	partition_x(71.2, -73.4, -70.4, y, y + 3.0, "green")
	bench(-63.2, y, 74.4, -90, 1.8)
	bench(-67.6, y, 78.9, 180, 2.0)
	lockers(-68.2, y, 70.0, 2.4, 0, "red", 2.0)
	for z in [68.0, 69.2]:
		hollow(BOARD, func() -> void: lathe(at(-75.0, y, z), [Vector2(0.4, 0.0), Vector2(0.48, 0.5), Vector2(0.4, 1.0)], 8, "timber"))
	partition_z(-68.8, 67.35, 79.65, up, up + 2.8, "teal", [door(76.4)])
	partition_x(73.2, -68.74, -62.35, up, up + 2.8, "yellow", [door(-66.6)])
	lockers(-64.0, up, 73.6, 1.8, 0, "navy", 1.9)
	lockers(-68.2, up, 69.4, 1.8, 90, "green", 1.9)
	crate(-72.0, up, 68.4, 0.9, 0.9, 4)
	strip_light(-68.4, y + 3.0, 75.4, true, 10.0, 0.5, 1.2)
	wall_lamp(-67.6, y + 2.6, 80.05, 0)
	detail(at(-71.6, y + 3.0, 80.6, 90), Vector3(1.1, 0.9, 0.05), "green")

	# A house on the south side of the street.
	hole = _stairs_in(-46.2, 71.2, -46.2, 76.4, y, 1)
	_house(-56, -45, 69, 80, g, "concrete", "navy", {
		"w": [win(77.2, 1.8)], "e": [win(78.6, 1.4)], "s": [door(-53.4)], "n": [door(-53.0), win(-49.0, 2.0)]}, {
		"w": [win(72.2, 1.6), win(77.0, 1.6)], "e": [win(70.8, 1.4)], "s": [win(-50.6, 2.0)], "n": [win(-52.8, 1.8), win(-48.0, 1.8)]}, hole, false)
	partition_x(74.6, -55.65, -49.8, y, y + 3.0, "red", [door(-51.4)])
	partition_z(-50.4, 69.35, 79.65, up, up + 2.8, "sky", [door(77.8)])
	table(-53.2, y, 76.6, 1.8)
	lockers(-55.2, y, 72.0, 1.8, 90, "steel", 1.9)
	lockers(-51.0, up, 72.0, 2.2, -90, "red", 1.9)
	crate(-54.6, up, 70.4, 0.9, 0.9, 12, "plank")
	table(-53.4, up, 76.6, 1.8, 90)
	strip_light(-52.6, y + 3.0, 77.4)

	# One on the north side.
	hole = _stairs_in(-66.2, 100.6, -66.2, 95.4, y, -1)
	_house(-76, -65, 92, 103, g, "wall", "green", {
		"w": [win(95.0, 1.8), door(100.2)], "e": [win(94.0, 1.4)], "s": [door(-68.6), win(-73.0, 2.0)], "n": [win(-71.0, 1.8)]}, {
		"w": [win(94.6, 1.6), win(99.8, 1.6)], "e": [win(94.0, 1.4)], "s": [win(-73.4, 1.8), win(-68.6, 1.8)], "n": [win(-71.0, 2.0)]}, hole, true)
	partition_z(-70.4, 92.35, 102.65, y, y + 3.0, "olive", [door(97.6)])
	partition_x(97.4, -75.65, -70.8, up, up + 2.8, "red", [door(-72.2)])
	counter(-73.6, y, 93.4, 2.2, 0, "timber")
	lockers(-75.2, y, 97.6, 1.6, 90, "teal", 1.9)
	table(-73.2, up, 101.2, 1.8)
	lockers(-75.2, up, 96.2, 1.8, 90, "navy", 1.9)

	# The smithy, of sheet metal, open to the street and to the back.
	hollow(SHED, func() -> void:
		storey(-40, -29.6, 69, 79, g, 3.6, "olive", {
			"w": [win(73, 2.4, 2.4, 1.0)], "e": [win(73.6, 2.4, 2.4, 1.0)], "s": [door(-37.6)], "n": [door(-35.0, 4.4, 3.0)]}, 0.16))
	gable(-40, -29.6, 69, 79, g + 3.6, 1.7, false, "dark", "olive")
	fill(-39.6, -37.6, g, g + 1.0, 74.4, 76.4, "slate")
	counter(-31.0, g, 73.6, 2.6, 90, "steel")
	drums(-32.4, g, 70.4, 0, ["navy", "red"])
	vehicle("estate", Vector3(-34.8, g, 75.2), 178.0, "green")
	strip_light(-35, g + 3.6, 74)

	# Gardens behind, with walls, hedges and sheds.
	wall_z(-59.6, 66, 79.6, g - 0.4, g + 1.5, "concrete", [[72.8, 2.2, 9.0]], 0.4)
	wall_z(-42.4, 66.6, 79.6, g - 0.4, g + 1.1, "concrete", [[77.0, 2.6, 9.0]], 0.4)
	wall_x(65.4, -62, -42, g - 0.4, g + 1.5, "concrete", [[-51.0, 3.0, 9.0]], 0.4)
	wall_x(91.4, -64.6, -52.0, g - 0.4, g + 1.1, "pale", [[-58.4, 3.0, 9.0]], 0.4)
	hedge(-64.0, g, 107.0, 14.0, 0, 1.6)
	hedge(-78.6, g, 98.0, 9.0, 90, 1.6)
	hedge(-52.6, g, 104.0, 10.0, 90, 1.6)
	hollow(SHED, func() -> void:
		storey(-62, -56, 98, 103, g, 2.5, "red", {"s": [door(-59.0, 2.0, 2.1)], "e": [win(100.4, 1.4, 1.9, 1.0)]}, 0.14))
	lid(-62, -56, 98, 103, g + 2.5, "dark", 0.14, 0.2)
	crate(-57.4, g, 102.0, 0.9, 0.9, 5)
	bale(-61.0, g, 102.0, 20)
	planter(-61.0, g, 95.0, 4.0)
	stall(-57.0, g, 88.6, 180, "red", 3.0)
	well(-60.4, g, 82.2, 0.4)
	tree(-54.0, g, 84.0, 7.5, 5.5)
	bench(-51.6, g, 83.2, 180)
	shelter(-68.4, g, 90.6, 180, 3.6)
	vehicle("bus", Vector3(-41.6, g, 88.2), 88.0, "yellow")
	vehicle("car", Vector3(-46.0, g, 82.4), 268.0, "red")
	vehicle("pickup", Vector3(-31.4, ground(-31.4, 92.6), 92.6), 30.0, "sky")
	crates(-29.6, ground(-29.6, 82), 82, 20)
	sandbags(-34.6, g, 84.4, 3.4, 70, 1.2)
	utility_pole(-63.4, g, 88.9, 0)
	utility_pole(-36.4, g, 82.0, 0)
	utility_pole(-79.6, g, 80.0, 40)
	for w: Array in [[-79.6, 80.0, -63.4, 88.9], [-63.4, 88.9, -36.4, 82.0]]:
		wire(Vector3(w[0], g + 7.5, w[1]), Vector3(w[2], g + 7.5, w[3]), 1.0)
	street_lamp(-57.6, g, 83.2, 0)
	street_lamp(-37.4, g, 89.6, 200)


func _chapel() -> void:
	var g := HAMLET
	var y := g + 0.15
	var ring := y + 4.0
	var bells := y + 8.6
	# The tower, with two ladders up to the bells.
	slab(-46.8, -40.4, 90.4, 96.6, y, "cement", 0.6)
	storey(-46.8, -40.4, 90.4, 97.0, y, 3.7, "concrete", {
		"w": [win(93.6, 0.7, 2.9, 1.6)], "e": [win(93.6, 0.7, 2.9, 1.6)], "s": [door(-43.6, 2.0, 2.6)], "n": [door(-43.6, 2.4, 2.8)]}, 0.6)
	slab(-46.8, -40.4, 90.4, 97.0, ring, "cement", 0.3, [[-42.6, -41.0, 93.0, 94.6]])
	ladder(Vector3(-42.56, y, 93.8), ring, Vector3.RIGHT, "steel")
	storey(-46.8, -40.4, 90.4, 97.0, ring, 4.3, "concrete", {
		"w": [win(92.2, 0.7, 3.0, 1.2)], "e": [], "s": [win(-43.6, 1.6, 3.0, 1.0)], "n": []}, 0.6)
	rail_x(92.94, -42.6, -41.0, ring, "steel")
	rail_x(94.66, -42.6, -41.0, ring, "steel")
	slab(-47.0, -40.2, 90.2, 97.2, bells, "cement", 0.3, [[-46.2, -44.6, 93.0, 94.6]])
	ladder(Vector3(-44.64, ring, 93.8), bells, Vector3.LEFT, "steel")
	rail_x(92.94, -46.2, -44.6, bells, "steel")
	rail_x(94.66, -46.2, -44.6, bells, "steel")
	storey(-46.8, -40.4, 90.4, 97.0, bells, 3.4, "pale", {
		"w": [gap(93.7, 2.6, 2.8, 1.0)], "e": [gap(93.7, 2.6, 2.8, 1.0)], "s": [gap(-43.6, 2.6, 2.8, 1.0)], "n": [gap(-43.6, 2.6, 2.8, 1.0)]}, 0.5)
	overhead = true
	hollow(SHED, func() -> void:
		lathe(at(-43.6, bells + 3.4, 93.7), [Vector2(3.6, 0.0), Vector2(0.1, 5.4)], 4, "teal")
		lathe(at(-43.0, bells + 1.9, 93.7), [Vector2(0.55, 0.0), Vector2(0.4, 0.5), Vector2(0.2, 0.9)], 8, "yellow")
		block(at(-43.0, bells + 2.95, 93.7), Vector3(0.2, 0.2, 5.6), "dark"))
	overhead = false
	# The nave.
	slab(-49, -38, 97, 115, y, "tiles", 0.6, [[-40.25, -38.35, 99.8, 105.9]])
	storey(-49, -38, 97, 115, y, 5.0, "pale", {
		"w": [win(100.4, 1.2, 4.0, 1.6), win(104.4, 1.2, 4.0, 1.6), win(108.4, 1.2, 4.0, 1.6), door(112.6)],
		"e": [win(103.0, 1.2, 4.0, 1.6), win(107.4, 1.2, 4.0, 1.6), win(111.8, 1.2, 4.0, 1.6)], "s": null,
		"n": [win(-43.5, 2.2, 4.2, 1.6)]}, 0.35)
	for w: Array in [[-49.0, -46.8], [-40.4, -38.0]]:
		fill(w[0], w[1], y, y + 5.0, 96.65, 97.0, "pale")
	fill(-46.8, -40.4, y + 3.7, y + 5.0, 97.0, 97.3, "pale")
	gable(-49, -38, 97, 115, y + 5.0, 3.2, false, "navy", "pale")
	for z in [100.4, 102.6, 104.8, 107.0]:
		bench(-46.4, y, z, 180, 2.0)
		bench(-42.4, y, z, 180, 2.0)
	counter(-43.6, y, 111.8, 2.6, 0, "pale", 1.0, 0.9)
	marking(Vector3(-44.6, y, 104.0), 1.4, 11.0, "carpet")
	# Down to the crypt, along the east wall.
	flight(Vector3(-39.3, CELLAR, 106.0), Vector3(-39.3, y, 99.8), 1.9, "steel", "steel", [1])
	rail_z(-40.31, 99.8, 105.96, y, "plank")
	rail_x(105.96, -40.25, -38.35, y, "plank")
	light_up(Vector3(-43.6, y + 4.6, 105), 13.0, 0.5, 1.3, Color(1.0, 0.8, 0.55))
	# The churchyard.
	field_wall(-52, 116.4, -35, 116.4, 1.1, "pale")
	field_wall(-35, 116.4, -34, 97, 1.1, "pale")
	for p: Array in [[-36.4, 99.0], [-36.2, 102.0], [-36.6, 105.0], [-36.2, 108.4], [-36.4, 111.8], [-51.0, 108.4]]:
		fill(p[0] - 0.4, p[0] + 0.4, g - 0.3, g + 0.95, p[1] - 0.15, p[1] + 0.15, "cement")
	tree(-37.0, g, 94.4, 7.0, 5.0)


## From under the inn along a passage to the crypt.
func _cellars() -> void:
	var y := CELLAR
	var roof := y + 2.6
	# Under the inn.
	slab(-70.6, -43.3, 67.0, 69.6, y, "slate", 0.4)
	fill(-70.8, -43.0, y - 0.4, 1.15, 66.95, 67.35, "wall")
	fill(-70.8, -70.4, y - 0.4, 1.15, 67.35, 69.25, "wall")
	wall_x(69.45, -70.8, -45.7, y, 1.15, "wall", [[-63.2, 1.8, 2.3]], 0.4)
	slab(-70.4, -62.0, 69.6, 77.0, y, "slate", 0.4)
	wall_z(-70.6, 69.8, 77.2, y, roof, "wall", [], 0.4)
	wall_z(-61.8, 69.8, 77.2, y, roof, "wall", [], 0.4)
	fill(-70.4, -62.0, y, roof, 76.8, 77.2, "wall")
	overhead = true
	fill(-70.8, -61.6, roof, roof + 0.4, 69.8, 77.2, "wall")
	fill(-64.2, -43.0, roof, roof + 0.4, 67.35, 69.25, "wall")
	overhead = false
	for z in [72.0, 74.6]:
		for x in [-69.2, -68.0]:
			hollow(BOARD, func() -> void: lathe(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y + 0.6, z)), [Vector2(0.44, -0.7), Vector2(0.56, 0.0), Vector2(0.44, 0.7)], 10, "timber"))
	crates(-63.4, y, 75.4, 90)
	rack(-66.4, y, 76.2, 3.6, 0, 2.0, 0.7, "steel", 2)
	strip_light(-66, roof, 73, true, 8.0, 0.8, 1.0)
	# The passage north.
	slab(-45.6, -43.4, 69.6, 104.4, y, "slate", 0.4)
	wall_z(-45.7, 69.8, 104.5, y - 0.4, roof, "wall", [], 0.3)
	wall_z(-43.2, 67.35, 104.5, y - 0.4, roof, "wall", [], 0.3)
	overhead = true
	fill(-45.9, -43.0, roof, roof + 0.4, 69.4, 104.3, "wall")
	overhead = false
	crate(-45.0, y, 80.6, 0.9, 0.9, 5)
	drum(-43.9, y, 91.4, "red")
	strip_light(-44.5, roof, 72.0, false)
	strip_light(-44.5, roof, 84.0, false, 13.0, 0.8, 1.0)
	strip_light(-44.5, roof, 96.0, false)
	# The crypt, and the foot of the stairs from the nave.
	slab(-48.8, -38.35, 104.4, 114.6, y, "slate", 0.4)
	wall_x(104.5, -48.8, -40.4, y, roof, "wall", [[-44.45, 2.1, 2.4]], 0.4)
	fill(-49.2, -48.8, y - 0.4, roof, 104.3, 115.0, "wall")
	fill(-48.8, -38.0, y - 0.4, roof, 114.6, 115.0, "wall")
	fill(-38.35, -38.0, y - 0.4, 1.15, 99.4, 115.0, "wall")
	fill(-40.7, -40.25, y - 0.4, 1.15, 99.4, 104.7, "wall")
	fill(-40.25, -38.35, y - 0.4, 1.15, 99.4, 99.8, "wall")
	slab(-40.25, -38.35, 99.8, 104.4, y, "slate", 0.4)
	overhead = true
	slab(-49.2, -38.0, 104.3, 115.0, roof + 0.4, "wall", 0.4, [[-40.25, -38.35, 104.0, 105.9]])
	fill(-40.7, -40.25, roof, 1.15, 104.7, 105.9, "wall")
	fill(-40.7, -38.0, roof + 0.4, 1.15, 105.9, 106.3, "wall")
	overhead = false
	for x in [-46.4, -42.0]:
		column(x, 109.6, y, roof, 0.6, "concrete")
	fill(-45.4, -43.0, y, y + 0.9, 112.4, 113.6, "cement")
	crate(-47.8, y, 106.2, 0.9, 0.9, 10)
	strip_light(-44.2, roof, 109.6, true, 10.0, 0.8, 1.0)


# ------------------------------------------------------------------ the farm

func _farm() -> void:
	var g := FARM
	var y := g + 0.15
	# The barn, with a hayloft along two sides.
	var loft := y + 3.5
	slab(-81, -62, -110, -84, y, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-81, -62, -110, -84, y, 6.4, "red", {
			"w": [door(-90.0, 2.2, 2.5), gap(-107.6, 1.8, 5.6, 4.5), gap(-98.6, 1.8, 5.6, 4.5), win(-103.6, 2.4, 2.2, 1.0)],
			"e": [door(-96.0, 4.4, 4.4), win(-105.2, 2.4, 2.2, 1.0), gap(-108.4, 1.8, 5.6, 4.5), win(-88.0, 2.4, 2.4, 1.0)],
			"s": [door(-70.0, 3.4, 3.0), gap(-76.0, 2.0, 5.6, 4.5)],
			"n": [door(-65.4, 3.4, 3.4), win(-76.4, 3.0, 2.4, 1.0)]}, 0.16)
		gable(-81, -62, -110, -84, y + 6.4, 3.6, false, "dark", "red"))
	hollow(PARTITION, func() -> void:
		slab(-80.84, -74.4, -109.84, -84.16, loft, "steel", 0.2)
		slab(-74.4, -62.16, -109.84, -103.6, loft, "steel", 0.2))
	rail_z(-74.34, -103.54, -84.16, loft, "plank", [[-85.12, 1.92]])
	rail_x(-103.54, -74.4, -62.16, loft, "plank", [[-64.4, 1.1]])
	flight(Vector3(-68.8, y, -85.11), Vector3(-74.4, loft, -85.11), 1.9, "steel", "steel", [-1])
	ladder(Vector3(-64.4, y, -103.6 + 0.04), loft, Vector3.BACK, "steel")
	for p: Array in [[-74.6, -92.0], [-74.6, -98.0], [-74.6, -103.8], [-68.4, -103.8]]:
		post(p[0], y, p[1], 3.3, 0.24, "steel")
	for b: Array in [[-79.4, -100.4, 0, 0], [-79.4, -98.8, 0, 0], [-79.6, -92.0, 90, 0], [-77.0, -108.4, 90, 0], [-71.0, -108.6, 90, 0], [-69.4, -108.6, 90, 0], [-66.0, -106.4, 20, 0]]:
		bale(b[0], loft, b[1], b[2])
	for b: Array in [[-79.6, -99.0, 0], [-79.6, -100.6, 0], [-72.0, -101.4, 90], [-70.4, -101.4, 90], [-64.2, -91.4, 0]]:
		bale(b[0], y, b[1], b[2])
	vehicle("truck", Vector3(-69.4, y, -93.6), 182.0, "green")
	crates(-78.8, y, -106.6, 0)
	rack(-80.2, y, -95.4, 3.0, 90, 2.3, 0.8, "yellow", 2)
	machine(-64.0, y, -99.6, 1.8, 1.4, 1.3, -90, "orange")
	strip_light(-68, loft + 2.6, -94, false, 14.0, 0.5, 1.3)
	strip_light(-77.6, loft - 0.2, -98, false)

	# The farmhouse.
	var hole := _stairs_in(-35.6, -70.2, -40.8, -70.2, y, -1)
	_house(-44, -31, -80, -69, g, "pale", "teal", {
		"w": [door(-77.4), win(-73.0, 1.8)], "e": [door(-72.0), win(-77.0, 2.0)], "s": [win(-40.6, 2.2), win(-34.6, 1.8)], "n": [win(-42.4, 1.2)]}, {
		"w": [win(-76.6, 1.8), win(-71.4, 1.4)], "e": [win(-77.0, 1.8), win(-71.8, 1.4)], "s": [win(-40.6, 1.8), win(-34.4, 1.8)], "n": [win(-33.4, 1.6)]}, hole, true)
	partition_z(-37.8, -79.65, -71.4, y, y + 3.0, "yellow", [door(-73.6)])
	partition_x(-74.4, -43.65, -31.35, y + UPSTAIRS, y + UPSTAIRS + 2.8, "navy", [door(-42.0), door(-33.6)])
	partition_z(-37.6, -79.65, -74.46, y + UPSTAIRS, y + UPSTAIRS + 2.8, "sky")
	table(-41.0, y, -76.0, 2.0)
	counter(-40.6, y, -79.1, 2.6, 0, "wood")
	lockers(-31.95, y, -79.0 + 0.2, 1.4, -90, "red", 1.9)
	table(-34.6, y, -77.6, 1.6, 90)
	lockers(-43.0, y + UPSTAIRS, -78.8, 1.6, 90, "teal", 1.9)
	crate(-32.4, y + UPSTAIRS, -78.8, 0.9, 0.9, 8)
	strip_light(-40.4, y + 3.0, -76.0, true, 9.0, 0.4, 1.2)

	# The cow shed, with stalls.
	slab(-58, -34, -112, -103, y, "cement", 0.6)
	hollow(SHED, func() -> void:
		storey(-58, -34, -112, -103, y, 3.0, "green", {
			"w": [door(-105.0, 2.4, 2.5)], "e": [door(-105.0, 2.4, 2.5)],
			"s": row(-55, -37, 5, win(0, 2.0, 2.2, 1.2)), "n": [door(-50.0, 2.4, 2.5), win(-54.6, 2.4, 2.2, 1.0), door(-40.0, 2.4, 2.5), win(-45.0, 3.0, 2.2, 1.0)]}, 0.16))
	gable(-58, -34, -112, -103, y + 3.0, 1.9, true, "dark", "green")
	for x in [-54.2, -50.4, -46.6, -42.8, -39.0]:
		boards(Vector3(x, y, -111.8), Vector3(x, y, -108.0), 1.4)
	for x in [-52.4, -44.6]:
		bale(x, y, -110.6, 90)
	fill(-49.4, -47.4, y, y + 0.85, -111.0, -110.2, "steel")
	strip_light(-46, y + 3.0, -106, true, 11.0, 0.4, 1.2)

	# Silos, with a walk on top of the lower one's neighbour.
	tank(-57.6, g, -98.4, 2.5, 9.5, "steel", 12)
	tank(-57.6, g, -92.6, 2.5, 7.6, "sky", 12)
	pipe(Vector3(-57.6, g + 9.0, -95.8), Vector3(-57.6, g + 7.8, -95.0), 0.18, "yellow")
	# The yard.
	lying_tank(-60.2, g, -84.0, 0.9, 2.8, 20, "red")
	vehicle("pickup", Vector3(-46.4, g, -84.6), 118.0, "orange")
	vehicle("cart", Vector3(-51.6, g, -99.0), 100.0, "wood")
	crates(-41.0, g, -98.6, 15)
	crates(-59.0, g, -78.8, 50)
	drums(-38.6, g, -86.0, 0, ["navy", "navy", "red", "navy"])
	pallet(-43.6, g, -90.8, 24, 1.2)
	fill(-49.8, -47.0, g - 0.2, g + 0.85, -89.6, -88.6, "concrete")
	well(-52.4, g, -79.4, 0.4)
	utility_pole(-46.0, g, -100.8, 0)
	utility_pole(-60.6, g, -72.0, 0)
	wire(Vector3(-46.0, g + 7.5, -100.8), Vector3(-60.6, g + 7.5, -72.0), 1.0)
	street_lamp(-48.6, g, -70.0, 200)
	# Pens north of the barn, and walls and hedges round the whole.
	for r: Array in [[-83, -82, -70, -82], [-83, -64, -72, -64], [-83, -82, -83, -74.6], [-83, -71.4, -83, -64], [-72, -70.4, -72, -64], [-72, -82, -72, -73.6], [-83, -73, -75.4, -73]]:
		rails(Vector3(r[0], g, r[1]), Vector3(r[2], g, r[3]))
	bale(-79.6, g, -78.6, 40)
	bale(-76.0, g, -67.4, 70)
	bale(-74.4, g, -79.8, 0)
	hollow(TIN, func() -> void: block(at(-79.0, g + 0.45, -66.0), Vector3(2.4, 0.9, 0.8), "steel"))
	field_wall(-68.0, -63.2, -57.0, -64.4, 1.2)
	field_wall(-50.6, -65.0, -30.0, -64.2, 1.2)
	field_wall(-28.6, -66.0, -28.4, -81.0, 1.2)
	field_wall(-28.6, -91.0, -28.6, -104.0, 1.2)
	hedgerow(-84.6, -112.6, -60.0, -114.0)
	hedgerow(-56.0, -114.6, -32.0, -114.6)
	hedgerow(-85.4, -108.0, -85.4, -92.0)


# ------------------------------------------------------------------ by the line

## North of the railway: a lime kiln at the foot of the ridge and an orchard.
func _meadow() -> void:
	var y := 1.4 + 0.1
	var top := y + 4.6
	slab(-45, -34, 17, 29, y, "slate", 0.8)
	storey(-45, -34, 17, 29, y, 4.1, "wall", {
		"w": [door(20.0, 2.0, 2.4), door(26.0, 2.0, 2.4)], "e": [door(23.0, 1.8, 2.4)], "s": [door(-39.4, 2.4, 2.6)], "n": []}, 0.9)
	fill(-41.4, -38.4, y, y + 4.1, 21.4, 25.0, "slate")
	slab(-45, -34, 17, 29, top, "concrete", 0.5)
	parapet(-45, -34, 17, 29, top, "concrete", {"n": [[-36.2, 2.2]], "w": [[23.0, 1.6]]}, 0.95, 0.4)
	_kiln_stairs(top)
	fill(-41.0, -38.8, top, top + 1.2, 21.8, 24.4, "slate")
	sandbags(-43.4, top, 20.0, 3.0, 90, 0.9)
	crates(-36.4, top, 19.4, 0, false)
	crates(-35.9, y, 26.6, 90)
	drums(-43.4, y, 23.2, 90, ["navy", "navy"])
	wall_lamp(-45.05, y + 3.0, 23.0, -90)
	# The orchard, in rows, behind its walls.
	for x in [-62.0, -56.0, -50.0]:
		for z in [16.0, 22.0, 28.0, 34.0]:
			tree(x, ground(x, z), z, 4.4, 4.0, x * z)
	field_wall(-66.0, 12.4, -66.0, 19.0, 1.2)
	field_wall(-66.0, 23.0, -66.0, 38.0, 1.2)
	field_wall(-66.0, 38.6, -55.0, 38.6, 1.2)
	field_wall(-51.4, 38.6, -36.0, 38.6, 1.2)
	field_wall(-66.0, 11.6, -58.0, 11.6, 1.2)
	field_wall(-54.0, 11.6, -47.6, 11.6, 1.2)
	hollow(SHED, func() -> void:
		var f := ground(-53.0, 25.0) + 0.1
		block(at(-53.0, f + 1.0, 25.0, 8), Vector3(1.6, 2.2, 1.6), "green"))
	crates(-59.0, ground(-59, 25), 25, 10, false)
	vehicle("cart", Vector3(-59.2, ground(-59.2, 31.0), 31.0), 10.0, "wood")
	# Between the orchard and the hamlet.
	hedgerow(-70.0, 60.6, -58.0, 60.4)
	hedgerow(-53.0, 60.4, -38.0, 58.0)
	field_wall(-52.0, 49.0, -38.0, 47.0, 1.2)
	vehicle("van", Vector3(-60.4, ground(-60.4, 47), 47), 30.0, "olive")
	crates(-45.0, ground(-45, 52.6), 52.6, 25)
	bale(-50.6, ground(-50.6, 54.6), 54.6, 60)
	# South of the quarry, up to the farm.
	field_wall(-54.0, -47.0, -38.0, -46.0, 1.2)
	field_wall(-33.0, -52.0, -33.0, -60.0, 1.2)
	hedgerow(-76.0, -46.6, -66.4, -45.4)
	bale(-46.0, ground(-46, -53), -53, 30)
	bale(-41.6, ground(-41.6, -55.4), -55.4, 80)
	crates(-70.6, ground(-70.6, -56.6), -56.6, 0)


## Up to the top of the kiln, along its north side.
func _kiln_stairs(top: float) -> void:
	var low := ground(-43.6, 30.2)
	flight(Vector3(-43.6, low, 30.1), Vector3(-37.3, top, 30.1), 2.0, "steel", "steel")
	fill(-37.3, -35.0, top - 0.2, top, 29.0, 31.2, "steel")
	rail_x(31.14, -37.3, -35.0, top, "steel")
	rail_z(-35.06, 29.0, 31.08, top, "steel")
	post(-35.4, ground(-35.4, 30.8), 30.8, top - 0.2 - ground(-35.4, 30.8), 0.24, "steel")


# ------------------------------------------------------------------ fields and woods

func _fields() -> void:
	# The sunken lane to the ford has a hedge on either bank.
	hedgerow(-141.0, -34.0, -125.6, -48.8, 1.4)
	hedgerow(-120.4, -53.6, -108.6, -58.4, 1.4)
	# Two fields, with ways through between them.
	hedgerow(-111.0, -60.4, -111.0, -72.0, 1.6)
	hedgerow(-111.0, -76.0, -111.0, -89.6, 1.6)
	hedgerow(-150.0, -90.0, -136.0, -90.0, 1.6)
	hedgerow(-132.0, -90.0, -114.0, -90.0, 1.6)
	field_wall(-112.4, -94.0, -112.4, -104.0, 1.1)
	field_wall(-112.4, -108.0, -112.4, -122.0, 1.1)
	field_wall(-152.0, -60.0, -152.0, -86.0, 1.1)
	field_wall(-131.0, -96.0, -131.0, -103.0, 1.1)
	field_wall(-131.0, -107.0, -131.0, -120.0, 1.1)
	field_wall(-146.0, -106.0, -134.0, -106.0, 1.1)
	for b: Array in [[-143, -66, 20], [-135, -80, 70], [-125, -68, 0], [-119, -82, 50], [-146, -78, 110], [-128, -60, 30], [-139, -98, 80], [-120, -100, 15], [-124, -114, 60], [-143, -114, 40]]:
		bale(b[0], ground(b[0], b[1]) - 0.1, b[1], b[2])
	vehicle("lorry", Vector3(-130.4, ground(-130.4, -73.6), -73.6), 66.0, "red")
	vehicle("cart", Vector3(-119.4, ground(-119.4, -108), -108), 130.0, "wood")
	crates(-137, ground(-137, -71), -71, 10)
	crates(-116.6, ground(-116.6, -94), -94, 70)
	crates(-147.0, ground(-147, -98), -98, 40)
	# An open barn full of bales, on steel posts.
	var g := 0.4
	for x in [-137.0, -128.0, -119.0]:
		for z in [-38.6, -29.4]:
			post(x, g, z, 4.6, 0.26, "steel")
	hollow(SHED, func() -> void: gable(-138, -118, -39.4, -28.6, g + 4.6, 2.0, true, "navy", "navy"))
	for x in [-135.4, -134.1, -132.8, -131.5]:
		for z in [-37.4, -35.9]:
			bale(x, g, z, 0)
	for x in [-134.7, -133.4]:
		bale(x, g + 1.12, -36.7, 0)
	for z in [-31.0, -32.6, -34.2]:
		bale(-121.4, g, z, 90)
	pallet(-126.4, g, -30.8, 0, 1.3)
	vehicle("forklift", Vector3(-126.0, g, -36.0), 40.0, "yellow")
	# Between the fields and the farm, over the stream.
	hedgerow(-104.0, -66.0, -104.0, -78.0, 1.4)
	field_wall(-88.0, -72.0, -88.0, -84.0, 1.1)
	crates(-107.4, ground(-107.4, -84), -84, 30)
	# West of the stream, north of the line.
	hedgerow(-119.0, 20.0, -108.0, 27.0, 1.4)
	hedgerow(-132.0, 33.0, -124.0, 42.0, 1.4)
	field_wall(-104.4, 16.0, -104.4, 30.0, 1.1)
	field_wall(-86.0, 20.0, -86.0, 34.0, 1.1)
	crates(-112.0, ground(-112, 32), 32, 15)
	bale(-121.0, ground(-121, 26), 26, 10)
	rock(-126.6, ground(-126.6, 31) - 0.2, 31, 4.0, 2.2, 32)
	rock(-108.0, ground(-108, 17) - 0.2, 17, 3.4, 2.0, 10)
	rock(-80.0, ground(-80, 27) - 0.2, 27, 3.6, 2.2, 60)
	rock(-110.0, ground(-110, -14) - 0.2, -14, 3.6, 2.1, 100)
	rock(-83.6, ground(-83.6, -16) - 0.2, -16, 3.4, 2.0, 40)
	rock(-80.0, ground(-80, -34) - 0.2, -34, 4.0, 2.4, 130)
	hedgerow(-118.0, -18.0, -106.0, -20.0, 1.4)


## The logging camp in the wood.
func _wood() -> void:
	var g := 2.2
	# The saw, under a roof on posts.
	for x in [-137.0, -129.0]:
		for z in [83.0, 89.0, 95.0]:
			post(x, g, z, 3.8, 0.24, "steel")
	overhead = true
	hollow(SHED, func() -> void: block(Transform3D(Basis(Vector3.BACK, 0.09), Vector3(-133, g + 4.1, 89)), Vector3(9.8, 0.12, 13.6), "teal"))
	overhead = false
	machine(-133.0, g, 88.0, 1.6, 1.1, 3.0, 0, "orange")
	hollow(TIN, func() -> void: lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-133.0, g + 1.1, 88.0)), [Vector2(0.62, -0.02), Vector2(0.62, 0.02)], 12, "steel"))
	lathe(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-133.0, g + 1.4, 91.6)), [Vector2(0.3, -2.0), Vector2(0.3, 2.0)], 8, "bark")
	fill(-133.6, -132.4, g, g + 1.1, 90.4, 93.0, "steel")
	for p: Array in [[-135.6, 84.6], [-130.6, 94.0]]:
		for h in 4:
			fill(p[0] - 0.7, p[0] + 0.7, g + h * 0.3, g + h * 0.3 + 0.24, p[1] - 1.4, p[1] + 1.4, "plank")
	# The office, an old site cabin, and stacks of trunks.
	hollow(SHED, func() -> void:
		slab(-124.6, -117.4, 88, 93.4, g + 0.2, "steel", 0.2)
		storey(-124.6, -117.4, 88, 93.4, g + 0.2, 2.6, "yellow", {
			"w": [door(91.8), win(89.4, 1.4, 2.0, 1.0)], "e": [win(90.8, 2.0, 2.0, 1.0)], "s": [win(-121, 3.0, 2.0, 1.0)], "n": [door(-118.8)]}, 0.14))
	lid(-124.6, -117.4, 88, 93.4, g + 2.8, "dark", 0.14, 0.2)
	table(-121.0, g + 0.2, 89.0, 1.8)
	lockers(-122.4, g + 0.2, 92.8, 1.8, 180, "green", 1.9)
	strip_light(-121, g + 2.8, 90.6)
	wall_lamp(-133, g + 3.6, 95.2, 0, 11.0)
	for l: Array in [[-142.0, 86.0, 4], [-141.6, 94.0, -6], [-127.0, 101.0, 88], [-126.0, 80.4, 95], [-113.6, 96.0, 20], [-134.6, 104.0, 70]]:
		logs(l[0], ground(l[0], l[1]), l[1], l[2], 4.6)
	vehicle("lorry", Vector3(-125.4, g, 97.0), 94.0, "green")
	crates(-128.0, g, 86.0, 20)
	drums(-137.6, g, 97.6, 0, ["red", "red", "navy"])
	# A tower to look out for fires from.
	_fire_tower(-110.0, 112.0)
	# Felled trunks and stumps all through the wood.
	for l: Array in [[-146, 72, 40], [-133, 70, 110], [-116, 74, 75], [-147, 104, 15], [-136, 116, 100], [-119, 118, 60], [-104, 92, 10]]:
		var h := at(l[0], ground(l[0], l[1]) + 0.32, l[1], l[2])
		lathe(h * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [Vector2(0.42, -3.2), Vector2(0.34, 3.2)], 8, "bark")
	for r: Array in [[-141, 64, 4.0, 2.4], [-126, 112, 4.6, 2.8], [-108, 80, 3.6, 2.0], [-150, 90, 4.4, 2.6], [-118, 66, 3.2, 1.8]]:
		rock(r[0], ground(r[0], r[1]) - 0.2, r[1], r[2], r[3], r[0] * 7.0)
	crates(-138, ground(-138, 76), 76, 35)
	crates(-107, ground(-107, 100), 100, 60)


## A cabin on legs of steel, open above solid wooden sides.
func _fire_tower(x: float, z: float) -> void:
	var low := minf(minf(ground(x - 2, z - 2), ground(x + 2, z + 2)), minf(ground(x - 2, z + 2), ground(x + 2, z - 2)))
	var top := low + 6.6
	hollow(PARTITION, func() -> void:
		for sx in [-1.5, 1.5]:
			for sz in [-1.5, 1.5]:
				strut(Vector3(x + sx * 1.3, low - 0.4, z + sz * 1.3), Vector3(x + sx, top + 2.4, z + sz), 0.2, "steel")
		slab(x - 1.9, x + 1.9, z - 1.9, z + 1.9, top, "dark", 0.14))
	for h in [2.2, 4.4]:
		for s in [-1.0, 1.0]:
			var o: float = lerpf(1.95, 1.5, h / 6.6)
			detail(at(x, low + h, z + s * o), Vector3(o * 2.0, 0.1, 0.1), "steel")
			detail(at(x + s * o, low + h, z), Vector3(0.1, 0.1, o * 2.0), "steel")
	boards(Vector3(x + 1.85, top, z - 1.8), Vector3(x + 1.85, top, z + 1.8), 1.0)
	boards(Vector3(x - 1.85, top, z - 1.8), Vector3(x + 1.85, top, z - 1.8), 1.0)
	boards(Vector3(x - 1.85, top, z + 1.8), Vector3(x + 1.85, top, z + 1.8), 1.0)
	overhead = true
	hollow(TIN, func() -> void: lathe(at(x, top + 2.4, z), [Vector2(2.5, 0.0), Vector2(0.1, 1.2)], 4, "red"))
	overhead = false
	ladder(Vector3(x - 1.94, ground(x - 1.94, z), z), top, Vector3.LEFT, "steel")


## Whether nothing is in the way of a tree there.
func _clear(x: float, z: float) -> bool:
	for line: Array in [ROAD_NORTH, ROAD_SOUTH, STREAM] + PATHS:
		if off_line(x, z, line) < 4.6:
			return false
	return beyond(x, z, -145, -114, 78, 105) > 0.0 and beyond(x, z, -115, -102, 52, 71) > 0.0 and Vector2(x + 110.0, z - 112.0).length() > 5.0


## A spruce of fewer pieces than pine() has: there are hundreds here.
func spruce(x: float, z: float, high: float, wide: float) -> void:
	var y := ground(x, z)
	lathe(at(x, y, z), [Vector2(0.18, -0.3), Vector2(0.15, high * 0.3)], 4, "bark")
	hollow(LEAVES, func() -> void:
		lathe(at(x, y + high * 0.2, z, x * 30.0), [Vector2(wide * 0.5, 0.0), Vector2(0.1, high * 0.52)], 6, "hedge")
		lathe(at(x, y + high * 0.5, z, x * 30.0 + 30.0), [Vector2(wide * 0.34, 0.0), Vector2(0.05, high * 0.5)], 6, "hedge"))


func _trees() -> void:
	# The wood.
	for i in 9:
		for k in 11:
			var pick := fposmod(sin(i * 12.9 + k * 78.2) * 437.5, 1.0)
			var x := -154.0 + i * 5.8 + pick * 3.4
			var z := 60.0 + k * 6.0 + fposmod(pick * 7.0, 1.0) * 3.4
			if not _clear(x, z) or pick > 0.86:
				continue
			if pick < 0.68:
				spruce(x, z, 7.5 + pick * 5.0, 4.4)
			else:
				tree(x, ground(x, z), z, 7.0 + pick * 2.0, 5.4, pick * 90.0)
	# Along the ridge, more of them to the north and the south.
	for p: Array in [
			[-26, 104, 9], [-30, 112, 8], [-24, 118, 10], [-14, 117, 9], [-6, 121, 10], [-18, 124, 8], [-3, 114, 7.5], [-28, 122, 9], [-24, 78, 8], [-19, 58, 9], [-24, 50, 8], [-30, 44, 9], [-14, 78, 7.5], [-4, 68, 8],
			[-24, -76, 9], [-20, -62, 8], [-14, -84, 9], [-22, -92, 8], [-10, -98, 9], [-18, -108, 10], [-6, -112, 8], [-22, -118, 9], [-12, -122, 10], [-3, -120, 8], [-6, -88, 7.5], [-28, -34, 0], [-16, -28, 7], [-9, -36, 0]]:
		if p[2] > 0:
			spruce(p[0], p[1], p[2], 4.2)
	# Single trees in the open, by the water and along the hedges.
	for p: Array in [
			[-106, 34, 7.5, 5.6], [-86, 52, 7, 5.2], [-88, 28, 6.5, 5], [-104, 6, 7, 5.4], [-86, -8, 6.5, 5], [-106, -34, 7.5, 5.6], [-84, -40, 7, 5.2], [-102, -62, 7, 5.4], [-86, -90, 7.5, 5.6], [-100, -94, 6.5, 5], [-92, -112, 7.5, 5.8], [-80, -120, 7, 5.4], [-114, -56, 7, 5.4], [-150, -56, 7.5, 5.6], [-134, -91.6, 7, 5.4], [-153, -100, 7.5, 5.8], [-120, 10, 0, 0], [-146, 44, 7.5, 5.6], [-136, 48, 7, 5.4], [-128, 54, 7.5, 5.6], [-88, 88, 7, 5.2], [-90, 114, 7.5, 5.6], [-66, 114, 7, 5.4], [-58, 112, 7.5, 5.6], [-74, 120, 7, 5.4], [-48, 121, 7.5, 5.8], [-34, 54, 7, 5.4], [-70, 40, 6.5, 5], [-58, 54, 7, 5.2], [-42, -61, 7, 5.4], [-54, -119, 7.5, 5.6], [-36, -119, 7, 5.4], [-76, -119, 7, 5.4], [-117, -8, 6.5, 5], [-142, -44, 7, 5.4]]:
		if p[2] > 0:
			tree(p[0], ground(p[0], p[1]), p[1], p[2], p[3], p[0] * 7.0)
	for p: Array in [[-30, 60, 2.2], [-26, 64, 1.8], [-34, 40, 2.0], [-30, 34, 2.4], [-28, -58, 2.2], [-22, -72, 1.9], [-30, -46, 2.0], [-28, 72, 2.0], [-20, 72, 2.2], [-8, 60, 1.8], [-12, -64, 2.2], [-6, -78, 1.8], [-24, 88, 2.0], [-14, 84, 2.2], [-116, -26, 2.0], [-112, 22, 1.8], [-134, 58, 2.2], [-90, 34, 1.8], [-78, 58, 2.0], [-64, -52, 1.9], [-52, 45, 2.0]]:
		bush(p[0], ground(p[0], p[1]) - 0.1, p[1], p[2])
	# Rocks on the ridge, big enough to hide behind on the way up.
	for r: Array in [[-24, 66, 4.6, 2.8], [-10, 72, 3.8, 2.2], [-20, 46, 4.4, 2.6], [-8, 50, 3.4, 2.0], [-3, 38, 3.8, 2.2], [-26, 36, 4.2, 2.6], [-12, 30, 3.0, 1.8], [-4, 24, 2.6, 1.5], [-28, 92, 3.8, 2.2], [-24, 84, 3.2, 1.9],
			[-15, -24, 3.4, 2.0], [-6, -26, 3.0, 1.8], [-14, -34, 3.6, 2.1], [-4, -36, 2.8, 1.7], [-20, -70, 4.4, 2.6], [-8, -66, 3.4, 2.0], [-16, -78, 3.6, 2.2], [-3, -84, 3.8, 2.3], [-24, -84, 3.6, 2.1], [-14, -92, 4.0, 2.4], [-24, -100, 4.2, 2.5], [-4, -104, 3.6, 2.1], [-14, -114, 4.0, 2.4]]:
		rock(r[0], ground(r[0], r[1]) - 0.3, r[1], r[2], r[3], r[0] * 13.0 + r[1])
	# The edge of the forest on top of the banks, out of reach.
	overhead = true
	for i in 23:
		var pick := fposmod(sin(i * 7.7) * 437.5, 1.0)
		var x := -176.0 + i * 7.8 + pick * 2.0
		for z: float in [143.0 + pick * 6.0, -143.0 - pick * 5.0]:
			if x < 0.0:
				spruce(x, z, 9.0 + pick * 4.0, 5.6)
	for i in 15:
		var pick := fposmod(sin(i * 5.3 + 2.0) * 437.5, 1.0)
		var z := -132.0 + i * 18.6 + pick * 5.0
		if absf(z) > 36.0:
			spruce(-177.0 - pick * 5.0, z, 9.0 + pick * 4.0, 5.6)
	overhead = false


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-4, CASTLE, -1))
	hotspot(Vector3(-12.6, CASTLE + 0.15 + 3.9, 5.6))
	hotspot(Vector3(-2.0, BALLAST, 1.2))
	hotspot(Vector3(-12, PASS, -47))
	hotspot(Vector3(-15.0, KNOLL + 0.1, 96.0))
	hotspot(Vector3(-55, HAMLET, 86))
	hotspot(Vector3(-65, HAMLET + 0.15 + UPSTAIRS, 78))
	hotspot(Vector3(-44.5, HAMLET + 0.15, 109.5))
	hotspot(Vector3(-46, CELLAR, 107.4))
	hotspot(Vector3(-50, FARM, -86))
	hotspot(Vector3(-77.6, FARM + 3.65, -94))
	hotspot(Vector3(-40, FARM + 0.15, -106))
	hotspot(Vector3(-42, BALLAST, -30))
	hotspot(Vector3(-24, LEDGE, -30))
	hotspot(Vector3(-58, ground(-58, 19), 19))
	hotspot(Vector3(-39.6, 6.1, 27))
	hotspot(Vector3(-95, 2.3, 43))
	hotspot(Vector3(-94, -1.0, -54.6))
	hotspot(Vector3(-128, 2.2, 90))
	hotspot(Vector3(-128, ground(-128, -84), -84))
	hotspot(Vector3(-107, 1.35 + UPSTAIRS, 65))

	point_spot(Vector3(-51.4, HAMLET, 86.4))
	point_spot(Vector3(-50.4, FARM, -95.0))
	point_spot(Vector3(-53.4, BALLAST, -30.4))
	point_spot(Vector3(-62.8, ground(-62.8, 49.6), 49.6))
	point_spot(Vector3(-12.4, PASS, -47.4))
	point_spot(Vector3(-6, ground(-6, 84), 84))
	point_spot(Vector3(-9.4, CASTLE, -8.8))
	point_spot(Vector3(-0.2, BALLAST, 0.2))
	once(func() -> void: hill_spot(Vector3(0, CASTLE, 0)))
	hill_spot(Vector3(-12, PASS, -48))
