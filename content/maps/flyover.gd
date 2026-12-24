extends KitMap
## Flyover: a city block where two freeways cross, one above the other.
##
## 174 x 100 m, the same after half a turn, so both teams get the same ground.
## Orange comes from the west, Blue from the east, each out of a bus depot in the
## ground floor of the houses: six doors to the yard behind the noise barrier, and
## a footbridge to the car park. Four levels cross the middle:
##
##   12 m   the flyover, west to east: a long ramp up from each base and a short
##          flat top over everything, full of stranded cars
##    6 m   the freeway, north to south, in a standstill
##    0 m   the street: a market between the piers of the freeway
##   -3 m   a pedestrian subway under each embankment
##
## What ties them together: a slip road up to the freeway on each side, a stair
## tower from the street past the freeway to the flyover, and the footbridge from
## the roof of the car park. Each side has a car park on three levels and a
## filling station with a shop, and a ladder up to its roof and on to the canopy.

const FREEWAY := 6.0
const TOP := 12.0
const SUBWAY := -3.4
## The floors of the car park.
const PARK_1 := 3.2
const PARK_2 := 6.4
const DEPOT := 5.9 ## height of the depot


func build() -> void:
	display_name = "Flyover"
	palette.merge({
		"street": Color(0.27, 0.275, 0.29),
		"asphalt": Color(0.2, 0.205, 0.215),
		"paving": Color(0.5, 0.485, 0.45),
		"pier": Color(0.56, 0.55, 0.52),
		"parapet": Color(0.58, 0.56, 0.51),
		"line": Color(0.72, 0.71, 0.66),
		"brick": Color(0.47, 0.26, 0.19),
		"plaster": Color(0.66, 0.6, 0.5),
		"tower": Color(0.4, 0.45, 0.5),
		"glassy": Color(0.17, 0.24, 0.31),
		"tile": Color(0.74, 0.76, 0.72),
		"sign": Color(0.07, 0.33, 0.24),
		"yellow": Color(0.88, 0.67, 0.1),
		"steel": Color(0.45, 0.48, 0.52),
		"tyre": Color(0.09, 0.09, 0.1),
		"white": Color(0.68, 0.68, 0.65),
		"red": Color(0.66, 0.14, 0.11),
		"orange": Color(0.88, 0.38, 0.1),
		"blue": Color(0.12, 0.4, 0.72),
		"leaf": Color(0.24, 0.38, 0.16),
		"bark": Color(0.3, 0.22, 0.16),
		"lamp": Color(1.0, 0.95, 0.82),
	})
	unlit = ["lamp"]
	twin_colors = {"orange": "blue", "brick": "tower", "red": "teal"}

	_ground()
	_freeway()
	_flyover()
	_slip_road()
	_stair_tower()
	_subway()
	_market()
	_car_park()
	_station()
	_streets()
	_base()
	_skyline()

	# [x, z] and which gap in the wall it faces.
	for p: Array in [[-85.0, -43.0, -33.0], [-81.4, -39.6, -33.0], [-83.0, -30.4, -33.0], [-81.0, -27.2, -33.0],
			[-85.0, -22.4, -17.0], [-81.4, -21.8, -17.0], [-85.2, -13.4, -17.0], [-81.2, -9.6, -17.0], [-85.0, -4.6, 0.0], [-81.4, 4.6, 0.0], [-85.0, 4.2, 0.0],
			[-85.0, 10.4, 14.2], [-81.4, 9.8, 14.2], [-82.4, 19.4, 14.2], [-84.8, 36.8, 35.4], [-81.4, 41.6, 35.4]]:
		spawn_to(p[0], p[1], -78.2, p[2])
	lookout(-57.6, PARK_2 + 1.7, 28.0, -70.0)

	hotspot(Vector3(-6, TOP, 0)) # on top of everything
	hotspot(Vector3(0, FREEWAY, 0)) # the freeway, under the flyover
	hotspot(Vector3(-3, FREEWAY, 30)) # among the traffic
	hotspot(Vector3(0, 0, 0)) # the market
	hotspot(Vector3(0, SUBWAY, 26.4))
	hotspot(Vector3(-48, PARK_2, 28)) # roof of the car park
	hotspot(Vector3(-44, 0, -40)) # the shop
	hotspot(Vector3(-24, 0, 6)) # under the ramp

	point_spot(Vector3(-30, 0, 26)) # before the car park
	point_spot(Vector3(-28, 0, -8)) # the street
	point_spot(Vector3(-24, 0, 14)) # by the crossing
	point_spot(Vector3(-22, 0, -18)) # the corner of the filling station
	point_spot(Vector3(-52, PARK_2, 24)) # roof of the car park
	point_spot(Vector3(-42, PARK_1, 26)) # its first floor
	point_spot(Vector3(-42, 0, -39)) # the shop
	point_spot(Vector3(0, 0, 0)) # the market
	point_spot(Vector3(0, FREEWAY, 0)) # the freeway, under the flyover
	point_spot(Vector3(0, FREEWAY, 18)) # and either side of it
	point_spot(Vector3(0, TOP, 0)) # on top of everything
	hill_spot(Vector3(0, 0, 0))
	hill_spot(Vector3(0, FREEWAY, 0))
	hill_spot(Vector3(0, TOP, 0))


# ------------------------------------------------------------------ the ground

