extends PropMap
## Highsteel: a tower going up in the middle of a building site as big as a city block.
##
## 320 x 260 m between two streets. The west half is described here; the east half is
## the same turned round, so what lies north for one team lies south for the other.
## Orange comes in at the west end, Blue at the east end.
##
##   middle      the tower, 44 x 36 m, in an excavation 4 m deep: a steel frame with
##               six floors, a stair in either end of it, two open lift shafts, a
##               scaffold with ladders on each long side and gangways over the pit
##   above       two tower cranes. Ladders go up their masts, and the jib of each is a
##               way on to the top floor
##   west        the haul road from Orange's base to the pit, with the site offices on
##               one side of it and the rebar yard on the other. A tunnel full of
##               pipes runs under all that, from the offices and the garage to the pit
##   north-west  a parking garage of three decks, nearly finished
##   north       the glass pavilion where the flats are sold, and a street with shops
##   south-west  the batching plant, with silos and a conveyor to walk up
##   south       a second dig full of footings, two spoil heaps, and a square with
##               trees across the street
##
## Heights: the ground 0, the pit -4.15, the floors of the tower -4, 0, 4.2, 8.4, 12.6
## and 16.8, the second dig -2.6, the decks of the garage 0.1, 3.5 and 7.

const PIT := -4.15
const DIG := -2.6
const FLOORS := [-4.0, 0.0, 4.2, 8.4, 12.6, 16.8]
const TOP := 16.8
const DECK := 0.35 ## how thick a floor of the tower is
## Half the length and half the depth of the tower, and of the pit round it.
const HX := 22.0
const HZ := 18.0
const PIT_X := 46.0
const PIT_Z := 34.0
## Holes that go through every floor: the west stair and the west lift.
const STAIR := [-21.4, -17.0, -16.5, -10.1]
const LIFT := [-4.6, -1.0, -2.0, 2.0]
## The mast of the north crane.
const MAST := Vector3(-12, 0, 44)
## The pipe tunnel and the way out of it to the garage.
const TUNNEL := [-112.0, -46.0, 12.0, 16.0]
const BRANCH := [-80.0, -76.0, 16.0, 50.0]
const HOARDING := 104.0


func build() -> void:
	display_name = "Highsteel"
	twin = TURNED
	twin_colors = {"orange": "blue"}
	edges(-160, 160, -130, 130, -12.0)
	_ground()
	_base()
	_haul_road()
	_offices()
	_tunnel()
	_rebar_yard()
	_pit()
	_tower()
	_scaffold()
	shaded = true
	_crane()
	shaded = false
	_garage()
	_pavilion()
	_north_yard()
	_plant()
	_dig()
	_corners()
	_streets()
	_skyline()
	_places()

	# A clear, cool morning.
	mood = DayLight.new()
	mood.own_hour = 9.2
	mood.sun_angles = Vector3(-41.0, 52.0, 0.0)
	mood.sun_color = Color(1.0, 0.95, 0.86)
	mood.sun_energy = 0.92
	mood.ambient_energy = 0.54
	mood.sky_top = Color(0.17, 0.38, 0.72)
	mood.sky_horizon = Color(0.72, 0.82, 0.92)
	mood.ground_bottom = Color(0.3, 0.3, 0.32)
	mood.ambient_color = Color(0.86, 0.87, 0.9)
	mood.ambient_sky = 0.4
	mood.fog_color = Color(0.72, 0.8, 0.88)
	mood.fog_density = 0.0012
	mood.shadow_distance = 75.0
	mood.shadow_bias = 0.04
	mood.shadow_normal_bias = 0.8


# ------------------------------------------------------------------ the ground

const PLOTS := [
	[-146, -124, -36, 36, -0.12, 10],
	[-164, -148, -33, 33, -0.6, 3],
]
## Spoil heaps: [x, z, how far they reach, how high].
const HEAPS := [[-31.0, -90.0, 14.0, 4.8], [-19.0, -74.0, 11.0, 3.4], [-9.0, -92.0, 9.0, 2.2]]


func _height(x: float, z: float) -> float:
	var y := 0.0
	for h: Array in HEAPS:
		var off := Vector2(x - h[0], z - h[1]).length() * (1.0 + 0.1 * sin(atan2(z - h[1], x - h[0]) * 3.0))
		y = maxf(y, h[3] * smoothstep(h[2], 1.5, off))
	return levelled(y, x, z, PLOTS)


func _color(place: Vector3, up: Vector3) -> String:
	if up.y < 0.72 or place.y < -0.3 or place.y > 0.35:
		return "clay"
	var out := absf(place.z)
	if out > HOARDING:
		if out > 108.0 and out < 116.0:
			return "asphalt"
		return "grass" if place.z < -120.0 and place.x > -62.0 else "paving"
	# Hard standing, in squares of the grid.
	if place.x < -48.0 and out < 8.0 or place.x < -120.0 and out < 40.0:
		return "grit"
	if beyond(place.x, place.z, -120, -56, 20, 104) == 0.0 or beyond(place.x, place.z, -140, -92, -104, -52) == 0.0:
		return "grit"
	return "earth"


func _ground() -> void:
	paint("clay", Color(0.27, 0.175, 0.105), Surface.GROUND)
	paint("earth", Color(0.36, 0.25, 0.155), Surface.GROUND)
	paint("grit", Color(0.3, 0.285, 0.26), Surface.GROUND)
	paint("blue_pipe", Color(0.02, 0.1, 0.42), Surface.METAL)
	paint("orange_bar", Color(0.42, 0.12, 0.03), Surface.METAL)
	var pits := [
		[-PIT_X, PIT_X, -PIT_Z, PIT_Z, PIT],
		# The way down into it for lorries.
		[-74.0, -PIT_X, -26.0, -18.0, func(x: float, _z: float) -> float: return lerpf(0.0, PIT, clampf((x + 74.0) / 27.0, 0.0, 1.0))],
		# The pipe tunnel, open to the sky at its far end, and the way up to the garage.
		[TUNNEL[0], TUNNEL[1], TUNNEL[2], TUNNEL[3], func(x: float, _z: float) -> float: return lerpf(0.0, PIT, clampf((x + 112.0) / 12.0, 0.0, 1.0))],
		[BRANCH[0], BRANCH[1], BRANCH[2] - 0.2, BRANCH[3], func(_x: float, z: float) -> float: return lerpf(0.0, PIT, clampf((50.0 - z) / 12.0, 0.0, 1.0))],
		# The second dig, with a ramp from the plant and one from the north.
		[-76.0, -46.0, -98.0, -60.0, DIG],
		[-88.0, -76.0, -84.0, -78.0, func(x: float, _z: float) -> float: return lerpf(0.0, DIG, clampf((x + 88.0) / 11.0, 0.0, 1.0))],
		[-64.0, -58.0, -60.0, -49.0, func(_x: float, z: float) -> float: return lerpf(0.0, DIG, clampf((-49.0 - z) / 10.0, 0.0, 1.0))],
	]
	terrain(-160, 160, -130, 130, 4.0, _height, _color, pits)
	# The city's own ground goes on outside, for nobody but the eye.
	overhead = true
	fill(-200, -160, -0.4, -0.01, -160, 160, "asphalt")
	fill(-160, 160, -0.4, -0.01, 130, 160, "asphalt")
	overhead = false


# ------------------------------------------------------------------ things only a site has

## Whether what is only there to be seen throws a shadow. Next to what it is fixed to
## that is hardly ever missed, and there is a lot of it.
var shaded := false

func _add_detail(place: Transform3D, size: Vector3, color: String) -> void:
	super(place, size, color)
	if visual and not shaded:
		_drawn[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Boards, as PropMap makes them, but in one piece for as far as they go: the ground
## is flat here, and there is a great deal of fence.
func boards(a: Vector3, b: Vector3, high := 1.1, color := "plank", thick := 0.05) -> void:
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	var long := a.distance_to(b)
	var middle := (a + b) * 0.5
	block(at(middle.x, middle.y + high * 0.5, middle.z, yaw), Vector3(thick, high, long), color)
	var n := maxi(roundi(long / 7.0), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		detail(at(p.x, p.y + high * 0.5, p.z, yaw), Vector3(0.12, high + 0.12, 0.12), "timber")


## Two crates side by side and one on top.
func crates(x: float, y: float, z: float, yaw := 0.0, tall := true) -> void:
	var here := at(x, y, z, yaw)
	hollow(BOARD, func() -> void:
		block(here * at(-0.62, 0.575, 0, 3), Vector3(1.15, 1.15, 1.15), "wood")
		block(here * at(0.6, 0.55, 0.12, -6), Vector3(1.1, 1.1, 1.1), "plank")
		if tall:
			block(here * at(-0.5, 1.575, 0.05, 12), Vector3(0.9, 0.85, 0.9), "plank"))
	detail(here * at(-0.62, 1.1, 0, 3), Vector3(1.18, 0.1, 1.18), "timber")

## An excavator with its bucket on the ground in front of it.
func _digger(x: float, y: float, z: float, yaw := 0.0, color := "yellow") -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void:
		for s: float in [-1.0, 1.0]:
			block(here * at(s * 1.05, 0.42, 0), Vector3(0.6, 0.84, 3.8), "black")
			detail(here * at(s * 1.36, 0.42, 0), Vector3(0.05, 0.42, 3.0), "steel")
		block(here * at(0, 0.6, 0), Vector3(1.6, 0.6, 1.6), "dark")
		block(here * at(0.62, 1.55, 0.5), Vector3(1.2, 1.1, 2.2), color)
		strut(here * Vector3(0.5, 1.7, 1.4), here * Vector3(0.5, 3.9, 3.6), 0.42, color)
		strut(here * Vector3(0.5, 3.9, 3.5), here * Vector3(0.5, 1.3, 5.2), 0.34, color)
		block(here * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.5, 0.65, 5.0)), Vector3(1.1, 0.9, 0.9), "dark"))
	# The engine and the weight behind it are one lump.
	block(here * at(0, 1.6, -1.35), Vector3(2.5, 1.2, 1.5), color)
	hollow(TIN, func() -> void:
		block(here * at(-0.62, 1.4, 0.4), Vector3(1.24, 0.8, 1.9), color)
		overhead = true
		block(here * at(-0.62, 2.95, 0.4), Vector3(1.3, 0.1, 2.0), color)
		overhead = false
		block(here * at(-0.62, 2.35, -0.52), Vector3(1.24, 1.1, 0.08), color)
		for sx: float in [-1.18, -0.06]:
			block(here * at(sx, 2.35, 1.3), Vector3(0.1, 1.1, 0.1), "black"))
	for sx: float in [-1.2, -0.04]:
		pane(here * at(sx, 2.35, 0.4, 90), Vector3(1.7, 1.06, 0.03))
	pane(here * at(-0.62, 2.35, 1.32), Vector3(1.02, 1.06, 0.03))


## A lorry that brings concrete.
func _mixer(x: float, y: float, z: float, yaw := 0.0, color := "red") -> void:
	var here := at(x, y, z, yaw)
	hollow(SHED, func() -> void:
		block(here * at(0, 0.85, -0.6), Vector3(1.0, 0.35, 7.2), "dark")
		block(here * at(0, 1.35, 2.9), Vector3(2.4, 1.2, 1.9), color)
		block(here * at(0, 1.5, 1.5), Vector3(2.2, 1.3, 0.5), "dark")
		block(here * at(0, 1.55, -3.7), Vector3(1.8, 1.2, 0.5), "dark")
		lathe(here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.2), Vector3(0, 2.35, -1.2)), [Vector2(0.7, -2.6), Vector2(1.15, -1.5), Vector2(1.15, 0.6), Vector2(0.5, 2.5)], 10, "dark"))
	for zz: float in [2.9, -1.5, -2.8]:
		hollow(0.015, func() -> void: lathe(here * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.5, zz)), [Vector2(0.5, -1.17), Vector2(0.5, 1.17)], 10, "black"))
	block(here * at(0, 1.0, 2.6), Vector3(0.9, 0.8, 1.0), "black")
	hollow(TIN, func() -> void:
		overhead = true
		block(here * at(0, 3.0, 2.9), Vector3(2.4, 0.14, 1.9), color)
		overhead = false
		for sx: float in [-1.12, 1.12]:
			block(here * at(sx, 2.45, 3.77), Vector3(0.14, 1.0, 0.14), color)
		block(here * at(0, 2.45, 2.0), Vector3(2.1, 1.0, 0.08), color))
	for sx: float in [-1.14, 1.14]:
		pane(here * at(sx, 2.44, 2.9, 90), Vector3(1.6, 0.96, 0.03))
	pane(here * at(0, 2.44, 3.8), Vector3(2.1, 0.96, 0.03))
	detail(here * at(0, 1.1, 3.87), Vector3(2.2, 0.24, 0.05), "black")


## Planks laid on each other, 4 m along X.
func _planks(x: float, y: float, z: float, yaw := 0.0, high := 1.1, long := 4.0) -> void:
	var here := at(x, y, z, yaw)
	for s: float in [-0.32, 0.32]:
		block(here * at(s * long, 0.05, 0), Vector3(0.12, 0.1, 1.2), "timber")
	block(here * at(0, 0.1 + high * 0.5, 0), Vector3(long, high, 1.15), "plank")
	detail(here * at(0, 0.1 + 0.5 * high, 0), Vector3(long + 0.02, 0.03, 1.17), "timber")


