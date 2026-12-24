extends PropMap
## Coldstore: a distribution park for frozen goods, in the depth of winter.
##
## 320 x 260 m, a mirror image of itself in the plane x = 0, so both teams get the
## same ground: Orange comes in at the west end, Blue at the east end. North and
## south are not the same, which is how players tell where they are.
##
##   middle      the warehouse, 128 x 80 m, on a plinth as high as the bed of a
##               lorry: racks in the south, cold rooms with a mezzanine on top in the
##               north, the sorting floor between them, catwalks over it all
##   below       a service tunnel from side to side, a plant room under the sorting
##               floor, and an arm out to the yard on either long side
##   north       the lorry yard, a gallery with a conveyor over it, the transfer shed
##               and two railway tracks
##   south       the other yard, the truck wash, an office block with the canteen
##   each end    the cut, a frozen ditch the tunnel comes out in. Behind it a stack
##               yard of refrigerated containers and a pond in the north, the ammonia
##               plant and a filling station in the south. A pipe bridge runs from the
##               plant to the catwalks
##
## Heights: the yards 0, the floor of the warehouse 1.1, catwalks and mezzanine 4.8,
## the tunnel and the bed of the cut -3.

const FLOOR := 1.1
const DECK := 4.8
const ROOF := 12.4
const BED := -3.0
## Underside of the plinth the warehouse stands on: the ceiling of the tunnel.
const VAULT := -0.3

## The warehouse: half its length, and its south and north wall.
const HX := 64.0
const SOUTH := -38.0
const NORTH := 42.0

const CUT := [Vector2(-96, 64), Vector2(-88, 54), Vector2(-85, 36), Vector2(-84, 2), Vector2(-87, -34), Vector2(-82, -62), Vector2(-75, -76)]
const POND := Vector2(-108, 70)
## The two railway tracks.
const TRACK_1 := 92.5
const TRACK_2 := 103.0

## Level ground: [x0, x1, z0, z1, height, over how many metres it wears off].
const PLOTS := [
	[-72, 40, -86, 84, 0.0, 8],
	[-170, 40, 85, 112, 0.0, 6],
	[-138, -97, 18, 56, 0.0, 5],
	[-138, -96, -76, -6, 0.0, 5],
	[-130, -94, -114, -86, 0.0, 6],
	[-66, 40, -120, -84, 0.0, 6],
	[-146, -134, -36, 36, -0.12, 6],
	[-164, -148, -33, 33, -0.6, 3],
]


func build() -> void:
	display_name = "Coldstore"
	twin = MIRRORED
	twin_colors = {"orange": "blue"}
	edges(-160, 160, -130, 130, -12.0)
	_ground()
	_base()
	_shell()
	_indoors(func() -> void:
		_racks()
		_cold_rooms()
		_mezzanine()
		_catwalks()
		_sorting()
		_lobby()
		_dock_floor()
		_tunnel())
	_docks()
	_gallery()
	_transfer_shed()
	_siding()
	_north_yard()
	_south_yard()
	_truck_wash()
	_offices()
	_bridges()
	_stack_yard()
	_pond()
	_ammonia()
	_filling_station()
	_winter()
	_places()

	# A low, pale sun and a haze of frost.
	mood = DayLight.new()
	mood.own_hour = 10.3
	mood.sun_angles = Vector3(-24.0, -142.0, 0.0)
	mood.sun_color = Color(1.0, 0.9, 0.78)
	mood.sun_energy = 0.62
	mood.sky_top = Color(0.3, 0.46, 0.66)
	mood.sky_horizon = Color(0.86, 0.87, 0.9)
	mood.ground_bottom = Color(0.5, 0.54, 0.6)
	mood.ambient_color = Color(0.84, 0.88, 0.96)
	mood.ambient_sky = 0.4
	mood.ambient_energy = 0.5
	mood.fog_color = Color(0.8, 0.84, 0.9)
	mood.fog_density = 0.0024
	mood.shadow_distance = 80.0
	mood.shadow_bias = 0.04
	mood.shadow_normal_bias = 0.8


## Things under a roof, where the sun would have to be made to throw shadows of them
## for nothing.
func _indoors(what: Callable) -> void:
	var from := [_drawn.size(), _stairs_drawn.size()]
	what.call()
	for i in range(from[0], _drawn.size()):
		_drawn[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(from[1], _stairs_drawn.size()):
		_stairs_drawn[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ the ground

func _height(x: float, z: float) -> float:
	var y := 0.5 * sin(x * 0.07 + 0.5) * sin(z * 0.09) + 0.3 * sin(x * 0.19) * sin(z * 0.16 + 1.0)
	y = levelled(y, x, z, PLOTS)
	y = lerpf(-1.3, y, smoothstep(0.72, 1.25, _off_pond(x, z)))
	y = lerpf(BED, y, smoothstep(3.6, 10.4, off_line(x, z, CUT)))
	# Banks of snow all round, too steep to climb.
	y = lerpf(y, 14.0 + 2.5 * sin(x * 0.08) * sin(z * 0.05 + 1.0), smoothstep(120.0, 131.0, absf(z)))
	if absf(z) > 33.0:
		y = lerpf(y, 14.0 + 2.0 * sin(z * 0.08), smoothstep(-142.0, -153.0, x))
	elif x < -161.0:
		y = 14.0
	return y


## 1 at its shore.
static func _off_pond(x: float, z: float) -> float:
	return Vector2((x - POND.x) / 21.0, (z - POND.y) / 11.0).length()


func _color(place: Vector3, _up: Vector3) -> String:
	if _off_pond(place.x, place.z) < 0.84 or place.y < BED + 0.7:
		return "ice"
	var worn := sin(place.x * 0.31 + place.z * 0.17) + sin(place.z * 0.43 - place.x * 0.11)
	# Cleared yards and roads, with snow blown over them again here and there.
	if beyond(place.x, place.z, -72, 40, 42, 79) == 0.0 or beyond(place.x, place.z, -72, 40, -84, -38) == 0.0:
		return "asphalt" if worn < 0.75 else "slush"
	if beyond(place.x, place.z, -140, 40, -122, -115) == 0.0 or beyond(place.x, place.z, -138, -60, -15.5, -8.5) == 0.0 or beyond(place.x, place.z, -138, -60, 16.5, 22.5) == 0.0:
		return "asphalt" if worn < 0.2 else "slush"
	if beyond(place.x, place.z, -170, 40, 88, 107) == 0.0:
		return "ballast" if worn < 0.9 else "snow"
	if beyond(place.x, place.z, -132, -96, 24, 55) == 0.0 or beyond(place.x, place.z, -126, -96, -106, -88) == 0.0 or beyond(place.x, place.z, -136, -98, -74, -18) == 0.0 or beyond(place.x, place.z, -146, -133, -32, 32) == 0.0:
		return "slush"
	if beyond(place.x, place.z, -72, -63, -38, 42) == 0.0 or beyond(place.x, place.z, -16, 16, -116, -84) == 0.0:
		return "slush"
	return "snow"


func _ground() -> void:
	paint("snow", Color(0.5, 0.55, 0.62), Surface.GROUND)
	paint("slush", Color(0.31, 0.345, 0.4), Surface.GROUND)
	paint("ballast", Color(0.22, 0.22, 0.23), Surface.GROUND)
	paint("ice", Color(0.27, 0.45, 0.57), Surface.GROUND)
	paint("bristle", Color(0.03, 0.2, 0.45), Surface.PLANT)
	paint("fir", Color(0.035, 0.1, 0.06), Surface.PLANT)
	var pits := [
		# From the cut into the tunnel.
		[-83.0, -76.0, -0.3, 3.7, BED],
	]
	var holes := [
		[-76.0, -76.0 + Terrain.LEAN, -0.3, 3.7],
		[-HX + 0.1, 0.0, SOUTH + 0.1, NORTH - 0.1],
		[-9.2, -3.7, 52.6, 55.0],
		[-9.2, -3.7, -53.0, -50.6],
	]
	terrain(-184, 184, -154, 154, 4.0, _height, _color, pits, holes)


## A heap of snow that the plough has pushed together.
func _heap(x: float, z: float, wide: float, high: float, yaw := 0.0) -> void:
	var shape := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(Vector3(wide, high, wide * (0.6 + 0.3 * fposmod(x * 0.37 + z * 0.73, 1.0))))
	lathe(Transform3D(shape, Vector3(x, ground(x, z), z)), [Vector2(0.56, -0.25), Vector2(0.5, 0.06), Vector2(0.39, 0.52), Vector2(0.2, 0.9), Vector2(0.05, 1.0)], 8, "snow")


## Snow lying on something flat, `at_y` being the top of that. What is not `deep` is
## only paint.
func _cap(x0: float, x1: float, z0: float, z1: float, at_y: float, deep := 0.0) -> void:
	if deep > 0.0:
		detail(at((x0 + x1) * 0.5, at_y + deep * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, deep, z1 - z0), "snow")
	else:
		marking(Vector3((x0 + x1) * 0.5, at_y, (z0 + z1) * 0.5), x1 - x0, z1 - z0, "snow")


## A fir with snow on it.
func _fir(x: float, z: float, high: float) -> void:
	var y := ground(x, z)
	var wide := high * 0.46
	lathe(at(x, y, z), [Vector2(0.2, -0.4), Vector2(0.14, high * 0.35)], 6, "bark")
	hollow(LEAVES, func() -> void:
		for i in 2:
			var low := high * (0.2 + i * 0.3)
			var r := wide * (0.5 - i * 0.16)
			var tall := high * (0.46 - i * 0.02)
			var turn := x * 30.0 + i * 25.0
			lathe(at(x, y + low, z, turn), [Vector2(r, 0.0), Vector2(0.05, tall)], 6, "fir")
			# The snow on each tier leaves the ends of the twigs bare.
			lathe(at(x, y + low + tall * 0.24, z, turn), [Vector2(r * 0.86, 0.0), Vector2(0.06, tall * 0.8)], 6, "snow"))


## A birch or an oak without its leaves.
func _bare_tree(x: float, z: float, high: float) -> void:
	var y := ground(x, z)
	lathe(at(x, y, z), [Vector2(0.2, -0.4), Vector2(0.1, high * 0.62)], 6, "bark")
	for i in 5:
		var turn := Basis(Vector3.UP, i * 2.4 + x)
		var from := Vector3(x, y + high * (0.34 + i * 0.07), z)
		var to := from + turn * Vector3(0, high * (0.3 - i * 0.016), high * (0.24 - i * 0.03))
		detail(between(from, to), Vector3(0.1 - i * 0.008, from.distance_to(to), 0.1 - i * 0.008), "bark")
		detail(between(from.lerp(to, 0.5), to + turn * Vector3(high * 0.1, 0, 0)), Vector3(0.05, high * 0.19, 0.05), "bark")


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-160, -144, -30, 30, 5.0,
			[door(-22, 3.0, 2.8), door(0, 3.4, 2.8), door(21, 3.0, 2.8)],
			[door(-11, 3.0, 2.8), door(10, 3.0, 2.8)],
			{"wall": "pale", "inner": "cement", "floor": "cement", "roof": "steel", "trim": "orange"})
	_cap(-160.6, -143.8, -30.6, 30.6, 5.4)
	for z in [-26.0, -18.0, -4.0, 4.0, 17.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	bench(-155, 0, -7, 90.0, 3.0)
	bench(-155, 0, 7, 90.0, 3.0)
	pallet(-149.4, 0, -28.6, 0, 1.4)
	crates(-150, 0, 27.8, 180.0)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.6, -151.5]:
			spawn_to(x, z, -147.0, -11.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 10.0, 0.0)
	strip_light(-153, 5.0, -15, false, 16.0, 1.6, 1.8)
	strip_light(-153, 5.0, 15, false, 16.0, 1.6, 1.8)
	# Containers and heaps of snow hide each door from afar.
	_reefer(-135.4, -0.12, -22, 0, "orange")
	_reefer(-135.4, -0.12, 0, 0, "orange")
	_reefer(-135.4, -0.12, 21, 0, "orange")
	_heap(-135, -17.6, 4.4, 1.9, 20)
	_heap(-136, 5.4, 4.2, 1.8, 70)
	_heap(-135, 26.4, 4.6, 2.2, 110)
	vehicle("van", Vector3(-139.6, -0.12, -9.6), 20.0, "red")
	vehicle("pickup", Vector3(-140, -0.12, 11), 172.0, "orange")
	vehicle("forklift", Vector3(-140.6, -0.12, 29.4), 120.0, "yellow")
	pallet(-138.6, -0.12, -31.4, 12, 1.3)
	for z in [-15.4, 15.4]:
		street_lamp(-142.6, -0.12, z, 90.0)
	lookout(-138, 11, -15, -76)


# ------------------------------------------------------------------ containers and trailers

## A refrigerated container, its machine at the end that faces -Z.
func _reefer(x: float, y: float, z: float, yaw: float, color: String, snowed := true) -> void:
	container(x, y, z, yaw, color)
	var here := at(x, y, z, yaw)
	detail(here * at(0, 1.3, -3.05), Vector3(2.1, 2.2, 0.08), "steel")
	detail(here * at(-0.4, 1.6, -3.09), Vector3(1.0, 1.2, 0.06), "black")
	if snowed:
		marking(here * Vector3(0, 2.62, 0), 2.44, 5.94, "snow", yaw)


## A semi-trailer whose tail is at (x, z) and which goes on from there for 11 m
## towards `way` (1 for north, -1 for south). Its floor is that of the warehouse, so
## that one can walk in from a dock. `side` is where its side door is: 1 or -1 along
## X, or 0 for none.
func _trailer(x: float, z: float, way: float, color: String, side := 0.0, docked := true) -> void:
	const LONG := 11.0
	const HALF := 1.3
	var from := z
	var to := z + way * LONG
	var bed := FLOOR
	fill(x - HALF, x + HALF, bed - 0.16, bed, from, to, "dark")
	hollow(SHED, func() -> void:
		for s: float in [-1.0, 1.0]:
			var a := x + s * HALF
			var b := x + s * (HALF - 0.08)
			if s == side:
				var d0 := from + way * 4.6
				var d1 := from + way * 6.8
				fill(a, b, bed, bed + 2.6, from, d0, color)
				fill(a, b, bed, bed + 2.6, d1, to, color)
				fill(a, b, bed + 2.25, bed + 2.6, d0, d1, color)
			else:
				fill(a, b, bed, bed + 2.6, from, to, color)
		fill(x - HALF + 0.08, x + HALF - 0.08, bed, bed + 2.6, to - way * 0.1, to, color)
		overhead = true
		fill(x - HALF, x + HALF, bed + 2.6, bed + 2.7, from, to, color)
		overhead = false
		# The machine that keeps it cold.
		fill(x - 0.9, x + 0.9, bed + 0.9, bed + 2.5, to, to + way * 0.55, "steel"))
	_cap(x - HALF + 0.05, x + HALF - 0.05, minf(from, to) + 0.05, maxf(from, to) - 0.05, bed + 2.7)
	detail(at(x, bed + 1.7, to + way * 0.56), Vector3(1.3, 1.0, 0.06), "black")
	for off: float in [2.0, 3.2]:
		for s: float in [-1.0, 1.0]:
			hollow(0.015, func() -> void: lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + s * 1.02, 0.5, from + way * off)), [Vector2(0.5, -0.24), Vector2(0.5, 0.24)], 10, "black"))
	for s: float in [-1.0, 1.0]:
		fill(x + s * 0.8 - 0.08, x + s * 0.8 + 0.08, 0.0, bed - 0.16, to - way * 2.2, to - way * 2.36, "steel")
	detail(at(x, bed - 0.3, from + way * LONG * 0.5), Vector3(0.9, 0.3, LONG - 1.0), "black")
	if docked:
		# The rubber round the door that keeps the cold in.
		for s: float in [-1.0, 1.0]:
			detail(at(x + s * 1.6, bed + 1.45, z - way * 0.06), Vector3(0.5, 3.3, 0.3), "black")
		detail(at(x, bed + 2.95, z - way * 0.06), Vector3(2.7, 0.4, 0.3), "black")


