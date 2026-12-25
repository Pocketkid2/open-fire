extends PropMap
## Crossdock: a goods terminal where rail meets road, in the last light of the day.
##
## 320 x 256 m, a mirror image of itself in the plane x = 0. The west half is
## described here; what is orange, red and yellow in it is blue, navy and teal in
## the east. Orange comes in at the west end, Blue at the east end. North (+Z) are
## the railways, south (-Z) the roads:
##
##   middle      the crossdock: a platform 100 m long under a high roof, with wagons
##               along its north side, lorries along its south side and a control
##               room on stilts over the middle of it
##   under it    the pump cellar, between two subways that run from the container
##               yard to the far side of the railway
##   north       the railway yard: five tracks full of wagons, with gaps, open doors
##               and a footbridge; beyond it the engine shed with its pits
##   south       the container yard: a maze two and three high under four cranes,
##               and at the end of it the customs hall
##   north-west  the scrap yard and the fuel tanks
##   west        the sorting hall, between Orange's base and the crossdock
##   south-west  the lorry park with the drivers' diner and a lorry wash
##
## One way goes from the south to the north five metres up: over the roof of the
## customs hall's lobby on to the containers, along the top of them, through the
## control room and over the tracks to the galleries of the engine shed.
##
## Heights: the ground 0, the platform 1.2, everything upstairs 5.2, below -3.6.

const DOCK := 1.2
const HIGH := 5.2
const CELLAR := -3.6
const FLOOR := 0.15 ## indoors
const PIT := -1.75
const BOX := 2.6 ## height of a container

## The middle of each track of the yard, and of the two into the engine shed.
const TRACKS := [36.0, 42.0, 48.0, 54.0, 60.0]
const DOCK_TRACK := 18.9
const SHED_TRACKS := [90.0, 101.0]
## Where the west subway is.
const SUBWAY := -36.0
## The room a team starts in: x0, x1, z0, z1. It has a floor, so there is no ground there.
const BASE := [-160.0, -144.0, -30.0, 30.0]


func build() -> void:
	display_name = "Crossdock"
	twin = MIRRORED
	twin_colors = {"orange": "blue", "red": "navy", "yellow": "teal"}
	# Yellow that is the same at both ends.
	paint("safety", Color(0.72, 0.42, 0.015), Surface.METAL)
	paint("engine", Color(0.05, 0.33, 0.17), Surface.METAL)
	paint("ballast", Color(0.3, 0.27, 0.24), Surface.GROUND)
	paint("yard", Color(0.25, 0.245, 0.24), Surface.GROUND)
	paint("road", Color(0.2, 0.198, 0.195), Surface.GROUND)
	edges(-160, 160, -128, 128, -12.0)
	_ground()
	_base()
	_sorting()
	_dock()
	_control()
	_high_way()
	_below()
	_railway()
	_shed()
	_signal_box()
	_scrap()
	_fuel()
	_containers()
	_customs()
	_lorry_park()
	_diner()
	_outside()
	_places()

	# Late in the afternoon, the sun low over the container yard.
	mood = DayLight.new()
	mood.own_hour = 17.0
	mood.sun_angles = Vector3(-27.0, 152.0, 0.0)
	mood.sun_color = Color(1.0, 0.82, 0.58)
	mood.sun_energy = 0.95
	mood.sky_top = Color(0.22, 0.38, 0.68)
	mood.sky_horizon = Color(1.0, 0.76, 0.52)
	mood.ground_bottom = Color(0.42, 0.36, 0.32)
	mood.ambient_color = Color(0.86, 0.82, 0.9)
	mood.ambient_energy = 1.05
	mood.ambient_sky = 0.35
	mood.fog_color = Color(0.96, 0.78, 0.6)
	mood.fog_density = 0.0009
	mood.shadow_distance = 78.0
	mood.shadow_layers = 2
	mood.shadow_bias = 0.09
	mood.shadow_normal_bias = 1.8


## Sleepers, wheels and the like are not drawn where they would be a few dots. One
## looks a long way across this map.
const SMALL := 120.0

func finish_drawing() -> void:
	super()
	if merged:
		for piece in get_children():
			if piece is MeshInstance3D and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				piece.visibility_range_end = SMALL
				piece.visibility_range_end_margin = 8.0


# ------------------------------------------------------------------ the ground

func _color(p: Vector3, _up: Vector3) -> String:
	var x := p.x
	var z := p.z
	if z > 120.0 or z < -124.0:
		return "grass"
	if z > 32.0 and z < 64.0 or z > 84.0 and z < 108.0 and x > -108.0 and x < -32.0:
		return "ballast"
	if x < -100.0 and z > 80.0:
		return "dirt"
	if x < -56.0 and z > 108.0:
		return "gravel"
	if x < -144.0 and z < -32.0 and z > -36.0 or x < -156.0:
		return "grass"
	if z < -36.0 and z > -96.0 and x > -68.0:
		return "yard"
	if z < -92.0 and x > -44.0:
		return "paving"
	return "road"


func _ground() -> void:
	var holes := [
		BASE,
		[SUBWAY - 1.5, SUBWAY + 1.5, 67.2, 72.2],
		[SUBWAY - 1.5, SUBWAY + 1.5, -29.2, -24.2],
		[-45.2, -40.2, 26.8, 29.2],
		[-19.4, -12.9, 8.6, 11.0],
	]
	for z: float in SHED_TRACKS:
		holes.append([-26.2, -5.8, z - 1.1, z + 1.1])
	terrain(-161, 161, -129, 129, 4.0, func(_x: float, _z: float) -> float: return 0.0, _color, [], holes)

	# Lines on the roads.
	for z in [-33.4, 71.4]:
		for i in 14:
			marking(Vector3(-62.0 - i * 7.0, 0.0, z), 3.0, 0.16, "line")
	for i in 10:
		marking(Vector3(-71.0, 0.0, -42.0 - i * 8.0), 0.16, 3.4, "line")
	for z in [-30.4, 30.6]:
		marking(Vector3(-58.0, 0.0, z), 34.0, 0.14, "line_yellow")


# ------------------------------------------------------------------ many small parts in one

## Parts that are only there to be seen, as one mesh that is used again wherever
## `name` turns up: [place, size, faces left out] of each box, and [place, radius]
## of each disc, which looks along its Z. There are thousands of them on this map, sleepers and wheels
## mostly, and nothing has to know about them but the eye.
var _part_shapes := {}

func _parts(name: String, place: Transform3D, color: String, list: Callable) -> void:
	if not visual:
		return
	_add_parts(name, place, color, list, false)
	if _twinned(place.origin):
		_add_parts(name, _other_place(place), twin_colors.get(color, color), list, twin == MIRRORED)


func _add_parts(name: String, place: Transform3D, color: String, list: Callable, flipped: bool) -> void:
	const FLIP := Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3.BACK)
	var key := [name, flipped]
	if not _part_shapes.has(key):
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		for part: Array in list.call():
			var here: Transform3D = part[0]
			if flipped:
				here = Transform3D(FLIP * here.basis * FLIP, FLIP * here.origin)
			if part[1] is Vector3:
				var unit := _box_shape(part[2] if part.size() > 2 else 0)
				verts.append_array(here * Transform3D(Basis.from_scale(part[1]), Vector3.ZERO) * (unit[0] as PackedVector3Array))
				normals.append_array(Transform3D(here.basis, Vector3.ZERO) * (unit[1] as PackedVector3Array))
			else:
				for corners: Array in [[0, 1, 2, 3], [0, 3, 4, 5], [0, 5, 6, 7]]:
					for k: int in corners:
						var way := Vector2.from_angle(TAU * k / 8.0) * float(part[1])
						verts.append(here * Vector3(way.x, way.y, 0.0))
						normals.append(here.basis.z)
		_part_shapes[key] = [_quads(verts, normals), verts, normals]
	var shape: Array = _part_shapes[key]
	var stand := Node3D.new()
	stand.transform = place
	var mi := MeshInstance3D.new()
	mi.mesh = shape[0]
	mi.material_override = _material(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stair_shapes[mi.mesh] = [shape[1], shape[2]]
	stand.add_child(mi)
	_geometry.add_child(stand)
	_stairs_drawn.append(mi)


## A railway track along X, let into the ground, in lengths of about 20 m.
func _lay_rails(x0: float, x1: float, z: float) -> void:
	var n := roundi((x1 - x0) / 20.0)
	var long := (x1 - x0) / n
	for i in n:
		var here := at(x0 + (i + 0.5) * long, 0, z)
		_parts("rails %.2f" % long, here, "steel", func() -> Array:
			return [-0.96, 0.96].map(func(s: float) -> Array: return [at(0, 0.05, s), Vector3(long, 0.14, 0.09)]))
		_parts("sleepers %.2f" % long, here, "timber", func() -> Array:
			var many := roundi(long / 0.95)
			return range(many).map(func(k: int) -> Array: return [at((k + 0.5) * long / many - long * 0.5, 0, 0), Vector3(0.26, 0.03, 2.7), 0b110111]))


## A goods wagon, 10 m along X, like those of PropMap.wagon() but of fewer pieces:
## a "box" with its doors open, an "open" one, a "tank" or a "flat" one.
func _wagon(kind: String, x: float, z: float, color := "red") -> void:
	const LONG := 10.0
	var here := at(x, 0, z)
	hollow(SHED, func() -> void:
		block(here * at(0, 0.93, 0), Vector3(LONG, 0.34, 2.6), "dark")
		for end: float in [-1.0, 1.0]:
			block(here * at(end * 3.3, 0.44, 0), Vector3(2.3, 0.64, 1.8), "black"))
	_parts("wheels", here, "steel", func() -> Array:
		var out := []
		for end: float in [-1.0, 1.0]:
			for off: float in [-0.75, 0.75]:
				for s: float in [-0.94, 0.94]:
					out.append([at(end * 3.3 + off, 0.52, s, 0.0 if s > 0.0 else 180.0), 0.43])
		return out)
	_parts("buffers", here, "black", func() -> Array:
		var out := []
		for end: float in [-1.0, 1.0]:
			for s: float in [-0.85, 0.85]:
				out.append([at(end * 5.16, 0.95, s), Vector3(0.4, 0.34, 0.34)])
		return out)
	match kind:
		"box":
			hollow(0.004, func() -> void:
				for s: float in [-1.0, 1.0]:
					for end: float in [-1.0, 1.0]:
						block(here * at(end * 3.15, 2.4, s * 1.33), Vector3(3.7, 2.6, 0.08), color)
					block(here * at(s * 4.96, 2.4, 0), Vector3(0.08, 2.6, 2.58), color)
				overhead = true
				block(here * at(0, 3.76, 0), Vector3(LONG + 0.1, 0.12, 2.84), "dark")
				overhead = false)
			_parts("doors", here, "black", func() -> Array:
				var out := []
				for end: float in [-1.0, 1.0]:
					for s: float in [-1.36, 1.36]:
						out.append([at(end * 1.35, 2.4, s), Vector3(0.12, 2.56, 0.1)])
						out.append([at(end * 3.3, 2.4, s), Vector3(0.1, 2.2, 0.08)])
				return out)
		"open":
			hollow(0.004, func() -> void:
				for s: float in [-1.0, 1.0]:
					block(here * at(0, 1.65, s * 1.27), Vector3(LONG, 1.1, 0.07), color)
					block(here * at(s * 4.96, 1.65, 0), Vector3(0.07, 1.1, 2.47), color))
			_parts("ribs", here, "black", func() -> Array:
				var out := []
				for i in 7:
					for s: float in [-1.31, 1.31]:
						out.append([at((i / 6.0 - 0.5) * 9.86, 1.65, s), Vector3(0.12, 1.14, 0.07)])
				return out)
		"tank":
			_tank_on(here, color)


func _tank_on(here: Transform3D, color: String) -> void:
	hollow(SHED, func() -> void:
		lathe(here * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.35, 0)), [Vector2(0.8, -4.8), Vector2(1.2, -4.3), Vector2(1.2, 4.3), Vector2(0.8, 4.8)], 12, color)
		lathe(here * at(0, 3.45, 0), [Vector2(0.36, 0.0), Vector2(0.36, 0.34)], 8, "dark"))
	_parts("cradle", here, "dark", func() -> Array:
		return [-3.3, 3.3].map(func(x: float) -> Array: return [at(x, 1.3, 0), Vector3(0.3, 0.5, 1.9)]))