func _ground() -> void:
	# Street level, with an opening at each end of either subway.
	twin = ALONE
	slab(-75, 75, -50, 50, 0.0, "street", 0.4, [
			[-28, -22, 28.2, 31.8], [16, 22, 28.2, 31.8], [-22, -16, -31.8, -28.2], [22, 28, -31.8, -28.2]])
	twin = TURNED
	# Pavements, and the lines on the road.
	fill(-63.5, -30.5, 0, 0.04, 6.2, 9.2, "paving")
	fill(-30.5, -16.5, 0, 0.04, -13.0, -10.0, "paving")
	fill(-75, -66, 0, 0.04, -50, -5.6, "paving")
	fill(-75, -66, 0, 0.04, 5.6, 50, "paving")
	for x: float in [-60.0, -54.0, -48.0, -42.0, -36.0, -30.0]:
		fill(x, x + 2.6, 0, 0.03, 12.0, 12.2, "line")
	for i in 6:
		fill(-22.4, -18.6, 0, 0.03, 6.6 + i * 1.1, 7.2 + i * 1.1, "line")


# ------------------------------------------------------------------ the roads

func _freeway() -> void:
	twin = ALONE
	fill(-9, 9, FREEWAY - 0.8, FREEWAY, -50, 50, "asphalt")
	fill(-0.25, 0.25, FREEWAY, FREEWAY + 0.03, -50, 50, "yellow")
	twin = TURNED
	# It lies on an embankment north and south of the market.
	fill(-9, 9, 0, FREEWAY - 0.8, 18, 50, "pier")
	for z: float in [-13.0, -4.5]:
		for x: float in [-6.2, 6.2]:
			fill(x - 0.6, x + 0.6, 0, 4.4, z - 0.6, z + 0.6, "pier")
		fill(-7.8, 7.8, 4.4, FREEWAY - 0.8, z - 0.7, z + 0.7, "pier")
	# Parapets, open where the slip road and the stair tower arrive.
	rail_z(-8.8, -50, 50, FREEWAY, "parapet", [[14.9, 5.8], [-16.8, 2.4]], 0.95, 0.4)
	for z: float in [22.0, 27.0, 32.0, 37.0, 42.0, 47.0]:
		fill(-4.6, -4.4, FREEWAY, FREEWAY + 0.03, z, z + 2.0, "line")
		fill(4.4, 4.6, FREEWAY, FREEWAY + 0.03, z, z + 2.0, "line")
	# The jam. Nobody is going anywhere.
	lorry(-6.0, FREEWAY, 29.5, 180.0, "red")
	car(-2.4, FREEWAY, 24.0, 176.0, "cream")
	car(-6.4, FREEWAY, 40.0, 185.0, "navy")
	bus(2.6, FREEWAY, 33.5, 2.0, "yellow")
	car(6.6, FREEWAY, 22.0, -4.0, "teal")
	car(6.6, FREEWAY, 28.6, 3.0, "white")
	van(6.7, FREEWAY, 41.0, 0.0, "white")
	car(-2.3, FREEWAY, 44.5, 181.0, "mustard")
	car(-2.2, FREEWAY, 8.6, 160.0, "red")
	van(-6.3, FREEWAY, -8.0, 184.0, "navy")
	car(5.2, FREEWAY, -10.6, 38.0, "cream")
	barrier(-3.4, FREEWAY, 15.6, 90.0, 3.4)
	# Sign gantries over the road.
	for z: float in [20.4, -20.4]:
		fill(-9.4, -9.0, 0, FREEWAY + 6.4, z - 0.2, z + 0.2, "steel")
		fill(9.0, 9.4, 0, FREEWAY + 6.4, z - 0.2, z + 0.2, "steel")
	overhead = true
	fill(-9.4, 9.4, FREEWAY + 6.0, FREEWAY + 6.3, 20.1, 20.7, "steel")
	fill(-8.0, -1.4, FREEWAY + 4.9, FREEWAY + 7.3, 19.9, 20.1, "sign")
	fill(1.4, 8.0, FREEWAY + 4.9, FREEWAY + 7.3, 20.7, 20.9, "sign")
	overhead = false


func _flyover() -> void:
	twin = ALONE
	fill(-16, 16, TOP - 0.8, TOP, -5, 5, "asphalt")
	fill(-16, 16, TOP, TOP + 0.03, -0.12, 0.12, "yellow")
	twin = TURNED
	# 48 m of ramp for 12 m up. The lower part is an embankment, the upper part
	# stands on piers with room for a market underneath.
	var foot := Vector3(-64, 0, 0)
	var head := Vector3(-16, TOP, 0)
	ramp(foot, head, 10.0, "asphalt", 0.8)
	embank(foot, foot.lerp(head, 0.375), 9.6, "pier", 0.0, 9, 0.25)
	for z: float in [-5.15, 5.15]:
		rail(foot + Vector3(0, 0, z), head + Vector3(0, 0, z), "parapet", 0.95, 0.8, 0.3)
	for x: float in [-36.0, -26.0]:
		var under := (x + 64.0) * 0.25 - 0.7
		for z: float in [-3.0, 3.0]:
			fill(x - 0.6, x + 0.6, 0, under, z - 0.6, z + 0.6, "pier")
	for z: float in [-3.6, 3.6]:
		fill(-14.4, -13.2, 0, TOP - 0.8, z - 0.6, z + 0.6, "pier")
	# Parapets of the flat top. The gap is the stair tower's.
	rail_x(-5.15, -16, 16, TOP, "parapet", [[-11.3, 2.3]], 0.95, 0.3)
	# Blocks across the lanes, by turns left and right, so there is always
	# something to run to and never a straight view up or down.
	for b: Array in [[-55.0, -3.0], [-48.0, 2.2], [-41.0, -2.2], [-34.0, 2.8], [-27.5, -2.6], [-21.5, 2.4]]:
		var y: float = (b[0] + 64.0) * 0.25
		fill(b[0] - 0.5, b[0] + 0.5, y - 0.6, y + 1.25, b[1] - 1.7, b[1] + 1.7, "parapet")
		fill(b[0] - 0.54, b[0] + 0.54, y + 0.75, y + 1.0, b[1] - 1.74, b[1] + 1.74, "yellow")
	car(-10.5, TOP, 2.9, 78.0, "red")
	van(-4.4, TOP, -2.9, 97.0, "white")
	barrier(-0.6, TOP, 2.6, 0.0, 3.6)
	# Lamp posts all along.
	for x: float in [-46.0, -30.0]:
		var y := (x + 64.0) * 0.25
		fill(x - 0.1, x + 0.1, y - 0.6, y + 5.6, 5.0, 5.3, "steel")