## Steel steps from the yard up to a dock door. `way` is as for _trailer().
func _steps(x: float, z: float, way: float, wide := 2.2) -> void:
	fill(x - wide * 0.5, x + wide * 0.5, FLOOR - 0.16, FLOOR, z, z + way * 1.4, "steel")
	flight(Vector3(x, 0, z + way * 3.6), Vector3(x, FLOOR, z + way * 1.4), wide, "steel", "yellow")
	for s: float in [-1.0, 1.0]:
		rail_z(x + s * (wide + RAIL_WIDE) * 0.5, minf(z, z + way * 1.4), maxf(z, z + way * 1.4), FLOOR, "yellow")


# ------------------------------------------------------------------ the warehouse

func _floor() -> void:
	for x: float in [-HX, -32.0]:
		for z: Vector2 in [Vector2(SOUTH, -12), Vector2(-12, 16), Vector2(16, NORTH)]:
			slab(x, x + 32.0, z.x, z.y, FLOOR, "concrete", FLOOR - VAULT, [[-59.1, -56.9, 5.2, 11.4], [-10.4, -4.2, -4.0, -2.0]].filter(func(h: Array) -> bool:
				return h[0] > x and h[1] < x + 32.0 and h[2] > z.x and h[3] < z.y))


func _shell() -> void:
	# In pieces, because only so many lamps shine on any one of them, and apart from
	# the walls, which are longer.
	_indoors(_floor)
	const T := 0.3
	const BAND := 8.6 # the windows are above this
	hollow(SHED, func() -> void:
		# North, with the way out to the gallery in the middle.
		wall_x(NORTH - T * 0.5, -HX, -2, FLOOR, BAND, "sky", [door(-56, 2.2, 2.5), door(-46, 2.7, 2.8), door(-26, 2.2, 2.5), door(-16, 2.7, 2.8)], T)
		once(func() -> void:
			fill(-2, 2, FLOOR, DECK, NORTH - T, NORTH, "sky")
			wall_x(NORTH - T * 0.5, -2, 2, DECK, BAND, "sky", [door(0, 3.0, 2.4)], T))
		# South, with a wide door in the middle.
		wall_x(SOUTH + T * 0.5, -HX, -2.6, FLOOR, BAND, "sky", [door(-54, 2.7, 2.8), door(-43, 2.2, 2.5), door(-32, 2.7, 2.8), door(-12, 2.2, 2.5)], T)
		once(func() -> void: fill(-2.6, 2.6, FLOOR + 3.8, BAND, SOUTH, SOUTH + T, "sky"))
		for z in [NORTH - T * 0.5, SOUTH + T * 0.5]:
			wall_x(z, -HX, 0, BAND, ROOF, "navy", row(-56, -8, 5, win(0, 4.4, 2.6, 0.9)), T)
		# The end, with the pipe bridge coming in.
		var w := -HX + T * 0.5
		wall_z(w, SOUTH + T, -29.2, FLOOR, BAND, "orange", [door(-33.6, 3.6, 3.4)], T)
		fill(-HX, -HX + T, FLOOR, DECK, -29.2, -26.8, "orange")
		wall_z(w, -29.2, -26.8, DECK, BAND, "orange", [door(-28, 1.9, 2.4)], T)
		wall_z(w, -26.8, NORTH - T, FLOOR, BAND, "orange", [door(-12, 5.0, 4.0), door(19.5, 4.0, 3.6), door(35.6, 3.0, 3.2)], T)
		wall_z(w, SOUTH + T, NORTH - T, BAND, ROOF, "navy", [win(-20, 4.4, 2.6, 0.9), win(2, 4.4, 2.6, 0.9), win(24, 4.4, 2.6, 0.9)], T))
	once(func() -> void: lid(-HX, HX, SOUTH, NORTH, ROOF, "dark", 0.3, 0.4))
	once(func() -> void: _cap(-HX - 0.2, HX + 0.2, SOUTH - 0.2, NORTH + 0.2, ROOF + 0.3, 0.3))
	# Ventilators on it, and under it girders and lamps.
	for p: Vector2 in [Vector2(-48, -20), Vector2(-48, 22), Vector2(-20, -24), Vector2(-22, 26), Vector2(-34, 2)]:
		overhead = true
		fill(p.x - 2.2, p.x + 2.2, ROOF + 0.3, ROOF + 1.9, p.y - 1.4, p.y + 1.4, "steel")
		overhead = false
		_cap(p.x - 2.1, p.x + 2.1, p.y - 1.3, p.y + 1.3, ROOF + 1.9, 0.16)
	overhead = true
	for x in [-50.0, -34.0, -17.0]:
		fill(x - 0.15, x + 0.15, ROOF - 0.6, ROOF, SOUTH + 0.3, NORTH - 0.3, "steel")
	for z in [-26.0, 2.6, 29.6]:
		fill(-HX + 0.3, 0, ROOF - 0.35, ROOF - 0.05, z - 0.1, z + 0.1, "steel")
	overhead = false
	for x in [-57.0, -42.0, -25.5, -8.5]:
		for z in [-33.0, -19.0, -6.0, 9.0, 22.0, 35.0]:
			lamp(x, ROOF, z, 0.35, 3.6)
	# Columns under the girders.
	for p: Vector2 in [Vector2(-50, -25.6), Vector2(-34, -25.6), Vector2(-50, 30.2), Vector2(-34, 30.2), Vector2(-17, 30.2)]:
		hollow(PARTITION, func() -> void: fill(p.x - 0.2, p.x + 0.2, FLOOR, ROOF - 0.6, p.y - 0.2, p.y + 0.2, "steel"))
		detail(at(p.x, FLOOR + 0.5, p.y), Vector3(0.5, 1.0, 0.5), "yellow")
	for l: Array in [[-56, 6.6, -4, 17.0, 2.6], [-34, 7.4, -13, 18.0, 2.8], [-38, 6.0, -34, 17.0, 2.0], [-38, 6.0, 35, 17.0, 2.0], [-24, 7.6, 14, 15.0, 1.8]]:
		light_up(Vector3(l[0], l[1], l[2]), l[3], l[4], 4.0, Color(0.92, 0.96, 1.0))
	once(func() -> void: light_up(Vector3(0, 7.2, -13), 18.0, 2.8, 4.4, Color(0.92, 0.96, 1.0)))
	# Letters nobody has to read: a stripe round the outside, and the number of a dock.
	for x in [-54.0, -43.0, -32.0, -22.0, -12.0]:
		detail(at(x, FLOOR + 3.7, SOUTH - 0.02), Vector3(0.9, 0.9, 0.06), "yellow")
	for x in [-56.0, -46.0, -36.0, -26.0, -16.0]:
		detail(at(x, FLOOR + 3.7, NORTH + 0.02), Vector3(0.9, 0.9, 0.06), "yellow")
	for z in [SOUTH - 0.02, NORTH + 0.02]:
		detail(at(-32, 7.0, z), Vector3(63.0, 0.5, 0.05), "navy")
	# Doors that are shut.
	for d: Array in [[-22.0, SOUTH - 0.02], [-36.0, NORTH + 0.02], [-7.4, NORTH + 0.02]]:
		detail(at(d[0], FLOOR + 1.45, d[1]), Vector3(2.8, 2.9, 0.08), "steel")
		for h in 5:
			detail(at(d[0], FLOOR + 0.3 + h * 0.56, d[1]), Vector3(2.7, 0.05, 0.12), "black")


## Pallet racking `long` metres along X, four loads high. Every third place or so is
## empty, and one sees through there.
func _pallet_rack(x: float, z: float, long: float) -> void:
	const HIGH := 7.0
	const DEEP := 1.2
	const LEVEL := 1.75
	var bays := roundi(long / 2.6)
	var bay := long / bays
	var y := FLOOR
	hollow(0.004, func() -> void:
		for i in bays + 1:
			for s: float in [-1.0, 1.0]:
				block(at(x - long * 0.5 + i * bay, y + HIGH * 0.5, z + s * (DEEP * 0.5 - 0.05)), Vector3(0.1, HIGH, 0.1), "orange"))
	for l in 4:
		var h := y + l * LEVEL
		if l > 0:
			block(at(x, h - 0.05, z), Vector3(long - 0.12, 0.1, DEEP - 0.02), "plank")
			for s: float in [-1.0, 1.0]:
				marking(Vector3(x, h, z + s * (DEEP * 0.5 - 0.05)), long - 0.12, 0.08, "yellow")
		for i in bays:
			var pick := fposmod(sin((x + i * 2.6) * 12.9 + (z + l * 1.3) * 78.2) * 437.5, 1.0)
			if pick < 0.28:
				continue
			var wide := 2.2 if pick > 0.55 else 1.1
			var tall := 0.75 + 0.65 * fposmod(pick * 7.3, 1.0)
			var color: String = ["wood", "sky", "plank", "wood", "teal", "timber"][int(pick * 97.0) % 6]
			var here := at(x - long * 0.5 + (i + 0.5) * bay + (0.0 if wide > 2.0 else (pick - 0.4) * 3.0), h + tall * 0.5, z)
			hollow(BOARD if made_of[color] == Surface.WOOD else TIN, func() -> void: block(here, Vector3(wide, tall, DEEP - 0.14), color))


## Five rows of racks, with a way across them in the middle.
func _racks() -> void:
	for i in 5:
		var z := -21.6 + i * 4.4
		for x in [-42.6, -25.4]:
			_pallet_rack(x, z, 13.0)
	for i in 4:
		var z := -19.4 + i * 4.4
		marking(Vector3(-34, FLOOR, z), 28.0, 0.1, "line_yellow")
	vehicle("forklift", Vector3(-34.2, FLOOR, -8.6), 8.0, "yellow")
	pallet(-30.6, FLOOR, -19.4, 8, 1.2)
	pallet(-44.4, FLOOR, -10.6, -6, 0.9)
	pallet(-22.4, FLOOR, -6.0, 4, 1.3)
	vehicle("pallet_truck", Vector3(-41, FLOOR, -15.0), 80.0, "red")
	crate(-27.2, FLOOR, -14.7, 1.0, 1.0, 12)