## A shipping container like that of KitMap, but of fewer pieces.
func _box(x: float, y: float, z: float, yaw_deg: float, color: String, open := false) -> void:
	if open:
		container(x, y, z, yaw_deg, color, true)
		return
	hollow(0.015, func() -> void: box(Vector3(x, y + 1.3, z), Vector3(2.5, 2.6, 6.0), color, yaw_deg))
	var here := at(x, y, z, yaw_deg)
	_parts("frames", here, "dark", func() -> Array:
		var out := []
		for end: float in [-1.0, 1.0]:
			for s: float in [-1.0, 1.0]:
				out.append([at(s * 1.2, 1.3, end * 2.96), Vector3(0.16, 2.64, 0.14), 0b001100])
			out.append([at(0, 1.3, end * 3.0), Vector3(0.12, 2.4, 0.06), 0b001100])
		return out)


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(BASE[0], BASE[1], BASE[2], BASE[3], 5.0,
			[door(-21, 3.0, 2.8), door(1, 3.4, 2.8), door(20, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(11, 3.0, 2.8)],
			{"wall": "cement", "inner": "concrete", "floor": "slate", "roof": "steel", "trim": "orange"})
	for z in [-26.0, -18.0, -3.0, 4.0, 18.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	crates(-150, 0, -27.6)
	crates(-150, 0, 27.8, 180.0)
	bench(-155, 0, 0, 90.0, 3.0)
	table(-151.4, 0, 3.4, 2.2, 90.0)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.0, -152.5]:
			spawn_to(x, z, -147.0, -10.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 11.0, 0.0)
	# A wall before each door, and what stands about on the apron.
	for z in [-21.0, 1.0, 20.0]:
		fill(-136.6, -136.0, -0.6, 2.6, z - 3.6, z + 3.6, "concrete")
		fill(-136.7, -135.9, 2.6, 2.75, z - 3.7, z + 3.7, "orange")
	vehicle("van", Vector3(-130, 0, -9.5), 70.0, "orange")
	vehicle("forklift", Vector3(-126.4, 0, 8.6), 230.0, "yellow")
	vehicle("lorry", Vector3(-125.4, 0, 24.5), 78.0, "red")
	_box(-127, 0, -24, 82.0, "orange", true)
	_box(-119.6, 0, 1.6, 4.0, "red")
	crates(-122.4, 0, -14.4, 25)
	pallet(-131.0, 0, 13.6, 10, 1.3)
	pallet(-129.6, 0, 14.4, -14, 0.9, "navy")
	drums(-117.6, 0, 14.6, 40, ["orange", "orange", "navy", "orange"])
	barrier(-119.4, 0, -10.6, 0, 3.4)
	barrier(-118.4, 0, 21.6, 14, 3.4)
	for z in [-14.0, 13.0]:
		street_lamp(-140.6, 0, z, 90.0)
	# Fences to either side of it.
	fence(Vector3(-143.6, 0, 32.6), Vector3(-126, 0, 32.6))
	fence(Vector3(-118, 0, 32.6), Vector3(-92, 0, 32.6))
	fence(Vector3(-84, 0, 32.6), Vector3(-62, 0, 32.6))
	fence(Vector3(-143.6, 0, -31.6), Vector3(-131, 0, -31.6))
	fence(Vector3(-122, 0, -31.6), Vector3(-104, 0, -31.6))
	lookout(-134, 9, -38, -110)


# ------------------------------------------------------------------ the sorting hall

func _sorting() -> void:
	var y := FLOOR
	slab(-114, -84, -17, 17, y, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-114, -84, -17, 17, y, 7.4, "yellow", {
			"w": [door(-9.5, 3.2, 3.0), door(10, 3.0, 3.0), win(0, 5.0, 6.6, 5.2)],
			"e": [door(-3, 3.4, 3.0), door(13, 2.4, 2.6), win(5.5, 7.0, 2.6, 1.0), win(-11, 6.0, 6.6, 5.2)],
			"n": [door(-86.6, 2.4, 2.6), win(-106, 8.0, 6.8, 5.2), win(-98.6, 4.0, 2.4, 1.0)],
			"s": [door(-106, 3.0, 3.0), win(-94, 8.0, 6.6, 5.2), win(-101.2, 4.6, 2.4, 1.0)],
		}, 0.2))
	# A band of red round it.
	for z in [-17.02, 17.02]:
		detail(at(-99, y + 4.6, z), Vector3(30.06, 0.5, 0.06), "red")
	for x in [-114.02, -83.98]:
		detail(at(x, y + 4.6, 0), Vector3(0.06, 0.5, 34.0), "red")
	gable(-114, -84, -17, 17, y + 7.4, 2.6, true, "steel", "yellow", 0.16, 0.6)
	for x in [-104.0, -94.0]:
		overhead = true
		hollow(TIN, func() -> void: fill(x - 0.12, x + 0.12, y + 6.9, y + 7.3, -16.8, 16.8, "dark"))
		overhead = false
	# An upper floor along the north side and round the corner, on posts.
	hollow(PARTITION, func() -> void:
		slab(-113.8, -96, 5.0, 16.8, y + 4.2, "steel", 0.2)
		slab(-113.8, -107, -4.0, 5.0, y + 4.2, "steel", 0.2))
	for p: Vector2 in [Vector2(-109.2, 5.2), Vector2(-96.3, 5.3), Vector2(-107.3, -3.7), Vector2(-101.6, 5.2)]:
		post(p.x, y, p.y, 4.0, 0.26, "dark")
	hollow(TIN, func() -> void:
		rail_x(5.06, -106.94, -96, y + 4.2, "safety")
		rail_z(-96.06, 5.0, 16.8, y + 4.2, "safety", [[15.6, 2.4]])
		rail_z(-107.06, -4.0, 5.0, y + 4.2, "safety")
		rail_x(-3.94, -113.8, -107.0, y + 4.2, "safety"))
	flight(Vector3(-89.8, y, 15.74), Vector3(-96.0, y + 4.2, 15.74), 2.1, "steel", "safety", [-1])
	# Offices under it, of sheet metal.
	partition_x(5.6, -113.8, -98.0, y, y + 4.0, "orange", [door(-110.6), win(-107.0, 3.0, 2.3, 1.0), door(-100.2)])
	partition_z(-98.0, 5.6, 16.8, y, y + 4.0, "orange", [win(9.6, 3.0, 2.3, 1.0), door(13.8)])
	partition_z(-104.6, 5.66, 16.8, y, y + 4.0, "orange", [door(8.2)])
	table(-109.6, y, 14.6, 2.4)
	lockers(-112.0, y, 16.3, 3.0, 180, "teal")
	rack(-102.0, y, 15.9, 4.6, 0, 2.6, 0.9, "safety", 3)
	counter(-101.6, y, 11.0, 2.6, 0, "wood")
	# Upstairs: parcels nobody came for.
	rack(-110.4, y + 4.2, 15.8, 6.0, 0, 2.2, 0.9, "safety", 2)
	crates(-100.8, y + 4.2, 14.6, 10)
	crates(-111.4, y + 4.2, 1.6, 80)
	pallet(-104.8, y + 4.2, 8.4, 0, 1.0)
	# Belts, with parcels on them.
	_belt(-111.0, -88.6, -12.4)
	_belt(-104.0, -88.6, -5.4)
	_belt(-94.4, -86.0, 2.0)
	for p: Array in [[-91.6, -8.8, 10], [-99.6, -9.0, 80], [-110.6, -7.0, 0], [-88.6, 8.6, 95]]:
		pallet(p[0], y, p[1], p[2], 1.3, "wood")
	crates(-100.6, y, 0.6, 30)
	vehicle("pallet_truck", Vector3(-91.0, y, 5.2), 40.0, "red")
	machine(-86.4, y, -15.2, 3.2, 2.0, 1.6, 0, "green")
	strip_light(-102, y + 6.9, -7, true, 19.0, 0.7, 2.6)
	strip_light(-91, y + 6.9, 6, true, 17.0, 0.6, 2.4)
	strip_light(-106, y + 4.0, 11)

	# Between it and the platform.
	_box(-72.6, 0, 7.0, 0, "yellow")
	_box(-70.0, 0, 7.4, 0, "red")
	_box(-71.4, BOX, 7.2, 3, "orange")
	_box(-75.4, 0, -9.6, 90, "red", true)
	vehicle("forklift", Vector3(-64.4, 0, -3.4), 118.0, "orange")
	vehicle("truck", Vector3(-78.4, 0, -25.4), 96.0, "olive")
	crates(-63.4, 0, 9.0, 20)
	crates(-78.0, 0, 13.6, 75)
	_box(-80.6, 0, 26.0, 92, "orange")
	_box(-64.0, 0, 21.6, 20, "red", true)
	pallet(-66.0, 0, -14.6, 0, 1.4)
	pallet(-64.4, 0, -15.2, 22, 0.8, "red")
	barrier(-79.0, 0, 1.6, 0, 4.0)
	barrier(-61.6, 0, 1.6, 0, 3.4)
	barrier(-62.0, 0, -23.0, 90, 4.0)
	drums(-57.2, 0, -14.4, 10, ["yellow", "yellow", "red", "yellow", "red"])
	reel(-76.0, 0, 19.8, 35)
	reel(-73.6, 0, 20.6, 120)
	street_lamp(-69.0, 0, -18.6, 0)


## A belt for parcels from west to east.
func _belt(x0: float, x1: float, z: float) -> void:
	var middle := (x0 + x1) * 0.5
	hollow(TIN, func() -> void: fill(x0, x1, FLOOR + 0.55, FLOOR + 0.85, z - 0.55, z + 0.55, "dark"))
	detail(at(middle, FLOOR + 0.86, z), Vector3(x1 - x0 - 0.2, 0.03, 0.86), "black")
	for i in maxi(roundi((x1 - x0) / 3.0), 2):
		hollow(TIN, func() -> void: fill(x0 + 0.3 + i * 3.0, x0 + 0.5 + i * 3.0, FLOOR, FLOOR + 0.55, z - 0.45, z + 0.45, "steel"))
	var i := 0
	var from := x0 + 1.0
	while from < x1 - 1.0:
		var tall := 0.3 + 0.34 * fposmod(from * 0.37 + z, 1.0)
		var last := from
		hollow(BOARD, func() -> void: block(at(last, FLOOR + 0.87 + tall * 0.5, z, last * 40.0), Vector3(0.7, tall, 0.56), ["wood", "plank", "wood"][i % 3]))
		from += 1.7 + fposmod(from * 1.7, 1.4)
		i += 1


# ------------------------------------------------------------------ the crossdock