func _slip_road() -> void:
	# From the street up to the freeway, against the side of its embankment.
	var foot := Vector3(-12.2, 0, 40)
	var head := Vector3(-12.2, FREEWAY, 18)
	ramp(foot, head, 6.4, "asphalt", 0.5)
	embank(foot, head, 6.2, "pier", 0.0, 14, 0.2)
	rail(foot + Vector3(-3.1, 0, 0), head + Vector3(-3.1, 0, 0), "parapet", 0.95, 0.5, 0.3)
	fill(-15.4, -9, FREEWAY - 0.8, FREEWAY, 12, 18, "asphalt")
	rail_x(12.15, -15.4, -9, FREEWAY, "parapet", [], 0.95, 0.3)
	rail_z(-15.25, 12, 18, FREEWAY, "parapet", [[16.9, 2.2]], 0.95, 0.3)
	for z: float in [12.7, 17.3]:
		fill(-15.0, -14.0, 0, FREEWAY - 0.8, z - 0.5, z + 0.5, "pier")
	car(-13.6, 1.9 - 0.05, 32.6, 180.0, "white")
	barrier(-10.5, 4.2, 24.0, 90.0, 2.6)


func _stair_tower() -> void:
	# Street to freeway to flyover, on the other side of the market from the
	# slip road.
	flight(Vector3(-13.9, 0, -6.6), Vector3(-13.9, FREEWAY, -15.6), 2.1, "steel", "yellow")
	fill(-15.2, -9, FREEWAY - 0.3, FREEWAY, -18, -15.6, "steel")
	rail_x(-17.94, -15.2, -9, FREEWAY, "yellow")
	rail_z(-15.14, -18, -15.6, FREEWAY, "yellow")
	rail_x(-15.66, -10.1, -9, FREEWAY, "yellow")
	flight(Vector3(-11.3, FREEWAY, -15.6), Vector3(-11.3, TOP, -6.6), 2.1, "steel", "yellow")
	fill(-12.5, -10.1, TOP - 0.3, TOP, -6.6, -5, "steel")
	rail_z(-12.44, -6.6, -5.3, TOP, "yellow")
	rail_z(-10.16, -6.6, -5.3, TOP, "yellow")
	for at: Vector2 in [Vector2(-15.1, -17.9), Vector2(-9.7, -17.9)]:
		fill(at.x - 0.15, at.x + 0.15, 0, FREEWAY - 0.3, at.y - 0.15, at.y + 0.15, "steel")
	fill(-10.05, -9.75, 0, TOP - 0.3, -6.9, -6.6, "steel")
	# A hoarding on the street side of the lower flight.
	fill(-15.35, -15.2, FREEWAY, FREEWAY + 2.2, -18, -15.6, "sign")


func _subway() -> void:
	# Stairs down either side of the freeway and a tiled hall between them.
	flight(Vector3(-22, SUBWAY, 30), Vector3(-28, 0, 30), 3.6, "paving", "tile", [])
	flight(Vector3(16, SUBWAY, 30), Vector3(22, 0, 30), 3.6, "paving", "tile", [])
	guard([-28, -22, 28.2, 31.8], 0, "parapet", ["x0"])
	guard([16, 22, 28.2, 31.8], 0, "parapet", ["x1"])
	slab(-22.3, 16.3, 28.2, 31.8, SUBWAY, "paving", 0.4)
	fill(-6, 6, SUBWAY - 0.4, SUBWAY, 24.6, 28.2, "paving")
	for z: float in [28.05, 31.95]:
		fill(-28, -22, SUBWAY - 0.4, -0.0, z - 0.15, z + 0.15, "tile")
		fill(16, 22, SUBWAY - 0.4, -0.0, z - 0.15, z + 0.15, "tile")
	fill(-22, 16, SUBWAY, -0.4, 31.8, 32.1, "tile")
	fill(-22, -6, SUBWAY, -0.4, 27.9, 28.2, "tile")
	fill(6, 16, SUBWAY, -0.4, 27.9, 28.2, "tile")
	# A hall in the middle, with a kiosk that hides one end from the other.
	fill(-6.3, -6, SUBWAY, -0.4, 24.3, 28.2, "tile")
	fill(6, 6.3, SUBWAY, -0.4, 24.3, 28.2, "tile")
	fill(-6, 6, SUBWAY, -0.4, 24.3, 24.6, "tile")
	fill(-1.6, 1.6, SUBWAY, SUBWAY + 2.4, 28.6, 31.8, "sign")
	fill(-1.8, 1.8, SUBWAY + 2.4, SUBWAY + 2.6, 28.3, 31.8, "yellow")
	fill(-15.4, -14.4, SUBWAY, SUBWAY + 1.0, 28.2, 29.6, "steel")
	fill(9.6, 10.6, SUBWAY, SUBWAY + 1.0, 30.4, 31.8, "steel")
	crate(-4.9, SUBWAY, 25.6, 1.1, 1.1)
	crate(4.6, SUBWAY, 25.4, 1.0, 1.5)
	# A band of colour along the wall and lamps down the middle.
	fill(-22, 16, SUBWAY + 1.1, SUBWAY + 1.4, 31.76, 31.8, "orange")
	for x: float in [-18.0, -9.0, 0.0, 9.0]:
		lamp(x, -0.4, 28.6 if x == 0.0 else 30.0, 3.0, 0.3)