## Bars for concrete, tied together, 6 m along X.
func _bars(x: float, y: float, z: float, yaw := 0.0, high := 0.9) -> void:
	var here := at(x, y, z, yaw)
	for s: float in [-2.0, 2.0]:
		block(here * at(s, 0.06, 0), Vector3(0.12, 0.12, 1.5), "timber")
	hollow(0.03, func() -> void: block(here * at(0, 0.12 + high * 0.5, 0), Vector3(6.0, high, 1.2), "steel"))
	for i in 2:
		detail(here * at(0, 0.14 + high, (i - 0.5) * 0.5), Vector3(6.3 + 0.2 * (i % 2), 0.09, 0.09), "dark")
	detail(here * at(1.2, 0.12 + high * 0.5, 0), Vector3(0.08, high + 0.06, 1.24), "orange")


## Girders on bearers, 7 m along X.
func _girders(x: float, y: float, z: float, yaw := 0.0, rows := 2) -> void:
	var here := at(x, y, z, yaw)
	for s: float in [-2.4, 2.4]:
		block(here * at(s, 0.08, 0), Vector3(0.2, 0.16, 2.2), "timber")
	for r in rows:
		var many := maxi(3 - r * 2, 1)
		for i in many:
			var from := (i - (many - 1) * 0.5) * 0.74
			hollow(SHED, func() -> void:
				block(here * at(0, 0.16 + r * 0.56 + 0.26, from), Vector3(7.0, 0.38, 0.14), "red")
				for h: float in [0.04, 0.48]:
					block(here * at(0, 0.16 + r * 0.56 + h, from), Vector3(7.0, 0.07, 0.56), "red"))


## A pallet of concrete blocks.
func _pallet(x: float, y: float, z: float, yaw := 0.0, load := 1.1) -> void:
	pallet(x, y, z, yaw)
	var here := at(x, y, z, yaw)
	block(here * at(0, 0.14 + load * 0.5, 0), Vector3(1.12, load, 0.94), "cement")


## A panel to cast concrete against, of boards on a frame, held up from behind (-Z).
func _shuttering(x: float, y: float, z: float, long: float, yaw := 0.0, high := 2.4) -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, high * 0.5, 0), Vector3(long, high, 0.05), "plank")
	var n := maxi(roundi(long / 2.2), 1)
	for i in n + 1:
		detail(here * at((float(i) / n - 0.5) * (long - 0.1), high * 0.5, -0.09), Vector3(0.09, high, 0.12), "timber")
	detail(here * at(0, high * 0.7, -0.19), Vector3(long, 0.12, 0.08), "timber")
	for s: float in [-0.4, 0.4]:
		detail(between(here * Vector3(s * long, high * 0.75, -0.2), here * Vector3(s * long, 0.0, -1.3)), Vector3(0.09, high * 0.75 / cos(atan2(1.1, high * 0.75)), 0.09), "yellow")


## A piece of concrete pipe large enough to run through, 2.4 m along Z.
func _ring(x: float, y: float, z: float, yaw := 0.0) -> void:
	var here := at(x, y + 1.32, z, yaw)
	for i in 8:
		var turn := Basis(Vector3.BACK, TAU * i / 8.0)
		block(here * Transform3D(turn, turn * Vector3(0, -1.2, 0)), Vector3(1.08, 0.22, 2.4), "pale")


## A footing with the bars for the column that is to stand on it.
func _footing(x: float, y: float, z: float, high := 1.1, wide := 1.7) -> void:
	fill(x - wide * 0.5, x + wide * 0.5, y - 0.3, y + high, z - wide * 0.5, z + wide * 0.5, "concrete")
	for s: float in [-0.3, 0.3]:
		detail(at(x + s, y + high + 0.55, z - s * 0.6), Vector3(0.06, 1.1, 0.06), "orange_bar")


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-160, -144, -30, 30, 5.0,
			[door(-21, 3.0, 2.8), door(1, 3.4, 2.8), door(20, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(11, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "cement", "roof": "dark", "trim": "orange"})
	for z in [-26.0, -18.0, -3.0, 4.0, 18.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	bench(-155, 0, 0.6, 90.0, 3.0)
	table(-150.4, 0, 27.6, 2.4)
	_pallet(-150, 0, -27.4, 6)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.0, -151.5]:
			spawn_to(x, z, -147.0, -10.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 11.0, 0.0)
	# Precast panels stood up before each door, so that nobody watches it from afar.
	for z in [-21.0, 1.0, 20.0]:
		fill(-136.7, -136.2, -0.6, 2.8, z - 3.6, z + 3.6, "pale")
		for s in [-2.6, 2.6]:
			fill(-136.2, -135.0, -0.6, 0.5, z + s - 0.2, z + s + 0.2, "pale")
		fill(-136.8, -136.1, 2.8, 2.95, z - 3.7, z + 3.7, "orange")
	vehicle("van", Vector3(-131, -0.12, 12.4), 100.0, "orange")
	vehicle("pickup", Vector3(-130.4, -0.12, -12.0), 74.0, "orange")
	vehicle("lorry", Vector3(-131, -0.12, 30), 16.0, "navy")
	_mixer(-131.6, -0.12, -29.4, 160.0, "orange")
	container(-126, -0.12, 21.6, 8.0, "green", true)
	container(-124.6, -0.12, -22.6, 80.0, "teal")
	crates(-139.6, -0.12, 10.4, 90)
	_planks(-139.4, -0.12, -10.6, 90)
	dragon(-124.4, -0.12, 6.0, 10)
	dragon(-124.4, -0.12, -5.6, -14)
	sign_post(-121.6, 0, 7.4, 90, "orange", 1.4, 0.9)
	for z in [-13.4, 28.6]:
		street_lamp(-140.6, -0.12, z, 90.0)
	lookout(-139, 11, -42, -112)


# ------------------------------------------------------------------ the haul road

func _haul_road() -> void:
	# The wheel wash: a trough of water with bars across, and a wall either side.
	for z in [-3.3, 3.3]:
		fill(-117, -108, -0.3, 1.0, z - 0.2, z + 0.2, "concrete")
	fill(-116, -109, -0.4, 0.06, -3.1, 3.1, "water")
	for i in 4:
		detail(at(-115.2 + i * 1.8, 0.1, 0), Vector3(0.4, 0.12, 6.2), "steel")
	hollow(TIN, func() -> void:
		for x in [-114.6, -110.4]:
			for z in [-3.3, 3.3]:
				fill(x - 0.09, x + 0.09, 1.0, 3.6, z - 0.09, z + 0.09, "sky"))
	overhead = true
	for x in [-114.6, -110.4]:
		fill(x - 0.12, x + 0.12, 3.6, 3.8, -3.6, 3.6, "sky")
	overhead = false
	_mixer(-98, 0, 2.7, 88, "teal")
	vehicle("truck", Vector3(-83.5, 0, -3.2), 272.0, "yellow")
	vehicle("pickup", Vector3(-70, 0, 3.8), 80.0, "sky")
	barrier(-104, 0, -3.6, 80)
	barrier(-91, 0, -5.6, 100)
	barrier(-76.6, 0, 5.2, 85)
	barrier(-62, 0, -4.2, 20)
	barrier(-58.4, 0, 4.0, 160)
	_pallet(-63.8, 0, 0.8, 20)
	drums(-88, 0, 5.4, 0, ["red", "navy", "red"])
	reel(-68.6, 0, -4.6, 30)
	# A gate to the pit with somebody's hut beside it.
	hollow(SHED, func() -> void:
		storey(-55.4, -51.4, 6.2, 9.8, 0, 2.6, "orange", {"w": [win(8, 1.6, 2.0, 1.0)], "s": [win(-53.4, 1.8, 2.0, 1.0)], "e": [door(8)], "n": []}, 0.16))
	lid(-55.4, -51.4, 6.2, 9.8, 2.6, "dark", 0.14, 0.2)
	counter(-54.8, 0, 7.0, 1.2, 90, "teal")


# ------------------------------------------------------------------ the site offices

## Two rows of cabins stacked two high across a court, a gallery along each upper row
## and a bridge between the two.
func _offices() -> void:
	const X0 := -114.0
	const X1 := -90.0
	const UP := 3.1
	for row: Array in [[24.0, 30.0, 1.0, "yellow"], [38.0, 44.0, -1.0, "sky"]]:
		var z0: float = row[0]
		var z1: float = row[1]
		var way: float = row[2] # to the court
		var color: String = row[3]
		var inner := "n" if way > 0.0 else "s"
		var outer := "s" if way > 0.0 else "n"
		var edge := z1 if way > 0.0 else z0
		hollow(PARTITION, func() -> void:
			slab(X0, X1, z0, z1, 0.15, "dark", 0.3)
			slab(X0, X1, minf(z0, edge + way * 1.7), maxf(z1, edge + way * 1.7), UP, "dark", 0.2)
			storey(X0, X1, z0, z1, 0.15, UP - 0.35, color, {
				inner: [door(-111), win(-107.6), door(-101.6), win(-96.3), door(-93)],
				outer: [win(-110, 2.4), win(-94, 2.4)],
				"w": [], "e": []}, 0.16)
			storey(X0, X1, z0, z1, UP, 2.6, color, {
				inner: [win(-111.6), door(-107.6), win(-104.6), door(-99.6), door(-93.6)],
				outer: [win(-110, 2.4), win(-94, 2.4)],
				"w": [win((z0 + z1) * 0.5, 2.0)], "e": [win((z0 + z1) * 0.5, 2.0)]}, 0.16))
		lid(X0, X1, z0, z1, UP + 2.6, "steel", 0.18, 0.15)
		var back := (z0 if way > 0.0 else z1) + way * 1.0
		for x: float in [-106.0, -98.0]:
			partition_z(x, z0 + 0.16, z1 - 0.16, 0.15, UP - 0.2, "dark", [door(edge - way * 1.5)])
			partition_z(x, z0 + 0.16, z1 - 0.16, UP, UP + 2.6, "dark", [door(back + way * 0.8)])
		# Posts of the gallery, and its rail.
		for x: float in [X0 + 0.1, -106.0, -98.0, X1 - 0.1]:
			post(x, 0, edge + way * 1.6, UP - 0.2, 0.12, "steel")
		hollow(0.004, func() -> void:
			rail_x(edge + way * 1.64, X0, X1, UP, color, [[-101.0, 2.2]]))
		# What is in there.
		counter(-110.6, 0.15, back, 2.4, 0, "wood")
		lockers(-103, 0.15, back - way * 0.35, 2.4, 0 if way > 0.0 else 180, "red", 1.9)
		table(-94.0, 0.15, back + way * 0.6, 2.6)
		table(-110.4, UP, back + way * 0.2, 2.2)
		lockers(-102, UP, back - way * 0.35, 1.8, 0 if way > 0.0 else 180, "navy", 1.9)
		counter(-94, UP, back + way * 0.1, 2.2, 0, "wood")
	# The bridge.
	hollow(PARTITION, func() -> void: slab(-102.1, -99.9, 31.7, 36.3, UP, "steel", 0.16))
	for x in [-102.04, -99.96]:
		hollow(0.004, func() -> void: rail_z(x, 31.7, 36.3, UP, "steel"))
	# Up to one row at its east end, to the other at its west end.
	flight(Vector3(-84.9, 0, 30.79), Vector3(X1, UP, 30.79), 1.55, "steel", "steel")
	flight(Vector3(-119.1, 0, 37.21), Vector3(X0, UP, 37.21), 1.55, "steel", "steel")
	# The court, and behind the rows.
	bench(-108, 0, 34, 0, 2.4)
	planter(-104.6, 0, 34, 3.0)
	crates(-95.4, 0, 34.4, 10)
	machine(-91.6, 0, 33.6, 1.8, 1.7, 1.2, 90, "green")
	bench(-93.6, 0, 46.2, 0, 2.4)
	skip(-107, 0, 46.8, 0, "green")
	drums(-116.2, 0, 26.6, 0, ["navy", "yellow", "navy"])
	vehicle("van", Vector3(-104.4, 0, 20.8), 92.0, "teal")
	street_lamp(-116.0, 0, 33.8, 90)
	strip_light(-110, 2.9, 27, true, 8.0, 0.4, 1.0)


# ------------------------------------------------------------------ the pipe tunnel

func _tunnel() -> void:
	var y := PIT
	# Its walls, and slabs over it that one can walk and drive on.
	for z in [11.97, 16.03]:
		if z < 14.0:
			fill(-101, -46, y - 0.3, 0.02, z - 0.15, z + 0.15, "wall")
		else:
			fill(-101, -80, y - 0.3, 0.02, z - 0.15, z + 0.15, "wall")
			fill(-76, -46, y - 0.3, 0.02, z - 0.15, z + 0.15, "wall")
	slab(-100.6, -45.8, 11.5, 16.5, 0.06, "cement", 0.46)
	for x in [-80.03, -75.97]:
		fill(x - 0.15, x + 0.15, y - 0.3, 0.02, 16.18, 41.0, "wall")
	slab(-80.5, -75.5, 16.5, 40.6, 0.06, "cement", 0.46)
	# Rails round the open ends.
	boards(Vector3(-111.6, 0, 11.7), Vector3(-100.8, 0, 11.7))
	boards(Vector3(-111.6, 0, 16.3), Vector3(-100.8, 0, 16.3))
	fill(-100.5, -100.38, 0.06, 1.16, 11.6, 16.4, "plank")
	boards(Vector3(-80.3, 0, 40.8), Vector3(-80.3, 0, 49.6))
	boards(Vector3(-75.7, 0, 40.8), Vector3(-75.7, 0, 49.6))
	fill(-80.4, -75.6, 0.06, 1.16, 40.4, 40.52, "plank")
	# Pipes along the south wall, with a valve here and there, and things in the way.
	for p: Array in [[0.5, 0.24, "blue_pipe"], [1.15, 0.24, "yellow"], [2.7, 0.16, "red"]]:
		pipe(Vector3(-97, y + p[0], 12.42), Vector3(-46.4, y + p[0], 12.42), p[1], p[2])
	pipe(Vector3(-79.55, y + 2.7, 16.2), Vector3(-79.55, y + 2.7, 37.0), 0.16, "red")
	for x in [-90.0, -68.0, -56.0]:
		fill(x - 0.12, x + 0.12, y, y + 3.0, 12.12, 12.75, "dark")
	machine(-86, y, 13.3, 2.2, 1.7, 1.0, 0, "teal")
	crate(-72.6, y, 15.2, 1.0, 1.0, 8)
	crate(-62.4, y, 14.9, 1.1, 1.0, -10, "plank")
	drum(-61.2, y, 15.4, "navy")
	crate(-76.7, y, 26.4, 0.9, 0.9, 4)
	drums(-79.3, y, 33.2, 0, ["yellow", "navy"])
	strip_light(-92, -0.4, 14, true, 11.0, 1.2, 1.2)
	strip_light(-74, -0.4, 14.4, true, 12.0, 1.2, 1.2)
	strip_light(-55, -0.4, 14, true, 11.0, 1.2, 1.2)
	strip_light(-78, -0.4, 30, false, 11.0, 1.2, 1.2)


# ------------------------------------------------------------------ rebar and formwork

func _rebar_yard() -> void:
	# A crane that straddles the bars.
	portal_crane(-96, 0, -19, 0, 24.0, 8.5, "red", -0.15)
	_bars(-101, 0, -14.4, 4)
	_bars(-101, 0, -17.6, -2, 0.6)
	_bars(-100, 0, -22.6, 3, 1.1)
	_bars(-91, 0, -15.0, 88)
	_bars(-90.6, 0, -23.0, 92, 1.2)
	_girders(-83, 0, -13.6, 90)
	_planks(-79, 0, -9.4, 3, 1.3)
	_planks(-104.5, 0, -9.6, -4, 1.0)
	# Where they are bent: a shed without a front.
	slab(-104, -84, -44, -32, 0.1, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-104, -84, -44, -32, 0.1, 3.9, "green", {"n": null, "e": [[-37, 3.0, 2.8]], "w": [win(-40, 3.0), door(-34.6)], "s": [win(-98, 3.2), win(-90, 3.2)]}, 0.16))
	gable(-104, -84, -44, -32, 4.0, 2.0, true, "steel", "green")
	for x in [-97.3, -90.7]:
		post(x, 0.1, -32.3, 3.9, 0.22, "yellow")
	machine(-100, 0.1, -41.6, 3.4, 1.2, 1.2, 0, "yellow")
	machine(-91, 0.1, -41.6, 3.0, 1.4, 1.2, 0, "red")
	counter(-95.4, 0.1, -36.8, 4.0, 0, "wood")
	_bars(-88.4, 0.1, -35.4, 90, 0.5)
	crates(-101.6, 0.1, -36.6, 90, false)
	strip_light(-94, 4.0, -38, true, 13.0, 0.6, 1.2)
	# Shuttering waiting to be used, in rows like the pages of a book.
	_shuttering(-80.6, 0, -31.0, 4.6, 6)
	_shuttering(-80.2, 0, -36.4, 4.6, -4)
	_shuttering(-74.4, 0, -34.2, 4.0, 92)
	_shuttering(-73.2, 0, -41.6, 4.4, 3)
	_shuttering(-66.0, 0, -31.0, 4.4, 174)
	_shuttering(-65.0, 0, -38.0, 4.2, 100)
	_planks(-77.4, 0, -45.4, 10, 1.4)
	_planks(-68.8, 0, -46.4, -6, 0.9)
	_planks(-59.4, 0, -41.6, 86, 1.3)
	_planks(-54.6, 0, -34.0, 88, 1.6, 5.0)
	vehicle("forklift", Vector3(-70.8, 0, -29.4), 210.0, "yellow")
	reel(-57.4, 0, -30.2, 60, 0.9)
	crates(-51.0, 0, -44.0, 30)
	container(-112.6, 0, -39, 4, "navy")
	container(-112.4, 0, -28.6, -6, "yellow", true)
	crates(-109.6, 0, -47.6, 20)
	# The way down for lorries, railed off.
	boards(Vector3(-72, 0, -26.4), Vector3(-46.6, 0, -26.4))
	boards(Vector3(-72, 0, -17.6), Vector3(-46.6, 0, -17.6))
	dragon(-77.4, 0, -20.0, 30)
	dragon(-76.4, 0, -25.4, -20)
	street_lamp(-74.2, 0, -14.8, 180, 5.2, false)