## Two rows of rooms with a corridor between them, all of insulated sheet metal.
func _cold_rooms() -> void:
	const HIGH := DECK - 0.3
	hollow(SHED, func() -> void:
		wall_z(-48.9, 4, 28, FLOOR, HIGH, "teal", [door(16, 2.2, 2.6)], 0.2)
		wall_x(4.1, -48.8, 0, FLOOR, HIGH, "teal", [door(-43, 1.9), door(-23.6, 1.9), door(-6, 1.9), win(-34.0, 1.8, 2.0, 0.95)], 0.2)
		wall_x(27.9, -48.8, 0, FLOOR, HIGH, "teal", [door(-45, 1.9), door(-27, 1.9), door(-4.4, 1.9), win(-12, 2.6, 2.0, 0.95)], 0.2)
		for z in [14.5, 17.5]:
			var first: bool = z < 16.0
			wall_x(z, -48.8, 0, FLOOR, HIGH, "teal" if first else "sky", [door(-39, 1.8), door(-20.4, 1.8)] if first else [door(-44.4, 1.8), door(-29.6, 1.8), door(-9.6, 1.8)], 0.2)
		for x in [-33.0, -17.0]:
			wall_z(x, 4.2, 14.4, FLOOR, HIGH, "teal", [door(9.8, 1.8)] if x < -20.0 else [door(7.4, 1.8)], 0.2)
			wall_z(x, 17.6, 27.8, FLOOR, HIGH, "sky", [door(21, 1.8)] if x < -20.0 else [door(24.6, 1.8)], 0.2))
	var y := FLOOR
	# South: fish on crates, a store with shelves, the packing room.
	crates(-46.4, y, 12.4, 0)
	crates(-37.4, y, 6.0, 10)
	pallet(-46.8, y, 6.8, 90, 1.5, "sky")
	pallet(-41.0, y, 10.6, 5, 1.0, "sky")
	pallet(-35.0, y, 12.6, 0, 1.4)
	rack(-28.6, y, 13.6, 6.6, 0, 2.7, 0.9, "yellow", 3)
	rack(-28.6, y, 9.4, 5.0, 0, 2.7, 0.9, "yellow", 3)
	lockers(-18.4, y, 13.0, 1.8, 0, "red", 1.9)
	table(-11.6, y, 9.6, 3.6)
	table(-3.0, y, 11.0, 3.2)
	pallet(-15.6, y, 12.6, 0, 1.2)
	counter(-12.0, y, 13.6, 4.4, 0, "steel")
	# North: ice, the blast freezers, hanging rails.
	for z in [20.0, 25.4]:
		machine(-40.4, y, z, 3.4, 2.5, 1.5, 0.0 if z < 22.0 else 180.0, "navy")
	pallet(-47.0, y, 20.4, 0, 1.6, "teal")
	pallet(-35.6, y, 26.2, 90, 1.3, "teal")
	rack(-22.4, y, 18.7, 7.6, 0, 2.7, 0.9, "red", 3)
	crates(-31.2, y, 26.4, 0)
	pallet(-19.0, y, 26.6, 0, 1.3)
	pallet(-25.0, y, 23.6, 14, 0.9)
	machine(-14.6, y, 20.0, 2.6, 2.4, 1.6, 90, "green")
	machine(-3.6, y, 19.0, 3.4, 2.4, 1.6, 0, "green")
	pallet(-7.6, y, 25.8, 4, 1.2, "orange")
	hollow(TIN, func() -> void:
		for x in [-46.0, -38.0]:
			overhead = true
			fill(x - 2.6, x + 2.6, y + 2.7, y + 3.3, 4.4, 5.4, "steel")
			overhead = false)
	# The corridor is long: things stand along it, first on one side and then the other.
	pallet(-34.4, y, 16.85, 0, 1.7)
	pallet(-25.4, y, 15.15, 0, 1.6, "sky")
	lockers(-15.4, y, 17.1, 1.8, 0, "red", 2.2, 0.6)
	pallet(-46.6, y, 15.15, 0, 1.4)
	once(func() -> void: machine(0, y, 15.35, 2.0, 2.4, 1.4, 0, "navy"))
	for l: Array in [[-41, 9.4], [-25, 11.6], [-25, 22.6], [-41, 22.8], [-8, 9.4], [-8, 22.4], [-41, 16], [-14, 16]]:
		lamp(l[0], HIGH, l[1], 1.8, 0.22)
	light_up(Vector3(-33, HIGH - 0.6, 16), 13.0, 1.4, 1.8, Color(0.75, 0.9, 1.0))
	once(func() -> void: light_up(Vector3(0, HIGH - 0.6, 17), 13.0, 1.4, 1.8, Color(0.75, 0.9, 1.0)))


## The floor on top of them: fans, spare parts and a foreman's room of glass.
func _mezzanine() -> void:
	for x in [-49.0, -24.5]:
		slab(x, x + 24.5, 4, 28, DECK, "cement", 0.3)
	rail_x(4.06, -49, 0, DECK, "yellow", [[-17, 2.0], [-33, Ladder.WIDTH + 0.3]])
	rail_x(27.94, -49, -2, DECK, "yellow")
	rail_z(-48.94, 4.12, 27.88, DECK, "yellow", [[18.4, 2.0]])
	ladder(Vector3(-33, FLOOR, 3.95), DECK, Vector3(0, 0, -1), "steel", 0.05)
	# Up from the lobby.
	flight(Vector3(-50.1, FLOOR, 26.0), Vector3(-50.1, DECK, 19.5), 2.0, "steel", "yellow", [1, -1])
	fill(-51.3, -49, DECK - 0.2, DECK, 17.4, 19.5, "steel")
	rail_z(-51.24, 17.4, 19.5, DECK, "yellow")
	rail_x(17.46, -51.18, -49, DECK, "yellow")
	# The foreman's room.
	var y := DECK
	hollow(PARTITION, func() -> void:
		wall_z(-8.94, 11, 21, y, y + 1.0, "navy", [[13, 1.8, 1.0]], 0.12)
		wall_x(11.06, -8.88, 0, y, y + 1.0, "navy", [[-3.4, 1.8, 1.0]], 0.12)
		wall_x(20.94, -8.88, 0, y, y + 1.0, "navy", [[-6, 1.8, 1.0]], 0.12)
		for p: Vector2 in [Vector2(-8.94, 11.06), Vector2(-8.94, 20.94), Vector2(-8.94, 14.0), Vector2(-4.4, 11.06), Vector2(-2.4, 11.06), Vector2(-5.0, 20.94), Vector2(-7.0, 20.94)]:
			fill(p.x - 0.07, p.x + 0.07, y + 1.0, y + 2.7, p.y - 0.07, p.y + 0.07, "dark"))
	overhead = true
	fill(-9.2, 0, y + 2.7, y + 2.85, 10.8, 21.2, "dark")
	overhead = false
	tint = GlassPane.GREY
	for z in [15.7, 19.2]:
		pane(at(-8.94, y + 1.85, z, 90), Vector3(3.3, 1.66, 0.03))
	pane(at(-6.6, y + 1.85, 11.06), Vector3(4.2, 1.66, 0.03))
	once(func() -> void:
		pane(at(0, y + 1.85, 11.06), Vector3(4.6, 1.66, 0.03))
		for x in [-2.4, 2.4]:
			pane(at(x, y + 1.85, 20.94), Vector3(4.7, 1.66, 0.03)))
	tint = GlassPane.CLEAR
	table(-6.4, y, 18.4, 2.2, 90)
	table(-1.6, y, 14.6, 2.4)
	lockers(-3.0, y, 20.4, 1.8, 0, "red", 1.8)
	lamp(-4, y + 2.7, 16, 2.4, 0.24)
	# Outside it.
	for p: Vector2 in [Vector2(-42, 10), Vector2(-28, 22), Vector2(-14, 24.6)]:
		machine(p.x, y, p.y, 3.0, 1.7, 1.7, 0, "teal")
		hollow(TIN, func() -> void: lathe(at(p.x, y + 1.7, p.y), [Vector2(0.62, 0.0), Vector2(0.62, 0.2)], 10, "dark"))
	pipe(Vector3(-40.4, y + 0.6, 10), Vector3(-29.4, y + 0.6, 21.4), 0.12, "red")
	crates(-24, y, 9.0, 30)
	crates(-43.6, y, 24.6, 100)
	crates(-34.6, y, 14.8, 10, false)
	pallet(-21.4, y, 16.2, 10, 1.3)
	pallet(-38.0, y, 19.6, 80, 1.0)
	rack(-14.4, y, 14.6, 5.0, 90, 2.4, 0.9, "orange", 3)


## Over the racks and the sorting floor.
func _catwalks() -> void:
	var y := DECK
	hollow(PARTITION, func() -> void:
		for x: float in [-HX + 0.3, -32.0]:
			fill(x, minf(x + 32.0, 0.0) if x > -40.0 else -32.0, y - 0.18, y, -29, -27, "steel")
		fill(-18, -16, y - 0.18, y, -27, 4, "steel"))
	rail_x(-26.94, -HX + 0.3, -36, y, "yellow")
	rail_x(-26.94, -36, 0, y, "yellow", [[-17, 2.0]])
	rail_x(-29.06, -HX + 0.3, -36, y, "yellow")
	rail_x(-29.06, -36, -16.4, y, "yellow")
	rail_z(-18.06, -26.88, 4, y, "yellow")
	rail_z(-15.94, -26.88, 4, y, "yellow")
	for p: Vector2 in [Vector2(-57, -28), Vector2(-44, -28), Vector2(-26, -28), Vector2(-17, -16), Vector2(-17, -5)]:
		hollow(TIN, func() -> void: fill(p.x - 0.1, p.x + 0.1, FLOOR, y - 0.18, p.y - 0.1, p.y + 0.1, "steel"))
	# The dispatcher's box over the south docks, and the stairs up to it.
	flight(Vector3(-22.9, FLOOR, -30.12), Vector3(-16.4, y, -30.12), 1.9, "steel", "yellow", [-1])
	hollow(PARTITION, func() -> void: fill(-16.4, 0, y - 0.18, y, -35.6, -29, "steel"))
	rail_z(-16.34, -35.6, -31.1, y, "yellow")
	rail_x(-35.54, -16.28, -9, y, "yellow")
	hollow(PARTITION, func() -> void:
		wall_z(-8.94, -35.6, -29, y, y + 1.0, "red", [[-31, 1.8, 1.0]], 0.12)
		fill(-8.88, 0, y, y + 1.0, -35.6, -35.48, "red")
		fill(-8.88, 0, y, y + 1.0, -29.12, -29, "red")
		for p: Vector2 in [Vector2(-8.94, -35.54), Vector2(-8.94, -29.06), Vector2(-8.94, -32.0), Vector2(-4.5, -29.06), Vector2(-4.5, -35.54)]:
			fill(p.x - 0.06, p.x + 0.06, y + 1.0, y + 2.6, p.y - 0.06, p.y + 0.06, "dark"))
	overhead = true
	fill(-9.2, 0, y + 2.6, y + 2.75, -35.8, -28.8, "dark")
	overhead = false
	for z in [-35.54, -29.06]:
		pane(at(-6.72, y + 1.8, z), Vector3(4.3, 1.56, 0.03))
		once(func() -> void:
			for x in [-2.2, 2.2]:
				pane(at(x, y + 1.8, z), Vector3(4.3, 1.56, 0.03)))
	pane(at(-8.94, y + 1.8, -33.77, 90), Vector3(3.3, 1.56, 0.03))
	table(-5.4, y, -34.4, 3.0)
	table(-1.8, y, -30.4, 2.2)
	lamp(-4.4, y + 2.6, -32.3, 2.2, 0.24)
	for x in [-16.0, -8.6]:
		hollow(TIN, func() -> void: fill(x - 0.1, x + 0.1, FLOOR, y - 0.18, -35.4, -35.2, "steel"))


## A conveyor along X or Z: a belt on legs with parcels on it, its top at `high`.
func _belt(a: Vector3, b: Vector3, high := 0.9, wide := 1.0) -> void:
	var middle := (a + b) * 0.5
	var long := a.distance_to(b)
	var here := at(middle.x, a.y, middle.z, rad_to_deg(atan2(b.x - a.x, b.z - a.z)))
	hollow(TIN, func() -> void:
		block(here * at(0, high - 0.16, 0), Vector3(wide, 0.32, long), "steel")
		var n := maxi(roundi(long / 2.4), 1)
		for i in n + 1:
			block(here * at(0, (high - 0.32) * 0.5, (float(i) / n - 0.5) * (long - 0.2)), Vector3(wide - 0.1, high - 0.32, 0.07), "steel"))
	detail(here * at(0, high + 0.01, 0), Vector3(wide - 0.16, 0.03, long), "black")
	for s: float in [-1.0, 1.0]:
		detail(here * at(s * (wide * 0.5 - 0.02), high + 0.03, 0), Vector3(0.06, 0.1, long), "yellow")
	var from := 0.7
	while from < long - 0.6:
		var pick := fposmod(sin(a.x * 3.1 + a.z * 1.7 + from * 5.3) * 91.7, 1.0)
		if pick > 0.35:
			var size := 0.34 + pick * 0.3
			hollow(0.012, func() -> void: block(here * at((pick - 0.65) * 0.3, high + 0.02 + size * 0.4, from - long * 0.5, pick * 70.0), Vector3(size, size * 0.8, size * 1.2), ["wood", "plank", "timber"][int(pick * 10.0) % 3]))
		from += 1.15