func _dock() -> void:
	# The platform, with a notch for steps on the side of the railway.
	slab(-50, 0, -17, 17, DOCK, "concrete", 1.7, [[-19.4, -12.9, 8.6, 11.0], [-30.0, -27.6, 14.4, 17.0]])
	for z in [-16.6, 16.8]:
		marking(Vector3(-40.0 if z > 0.0 else -25.0, DOCK, z), 19.6 if z > 0.0 else 50.0, 0.2, "line_yellow")
	marking(Vector3(-13.8, DOCK, 16.8), 27.0, 0.2, "line_yellow")
	flight(Vector3(-28.8, 0, 17.0), Vector3(-28.8, DOCK, 14.4), 2.4, "steel", "safety", [])
	incline(Vector3(-60, 0.02, -8), Vector3(-50, DOCK, -8), 5.0, "cement", "safety", [1, -1], 0.4)
	fill(-57.4, -50, -0.3, 0.1, -10.5, -5.5, "cement")
	flight(Vector3(-52.6, 0, 9), Vector3(-50, DOCK, 9), 2.6, "steel", "safety")
	for x in [-37.5, -12.0]:
		flight(Vector3(x, 0, -19.6), Vector3(x, DOCK, -17), 2.4, "steel", "safety")

	# Along the road there is a wall of sheet metal with doors to back up to.
	var ways := [door(-46, 5.0, 3.1), door(-37.5, 4.0, 3.1), door(-20.5, 5.0, 3.1), door(-12, 4.0, 3.1), door(-3.5, 5.0, 3.1)]
	hollow(SHED, func() -> void:
		wall_x(-16.9, -50, 0, DOCK, 4.9, "red", ways + [gap(-29, 5.0, 3.1, 1.0)], 0.18, "dark")
		wall_x(-16.9, -31.5, -26.5, DOCK + 1.0, DOCK + 1.7, "steel", [], 0.1))
	for x in [-46.0, -29.0, -20.5, -3.5]:
		for s in [-1.7, 1.7]:
			detail(at(x + s, DOCK - 0.45, -17.08), Vector3(0.4, 0.7, 0.16), "black")
	# Curtain walls that keep a fire in its own third of the building.
	partition_z(-24.6, -16.8, 17.0, DOCK, 5.6, "orange", [door(-10.6, 3.4, 3.2), door(0.6, 4.0, 3.2), door(12.0, 3.4, 3.2)])

	# The roof, on steel, with glass in it.
	hollow(PARTITION, func() -> void:
		for x in [-48.6, -36.6, -24.6, -12.0]:
			for z in [-14.8, 15.0]:
				if x == -24.6:
					continue
				fill(x - 0.2, x + 0.2, DOCK, 8.7, z - 0.2, z + 0.2, "steel")
		for z in [-14.8, 15.0]:
			fill(-24.95, -24.68, DOCK, 8.7, z - 0.2, z + 0.2, "steel"))
	overhead = true
	hollow(TIN, func() -> void:
		for x in [-48.6, -36.6, -24.6, -12.0]:
			fill(x - 0.15, x + 0.15, 8.7, 9.3, -24.6, 21.4, "dark")
		fill(-53.6, 0, 9.3, 9.55, -15.0, -14.6, "dark")
		fill(-53.6, 0, 9.3, 9.55, 14.8, 15.2, "dark"))
	var lights_in := []
	for x in [-42.6, -30.6, -18.4, -6.2]:
		for z in [-8.5, 8.5]:
			lights_in.append([x - 4.0, x + 4.0, z - 1.6, z + 1.6])
	hollow(SHED, func() -> void: slab(-54, 0, -25, 22, 9.8, "dark", 0.25, lights_in))
	fill(-54.2, -54, 9.0, 10.0, -25, 22, "orange")
	fill(-54, 0, 9.0, 10.0, -25.2, -25, "orange")
	fill(-54, 0, 9.0, 10.0, 22, 22.2, "orange")
	overhead = false
	for h: Array in lights_in:
		for i in 2:
			pane(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(h[0] + 2.0 + i * 4.0, 9.68, (h[2] + h[3]) * 0.5)), Vector3(3.96, 3.16, 0.03))

	# Goods: racks in the west third, pallets and crates in the middle one.
	var y := DOCK
	rack(-37.6, y, -5.6, 10.4, 0, 3.4, 1.1, "orange", 3)
	rack(-37.6, y, 4.0, 10.4, 0, 3.4, 1.1, "orange", 3)
	for p: Array in [[-46.4, -11.6, 0, 1.5], [-44.6, -11.4, 8, 1.1], [-33.4, -12.0, 90, 1.5], [-41.4, 10.2, 0, 1.4], [-39.8, 10.4, -9, 0.9], [-33.0, 10.8, 20, 1.4],
			[-20.6, -11.2, 0, 1.5], [-20.4, -9.6, 5, 1.2], [-9.4, -9.6, 90, 1.5], [-7.6, -9.8, 84, 0.9], [-9.6, 13.4, 12, 1.2]]:
		pallet(p[0], y, p[1], p[2], p[3], "wood" if int(p[2]) % 2 == 0 else "plank")
	crates(-47.4, y, 2.6, 88)
	crates(-29.4, y, -1.6, 60)
	crates(-28.4, y, 7.6, 10)
	crates(-20.8, y, 5.2, 100)
	crates(-3.6, y, -12.8, 15, false)
	crates(-5.8, y, 5.4, -12, false)
	drums(-27.4, y, -8.2, 0, ["navy", "navy", "red"])
	vehicle("forklift", Vector3(-41.8, y, -0.8), 96.0, "yellow")
	vehicle("pallet_truck", Vector3(-15.4, y, -6.6), 200.0, "red")
	machine(-47.8, y, 14.6, 1.6, 2.1, 1.2, 180, "green")
	counter(-16.8, y, 5.0, 2.4, 0, "teal", 1.05)
	for x in [-36.6, -12.0]:
		strip_light(x + 3.0, 8.7, 0, true)
	light_up(Vector3(-38, 7.8, 0), 22.0, 0.4, 3.0, Color(1.0, 0.92, 0.78))
	light_up(Vector3(-15, 7.8, 1), 22.0, 0.4, 3.0, Color(1.0, 0.92, 0.78))

	# Lorries at the doors, and the next ones waiting.
	vehicle("lorry", Vector3(-46.0, 0, -23.4), 180.0, "orange")
	vehicle("lorry", Vector3(-20.5, 0, -23.4), 180.0, "red")
	vehicle("van", Vector3(-28.4, 0, -21.2), 176.0, "yellow")
	vehicle("lorry", Vector3(-4.8, 0, -23.6), 184.0, "green")
	_box(-54.8, 0, -29.6, 88, "red")
	crates(-30.4, 0, -27.8, 50)
	pallet(-10.4, 0, -25.6, 10, 1.2)
	barrier(-15.8, 0, -29.6, 90, 3.6)
	barrier(-25.0, 0, -31.0, 80, 3.6)
	_box(-62.6, 0, -33.4, 12, "yellow")
	_box(-98.0, 0, -36.4, 24, "red")
	wall_lamp(-25.0, 4.3, -17.02, 180, 17.0, 1.5)


## Where they see everything and everybody sees them.
func _control() -> void:
	var y := HIGH
	hollow(PARTITION, func() -> void:
		slab(-9, 0, -4.6, 4.6, y, "steel", 0.25)
		for x in [-8.4, -3.4]:
			for z in [-3.9, 3.9]:
				fill(x - 0.16, x + 0.16, DOCK, y - 0.25, z - 0.16, z + 0.16, "dark"))
	tint = GlassPane.GREY
	hollow(SHED, func() -> void:
		storey(-9, -1.4, -4.6, 4.6, y, 3.0, "engine", {
			"w": [door(0, 2.0), win(-3.1, 2.2, 2.5, 0.9), win(3.1, 2.2, 2.5, 0.9)],
			"e": null,
			"s": [win(-6.9, 3.2, 2.5, 0.9), win(-3.3, 3.0, 2.5, 0.9)],
			"n": [win(-6.9, 3.2, 2.5, 0.9), win(-3.3, 3.0, 2.5, 0.9)],
		}, 0.16)
		once(func() -> void:
			for z in [-4.52, 4.52]:
				wall_x(z, -1.4, 1.4, y, y + 3.0, "engine", [door(0, 2.2)], 0.16)))
	tint = GlassPane.CLEAR
	lid(-9, 0, -4.6, 4.6, y + 3.0, "dark", 0.2, 0.0)
	# Desks at the windows, with what they look at.
	for z in [-3.7, 3.7]:
		counter(-5.4, y, z, 4.6, 0, "steel", 0.9, 0.8)
		for i in 3:
			detail(at(-6.8 + i * 1.4, y + 1.1, z + signf(z) * 0.1, 0), Vector3(0.7, 0.42, 0.06), "black")
	lockers(-6.0, y, 0.0, 2.4, 90, "navy", 1.2, 0.6)
	table(-3.0, y, 0.0, 1.8, 90)
	strip_light(-4.6, y + 3.0, 0, true, 9.0, 0.5, 1.1)
	# Up to it from both ends of the platform.
	flight(Vector3(-17.4, DOCK, 0), Vector3(-10.8, y, 0), 2.2, "steel", "safety")
	hollow(PARTITION, func() -> void: fill(-10.8, -9.0, y - 0.2, y, -1.6, 1.6, "steel"))
	hollow(TIN, func() -> void:
		rail_x(-1.54, -10.8, -9.0, y, "safety")
		rail_x(1.54, -10.8, -9.0, y, "safety"))


# ------------------------------------------------------------------ five metres up

func _high_way() -> void:
	var y := HIGH
	# North, over the tracks to the engine shed.
	hollow(PARTITION, func() -> void: once(func() -> void:
		fill(-1.3, 1.3, y - 0.2, y, 4.6, 80.0, "steel")
		fill(-1.3, 1.3, y - 0.2, y, -38.15, -4.6, "steel")
		fill(-1.3, 1.3, y - 0.2, y, -98.0, -79.85, "steel")))
	var side := -1.26
	for run: Array in [[4.7, 26.9], [29.1, 44.0], [60.0, 70.9], [73.1, 79.9], [-36.0, -18.0], [-97.9, -82.0]]:
		boards(Vector3(side, y, run[0]), Vector3(side, y, run[1]), 1.05, "plank", 0.05)
	for run: Array in [[44.0, 60.0], [-18.0, -4.7]]:
		rails(Vector3(side, y, run[0]), Vector3(side, y, run[1]), "safety", "steel", 2.7)
	for z in [12.6, 24.0, 33.0, 45.0, 57.0, 66.0, 76.6, -10.0, -30.6, -92.0]:
		post(-1.0, DOCK if absf(z) < 17.0 else 0.0, z, y - 0.2 - (DOCK if absf(z) < 17.0 else 0.0), 0.28, "steel")
	for z: float in [28.0, 72.0]:
		flight(Vector3(-9.5, 0, z), Vector3(-1.3, y, z), 2.1, "steel", "safety")
	for z in [20.0, 38.0, 64.0]:
		detail(at(0, y - 0.24, z), Vector3(1.0, 0.08, 0.16), "dark")
	light_up(Vector3(-1.0, y - 0.5, 31.0), 13.0, 0.0, 1.2, Color(1.0, 0.82, 0.58), Vector3(0.2, 0.1, 0.2))


# ------------------------------------------------------------------ below

func _below() -> void:
	var y := CELLAR
	var x0 := SUBWAY - 1.5
	var x1 := SUBWAY + 1.5
	# The subway, from the container yard to the lane before the engine shed.
	fill(x0 - 0.3, x1 + 0.3, y - 0.3, y, -29.2, 72.2, "slate")
	wall_z(x0 - 0.15, -29.2, 72.2, y, -0.1, "cement", [[28.0, 2.4, 2.6]], 0.3)
	wall_z(x1 + 0.15, -29.2, 72.2, y, -0.1, "cement", [[0.0, 3.0, 2.6]], 0.3)
	overhead = true
	for part: Array in [[-24.2, -17.0], [17.0, 67.2]]:
		fill(x0, x1, -0.5, -0.1, part[0], part[1], "concrete")
	overhead = false
	flight(Vector3(SUBWAY, y, 66.0), Vector3(SUBWAY, 0, 72.2), 3.0, "steel", "steel", [])
	flight(Vector3(SUBWAY, y, -23.0), Vector3(SUBWAY, 0, -29.2), 3.0, "steel", "steel", [])
	# Walls round the ways down.
	for x: float in [x0 - 0.15, x1 + 0.15]:
		fill(x - 0.15, x + 0.15, -0.1, 1.05, 66.9, 72.2, "concrete")
		fill(x - 0.15, x + 0.15, -0.1, 1.05, -29.2, -23.9, "concrete")
	fill(x0, x1, -0.1, 1.05, 66.9, 67.2, "concrete")
	fill(x0, x1, -0.1, 1.05, -24.2, -23.9, "concrete")
	# A branch to the island between the crossdock and the yard.
	slab(-45.4, x0 - 0.3, 26.5, 29.5, y, "slate", 0.3)
	for z in [26.65, 29.35]:
		fill(-45.2, x0 - 0.3, y, -0.1, z - 0.15, z + 0.15, "cement")
		fill(-45.2, -39.9, -0.1, 1.05, z - 0.15, z + 0.15, "concrete")
	fill(-40.2, -39.9, -0.1, 1.05, 26.8, 29.2, "concrete")
	overhead = true
	fill(-40.2, x0, -0.5, -0.1, 26.8, 29.2, "concrete")
	overhead = false
	flight(Vector3(-39.0, y, 28.0), Vector3(-45.2, 0, 28.0), 2.4, "steel", "steel", [])
	# Stripes along the walls, by which one knows whose end it is.
	for run: Array in [[-23.0, -1.6], [1.6, 26.7], [29.4, 66.0]]:
		detail(at(x0 + 0.01, y + 1.5, (run[0] + run[1]) * 0.5), Vector3(0.04, 0.3, run[1] - run[0]), "orange")
		detail(at(x1 - 0.01, y + 1.5, (run[0] + run[1]) * 0.5), Vector3(0.04, 0.3, run[1] - run[0]), "orange")
	for z in [-8.0, 26.0, 56.0]:
		strip_light(SUBWAY, -0.5, z, false, 18.0, 0.9, 1.1)
	crate(SUBWAY - 1.0, y, 10.6, 0.9, 0.9, 8)
	# It is long and straight: walls from either side, one after the other, that one
	# has to go round.
	for z: float in [14.0, 40.0]:
		fill(x0, x0 + 1.25, y, -0.5, z - 0.15, z + 0.15, "cement")
		fill(x1 - 1.25, x1, y, -0.5, z + 2.6, z + 2.9, "cement")
	for run: Array in [[-16.0, 13.8], [14.2, 39.8], [40.2, 66.0]]:
		pipe(Vector3(x0 + 0.22, -0.78, run[0]), Vector3(x0 + 0.22, -0.78, run[1]), 0.12, "red", TIN)
	crate(SUBWAY + 0.95, y, 46.0, 0.95, 0.95, -6, "plank")
	machine(SUBWAY - 1.0, y, 54.4, 1.4, 1.7, 0.8, 90, "red")
	drum(SUBWAY + 1.1, y, -9.0, "red")

	# The corridor to the cellar under the platform.
	fill(x1 + 0.3, -20.3, y - 0.3, y, -1.8, 1.8, "slate")
	for z in [-1.65, 1.65]:
		fill(x1 + 0.3, -20.3, y, -0.5, z - 0.15, z + 0.15, "cement")
	strip_light(-27.6, -0.5, 0)
	crate(-27.0, y, 1.0, 0.9, 0.9, 0)
	# The cellar: pumps for the sprinklers, and all the switchgear.
	slab(-20.3, 0, -11.3, 11.3, y, "wall", 0.3)
	wall_z(-20.15, -11.3, 11.3, y, -0.5, "cement", [[0.0, 3.0, 2.6]], 0.3)
	for z in [-11.15, 11.15]:
		fill(-20.0, 0, y, -0.5, z - 0.15, z + 0.15, "cement")
	for z in [-5.6, 5.6]:
		for x in [-14.6, -5.4]:
			column(x, z, y, -0.5, 0.55, "concrete")
	partition_z(-9.8, -11.0, 11.0, y, -0.5, "red", [door(-7.6, 2.0), door(1.2, 2.4), door(8.6, 1.8)])
	lockers(-15.4, y, -10.6, 6.0, 0, "green", 2.1, 0.7)
	lockers(-17.2, y, 6.2, 3.0, 180, "green", 2.1, 0.7)
	machine(-16.2, y, -4.6, 2.6, 1.4, 1.4, 90, "teal")
	pipe(Vector3(-16.2, y + 1.4, -4.6), Vector3(-16.2, y + 2.6, -4.6), 0.16, "red")
	pipe(Vector3(-16.2, y + 2.6, -4.6), Vector3(-0.1, y + 2.6, -4.6), 0.16, "red")
	once(func() -> void: lying_tank(0, y, -8.8, 0.95, 5.0, 90, "red", 0.4))
	machine(-4.4, y, 9.6, 2.4, 1.3, 1.3, 180, "teal")
	crates(-7.2, y, -8.8, 90, false)
	crates(-1.6, y, 9.4, 12, false)
	strip_light(-14.8, -0.5, 1.6, false)
	strip_light(-8.6, -0.5, 0, true, 17.0, 0.9, 1.1)
	# Up through the platform.
	flight(Vector3(-12.2, y, 9.8), Vector3(-19.4, DOCK, 9.8), 2.4, "steel", "steel", [-1])
	fill(-19.7, -19.4, -0.5, DOCK - 0.02, 8.6, 11.0, "concrete")
	hollow(TIN, func() -> void:
		rail_x(8.54, -19.4, -12.9, DOCK, "safety")
		rail_x(11.06, -19.4, -12.9, DOCK, "safety")
		rail_z(-12.84, 8.48, 11.12, DOCK, "safety"))