# ------------------------------------------------------------------ the pit

## Steel sheet piles against the side of the pit, along X or Z.
func _piling(a: Vector2, b: Vector2) -> void:
	var y := (PIT + 0.1) * 0.5
	var long := a.distance_to(b)
	var along_x := absf(a.y - b.y) < 0.01
	var middle := (a + b) * 0.5
	block(at(middle.x, y - 0.15, middle.y), Vector3(long, 0.4 - PIT, 0.3) if along_x else Vector3(0.3, 0.4 - PIT, long), "steel")
	var n := maxi(roundi(long / 2.6), 1)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		detail(at(p.x, y, p.y), Vector3(long / n * 0.5, 0.1 - PIT, 0.46) if along_x else Vector3(0.46, 0.1 - PIT, long / n * 0.5), "dark")


func _pit() -> void:
	var y := PIT
	# West side: the ramp for lorries, the mouth of the tunnel and a stair in the corner.
	_piling(Vector2(-45.9, -34), Vector2(-45.9, -26))
	_piling(Vector2(-45.9, -18), Vector2(-45.9, 11.8))
	_piling(Vector2(-45.9, 16.2), Vector2(-45.9, 34))
	# North side, and by its twin the south side.
	_piling(Vector2(-45.7, 33.9), Vector2(45.7, 33.9))
	fill(-46.3, -45.6, -0.4, 0.3, 11.6, 16.4, "cement")
	# Boards round the rim, with ways through.
	boards(Vector3(-46.5, 0, -33.8), Vector3(-46.5, 0, -26.4))
	boards(Vector3(-46.5, 0, -17.6), Vector3(-46.5, 0, 1.6))
	boards(Vector3(-46.5, 0, 5.4), Vector3(-46.5, 0, 11.4))
	boards(Vector3(-46.5, 0, 16.7), Vector3(-46.5, 0, 31.6))
	boards(Vector3(-43.3, 0, 34.5), Vector3(-18.4, 0, 34.5))
	boards(Vector3(-14.6, 0, 34.5), Vector3(46.4, 0, 34.5))
	# The stair in the corner.
	flight(Vector3(-44.6, y, 25.2), Vector3(-44.6, 0.05, 31.6), 1.8, "steel", "yellow")
	fill(-46.6, -43.6, -0.15, 0.05, 31.6, 34.6, "steel")
	rail_z(-43.54, 31.6, 34.0, 0.05, "yellow")
	post(-43.8, y, 33.4, -y - 0.15, 0.16, "steel")
	# Gangways to the tower.
	for g: Array in [[-47.2, -HX, 2.0, 5.0], [-18.0, -15.0, HZ, 35.2]]:
		hollow(PARTITION, func() -> void: slab(g[0], g[1], g[2], g[3], 0.05, "steel", 0.2))
		if g[2] < 10.0:
			for z: float in [2.06, 4.94]:
				boards(Vector3(-46, 0.05, z), Vector3(-22.2, 0.05, z), 1.05)
				for x in [-38.0, -30.0]:
					post(x, y, z, -y - 0.15, 0.2, "steel")
		else:
			for x: float in [-17.94, -15.06]:
				boards(Vector3(x, 0.05, 18.2), Vector3(x, 0.05, 34), 1.05)
				post(x, y, 26, -y - 0.15, 0.2, "steel")
	# Down there: heads of piles, plant and heaps of what was dug last.
	for p: Vector2 in [Vector2(-40, -10), Vector2(-34, -13), Vector2(-28, -9), Vector2(-40, 8), Vector2(-28.6, 9), Vector2(-28, 26), Vector2(-21, 24)]:
		_footing(p.x, y, p.y, 0.95, 1.3)
	_digger(-37, y, -28.4, 60)
	vehicle("truck", Vector3(-28, y, -25), 96.0, "red")
	_digger(-31, y, 18.6, 205)
	rock(-41, y - 0.2, 20.4, 5.0, 1.7, 30, "clay")
	rock(-26.4, y - 0.3, 14.4, 4.0, 1.4, 80, "clay")
	container(-41.6, y, -1.4, 6, "navy")
	crates(-33.4, y, -3.0, 20)
	drums(-31.6, y, 7.0, 0, ["red", "red", "navy"])
	_shuttering(-27.0, y, -17.4, 4.4, 88)
	_shuttering(-24.6, y, 1.0, 4.0, 90)
	_planks(-36.4, y, 13.0, 12, 1.0)
	machine(-42.6, y, -14.6, 2.6, 1.6, 1.4, 90, "green")
	pipe(Vector3(-42.6, y + 0.3, -13.2), Vector3(-42.6, y + 0.3, 6.4), 0.16, "blue_pipe")
	# North of the tower.
	_bars(-10, y, 29.6, 4)
	_pallet(-3.4, y, 26.8, 12)
	_pallet(-1.8, y, 27.0, -4, 0.8)
	container(12, y, 28.8, 84, "yellow")
	_shuttering(4.0, y, 30.6, 4.4, 176)
	crates(20, y, 23.6, 40)
	_footing(27, y, 26, 0.95, 1.3)
	_footing(34, y, 24, 0.95, 1.3)
	_planks(28.4, y, 31.0, 0, 1.2)
	street_lamp(-24.0, y, -31.0, 0, 6.0, false)
	wall_lamp(-45.7, -1.0, 6.6, 90)


# ------------------------------------------------------------------ the tower

func _tower() -> void:
	const HIGH := 4.2 - DECK
	var twin_of := func(h: Array) -> Array: return [-h[1], -h[0], -h[3], -h[2]]
	var through := [STAIR, LIFT, twin_of.call(STAIR), twin_of.call(LIFT)]
	# What is not there yet, floor by floor.
	var gone := {8.4: [-HX, -9.0, 6.0, HZ], 12.6: [-14.0, -6.0, -12.6, -5.4], TOP: [-19.0, -9.4, 3.6, 11.6]}
	once(func() -> void:
		slab(-HX, HX, -HZ, HZ, FLOORS[0], "cement", 0.5)
		for y: float in FLOORS.slice(1):
			var holes := through.duplicate()
			if gone.has(y):
				holes += [gone[y], twin_of.call(gone[y])]
			slab(-HX, HX, -HZ, HZ, y, "cement", DECK, holes))

	# The frame.
	var grid: Array[Vector2] = []
	for x in [-21.4, -14.5, -7.2]:
		for z in [-17.4, -8.6, 8.6, 17.4]:
			if not (x < -21.0 and z < -9.0):
				grid.append(Vector2(x, z))
	grid.append(Vector2(-21.4, -0.6))
	grid.append(Vector2(-14.5, 0.0))
	for f in 5:
		var y: float = FLOORS[f]
		var top: float = FLOORS[f + 1] - DECK
		for p in grid:
			fill(p.x - 0.22, p.x + 0.22, y, top, p.y - 0.22, p.y + 0.22, "red")
		overhead = true
		for z in [-8.6, 8.6]:
			fill(-HX + 0.15, 0, top - 0.32, top, z - 0.12, z + 0.12, "red")
		for x in [-14.5, -7.2]:
			fill(x - 0.12, x + 0.12, top - 0.26, top, -HZ + 0.15, HZ - 0.15, "red")
		overhead = false
	for p in grid:
		if p.x < -9.0 and p.y > 6.0:
			fill(p.x - 0.22, p.x + 0.22, 8.4 - DECK, 8.4, p.y - 0.22, p.y + 0.22, "red")
	# What is to be the next floor.
	for p: Vector2 in [Vector2(-21.4, -8.6), Vector2(-14.5, -8.6), Vector2(-7.2, -8.6), Vector2(-14.5, 0), Vector2(-7.2, 8.6), Vector2(-7.2, -17.4), Vector2(-21.4, 17.4), Vector2(-14.5, 17.4)]:
		fill(p.x - 0.22, p.x + 0.22, TOP, TOP + (4.0 if p.y < 0.0 else 1.4), p.y - 0.22, p.y + 0.22, "red")
	overhead = true
	fill(-21.6, 21.6, TOP + 4.0, TOP + 4.4, -8.75, -8.45, "red")
	fill(-7.35, -7.05, TOP + 4.0, TOP + 4.4, -17.6, -8.75, "red")
	fill(-14.65, -14.35, TOP + 4.0, TOP + 4.4, -8.45, 0.2, "red")
	overhead = false

	# The stair, with concrete on three sides of it.
	stairwell(Vector3(-20.3, 0, -11.6), [-4.0, -2.0, 0.0, 2.1, 4.2, 6.3, 8.4, 10.5, 12.6, 14.7, TOP], 3.4, 1.9, 2.2, -1, "steel", "yellow", 1.5)
	for f in 6:
		var y: float = FLOORS[f]
		var top: float = FLOORS[f + 1] - DECK if f < 5 else TOP + 2.7
		fill(-21.7, -21.4, y, top, -16.8, -10.1, "wall")
		fill(-17.0, -16.7, y, top, -16.8, -10.1, "wall")
		fill(-21.4, -17.0, y, top, -16.8, -16.5, "wall")
		# And the lifts: a solid block between the two, and a wall round them.
		once(func() -> void: fill(-1.0, 1.0, y, top, -2.3, 2.3, "wall"))
		if f < 5:
			fill(-4.6, -1.0, y, top, 2.0, 2.3, "wall")
			fill(-4.6, -1.0, y, top, -2.3, -2.0, "wall")
			wall_z(-4.75, -2.3, 2.3, y, top, "wall", [[0.0, 2.0, 2.5, 0.0, false]], 0.3)
	rail_x(-11.54, -21.4, -19.3, TOP, "yellow")
	lid(-21.7, -16.7, -16.8, -10.1, TOP + 2.7, "dark", 0.2, 0.2)
	# Boards across the shaft where people would walk into it.
	for y: float in [0.0, 8.4, 12.6]:
		fill(-5.0, -4.95, y + 0.1, y + 1.1, -1.1, 1.1, "plank")
	guard(LIFT, TOP, "plank", ["x1"])

	_basement()
	_ground_floor()
	_first_floor()
	_upper_floors()