# ------------------------------------------------------------------ at street level

## A market stall: a counter, goods behind it and an awning.
func _stall(x: float, z: float, yaw_deg: float, color: String) -> void:
	prop(Vector3(x, 0, z), yaw_deg, [
		[Vector3(0, 0.5, 0.8), Vector3(3.0, 1.0, 0.7), "wood"],
		[Vector3(-1.4, 1.2, 0), Vector3(0.1, 2.4, 0.1), "steel"],
		[Vector3(1.4, 1.2, 0), Vector3(0.1, 2.4, 0.1), "steel"],
		[Vector3(-0.8, 0.6, -0.9), Vector3(1.1, 1.2, 0.8), "cream"],
	])
	overhead = true
	prop(Vector3(x, 0, z), yaw_deg, [[Vector3(0, 2.5, 0.3), Vector3(3.3, 0.12, 2.6), color]])
	overhead = false


func _market() -> void:
	_stall(-2.6, -8.8, 180.0, "red")
	_stall(2.4, -8.6, 180.0, "yellow")
	_stall(-3.4, 3.6, 90.0, "orange")
	_stall(3.0, -1.6, 0.0, "white")
	_stall(-1.0, 13.2, 15.0, "sign")
	crate(-6.4, 0, -8.8, 1.2, 1.2, 10.0)
	crate(6.4, 0, -8.9, 1.0, 1.0, 25.0)
	fill(-7.4, -6.2, 0, 2.3, -1.4, 1.4, "orange")
	# Under the ramps: a repair yard, open on both sides.
	van(-22.5, 0, -2.2, 12.0, "orange")
	car(-30.4, 0, 2.2, 88.0, "white")
	fill(-41.6, -41.3, 0, 3.4, -4.6, 1.4, "brick")
	fill(-33.4, -32.0, 0, 1.0, -4.4, -2.2, "steel")
	crate(-39.6, 0, 3.8, 1.2, 1.2)
	crate(-39.8, 0, 2.5, 1.0, 1.0, 15.0)
	fill(-19.6, -18.2, 0, 1.8, 2.6, 4.2, "navy")