# ------------------------------------------------------------------ the railway yard

func _railway() -> void:
	_lay_rails(-62, 0, DOCK_TRACK)
	for z: float in TRACKS:
		_lay_rails(-160, 0, z)
	# Along the platform, doors to doors.
	once(func() -> void: _wagon("box", 0, DOCK_TRACK, "olive"))
	_wagon("box", -21.4, DOCK_TRACK, "yellow")
	_wagon("tank", -10.7, DOCK_TRACK, "green")
	_wagon("box", -37.0, DOCK_TRACK, "red")
	_wagon("box", -47.7, DOCK_TRACK, "orange")
	_buffers(-62.6, DOCK_TRACK)
	# The yard. Between the rakes there is room to get through.
	var rakes := [
		[["box", -6.0, "olive"], ["open", -24.4, "red"], ["box", -35.1, "orange"], ["flat", -50.4, "red"], ["tank", -61.1, "dark"], ["box", -78.4, "yellow"], ["open", -110.4, "orange"], ["flat", -121.1, "green"]],
		[["tank", -12.4, "dark"], ["box", -23.1, "red"], ["flat", -41.0, "orange"], ["box", -68.6, "olive"], ["open", -79.3, "green"], ["box", -97.0, "orange"], ["tank", -127.6, "orange"], ["open", -149.0, "red"]],
		[["open", -5.6, "green"], ["flat", -16.3, "red"], ["box", -33.6, "yellow"], ["open", -62.4, "orange"], ["box", -73.1, "red"], ["tank", -91.6, "dark"], ["box", -119.0, "red"], ["box", -139.8, "olive"]],
		[["box", -10.8, "red"], ["box", -27.8, "olive"], ["open", -38.5, "yellow"], ["box", -55.6, "red"], ["flat", -66.3, "orange"], ["open", -84.0, "dark"], ["flat", -113.6, "red"], ["box", -130.4, "orange"]],
		[["flat", -8.4, "yellow"], ["tank", -19.1, "red"], ["box", -46.6, "orange"], ["box", -57.3, "olive"], ["tank", -74.6, "yellow"], ["open", -103.4, "red"], ["box", -122.6, "yellow"], ["tank", -148.2, "dark"]],
	]
	for i in rakes.size():
		for w: Array in rakes[i]:
			_wagon(w[0], w[1], TRACKS[i], w[2])
			if w[0] == "flat":
				if absf(w[1]) > 100.0 or w[2] == "yellow":
					crate(w[1] - 2.6, WAGON_FLOOR, TRACKS[i], 2.2, 1.7, 0, "wood")
					crate(w[1] + 1.4, WAGON_FLOOR, TRACKS[i], 2.0, 1.4, 4, "plank", 1.8)
				else:
					_box(w[1], WAGON_FLOOR, TRACKS[i], 90, w[2])
			elif w[0] == "open":
				hollow(0.0, func() -> void: block(at(w[1], 1.62, TRACKS[i], 90), Vector3(2.4, 0.5, 9.7), "ballast"))
	_engine(-136.0, TRACKS[4])

	# In the alleys between them, which would be long and straight otherwise.
	for p: Array in [[-29.6, 39.0], [-83.6, 39.0], [-58.0, 45.0], [-113.4, 45.0], [-18.0, 51.0], [-79.0, 51.0], [-124.8, 51.0], [-50.8, 57.0], [-98.8, 57.0]]:
		lockers(p[0], 0, p[1], 1.6, 0, "green", 1.6, 0.7)
	for p: Array in [[-44.6, 39.0, 10], [-101.0, 39.0, 80], [-31.4, 45.0, 0], [-88.4, 45.2, 20], [-64.4, 51.2, 70], [-106.8, 51.0, 5], [-33.0, 57.0, 90], [-80.0, 57.2, 15], [-114.8, 57.0, 60]]:
		pallet(p[0], 0, p[1], p[2], 1.1)
	for p: Array in [[-14.0, 45.0], [-69.6, 45.0], [-130.6, 39.0], [-41.6, 51.0], [-96.0, 51.0], [-66.8, 57.0], [-128.6, 57.0]]:
		_buffer_lamp(p[0], p[1])
	# Two gantries of signals over all of it.
	for x in [-70.8, -115.8]:
		hollow(PARTITION, func() -> void:
			for z in [33.6, 62.8]:
				fill(x - 0.16, x + 0.16, 0, 6.4, z - 0.16, z + 0.16, "dark"))
		overhead = true
		hollow(TIN, func() -> void:
			fill(x - 0.5, x + 0.5, 6.4, 6.6, 33.2, 63.2, "steel")
			fill(x - 0.5, x - 0.44, 6.6, 7.6, 33.2, 63.2, "steel"))
		overhead = false
		for z: float in TRACKS:
			detail(at(x + 0.62, 6.0, z + 0.9), Vector3(0.2, 1.2, 0.5), "black")
			detail(at(x + 0.74, 6.3, z + 0.9), Vector3(0.08, 0.2, 0.2), "lamp")

	# The island between the platform and the first track.
	vehicle("van", Vector3(-19.6, 0, 26.6), 84.0, "sky")
	vehicle("forklift", Vector3(-31.4, 0, 24.4), 20.0, "yellow")
	crates(-25.4, 0, 30.6, 5)
	crates(-12.8, 0, 31.6, 70)
	pallet(-48.6, 0, 31.6, 0, 1.3)
	_box(-54.0, 0, 25.0, 92, "orange")
	pallet(-47.0, 0, 31.8, 12, 0.8, "yellow")
	reel(-33.6, 0, 31.8, 60)
	skip(-4.8, 0, 24.2, 8, "green")
	barrier(-60.0, 0, 29.6, 20)
	street_lamp(-38.0, 0, 33.0, 180, 6.0)

	# The lane on the far side, and the level crossing in the west.
	street_lamp(-32.0, 0, 64.6, 0, 6.0)
	crates(-22.4, 0, 65.2, 20)
	skip(-13.6, 0, 66.0, 4, "green")
	crates(-45.4, 0, 76.4, 80)
	vehicle("pickup", Vector3(-28.4, 0, 75.4), 98.0, "orange")
	_box(-50.6, 0, 68.4, 6, "red", true)
	logs(-19.0, 0, 77.4, 86, 4.4)
	_box(-78.4, 0, 70.4, 84, "orange")
	_box(-88.4, 0, 74.8, 30, "green")
	vehicle("truck", Vector3(-96.4, 0, 67.6), 110.0, "red")
	crates(-105.4, 0, 73.4, 40)
	barrier(-83.0, 0, 79.4, 80)
	for x in [-158.6, -152.4]:
		sign_post(x, 0, 65.4, 180, "red")
	_crossing(-155.6)


## Planks to drive over the tracks on.
func _crossing(x: float) -> void:
	for z: float in TRACKS:
		for off in [-1.6, 0.0, 1.6]:
			detail(at(x, 0.05, z + off, 0), Vector3(5.0, 0.12, 1.1 if off == 0.0 else 0.6), "timber")


## Where a track ends.
func _buffers(x: float, z: float) -> void:
	block(at(x, 0.5, z), Vector3(1.0, 1.0, 2.6), "concrete")
	detail(at(x + 0.6, 1.0, z), Vector3(0.24, 0.3, 2.6), "red")
	detail(at(x - 0.6, 1.0, z), Vector3(0.24, 0.3, 2.6), "red")


## A lamp low on the ground between two tracks, on a block of its own.
func _buffer_lamp(x: float, z: float) -> void:
	post(x, 0, z, 6.6, 0.18, "steel")
	block(at(x, 0.45, z), Vector3(0.9, 0.9, 0.9), "concrete")
	detail(at(x, 6.5, z), Vector3(0.24, 0.14, 1.8), "steel")
	if absi(roundi(z)) == 45 or x == -128.6:
		light_up(Vector3(x, 6.3, z), 20.0, 0.0, 2.6, Color(1.0, 0.8, 0.55), Vector3(0.3, 0.1, 0.8))


## A locomotive with its cab to the west.
func _engine(x: float, z: float) -> void:
	locomotive(x, 0, z, 90, "orange")


# ------------------------------------------------------------------ the engine shed