func _sorting() -> void:
	var y := FLOOR
	_belt(Vector3(-15, y, -23), Vector3(-3, y, -23))
	_belt(Vector3(-13.6, y, -20.6), Vector3(-13.6, y, -9.0))
	_belt(Vector3(-11.4, y, -7.6), Vector3(-3.4, y, -7.6))
	_belt(Vector3(-13.6, y, -6.4), Vector3(-13.6, y, 1.4))
	# One climbs to the mezzanine, over a frame that keeps heads from being knocked.
	once(func() -> void:
		hollow(PARTITION, func() -> void: ramp(Vector3(0, y + 1.0, -5.4), Vector3(0, DECK + 1.0, 5.2), 0.9, "steel", 0.3))
		for z in [-3.0, 0.8]:
			hollow(TIN, func() -> void: fill(-0.45, 0.45, y, y + 1.0 + (z + 5.4) * 0.35 - 0.3, z - 0.06, z + 0.06, "steel"))
		_belt(Vector3(0, y, -9.6), Vector3(0, y, -5.4), 1.0, 0.9)
		_belt(Vector3(0, DECK, 5.2), Vector3(0, DECK, 9.8), 1.0, 0.9))
	# Chutes, sacks and trolleys of sheet metal.
	machine(-9.4, y, -17.4, 1.6, 2.1, 2.2, 90, "yellow")
	machine(-7.6, y, 1.2, 2.6, 1.9, 1.3, 180, "yellow")
	for p: Vector2 in [Vector2(-6.0, -25.2), Vector2(-9.0, -25.4), Vector2(-15.9, -12.0)]:
		hollow(TIN, func() -> void: block(at(p.x, y + 0.75, p.y), Vector3(1.4, 1.3, 1.0), "green"))
	pallet(-4.6, y, -18.6, 20, 1.1)
	pallet(-7.4, y, -11.2, -8, 1.2)
	crates(-1.6, y, -21.0, 6, false)


## The west end of the hall: where lorries' papers are seen to and trucks charged.
func _lobby() -> void:
	var y := FLOOR
	guard([-59.1, -56.9, 5.2, 11.4], y, "yellow", ["z1"])
	for z in [-22.6, -18.8, -6.0]:
		vehicle("forklift", Vector3(-61.6, y, z), 90.0, "orange")
	lockers(-63.3, y, -3.0, 2.4, 90, "teal")
	lockers(-63.3, y, 13.0, 4.0, 90, "teal")
	counter(-54.0, y, -5.4, 4.0, 90, "wood", 1.1)
	counter(-55.6, y, -7.2, 2.6, 0, "wood", 1.1)
	pallet(-53.6, y, -16.4, 4, 1.4)
	pallet(-53.4, y, -18.0, -3, 1.1)
	crates(-61.8, y, 25.0, 90)
	pallet(-55.0, y, 22.8, 90, 1.2)
	vehicle("pallet_truck", Vector3(-53.0, y, 3.0), 200.0, "yellow")
	reel(-53.2, y, 0.0, 70)
	# Boards round the counter, to lean on and to hide behind.
	boards(Vector3(-57.4, y, -14.6), Vector3(-57.4, y, -20.6), 1.2)


## What stands behind the dock doors.
func _dock_floor() -> void:
	var y := FLOOR
	for p: Array in [[-60.4, 38.6, 0, 1.4, "wood"], [-51.0, 38.8, 4, 1.2, "wood"], [-50.8, 36.2, -4, 0.9, "teal"], [-42.6, 38.4, 10, 1.4, "wood"], [-32.4, 37.4, 0, 1.3, "wood"], [-30.8, 37.6, 6, 0.9, "wood"], [-21.0, 38.4, 0, 1.4, "sky"], [-21.2, 34.0, 12, 1.0, "wood"], [-11.6, 38.8, 0, 1.4, "wood"], [-9.0, 34.6, -8, 1.1, "wood"], [-28.6, 31.2, 90, 1.3, "wood"],
			[-60.6, -31.0, 0, 1.3, "wood"], [-48.4, -34.8, 0, 1.4, "wood"], [-46.8, -35.0, 8, 1.0, "sky"], [-37.4, -36.4, 0, 1.4, "wood"], [-26.6, -35.2, 4, 1.4, "wood"], [-25.0, -34.6, -6, 1.1, "wood"], [-53.6, -26.0, 90, 1.2, "wood"], [-19.4, -35.0, 10, 1.2, "teal"], [-6.4, -32.0, 0, 1.4, "wood"], [-13.6, -31.8, 5, 1.0, "wood"]]:
		pallet(p[0], y, p[1], p[2], p[3], p[4])
	vehicle("forklift", Vector3(-25.4, y, 34.6), 200.0, "yellow")
	vehicle("forklift", Vector3(-44.0, y, -29.6), -40.0, "yellow")
	for x in [-49.0, -39.6, -19.0]:
		boards(Vector3(x, y, 39.0), Vector3(x, y, 41.6), 1.3, "plank")
	for x in [-57.6, -35.6, -28.4]:
		boards(Vector3(x, y, -37.6), Vector3(x, y, -35.0), 1.3, "plank")


## And before them: trailers with their doors open, and steps.
func _docks() -> void:
	_trailer(-46, NORTH, 1.0, "red", -1.0)
	_trailer(-16, NORTH, 1.0, "green", 1.0)
	_trailer(-36, NORTH, 1.0, "teal")
	_trailer(-54, SOUTH, -1.0, "yellow", 1.0)
	_trailer(-32, SOUTH, -1.0, "red", 1.0)
	_trailer(-22, SOUTH, -1.0, "sky")
	_steps(-56, NORTH, 1.0)
	_steps(-26, NORTH, 1.0)
	_steps(-43, SOUTH, -1.0)
	_steps(-12, SOUTH, -1.0)
	once(func() -> void: incline(Vector3(0, 0, SOUTH - 6.0), Vector3(0, FLOOR, SOUTH), 5.2, "steel", "yellow", [1, -1]))
	# Ramps up to the doors at the end.
	for z in [-33.6, -12.0, 19.5, 35.6]:
		var wide := {-33.6: 3.6, -12.0: 5.0, 19.5: 4.0, 35.6: 3.0}[z] as float
		incline(Vector3(-HX - 5.6, 0, z), Vector3(-HX, FLOOR, z), wide, "steel", "yellow")
	wall_lamp(-HX - 0.02, 5.6, 4.0, -90, 14.0, 1.8)


# ------------------------------------------------------------------ below

func _tunnel() -> void:
	var low := BED - 0.4
	var portal := -76.0
	# From side to side.
	fill(portal, -12, low, BED, -0.3, 3.7, "cement")
	fill(portal, -12, BED, VAULT - 0.05, -0.3, 0.0, "concrete")
	fill(portal, -59.1, BED, VAULT - 0.05, 3.4, 3.7, "concrete")
	fill(-56.9, -1.6, BED, VAULT - 0.05, 3.4, 3.7, "concrete")
	overhead = true
	fill(portal, -HX, VAULT - 0.05, -0.06, -0.3, 3.7, "concrete")
	overhead = false
	fill(portal - 0.7, portal + 0.1, low, 0.7, -1.6, 0.0, "concrete")
	fill(portal - 0.7, portal + 0.1, low, 0.7, 3.4, 5.0, "concrete")
	fill(portal - 0.7, portal + 0.3, VAULT - 0.05, 0.7, 0.0, 3.4, "concrete")
	# Up into the lobby.
	fill(-59.1, -56.9, low, BED, 3.7, 11.4, "cement")
	for x in [-59.25, -56.75]:
		fill(x - 0.15, x + 0.15, low, VAULT, 3.7, 11.7, "concrete")
	fill(-59.1, -56.9, low, VAULT, 11.4, 11.7, "concrete")
	flight(Vector3(-58, BED, 4.4), Vector3(-58, FLOOR, 11.4), 2.2, "steel", "steel", [])
	# The plant room, with stairs up to the sorting floor.
	once(func() -> void: slab(-12, 12, -12, 3.7, BED, "cement", 0.4))
	fill(-12.3, -12, low, VAULT, -12.3, -0.3, "concrete")
	fill(-12, -1.6, low, VAULT, -12.3, -12, "concrete")
	flight(Vector3(-3.4, BED, -3), Vector3(-10.4, FLOOR, -3), 1.7, "steel", "yellow")
	guard([-10.4, -4.2, -4.0, -2.0], FLOOR, "yellow", ["x0"])
	once(func() -> void:
		machine(0, BED, 1.4, 2.6, 2.0, 1.8, 0, "teal")
		machine(0, BED, -9.0, 2.8, 1.7, 1.5, 180, "green"))
	machine(-10.8, BED, -7.4, 1.6, 1.9, 3.2, 0, "navy")
	pipe(Vector3(-10.8, BED + 2.3, -6.0), Vector3(-10.8, BED + 2.3, -0.2), 0.16, "red")
	pipe(Vector3(-10.8, BED + 1.9, -6.8), Vector3(-0.8, BED + 2.35, -9.0), 0.14, "yellow")
	drums(-5.4, BED, -10.6, 0, ["yellow", "navy", "yellow"])
	crate(-7.0, BED, 2.7, 0.9, 0.9, 6)
	for x in [-6.4]:
		column(x, -7.0, BED, VAULT, 0.6, "concrete")
	# The arms north and south, each to two flights up into the yard.
	for way: float in [1.0, -1.0]:
		var from := 3.4 if way > 0.0 else -12.0
		var near := 52.6 if way > 0.0 else -50.6
		var far := near + way * 2.4
		fill(-1.9, 0, low, BED, from, near, "cement")
		fill(-1.9, -1.6, BED, VAULT - 0.05, from + way * 0.3, near, "concrete")
		overhead = true
		fill(-1.9, 0, VAULT - 0.05, -0.06, NORTH if way > 0.0 else SOUTH, near, "concrete")
		fill(-3.7, 0, VAULT - 0.05, -0.06, near, far, "concrete")
		overhead = false
		fill(-9.4, 0, low, BED, near, far, "cement")
		fill(-9.4, -1.9, BED, -0.06, near - way * 0.3, near, "concrete")
		fill(-9.4, 0, BED, -0.06, far, far + way * 0.3, "concrete")
		var z := near + way * 1.2
		flight(Vector3(-2.6, BED, z), Vector3(-9.2, 0, z), 2.4, "steel", "steel", [])
		guard([-9.2, -3.7, minf(near, far), maxf(near, far)], 0.0, "yellow", ["x0"])
		once(func() -> void: fill(-0.35, 0.35, BED, VAULT - 0.05, far - way * 0.6, far, "concrete"))
		for off in [12.0, 30.0]:
			lamp(-0.8, VAULT, from + way * off, 0.24, 1.6)
		pipe(Vector3(-1.4, BED + 2.35, from + way), Vector3(-1.4, BED + 2.35, near - way), 0.1, "red")
	once(func() -> void:
		light_up(Vector3(0, VAULT - 0.4, 30), 10.0, 1.2, 1.4)
		light_up(Vector3(0, VAULT - 0.4, -32), 10.0, 1.2, 1.4)
		crate(1.0, BED, 20, 0.9, 0.9, 10)
		crate(-0.9, BED, 36, 0.9, 0.9, -8)
		crate(0.9, BED, -26, 0.9, 0.9, 4)
		drum(-1.0, BED, -40, "red")
		strip_light(0, VAULT, -5.0, true, 13.0, 1.6, 1.8))
	# Pipes, lamps and things to hide behind along it.
	for h: float in [2.0, 2.35]:
		pipe(Vector3(-55.8, BED + h, 3.24), Vector3(-13, BED + h, 3.24), 0.12, "yellow" if h > 2.2 else "red")
	for x in [-68.0, -50.0, -36.0, -22.0]:
		lamp(x, VAULT - 0.05 if x < -HX else VAULT, 1.7, 1.6, 0.24)
	light_up(Vector3(-62, VAULT - 0.4, 1.7), 10.0, 1.4, 1.6)
	light_up(Vector3(-32, VAULT - 0.4, 1.7), 10.0, 1.4, 1.6)
	crate(-66.4, BED, 0.7, 1.0, 1.0, 5)
	crate(-46.0, BED, 0.7, 1.0, 1.1, -5)
	crate(-27.0, BED, 2.7, 1.0, 1.0, 8)
	drums(-37.6, BED, 0.5, 0, ["navy", "red"])


# ------------------------------------------------------------------ north

## A covered way for a conveyor from the mezzanine over the yard to the railway.
func _gallery() -> void:
	const END := 86.0
	var y := DECK
	# Indoors, over the docks.
	once(func() -> void: fill(-2, 2, y - 0.25, y, 28, NORTH - 0.3, "steel"))
	rail_z(-1.94, 28, NORTH - 0.3, y, "yellow")
	hollow(TIN, func() -> void: fill(-1.9, -1.7, FLOOR, y - 0.25, 34.0, 34.2, "steel"))
	# Outdoors.
	once(func() -> void:
		hollow(PARTITION, func() -> void: fill(-2, 2, y - 0.25, y, NORTH - 0.3, END + 0.3, "steel"))
		overhead = true
		hollow(TIN, func() -> void: fill(-2.15, 2.15, y + 2.6, y + 2.74, NORTH, END, "dark"))
		overhead = false
		_cap(-2.1, 2.1, NORTH, END - 0.1, y + 2.74)
		_belt(Vector3(1.4, y, 30), Vector3(1.4, y, 85), 0.9, 0.8)
		light_up(Vector3(0, y + 2.3, 64), 14.0, 0.0, 1.8)
		for z in [52.0, 74.0]:
			lamp(0, y + 2.6, z, 0.24, 1.6))
	hollow(TIN, func() -> void:
		fill(-2, -1.9, y, y + 0.9, NORTH, END, "sky")
		fill(-2, -1.9, y + 2.5, y + 2.6, NORTH, END, "sky")
		for i in 11:
			var z := NORTH + 0.06 + i * (END - NORTH - 0.12) / 10.0
			fill(-2, -1.9, y + 0.9, y + 2.5, z - 0.06, z + 0.06, "sky"))
	for i in 10:
		pane(at(-1.95, y + 1.7, NORTH + 0.06 + (i + 0.5) * (END - NORTH - 0.12) / 10.0, 90), Vector3(4.2, 1.56, 0.03))
	# What it stands on.
	for z in [47.6, 61.0, 71.0, 81.0]:
		hollow(PARTITION, func() -> void: strut(Vector3(-3.0, -0.3, z), Vector3(-1.7, y - 0.3, z), 0.26, "steel"))
		detail(at(0, 2.5, z), Vector3(4.6, 0.14, 0.14), "steel")
		detail(at(-3.0, 0.5, z), Vector3(0.44, 1.0, 0.44), "yellow")