func _car_park() -> void:
	# x -60..-33, z 15.4..42: open at the sides, a ramp up at either end of it and
	# a stairwell in the corner next to the freeway.
	var up_1 := [-58.0, -47.0, 17.0, 22.0]
	var up_2 := [-57.0, -46.0, 36.0, 41.0]
	var steps_1 := [-37.15, -35.25, 18.2, 23.4]
	var steps_2 := [-35.2, -33.3, 18.2, 23.4]
	slab(-60, -33, 15.4, 42, PARK_1, "pier", 0.3, [up_1, steps_1])
	slab(-60, -33, 15.4, 42, PARK_2, "pier", 0.3, [up_2, steps_2])
	incline(Vector3(-58, 0, 19.5), Vector3(-47, PARK_1, 19.5), 4.8, "asphalt", "yellow")
	incline(Vector3(-46, PARK_1, 38.5), Vector3(-57, PARK_2, 38.5), 4.8, "asphalt", "yellow")
	guard(up_1, PARK_1, "parapet", ["x1"])
	guard(up_2, PARK_2, "parapet", ["x0"])
	stairwell(Vector3(-36.2, 0, 18.2), [0.0, PARK_1, PARK_2], 5.2, 1.7, 1.95, 1, "steel", "yellow")
	guard(steps_1, PARK_1, "parapet", ["z1", "x1"])
	guard(steps_2, PARK_2, "parapet", ["z0", "x1"])
	# Edges. The gap on the roof is the footbridge.
	for y: float in [PARK_1, PARK_2]:
		rail_x(15.6, -60, -33, y, "parapet", [], 1.0, 0.4)
		rail_x(41.8, -60, -33, y, "parapet", [], 1.0, 0.4)
		rail_z(-59.8, 15.8, 41.6, y, "parapet", [[26.0, 2.0]] if y == PARK_1 else [], 1.0, 0.4)
		rail_z(-33.2, 15.8, 41.6, y, "parapet", [] if y == PARK_1 else [[16.9, 1.9]], 1.0, 0.4)
	for x: float in [-59.7, -42.0, -33.3]:
		for z: float in [15.7, 28.6, 41.7]:
			fill(x - 0.3, x + 0.3, 0, PARK_2 - 0.3, z - 0.3, z + 0.3, "pier")
	for at: Vector2 in [Vector2(-50.5, 28.6), Vector2(-51, 15.7), Vector2(-51, 41.7), Vector2(-42, 22.4)]:
		fill(at.x - 0.3, at.x + 0.3, 0, PARK_2 - 0.3, at.y - 0.3, at.y + 0.3, "pier")
	# Low walls round the ground floor, with ways in on every side.
	rail_x(41.8, -60, -33, 0, "parapet", [[-46.0, 5.0]], 1.0, 0.4)
	rail_x(15.6, -46, -33, 0, "parapet", [[-39.8, 4.0]], 1.0, 0.4)
	rail_z(-59.8, 23.5, 41.6, 0, "parapet", [[33.0, 6.0]], 1.0, 0.4)
	rail_z(-33.2, 25.0, 41.6, 0, "parapet", [[30.0, 4.0]], 1.0, 0.4)
	# Parked cars.
	car(-56.4, 0, 27.0, 90.0, "navy")
	car(-47.0, 0, 31.6, 0.0, "cream")
	car(-44.2, 0, 31.4, 2.0, "red")
	van(-37.0, 0, 37.6, 90.0, "white")
	car(-52.6, 0, 38.6, 91.0, "teal")
	car(-52.4, PARK_1, 33.0, 90.0, "white")
	car(-56.3, PARK_1, 29.8, 88.0, "mustard")
	car(-48.0, PARK_1, 26.6, 0.0, "navy")
	car(-39.6, PARK_1, 38.8, 90.0, "cream")
	car(-44.6, PARK_1, 30.6, 181.0, "red")
	crate(-39.6, PARK_1, 27.4, 1.2, 1.2)
	car(-56.4, PARK_2, 20.4, 90.0, "cream")
	van(-46.6, PARK_2, 24.8, 0.0, "navy")
	car(-51.0, PARK_2, 30.8, 90.0, "white")
	car(-37.2, PARK_2, 33.8, 90.0, "teal")
	fill(-43.0, -40.6, PARK_2, PARK_2 + 1.6, 36.4, 38.4, "steel")
	fill(-39.6, -38.4, PARK_2, PARK_2 + 2.4, 24.0, 28.0, "brick")
	# The footbridge over to the top of the slip road.
	incline(Vector3(-15.4, FREEWAY, 16.9), Vector3(-33, PARK_2, 16.9), 1.9, "steel", "yellow")
	fill(-24.6, -24.0, 0, FREEWAY - 0.1, 16.6, 17.2, "steel")
	# Its name in lights, or at least in yellow.
	fill(-60.1, -60.0, PARK_2 - 1.6, PARK_2 - 0.4, 30.0, 35.0, "yellow")


func _station() -> void:
	# The shop: x -52..-36, z -46..-36.
	wall_x(-36, -52, -36, 0, 3.4, "white", [[-48.8, 4.4, 2.5, 0.9], [-44.4, 2.2, 2.5], [-39.6, 5.0, 2.5, 0.9]], 0.3, "orange")
	wall_x(-46, -52, -36, 0, 3.4, "white", [[-40.0, 2.0, 2.5]])
	wall_z(-52, -45.85, -36.15, 0, 3.4, "white", [[-41.0, 2.0, 2.5]])
	wall_z(-36, -45.85, -36.15, 0, 3.4, "white", [[-40.0, 2.0, 2.5]])
	slab(-52.3, -35.7, -46.3, -35.6, 3.7, "pier", 0.3)
	fill(-51.8, -36.2, 0, 0.03, -45.8, -36.2, "tile")
	fill(-50.6, -49.4, 0, 1.0, -44.6, -40.4, "wood")
	for x: float in [-46.8, -43.4]:
		fill(x - 0.4, x + 0.4, 0, 1.7, -43.6, -38.6, "steel")
	fill(-38.2, -36.2, 0, 2.2, -45.8, -44.8, "teal")
	lamp(-48.0, 3.4, -41.0, 0.3, 5.0)
	lamp(-40.0, 3.4, -41.0, 0.3, 5.0)
	# Up on to its roof from the west, and from there on to the canopy.
	ladder(Vector3(-52.44, 0, -38.0), 3.7, Vector3.LEFT, "yellow", 0.29)
	rail_z(-52.2, -46.3, -35.6, 3.7, "white", [[-38.0, 1.0]], 1.0, 0.2)
	rail_z(-35.8, -46.3, -35.6, 3.7, "white", [], 1.0, 0.2)
	rail_x(-46.2, -52.1, -35.9, 3.7, "white", [], 1.0, 0.2)
	rail_x(-35.7, -52.1, -35.9, 3.7, "white", [[-41.0, 2.0]], 1.0, 0.2)
	fill(-49.4, -46.8, 3.7, 5.3, -40.6, -38.6, "steel")
	fill(-39.6, -38.0, 3.7, 4.8, -43.6, -41.6, "steel")
	# The canopy, x -46..-30, z -31..-17, and the pumps under it.
	fill(-46, -30, 4.8, 5.2, -31, -17, "white")
	incline(Vector3(-41, 3.7, -35.6), Vector3(-41, 5.2, -31), 1.9, "steel", "yellow")
	rail_x(-30.9, -46, -30, 5.2, "orange", [[-41.0, 2.0]], 0.9, 0.2)
	rail_x(-17.1, -46, -30, 5.2, "orange", [], 0.9, 0.2)
	rail_z(-45.9, -30.8, -17.2, 5.2, "orange", [], 0.9, 0.2)
	rail_z(-30.1, -30.8, -17.2, 5.2, "orange", [], 0.9, 0.2)
	crate(-33.6, 5.2, -20.6, 1.2, 1.2)
	fill(-42.6, -40.0, 5.2, 6.5, -24.6, -22.6, "steel")
	for x: float in [-42.0, -34.0]:
		fill(x - 0.7, x + 0.7, 0, 0.2, -27.6, -20.4, "paving")
		for z: float in [-26.8, -21.2]:
			fill(x - 0.25, x + 0.25, 0, 4.8, z - 0.25, z + 0.25, "steel")
		for z: float in [-25.3, -22.7]:
			fill(x - 0.4, x + 0.4, 0.2, 1.9, z - 0.6, z + 0.6, "red")
		lamp(x, 4.8, -24.0, 0.8, 5.0)
	car(-38.2, 0, -24.4, 4.0, "white")
	car(-46.2, 0, -21.6, 176.0, "teal")
	# The car wash: a way through, end to end.
	for x: float in [-30.2, -25.0]:
		fill(x - 0.2, x + 0.2, 0, 3.2, -46.4, -35.4, "navy")
	overhead = true
	fill(-30.4, -24.8, 3.2, 3.5, -46.4, -35.4, "white")
	overhead = false
	fill(-29.8, -28.6, 0, 2.6, -41.6, -40.4, "blue")
	fill(-26.6, -25.4, 0, 2.6, -40.0, -38.8, "blue")
	# The price on a pole.
	fill(-27.2, -26.8, 0, 7.6, -19.2, -18.8, "steel")
	fill(-28.4, -25.6, 4.8, 7.8, -19.3, -18.7, "orange")