func _shed() -> void:
	var y := FLOOR
	var pits := []
	for z: float in SHED_TRACKS:
		pits.append([-26.0, -6.0, z - 0.9, z + 0.9])
	slab(-32, 0, 80, 114, y, "cement", 0.35, pits)
	hollow(SHED, func() -> void:
		wall_z(-31.9, 80, 114, y, y + 9.0, "engine", [door(84.2, 2.2, 2.4), door(90, 4.4, 5.0), door(101, 4.4, 5.0), win(95.5, 4.4, 7.8, 5.8), win(110.0, 4.0, 7.8, 6.2)], 0.2)
		wall_x(80.1, -31.8, -1.6, y, y + 9.0, "engine", [door(-27.6, 2.6, 2.6), win(-21.0, 6.0, 7.8, 5.9), door(-14.4, 3.0, 2.8), win(-9.4, 5.4, 7.8, 5.9), win(-4.2, 4.0, 2.4, 1.0)], 0.2)
		wall_x(113.9, -31.8, 0, y, y + 9.0, "engine", [door(-22.0, 2.0, 2.4), win(-28.0, 4.0, 7.4, 6.2), win(-16.0, 4.0, 7.4, 6.2), win(-5.0, 4.0, 7.4, 6.2), win(-9.0, 3.4, 2.4, 1.2)], 0.2)
		once(func() -> void:
			wall_x(80.1, -1.6, 1.6, y, HIGH - 0.2, "engine", [], 0.2)
			wall_x(80.1, -1.6, 1.6, HIGH, y + 9.0, "engine", [door(0, 2.4, 2.5)], 0.2)))
	detail(at(-32.02, y + 5.4, 97), Vector3(0.06, 0.5, 34.0), "orange")
	detail(at(-16, y + 5.4, 79.98), Vector3(32.0, 0.5, 0.06), "orange")
	detail(at(-16, y + 5.4, 114.02), Vector3(32.0, 0.5, 0.06), "orange")
	# The roof is a sawtooth: three gables side by side.
	for z: float in [80.0, 91.33, 102.67]:
		gable(-32, 0, z, z + 11.33, y + 9.0, 1.9, true, "dark", "engine", 0.16, 0.0)
	overhead = true
	hollow(TIN, func() -> void:
		for x in [-24.0, -8.0]:
			fill(x - 0.14, x + 0.14, y + 8.5, y + 9.0, 80.2, 113.8, "steel")
		fill(-31.8, 0, y + 7.6, y + 8.1, 84.5, 84.7, "safety")
		fill(-31.8, 0, y + 7.6, y + 8.1, 106.3, 106.5, "safety"))
	overhead = false

	# The pits under the engines, with steps at both ends.
	for z: float in SHED_TRACKS:
		fill(-26.3, -5.7, PIT - 0.3, PIT, z - 1.2, z + 1.2, "slate")
		for s in [-1.0, 1.0]:
			fill(-26.3, -5.7, PIT, y - 0.35, z + s * 0.9, z + s * 1.2, "concrete")
		for x in [-26.3, -6.0]:
			fill(x, x + 0.3, PIT, y - 0.35, z - 0.9, z + 0.9, "concrete")
		stairs(Vector3(-22.9, PIT, z), Vector3(-26.0, y, z), 1.8, "steel")
		stairs(Vector3(-9.1, PIT, z), Vector3(-6.0, y, z), 1.8, "steel")
		for s in [-1.0, 1.0]:
			detail(at(-16.0, y + 0.03, z + s * 1.0), Vector3(32.0, 0.1, 0.1), "steel")
		_lay_rails(-100, -32, z)
		_buffers(-100.4, z)
	locomotive(-16.0, y, SHED_TRACKS[0], 90, "orange")
	# On the other track a wagon is in pieces.
	hollow(SHED, func() -> void:
		block(at(-16.0, y + 1.5, SHED_TRACKS[1]), Vector3(9.0, 0.34, 2.6), "dark")
		for x in [-19.4, -12.6]:
			for s in [-1.25, 1.25]:
				block(at(x, y + 0.66, SHED_TRACKS[1] + s), Vector3(0.5, 1.34, 0.4), "safety"))
	for x: float in [-18.0, -15.4]:
		for s: float in [-0.99, 0.99]:
			hollow(TIN, func() -> void: lathe(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + 10.4, y + 0.48, 96.0 + s)), [Vector2(0.46, -0.06), Vector2(0.46, 0.06)], 10, "steel"))
		detail(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + 10.4, y + 0.48, 96.0)), Vector3(0.16, 1.9, 0.16), "dark")

	# Galleries along both sides and a bridge between them.
	hollow(PARTITION, func() -> void:
		slab(-31.8, 0, 80.2, 84.4, HIGH, "steel", 0.2)
		slab(-31.8, 0, 107.0, 113.8, HIGH, "steel", 0.2)
		slab(-1.3, 0, 84.4, 107.0, HIGH, "steel", 0.2)
		fill(-22.4, -20.2, HIGH - 0.2, HIGH, 84.4, 86.62, "steel")
		fill(-14.4, -12.2, HIGH - 0.2, HIGH, 104.78, 107.0, "steel"))
	hollow(TIN, func() -> void:
		rail_x(84.34, -31.8, -1.3, HIGH, "safety", [[-21.3, 2.2]])
		rail_x(107.06, -31.8, -1.3, HIGH, "safety", [[-13.3, 2.2]])
		rail_z(-1.24, 84.4, 107.0, HIGH, "safety")
		rail_x(86.56, -22.4, -20.2, HIGH, "safety")
		rail_z(-22.34, 84.4, 86.5, HIGH, "safety")
		rail_x(104.84, -14.4, -12.2, HIGH, "safety")
		rail_z(-12.26, 104.9, 107.0, HIGH, "safety"))
	flight(Vector3(-12.0, y, 85.45), Vector3(-20.2, HIGH, 85.45), 2.1, "steel", "safety")
	flight(Vector3(-22.6, y, 105.95), Vector3(-14.4, HIGH, 105.95), 2.1, "steel", "safety", [1])
	for x in [-27.0, -9.6]:
		post(x, y, 84.2, HIGH - y - 0.2, 0.24, "dark")
	post(-1.1, y, 95.6, HIGH - y - 0.2, 0.24, "dark")
	# Workshops under the north one.
	partition_x(107.06, -31.8, 0, y, HIGH - 0.2, "yellow", [door(-29.0, 1.8), win(-25.6, 2.8, 2.4, 1.0), door(-10.4, 2.2), win(-5.2, 5.0, 2.4, 1.0)])
	partition_z(-19.0, 107.12, 113.8, y, HIGH - 0.2, "yellow", [door(110.6, 1.8)])
	counter(-26.0, y, 113.2, 5.0, 0, "wood")
	rack(-14.2, y, 113.0, 5.0, 0, 2.6, 0.9, "safety", 3)
	machine(-4.4, y, 112.9, 2.6, 1.8, 1.2, 180, "teal")
	machine(-29.6, y, 97.0, 2.0, 1.9, 1.4, 90, "green")
	lockers(-24.4, y, 81.0, 4.0, 0, "navy")
	drums(-9.4, y, 81.4, 0, ["red", "navy", "red"])
	crates(-3.8, y, 86.8, 0)
	crates(-29.6, y, 105.4, 30, false)
	table(-27.4, HIGH, 112.4, 2.4)
	lockers(-19.0, HIGH, 113.3, 4.0, 0, "green")
	crates(-7.4, HIGH, 112.4, 10)
	crates(-28.4, HIGH, 82.0, 80)
	crate(-8.6, HIGH, 81.2, 1.0, 1.0, 12)
	strip_light(-24, y + 8.5, 96, false, 19.0, 0.8, 2.8)
	strip_light(-8, y + 8.5, 96, false, 19.0, 0.8, 2.8)
	strip_light(-25.0, HIGH - 0.2, 110.4)
	strip_light(-9.0, HIGH - 0.2, 110.4)

	# In front of it, on the way to it.
	_wagon("box", -46.0, SHED_TRACKS[0], "red")
	_wagon("flat", -70.4, SHED_TRACKS[0])
	reel(-72.4, WAGON_FLOOR, SHED_TRACKS[0], 90, 0.9)
	reel(-69.4, WAGON_FLOOR, SHED_TRACKS[0], 90, 0.9)
	_wagon("tank", -86.4, SHED_TRACKS[0], "orange")
	_wagon("open", -58.2, SHED_TRACKS[1], "green")
	hollow(0.0, func() -> void: block(at(-58.2, 1.62, SHED_TRACKS[1], 90), Vector3(2.4, 0.5, 9.7), "sand"))
	_wagon("box", -79.6, SHED_TRACKS[1], "yellow")
	crates(-40.4, 0, 96.4, 40)
	crates(-64.0, 0, 95.0, 0)
	logs(-52.0, 0, 95.4, 84, 5.0)
	pallet(-38.6, 0, 106.4, 15, 1.2)
	_box(-41.6, 0, 112.6, 88, "green")
	machine(-90.4, 0, 96.2, 1.8, 1.7, 1.2, 0, "green")
	barrier(-75.4, 0, 95.6, 88, 3.4)
	street_lamp(-68.0, 0, 84.4, 0, 6.0)


# ------------------------------------------------------------------ the signal box

func _signal_box() -> void:
	var y := FLOOR
	var up := 4.2
	slab(-68, -58, 65.4, 71.4, y, "cement", 0.45)
	storey(-68, -58, 65.4, 71.4, y, up - 0.3 - y, "concrete", {
		"w": [win(68.4, 2.0)], "e": [door(69.2, 1.8)], "n": [door(-65.6, 1.8), win(-61.0, 2.4)], "s": [win(-64.6, 3.0)]}, 0.35)
	slab(-68.2, -57.8, 65.2, 71.6, up, "concrete", 0.3)
	hollow(SHED, func() -> void:
		storey(-68, -58, 65.4, 71.4, up, 2.8, "orange", {
			"w": [win(68.4, 4.0, 2.4, 0.9)],
			"e": [door(70.2, 1.8, 2.2), win(67.2, 2.4, 2.4, 0.9)],
			"s": [win(-65.4, 4.0, 2.4, 0.9), win(-60.6, 4.0, 2.4, 0.9)],
			"n": [win(-65.4, 4.0, 2.4, 0.9), win(-60.8, 3.4, 2.4, 0.9)]}, 0.16))
	gable(-68, -58, 65.4, 71.4, up + 2.8, 1.4, true, "dark", "orange", 0.16, 0.6)
	# The way up runs along its east side.
	flight(Vector3(-50.0, 0, 72.5), Vector3(-56.0, up, 72.5), 1.9, "steel", "safety")
	hollow(PARTITION, func() -> void: fill(-57.8, -56.0, up - 0.2, up, 69.2, 73.57, "steel"))
	hollow(TIN, func() -> void:
		rail_z(-56.06, 69.2, 71.45, up, "safety")
		rail_x(69.26, -57.8, -56.12, up, "safety")
		rail_x(73.51, -57.8, -56.0, up, "safety")
		rail_z(-57.74, 71.6, 73.45, up, "safety"))
	post(-56.4, 0, 69.5, up - 0.2, 0.2, "dark")
	lockers(-63.0, up, 66.0, 6.0, 0, "green", 1.05, 0.6)
	table(-60.4, up, 70.4, 1.6)
	crate(-66.6, y, 66.8, 1.0, 1.0, 6)
	lockers(-60.0, y, 66.1, 2.4, 0, "steel")
	strip_light(-63, up + 2.8, 68.4)


# ------------------------------------------------------------------ the scrap yard

func _scrap() -> void:
	# A wall of old containers, with ways in from the east and the south.
	_box(-103.0, 0, 86.4, 2, "red")
	_box(-103.2, 0, 92.6, -3, "green")
	_box(-102.8, 0, 104.4, 0, "orange")
	_box(-103.0, BOX, 104.2, 4, "olive")
	_box(-103.0, 0, 110.6, -2, "red")
	_box(-109.0, 0, 82.6, 90, "olive")
	_box(-126.4, 0, 82.4, 92, "red", true)
	_box(-132.8, 0, 82.8, 88, "orange")
	# Heaps, what they are heaps of, and cars on their way there.
	for h: Array in [[-116.0, 116.0, 13.0, 4.6], [-137.4, 113.4, 14.0, 5.4], [-127.0, 121.6, 9.0, 3.0], [-140.8, 92.4, 8.0, 3.0]]:
		_heap(h[0], h[1], h[2], h[3])
	for c: Array in [[-112.4, 91.0, 0, 3], [-112.8, 93.4, 8, 2], [-110.2, 91.6, 92, 1], [-129.6, 102.8, 20, 3], [-131.8, 101.6, 100, 2], [-122.2, 107.4, 45, 1], [-109.4, 103.6, 5, 2], [-145.2, 101.6, 0, 3], [-146.0, 99.2, 15, 1]]:
		_bales(c[0], c[1], c[2], c[3])
	for c: Array in [["car", -119.4, 97.2, 74, "red"], ["estate", -124.6, 91.4, 160, "sky"], ["van", -134.4, 95.0, 30, "yellow"], ["pickup", -115.4, 85.8, 250, "olive"], ["bus", -149.6, 115.0, 6, "red"]]:
		vehicle(c[0], Vector3(c[1], -0.1, c[2]), c[3], c[4])
	vehicle("car", Vector3(-119.2, 1.38, 97.0), 82.0, "navy")
	# The machine that eats them.
	_grab(-121.4, 101.4, 215.0)
	hollow(SHED, func() -> void:
		storey(-158, -147, 84, 95, 0, 4.4, "red", {"w": [], "e": [[89.5, 5.0, 3.6]], "s": [win(-152.4, 3.0, 2.6, 1.2)], "n": [door(-150.0, 2.0)]}, 0.18, "dark"))
	lid(-158, -147, 84, 95, 4.4, "dark", 0.18)
	machine(-154.6, 0, 88.0, 3.4, 2.4, 2.6, 90, "yellow")
	machine(-155.8, 0, 93.0, 2.0, 1.5, 1.4, 90, "green")
	strip_light(-152, 4.4, 89.5, false)
	drums(-148.6, 0, 97.4, 30, ["red", "yellow", "red", "navy", "red"])
	skip(-106.8, 0, 97.6, 80, "red")
	skip(-141.4, 0, 86.6, 10, "yellow")
	sign_post(-105.0, 0, 100.4, 90, "safety")
	street_lamp(-124.4, 0, 86.0, 0, 6.4)
	boards(Vector3(-104.4, 0, 114.4), Vector3(-104.4, 0, 122.0), 1.8)