func _transfer_shed() -> void:
	const X := 38.0
	const S := 86.0
	const N := 109.0
	const HIGH := 8.2
	hollow(SHED, func() -> void:
		wall_x(S + 0.1, -X, -2, 0, HIGH, "red", [[-30, 2.2, FLOOR + 2.4, FLOOR, false], [-14, 2.2, FLOOR + 2.4, FLOOR, false], [-22, 4.0, FLOOR + 2.3, FLOOR + 1.0], [-7, 3.0, FLOOR + 2.3, FLOOR + 1.0]], 0.2)
		once(func() -> void:
			fill(-2, 2, 0, DECK, S, S + 0.2, "red")
			wall_x(S + 0.1, -2, 2, DECK, HIGH, "red", [door(0, 3.4, 2.4)], 0.2))
		wall_x(N - 0.1, -X, 0, 0, HIGH, "red", [[-26, 2.0, FLOOR + 2.4, FLOOR, false], [-6, 2.0, FLOOR + 2.4, FLOOR, false], [-16, 4.4, FLOOR + 2.3, FLOOR + 1.0], [-34, 3.0, 2.8]], 0.2)
		wall_z(-X + 0.1, S + 0.2, N - 0.2, 0, HIGH, "red", [door(TRACK_1, 4.0, 5.2), door(98.0, 3.0, 2.8), door(TRACK_2, 4.0, 5.2)], 0.2))
	once(func() -> void: gable(-X, X, S, N, HIGH, 3.4, true, "snow", "red"))
	# Platforms as high as the floors of the wagons, a ramp at either end.
	once(func() -> void:
		fill(-32, 32, 0, FLOOR, S + 0.2, TRACK_1 - 1.45, "concrete")
		fill(-31, 31, 0, FLOOR, TRACK_1 + 1.45, TRACK_2 - 1.45, "concrete")
		fill(-32, 32, 0, FLOOR, TRACK_2 + 1.45, N - 0.2, "concrete"))
	incline(Vector3(-36.4, 0, 98.0), Vector3(-31, FLOOR, 98.0), 3.4, "steel", "yellow")
	incline(Vector3(-36.6, 0, 88.6), Vector3(-32, FLOOR, 88.6), 2.8, "steel", "yellow", [-1, 1])
	for z in [TRACK_1 - 1.55, TRACK_1 + 1.55, TRACK_2 - 1.55, TRACK_2 + 1.55]:
		marking(Vector3(-15.5, FLOOR, z), 31.0, 0.16, "line_yellow")
	for s: Array in [[-30.0, S, -1.0], [-14.0, S, -1.0], [-26.0, N, 1.0], [-6.0, N, 1.0]]:
		_steps(s[0], s[1], s[2], 2.0)
	# Wagons with both doors open: a way from one platform to the next.
	wagon("box", -24, 0, TRACK_1, 90, "navy")
	wagon("open", -11.6, 0, TRACK_1, 90, "green")
	wagon("box", -9.0, 0, TRACK_2, 90, "olive")
	wagon("box", -20.6, 0, TRACK_2, 90, "orange")
	# The landing of the gallery, with stairs down between the tracks.
	once(func() -> void:
		hollow(PARTITION, func() -> void: fill(-4, 4, DECK - 0.25, DECK, S + 0.3, 97.8, "steel"))
		rail_x(97.74, -4, 4, DECK, "yellow")
		_belt(Vector3(1.4, DECK, 87.4), Vector3(1.4, DECK, 93.6), 0.9, 0.8))
	rail_z(-3.94, S + 0.3, 97.68, DECK, "yellow", [[96.4, 2.0]])
	flight(Vector3(-10.4, FLOOR, 96.4), Vector3(-4, DECK, 96.4), 1.9, "steel", "yellow")
	for z in [90.0, 97.4]:
		hollow(TIN, func() -> void: fill(-3.6, -3.4, FLOOR, DECK - 0.25, z - 0.1, z + 0.1, "steel"))
	_indoors(_platforms)
	once(func() -> void: light_up(Vector3(0, 7.0, 98), 20.0, 1.2, 2.2))
	light_up(Vector3(-24, 6.4, 97), 20.0, 1.2, 2.2)
	for x in [-30.0, -18.0]:
		for z in [90.0, 98.0, 106.0]:
			lamp(x, HIGH, z, 2.4, 0.24)
	wall_lamp(-22, 6.0, S - 0.02, 180)


func _platforms() -> void:
	crates(-27.4, FLOOR, 99.4, 10)
	crates(-15.4, FLOOR, 99.6, 80)
	pallet(-21.6, FLOOR, 95.4, 0, 1.4)
	pallet(-12.4, FLOOR, 99.8, 8, 1.1, "teal")
	pallet(-26.6, FLOOR, 88.0, 0, 1.4)
	pallet(-19.0, FLOOR, 87.4, 0, 1.2, "sky")
	pallet(-10.4, FLOOR, 88.2, 12, 1.4)
	pallet(-29.0, FLOOR, 107.4, 0, 1.4)
	pallet(-13.0, FLOOR, 107.6, 0, 1.2)
	drums(-2.4, FLOOR, 107.0, 90)
	vehicle("forklift", Vector3(-6.2, FLOOR, 99.6), 250.0, "yellow")
	counter(-29.0, FLOOR, 95.2, 2.6, 0, "wood", 1.1)


func _siding() -> void:
	once(func() -> void:
		for z in [TRACK_1, TRACK_2]:
			for s: float in [-0.72, 0.72]:
				detail(at(0, 0.05, z + s), Vector3(304, 0.14, 0.08), "steel")
			for i in 254:
				marking(Vector3(-151.8 + i * 1.2, 0.0, z), 0.28, 2.3, "timber"))
	locomotive(-133, 0, TRACK_1, 90, "yellow")
	wagon("box", -118, 0, TRACK_1, 90, "red")
	wagon("tank", -106, 0, TRACK_1, 90, "navy")
	wagon("box", -88, 0, TRACK_1, 90, "teal")
	wagon("flat", -76, 0, TRACK_1, 90)
	_reefer(-76, WAGON_FLOOR, TRACK_1, 90, "orange")
	wagon("open", -58, 0, TRACK_1, 90, "green")
	wagon("tank", -140, 0, TRACK_2, 90, "sky")
	wagon("flat", -124, 0, TRACK_2, 90)
	_reefer(-124, WAGON_FLOOR, TRACK_2, 90, "teal")
	wagon("box", -100, 0, TRACK_2, 90, "red")
	wagon("open", -84, 0, TRACK_2, 90, "navy")
	wagon("box", -66, 0, TRACK_2, 90, "green")
	for x in [-112.0, -94.0, -51.0]:
		crates(x, 0, 98.0, x)
	pallet(-130, 0, 98.4, 10, 1.3)
	reel(-72, 0, 98, 40)
	drums(-80.4, 0, 97.6, 0, ["red", "red", "navy", "yellow"])
	_heap(-104, 97.6, 4.2, 1.7, 30)
	_heap(-62, 98.2, 4.6, 1.8, 100)
	_heap(-142, 97.0, 4.8, 2.0, 0)
	# The signal box: a room of glass on a plinth of concrete.
	fill(-66, -60, -0.3, 2.9, 81, 86, "concrete")
	var y := 3.1
	fill(-66.4, -59.6, 2.9, y, 80.6, 86.4, "steel")
	hollow(PARTITION, func() -> void:
		wall_z(-66.34, 80.6, 86.4, y, y + 0.9, "green", [], 0.12)
		wall_z(-59.66, 80.6, 86.4, y, y + 0.9, "green", [[82.4, 1.8, 0.9]], 0.12)
		wall_x(80.66, -66.28, -59.72, y, y + 0.9, "green", [], 0.12)
		wall_x(86.34, -66.28, -59.72, y, y + 0.9, "green", [], 0.12)
		for px in [-66.34, -59.66]:
			for pz in [80.66, 86.34]:
				fill(px - 0.06, px + 0.06, y + 0.9, y + 2.5, pz - 0.06, pz + 0.06, "green")
		fill(-59.72, -59.6, y + 0.9, y + 2.5, 83.3, 83.42, "green"))
	overhead = true
	fill(-66.8, -59.2, y + 2.5, y + 2.65, 80.2, 86.8, "dark")
	overhead = false
	_cap(-66.7, -59.3, 80.3, 86.7, y + 2.65, 0.2)
	for z in [80.66, 86.34]:
		for x in [-64.6, -61.4]:
			pane(at(x, y + 1.7, z), Vector3(3.1, 1.56, 0.03))
	pane(at(-66.34, y + 1.7, 83.5, 90), Vector3(5.4, 1.56, 0.03))
	pane(at(-59.66, y + 1.7, 84.86, 90), Vector3(2.8, 1.56, 0.03))
	flight(Vector3(-58.6, 0, 76.9), Vector3(-58.6, y, 81.4), 1.7, "steel", "yellow", [1, -1])
	fill(-59.6, -57.6, y - 0.2, y, 81.4, 83.5, "steel")
	rail_z(-57.66, 81.4, 83.5, y, "yellow")
	rail_x(83.44, -59.6, -57.72, y, "yellow")
	hollow(TIN, func() -> void: fill(-57.8, -57.64, 0, y - 0.2, 83.2, 83.36, "steel"))
	counter(-65.7, y, 83.5, 3.6, 90, "steel", 1.0, 0.6)
	# A lane behind the tracks.
	for p: Array in [[-120, 113, 60], [-72, 113.4, 100], [-30, 114, 80]]:
		_heap(p[0], p[1], 5.0, 1.9, p[2])
	vehicle("truck", Vector3(-94, ground(-94, 113.4), 113.4), 96.0, "olive")
	container(-48, 0, 113.4, 84, "yellow")
	crates(-14, ground(-14, 113), 113, 20)
	boards(Vector3(-110, 0, 109.4), Vector3(-101, 0, 109.4), 1.2)
	boards(Vector3(-64, 0, 109.4), Vector3(-56, 0, 109.4), 1.2)


func _north_yard() -> void:
	vehicle("lorry", Vector3(-46.0, 0, 68.4), 96.0, "sky")
	vehicle("lorry", Vector3(-29.4, 0, 63.4), 180.0, "red")
	_trailer(-56.0, 60.0, 1.0, "green", 0.0, false)
	_trailer(-13.0, 64.0, 1.0, "orange", 1.0, false)
	crates(-21.6, 0, 57.0, 30)
	crates(-39.0, 0, 77.0, 0)
	pallet(-51.0, 0, 56.4, 20, 1.2)
	pallet(-36.4, 0, 60.4, 80, 1.3)
	dragon(-64, 0, 50, 10)
	dragon(-64, 0, 54.6, -14)
	dragon(-22.4, 0, 70.6, 30)
	crates(-62.6, 0, 66.6, 20)
	barrier(-59.8, 0, 55.4, 70)
	pallet(-50.4, 0, 73.6, 40, 1.4)
	pallet(-20.6, 0, 47.4, 0, 1.3)
	pallet(-31.0, 0, 46.4, 10, 1.2, "teal")
	skip(-68.0, 0, 44.6, 90, "green")
	_heap(-69, 62, 6.0, 2.2, 30)
	_heap(-24, 80.6, 5.6, 2.0, 80)
	_heap(-48, 80.4, 6.4, 2.3, 20)
	_heap(-5.6, 78.0, 4.2, 1.7, 60)
	barrier(-31, 0, 74, 80)
	barrier(-6.6, 0, 60.0, 10)
	street_lamp(-33.6, 0, 78.4, 180, 7.0)
	street_lamp(-61.0, 0, 72.0, 90, 7.0, false)
	for x in [-51.0, -41.0, -31.0, -21.0]:
		marking(Vector3(x, 0.0, 50), 0.14, 12.0, "line")


# ------------------------------------------------------------------ south