func _streets() -> void:
	# Between the car park and the ramp, and between the ramp and the station:
	# each is cut up so that it is never one long lane.
	bus(-36.0, 0, 9.4, 84.0, "red")
	car(-52.0, 0, 11.0, 95.0, "white")
	lorry(-52.0, 0, -9.6, 90.0, "navy")
	car(-40.6, 0, -8.4, 82.0, "mustard")
	fill(-31.6, -28.6, 0, 2.6, -14.6, -13.4, "sign")
	fill(-22.6, -21.4, 0, 2.6, 8.4, 11.4, "yellow")
	barrier(-27.4, 0, 12.4, 90.0, 3.4)
	barrier(-20.0, 0, -9.0, 40.0, 3.4)
	van(-20.6, 0, 22.6, 5.0, "white")
	car(-24.0, 0, 38.6, 80.0, "navy")
	crate(-29.6, 0, 44.8, 1.4, 1.4, 20.0)
	crate(-18.4, 0, 43.2, 1.2, 1.2)
	container(-20.4, 0, -40.8, 0.0, "rust")
	container(-13.6, 0, -34.6, 90.0, "mustard", true)
	crate(-17.3, 0, -40.2, 1.3, 1.3)
	car(-12.4, 0, -44.2, 70.0, "cream")
	fill(-20.6, -19.2, 0, 1.1, -24.2, -21.0, "paving")
	fill(-20.4, -19.4, 1.1, 1.9, -24.0, -21.2, "leaf")
	fill(-12.4, -11.0, 0, 1.1, -27.4, -24.2, "paving")
	fill(-12.2, -11.2, 1.1, 1.9, -27.2, -24.4, "leaf")
	tree(-57.6, 0, -16.4, 6.0, 3.0, 20.0)
	tree(-57.0, 0, -29.0, 7.0, 3.4, 50.0)
	tree(-16.6, 0, 46.6, 6.4, 3.0, 35.0)
	fill(-62.6, -61.2, 0, 1.1, -34.0, -24.0, "paving")
	fill(-62.4, -61.4, 1.1, 1.9, -33.8, -24.2, "leaf")
	car(-60.6, 0, -40.8, 5.0, "red")
	# Street lamps.
	for at: Vector2 in [Vector2(-29.8, 6.4), Vector2(-23.0, -12.6), Vector2(-61.4, -20.0)]:
		fill(at.x - 0.1, at.x + 0.1, 0, 6.6, at.y - 0.1, at.y + 0.1, "steel")


func _base() -> void:
	_depot()
	# A noise barrier with five ways through: the ramp of the flyover and two gaps
	# on either side of it, each with something standing in front of it. No door
	# of the depot is behind one of them.
	for run: Vector2 in [Vector2(-50, -40.5), Vector2(-35, -16), Vector2(-11, -5.4), Vector2(5.4, 11), Vector2(16, 24.8), Vector2(27.2, 30), Vector2(35.5, 50)]:
		fill(-66, -65.5, 0, 4.4, run.x, run.y, "tower")
		fill(-66.1, -65.4, 4.4, 4.6, run.x, run.y, "orange")
	fill(-66, -65.5, 0, PARK_1 - 0.2, 24.8, 27.2, "tower")
	van(-62.6, 0, -13.2, 2.0, "white")
	bus(-62.4, 0, 14.6, 4.0, "yellow")
	fill(-68.6, -67.8, 0, 2.6, -1.8, 1.8, "parapet")
	crate(-73.6, 0, -19.6, 1.4, 1.4)
	crate(-73.4, 0, 14.2, 1.2, 1.2, 15.0)
	container(-73.0, 0, 32.8, 0.0, "orange")
	container(-73.0, 0, -36.6, 0.0, "orange")