## Scrap: a heap of dark iron with odd pieces sticking out of it.
func _heap(x: float, z: float, wide: float, high: float) -> void:
	rock(x, -0.2, z, wide, high, x * 13.0, "steel")
	rock(x + wide * 0.34, -0.2, z - wide * 0.16, wide * 0.55, high * 0.5, z * 7.0, "dark")
	rock(x - wide * 0.3, -0.2, z + wide * 0.1, wide * 0.5, high * 0.62, z * 3.0, "dark")
	for i in 14:
		var a := i * 2.4
		var r := wide * (0.12 + 0.024 * i)
		var h := high * (1.0 - 0.055 * i)
		var turn := Basis.from_euler(Vector3(a * 1.3, a, a * 0.7))
		var size := Vector3(0.5 + fposmod(a * 0.37, 1.1), 0.1 + fposmod(a * 0.23, 0.3), 0.7 + fposmod(a * 0.51, 0.9))
		detail(Transform3D(turn, Vector3(x + cos(a) * r, maxf(h * 0.86, 0.2), z + sin(a) * r * 0.75)), size, ["red", "dark", "green", "orange", "black", "sky", "steel"][i % 7])


## Cars that have been through the press.
func _bales(x: float, z: float, yaw: float, n: int) -> void:
	for i in n:
		var tall := 0.92
		hollow(0.04, func() -> void: block(at(x + 0.06 * i, tall * (i + 0.5), z - 0.05 * i, yaw + i * 7.0), Vector3(2.1, tall - 0.02, 1.3), ["red", "olive", "sky", "yellow", "dark"][posmod(roundi(x * 3.0) + i, 5)]))
		detail(at(x + 0.06 * i, tall * (i + 0.5), z - 0.05 * i, yaw + i * 7.0), Vector3(2.14, 0.14, 1.34), "dark")


## A crane on tracks with a grab, reaching forward (+Z).
func _grab(x: float, z: float, yaw: float) -> void:
	var here := at(x, 0, z, yaw)
	hollow(SHED, func() -> void:
		for s in [-1.15, 1.15]:
			block(here * at(s, 0.5, 0), Vector3(0.7, 1.0, 4.0), "black")
		block(here * at(0, 0.75, 0), Vector3(1.6, 0.7, 2.6), "dark")
		block(here * at(0.3, 1.95, -0.9), Vector3(2.2, 1.7, 2.6), "yellow")
		block(here * at(-0.85, 1.6, 1.0), Vector3(1.2, 1.0, 1.5), "yellow")
		block(here * at(-0.85, 3.25, 1.0), Vector3(1.3, 0.1, 1.6), "yellow"))
	for s in [-1.0, 1.0]:
		pane(here * at(-0.85 + s * 0.58, 2.65, 1.0, 90), Vector3(1.4, 1.06, 0.03))
		pane(here * at(-0.85, 2.65, 1.0 + s * 0.72), Vector3(1.1, 1.06, 0.03))
	overhead = true
	hollow(PARTITION, func() -> void:
		var foot := here * Vector3(0.5, 2.0, 0.6)
		var knee := here * Vector3(0.5, 6.4, 4.2)
		var hand := here * Vector3(0.5, 4.4, 8.0)
		block(between(foot, knee), Vector3(0.45, foot.distance_to(knee), 0.5), "yellow")
		block(between(knee, hand), Vector3(0.36, knee.distance_to(hand), 0.4), "yellow")
		block(here * at(0.5, 3.4, 8.0), Vector3(0.5, 1.6, 0.5), "dark")
		block(here * at(0.5, 2.3, 8.0), Vector3(1.3, 0.8, 1.3), "black"))
	overhead = false


# ------------------------------------------------------------------ the fuel tanks

func _fuel() -> void:
	for p: Array in [[-88.0, "red"], [-76.0, "yellow"], [-64.0, "red"]]:
		tank(p[0], 0, 117.6, 4.2, 6.0, p[1], 14)
		pipe(Vector3(p[0], 0.5, 113.6), Vector3(p[0], 0.5, 110.6), 0.2, "safety")
	pipe(Vector3(-92.0, 0.5, 110.6), Vector3(-56.0, 0.5, 110.6), 0.26, "safety")
	# A wall that keeps in what leaks out, with ways through it.
	wall_x(108.9, -95, -53, 0, 1.1, "concrete", [[-82.0, 3.0, 9.0], [-61.0, 3.0, 9.0]], 0.3)
	wall_z(-95.15, 108.75, 123, 0, 1.1, "concrete", [[118.0, 3.0, 9.0]], 0.3)
	for x in [-82.0, -70.0]:
		crate(x + 3.2, 0, 112.0, 1.1, 1.1, x)
	machine(-70.0, 0, 112.6, 2.4, 1.5, 1.2, 180, "green")
	hollow(SHED, func() -> void:
		storey(-52, -44, 116, 123, 0, 3.0, "olive", {"w": [door(119.5, 1.8)], "e": [win(119.5, 2.0)], "s": [door(-46.0, 1.8), win(-49.4, 1.8)], "n": []}, 0.16))
	lid(-52, -44, 116, 123, 3.0, "dark", 0.16)
	lockers(-48.0, 0, 122.2, 4.0, 180, "red")
	water_tower(-38.6, 0, 119.4, 2.2, 6.4, 3.0, "orange")
	drums(-55.6, 0, 112.0, 0, ["yellow", "yellow", "red", "yellow"])
	_box(-14.0, 0, 119.4, 84, "yellow")
	crates(-23.6, 0, 119.0, 20)
	bush(-5.0, 0, 123.4, 2.4)
	_box(-30.0, 0, 121.6, 95, "red", true)
	pallet(-7.0, 0, 117.6, 10, 1.1)


# ------------------------------------------------------------------ the container yard

## Containers on top of each other from the ground up, by their colours. One that
## starts with "*" can be walked through.
func _pile(x: float, z: float, yaw: float, colors: Array) -> void:
	for i in colors.size():
		var color: String = colors[i]
		_box(x, i * BOX, z, yaw, color.trim_prefix("*"), color.begins_with("*"))


## A steel plate from one top to another, with rails where it hangs free.
func _plate(x0: float, x1: float, z0: float, z1: float, along_x: bool, from: float, to: float) -> void:
	hollow(SHED, func() -> void: fill(x0, x1, HIGH, HIGH + 0.06, z0, z1, "steel"))
	hollow(0.004, func() -> void:
		if along_x:
			rail_x(z0 + 0.04, from, to, HIGH + 0.06, "safety", [], 0.95, 0.06)
			rail_x(z1 - 0.04, from, to, HIGH + 0.06, "safety", [], 0.95, 0.06)
		else:
			rail_z(x0 + 0.04, from, to, HIGH + 0.06, "safety", [], 0.95, 0.06)
			rail_z(x1 - 0.04, from, to, HIGH + 0.06, "safety", [], 0.95, 0.06))


func _containers() -> void:
	# The spine, two wide and two high, that the high way goes along.
	for z in [-41.15, -47.2, -53.25]:
		_pile(-1.27, z, 0, ["green", "olive"] if z != -47.2 else ["olive", "dark"])
	for z in [-64.6, -70.65, -76.7]:
		_pile(-1.27, z, 0, ["olive", "green"] if z != -70.65 else ["green", "olive"])
	once(func() -> void:
		for z in [-44.18, -50.22, -67.62, -73.68]:
			hollow(TIN, func() -> void: fill(-2.4, 2.4, HIGH, HIGH + 0.04, z - 0.4, z + 0.4, "steel"))
		_plate(-1.3, 1.3, -62.2, -55.7, false, -61.6, -56.3))
	crate(-1.7, HIGH, -46.4, 1.1, 1.1, 8)
	crate(-1.6, HIGH, -54.0, 1.2, 1.2, -10, "plank")
	crate(-1.8, HIGH, -66.0, 1.1, 1.1, 14, "plank")
	crate(-1.5, HIGH, -78.0, 1.2, 1.2, 4)
	ladder(Vector3(-2.6, 0, -70.7), HIGH, Vector3.LEFT, "steel", 0.05)

	# The first block to the west.
	_pile(-11.2, -40.0, 90, ["red", "orange"])
	_pile(-17.4, -40.0, 90, ["yellow", "red", "orange"])
	_pile(-11.2, -42.65, 90, ["orange", "yellow", "red"])
	_pile(-17.4, -42.65, 90, ["red"])
	_pile(-9.5, -52.0, 0, ["yellow", "orange"])
	_pile(-12.1, -52.0, 0, ["red", "red"])
	_pile(-17.7, -52.0, 0, ["*orange", "yellow"])
	_pile(-9.5, -64.6, 0, ["orange"])
	_pile(-12.1, -64.6, 0, ["red", "yellow", "red"])
	_pile(-17.4, -63.0, 90, ["orange", "red"])
	_pile(-17.4, -65.65, 90, ["*yellow"])
	_pile(-11.2, -73.6, 90, ["red", "orange"])
	_pile(-11.2, -76.25, 90, ["yellow", "red", "yellow"])
	_pile(-17.6, -76.0, 0, ["orange", "orange"])
	# From the spine along the tops of it, and on under the crane.
	_plate(-9.4, -2.0, -53.0, -51.0, true, -8.2, -2.7)
	_plate(-17.0, -12.4, -53.0, -51.0, true, -16.4, -13.4)
	_plate(-27.8, -17.4, -53.0, -51.0, true, -27.0, -19.0)

	# The second one, under the crane.
	_pile(-30.2, -40.2, 90, ["red", "yellow"])
	_pile(-36.4, -40.2, 90, ["orange"])
	_pile(-30.2, -42.85, 90, ["yellow", "red", "orange"])
	_pile(-36.4, -42.85, 90, ["red", "yellow"])
	_pile(-30.2, -51.8, 90, ["orange", "red"])
	_pile(-36.4, -51.8, 90, ["yellow", "orange"])
	_pile(-30.2, -54.45, 90, ["*red"])
	_pile(-36.4, -54.45, 90, ["orange", "red", "yellow"])
	hollow(TIN, func() -> void: fill(-33.8, -32.8, HIGH, HIGH + 0.04, -52.9, -50.7, "steel"))
	flight(Vector3(-46.9, 0, -51.8), Vector3(-39.45, HIGH, -51.8), 2.0, "steel", "safety")
	_pile(-28.6, -66.0, 0, ["yellow", "orange"])
	_pile(-31.2, -66.0, 0, ["red"])
	_pile(-36.6, -64.4, 90, ["orange", "yellow", "orange"])
	_pile(-36.6, -67.05, 90, ["red", "orange"])
	_pile(-29.8, -76.6, 90, ["*orange", "red"])
	_pile(-36.0, -76.6, 90, ["yellow"])
	_pile(-29.8, -79.25, 90, ["red", "yellow"])
	_pile(-37.6, -80.6, 14, ["red"])
	# The third, by the road.
	_pile(-51.4, -40.4, 90, ["orange"])
	_pile(-57.6, -40.4, 90, ["red", "orange"])
	_pile(-51.0, -47.4, 0, ["red", "yellow"])
	_pile(-53.6, -47.4, 0, ["orange", "red"])
	_pile(-61.2, -48.6, 0, ["*yellow"])
	_pile(-54.0, -57.4, 90, ["yellow"])
	_pile(-60.2, -57.4, 90, ["orange", "red"])
	_pile(-50.4, -65.4, 90, ["red", "yellow", "orange"])
	_pile(-56.6, -65.4, 90, ["orange", "red"])
	_pile(-56.6, -68.05, 90, ["*red"])
	_pile(-49.0, -77.0, 0, ["orange", "red"])
	_pile(-51.6, -77.0, 0, ["yellow"])
	_pile(-59.4, -76.0, 90, ["red", "orange"])
	_pile(-59.0, -86.0, 80, ["yellow"])

	# The cranes, one box in the air under each.
	portal_crane(-33.4, 0, -46.6, 0, 20, 13, "orange", 0.16)
	portal_crane(-53.4, 0, -82.6, 0, 18, 12, "red", -0.1)
	once(func() -> void:
		portal_crane(0, 0, -70.0, 0, 46, 14.5, "safety", 0.0)
		overhead = true
		_box(0, 14.5 * 0.62 - 0.2 - BOX, -70.0, 0, "sky")
		overhead = false)
	overhead = true
	_box(-53.4 - 1.8, 12 * 0.62 - 0.2 - BOX, -82.6, 0, "orange")
	overhead = false

	# At the feet of all this.
	vehicle("forklift", Vector3(-22.6, 0, -57.6), 30.0, "red")
	vehicle("lorry", Vector3(-43.4, 0, -66.0), 176.0, "orange")
	vehicle("lorry", Vector3(-24.4, 0, -88.0), 96.0, "yellow")
	crates(-5.6, 0, -44.0, 80)
	crates(-14.4, 0, -58.6, 10)
	crates(-23.6, 0, -78.8, 60)
	crates(-43.0, 0, -44.4, 100)
	crates(-45.0, 0, -58.8, 20)
	crates(-12.6, 0, -84.8, 0)
	pallet(-5.4, 0, -60.4, 0, 1.2)
	pallet(-20.4, 0, -46.6, 12, 1.3)
	pallet(-33.6, 0, -59.6, 80, 1.1, "yellow")
	pallet(-34.4, 0, -71.8, 0, 1.4)
	pallet(-64.6, 0, -62.0, 5, 1.2)
	pallet(-35.0, 0, -88.4, 10, 1.3)
	_box(-44.6, 0, -92.2, 80, "olive")
	drums(-6.0, 0, -80.4, 0, ["red", "navy", "red"])
	drums(-42.6, 0, -74.0, 50, ["yellow", "red", "yellow", "yellow"])
	barrier(-6.0, 0, -34.0, 90, 3.4)
	barrier(-44.4, 0, -34.4, 86, 3.4)
	barrier(-66.0, 0, -36.4, 10, 3.4)
	barrier(-65.6, 0, -82.0, 0, 3.4)
	light_up(Vector3(-23.4, 12.16, -46.6), 28.0, 0.0, 3.4, Color(1.0, 0.86, 0.66), Vector3(0.5, 0.2, 0.5))
	light_up(Vector3(-23.0, 13.6, -73.0), 28.0, 0.0, 3.4, Color(1.0, 0.86, 0.66), Vector3(0.5, 0.2, 0.5))
	light_up(Vector3(-44.6, 11.0, -82.6), 26.0, 0.0, 3.2, Color(1.0, 0.86, 0.66), Vector3(0.5, 0.2, 0.5))