func _south_yard() -> void:
	vehicle("lorry", Vector3(-43.4, 0, -60.6), 82.0, "yellow")
	vehicle("lorry", Vector3(-9.4, 0, -73.0), 4.0, "green")
	# Trailers waiting in a row.
	for p: Array in [[-60.0, "teal", 1.0], [-54.0, "red", 0.0], [-48.0, "sky", -1.0]]:
		_trailer(p[0], -67.0, -1.0, p[1], p[2], false)
	# Grit for the roads, in bays of concrete.
	for x in [-38.0, -32.0, -26.0, -20.0]:
		fill(x - 0.2, x + 0.2, -0.3, 2.3, -81.6, -75.0, "concrete")
	fill(-38.2, -19.8, -0.3, 2.3, -82.0, -81.6, "concrete")
	rock(-35, -0.2, -79.4, 4.6, 1.9, 0, "gravel")
	rock(-29, -0.2, -79.8, 4.2, 1.5, 0, "ballast")
	rock(-23, -0.2, -79.2, 4.4, 2.0, 90, "snow")
	vehicle("forklift", Vector3(-27.0, 0, -71.4), 20.0, "orange")
	crates(-17.6, 0, -60.4, 20)
	crates(-62.4, 0, -56.0, 100)
	crates(-34.4, 0, -67.6, 0, false)
	pallet(-26.0, 0, -58.4, 10, 1.3)
	pallet(-49.0, 0, -55.4, 0, 1.2)
	pallet(-37.4, 0, -53.0, 30, 0.9)
	dragon(-13.6, 0, -57.4, 20)
	barrier(-52.6, 0, -57.6, 60)
	crates(-27.4, 0, -44.0, 10, false)
	pallet(-48.4, 0, -44.6, 0, 1.4)
	pallet(-65.0, 0, -66.4, 30, 1.3)
	dragon(-44.0, 0, -76.4, 10)
	dragon(-20.6, 0, -66.6, -20)
	barrier(-5.0, 0, -60.4, 80)
	barrier(-3.6, 0, -80.0, 10)
	_heap(-69.4, -48.0, 5.6, 2.1, 40)
	_heap(-41.0, -84.6, 5.4, 2.0, 100)
	_heap(-16.0, -84.4, 5.0, 1.9, 10)
	skip(-66.6, 0, -40.6, 0, "navy")
	street_lamp(-39.4, 0, -73.0, 0, 7.0)
	street_lamp(-15.4, 0, -80.0, 90, 7.0, false)
	for x in [-59.0, -49.0, -38.0, -27.0, -17.0]:
		marking(Vector3(x, 0.0, -46), 0.14, 12.0, "line")


## Three lanes under one roof, with walls of glass between them.
func _truck_wash() -> void:
	const X := 13.4
	const S := -110.0
	const N := -92.0
	const HIGH := 5.6
	once(func() -> void: slab(-X, X, S, N, 0.06, "cement", 0.5))
	hollow(SHED, func() -> void: wall_z(-X + 0.1, S, N, 0.06, HIGH, "yellow", [door(-105, 1.8), [-97.6, 4.0, 2.6, 1.0]], 0.2))
	hollow(PARTITION, func() -> void:
		fill(-4.5, -4.38, 0.06, 1.1, S + 1.0, -103.4, "yellow")
		fill(-4.5, -4.38, 0.06, 1.1, -100.6, N - 1.0, "yellow")
		for z in [S + 0.9, -103.4, -100.6, N - 0.9]:
			fill(-4.6, -4.28, 0.06, HIGH, z - 0.16, z + 0.16, "steel"))
	overhead = true
	for z in [S + 0.15, N - 0.15]:
		fill(-X, 0, HIGH - 0.9, HIGH, z - 0.15, z + 0.15, "orange")
	overhead = false
	once(func() -> void: lid(-X, X, S, N, HIGH, "dark", 0.3, 0.3))
	once(func() -> void: _cap(-X - 0.2, X + 0.2, S - 0.2, N + 0.2, HIGH + 0.3, 0.25))
	tint = GlassPane.GREEN
	pane(at(-4.44, 2.2, -106.2, 90), Vector3(5.2, 2.1, 0.03))
	pane(at(-4.44, 2.2, -96.8, 90), Vector3(7.2, 2.1, 0.03))
	tint = GlassPane.CLEAR
	# Brushes in their frames.
	for p: Vector2 in [Vector2(-2.7, -99.0), Vector2(-6.4, -103.6), Vector2(-11.4, -103.6)]:
		hollow(0.0, func() -> void: lathe(at(p.x, 0.3, p.y), [Vector2(0.5, 0.0), Vector2(0.56, 1.6), Vector2(0.5, 3.4)], 10, "bristle"))
		hollow(TIN, func() -> void: fill(p.x - 0.08, p.x + 0.08, 0.06, HIGH, p.y - 0.08, p.y + 0.08, "steel"))
	overhead = true
	fill(-4.3, 0, 4.0, 4.3, -99.2, -98.8, "steel")
	fill(-X + 0.2, -4.5, 4.0, 4.3, -103.8, -103.4, "steel")
	overhead = false
	vehicle("lorry", Vector3(-8.9, 0.06, -98.0), 180.0, "teal")
	once(func() -> void: vehicle("van", Vector3(0.3, 0.06, -105.6), 4.0, "navy"))
	machine(-11.9, 0.06, -108.2, 1.8, 1.8, 1.4, 90, "navy")
	drums(-6.0, 0.06, -108.6, 0, ["navy", "yellow"])
	pallet(-11.8, 0.06, -93.6, 0, 1.0, "sky")
	once(func() -> void: strip_light(0, HIGH, -101, false, 16.0, 1.0, 1.8))
	lamp(-8.9, HIGH, -98, 0.24, 3.0)
	lamp(-8.9, HIGH, -106, 0.24, 3.0)
	# The road behind it.
	_heap(-20, -113, 5.0, 2.0, 60)
	_heap(-3, -116.6, 5.4, 2.0, 0)
	vehicle("estate", Vector3(-9.6, 0, -115.4), 80.0, "red")


## Two floors and a roof to stand on: the canteen and the changing rooms below, the
## offices above.
func _offices() -> void:
	var x0 := -62.0
	var x1 := -30.0
	var z0 := -112.0
	var z1 := -94.0
	var y := 0.15
	var up := 3.8
	var top := 7.4
	slab(x0, x1, z0, z1, y, "tiles", 0.5)
	storey(x0, x1, z0, z1, y, up - 0.3 - y, "pale", {
		"n": [win(-58.4, 4.0, 2.4, 0.9), win(-52.6, 4.0, 2.4, 0.9), win(-47.4, 2.6, 2.4, 0.9), door(-41.6, 2.2, 2.5), win(-33.4, 2.6, 2.4, 1.0)],
		"s": [door(-59.6), win(-54, 3.0, 2.2, 1.0), win(-33.4, 2.6, 2.2, 1.0), door(-41.0)],
		"w": [door(-98.4, 1.8), win(-108.4, 2.0, 2.2, 1.0)],
		"e": [door(-108.6), win(-99, 3.0, 2.2, 1.0)]}, 0.35)
	var hole := [-39.06, -36.94, -103.7, -98.7]
	slab(x0, x1, z0, z1, up, "carpet", 0.3, [hole])
	storey(x0, x1, z0, z1, up, top - 0.3 - up, "pale", {
		"n": row(-58, -34, 5, win(0, 3.4, 2.2, 0.9)),
		"s": [win(-57, 3.0, 2.2, 0.9), door(-50.0, 1.8), win(-43, 3.0, 2.2, 0.9), win(-34, 3.0, 2.2, 0.9)],
		"w": [win(-98, 3.0, 2.2, 0.9), win(-108, 3.0, 2.2, 0.9)],
		"e": [win(-98, 3.0, 2.2, 0.9), win(-108, 3.0, 2.2, 0.9)]}, 0.35)
	slab(x0 - 0.2, x1 + 0.2, z0 - 0.2, z1 + 0.2, top, "concrete", 0.3)
	parapet(x0 - 0.2, x1 + 0.2, z0 - 0.2, z1 + 0.2, top, "pale", {"e": [[-104, Ladder.WIDTH + 0.4]]}, 0.95)
	ladder(Vector3(x1 + 0.25, 0, -104), top, Vector3.RIGHT, "steel", 0.05)
	flight(Vector3(-38, y, -97.0), Vector3(-38, up, -103.7), 1.8, "steel", "yellow")
	guard(hole, up, "plank", ["z0"])
	_indoors(func() -> void: _office_rooms(y, up, top, z0, z1))
	# Steps down the back from the first floor.
	fill(-51.1, -48.9, up - 0.2, up, z0 - 2.3, z0, "steel")
	flight(Vector3(-57.6, 0, z0 - 1.12), Vector3(-51.1, up, z0 - 1.12), 1.9, "steel", "yellow")
	rail_z(-48.96, z0 - 2.3, z0, up, "yellow")
	rail_x(z0 - 2.24, -51.1, -49.02, up, "yellow")
	hollow(TIN, func() -> void: fill(-49.2, -49.0, 0, up - 0.2, z0 - 2.0, z0 - 1.8, "steel"))
	# On the roof.
	machine(-54, top, -102, 3.4, 1.6, 2.0, 0, "teal")
	machine(-39, top, -106, 2.6, 1.4, 1.8, 90, "teal")
	machine(-45, top, -97.4, 2.2, 1.3, 1.6, 0, "navy")
	_cap(x0 + 0.1, -52, -98.6, z1 - 0.1, top, 0.05)
	_cap(-42, x1 - 0.1, z0 + 0.1, -107.4, top, 0.05)
	wall_lamp(-41.6, 3.2, z1 + 0.02, 0)
	# In front of it.
	for p: Array in [["car", -57.6, -89.6, 4, "navy"], ["estate", -53.4, -89.8, 180, "red"], ["car", -45.2, -89.4, 2, "green"], ["van", -34.0, -89.6, 178, "yellow"]]:
		vehicle(p[0], Vector3(p[1], 0, p[2]), p[3], p[4])
	shelter(-39.6, 0, -90.4, 0, 4.0)
	planter(-49.4, 0, -92.6, 3.0, 0, "fir")
	bench(-36.4, 0, -92.6, 0)
	pallet(-28.4, 0, -99.0, 90, 1.1)
	skip(-26.4, 0, -108.4, 90, "green")
	bush(-27.6, 0, -94.0, 1.6, "fir")
	_heap(-24.4, -96.6, 4.6, 1.8, 40)


func _office_rooms(y: float, up: float, top: float, z0: float, z1: float) -> void:
	var x0 := -62.0
	var x1 := -30.0
	# Downstairs.
	partition_z(-44.2, z0 + 0.35, z1 - 0.35, y, up - 0.3, "red", [door(-96.6, 2.0), door(-108.4)])
	partition_x(-105.4, x0 + 0.35, -44.26, y, up - 0.3, "red", [door(-46.6), [-54, 5.0, 2.2, 1.0, false]])
	partition_z(-35.4, z0 + 0.35, z1 - 0.35, y, up - 0.3, "navy", [door(-105.6)])
	for p: Vector2 in [Vector2(-58, -97.4), Vector2(-58, -101.4), Vector2(-52.4, -97.4), Vector2(-52.4, -101.4)]:
		table(p.x, y, p.y, 3.2)
		for s: float in [-1.0, 1.0]:
			bench(p.x, y, p.y + s * 1.0, 0.0 if s < 0.0 else 180.0, 2.6)
	counter(-54, y, -104.8, 5.4, 0, "steel", 1.0)
	counter(-52, y, -110.9, 6.0, 0, "steel", 0.95)
	machine(-47.0, y, -110.8, 1.6, 1.9, 1.0, 0, "steel")
	lockers(-57.4, y, -106.4, 2.0, 0, "teal", 1.9)
	counter(-42.6, y, -100.8, 3.0, 90, "wood", 1.1)
	for z in [-101.6, -98.4]:
		lockers(-32.8, y, z, 3.4, 0, "orange")
	bench(-32.8, y, -100.1, 0, 2.6)
	lockers(-30.8, y, -103.6, 3.0, -90, "orange")
	# Upstairs.
	partition_z(-43.8, z0 + 0.35, z1 - 0.35, up, top - 0.3, "teal", [door(-101.6)])
	partition_x(-103.2, x0 + 0.35, -43.86, up, top - 0.3, "teal", [door(-59.4), door(-47.4), [-53.4, 5.0, 2.2, 1.0, false]])
	pane(at(-53.4, up + 1.6, -103.2), Vector3(4.9, 1.16, 0.03))
	partition_x(-106.0, -43.74, x1 - 0.35, up, top - 0.3, "teal", [door(-41.4)])
	for p: Vector2 in [Vector2(-58.4, -97.6), Vector2(-54.0, -99.8), Vector2(-49.0, -97.4), Vector2(-46.6, -100.6), Vector2(-57.4, -108.0), Vector2(-46.4, -108.4), Vector2(-37.2, -109.0), Vector2(-33.4, -97.0)]:
		table(p.x, up, p.y, 2.0, 90.0 if fposmod(p.x, 2.0) > 1.0 else 0.0)
	lockers(-61.3, up, -102.0, 1.8, 90, "steel", 1.7)
	lockers(-31.2, up, -102.6, 3.4, 90, "steel", 1.9)
	lockers(-53.4, up, -107.4, 3.0, 0, "steel", 1.7)
	crates(-33.2, up, -110.4, 0, false)
	strip_light(-53, up - 0.3, -99.6, true, 14.0, 0.5, 1.2)
	strip_light(-39.8, up - 0.3, -106)
	strip_light(-51, top - 0.3, -100, true, 14.0, 0.5, 1.2)


# ------------------------------------------------------------------ between the ends and the warehouse