func _depot() -> void:
	hall(-87, -75, -46, 44, DEPOT,
			[[-43.4, 2.4, 2.6], [-25.4, 2.6, 2.6], [-8.4, 2.6, 2.6], [8.2, 2.6, 2.6], [20.2, 2.6, 2.6], [26.0, 1.8, 5.6, PARK_1, false], [41.0, 2.4, 2.6]],
			[[-33.0, 2.8, 2.6], [-17.0, 2.8, 2.6], [0.0, 2.8, 2.6], [14.2, 2.8, 2.6], [26.0, 2.6, DEPOT, PARK_1, false], [35.4, 2.8, 2.6]],
			{wall = "plaster", inner = "tile", floor = "paving", roof = "pier", trim = "orange"})
	wall_x(-25.0, -87, -78.35, 0, DEPOT, "tile", [[-84.2, 2.6, 2.6]], 0.3, "orange")
	wall_x(7.2, -87, -78.35, 0, DEPOT, "tile", [[-80.6, 2.6, 2.6]], 0.3, "orange")
	# Upstairs, across the lobby and over the street to the car park.
	flight(Vector3(-79.45, 0, 33.4), Vector3(-79.45, PARK_1, 27.6), 2.2, "steel", "yellow", [1])
	fill(-81.0, -75.0, PARK_1 - 0.2, PARK_1, 24.4, 27.6, "steel")
	rail_z(-80.94, 24.4, 27.6, PARK_1, "yellow")
	rail_x(24.46, -81.0, -78.35, PARK_1, "yellow")
	for z: float in [24.76, 27.24]:
		rail_x(z, -78.05, -75.4, PARK_1, "yellow")
	fill(-75.0, -60.0, PARK_1 - 0.2, PARK_1, 24.9, 27.1, "steel")
	for z: float in [24.85, 27.15]:
		fill(-75.0, -59.6, PARK_1 - 0.2, PARK_1 + 2.4, z - 0.1, z + 0.1, "white")
		fill(-75.0, -59.6, PARK_1 + 1.9, PARK_1 + 2.1, z - 0.12, z + 0.12, "orange")
	for z: float in [24.6, 27.4]:
		fill(-69.4, -69.0, 0, PARK_1 - 0.2, z - 0.2, z + 0.2, "steel")
	overhead = true
	fill(-75.0, -59.6, PARK_1 + 2.4, PARK_1 + 2.6, 24.65, 27.35, "tower")
	overhead = false
	# The workshop.
	shelves(-87, -86.3, 0, -40.6, -34.6, 2.2, "steel", "dark")
	fill(-87, -85.8, 0, 0.95, -32.4, -27.6, "wood")
	for z: float in [-37.4, -36.6]:
		box(Vector3(-83.0, 0.55, z), Vector3(1.1, 1.1, 0.35), "tyre")
	fill(-80.6, -79.0, 0, 1.4, -45.8, -44.6, "red")
	# The mess: tables, a counter.
	fill(-87, -86.1, 0, 1.05, -12.0, -6.4, "white")
	fill(-87, -86.4, 1.05, 2.4, -11.6, -9.4, "steel")
	for z: float in [-19.8, -1.0]:
		fill(-84.0, -82.8, 0, 0.8, z - 1.4, z + 1.4, "wood")
	fill(-79.8, -78.8, 0, 1.9, -13.2, -11.8, "red")
	# Lockers and stores.
	shelves(-87, -86.4, 0, 12.0, 19.2, 2.0, "navy", "dark", 0.8)
	fill(-84.4, -84.0, 0, 0.45, 13.0, 17.6, "wood")
	shelves(-87, -86.3, 0, 24.0, 32.4, 2.2, "wood", "steel")
	crate(-83.6, 0, 23.2, 1.2, 1.2, 14.0)
	fill(-84.2, -83.0, 0, 1.0, 28.4, 30.6, "wood")
	# Things in the way of a long look down the lobby.
	fill(-78.0, -76.8, 0, 2.2, -39.2, -37.8, "wood")
	fill(-76.6, -75.5, 0, 2.0, -30.4, -29.0, "steel")
	fill(-78.0, -76.8, 0, 2.2, -21.6, -20.2, "navy")
	fill(-76.6, -75.5, 0, 1.2, -4.0, -2.0, "wood")
	fill(-76.6, -75.5, 0, 2.2, 3.4, 4.8, "steel")
	fill(-78.0, -76.8, 0, 2.0, 17.0, 18.2, "wood")
	fill(-76.6, -75.5, 0, 2.2, 31.0, 32.4, "navy")


# ------------------------------------------------------------------ round the edge

## A building with rows of windows, on the edge of the map facing in.
func _facade(x0: float, x1: float, z0: float, z1: float, high: float, color: String, foot := -0.4) -> void:
	const glass := "glassy"
	fill(x0, x1, foot, high, z0, z1, color)
	var y := foot + 1.8
	while y + 1.7 < high:
		fill(x0 - 0.04, x1 + 0.04, y, y + 1.5, z0 - 0.04, z1 + 0.04, glass)
		y += 3.4