# ------------------------------------------------------------------ the customs hall

func _customs() -> void:
	var y := FLOOR
	slab(-34, 0, -122, -98, y, "pale", 0.6)
	storey(-34, 0, -122, -98, y, HIGH - 0.3 - y, "pale", {
		"w": [door(-101.6, 2.2, 2.6), win(-107.4, 3.0, 2.6, 1.0), door(-119.4, 2.0)],
		"e": null,
		"n": [win(-30.4, 3.0, 2.8, 1.0), door(-25.6, 2.6, 2.8), win(-18.6, 6.0, 3.6, 0.8), door(-12.4, 2.8, 2.8), win(-5.4, 7.6, 3.6, 0.8)],
		"s": [door(-28.6, 2.2, 2.6), win(-20.0, 5.0, 2.8, 1.2), door(-8.0, 2.4, 2.6)],
	}, 0.4, "concrete")
	slab(-34, 0, -122, -98, HIGH, "concrete", 0.3, [[-33.6, -31.2, -117.2, -109.6], [-13.0, 0.0, -117.4, -104.6]])
	tint = GlassPane.GREEN
	storey(-34, -1.4, -122, -98, HIGH, 3.2, "pale", {
		"w": [win(-103.4, 4.0, 2.5, 0.9), win(-114.0, 5.0, 2.5, 0.9)],
		"e": null,
		"n": [win(-28.6, 5.0, 2.5, 0.9), win(-20.6, 5.0, 2.5, 0.9), win(-12.6, 5.0, 2.5, 0.9), win(-5.2, 5.0, 2.5, 0.9)],
		"s": [win(-26.0, 5.0, 2.5, 0.9), win(-14.0, 5.0, 2.5, 0.9)],
	}, 0.4)
	tint = GlassPane.CLEAR
	once(func() -> void:
		wall_x(-98.2, -1.4, 1.4, HIGH, HIGH + 3.2, "pale", [door(0, 2.2, 2.5)], 0.4)
		wall_x(-121.8, -1.4, 1.4, HIGH, HIGH + 3.2, "pale", [], 0.4))
	lid(-34, 0, -122, -98, HIGH + 3.2, "slate", 0.35, 0.0)
	overhead = true
	fill(-34.4, 0, HIGH + 3.55, HIGH + 4.3, -98.3, -97.8, "orange")
	fill(-34.4, -33.9, HIGH + 3.55, HIGH + 4.3, -122.2, -98.3, "orange")
	# A canopy over the doors, on steel.
	hollow(PARTITION, func() -> void: fill(-28, -8, 3.5, 3.7, -97.98, -94.4, "dark"))
	overhead = false
	for x in [-27.4, -18.0, -8.6]:
		post(x, 0, -94.9, 3.5, 0.22, "steel")

	# Downstairs: lanes to be searched in, and stores of what was found.
	partition_z(-24.0, -121.6, -106.0, y, HIGH - 0.3, "red", [door(-108.2, 1.9), door(-119.0, 1.9)])
	partition_x(-105.94, -33.6, -23.94, y, HIGH - 0.3, "red", [door(-26.6, 1.9), win(-30.2, 2.6, 2.4, 1.0)])
	for z in [-111.6, -105.6]:
		hollow(TIN, func() -> void:
			fill(-19.6, -11.2, y + 0.5, y + 0.82, z - 0.5, z + 0.5, "dark")
			for x in [-19.0, -15.4, -11.6]:
				fill(x - 0.1, x + 0.1, y, y + 0.5, z - 0.4, z + 0.4, "steel"))
		machine(-15.4, y, z, 2.2, 2.0, 1.7, 0, "teal")
	for x in [-18.4, -12.6]:
		crate(x, y + 0.82, -111.6, 0.7, 0.5, x * 9.0)
		crate(x + 0.3, y + 0.82, -105.6, 0.6, 0.45, x * 5.0, "plank")
	counter(-6.4, y, -101.6, 4.4, 0, "wood", 1.05)
	counter(-20.4, y, -119.6, 4.0, 0, "wood", 1.05)
	for z in [-104.2, -117.8]:
		for x in [-13.4, -4.6]:
			fill(x - 0.25, x + 0.25, y, HIGH - 0.3, z - 0.25, z + 0.25, "concrete")
	bench(-9.6, y, -120.6, 0, 2.6)
	bench(-29.0, y, -99.4, 180, 2.4)
	rack(-24.7, y, -113.6, 5.0, 90, 2.8, 0.9, "safety", 3)
	pallet(-28.4, y, -114.0, 0, 1.3)
	crates(-3.2, y, -119.2, 8, false)
	flight(Vector3(-32.4, y, -109.4), Vector3(-32.4, HIGH, -117.2), 2.4, "steel", "steel", [-1])

	# Upstairs: offices round the open middle.
	hollow(TIN, func() -> void:
		rail_x(-104.54, -13.0, 0, HIGH, "steel")
		rail_x(-117.46, -13.0, 0, HIGH, "steel")
		rail_z(-13.06, -117.52, -104.48, HIGH, "steel")
		rail_z(-31.14, -117.2, -109.6, HIGH, "steel")
		rail_x(-109.54, -33.6, -31.08, HIGH, "steel"))
	partition_z(-19.6, -121.6, -98.4, HIGH, HIGH + 3.2, "orange", [door(-100.8, 1.9), door(-111.0, 1.9), door(-119.6, 1.9)])
	partition_x(-107.0, -33.6, -19.66, HIGH, HIGH + 3.2, "orange", [door(-22.4, 1.9), win(-27.6, 3.0, 2.3, 1.0)])
	table(-26.6, HIGH, -101.4, 2.6)
	table(-24.6, HIGH, -112.6, 2.6, 90)
	lockers(-32.9, HIGH, -103.0, 5.0, 90, "red")
	lockers(-20.0, HIGH, -115.2, 4.0, 90, "steel")
	crates(-21.6, HIGH, -103.6, 90, false)
	counter(-10.4, HIGH, -101.0, 3.6, 0, "wood")
	crate(-16.6, HIGH, -111.6, 1.1, 1.1, 10)
	crates(-8.6, HIGH, -120.0, 0, false)
	strip_light(-22.0, HIGH - 0.3, -104.0, true, 18.0, 0.6, 2.3)
	strip_light(-28.6, HIGH - 0.3, -113.4, false)
	strip_light(-8.0, HIGH + 3.2, -103.0, true, 18.0, 0.5, 2.3)
	strip_light(-26.0, HIGH + 3.2, -114.0, false)

	# The square before it.
	for x in [-31.0, -4.2]:
		planter(x, 0, -92.0, 5.0)
	bench(-15.6, 0, -93.4, 0)
	bench(-37.0, 0, -112.0, 270, 2.4)
	tree(-39.4, 0, -106.0, 7.0, 4.6)
	tree(-40.0, 0, -117.0, 6.4, 4.4, 30)
	vehicle("estate", Vector3(-41.6, 0, -99.4), 12.0, "red")
	hedge(-20.0, 0, -126.6, 10.0)
	hedge(-4.0, 0, -126.6, 5.0)
	crates(-14.0, 0, -125.4, 15, false)


# ------------------------------------------------------------------ the lorry park

func _lorry_park() -> void:
	# Lorries side by side in two rows, at a slant, with an island in between.
	for l: Array in [["lorry", -77.0, -88.0, "red"], ["lorry", -84.4, -88.6, "orange"], ["truck", -91.6, -89.4, "olive"], ["lorry", -113.8, -88.0, "red"], ["van", -121.0, -89.0, "orange"],
			["lorry", -80.6, -108.0, "yellow"], ["lorry", -95.4, -108.4, "red"], ["bus", -102.8, -108.0, "orange"], ["truck", -118.0, -107.4, "red"]]:
		vehicle(l[0], Vector3(l[1], 0, l[2]), 24.0 if float(l[2]) > -100.0 else 204.0, l[3])
	for x: float in [-81.0, -96.0, -111.0]:
		planter(x, 0, -98.4, 6.0)
		tree(x + 5.6, 0, -98.4, 6.6, 4.6, x)
	street_lamp(-103.6, 0, -98.4, 0, 6.4)
	for i in 9:
		marking(Vector3(-73.4 - i * 7.4, 0, -88.2), 0.14, 10.0, "line", 24.0)
		marking(Vector3(-77.0 - i * 7.4, 0, -108.0), 0.14, 10.0, "line", 24.0)
	_box(-88.0, 0, -109.0, 24, "yellow")
	_box(-99.0, 0, -87.0, 24, "yellow")
	_box(-110.6, 0, -109.0, 24, "green")
	_box(-106.4, 0, -88.6, 24, "olive", true)
	crates(-126.4, 0, -99.0, 40)
	crates(-73.0, 0, -98.6, 10)
	pallet(-120.0, 0, -98.0, 0, 1.2)
	skip(-126.6, 0, -112.4, 100, "green")
	# Along the far edge.
	for x: float in [-60.0, -83.0, -106.0, -127.0]:
		hedge(x, 0, -124.6, 9.0, 0, 1.4)
	for x: float in [-52.0, -71.6, -94.6, -116.4]:
		tree(x, 0, -124.4, 7.4, 5.0, x * 3.0)
	_box(-62.6, 0, -112.4, 100, "orange")
	_box(-60.4, 0, -103.8, 20, "red", true)
	crates(-54.0, 0, -108.6, 70)
	barrier(-68.4, 0, -104.0, 5, 4.0)
	bench(-57.6, 0, -121.0, 0, 2.4)
	street_lamp(-57.0, 0, -97.6, 180, 6.0)

	# The wash: a tunnel of sheet metal with brushes in it.
	slab(-146, -134, -118, -96, 0.06, "cement", 0.3)
	hollow(SHED, func() -> void:
		storey(-146, -134, -118, -96, 0, 5.0, "engine", {
			"w": [win(-101.6, 5.0, 3.0, 1.2), win(-112.4, 5.0, 3.0, 1.2)], "e": [win(-101.6, 5.0, 3.0, 1.2), door(-107.0, 2.0, 2.4), win(-112.4, 5.0, 3.0, 1.2)],
			"s": [[-140.0, 6.0, 4.3]], "n": [[-140.0, 6.0, 4.3]]}, 0.18, "orange"))
	lid(-146, -134, -118, -96, 5.0, "dark", 0.18)
	for z in [-113.6, -106.6, -100.4]:
		for s in [-1.0, 1.0]:
			post(-140.0 + s * 2.9, 0.06, z, 3.6, 1.1, "red" if z == -106.6 else "yellow")
	machine(-144.8, 0.06, -107.0, 1.6, 1.7, 1.2, 90, "green")
	vehicle("van", Vector3(-140.0, 0.06, -109.8), 178.0, "red")
	strip_light(-140, 5.0, -107, false)

	# The filling station.
	overhead = true
	hollow(SHED, func() -> void: fill(-98.0, -80.0, 4.8, 5.2, -58.0, -46.0, "orange"))
	fill(-98.1, -79.9, 5.2, 5.4, -58.1, -45.9, "dark")
	overhead = false
	for x in [-94.0, -84.0]:
		fill(x - 1.2, x + 1.2, -0.3, 0.16, -55.6, -48.4, "concrete")
		for z in [-54.4, -49.6]:
			hollow(PARTITION, func() -> void: fill(x - 0.16, x + 0.16, 0.16, 4.8, z - 0.16, z + 0.16, "steel"))
		machine(x, 0.16, -52.0, 0.8, 1.7, 1.6, 0, "red")
		strip_light(x + 3.0, 4.8, -52.0, false)
	light_up(Vector3(-89.0, 4.3, -52.0), 17.0, 0.0, 2.6, Color(0.95, 0.97, 1.0))
	vehicle("lorry", Vector3(-89.0, 0, -51.6), 4.0, "red")
	hollow(SHED, func() -> void:
		storey(-98, -84, -70, -62, FLOOR, 3.2, "orange", {"w": [door(-66.0)], "e": [win(-66.0, 4.0, 2.4, 1.0)], "n": [win(-94.6, 4.0, 2.5, 0.8), door(-90.4, 2.0), win(-87.0, 2.6, 2.5, 0.8)], "s": [door(-86.0)]}, 0.16))
	slab(-98, -84, -70, -62, FLOOR, "tiles", 0.45)
	lid(-98, -84, -70, -62, FLOOR + 3.2, "dark", 0.2)
	counter(-88.0, FLOOR, -64.4, 3.0, 0, "wood")
	rack(-94.0, FLOOR, -66.4, 4.0, 0, 1.7, 0.8, "red", 3)
	lockers(-94.0, FLOOR, -69.4, 4.0, 0, "sky")
	strip_light(-91, FLOOR + 3.2, -66)
	lying_tank(-78.6, 0, -66.2, 1.2, 4.6, 0, "yellow")
	crates(-80.4, 0, -73.6, 30)
	crates(-101.6, 0, -53.0, 90)
	street_lamp(-73.6, 0, -76.0, 90, 6.0)

	# The way in from the base, with a weighbridge and a hut.
	slab(-117, -107, -45.6, -42.0, 0.08, "steel", 0.1)
	slab(-116, -109, -51.6, -47.4, FLOOR, "cement", 0.4)
	hollow(SHED, func() -> void:
		storey(-116, -109, -51.6, -47.4, FLOOR, 2.8, "yellow", {"w": [door(-49.4)], "e": [win(-49.5, 2.4, 2.3, 0.9)], "n": [win(-112.4, 5.0, 2.3, 0.9)], "s": [win(-114.0, 2.0, 2.3, 0.9), door(-110.8)]}, 0.14))
	lid(-116, -109, -51.6, -47.4, FLOOR + 2.8, "dark", 0.2)
	counter(-112.6, FLOOR, -48.2, 3.0, 0, "steel", 0.9, 0.6)
	vehicle("lorry", Vector3(-112.6, 0.08, -43.8), 88.0, "yellow")
	_box(-128.6, 0, -45.0, 20, "red")
	_box(-125.0, 0, -52.4, 100, "orange")
	crates(-118.8, 0, -37.8, 20)
	crates(-102.4, 0, -39.4, 75)
	barrier(-76.4, 0, -40.0, 30, 3.6)
	pallet(-81.4, 0, -40.8, 0, 1.2)

	# Where those who work here leave their cars.
	for c: Array in [[-155.4, -44.0, "red"], [-155.4, -54.2, "olive"], [-155.4, -64.4, "navy"], [-143.8, -45.6, "orange"], [-143.8, -55.8, "red"]]:
		car(c[0], 0, c[1], 90.0 if c[0] < -150.0 else -90.0, c[2])
	for i in 8:
		marking(Vector3(-155.4, 0, -42.3 - i * 3.4), 5.0, 0.12, "line")
		marking(Vector3(-143.8, 0, -40.5 - i * 3.4), 5.0, 0.12, "line")
	hedge(-140.4, 0, -50.4, 18.0, 90, 1.2)
	tree(-152.0, 0, -36.0, 6.8, 4.6)
	tree(-141.6, 0, -37.6, 6.4, 4.4, 20)