func _basement() -> void:
	var y: float = FLOORS[0]
	var top := -DECK
	# Walls where they are already up, open to the pit in between.
	wall_z(-21.85, -17.0, 18.0, y, top, "cement", [[-6.0, 4.0, 3.3], [3.4, 6.0, 9.0], [13.4, 3.0, 3.3]], 0.3)
	wall_x(17.85, -21.7, 0.0, y, top, "cement", [[-17.8, 3.4, 9.0], [-10.8, 5.0, 3.3], [-2.0, 3.0, 3.3]], 0.3)
	wall_x(-17.85, -16.7, 0.0, y, top, "cement", [[-10.8, 5.6, 9.0], [-3.0, 3.0, 3.3]], 0.3)
	wall_x(4.6, -14.0, -7.4, y, top, "cement", [], 0.3)
	partition_z(-10.6, -17.6, -4.6, y, top, "teal", [door(-7.2, 2.0)])
	partition_x(-4.6, -10.6, -5.4, y, top, "teal", [door(-7.6, 2.0)])
	machine(-8.0, y, -15.6, 3.0, 2.0, 1.4, 0, "green")
	machine(-3.4, y, -13.4, 1.6, 1.6, 2.6, 0, "green")
	tank(-12.4, y, 12.6, 1.3, 2.6, "sky", 12)
	tank(-9.4, y, 12.6, 1.3, 2.6, "sky", 12)
	pipe(Vector3(-20.6, y + 2.9, 6.6), Vector3(-5.6, y + 2.9, 6.6), 0.18, "blue_pipe")
	pipe(Vector3(-6.4, y + 2.6, -15.2), Vector3(-6.4, y + 2.6, 15.2), 0.16, "red")
	lockers(-10.2, y, -10.8, 3.0, 90, "steel")
	_pallet(-18.4, y, -2.6, 90)
	_pallet(-3.4, y, 7.0, 10)
	crates(-12.8, y, 1.0, 90)
	drums(-17.8, y, 9.8, 0, ["yellow", "yellow", "navy"])
	crates(-3.4, y, -5.4, 0, false)
	strip_light(-12, top, 6.6, true, 13.0, 0.8, 1.1)
	strip_light(-7.4, top, -12, false, 11.0, 0.7, 1.0)


func _ground_floor() -> void:
	var top := FLOORS[2] - DECK
	tint = GlassPane.GREEN
	hollow(SHED, func() -> void:
		wall_z(-21.9, -9.9, 18.0, 0, top, "dark", [win(-7.4, 4.4, 3.3, 0.25), win(-2.0, 5.0, 3.3, 0.25), door(3.5, 3.0, 2.8), win(7.6, 4.4, 3.3, 0.25), win(12.3, 4.4, 3.3, 0.25), win(16.1, 2.6, 3.3, 0.25)], 0.2)
		wall_x(17.9, -21.8, 0.0, 0, top, "dark", [win(-19.9, 3.0, 3.3, 0.25), door(-16.5, 3.0, 2.8), win(-12.4, 4.4, 3.3, 0.25), win(-7.7, 4.4, 3.3, 0.25), win(-3.0, 4.4, 3.3, 0.25)], 0.2)
		wall_x(-17.9, -21.8, 0.0, 0, top, "dark", [win(-12.6, 5.6, 3.3, 0.25), win(-6.2, 4.4, 3.3, 0.25), door(-2.0, 2.0, 2.5)], 0.2))
	tint = GlassPane.CLEAR
	# The lobby in the west, a shop to be in the north, stores in the south.
	partition_x(7.2, -14.4, 0.0, 0, top, "orange", [door(-11.6, 2.0), door(-3.0, 2.0)])
	partition_z(-14.5, 8.9, 13.0, 0, top, "orange", [])
	partition_x(-6.4, -16.7, 0.0, 0, top, "teal", [door(-13.0, 2.0), door(-2.6, 2.0)])
	partition_z(-9.0, -17.7, -6.5, 0, top, "teal", [door(-9.0, 2.0)])
	counter(-11.4, 0, 0.6, 4.6, 90, "wood", 1.05)
	planter(-18.8, 0, 8.0, 3.2, 90)
	bench(-18.6, 0, -4.6, 0, 2.4)
	bench(-8.4, 0, 3.6, 90, 2.4)
	_pallet(-8.6, 0, 12.6, 20)
	_planks(-11.6, 0, 15.2, 4, 0.9, 3.4)
	crates(-2.6, 0, 11.4, 30)
	rack(-12.9, 0, -16.8, 5.0, 0, 2.8, 0.9, "yellow", 2)
	lockers(-4.4, 0, -11.2, 3.6, 90, "yellow", 2.2)
	lockers(-9.4, 0, -13.6, 2.4, 90, "navy")
	crates(-12.6, 0, -10.8, 0, false)
	strip_light(-13, top, 2.4, false, 14.0, 0.6, 1.3)
	strip_light(-6, top, -12)


func _first_floor() -> void:
	var y: float = FLOORS[2]
	var top := FLOORS[3] - DECK
	tint = GlassPane.GREEN
	hollow(SHED, func() -> void:
		wall_z(-21.9, -9.9, 18.0, y, top, "dark", [win(-7.4, 4.4, 3.3, 0.25), win(-2.7, 4.4, 3.3, 0.25), win(2.5, 5.0, 3.3, 0.25), win(8.4, 4.4, 3.3, 0.25), win(13.1, 4.4, 3.3, 0.25), win(16.5, 1.8, 3.3, 0.25)], 0.2)
		wall_x(17.9, -21.8, 0.0, y, top, "dark", [win(-19.2, 4.4, 3.3, 0.25), win(-14.5, 4.4, 3.3, 0.25), win(-10.7, 2.6, 3.3, 0.25), win(-6.4, 4.4, 3.3, 0.25), win(-2.1, 3.6, 3.3, 0.25)], 0.2)
		wall_x(-17.9, -16.7, 0.0, y, top, "dark", [win(-14.0, 4.4, 3.3, 0.25), win(-9.7, 3.6, 3.3, 0.25), win(-5.0, 3.4, 3.3, 0.25), door(-2.0, 2.0, 2.5)], 0.2))
	tint = GlassPane.CLEAR
	# Flats, with the partitions up and nobody in them.
	partition_x(5.6, -21.8, -9.0, y, top, "yellow", [door(-18.6, 2.0), door(-11.4, 2.0)])
	partition_z(-9.0, 5.6, 17.8, y, top, "yellow", [door(11.6, 2.0)])
	partition_x(-5.4, -16.6, -7.4, y, top, "yellow", [door(-10.0, 2.0)])
	partition_z(-7.3, -17.8, -5.4, y, top, "yellow", [door(-13.0, 2.0)])
	partition_z(-14.5, 0.3, 5.5, y, top, "sky", [])
	table(-16.4, y, 13.0, 2.6)
	crates(-12.0, y, 9.0, 80)
	counter(-20.6, y, 9.2, 3.0, 90, "wood")
	_pallet(-3.6, y, 13.4, 80)
	_pallet(-5.6, y, 9.6, 5, 0.9)
	lockers(-15.2, y, -7.0, 2.6, 0, "red")
	_planks(-11.4, y, -15.4, 2, 0.8, 3.4)
	crate(-3.4, y, -7.0, 1.2, 1.2, 14)
	crates(-10.2, y, 0.4, 100)
	reel(-18.4, y, -0.4, 40)
	strip_light(-10, top, 1.8, true, 13.0, 0.5, 1.2)


## Bare floors: boards or rails along the edge and materials on them.
func _upper_floors() -> void:
	var a: float = FLOORS[3]
	var b: float = FLOORS[4]
	const EDGE := 0.08
	# 8.4: the north-west corner is missing, and one looks down into the flats.
	boards(Vector3(-HX + EDGE, a, -9.9), Vector3(-HX + EDGE, a, 5.9))
	boards(Vector3(-HX + 0.2, a, 5.9), Vector3(-13.4, a, 5.9))
	rails(Vector3(-11.4, a, 5.9), Vector3(-8.9, a, 5.9))
	rails(Vector3(-8.9, a, 5.9), Vector3(-8.9, a, HZ - 0.1))
	boards(Vector3(-8.8, a, HZ - EDGE), Vector3(-7.1, a, HZ - EDGE))
	boards(Vector3(9.1, a, HZ - EDGE), Vector3(16.6, a, HZ - EDGE))
	partition_z(-14.4, -8.3, 5.7, a, a + 3.85, "steel", [door(-2.4, 2.2)])
	partition_x(-5.4, -14.2, -7.4, a, a + 2.6, "steel", [door(-10.4, 2.0)])
	_pallet(-18.4, a, 2.4, 10)
	_pallet(-17.0, a, -5.6, 80, 1.0)
	_shuttering(-10.4, a, 1.8, 4.2, 4)
	crates(-5.0, a, 13.0, 70)
	_planks(-3.6, a, 7.4, 0, 1.0, 3.6)
	_bars(-10.8, a, -9.9, 2, 0.5)
	crates(-4.0, a, -14.8, 0, false)
	machine(-13.0, a, -14.4, 1.8, 1.6, 1.2, 30, "yellow")
	# 12.6: a hole with planks over it.
	boards(Vector3(-HX + EDGE, b, -9.9), Vector3(-HX + EDGE, b, 17.8))
	boards(Vector3(-HX + 0.1, b, HZ - EDGE), Vector3(-7.1, b, HZ - EDGE))
	boards(Vector3(9.1, b, HZ - EDGE), Vector3(16.6, b, HZ - EDGE))
	boards(Vector3(-14.1, b, -12.6), Vector3(-14.1, b, -5.4))
	rails(Vector3(-5.9, b, -12.6), Vector3(-5.9, b, -5.4))
	fill(-11.2, -9.0, b - 0.06, b, -12.6, -5.4, "plank")
	_shuttering(-17.6, b, 8.4, 4.4, 90)
	_shuttering(-9.4, b, 11.6, 4.4, 178)
	_pallet(-17.8, b, -2.0, 0)
	_pallet(-12.0, b, 2.6, 15, 1.0)
	_girders(-10.8, b, 6.4, 3)
	container(-17.6, b, 14.0, 88, "orange")
	crates(-3.6, b, -14.2, 10)
	drums(-19.4, b, 4.6, 0, ["red", "navy", "navy"])
	# The top, where the jibs arrive.
	boards(Vector3(-HX + EDGE, TOP, -9.9), Vector3(-HX + EDGE, TOP, 17.8))
	boards(Vector3(-HX + 0.1, TOP, HZ - EDGE), Vector3(-13.8, TOP, HZ - EDGE))
	boards(Vector3(-10.2, TOP, HZ - EDGE), Vector3(-7.1, TOP, HZ - EDGE))
	boards(Vector3(9.1, TOP, HZ - EDGE), Vector3(HX - 0.2, TOP, HZ - EDGE))
	rails(Vector3(-19.0, TOP, 3.5), Vector3(-9.4, TOP, 3.5))
	boards(Vector3(-9.3, TOP, 3.6), Vector3(-9.3, TOP, 11.6))
	boards(Vector3(-19.1, TOP, 3.6), Vector3(-19.1, TOP, 11.6))
	boards(Vector3(-19.0, TOP, 11.7), Vector3(-9.4, TOP, 11.7))
	_shuttering(-17.2, TOP, -4.6, 4.4, 86)
	_shuttering(-4.6, TOP, -5.2, 4.4, 0)
	_pallet(-11.6, TOP, -3.4, 12)
	_pallet(-17.6, TOP, 0.4, 85, 1.0)
	_bars(-5.4, TOP, 14.6, 4, 0.7)
	_planks(-11.4, TOP, -14.2, 88, 1.1)
	crates(-4.6, TOP, 6.4, 40)
	machine(-3.0, TOP, -14.0, 2.0, 1.7, 1.3, 0, "yellow")
	light_up(Vector3(-9, b + 3.4, 0), 18.0, 0.0, 1.3)