func _skyline() -> void:
	# North side; the south is its twin. The freeway goes through the middle one.
	overhead = true
	_facade(-75, -58, 50, 56, 13.0, "brick")
	_facade(-58, -44, 50, 57, 20.0, "plaster")
	_facade(-44, -27, 50, 55, 10.5, "tower")
	_facade(-27, -11, 50, 56, 17.0, "brick")
	fill(-11, 11, -0.4, 18.5, 50, 56, "pier")
	fill(-8.6, 8.6, FREEWAY, FREEWAY + 5.0, 49.9, 50, "tyre")
	_facade(11, 26, 50, 56, 12.0, "plaster")
	_facade(26, 45, 50, 57, 22.0, "tower")
	_facade(45, 61, 50, 55, 14.0, "brick")
	_facade(61, 75, 50, 56, 17.0, "plaster")
	# West side, over the depot; the east is its twin.
	_facade(-87, -75, -50, -30, 14.0, "plaster", DEPOT + 0.4)
	_facade(-86, -75, -30, -12, 21.0, "tower", DEPOT + 0.4)
	_facade(-87, -75, -12, 9, 11.0, "brick", DEPOT + 0.4)
	_facade(-86, -75, 9, 31, 18.0, "plaster", DEPOT + 0.4)
	_facade(-87, -75, 31, 50, 12.5, "tower", DEPOT + 0.4)
	fill(-87, -75, -0.4, DEPOT + 0.4, -50, -46.4, "plaster")
	fill(-87, -75, -0.4, DEPOT + 0.4, 44.4, 50, "tower")
	overhead = false


# ------------------------------------------------------------------ light

## Early on a clear morning, with the sun along the street and long shadows
## from the freeway. At night the street lamps and the car park are on.
func build_environment() -> void:
	var l := DayLight.new()
	l.own_hour = 9.2
	l.sun_angles = Vector3(-34.0, 62.0, 0.0)
	l.sun_color = Color(1.0, 0.9, 0.76)
	l.sun_energy = 0.72
	l.sky_top = Color(0.24, 0.44, 0.74)
	l.sky_horizon = Color(0.86, 0.83, 0.78)
	l.ambient_color = Color(0.86, 0.82, 0.78)
	l.ambient_energy = 0.52
	l.ambient_sky = 0.3
	l.fog_color = Color(0.82, 0.82, 0.82)
	l.fog_density = 0.0011
	l.shadow_distance = 120.0
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 0.8
	l.night_ambient = 0.72
	add_light(l)
	var street := Color(1.0, 0.78, 0.48)
	for side: float in [-1.0, 1.0]:
		l.add_lamp(Vector3(9 * side, -0.9, 30 * side), 13.0, 1.0, 1.2)
		l.add_lamp(Vector3(-13 * side, -0.9, -30 * side), 12.0, 1.0, 1.2)
		l.add_lamp(Vector3(29.8 * side, 6.7, -6.4 * side), 17.0, 0.0, 1.8, street, Vector3(0.5, 0.2, 0.5))
		l.add_lamp(Vector3(23.0 * side, 6.7, 12.6 * side), 17.0, 0.0, 1.8, street, Vector3(0.5, 0.2, 0.5))
		l.add_lamp(Vector3(61.4 * side, 6.7, 20.0 * side), 18.0, 0.0, 1.7, street, Vector3(0.5, 0.2, 0.5))
		l.add_lamp(Vector3(46 * side, 10.2, -5.15 * side), 18.0, 0.0, 1.6, street, Vector3(0.5, 0.2, 0.5))
		l.add_lamp(Vector3(38 * side, 4.4, 24 * side), 15.0, 0.0, 1.7, Color(0.9, 0.95, 1.0))
		l.add_lamp(Vector3(44 * side, 3.0, 41 * side), 11.0, 0.3, 1.5, Color(0.9, 0.95, 1.0))
		l.add_lamp(Vector3(46.5 * side, 2.5, -28 * side), 15.0, 0.0, 1.3, Color(0.86, 1.0, 0.9), Vector3(2.0, 0.1, 0.3))
		l.add_lamp(Vector3(46.5 * side, 5.7, -28 * side), 14.0, 0.0, 1.1, Color(0.86, 1.0, 0.9), Vector3(2.0, 0.1, 0.3))
		l.add_lamp(Vector3(9.2 * side, 11.6, 20.4 * side), 19.0, 0.0, 1.7, street, Vector3(0.3, 0.3, 0.8))
		for z: float in [-36.0, -16.0, 0.0, 16.0, 35.0]:
			l.add_lamp(Vector3(-82.4 * side, 5.0, z * side), 17.0, 0.5, 1.4, Color(0.95, 0.97, 1.0))
			l.add_lamp(Vector3(-76.6 * side, 5.0, z * side), 12.0, 0.35, 1.1, Color(0.95, 0.97, 1.0))
		l.add_lamp(Vector3(-67.6 * side, 5.4, 26.0 * side), 10.0, 0.4, 1.0, Color(0.95, 0.97, 1.0))
	l.add_lamp(Vector3(0, 4.6, 0), 15.0, 0.4, 1.7, Color(1.0, 0.86, 0.6), Vector3(0.4, 0.2, 0.4))