## The roads over the cut, and what lies in it.
func _bridges() -> void:
	for b: Array in [[-12.0, 8.0, -97.0, -72.4], [19.5, 7.0, -96.6, -73.0]]:
		var z: float = b[0]
		var half: float = b[1] * 0.5
		fill(b[2], b[3], -0.5, 0.06, z - half, z + half, "concrete")
		for s: float in [-1.0, 1.0]:
			rail_x(z + s * (half - 0.08), b[2], b[3], 0.06, "yellow")
		for x in [-90.0, -79.6]:
			fill(x - 0.5, x + 0.5, BED - 1.0, -0.5, z - half + 0.4, z + half - 0.4, "concrete")
	pipe(Vector3(-89, BED + 0.7, 40), Vector3(-84.4, BED + 0.7, 30), 0.8, "steel")
	_heap(-87, 9.0, 4.0, 1.6, 20)
	_heap(-82.4, -20, 3.6, 1.5, 100)
	_heap(-87.6, -46, 4.2, 1.7, 50)
	vehicle("car", Vector3(-85.4, BED - 0.05, -2.4), 30.0, "red")
	crates(-88.0, BED, 28.4, 80)
	crates(-83.6, BED, -37.6, 30)
	rock(-80.4, BED, -54, 2.8, 1.5, 10)
	rock(-86.4, BED, 47, 3.2, 1.6, 60)
	drums(-86.8, BED, -28.6, 0, ["red", "navy", "yellow"])
	wall_lamp(-76.72, 0.2, 1.7, -90, 9.0, 1.0)
	# The strip along the end of the warehouse.
	_reefer(-69.6, 0, -23.0, 8, "sky")
	_reefer(-68.6, 0, 9.0, -6, "red")
	crates(-68.4, 0, -4.6, 90)
	pallet(-66.0, 0, 13.4, 90, 1.4)
	shelter(-66.0, 0, 27.6, -90, 4.0)
	skip(-65.6, 0, -19.4, 90, "green")
	vehicle("van", Vector3(-70.6, 0, 30.4), 10.0, "navy")
	_heap(-70.0, 13.6, 3.8, 1.7, 30)
	_heap(-70.6, -16.8, 3.0, 1.5, 90)


## Refrigerated containers in lanes under a crane, some of them with a way up.
func _stack_yard() -> void:
	const COLORS := ["teal", "red", "navy", "orange", "green", "sky", "yellow"]
	var i := 0
	for s: Array in [
			[-127, 28.4, 3], [-124.2, 28.4, 2], [-118, 27.4, 1], [-111, 28.4, 2], [-108.2, 28.4, 3], [-101.6, 27.6, 1],
			[-126, 38.2, 1], [-120.6, 40.2, 2], [-117.8, 40.2, 3], [-111.4, 37.8, 1], [-104.4, 38.4, 2],
			[-127, 48.6, 2], [-124.2, 48.6, 3], [-117.4, 50.6, 1], [-110.6, 48.4, 3], [-107.8, 48.4, 1], [-101.8, 48.0, 2]]:
		for k: int in s[2]:
			_reefer(s[0], k * 2.6, s[1], (3.0 if (i + k) % 3 == 0 else 0.0) + (180.0 if i % 2 else 0.0), COLORS[(i * 2 + k) % COLORS.size()], k == s[2] - 1)
		i += 1
	# Up on to the single ones, and from one to the other.
	flight(Vector3(-118, 0, 35.4), Vector3(-118, 2.6, 30.4), 1.7, "steel", "yellow")
	portal_crane(-114, 0, 38.4, 0, 33.0, 11.0, "yellow", -0.12)
	crates(-131.4, 0, 33.4, 0)
	crates(-99.0, 0, 33.6, 40)
	pallet(-114.4, 0, 33.4, 20, 1.3)
	pallet(-105.4, 0, 43.4, 90, 1.2)
	pallet(-121.6, 0, 43.6, 0, 1.0, "sky")
	vehicle("forklift", Vector3(-113.4, 0, 43.6), 60.0, "orange")
	machine(-131.8, 0, 43.6, 3.4, 2.0, 1.6, 90, "olive")
	street_lamp(-132.6, 0, 23.6, 45, 7.0)
	dragon(-101, 0, 21.6, 15)
	dragon(-122.4, 0, 21.4, -20)
	_heap(-97.4, 43.4, 4.4, 1.9, 20)
	_heap(-131.6, 55.0, 5.0, 2.1, 80)
	_heap(-114.4, 55.2, 4.8, 1.8, 10)


## A pond that has frozen over, with a jetty and the hut of the fishermen on it.
func _pond() -> void:
	var ice := ground(POND.x, POND.y)
	for i in 3:
		post(-118.0 + i * 2.6, ice - 0.3, 63.0, 1.9, 0.2, "timber")
		post(-118.0 + i * 2.6, ice - 0.3, 65.0, 1.9, 0.2, "timber")
	fill(-122.6, -112.0, ice + 1.28, ice + 1.4, 62.8, 65.2, "plank")
	hollow(SHED, func() -> void: storey(-107.4, -103.4, 69, 72.6, ice, 2.4, "red", {"s": [door(-105.4, 1.7, 2.1)], "w": [], "e": [[70.8, 1.2, 1.9, 1.0]], "n": []}, 0.12))
	gable(-107.4, -103.4, 69, 72.6, ice + 2.4, 0.9, true, "snow", "red", 0.14, 0.3)
	crate(-104.2, ice, 71.8, 0.8, 0.8, 5)
	bench(-101.4, ice, 68.4, 200)
	logs(-114.4, ice, 73.0, 60, 3.4)
	rock(-97.4, ground(-97.4, 74.6) - 0.3, 74.6, 4.4, 2.2, 30)
	rock(-121.0, ground(-121, 76.4) - 0.3, 76.4, 5.0, 2.6, 80)
	rock(-111.4, ice - 0.2, 66.6, 2.4, 1.1, 10)
	vehicle("cart", Vector3(-126.4, ground(-126.4, 66), 66), 210.0, "wood")
	boards(Vector3(-92, ground(-92, 77), 77), Vector3(-84, ground(-84, 77), 77), 1.2)
	hollow(TIN, func() -> void: lathe(at(-101.0, ice, 65.4), [Vector2(0.24, 0.0), Vector2(0.24, 0.3)], 8, "dark"))


## Where the cold is made: compressors under a gallery, tanks in a basin, coolers on
## a platform, and a bridge for the pipes to the warehouse that one can walk over.
func _ammonia() -> void:
	var x0 := -134.0
	var x1 := -108.0
	var z0 := -52.0
	var z1 := -22.0
	var y := 0.15
	var top := 9.4
	slab(x0, x1, z0, z1, y, "cement", 0.5)
	storey(x0, x1, z0, z1, y, DECK - 0.3 - y, "concrete", {
		"n": [door(-129, 2.4, 2.8), win(-121, 4.0, 2.6, 1.0), door(-112.6, 2.0, 2.5)],
		"s": [door(-126, 2.0, 2.5), win(-117, 4.0, 2.6, 1.0)],
		"w": [win(-31, 3.4, 2.6, 1.0), door(-44, 2.0, 2.5)],
		"e": [door(-46, 2.4, 2.8), win(-37, 3.4, 2.6, 1.0)]}, 0.4)
	var hole := [-128.6, -114.0, -46.0, -30.0]
	slab(x0, x1, z0, z1, DECK, "cement", 0.3, [hole])
	hollow(SHED, func() -> void:
		storey(x0, x1, z0, z1, DECK, top - DECK, "teal", {
			"n": row(-129, -113, 4, win(0, 3.0, 2.4, 0.9)),
			"s": row(-129, -113, 4, win(0, 3.0, 2.4, 0.9)),
			"w": [win(-45, 4.0, 2.4, 0.9), win(-29, 4.0, 2.4, 0.9)],
			"e": [door(-28, 1.9, 2.4), win(-36, 4.0, 2.4, 0.9), win(-45, 4.0, 2.4, 0.9)]}, 0.2))
	lid(x0, x1, z0, z1, top, "dark", 0.25, 0.4)
	_cap(x0 - 0.3, x1 + 0.3, z0 - 0.3, z1 + 0.3, top + 0.25, 0.25)
	_indoors(func() -> void: _compressors(y, hole))
	light_up(Vector3(-121, top - 2.4, -37), 20.0, 2.0, 2.4)
	light_up(Vector3(-111.4, DECK - 0.8, -40), 11.0, 1.0, 1.4)
	for x in [-127.0, -115.0]:
		lamp(x, top, -37, 0.24, 6.0)

	# The bridge to the warehouse. One side is glazed against the wind.
	var from := x1
	var to := -HX
	hollow(PARTITION, func() -> void: fill(from, to, DECK - 0.2, DECK, -29.05, -26.95, "steel"))
	rail_x(-29.0, from, to, DECK, "yellow", [], 1.0, 0.1)
	rail_x(-27.0, from, to, DECK, "yellow", [], 1.0, 0.1)
	for x in [-101.0, -76.0, -69.0]:
		for z in [-29.6, -26.4]:
			post(x, minf(ground(x, z), 0.0), z, DECK - minf(ground(x, z), 0.0), 0.3, "steel")
		detail(at(x, DECK - 0.35, -28), Vector3(0.3, 0.3, 3.6), "steel")
	for z in [-29.7, -30.2]:
		pipe(Vector3(from, DECK + 0.1, z), Vector3(to, DECK + 0.1, z), 0.17, "red" if z < -30.0 else "yellow")
	hollow(TIN, func() -> void:
		for x in [-95.6, -86.6, -82.4]:
			fill(x - 0.05, x + 0.05, DECK + 1.0, DECK + 2.3, -29.05, -28.95, "dark"))
	pane(at(-91.1, DECK + 1.65, -29.0), Vector3(8.8, 1.26, 0.03))

	# Tanks in a basin with a wall round it.
	for w: Array in [[-134, -114, -56.4, -56.0], [-134, -114, -73.4, -73.0]]:
		wall_x((w[2] + w[3]) * 0.5, w[0], w[1], -0.3, 0.85, "concrete", [[-124, 2.6, 9.0]], 0.4)
	fill(-134.4, -134.0, -0.3, 0.85, -73.4, -56.0, "concrete")
	wall_z(-113.8, -73.4, -56.0, -0.3, 0.85, "concrete", [[-64.6, 2.6, 9.0]], 0.4)
	for p: Array in [[-130.0, -61.0, "sky"], [-130.0, -68.6, "red"], [-118.0, -68.4, "sky"]]:
		_silo(p[0], p[1], p[2])
	lying_tank(-118.4, 0, -60.4, 1.1, 5.0, 90, "yellow")
	pipe(Vector3(-130.0, 6.2, -58.2), Vector3(-130.0, 6.2, z0), 0.2, "red")
	pipe(Vector3(-118.4, 1.6, -59.4), Vector3(-118.4, 3.6, z0), 0.16, "yellow")

	# The coolers.
	var c := 3.3
	slab(-108, -98, -68, -56, c, "steel", 0.25)
	for x in [-107.7, -98.3]:
		for z in [-67.7, -62.0, -56.3]:
			hollow(PARTITION, func() -> void: fill(x - 0.15, x + 0.15, -0.3, c - 0.25, z - 0.15, z + 0.15, "steel"))
	flight(Vector3(-103.4, 0, -49.9), Vector3(-103.4, c, -56.0), 1.9, "steel", "yellow")
	rail_x(-56.06, -108, -98, c, "yellow", [[-103.4, 1.9]])
	rail_x(-67.94, -108, -98, c, "yellow")
	rail_z(-107.94, -67.88, -56.12, c, "yellow")
	rail_z(-98.06, -67.88, -56.12, c, "yellow", [[-61, Ladder.WIDTH + 0.3]])
	ladder(Vector3(-97.96, 0, -61), c, Vector3.RIGHT, "steel")
	for p: Vector2 in [Vector2(-105.4, -64.6), Vector2(-101.4, -64.6), Vector2(-105.8, -59.0)]:
		machine(p.x, c, p.y, 2.6, 1.8, 2.2, 0, "navy")
		hollow(TIN, func() -> void: lathe(at(p.x, c + 1.8, p.y), [Vector2(0.9, 0.0), Vector2(0.9, 0.24)], 12, "dark"))
	machine(-103.0, 0, -62.4, 3.0, 1.6, 1.6, 0, "green")
	pallet(-105.8, 0, -66.0, 10, 1.2)
	# Round about.
	vehicle("truck", Vector3(-102.4, 0, -20.0), 100.0, "olive")
	vehicle("van", Vector3(-104.2, 0, -40.0), 8.0, "sky")
	crates(-100.0, 0, -32.8, 70)
	crates(-112.4, 0, -18.8, 0, false)
	pallet(-105.6, 0, -47.0, 90, 1.3)
	reel(-98.8, 0, -46.0, 20)
	_heap(-97.4, -40.0, 4.0, 1.8, 0)
	_heap(-117.0, -17.6, 4.0, 1.6, 30)
	_heap(-109.6, -74.6, 5.0, 2.0, 50)
	fence(Vector3(-137.4, 0, -74), Vector3(-137.4, 0, -20), 2.4)