func _diner() -> void:
	var y := FLOOR
	slab(-136, -110, -80, -66, y, "tiles", 0.5)
	tint = GlassPane.AMBER
	hollow(SHED, func() -> void:
		storey(-136, -110, -80, -66, y, 3.4, "red", {
			"w": [door(-69.4), win(-75.4, 3.4, 2.5, 0.9)],
			"e": [door(-73.0, 2.2), win(-77.0, 3.4, 2.5, 0.9), win(-68.8, 3.0, 2.5, 0.9)],
			"n": [win(-131.4, 4.4, 2.5, 0.9), door(-127.0, 2.2), win(-121.8, 5.0, 2.5, 0.9), win(-114.4, 6.0, 2.5, 0.9)],
			"s": [door(-133.0), win(-122.0, 4.0, 2.5, 1.2), win(-114.4, 6.0, 2.5, 0.9)]}, 0.18, "dark"))
	tint = GlassPane.CLEAR
	slab(-136.4, -109.6, -80.4, -65.6, y + 3.7, "dark", 0.3)
	hollow(0.004, func() -> void: parapet(-136.4, -109.6, -80.4, -65.6, y + 3.7, "red", {"e": [[-79.0, Ladder.WIDTH + 0.3]]}, 0.95, 0.12))
	ladder(Vector3(-109.56, 0, -79.0), y + 3.7, Vector3.RIGHT, "steel")
	# The kitchen, of concrete, for fires.
	fill(-128.2, -127.8, y, y + 3.4, -79.8, -73.6, "wall")
	wall_x(-73.8, -135.8, -127.8, y, y + 3.4, "wall", [door(-133.6, 1.8), win(-130.2, 2.4, 2.2, 1.05)], 0.4)
	machine(-129.2, y, -78.4, 2.0, 1.0, 1.0, 270, "steel")
	counter(-131.8, y, -76.4, 2.6, 0, "steel")
	counter(-123.4, y, -76.0, 6.6, 0, "wood", 1.05)
	lockers(-126.0, y, -79.3, 3.0, 0, "steel", 1.9)
	for x in [-112.6, -116.6]:
		for z in [-68.0, -78.2]:
			table(x, y, z, 1.6, 90)
			for s in [-1.0, 1.0]:
				bench(x + s * 0.95, y, z, -s * 90.0, 1.6)
	for x in [-132.0, -122.0]:
		table(x, y, -68.4, 1.8)
	machine(-135.2, y, -71.8, 1.0, 1.7, 0.8, 90, "sky")
	strip_light(-121, y + 3.4, -72, true, 15.0, 0.8, 1.4, Color(1.0, 0.82, 0.55))
	strip_light(-131.4, y + 3.4, -70)
	# What is on the roof: fans, and a sign that is seen from the motorway.
	machine(-131.0, y + 3.7, -76.4, 2.4, 1.2, 1.8, 0, "steel")
	machine(-124.6, y + 3.7, -70.0, 1.8, 1.3, 1.4, 90, "steel")
	hollow(TIN, func() -> void:
		for x in [-118.4, -112.2]:
			fill(x - 0.08, x + 0.08, y + 3.7, y + 7.4, -72.1, -71.9, "dark")
		fill(-119.0, -111.6, y + 5.4, y + 7.6, -71.9, -71.76, "orange"))
	for i in 5:
		detail(at(-118.0 + i * 1.4, y + 6.5, -71.72), Vector3(0.9, 1.2, 0.05), "lamp")
	# A terrace, and the way to it.
	for x in [-118.0, -124.0]:
		table(x, 0, -61.6, 2.0)
		bench(x, 0, -60.4, 180, 2.0)
	planter(-113.0, 0, -58.6, 5.0)
	planter(-128.6, 0, -58.6, 5.0)
	hedge(-107.4, 0, -60.4, 6.0, 90)
	sign_post(-105.6, 0, -71.6, 90, "orange", 1.4, 0.9)
	skip(-138.6, 0, -76.4, 90, "olive")
	crates(-138.8, 0, -84.6, 15)
	crates(-104.2, 0, -78.4, 60)


# ------------------------------------------------------------------ all round

func _outside() -> void:
	overhead = true
	for z in [-1.0, 1.0]:
		fill(-160.6, 0, -0.6, 3.6, z * 128.0, z * 128.5, "concrete")
		fill(-160.6, 0, 3.6, 3.8, z * 127.9, z * 128.6, "slate")
		fill(-300, 0, -1.4, -0.3, z * 128.5, z * 290.0, "grass")
	fill(-300, -161, -1.4, -0.3, -128.5, 128.5, "road")
	for part: Array in [[30.4, 128.0], [-128.0, -30.4]]:
		fill(-160.8, -160, -0.6, 6.6, part[0], part[1], "wall")
		fill(-161.0, -159.9, 6.6, 6.9, part[0], part[1], "slate")
	overhead = false
	# Doors for the trains.
	for z: float in TRACKS:
		detail(at(-159.98, 2.4, z), Vector3(0.12, 4.8, 4.2), "dark")
		detail(at(-159.92, 4.9, z), Vector3(0.2, 0.3, 4.6), "safety")
		for i in 7:
			detail(at(-159.9, 0.6 + i * 0.62, z), Vector3(0.06, 0.05, 4.1), "black")
	# Warehouses and houses beyond the wall, by which one sees which way is which.
	tower_block(-150, -122, 140, 154, 0, 19, "concrete", "s")
	tower_block(-104, -80, 146, 160, 0, 30, "wall", "se")
	tower_block(-60, -30, 142, 156, 0, 14, "cement", "s")
	tower_block(-128, -98, -160, -144, 0, 16, "pale", "n")
	tower_block(-76, -44, -158, -142, 0, 24, "concrete", "n")
	tower_block(-196, -180, 52, 84, 0, 26, "cement", "e")
	tower_block(-200, -182, -20, 14, 0, 38, "concrete", "e")
	tower_block(-194, -178, -96, -60, 0, 18, "wall", "e")
	overhead = true
	for x in [-20.0, -112.0]:
		tree(x, -0.3, 136, 9.0, 6.4, x)
		tree(x - 26.0, -0.3, -136, 9.0, 6.4, x)
	overhead = false
	for x: float in [-56.0, -98.0, -20.0]:
		tree(x, 0, 125.4, 6.8, 4.6, x)
	hedge(-34.0, 0, 125.6, 8.0)


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-90, FLOOR, -1.0))
	hotspot(Vector3(-100, FLOOR + 4.2, 11.6))
	hotspot(Vector3(-44, DOCK, 0.6))
	hotspot(Vector3(-22.6, DOCK, 9.6))
	hotspot(Vector3(-4.6, HIGH, -1.8))
	hotspot(Vector3(-6, CELLAR, 1.0))
	hotspot(Vector3(SUBWAY, CELLAR, 34))
	hotspot(Vector3(-52, 0, 30))
	hotspot(Vector3(-72.0, 0, 39.0))
	hotspot(Vector3(-30, 0, 70))
	hotspot(Vector3(-62, 4.2, 68.8))
	hotspot(Vector3(-4, FLOOR, 97.6))
	hotspot(Vector3(-24, HIGH, 109.4))
	hotspot(Vector3(-16, PIT, SHED_TRACKS[0]))
	hotspot(Vector3(-126, 0, 97.4))
	hotspot(Vector3(-78, 0, 113.6))
	hotspot(Vector3(-46.0, 0, -61.6))
	hotspot(Vector3(-22.6, 0, -60.6))
	hotspot(Vector3(-1.2, HIGH, -44))
	hotspot(Vector3(-11, HIGH, -52))
	hotspot(Vector3(-20, FLOOR, -115.4))
	hotspot(Vector3(-16.4, HIGH, -103))
	hotspot(Vector3(-92.0, 0, -80))
	hotspot(Vector3(-119, FLOOR, -72.4))
	hotspot(Vector3(-122, FLOOR + 3.7, -74))
	hotspot(Vector3(-67, 0, -100))

	point_spot(Vector3(-45.4, DOCK, 7.0))
	point_spot(Vector3(-46.0, 0, -61.8))
	point_spot(Vector3(-40.0, 0, 75.0))
	point_spot(Vector3(-40.6, 0, 24.0))
	point_spot(Vector3(-16.0, 0, -81.6))
	point_spot(Vector3(-29.6, 0, -34.6))
	point_spot(Vector3(-15.4, HIGH, -111.0))
	point_spot(Vector3(-4.6, CELLAR, 2.2))
	point_spot(Vector3(0, DOCK, 10.6))
	point_spot(Vector3(0, FLOOR, 95.0))
	point_spot(Vector3(-13.0, 0, 73.0))
	point_spot(Vector3(0, 0, -59.0))
	hill_spot(Vector3(0, DOCK, 10.6))
	hill_spot(Vector3(0, FLOOR, 94.0))
	hill_spot(Vector3(0, FLOOR, -111.0))