## A scaffold up the north side, on the other side of the middle: ladders at either end
## of it by turns.
func _scaffold() -> void:
	const X0 := -7.0
	const X1 := 9.0
	const Z0 := HZ
	const Z1 := HZ + 2.6
	const WAY := 2.2
	for x: float in [X0 + 0.05, -1.3, 3.5, X1 - 0.05]:
		for z: float in [Z0 + 0.12, Z1 + 0.06]:
			post(x, PIT, z, TOP + 1.2 - PIT, 0.09, "steel")
	var below := PIT
	for i in 5:
		var y: float = FLOORS[i + 1]
		var from := X0 + (WAY if i % 2 == 0 else 0.0)
		var to := X1 - (WAY if i % 2 == 1 else 0.0)
		fill(from, to, y - 0.07, y, Z0, Z1, "plank")
		fill(from, to, y, y + 1.0, Z1 - 0.06, Z1, "plank")
		detail(at((from + to) * 0.5, y - 0.12, Z1 + 0.05), Vector3(to - from, 0.08, 0.08), "steel")
		if i % 2 == 0:
			fill(X1 - 0.06, X1, y, y + 1.0, Z0, Z1 - 0.06, "plank")
			ladder(Vector3(from - 0.04, below, Z1 - 0.82), y, Vector3.LEFT, "yellow")
		else:
			fill(X0, X0 + 0.06, y, y + 1.0, Z0, Z1 - 0.06, "plank")
			ladder(Vector3(to + 0.04, below, Z1 - 0.82), y, Vector3.RIGHT, "yellow")
		# Braces across the face of it.
		var a := Vector3(-1.3, below + 0.2, Z1 + 0.1)
		var b := Vector3(3.5, y - 0.2, Z1 + 0.1)
		detail(between(a, b), Vector3(0.05, a.distance_to(b), 0.05), "steel")
		below = y


# ------------------------------------------------------------------ the crane

func _crane() -> void:
	var x := MAST.x
	var z := MAST.z
	fill(x - 2.6, x + 2.6, -0.3, 0.4, z - 2.6, z + 2.6, "concrete")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			fill(x + sx * 1.1 - 0.13, x + sx * 1.1 + 0.13, 0.4, 25.0, z + sz * 1.1 - 0.13, z + sz * 1.1 + 0.13, "yellow")
	overhead = true
	hollow(TIN, func() -> void:
		for i in 6:
			var y := 0.6 + i * 4.1
			var zig := 1.0 if i % 2 == 0 else -1.0
			for side: float in [-1.1, 1.1]:
				fill(x - 0.97, x + 0.97, y + 3.7, y + 3.9, z + side - 0.08, z + side + 0.08, "yellow")
				fill(x + side - 0.08, x + side + 0.08, y + 3.7, y + 3.9, z - 0.97, z + 0.97, "yellow")
				detail(between(Vector3(x - zig, y, z + side), Vector3(x + zig, y + 3.7, z + side)), Vector3(0.1, 4.2, 0.1), "yellow")
				detail(between(Vector3(x + side, y, z - zig), Vector3(x + side, y + 3.7, z + zig)), Vector3(0.1, 4.2, 0.1), "yellow")
		# The arm above the walkway, its ties and the arm behind with the weights.
		fill(x - 0.15, x + 0.15, TOP + 3.6, TOP + 3.9, -6.0, z + 10.0, "yellow")
		for i in 8:
			var from := z - 1.8 - (i + 1) * 3.0
			for side: float in [-1.5, 1.5]:
				if i == 0 and side < 0.0:
					continue # where the ladder comes up
				for end: float in [0.0, 3.0]:
					var a := Vector3(x + side, TOP + 0.95, from + end)
					var b := Vector3(x, TOP + 3.6, from + 1.5)
					detail(between(a, b), Vector3(0.08, a.distance_to(b), 0.08), "yellow")
		for tie: Vector3 in [Vector3(x, TOP + 3.8, 4.0), Vector3(x, TOP + 3.8, 26.0), Vector3(x, TOP + 3.8, z + 9.4)]:
			var head := Vector3(x, 27.4, z)
			detail(between(tie, head), Vector3(0.09, tie.distance_to(head), 0.09), "dark")
		fill(x - 0.3, x + 0.3, 25.0, 27.6, z - 0.3, z + 0.3, "yellow"))
	fill(x - 1.3, x + 1.3, TOP + 1.2, TOP + 3.5, z + 6.4, z + 9.4, "slate")
	# The load on the hook: girders, turning in the wind.
	fill(x - 0.05, x + 0.05, 10.6, TOP - 0.2, 29.95, 30.05, "black")
	for s in [-0.4, 0.4]:
		block(at(x, 10.0, 30 + s, 16.0), Vector3(7.0, 0.4, 0.3), "red")
	detail(at(x, 10.3, 30, 16.0), Vector3(0.2, 0.7, 1.3), "black")
	# The driver's cab.
	hollow(TIN, func() -> void:
		block(at(x + 2.4, TOP + 0.7, z - 1.6), Vector3(1.8, 0.12, 2.2), "dark")
		block(at(x + 2.4, TOP + 3.0, z - 1.6), Vector3(1.8, 0.12, 2.2), "yellow")
		block(at(x + 2.4, TOP + 1.2, z - 1.6), Vector3(1.8, 0.9, 2.2), "yellow"))
	pane(at(x + 2.4, TOP + 2.3, z - 2.68), Vector3(1.7, 1.24, 0.03))
	pane(at(x + 3.28, TOP + 2.3, z - 1.6, 90), Vector3(2.0, 1.24, 0.03))
	overhead = false
	# The walkway along the jib to the edge of the top floor, and things to hide behind.
	hollow(PARTITION, func() -> void: fill(x - 1.5, x + 1.5, TOP - 0.2, TOP, HZ, z - 1.4, "dark"))
	hollow(TIN, func() -> void:
		rail_z(x + 1.44, HZ, z - 1.4, TOP, "yellow")
		rail_z(x - 1.44, HZ, z - 1.4, TOP, "yellow", [[z - 2.6, 1.0]])
		rail_x(z - 1.46, x - 1.5, x + 1.5, TOP, "yellow"))
	hollow(SHED, func() -> void:
		fill(x - 1.38, x - 0.4, TOP, TOP + 1.3, 24.0, 24.8, "red")
		fill(x + 0.4, x + 1.38, TOP, TOP + 1.3, 33.0, 33.8, "red"))
	# Two ladders on the west side, with a platform halfway tied to the mast.
	const REST := 8.4
	hollow(PARTITION, func() -> void: fill(x - 4.6, x - 1.5, REST - 0.2, REST, z - 4.1, z - 1.1, "dark"))
	hollow(TIN, func() -> void:
		rail_x(z - 4.04, x - 4.6, x - 1.5, REST, "yellow")
		rail_x(z - 1.16, x - 4.6, x - 1.5, REST, "yellow")
		rail_z(x - 1.56, z - 4.1, z - 1.1, REST, "yellow")
		rail_z(x - 4.54, z - 4.1, z - 1.1, REST, "yellow", [[z - 2.6, 1.0]])
		for pz: float in [z - 3.98, z - 1.22]:
			fill(x - 4.56, x - 4.4, 0, REST - 0.2, pz - 0.08, pz + 0.08, "steel")
			fill(x - 1.72, x - 1.56, 0, TOP - 0.2, pz - 0.08, pz + 0.08, "steel"))
	ladder(Vector3(x - 4.68, 0, z - 2.6), REST, Vector3.LEFT, "steel")
	ladder(Vector3(x - 1.7, REST, z - 2.6), TOP, Vector3.LEFT, "steel")
	light_up(Vector3(x, 26.6, z), 34.0, 0.0, 1.6, Color(1.0, 0.94, 0.82))


# ------------------------------------------------------------------ the garage

func _garage() -> void:
	const X0 := -112.0
	const X1 := -64.0
	const Z0 := 56.0
	const Z1 := 96.0
	const A := 0.1
	const B := 3.5
	const C := 7.0
	var way_b := [-100.0, -90.0, 58.3, 63.7]
	var way_c := [-90.0, -80.0, 88.3, 93.7]
	slab(X0, X1, Z0, Z1, A, "cement", 0.5)
	slab(X0 - 0.2, X1 + 0.2, Z0 - 0.2, Z1 + 0.2, B, "cement", 0.3, [way_b])
	slab(X0 - 0.2, X1 + 0.2, Z0 - 0.2, Z1 + 0.2, C, "cement", 0.3, [way_c])
	incline(Vector3(-104, A, 61), Vector3(-90, B, 61), 5.0, "concrete", "yellow")
	incline(Vector3(-76, B, 91), Vector3(-90, C, 91), 5.0, "concrete", "yellow")
	guard(way_b, B, "yellow", ["x1"])
	guard(way_c, C, "yellow", ["x0"])
	for x: float in [-106.0, -95.0, -84.0, -73.0]:
		for z: float in [66.5, 76.0, 85.5]:
			for y: float in [A, B]:
				fill(x - 0.4, x + 0.4, y, y + 3.1 if y > 1.0 else B - 0.3, z - 0.4, z + 0.4, "concrete")
			detail(at(x, 1.0, z), Vector3(0.84, 0.3, 0.84), "yellow")
	# Walls all round at the bottom, half as high above, and hardly any on top.
	storey(X0, X1, Z0, Z1, A, B - 0.3 - A, "wall", {
		"s": [[-71, 6.0, 2.8], gap(-79.4, 4.0, 2.4, 1.1), gap(-88, 5.0, 2.4, 1.1), [-107.6, 3.0, 2.6]],
		"n": [[-101, 6.0, 2.8], gap(-91, 5.0, 2.4, 1.1), gap(-82, 5.0, 2.4, 1.1), [-69, 3.0, 2.6]],
		"w": [gap(63, 5.0, 2.4, 1.1), [76, 4.0, 2.8], gap(88, 5.0, 2.4, 1.1)],
		"e": [gap(62.4, 4.4, 2.4, 1.1), [80, 3.4, 2.6], gap(90, 5.0, 2.4, 1.1)]}, 0.3)
	parapet(X0 - 0.2, X1 + 0.2, Z0 - 0.2, Z1 + 0.2, B, "concrete", {"e": [[69.1, 1.8]]}, 1.1, 0.3)
	parapet(X0 - 0.2, X1 + 0.2, Z0 - 0.2, Z1 + 0.2, C, "concrete", {"e": [[69.1, 1.8]]}, 1.0, 0.3)
	# Sheets on the outside of the first deck, where they have got to.
	hollow(PARTITION, func() -> void:
		for z: float in [60.0, 72.0, 84.0]:
			fill(-112.36, -112.2, B + 0.6, C - 0.4, z - 3.0, z + 3.0, "teal")
		for x: float in [-106.0, -94.0, -70.0]:
			fill(x - 3.0, x + 3.0, B + 0.6, C - 0.4, 55.64, 55.8, "teal"))

	# The stair on its east side.
	const SX := -62.7
	const SZ := 70.0
	stairwell(Vector3(SX, 0, SZ), [0.0, 1.8, B, 5.25, C], 2.9, 1.9, 2.2, 1, "steel", "yellow", 1.8)
	hollow(TIN, func() -> void:
		for y: float in [1.8, 5.25]:
			rail_x(SZ + 4.64, -63.77, -59.43, y, "yellow")
			rail_z(-59.49, SZ + 2.9, SZ + 4.58, y, "yellow")
			rail_z(-63.71, SZ + 2.9, SZ + 4.58, y, "yellow")
		for y: float in [B, C]:
			rail_x(SZ - 1.74, -63.77, -59.43, y, "yellow")
			rail_z(-59.49, SZ - 1.68, SZ, y, "yellow")
		rail_x(SZ - 0.06, -63.7, -61.7, C, "yellow"))
	for z: float in [SZ - 1.6, SZ + 4.5]:
		post(-59.5, 0, z, C, 0.16, "steel")

	# On the ground: a booth, a cage of netting, those who park here already.
	slab(-76.8, -74.2, 58.4, 62.0, A + 0.12, "dark", 0.2)
	hollow(TIN, func() -> void:
		storey(-76.8, -74.2, 58.4, 62.0, A + 0.12, 2.4, "sky", {"e": [win(60.2, 2.4, 2.0, 1.0)], "s": [win(-75.5, 1.6, 2.0, 1.0)], "n": [door(-75.5)], "w": []}, 0.12))
	car(-88, A, 72, 90, "red")
	vehicle("van", Vector3(-100.6, A, 82.0), 270, "yellow")
	for p: Array in [[-90.0, -85.6, 65.8], [-78.6, -73.4, 71.2], [-100.6, -95.4, 75.9], [-89.0, -84.4, 85.4], [-72.6, -67.0, 85.6], [-107.0, -101.6, 85.4]]:
		fill(p[0], p[1], A, A + 1.1, p[2] - 0.15, p[2] + 0.15, "wall")
	vehicle("estate", Vector3(-81.6, A, 77.8), 176, "teal")
	container(-93.0, A, 88.6, 86, "red")
	_pallet(-86.6, A, 69.0, 0)
	_pallet(-105.0, A, 77.4, 80, 1.3)
	drums(-75.4, A, 82.0, 0, ["yellow", "yellow", "red"])
	fence(Vector3(-111.6, A, 70.6), Vector3(-102.4, A, 70.6), 2.6)
	fence(Vector3(-102.4, A, 65.6), Vector3(-102.4, A, 68.4), 2.6)
	lockers(-108.6, A, 69.6, 4.0, 180, "red", 2.0)
	_pallet(-79.6, A, 88.6, 10)
	_pallet(-78.0, A, 88.9, -6, 0.9)
	crates(-68.6, A, 76, 90)
	crates(-94.6, A, 92.4, 10)
	_planks(-108.6, A, 91.4, 88, 1.0)
	# The first deck: props under wet concrete, sheets, a mixer.
	for x: float in [-81.0, -78.0]:
		for z: float in [66.0, 69.0, 72.0]:
			post(x, B, z, 3.1, 0.12, "red")
	_shuttering(-100, B, 74.6, 4.6, 0)
	_shuttering(-90, B, 81.4, 4.4, 94)
	_pallet(-102.6, B, 88.0, 0)
	_pallet(-107.8, B, 78.6, 85, 1.0)
	crates(-70.4, B, 64.6, 0)
	crates(-88.0, B, 68.2, 60)
	_planks(-69.4, B, 85.0, 88, 1.1)
	vehicle("pickup", Vector3(-79, B, 79.6), 100, "orange")
	for p: Array in [[-92.0, -86.6, 72.4], [-74.8, -70.4, 76.0], [-100.0, -95.6, 85.4], [-84.0, -79.6, 85.5]]:
		fill(p[0], p[1], B, B + 1.1, p[2] - 0.15, p[2] + 0.15, "wall")
	partition_x(84.0, -111.8, -104.4, B, B + 3.2, "yellow", [door(-107.0, 2.0)])
	# The roof.
	container(-104, C, 64.4, 84, "sky")
	for p: Array in [[-90.0, -85.0, 68.0], [-81.0, -76.4, 73.4], [-104.4, -99.6, 73.0], [-108.6, -104.0, 80.0], [-76.0, -70.6, 88.6]]:
		fill(p[0], p[1], C, C + 1.1, p[2] - 0.15, p[2] + 0.15, "wall")
	_bars(-86, C, 74.0, 6, 0.7)
	_bars(-98.4, C, 80.6, 92, 0.9)
	_planks(-74.6, C, 62.6, 10, 1.2)
	_shuttering(-71.4, C, 73.6, 4.4, 90)
	_shuttering(-108.0, C, 86.0, 4.4, 84)
	machine(-92, C, 63.0, 2.4, 1.7, 1.4, 0, "green")
	crates(-79.0, C, 80.6, 30)
	drums(-98.0, C, 90.8, 0, ["navy", "navy", "red"])
	strip_light(-90, B - 0.3, 76, true, 24.0, 1.3, 1.4)
	strip_light(-104, B - 0.3, 76)
	strip_light(-80, B - 0.3, 88)
	strip_light(-71, B - 0.3, 66, false)
	strip_light(-92, C - 0.3, 73, true, 16.0, 0.2, 1.1)