func _compressors(y: float, hole: Array) -> void:
	# Up along the south edge of the hole.
	flight(Vector3(-127.0, y, -45.0), Vector3(-118.4, DECK, -45.0), 1.76, "steel", "yellow")
	fill(-118.4, -116.2, DECK - 0.3, DECK, -46.0, -43.9, "cement")
	rail_x(-46.06, hole[0] - 0.12, -118.46, DECK, "yellow")
	rail_x(-46.06, -116.2, hole[1] + 0.12, DECK, "yellow")
	rail_z(-116.14, -46.0, -43.9, DECK, "yellow")
	rail_x(-43.84, -118.4, -116.08, DECK, "yellow")
	rail_z(hole[0] - 0.06, hole[2], hole[3] + 0.12, DECK, "yellow")
	rail_z(hole[1] + 0.06, hole[2], hole[3] + 0.12, DECK, "yellow")
	rail_x(hole[3] + 0.06, hole[0], hole[1], DECK, "yellow")
	# Compressors with their motors, solid iron.
	for p: Vector2 in [Vector2(-124.4, -39.6), Vector2(-118.0, -39.6), Vector2(-121.2, -33.4)]:
		machine(p.x, y, p.y, 2.4, 2.2, 3.6, 0, "green")
		block(at(p.x, y + 0.7, p.y + 2.7), Vector3(1.4, 1.3, 1.6), "steel")
		pipe(Vector3(p.x, y + 2.2, p.y), Vector3(p.x, DECK + 2.6, p.y), 0.2, "yellow")
	pipe(Vector3(-124.4, DECK + 2.6, -39.6), Vector3(-118.0, DECK + 2.6, -39.6), 0.24, "yellow")
	pipe(Vector3(-121.2, DECK + 2.6, -39.6), Vector3(-121.2, DECK + 2.6, -29.2), 0.24, "yellow")
	pipe(Vector3(-121.2, DECK + 2.6, -29.2), Vector3(-108.1, DECK + 2.6, -29.2), 0.24, "yellow")
	lockers(-133.2, y, -36.6, 4.0, 90, "steel")
	lockers(-110.0, y, -28.4, 2.6, -90, "steel")
	table(-131.6, y, -26.0, 2.2, 90)
	crates(-111.0, y, -33.2, 0)
	drums(-132.6, y, -49.6, 0, ["yellow", "yellow", "red", "yellow"])
	lockers(-133.4, DECK, -37.0, 3.0, 90, "steel", 1.8)
	crates(-131.8, DECK, -32.6, 90)
	pallet(-111.0, DECK, -48.6, 0, 1.2)
	counter(-111.2, DECK, -40.0, 3.4, 90, "steel", 1.0)


## An upright tank with snow on its top.
func _silo(x: float, z: float, color: String) -> void:
	hollow(SHED, func() -> void:
		lathe(at(x, 0, z), [Vector2(2.9, 0.0), Vector2(2.9, 6.6)], 14, color)
		overhead = true
		lathe(at(x, 0, z), [Vector2(3.0, 6.6), Vector2(3.0, 6.7), Vector2(0.4, 7.5)], 14, "snow")
		overhead = false
		for h in [2.2, 4.4]:
			lathe(at(x, h, z), [Vector2(2.94, 0.0), Vector2(2.94, 0.14)], 14, "dark"))


func _filling_station() -> void:
	# The shop.
	var y := 0.15
	slab(-128, -117, -111, -99, y, "tiles", 0.5)
	storey(-128, -117, -111, -99, y, 3.2, "concrete", {
		"e": [door(-101.4, 1.8), win(-106.2, 4.4, 2.5, 0.8)], "n": [win(-122.4, 4.4, 2.5, 0.8)], "w": [door(-108.6)], "s": []}, 0.35, "red")
	lid(-128, -117, -111, -99, y + 3.2, "red", 0.35, 0.4)
	_cap(-128.3, -116.7, -111.3, -98.7, y + 3.55, 0.2)
	counter(-119.4, y, -109.6, 3.0, 0, "wood", 1.05)
	rack(-124.6, y, -103.0, 4.4, 0, 1.9, 0.8, "red", 3)
	rack(-124.6, y, -106.4, 4.4, 0, 1.9, 0.8, "red", 3)
	lockers(-120.0, y, -99.8, 2.4, 0, "sky", 2.0)
	strip_light(-122.6, y + 3.2, -105, true, 11.0, 0.5, 1.2)
	# The pumps under their canopy.
	overhead = true
	fill(-113, -97, 5.0, 5.6, -108, -92, "red")
	overhead = false
	_cap(-112.8, -97.2, -107.8, -92.2, 5.6, 0.25)
	for x in [-109.4, -100.6]:
		for z in [-104.6, -95.4]:
			hollow(PARTITION, func() -> void: fill(x - 0.22, x + 0.22, -0.3, 5.0, z - 0.22, z + 0.22, "dark"))
		fill(x - 0.6, x + 0.6, -0.2, 0.18, -105.6, -94.4, "concrete")
		for z in [-102.4, -97.6]:
			hollow(TIN, func() -> void: fill(x - 0.35, x + 0.35, 0.18, 2.0, z - 0.6, z + 0.6, "yellow"))
			detail(at(x, 1.55, z), Vector3(0.74, 0.5, 0.8), "black")
	light_up(Vector3(-105, 4.5, -100), 15.0, 0.4, 3.0, Color(0.95, 0.97, 1.0))
	for x in [-109.4, -100.6]:
		lamp(x, 5.0, -100, 2.0, 0.5)
	vehicle("lorry", Vector3(-105.2, 0, -99.0), 4.0, "orange")
	vehicle("car", Vector3(-97.6, 0, -101.0), 176.0, "sky")
	vehicle("pickup", Vector3(-113.0, 0, -96.0), 190.0, "green")
	lying_tank(-122.0, 0, -93.4, 1.1, 4.4, 90, "red")
	crates(-128.8, 0, -95.8, 20)
	skip(-114.6, 0, -111.8, 0, "green")
	sign_post(-95.0, ground(-95, -91), -91, 40, "red", 1.4, 1.0)
	pallet(-95.4, ground(-95.4, -106), -106, 15, 1.2)
	_heap(-93.0, -98.0, 5.0, 2.0, 70)
	_heap(-112, -87.4, 4.6, 1.9, 0)
	_heap(-131.6, -103.0, 4.6, 2.0, 90)


# ------------------------------------------------------------------ snow and trees

func _winter() -> void:
	for p: Array in [
			[-136, 44, 8.0], [-139, 60, 9.5], [-133, 72, 7.5], [-138, 82, 9.0], [-124, 84.6, 7.0], [-92, 83, 7.4], [-78, 70, 8.6], [-77, 82, 7.8], [-76, 56, 7.0],
			[-133, 116, 9.0], [-108, 118.6, 8.4], [-84, 117.4, 9.2], [-62, 118.4, 8.0], [-38, 119.4, 9.4], [-20, 117.8, 7.6], [-7, 119, 8.8],
			[-138, -50, 9.0], [-139, -68, 7.6], [-136, -84, 9.4], [-124, -84, 7.0], [-138, -104, 8.6], [-133, -118, 9.2], [-114, -118.8, 7.8], [-92, -118, 9.0], [-90, -84, 8.2], [-86, -104, 9.0], [-76, -96, 7.4], [-78, -112, 8.6], [-70, -106, 7.0], [-69, -90, 7.8], [-60, -119, 8.4], [-36, -119.4, 7.6], [-24, -119, 9.0],
			[-93, -56, 7.0], [-92.6, -72, 8.2], [-73, -58, 7.6], [-95.6, 7.4, 7.2], [-95, -20.6, 7.6], [-100, 8.6, 6.6], [-74.6, -36, 7.0]]:
		_fir(p[0], p[1], p[2])
	for p: Array in [[-118, 4, 6.4], [-130, 9, 7.0], [-108, -2.6, 6.0], [-126, -5.4, 6.6], [-74, 38, 6.2], [-97, 60, 6.0], [-100, -80, 6.6], [-118, -80, 6.2], [-82, -88, 6.4]]:
		_bare_tree(p[0], p[1], p[2])
	for p: Array in [[-128, 130, 11.0], [-96, 131, 12.0], [-70, 130, 10.0], [-46, 131, 12.0], [-22, 130, 11.0], [-4, 132, 12.0], [-120, -131, 11.0], [-94, -130, 12.0], [-68, -131, 10.0], [-40, -130, 12.0], [-14, -131, 11.0], [-153, 60, 11.0], [-154, 84, 12.0], [-153, 104, 10.0], [-153, -56, 12.0], [-154, -80, 11.0], [-153, -104, 12.0]]:
		_fir(p[0], p[1], p[2])
	# On the open ground between the base and the road.
	for p: Array in [[-126, 3, 5.2, 2.2, 0], [-112, 8, 4.6, 1.9, 60], [-120, -3.4, 4.2, 1.8, 30], [-104, 3.0, 5.0, 2.0, 100], [-130, -78, 5.4, 2.2, 0], [-86, -96, 5.0, 2.0, 40], [-74, -118, 5.4, 2.0, 0], [-104, -117, 5.0, 2.0, 80], [-124, 62, 4.6, 1.8, 10], [-78, 62, 5.0, 2.0, 90]]:
		_heap(p[0], p[1], p[2], p[3], p[4])
	for p: Array in [[-122, 9.6, 20], [-109, 12.4, 100], [-131, -6.2, 0], [-100, -4.6, 60], [-80, -100, 30], [-90, -110, 80], [-120, -86, 10], [-73, -110, 0], [-81, 76, 40]]:
		crates(p[0], ground(p[0], p[1]) - 0.04, p[1], p[2])
	for p: Array in [[-116, 12.0, 82, "red"], [-104, -8.0 + 3.4, 95, "teal"], [-130.4, 14.0, 5, "navy"], [-78, -91, 60, "orange"], [-68, -99, 20, "sky"], [-134, 100, 90, "red"]]:
		if p[3] == "red" and p[1] > 90.0:
			continue
		_reefer(p[0], ground(p[0], p[1]) - 0.1, p[1], p[2], p[3])
	for p: Array in [[-128, -13.6, 82, "car", "yellow"], [-112, 19.0, 268, "van", "red"], [-99, -117.6, 80, "car", "green"], [-66, -117.0, 96, "pickup", "navy"]]:
		vehicle(p[3], Vector3(p[0], ground(p[0], p[1]) - 0.03, p[1]), p[2], p[4])
	# Wires along the road in from the west.
	for x in [-132.0, -100.0]:
		utility_pole(x, ground(x, -6.4), -6.4, 90, 8.0)
	utility_pole(-73.4, ground(-73.4, -6.4), -6.4, 90, 8.0)
	wires(Vector3(-132, ground(-132, -6.4), -6.4), Vector3(-100, ground(-100, -6.4), -6.4), 90)
	wires(Vector3(-100, ground(-100, -6.4), -6.4), Vector3(-73.4, ground(-73.4, -6.4), -6.4), 90)
	street_lamp(-113, 0, -7.6, 180, 6.0, false)
	street_lamp(-99.6, 0, 15.0, 0, 6.0, false)


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-57, FLOOR, -11))
	hotspot(Vector3(-34, FLOOR, -15))
	hotspot(Vector3(-25, FLOOR, 7.0))
	hotspot(Vector3(-41, FLOOR, 22.8))
	hotspot(Vector3(0, FLOOR, -14))
	hotspot(Vector3(-30, DECK, 17))
	hotspot(Vector3(-17, DECK, -12))
	hotspot(Vector3(-12, DECK, -32.6))
	hotspot(Vector3(-4, BED, -7))
	hotspot(Vector3(-40, BED, 1.9))
	hotspot(Vector3(-38, FLOOR, -32))
	hotspot(Vector3(-38, FLOOR, 35))
	hotspot(Vector3(-41, 0, 63))
	hotspot(Vector3(-36, 0, -61))
	hotspot(Vector3(-0.6, DECK, 64))
	hotspot(Vector3(-20, FLOOR, 97.4))
	hotspot(Vector3(-86, 0, 98))
	hotspot(Vector3(-114, 0, 45))
	hotspot(Vector3(-109, ground(-109, 70), 70))
	hotspot(Vector3(-85, BED, 12))
	hotspot(Vector3(-112, 0.15, -44))
	hotspot(Vector3(-112, DECK, -28))
	hotspot(Vector3(-103.4, 3.3, -58))
	hotspot(Vector3(-108, 0, -92))
	hotspot(Vector3(-55, 0.15, -99.4))
	hotspot(Vector3(-52, 3.8, -101.6))
	hotspot(Vector3(-46, 7.4, -103))
	hotspot(Vector3(-2, 0.06, -96))

	point_spot(Vector3(-38, FLOOR, -32))
	point_spot(Vector3(-38, FLOOR, 35))
	point_spot(Vector3(-41, 0, 62.6))
	point_spot(Vector3(-34.6, 0, -61.4))
	point_spot(Vector3(-20, FLOOR, 97.4))
	point_spot(Vector3(-20, 0, -52.6))
	once(func() -> void:
		point_spot(Vector3(0, FLOOR, -14.4))
		point_spot(Vector3(0, DECK, 16))
		point_spot(Vector3(0, 0, 66))
		point_spot(Vector3(0, 0, -68))
		hill_spot(Vector3(0, FLOOR, -14.4))
		hill_spot(Vector3(0, 0, 66))
		hill_spot(Vector3(0, 0, -68)))