# ------------------------------------------------------------------ the pavilion

## Where the flats are sold: glass on a black frame, with a gallery.
func _pavilion() -> void:
	const X0 := -48.0
	const X1 := -24.0
	const Z0 := 70.0
	const Z1 := 90.0
	const Y := 0.15
	const UP := 3.9
	const ROOF := 7.4
	slab(X0, X1, Z0, Z1, Y, "tiles", 0.5)
	tint = GlassPane.GREY
	hollow(SHED, func() -> void:
		storey(X0, X1, Z0, Z1, Y, UP - 0.25 - Y, "black", {
			"s": [win(-45.4, 4.4, 3.3, 0.2), door(-41.6, 2.4, 2.6), win(-37.8, 4.4, 3.3, 0.2), win(-33.1, 4.4, 3.3, 0.2), win(-27.6, 6.0, 3.3, 0.2)],
			"n": [win(-45.4, 4.4, 3.3, 0.2), win(-40.7, 4.4, 3.3, 0.2), door(-36.6, 3.0, 2.6), win(-32.4, 4.4, 3.3, 0.2), win(-27.3, 5.2, 3.3, 0.2)],
			"w": [win(74.0, 4.0, 3.3, 0.2), door(78.4, 2.0, 2.6), win(83.0, 6.2, 3.3, 0.2), win(88.0, 3.2, 3.3, 0.2)],
			"e": [win(74.6, 8.2, 3.3, 0.2), win(81.0, 4.0, 3.3, 0.2), door(85.2, 2.4, 2.6), win(88.2, 2.6, 3.3, 0.2)]}, 0.2)
		storey(X0, X1, Z0, Z1, UP - 0.25, ROOF - UP + 0.25, "black", {
			"s": row(-45.4, -26.6, 5, win(0, 4.4, 3.4, 0.45)),
			"n": row(-45.4, -26.6, 5, win(0, 4.4, 3.4, 0.45)),
			"w": row(72.7, 87.3, 4, win(0, 4.4, 3.4, 0.45)),
			"e": row(72.7, 87.3, 4, win(0, 4.4, 3.4, 0.45))}, 0.2)
		lid(X0, X1, Z0, Z1, ROOF, "dark", 0.25, 1.2)
		# The gallery on two sides of the hall.
		slab(X0 + 0.2, X1 - 0.2, Z0 + 0.2, Z1 - 0.2, UP, "dark", 0.25, [[-38.0, X1 - 0.2, 77.0, Z1 - 0.2]]))
	tint = GlassPane.CLEAR
	rail_x(77.0 - 0.06, -38.0, X1 - 0.2, UP, "steel")
	rail_z(-38.0 - 0.06, 77.0, Z1 - 0.2, UP, "steel", [[83.0, 2.0]])
	flight(Vector3(-32.0, Y, 83.0), Vector3(-38.0, UP, 83.0), 1.8, "steel", "steel")
	for p: Vector2 in [Vector2(-38.4, 78), Vector2(-38.4, 88), Vector2(-31, 76.4), Vector2(-25, 76.4)]:
		post(p.x, Y, p.y, UP - 0.25 - Y, 0.24, "black")
	# The tower as it is going to be, on a table, and a desk to sign at.
	counter(-29.0, Y, 80.0, 2.6, 0, "wood", 0.95, 2.0)
	for i in 4:
		detail(at(-29.0, Y + 1.08 + i * 0.28, 80.0), Vector3(1.0, 0.06, 0.8), "pale")
		detail(at(-29.0, Y + 1.22 + i * 0.28, 80.0), Vector3(0.9, 0.22, 0.7), "sky")
	counter(-41.6, Y, 85.6, 4.0, 90, "wood", 1.05)
	bench(-27.0, Y, 88.4, 180, 2.4)
	bench(-45.6, Y, 79.0, 90, 2.0)
	planter(-30.6, Y, 72.4, 4.0)
	partition_x(76.2, -47.8, -40.4, Y, UP - 0.25, "orange", [door(-42.4)])
	table(-45.0, Y, 73.0, 2.4)
	table(-44.6, UP, 86.0, 2.6, 90)
	counter(-29.6, UP, 71.6, 4.0, 0, "wood")
	lockers(-45.0, UP, 71.0, 3.0, 0, "red", 1.9)
	bench(-41.4, UP, 78.4, 90, 2.2)
	strip_light(-31, ROOF, 82, true, 15.0, 0.5, 1.4)
	strip_light(-43, UP - 0.25, 81, false, 10.0, 0.4, 1.0)
	# In front of it, towards the street.
	for x in [-46.0, -40.0, -28.0, -22.0]:
		planter(x, 0, 96.0, 3.4)
	for x in [-43.0, -25.0]:
		tree(x, 0, 99.6, 6.4, 4.0, x * 7.0)
	bench(-34, 0, 100.6, 180)
	sign_post(-50.4, 0, 98.6, 0, "orange", 2.0, 1.2)


# ------------------------------------------------------------------ between pit and street

func _north_yard() -> void:
	# Deliveries for the crane.
	vehicle("lorry", Vector3(-27.6, 0, 47.0), 84.0, "sky")
	_girders(-26, 0, 41.4, 4, 3)
	_girders(-35.4, 0, 43.0, 88)
	_planks(-37.6, 0, 51.4, 3, 1.3)
	container(-43.0, 0, 40.4, 88, "red")
	container(-42.0, 2.6, 40.6, 84, "navy")
	container(-50.8, 0, 47.0, 4, "green", true)
	crates(-20.4, 0, 40.0, 10)
	crates(-56.6, 0, 38.4, 80)
	_mixer(-62.4, 0, 30.4, 172, "yellow")
	vehicle("forklift", Vector3(-31.6, 0, 54.6), 60.0, "yellow")
	_pallet(-45.6, 0, 55.0, 6)
	_pallet(-44.0, 0, 55.4, -5, 0.8)
	_pallet(-45.2, 0, 56.8, 3, 1.3)
	reel(-55.4, 0, 55.6, 50, 0.9)
	reel(-53.6, 0, 57.4, 130)
	machine(-61.0, 0, 48.0, 2.8, 1.8, 1.4, 90, "green")
	skip(-30.6, 0, 62.4, 80, "yellow")
	boards(Vector3(-52, 0, 64.0), Vector3(-38, 0, 64.0), 1.2)
	boards(Vector3(-28, 0, 66.4), Vector3(-16, 0, 66.4), 1.2)
	dragon(-54.6, 0, 74.0, 10)
	dragon(-54.0, 0, 82.0, -12)
	crates(-57.0, 0, 91.0, 40)
	# Pipes waiting to go in the ground, large enough to run through.
	_ring(-14.6, 0, 58.0, 0)
	_ring(-14.6, 0, 60.5, 0)
	_ring(-11.2, 0, 59.4, 0)
	_ring(-4.6, 0, 56.6, 70)
	_ring(3.0, 0, 62.0, 90)
	_ring(0.5, 0, 62.0, 90)
	# Blocks for walls, in streets of their own.
	for p: Array in [[-18.6, 74.0, 0], [-16.8, 74.2, 4], [-18.4, 76.0, -3], [-10.0, 72.0, 90], [-10.2, 73.8, 86], [-10.0, 80.6, 88], [-11.6, 80.4, 92], [-17.6, 84.0, 2], [-4.0, 76.0, 10], [-2.2, 76.4, -6], [-3.8, 86.4, 80], [-12.0, 90.4, 5], [-10.2, 90.2, -4]]:
		_pallet(p[0], 0, p[1], p[2], 1.3 if int(absf(p[1]) * 10.0) % 3 else 0.9)
	container(-3.4, 0, 96.0, 90, "teal")
	container(-17.4, 0, 94.6, 20, "orange", true)
	_planks(-5.6, 0, 68.0, 60, 1.2)
	vehicle("pallet_truck", Vector3(-14.2, 0, 77.4), 40.0, "red")
	# A canteen: a hut with tables before it.
	slab(6, 20, 74, 82, 0.15, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(6, 20, 74, 82, 0.15, 2.9, "red", {"s": [win(9.4, 2.6), door(13.6, 2.0), win(17.4, 2.2)], "n": [door(9.0), win(15.0, 3.0)], "w": [win(78, 2.4)], "e": [door(78)]}, 0.16))
	gable(6, 20, 74, 82, 3.05, 1.5, true, "dark", "red")
	counter(16.4, 0.15, 79.6, 4.0, 0, "wood")
	table(10.4, 0.15, 77.0, 2.4)
	lockers(6.6, 0.15, 80.4, 1.8, 90, "steel", 1.9)
	table(9.0, 0, 70.4, 2.2, 15)
	table(16.0, 0, 70.0, 2.2, -10)
	strip_light(13, 3.05, 78, true, 10.0, 0.5, 1.2)
	crates(24.4, 0, 87.0, 20)
	_shuttering(26.0, 0, 73.0, 4.6, 30)
	_shuttering(22.0, 0, 62.6, 4.6, 170)
	vehicle("pickup", Vector3(12.4, 0, 89.4), 280.0, "yellow")
	container(33.4, 0, 52.0, 30, "blue")
	crates(20.6, 0, 48.0, 0)
	_digger(27.0, 0, 41.0, 300)
	_bars(8.4, 0, 44.6, 86)
	_planks(12.6, 0, 40.4, 0, 1.2)
	barrier(2.4, 0, 39.4, 90)
	barrier(38.4, 0, 38.8, 70)
	street_lamp(-22.4, 0, 60.6, 0, 5.2, false)
	street_lamp(24.6, 0, 56.4, 180)


# ------------------------------------------------------------------ the batching plant

func _plant() -> void:
	# Bays of gravel and sand between concrete walls.
	for i in 5:
		var x := -134.0 + i * 8.0
		fill(x - 0.3, x + 0.3, -0.4, 2.8, -102.0, -93.4, "concrete")
		if i < 4:
			var color: String = ["gravel", "sand", "rock", "sand"][i]
			rock(x + 4.0, -0.4, -99.4, 7.0, 2.4 + 0.3 * (i % 2), 90, color)
	fill(-134.3, -101.7, -0.4, 2.8, -102.6, -102.0, "concrete")
	# Three silos on legs, with a way through under them.
	for x: float in [-126.0, -120.0, -114.0]:
		for sx: float in [-1.4, 1.4]:
			for sz: float in [-1.4, 1.4]:
				hollow(SHED, func() -> void: fill(x + sx - 0.15, x + sx + 0.15, -0.3, 4.2, -66.0 + sz - 0.15, -66.0 + sz + 0.15, "steel"))
		overhead = true
		hollow(SHED, func() -> void: lathe(at(x, 2.8, -66), [Vector2(0.35, 0.0), Vector2(2.1, 1.5), Vector2(2.1, 8.2), Vector2(0.5, 9.1)], 12, "yellow" if x == -120.0 else "sky"))
		hollow(TIN, func() -> void: lathe(at(x, 9.4, -66), [Vector2(2.13, 0.0), Vector2(2.13, 0.3)], 12, "dark"))
		overhead = false
	_pallet(-123.0, 0, -66.4, 90, 1.0)
	_pallet(-117.0, 0, -65.0, 0)
	crates(-120.0, 0, -61.6, 0)
	# The mixer: a floor on legs, with the lorries filled below, and a cabin on it.
	const FLOOR := 5.0
	for x: float in [-111.6, -106.0, -100.4]:
		for z: float in [-83.6, -74.4]:
			fill(x - 0.25, x + 0.25, -0.3, FLOOR - 0.25, z - 0.25, z + 0.25, "red")
	hollow(SHED, func() -> void:
		slab(-112, -100, -84, -74, FLOOR, "dark", 0.25)
		storey(-106.6, -100.2, -83.8, -78.4, FLOOR, 2.7, "red", {"n": [door(-104.4), win(-101.9, 1.8, 2.1, 1.0)], "w": [door(-80.6)], "s": [win(-103.4, 3.2, 2.1, 1.0)], "e": [win(-81, 3.0, 2.1, 1.0)]}, 0.14))
	lid(-106.6, -100.2, -83.8, -78.4, FLOOR + 2.7, "steel", 0.16, 0.25)
	counter(-103.6, FLOOR, -83.0, 2.6, 0, "steel", 0.95, 0.6)
	tank(-109.6, FLOOR, -81.4, 1.3, 2.4, "yellow", 12)
	overhead = true
	hollow(TIN, func() -> void: lathe(at(-109.6, 2.9, -81.4), [Vector2(0.4, 0.0), Vector2(1.3, 1.85)], 10, "steel"))
	overhead = false
	hollow(TIN, func() -> void:
		rail_x(-83.94, -112, -106.6, FLOOR, "yellow")
		rail_x(-74.06, -112, -100, FLOOR, "yellow", [[-103.6, 2.0]])
		rail_z(-111.94, -84, -74, FLOOR, "yellow", [[-76.4, 2.2]])
		rail_z(-100.06, -78.4, -74, FLOOR, "yellow", [[-76.0, 1.0]]))
	# The belt that feeds it: from the hopper by the silos, wide enough to walk up.
	incline(Vector3(-127.4, 0, -76.4), Vector3(-112, FLOOR, -76.4), 2.0, "black", "steel", [1, -1], 0.2)
	for x: float in [-122.0, -117.0]:
		var h := (x + 127.4) / 15.4 * FLOOR
		for z in [-77.3, -75.5]:
			fill(x - 0.1, x + 0.1, -0.3, h - 0.22, z - 0.1, z + 0.1, "steel")
	flight(Vector3(-103.6, 0, -66.6), Vector3(-103.6, FLOOR, -74.0), 1.8, "steel", "yellow")
	ladder(Vector3(-99.96, 0, -76.0), FLOOR, Vector3.RIGHT, "steel")
	_mixer(-105.8, 0, -79.0, 90, "red")
	_mixer(-117.4, 0, -84.4, 78, "teal")
	# Round about.
	container(-130.6, 0, -57.0, 84, "green")
	container(-101.0, 0, -58.8, 96, "navy")
	machine(-131.0, 0, -71.4, 2.6, 2.0, 1.6, 90, "teal")
	lying_tank(-134.4, 0, -82.0, 1.1, 4.6, 0, "sky")
	_digger(-119.4, 0, -91.4, 190)
	drums(-108.0, 0, -89.4, 0, ["navy", "yellow", "navy"])
	crates(-99.6, 0, -90.4, 30)
	barrier(-111.4, 0, -57.0, 80)
	barrier(-95.4, 0, -69.6, 10)
	dragon(-93.6, 0, -84.4, 20)
	dragon(-93.0, 0, -76.4, -30)
	_planks(-96.6, 0, -98.4, 0, 1.2)
	hollow(SHED, func() -> void:
		storey(-92, -84, -102, -94, 0, 2.9, "navy", {"n": [door(-90.0), win(-86.4)], "e": [door(-98)], "w": [win(-98, 2.4)], "s": []}, 0.16))
	lid(-92, -84, -102, -94, 2.9, "dark", 0.16, 0.2)
	lockers(-88, 0, -101.4, 4.0, 0, "yellow", 2.0)
	counter(-91.0, 0, -95.6, 1.6, 90, "wood")
	street_lamp(-128.4, 0, -88.8, 0, 5.2, false)
	street_lamp(-96.6, 0, -73.0, 90)


# ------------------------------------------------------------------ the second dig

func _dig() -> void:
	var y := DIG
	var i := 0
	for x: float in [-71.0, -64.0, -57.0, -50.6]:
		for z: float in [-93.0, -86.0, -76.0, -68.0]:
			i += 1
			if i in [4, 7, 14]:
				continue
			_footing(x, y, z, 1.1 if i % 3 else 0.9)
	# A wall that is being cast, boards still on one side of it, and one that is done.
	fill(-68.6, -61.0, y - 0.3, y + 2.3, -81.6, -81.1, "concrete")
	_shuttering(-64.8, y, -80.9, 7.2, 180, 2.5)
	fill(-54.2, -53.7, y - 0.3, y + 2.3, -91.0, -83.0, "concrete")
	fill(-53.7, -49.0, y - 0.3, y + 2.3, -83.5, -83.0, "concrete")
	_shuttering(-60.4, y, -90.6, 4.4, 90)
	_digger(-70.6, y, -72.0, 330)
	_bars(-55.4, y, -72.4, 4, 0.6)
	_planks(-68.4, y, -89.8, 2, 1.1)
	_pallet(-52.0, y, -64.4, 20)
	crates(-73.4, y, -63.6, 0)
	drums(-59.0, y, -96.2, 0, ["red", "navy"])
	# A stair out to the heaps.
	flight(Vector3(-47.2, y, -92.6), Vector3(-47.2, 0.05, -88.2), 1.7, "steel", "yellow")
	fill(-48.2, -45.6, -0.15, 0.05, -88.2, -86.0, "steel")
	rail_z(-48.14, -88.2, -86.0, 0.05, "yellow")
	rail_x(-86.06, -48.2, -46.2, 0.05, "yellow")
	# Boards round it, but not on the side of the heaps.
	boards(Vector3(-76.4, 0, -97.8), Vector3(-76.4, 0, -84.6))
	boards(Vector3(-76.4, 0, -77.4), Vector3(-76.4, 0, -59.6))
	boards(Vector3(-76.4, 0, -59.5), Vector3(-64.6, 0, -59.5))
	boards(Vector3(-57.4, 0, -59.5), Vector3(-45.6, 0, -59.5))
	boards(Vector3(-76.4, 0, -98.5), Vector3(-45.6, 0, -98.5))
	boards(Vector3(-45.5, 0, -84.8), Vector3(-45.5, 0, -60))
	# On and round the heaps.
	_digger(-29.6, ground(-29.6, -89.4) - 0.1, -89.4, 120)
	vehicle("truck", Vector3(-31.6, 0, -69.6), 215.0, "yellow")
	crates(-40.4, 0, -76.6, 20)
	crates(-22.0, 0, -100.0, 0)
	container(-41.2, 0, -99.2, 60, "teal")
	dragon(-37.8, 0, -65.0, 30)
	dragon(-13.0, 0, -62.4, 10)
	barrier(-22.6, 0, -58.8, 95)
	rock(-6.6, -0.2, -82.4, 3.4, 1.5, 20, "clay")
	rock(-41.8, -0.2, -88.6, 3.2, 1.5, 70, "clay")
	_planks(-47.6, 0, -53.0, 30, 1.2)
	street_lamp(-42.4, 0, -57.0, 200)


# ------------------------------------------------------------------ the far corners

func _corners() -> void:
	# North-west: the steel yard.
	_girders(-128, 0, 52.0, 2, 3)
	_girders(-128.4, 0, 57.6, -3, 2)
	_girders(-128, 0, 68.0, 90, 3)
	_girders(-134, 0, 74.4, 4, 2)
	_bars(-122.0, 0, 62.4, 88, 1.1)
	container(-141.6, 0, 48.4, 6, "yellow")
	container(-145.4, 0, 48.8, 0, "red")
	container(-143.4, 2.6, 48.6, 4, "teal")
	container(-146.6, 0, 62.0, 80, "blue", true)
	rack(-141.0, 0, 84.0, 8.0, 0, 3.2, 1.2, "yellow", 2)
	_planks(-141.0, 0, 90.4, 2, 1.7, 5.0)
	vehicle("lorry", Vector3(-124.4, 0, 88.6), 178.0, "red")
	vehicle("forklift", Vector3(-134.6, 0, 62.4), 120.0, "orange")
	vehicle("pickup", Vector3(-118.4, 0, 73.6), 5.0, "teal")
	crates(-150.6, 0, 74.0, 90)
	crates(-153.4, 0, 90.0, 20)
	_planks(-150.6, 0, 97.4, 4, 1.4)
	_planks(-131.0, 0, 98.6, 0, 1.2)
	_shuttering(-152.0, 0, 41.6, 4.6, 40)
	reel(-134.0, 0, 42.4, 20, 0.9)
	_pallet(-117.4, 0, 99.0, 12)
	_ring(-152.6, 0, 58.0, 90)
	street_lamp(-136.4, 0, 80.0, 180, 5.2, false)
	# South-west: where the lorries wait, beside a shed for timber.
	hollow(SHED, func() -> void:
		storey(-158, -146, -74, -54, 0, 4.2, "olive", {"e": [[-69, 3.6, 3.2], win(-63.6, 3.0), [-58.4, 3.0, 2.8]], "n": [win(-152, 3.0)], "s": [door(-150.0, 2.0)], "w": []}, 0.16))
	gable(-158, -146, -74, -54, 4.2, 2.0, false, "steel", "olive")
	_planks(-155.4, 0, -58.0, 90, 1.5)
	_planks(-155.4, 0, -63.2, 90, 1.0)
	_planks(-155.6, 0, -69.4, 90, 1.7)
	counter(-150.4, 0, -63.0, 3.4, 90, "wood")
	logs(-152.4, 0, -44.0, 90)
	vehicle("lorry", Vector3(-141.4, 0, -86.4), 2.0, "sky")
	vehicle("truck", Vector3(-153.0, 0, -84.0), 4.0, "navy")
	container(-140.8, 0, -46.6, 84, "red")
	crates(-141.0, 0, -64.6, 80)
	crates(-151.0, 0, -98.4, 0)
	barrier(-139.0, 0, -73.4, 10)
	barrier(-143.6, 0, -97.4, 80)
	dragon(-136.6, 0, -51.4, 0)
	_pallet(-124.4, 0, -49.6, 30)
	_bars(-123.4, 0, -44.0, 10)
	strip_light(-152, 4.2, -64, false, 13.0, 0.5, 1.2)
	# Between the plant and the rebar yard.
	_ring(-88.6, 0, -53.0, 0)
	_ring(-88.4, 0, -55.6, 6)
	crates(-82.6, 0, -70.4, 0)
	_planks(-83.8, 0, -90.4, 86, 1.0)


# ------------------------------------------------------------------ the streets

## A shop at the foot of a tall building, open to the street (-Z) and to what is next
## to it.
func _shop(x0: float, x1: float, color: String, awning: String, way_on: bool) -> void:
	const Z0 := 120.0
	const Z1 := 129.7
	const Y := 0.15
	var middle := (x0 + x1) * 0.5
	slab(x0, x1, Z0, Z1, Y, "tiles", 0.5)
	storey(x0, x1, Z0, Z1, Y, 4.0, color, {
		"s": [win(x0 + 3.4, 4.2, 2.9, 0.7), door(middle, 2.0, 2.5), win(x1 - 3.4, 4.2, 2.9, 0.7)],
		"e": [door(126.6, 1.8)] if way_on else [], "w": [door(126.6, 1.8)] if way_on else [], "n": []}, 0.3)
	overhead = true
	hollow(TIN, func() -> void:
		block(Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(middle, 3.25, 119.2)), Vector3(x1 - x0 - 0.8, 0.07, 1.7), awning))
	overhead = false
	detail(at(middle, 3.62, 119.96), Vector3((x1 - x0) * 0.6, 0.5, 0.1), awning)


func _streets() -> void:
	# Lines on the road. Its twin is the street on the other side of the site.
	for z in [-112.0, 112.0]:
		for i in 20:
			marking(Vector3(-156 + i * 8.0, 0, z), 3.4, 0.16, "line")
	for z in [-108.0, -116.0, 108.0, 116.0]:
		fill(-160, 0, -0.3, 0.12, z - 0.15, z + 0.15, "pale")
	for i in 7:
		marking(Vector3(-55.2, 0, 109.0 + i), 3.2, 0.5, "line")
		marking(Vector3(-78, 0, -109.0 - i), 3.2, 0.5, "line")
	# The hoarding, with gates for lorries.
	for gate: Array in [[104.0, [-160, -142, -132, -59, -46, -38, -30, -13, -4, 0]], [-104.0, [-160, -146, -136, -82, -74, -28, -18, 0]]]:
		var ends: Array = gate[1]
		for i in range(0, ends.size() - 1, 2):
			boards(Vector3(ends[i], 0, gate[0]), Vector3(ends[i + 1], 0, gate[0]), 2.3, ["plank", "wood"][(i / 2) % 2])

	# Shops across the north street, joined by doors, with flats above them.
	_shop(-60, -44, "pale", "red", true)
	_shop(-43.9, -28, "cement", "green", true)
	_shop(-27.9, -12, "pale", "navy", true)
	counter(-52, 0.15, 127.6, 6.0, 0, "wood")
	for x in [-56.6, -47.4]:
		table(x, 0.15, 123.4, 1.6, 90)
	rack(-40.2, 0.15, 124.4, 5.0, 90, 2.4, 0.9, "green", 2)
	counter(-32.0, 0.15, 124.4, 4.6, 90, "wood", 1.3)
	counter(-36, 0.15, 128.0, 4.0, 0, "wood")
	lockers(-20, 0.15, 129.1, 5.0, 180, "navy", 2.1)
	counter(-20, 0.15, 124.8, 5.0, 0, "wood", 1.05)
	bench(-14.0, 0.15, 123.4, 270, 2.0)
	_shop(-122, -98, "cement", "orange", true)
	counter(-114.4, 0.15, 126.0, 6.0, 0, "red", 1.05)
	for x in [-119.0, -108.0, -101.6]:
		table(x, 0.15, 123.0, 1.8, 90)
	lockers(-104.4, 0.15, 129.1, 3.0, 180, "steel", 2.0)
	for x in [-52.0, -20.0, -112.0]:
		strip_light(x, 4.15, 125, true, 11.0 if x > -60.0 else 0.0, 0.5, 1.2)

	# Between them: a yard with bins, and trees at the corner.
	skip(-93.0, 0, 127.6, 0, "green")
	skip(-90.2, 0, 127.4, 4, "yellow")
	crates(-70.6, 0, 126.8, 10)
	pallet(-73.4, 0, 122.6, 10, 1.2)
	for x in [-152.0, -140.0, -128.0]:
		tree(x, 0, 124.6, 7.0, 4.6, x * 13.0)
		planter(x + 6.0, 0, 122.0, 3.6)
	bench(-146, 0, 125.4, 180)
	hedge(-6.0, 0, 126.0, 6.0, 90)
	bench(-8.6, 0, 122.8, 270)

	# What stands in the street.
	vehicle("bus", Vector3(-88, 0, 110.4), 90.0, "red")
	shelter(-100.4, 0, 105.9, 0)
	car(-69.4, 0, 113.8, 268, "sky")
	vehicle("van", Vector3(-139.6, 0, 110.2), 88.0, "navy")
	vehicle("lorry", Vector3(-22.0, 0, 114.0), 268.0, "green")
	for x in [-146.0, -114.0, -76.0, -33.0]:
		dragon(x, 0, 106.4, x)
	for x in [-130.0, -84.0, -46.0, -10.0]:
		street_lamp(x, 0, 117.0, 180, 5.2, x == -84.0)
	for p: Vector2 in [Vector2(-120, 113.6), Vector2(-54, 110), Vector2(-8, 110.4), Vector2(-142, -113.0), Vector2(-74, -110.4), Vector2(-6, -112.6)]:
		barrier(p.x, 0, p.y, 70.0 + p.x, 3.4)
	bench(-60, 0, 118.0, 180)
	planter(-96.0, 0, 118.4, 3.0)

	# Across the south street: a paved square with trees, stalls and a fountain.
	for i in 12:
		var turn := TAU * i / 12.0
		block(Transform3D(Basis(Vector3.UP, turn), Vector3(-104, 0.35, -123.4) + Vector3(sin(turn), 0, cos(turn)) * 3.6), Vector3(2.0, 0.9, 0.4), "pale")
	lathe(at(-104, 0, -123.4), [Vector2(3.5, -0.2), Vector2(3.5, 0.5)], 12, "water")
	lathe(at(-104, 0, -123.4), [Vector2(0.9, 0.4), Vector2(0.6, 1.2), Vector2(1.3, 1.7), Vector2(1.3, 1.9)], 10, "pale")
	for p: Vector2 in [Vector2(-118, -120), Vector2(-118, -127), Vector2(-90, -120), Vector2(-90, -127), Vector2(-134, -123.6), Vector2(-76, -124)]:
		tree(p.x, 0, p.y, 6.6, 4.4, p.x * 9.0 + p.y)
	for p: Vector2 in [Vector2(-112, -118.6), Vector2(-96, -118.6), Vector2(-126, -121), Vector2(-83, -121.4)]:
		planter(p.x, 0, p.y, 3.8, 0 if p.y > -120.0 else 90)
	stall(-142, 0, -123, 0, "red")
	stall(-148.4, 0, -122.4, 0, "yellow")
	stall(-68.6, 0, -122.6, 0, "green")
	for x in [-109.4, -98.6]:
		bench(x, 0, -123.4, 90 if x > -104.0 else -90)
	crates(-153.0, 0, -126.4, 0)
	# A little park beside it.
	for p: Vector2 in [Vector2(-58, -126), Vector2(-50, -122), Vector2(-41, -127), Vector2(-31, -123.4), Vector2(-20, -127), Vector2(-10, -122.6)]:
		tree(p.x, 0, p.y, 7.4, 5.0, p.x * 17.0)
	hedge(-54, 0, -119.4, 6.0)
	hedge(-38, 0, -119.4, 6.0)
	hedge(-22, 0, -119.4, 5.0)
	hedge(-46, 0, -127, 5.0, 90)
	rock(-15.0, -0.1, -121.6, 2.6, 1.3, 20)
	rock(-35.6, -0.1, -127.0, 3.0, 1.6, 70)
	bench(-46.4, 0, -121, 0)
	bench(-26.4, 0, -122, 0)
	bush(-28.6, 0, -128.0, 1.8)
	bush(-62.4, 0, -122.4, 1.8)
	# And what is parked along that street.
	vehicle("bus", Vector3(-52, 0, -110.2), 270.0, "yellow")
	shelter(-40.0, 0, -117.6, 0)
	car(-116, 0, -113.8, 268, "red")
	vehicle("van", Vector3(-94.0, 0, -110.2), 90.0, "orange")
	vehicle("truck", Vector3(-22.4, 0, -110.4), 86.0, "olive")
	for x in [-104.0, -60.0, -34.0, -12.6]:
		dragon(x, 0, -106.2, x)
	for x in [-124.0, -86.0, -30.0]:
		street_lamp(x, 0, -117.0, 0, 5.2, x != -124.0)
	# Where the streets leave the map they are closed.
	for z in [-112.0, 112.0]:
		for i in 3:
			barrier(-159.2, 0, z - 3.0 + i * 3.0, 0)


# ------------------------------------------------------------------ the city round it

## A building one only sees, with fewer pieces to it than PropMap's: bands of shutters
## and ribs in front of them, on the sides that face the site.
func _flats(x0: float, x1: float, z0: float, z1: float, y: float, high: float, color: String, sides: String) -> void:
	const FLOOR := 5.2
	overhead = true
	fill(x0, x1, y, y + high, z0, z1, color)
	overhead = false
	for side in sides:
		var along_x := side == "s" or side == "n"
		var out := -1.0 if side == "s" else 1.0
		var wide := (x1 - x0 if along_x else z1 - z0) - 2.0
		var here := at((x0 + x1) * 0.5, y, z0 if side == "s" else z1, 0) if along_x else at(x1, y, (z0 + z1) * 0.5, 90)
		for i in range(1, int((high - 1.0) / FLOOR)):
			detail(here * at(0, (i + 0.5) * FLOOR, 0), Vector3(wide, FLOOR * 0.42, 0.1), "black")
		var ribs := maxi(roundi(wide / 7.0), 1)
		for i in range(1, ribs):
			detail(here * at((float(i) / ribs - 0.5) * wide, (high + FLOOR) * 0.5, out * 0.04), Vector3(1.8, high - FLOOR, 0.3), color)


func _skyline() -> void:
	# Behind the shops, and on top of them.
	_flats(-60, -12, 120.0, 131.0, 4.15, 30.0, "concrete", "s")
	_flats(-122, -98, 120.0, 131.0, 4.15, 21.0, "cement", "s")
	_flats(-97, -62, 132, 150, 0, 48.0, "concrete", "s")
	_flats(-158, -124, 132, 152, 0, 34.0, "cement", "s")
	_flats(-10, 20, 134, 152, 0, 58.0, "wall", "s")
	# Behind the bases.
	_flats(-182, -164, -36, 30, 0, 26.0, "cement", "e")
	_flats(-180, -160.3, 34, 66, 0, 38.0, "concrete", "es")
	_flats(-180, -160.3, 68, 102, 0, 28.0, "cement", "e")
	_flats(-180, -160.3, -70, -40, 0, 32.0, "cement", "e")
	_flats(-184, -160.3, -103, -72, 0, 52.0, "concrete", "en")
	_flats(-196, -176, 104, 128, 0, 40.0, "concrete", "e")
	_flats(-196, -176, -126, -106, 0, 30.0, "wall", "e")
	# Across the square.
	_flats(-156, -118, -152, -131.5, 0, 36.0, "cement", "n")
	_flats(-114, -84, -152, -131.5, 0, 62.0, "cement", "ne")
	_flats(-80, -62, -150, -131.5, 0, 24.0, "concrete", "n")


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-100.6, 3.1, 34)) # the bridge between the offices
	hotspot(Vector3(-66, PIT, 14.6)) # the tunnel
	hotspot(Vector3(-94, 0.1, -34.4))
	hotspot(Vector3(-57, 0, -14))
	hotspot(Vector3(-34, PIT, -18))
	hotspot(Vector3(-13, FLOORS[0], -2.4))
	hotspot(Vector3(-15.6, 0, 3.6))
	hotspot(Vector3(-11.6, FLOORS[2], 2.4))
	hotspot(Vector3(-17.0, FLOORS[3], -1.0))
	hotspot(Vector3(-8.0, FLOORS[4], 2.6))
	hotspot(Vector3(-12, TOP, 15.4))
	hotspot(Vector3(-12, TOP, 36)) # out on the jib
	hotspot(Vector3(-90, 0.1, 76))
	hotspot(Vector3(-86, 3.5, 72))
	hotspot(Vector3(-84, 7.0, 70))
	hotspot(Vector3(-34, 0.15, 86.4))
	hotspot(Vector3(-43, 3.9, 82))
	hotspot(Vector3(-52, 0.15, 124))
	hotspot(Vector3(-109, 5.0, -76))
	hotspot(Vector3(-60, DIG, -84))
	hotspot(Vector3(-24, ground(-24, -80), -80))
	hotspot(Vector3(-100, 0, -114))
	hotspot(Vector3(-128, 0, 63))
	hotspot(Vector3(-151, 0, -60))

	point_spot(Vector3(-70, 0.1, 82.6))
	point_spot(Vector3(-60.6, DIG, -72.4))
	point_spot(Vector3(-35.4, 0.15, 86.6))
	point_spot(Vector3(-15.6, 0, 3.6))
	point_spot(Vector3(-15.6, FLOORS[0], -3.4))
	point_spot(Vector3(-35.0, PIT, -8))
	point_spot(Vector3(-36, 0, 113))
	point_spot(Vector3(-7.4, 0, 65))
	hill_spot(Vector3(-13, 0, 2.4))
	hill_spot(Vector3(-13, FLOORS[0], -3.0))
	hill_spot(Vector3(0, 0, 70))
