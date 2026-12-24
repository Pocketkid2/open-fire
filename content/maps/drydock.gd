extends KitMap
## Drydock: a car ferry propped up on blocks in an empty dock.
##
## 174 x 90 m, the same after half a turn. Orange comes from the west, Blue from
## the east, each out of a customs shed with six doors to the yard before it. The
## ferry has a bow at either end, so it is its own twin, and it lies
## across the whole middle of the map with a way through on every deck:
##
##   17 m   the walkway of the gantry crane, from quay to quay over everything
##   12 m   a wheelhouse at each end
##    9 m   the sun deck, with the funnels and the lifeboats
##    5 m   the passenger deck: a saloon with a promenade round it
##    0 m   the car deck, open at both bows, level with the quays
##   -5 m   the engine room, and a ledge along each side of the dock
##  -10 m   the floor of the dock, and the crawl of keel blocks under the hull
##
## Ladders go up both legs of the crane, to the wheelhouses from the sun deck, and
## to the top of the section in the yard.
##
## The quays: on one side a plate shop, whose upper floor has a gangway to the
## passenger deck; on the other a yard with a section of the next ship. A tunnel
## runs from the floor of the dock to a pump house before each base, and a covered
## passage from there into the customs shed.

const DOCK := -10.0
const LEDGE := -5.0
const ENGINE := -4.8
const SALOON := 5.0
const SUN := 9.0
const BRIDGE := 12.2
const CRANE := 17.0
## Half the length and half the width of the dock, and of its narrower floor.
const LONG := 52.0
const WIDE := 15.0
const FLOOR_WIDE := 12.5
## Half the width of the ship.
const BEAM := 8.0


func build() -> void:
	display_name = "Drydock"
	palette.merge({
		"quay": Color(0.47, 0.46, 0.43),
		"dock": Color(0.4, 0.42, 0.4),
		"wet": Color(0.29, 0.32, 0.32),
		"hull": Color(0.13, 0.2, 0.32),
		"boot": Color(0.5, 0.15, 0.12),
		"ship": Color(0.72, 0.72, 0.69),
		"deck": Color(0.42, 0.33, 0.24),
		"car_deck": Color(0.3, 0.33, 0.32),
		"machine": Color(0.33, 0.45, 0.38),
		"steel": Color(0.48, 0.5, 0.53),
		"rusty": Color(0.46, 0.27, 0.17),
		"crane": Color(0.72, 0.51, 0.07),
		"brick": Color(0.47, 0.27, 0.2),
		"trim": Color(0.6, 0.57, 0.5),
		"oak": Color(0.4, 0.27, 0.16),
		"seat": Color(0.18, 0.36, 0.42),
		"brass": Color(0.72, 0.55, 0.2),
		"line": Color(0.72, 0.71, 0.66),
		"tyre": Color(0.09, 0.09, 0.1),
		"white": Color(0.68, 0.68, 0.65),
		"red": Color(0.66, 0.14, 0.11),
		"orange": Color(0.88, 0.38, 0.1),
		"blue": Color(0.12, 0.4, 0.72),
		"lamp": Color(1.0, 0.95, 0.82),
	})
	unlit = ["lamp"]
	twin_colors = {"orange": "blue", "red": "teal"}

	_quays()
	_dock()
	_pump_house()
	_hull()
	_engine_room()
	_car_deck()
	_passenger_deck()
	_sun_deck()
	_stair_casing()
	_gangways()
	_gantry_crane()
	_plate_shop()
	_yard()
	_west_quay()
	_customs_shed()
	_boundary()

	# [x, z] and which gap in the wall it faces.
	for p: Array in [[-85.0, -42.0, -37.0], [-81.2, -42.4, -37.0], [-85.0, -30.6, -37.0], [-81.2, -29.0, -37.0],
			[-85.0, -22.0, -16.0], [-81.2, -22.6, -16.0], [-85.2, -10.6, -16.0], [-81.2, -9.0, -16.0], [-85.2, -3.0, 1.0], [-81.2, 6.0, 1.0],
			[-85.0, 11.4, 17.0], [-81.2, 11.8, 17.0], [-85.0, 22.6, 17.0], [-81.2, 25.2, 31.8], [-85.0, 36.8, 31.8], [-81.2, 41.4, 31.8]]:
		spawn_to(p[0], p[1], -78.2, p[2])
	lookout(-55.4, 1.7, 15.6, -72.0)

	hotspot(Vector3(0, CRANE, -9)) # on the crane
	hotspot(Vector3(-24, BRIDGE, 1)) # wheelhouse
	hotspot(Vector3(-16, SUN, -4)) # sun deck
	hotspot(Vector3(-20, SALOON, 0)) # the saloon
	hotspot(Vector3(-26, 0, 4)) # the car deck
	hotspot(Vector3(-20, ENGINE, 3)) # engine room
	hotspot(Vector3(-8, DOCK, 10)) # beside the hull
	hotspot(Vector3(-28, SALOON, 34)) # upstairs in the plate shop
	hotspot(Vector3(-30, 0, -28)) # the yard

	point_spot(Vector3(-40, 0, -26)) # the yard
	point_spot(Vector3(-22, 0.35, -34)) # beside the section of the next ship
	point_spot(Vector3(-44, 0, 28)) # the plate shop
	point_spot(Vector3(-24, SALOON, 30)) # upstairs in it
	point_spot(Vector3(-26, 0, 20)) # the quay
	point_spot(Vector3(-26, SALOON, 0)) # the saloon
	point_spot(Vector3(-24, 0, 0)) # the car deck
	point_spot(Vector3(-38, DOCK, -2)) # the floor of the dock, off the bow
	point_spot(Vector3(0, 0, 28)) # under the crane
	point_spot(Vector3(0, SUN, 2)) # sun deck
	point_spot(Vector3(-6, DOCK, 2)) # under the hull
	hill_spot(Vector3(0, 0, 4))
	hill_spot(Vector3(0, SUN, 2))
	hill_spot(Vector3(0, DOCK, 0))


# ------------------------------------------------------------------ the dock

func _quays() -> void:
	twin = ALONE
	slab(-75, 75, -45, 45, 0.0, "quay", 0.6, [[-LONG, LONG, -WIDE, WIDE], [-63.2, -58.3, -31.6, -22.0], [58.3, 63.2, 22.0, 31.6]])
	twin = TURNED
	# A pale kerb round the dock, and the rails the crane runs on.
	fill(-LONG - 0.6, LONG + 0.6, 0, 0.03, WIDE, WIDE + 0.6, "trim")
	fill(-LONG - 0.6, -LONG, 0, 0.03, -WIDE, WIDE, "trim")
	for z: float in [18.0, 29.0]:
		fill(-50, 50, 0, 0.05, z - 0.07, z + 0.07, "rusty")


func _dock() -> void:
	twin = ALONE
	fill(-LONG, LONG, DOCK - 0.4, DOCK, -FLOOR_WIDE, FLOOR_WIDE, "wet")
	twin = TURNED
	# The sides come up in two steps. The ledge half-way is wide enough to walk.
	wall_x(FLOOR_WIDE + 0.2, -LONG, LONG, DOCK, LEDGE - 0.4, "dock", [[42.5, 3.0, 2.9]], 0.4)
	fill(-LONG, LONG, LEDGE - 0.4, LEDGE, FLOOR_WIDE, WIDE + 0.4, "dock")
	fill(-LONG, LONG, LEDGE, -0.6, WIDE, WIDE + 0.4, "dock")
	fill(-LONG - 0.4, -LONG, DOCK - 0.4, -0.6, -WIDE - 0.4, WIDE + 0.4, "dock")
	for x: float in [-36.0, -24.0, -12.0, 2.0, 14.0, 34.0]:
		fill(x - 0.5, x + 0.5, LEDGE, -0.6, WIDE - 0.25, WIDE, "trim")
	# From the quay to the ledge, and on from there to the floor.
	fill(-LONG, -50, -0.3, 0, FLOOR_WIDE, WIDE, "steel")
	flight(Vector3(-42, LEDGE, 13.825), Vector3(-50, 0, 13.825), 2.35, "steel", "crane", [-1])
	rail_x(FLOOR_WIDE + 0.06, -LONG, -50, 0, "crane")
	fill(-33, -30, LEDGE - 0.3, LEDGE, 10.0, FLOOR_WIDE, "steel")
	flight(Vector3(-22, DOCK, 11.2), Vector3(-30, LEDGE, 11.2), 2.2, "steel", "crane", [1, -1])
	rail_x(10.06, -33, -30, LEDGE, "crane")
	rail_z(-32.94, 10.0, FLOOR_WIDE, LEDGE, "crane")
	rail_x(FLOOR_WIDE + 0.06, -42, LONG, LEDGE, "crane", [[-31.6, 2.6], [-20, 2.4], [35.0, 2.2]], 1.0, 0.12)
	# Rails along the edge of the quay, with gaps for the stairs and gangways.
	rail_x(WIDE + 0.2, -LONG, LONG, 0, "crane", [[-51.0, 2.0], [26.0, 2.6]], 1.0, 0.12)
	rail_z(-LONG - 0.2, -WIDE, WIDE, 0, "crane", [[0.0, 7.4]], 1.0, 0.12)
	# Blocks under the keel, and props against the sides of the hull.
	for i in 6:
		var x := -33.0 + i * 6.0
		fill(x - 0.6, x + 0.6, DOCK, -7.2, -0.9, 0.9, "oak")
		fill(x - 2.6, x - 1.4, DOCK, -7.2, 4.6, 5.8, "oak")
		fill(x + 0.8, x + 2.0, DOCK, -7.2, -5.8, -4.6, "oak")
	overhead = true
	for x: float in [-28.0, -14.0, -4.0, 8.0, 18.0, 30.0]:
		strut(Vector3(x, -1.6, WIDE), Vector3(x, -2.4, BEAM), 0.35, "oak")
	overhead = false
	# Left on the floor of the dock.
	fill(-48.6, -46.0, DOCK, DOCK + 1.2, -9.6, -7.0, "rusty")
	fill(-48.0, -44.6, DOCK, DOCK + 1.6, 3.4, 5.0, "steel")
	crate(-41.0, DOCK, -9.4, 1.3, 1.3, 15.0)
	fill(-13.0, -10.2, DOCK, DOCK + 1.1, 9.6, 10.8, "steel")
	fill(-1.0, 0.8, DOCK, DOCK + 2.0, 9.4, 11.0, "red")
	fill(17.0, 19.6, DOCK, DOCK + 1.2, 10.2, 11.4, "oak")
	fill(27.0, 28.2, DOCK, DOCK + 2.2, 8.6, 11.4, "steel")
	for x: float in [-49.0, -24.0, 4.0, 24.0]:
		fill(x - 2.0, x + 2.0, DOCK, DOCK + 0.02, -11.6, -9.0, "hull")
	# On the ledge.
	fill(-8.6, -6.6, LEDGE, LEDGE + 1.0, 14.0, WIDE, "oak")
	fill(12.0, 13.2, LEDGE, LEDGE + 1.6, 13.9, WIDE, "steel")
	fill(43.0, 45.0, LEDGE, LEDGE + 1.2, 13.9, WIDE, "rusty")


func _pump_house() -> void:
	# x -66..-55, z -33..-18: stairs down to the level of the dock floor, and a
	# tunnel along to it.
	wall_x(-18.15, -66, -55, 0, 4.4, "brick", [[-63.4, 2.2, 2.7], [-58.0, 2.4, 2.4, 1.0]], 0.3, "trim")
	wall_x(-32.85, -66, -55, 0, 4.4, "brick", [[-57.0, 2.0, 2.7]], 0.3, "trim")
	wall_z(-65.85, -32.7, -18.3, 0, 4.4, "brick", [[-24.0, 2.4, 2.7]], 0.3, "trim")
	wall_z(-55.15, -32.7, -18.3, 0, 4.4, "brick", [[-20.4, 2.2, 2.7], [-27.0, 3.0, 2.4, 1.0]], 0.3, "trim")
	overhead = true
	fill(-66.4, -54.6, 4.4, 4.8, -33.4, -17.6, "steel")
	fill(-64, -57, 4.8, 5.6, -30, -21, "steel")
	overhead = false
	stairwell(Vector3(-61.95, 0, -22), [DOCK, LEDGE, 0.0], 7.6, 2.1, 2.35, -1, "steel", "crane", 2.0)
	guard([-63.2, -58.3, -31.6, -22.0], 0, "crane", ["z1"])
	rail_z(-60.78, -23.4, -21.94, 0, "crane")
	rail_x(-22.06, -63.2, -60.9, 0, "crane")
	# The shaft, the tunnel, and pumps in it.
	fill(-63.6, -63.2, DOCK - 0.4, -0.6, -32.0, -18.8, "dock")
	fill(-58.3, -57.9, DOCK - 0.4, -0.6, -32.0, -22.0, "dock")
	fill(-63.2, -58.3, DOCK - 0.4, -0.6, -32.0, -31.6, "dock")
	fill(-63.2, -58.3, DOCK - 0.4, DOCK, -31.6, -22.0, "wet")
	fill(-63.2, -40.6, DOCK - 0.4, DOCK, -22.0, -18.8, "wet")
	fill(-63.2, -40.6, DOCK + 3.2, DOCK + 3.6, -22.4, -18.4, "dock")
	fill(-57.9, -40.6, DOCK - 0.4, DOCK + 3.2, -22.4, -22.0, "dock")
	fill(-63.6, -44.4, DOCK - 0.4, DOCK + 3.2, -18.8, -18.4, "dock")
	fill(-44.0, -41.0, DOCK - 0.4, DOCK, -18.8, -FLOOR_WIDE, "wet")
	fill(-44.4, -40.6, DOCK + 3.2, DOCK + 3.6, -18.4, -FLOOR_WIDE - 0.4, "dock")
	fill(-44.4, -44.0, DOCK - 0.4, DOCK + 3.2, -18.8, -FLOOR_WIDE - 0.4, "dock")
	fill(-41.0, -40.6, DOCK - 0.4, DOCK + 3.2, -22.0, -FLOOR_WIDE - 0.4, "dock")
	fill(-63.2, -58.3, DOCK + 3.6, -0.6, -22.0, -21.6, "dock")
	fill(-54.6, -51.8, DOCK, DOCK + 1.5, -21.9, -20.6, "machine")
	fill(-49.2, -47.6, DOCK, DOCK + 2.2, -20.0, -18.8, "machine")
	fill(-57.9, -44.4, DOCK + 2.7, DOCK + 2.95, -19.1, -18.85, "red")
	for x: float in [-56.0, -46.0]:
		lamp(x, DOCK + 3.2, -20.4, 2.4, 0.25)
	fill(-65.6, -64.4, 0, 1.6, -32.4, -28.4, "machine")
	fill(-57.6, -55.6, 0, 1.0, -24.6, -23.4, "machine")


# ------------------------------------------------------------------ the ferry

func _hull() -> void:
	# Below the car deck: a double bottom, plated sides, and two bows.
	twin = ALONE
	fill(-36, 36, -7.2, ENGINE, -7.4, 7.4, "boot")
	twin = TURNED
	wall_x(BEAM - 0.2, -36, 36, -6.4, -0.4, "hull", [[-20.0, 2.6, 4.2, 1.6, false], [6.0, 3.0, 3.8, 2.4, false]], 0.4, "rusty")
	wall_z(-35.8, -7.6, 7.6, ENGINE, -0.4, "hull", [], 0.4)
	fill(-40.5, -36, -5.6, -0.4, -6.0, 6.0, "hull")
	fill(-43.6, -40.5, -3.6, -0.4, -4.4, 4.4, "hull")
	# Up to the passenger deck, with a row of ports.
	var ports := []
	for x: float in [-32.0, -26.5, -14.0, -8.5, -3.0, 3.0, 8.5, 14.0, 20.0, 32.0]:
		ports.append([x, 1.6, 2.5, 1.3, false])
	ports.append([26.0, 2.4, 2.8])
	wall_x(BEAM - 0.2, -36, 36, 0, SALOON - 0.4, "hull", ports, 0.4)
	fill(-36, 36, -0.4, 0.0, BEAM - 0.4, BEAM, "hull")
	fill(-36, 36, SALOON - 0.9, SALOON - 0.4, BEAM, BEAM + 0.05, "line")
	# The bows narrow to the width of the ramp.
	for s: float in [-1.0, 1.0]:
		box(Vector3(-40.0, 1.0, 6.15 * s), Vector3(8.8, 5.2, 0.4), "hull", 23.0 * s)
		box(Vector3(-39.6, -0.2, 5.2 * s), Vector3(8.6, 0.4, 2.2), "car_deck", 23.0 * s)
	fill(-44.0, -36, -0.4, 0, -4.4, 4.4, "car_deck")
	# The propeller, the shaft and the rudder.
	fill(-41.2, -36, -6.6, -6.0, -0.3, 0.3, "steel")
	for deg: float in [0.0, 90.0]:
		var blade := Vector3(0.3, 4.4, 0.9) if deg == 0.0 else Vector3(0.3, 0.9, 4.4)
		box(Vector3(-39.4, -6.3, 0), blade, "brass")
	fill(-43.6, -42.0, -8.4, -3.6, -0.15, 0.15, "boot")
	fill(-39.9, -38.9, DOCK, -8.6, -0.5, 0.5, "oak")


func _engine_room() -> void:
	# The full width of the ship between the bows, cut in five by bulkheads.
	for x: float in [-26.0, -14.0]:
		wall_z(x, -7.6, 7.6, ENGINE, -0.4, "ship", [[-4.6 if x < -20.0 else 4.8, 2.2, 2.6]], 0.3)
	fill(-35.6, 0, ENGINE, ENGINE + 0.02, -7.6, 7.6, "car_deck")
	# Main engines, generators, tanks.
	fill(-12.0, -2.0, ENGINE, ENGINE + 2.4, 3.6, 6.2, "machine")
	fill(-11.0, -3.0, ENGINE + 2.4, ENGINE + 3.0, 4.2, 5.6, "steel")
	fill(-24.4, -18.0, ENGINE, ENGINE + 1.5, -1.4, 0.8, "machine")
	fill(-17.4, -15.2, ENGINE, ENGINE + 2.2, -7.2, -4.4, "steel")
	fill(-34.8, -31.0, ENGINE, ENGINE + 2.6, 3.2, 6.8, "rusty")
	fill(-33.0, -29.0, ENGINE, ENGINE + 1.2, -2.4, -0.8, "machine")
	fill(-9.6, -7.2, ENGINE, ENGINE + 1.1, -6.8, -5.6, "oak")
	crate(-28.4, ENGINE, 5.4, 1.2, 1.2)
	crate(-23.0, ENGINE, -5.8, 1.1, 1.1, 12.0)
	fill(-35.4, 0, -1.0, -0.75, 6.9, 7.2, "red")
	for x: float in [-30.5, -20.0, -7.0]:
		lamp(x, -0.4, 2.6, 2.6, 0.3)
		lamp(x, -0.4, -4.6, 2.6, 0.3)


func _car_deck() -> void:
	twin = ALONE
	slab(-36, 36, -7.6, 7.6, 0.0, "car_deck", 0.4, [STEPS_DOWN, _turned(STEPS_DOWN)])
	twin = TURNED
	# The ramp over to the quay, between the opened doors of the bow.
	fill(-LONG, -44.0, -0.3, 0, -3.6, 3.6, "steel")
	for z: float in [-3.66, 3.66]:
		rail_x(z, -LONG, -44.4, 0, "crane")
	for s: float in [-1.0, 1.0]:
		fill(-44.4, -44.0, 0, 3.6, 4.2 * s, 5.4 * s, "hull")
	for z: float in [-5.0, 5.0]:
		fill(-35, 0, 0, 0.02, z - 0.07, z + 0.07, "line")
	# The last cars aboard never got off.
	lorry(-30.6, 0, -3.8, 90.0, "teal")
	car(-33.0, 0, 5.2, 88.0, "red")
	car(-26.0, 0, 5.6, 92.0, "white")
	van(-19.6, 0, -5.0, 90.0, "white")
	car(-17.4, 0, 1.4, 60.0, "mustard")
	car(-7.0, 0, 5.4, 90.0, "cream")
	car(-10.0, 0, -5.6, 90.0, "navy")
	crate(-1.6, 0, -6.2, 1.2, 1.2)
	fill(-38.6, -37.4, 0, 1.2, 0.8, 3.4, "crane")
	for x: float in [-31.0, -21.0, -8.0]:
		lamp(x, SALOON - 0.4, 5.0, 3.0, 0.3)
		lamp(x, SALOON - 0.4, -5.0, 3.0, 0.3)


func _passenger_deck() -> void:
	twin = ALONE
	slab(-37, 37, -BEAM, BEAM, SALOON, "deck", 0.4, [STEPS_UP, _turned(STEPS_UP)])
	twin = TURNED
	# The promenade goes all the way round; the gap is the gangway's.
	rail_x(BEAM - 0.06, -37, 37, SALOON, "ship", [[-20.0, 2.3]], 1.05)
	rail_z(-36.94, -BEAM, BEAM, SALOON, "ship", [], 1.05)
	# The saloon, x -30..30, z -5.4..5.4.
	var glass := [[-27.0, 3.2, 2.4, 0.95], [-22.8, 2.0, 2.5], [-18.6, 3.2, 2.4, 0.95], [-13.8, 3.2, 2.4, 0.95], [-9.4, 2.0, 2.5],
			[-4.6, 3.6, 2.4, 0.95], [4.6, 3.6, 2.4, 0.95], [9.4, 2.0, 2.5], [13.8, 3.2, 2.4, 0.95], [18.6, 3.2, 2.4, 0.95], [22.8, 2.0, 2.5], [27.0, 3.2, 2.4, 0.95]]
	wall_x(5.3, -30, 30, SALOON, SUN - 0.3, "ship", glass, 0.2)
	wall_z(-29.9, -5.2, 5.2, SALOON, SUN - 0.3, "ship", [[0.0, 2.2, 2.5], [-3.4, 1.8, 2.4, 0.95], [3.4, 1.8, 2.4, 0.95]], 0.2)
	# Benches in rows, a bar, a shop that is shut.
	for x: float in [-27.4, -25.0, -20.2, -17.8]:
		for z: float in [-3.6, 3.6]:
			fill(x - 0.4, x + 0.4, SALOON, SALOON + 0.4, z - 1.3, z + 1.3, "seat")
			fill(x - 0.08, x + 0.08, SALOON + 0.4, SALOON + 1.0, z - 1.3, z + 1.3, "seat")
	fill(-23.6, -22.2, SALOON, SALOON + 2.4, -1.2, 1.2, "oak")
	fill(-8.0, -5.4, SALOON, SALOON + 1.05, 3.4, 4.2, "oak")
	fill(-15.6, -14.6, SALOON, SALOON + 1.0, -4.6, -2.4, "oak")
	for x: float in [-33.6, -11.3, 0.0, 11.3]:
		fill(x - 0.5, x + 0.5, SALOON, SALOON + 1.0, 5.4, 6.1, "orange")
	fill(-34.6, -32.8, SALOON, SALOON + 1.2, -2.6, -1.0, "ship")
	for x: float in [-26.0, -17.5]:
		lamp(x, SUN - 0.3, 0.0, 0.3, 4.0)
	lamp(-7.0, SUN - 0.3, 4.0, 3.0, 0.3)


func _sun_deck() -> void:
	twin = ALONE
	slab(-32, 32, -BEAM, BEAM, SUN, "deck", 0.3, [STEPS_TOP, _turned(STEPS_TOP)])
	twin = TURNED
	rail_x(BEAM - 0.06, -32, 32, SUN, "ship", [], 1.05)
	rail_z(-31.94, -BEAM, BEAM, SUN, "ship", [], 1.05)
	for x: float in [-31.5, -22.0, -8.0, 8.0, 20.0, 31.5]: # the gangway comes in at -20
		fill(x - 0.12, x + 0.12, SALOON, SUN - 0.3, BEAM - 0.3, BEAM - 0.06, "ship")
	# A funnel over each engine, in the colours of the side it stands on.
	fill(-19.6, -16.0, SUN, SUN + 4.4, 0.6, 3.8, "orange")
	fill(-19.64, -15.96, SUN + 2.8, SUN + 3.6, 0.56, 3.84, "white")
	fill(-19.2, -16.4, SUN + 4.4, SUN + 4.8, 1.0, 3.4, "tyre")
	# Lifeboats in their davits, vents, benches back to back.
	for x: float in [-13.0, 11.0]:
		fill(x - 3.0, x + 3.0, SUN + 0.9, SUN + 1.9, 5.6, 7.4, "red")
		fill(x - 2.6, x + 2.6, SUN + 1.9, SUN + 2.5, 5.9, 7.1, "white")
		for dx: float in [-2.2, 2.2]:
			fill(x + dx - 0.15, x + dx + 0.15, SUN, SUN + 0.9, 6.0, 7.0, "steel")
	fill(-5.0, -3.8, SUN, SUN + 1.5, 4.0, 5.2, "ship")
	fill(-14.6, -13.0, SUN, SUN + 1.2, -4.6, -3.4, "ship")
	fill(-25.0, -22.4, SUN, SUN + 0.4, -7.86, -7.1, "oak")
	fill(1.6, 4.2, SUN, SUN + 1.0, -4.0, -3.2, "oak")
	# The wheelhouse, x -30..-22, on legs of its own over the end of the deck.
	fill(-30, -22, SUN, SUN + 0.3, -3.6, 0.6, "ship")
	fill(-30, -22, SUN + 0.3, BRIDGE - 0.3, -3.6, 0.6, "ship")
	fill(-30.6, -21.4, BRIDGE - 0.3, BRIDGE, -4.6, 4.6, "deck")
	fill(-30, -29.7, SUN, BRIDGE - 0.3, 3.6, 3.9, "ship")
	wall_z(-30.4, -4.6, 4.6, BRIDGE, BRIDGE + 2.6, "ship", [[-2.9, 2.8, 2.2, 0.95], [0.0, 2.8, 2.2, 0.95], [2.9, 2.8, 2.2, 0.95]], 0.2)
	wall_z(-21.6, -4.6, 4.6, BRIDGE, BRIDGE + 2.6, "ship", [[-3.0, 2.4, 2.2, 0.95], [0.2, 2.6, 2.2, 0.95], [3.3, 1.9, 2.4]], 0.2)
	wall_x(-4.5, -30.3, -21.7, BRIDGE, BRIDGE + 2.6, "ship", [[-28.0, 3.2, 2.2, 0.95], [-24.0, 3.2, 2.2, 0.95]], 0.2)
	wall_x(4.5, -30.3, -21.7, BRIDGE, BRIDGE + 2.6, "ship", [[-28.0, 3.2, 2.2, 0.95], [-24.0, 3.2, 2.2, 0.95]], 0.2)
	overhead = true
	fill(-30.8, -21.2, BRIDGE + 2.6, BRIDGE + 2.85, -4.8, 4.8, "ship")
	fill(-26.2, -25.8, BRIDGE + 2.85, BRIDGE + 5.6, -0.2, 0.2, "ship")
	fill(-26.9, -25.1, BRIDGE + 4.6, BRIDGE + 4.8, -0.1, 0.1, "ship")
	overhead = false
	fill(-29.4, -28.4, BRIDGE, BRIDGE + 1.05, -2.6, 1.0, "oak")
	fill(-25.4, -24.4, BRIDGE, BRIDGE + 1.05, -1.0, 0.8, "oak")
	# A ladder from the middle of the deck to a landing by its door.
	fill(-21.4, -19.6, BRIDGE - 0.3, BRIDGE, 2.0, 4.6, "deck")
	fill(-19.9, -19.6, SUN, BRIDGE - 0.3, 4.3, 4.6, "ship")
	rail_x(2.06, -21.4, -19.6, BRIDGE, "ship", [[-20.5, 1.0]])
	ladder(Vector3(-20.5, SUN, 1.92), BRIDGE, Vector3.FORWARD, "steel")
	rail_x(4.54, -21.4, -19.6, BRIDGE, "ship")
	rail_z(-19.54, 2.0, 4.6, BRIDGE, "ship")


## Holes in the decks for the stairs on the west side of the casing.
const STEPS_DOWN := [-10.6, -3.0, -2.3, 0.0]
const STEPS_UP := [-10.8, -3.0, -2.3, 0.0]
const STEPS_TOP := [-9.4, -3.0, -2.3, 0.0]


func _turned(hole: Array) -> Array:
	return [-hole[1], -hole[0], -hole[3], -hole[2]]


func _stair_casing() -> void:
	# Three flights straight over one another on each side of the ship's middle,
	# in a casing 26 m long: engine room, car deck, saloon, sun deck.
	stairs(Vector3(-3.0, ENGINE, -1.15), Vector3(-10.6, 0, -1.15), 2.3, "steel")
	stairs(Vector3(-3.0, 0, -1.15), Vector3(-10.8, SALOON, -1.15), 2.3, "steel")
	stairs(Vector3(-3.0, SALOON, -1.15), Vector3(-9.4, SUN, -1.15), 2.3, "steel")
	# Walls round them, with a door at the foot and one at the head.
	wall_x(-2.45, -13, 0, ENGINE, -0.4, "ship", [[-1.5, 2.0, 2.5]], 0.3)
	wall_x(-2.45, -13, 0, 0, SALOON - 0.4, "ship", [[-1.5, 2.0, 2.5], [-11.8, 2.0, 2.5]], 0.3, "crane")
	wall_x(-2.45, -13, 0, SALOON, SUN - 0.3, "ship", [[-1.5, 2.0, 2.5], [-11.9, 2.0, 2.5]], 0.3, "oak")
	wall_z(-12.85, -2.3, 2.3, 0, SALOON - 0.4, "ship", [[-1.2, 1.9, 2.5]], 0.3, "crane")
	wall_z(-12.85, -2.3, 2.3, SALOON, SUN - 0.3, "ship", [[-1.2, 1.9, 2.5]], 0.3, "oak")
	wall_z(-12.85, -2.3, 2.3, ENGINE, -0.4, "ship", [], 0.3)
	# The uptake of the engine beside them, and a wall across the middle.
	fill(-12.7, 0, ENGINE, -0.4, 0.0, 0.15, "ship")
	fill(-12.7, 0, 0, SALOON - 0.4, 0.0, 0.15, "ship")
	fill(-12.7, 0, SALOON, SUN - 0.3, 0.0, 0.15, "ship")
	# On the sun deck, a hut over the head of the stairs.
	wall_x(-2.45, -12.4, -2.6, SUN, SUN + 2.7, "ship", [], 0.3)
	wall_x(0.15, -12.4, -2.6, SUN, SUN + 2.7, "ship", [[-11.2, 1.9, 2.3]], 0.3)
	wall_z(-2.75, -2.3, 0.0, SUN, SUN + 2.7, "ship", [], 0.3)
	wall_z(-12.25, -2.3, 0.0, SUN, SUN + 2.7, "ship", [[-1.2, 1.9, 2.3]], 0.3)
	overhead = true
	fill(-12.6, -2.4, SUN + 2.7, SUN + 2.95, -2.8, 0.37, "ship")
	overhead = false
	for y: float in [-0.4, SALOON - 0.4, SUN - 0.3]:
		lamp(-1.4, y, -1.2, 0.3, 1.6)


func _gangways() -> void:
	# From the ledge to the hole the welders cut in the side of the engine room.
	incline(Vector3(-20, LEDGE, FLOOR_WIDE), Vector3(-20, ENGINE, BEAM - 0.4), 2.2, "steel", "crane")
	# From the quay to the pilot door of the car deck.
	fill(24.8, 27.2, -0.3, 0, BEAM, WIDE, "steel")
	for x: float in [24.86, 27.14]:
		rail_z(x, BEAM + 0.05, WIDE + 0.1, 0, "crane")
	# From the plate shop to the promenade.
	fill(-21.2, -18.8, SALOON - 0.3, SALOON, BEAM, 22.0, "steel")
	for x: float in [-21.14, -18.86]:
		rail_z(x, BEAM, 22.0, SALOON, "crane")
	for x: float in [-21.0, -19.0]:
		fill(x - 0.15, x + 0.15, 0, SALOON - 0.3, 17.0, 17.3, "steel")


# ------------------------------------------------------------------ the crane

func _gantry_crane() -> void:
	# It stands astride the dock at x = 0. Two ladders go up inside its legs, with
	# a platform halfway.
	twin = ALONE
	fill(-1.4, 1.4, CRANE - 0.2, CRANE, -20.0, 20.0, "steel")
	twin = TURNED
	rail_z(-1.34, -20.0, 20.0, CRANE, "crane", [], 1.05)
	fill(-2.25, -1.55, CRANE - 1.6, CRANE - 0.1, -18.3, 18.3, "crane")
	rail_x(19.94, -1.4, 1.4, CRANE, "crane", [[0.0, 1.0]], 1.05)
	const REST := 8.5
	fill(-1.5, 1.5, REST - 0.2, REST, 19.9, 23.2, "steel")
	rail_x(19.96, -1.5, 1.5, REST, "crane")
	rail_x(23.14, -1.5, 1.5, REST, "crane", [[0.0, 1.0]])
	for x: float in [-1.44, 1.44]:
		rail_z(x, 19.9, 23.2, REST, "crane")
		fill(x - 0.1, x + 0.1, 0, REST - 0.2, 22.96, 23.16, "crane")
		fill(x - 0.1, x + 0.1, 0, REST - 0.2, 19.94, 20.14, "crane")
	ladder(Vector3(0, 0, 23.28), REST, Vector3.BACK, "steel")
	ladder(Vector3(0, REST, 20.08), CRANE, Vector3.BACK, "steel")
	# Legs and bracing.
	for x: float in [-3.4, 3.4]:
		for z: float in [18.0, 29.0]:
			fill(x - 0.35, x + 0.35, 0.7, CRANE - 0.3, z - 0.35, z + 0.35, "crane")
			fill(x - 0.6, x + 0.6, 0, 0.9, z - 0.5, z + 0.5, "tyre")
	overhead = true
	for z: float in [18.0, 29.0]:
		fill(-3.4, 3.4, CRANE - 1.1, CRANE - 0.3, z - 0.3, z + 0.3, "crane")
	for x: float in [-3.4, 3.4]:
		fill(x - 0.3, x + 0.3, CRANE - 1.1, CRANE - 0.3, 18.0, 29.0, "crane")
		strut(Vector3(x, 3.0, 18.3), Vector3(x, 8.2, 28.7), 0.3, "crane")
		strut(Vector3(x, 8.4, 28.7), Vector3(x, 15.6, 18.3), 0.3, "crane")
	# The hook, with a plate on it.
	fill(-0.05, 0.05, 15.4, CRANE - 0.2, -0.05, 0.05, "tyre")
	fill(-0.5, 0.5, 14.6, 15.4, -0.5, 0.5, "crane")
	overhead = false
	# Winches on the walkway, by turns left and right.
	fill(-1.28, -0.3, CRANE, CRANE + 1.3, 3.0, 4.4, "crane")
	fill(0.3, 1.28, CRANE, CRANE + 1.3, 10.6, 12.0, "steel")


# ------------------------------------------------------------------ on the quays

func _plate_shop() -> void:
	# x -46..-14, z 22..40: a tall hall to the west, two floors to the east.
	const TALL := 9.6
	wall_x(22.2, -46, -14, 0, SALOON - 0.3, "brick", [[-40.0, 5.0, 4.0], [-31.0, 3.2, 2.6, 1.0], [-24.0, 3.0, 3.0], [-17.4, 3.2, 2.6, 1.0]], 0.4, "trim")
	wall_x(22.2, -46, -14, SALOON - 0.3, TALL, "brick", [[-40.0, 5.0, 3.6, 1.6], [-30.6, 4.2, 2.8, 1.25], [-25.2, 3.4, 2.8, 1.25], [-20.0, 2.2, 2.9, 0.3, false], [-16.4, 2.4, 2.8, 1.25]], 0.4, "trim")
	wall_x(39.8, -46, -14, 0, TALL, "brick", [[-20.0, 3.0, 3.0]], 0.4, "trim")
	wall_z(-45.8, 22.4, 39.6, 0, TALL, "brick", [[29.0, 5.0, 4.0]], 0.4, "trim")
	wall_z(-14.2, 22.4, 39.6, 0, TALL, "brick", [[34.0, 3.0, 3.0]], 0.4, "trim")
	overhead = true
	fill(-46.4, -13.6, TALL, TALL + 0.3, 21.8, 40.2, "steel")
	for x: float in [-41.0, -33.0, -25.0, -17.0]:
		fill(x - 1.2, x + 1.2, TALL + 0.3, TALL + 1.8, 22.6, 39.4, "white")
		fill(x - 0.2, x + 0.2, TALL - 0.7, TALL, 22.4, 39.6, "steel")
	fill(-45.4, -34.6, 7.4, 8.2, 30.0, 31.2, "crane")
	fill(-40.6, -39.4, 6.6, 7.4, 29.9, 31.3, "tyre")
	overhead = false
	# The upper floor, open to the hall, and the stairs along the back wall.
	fill(-34, -14.4, SALOON - 0.3, SALOON, 22.4, 39.6, "deck")
	flight(Vector3(-42.2, 0, 38.3), Vector3(-34, SALOON, 38.3), 2.3, "steel", "crane", [1, -1])
	rail_z(-33.94, 22.4, 37.0, SALOON, "crane")
	for at: Vector2 in [Vector2(-33.6, 28.0), Vector2(-24.0, 31.0), Vector2(-33.6, 34.0)]:
		fill(at.x - 0.25, at.x + 0.25, 0, SALOON - 0.3, at.y - 0.25, at.y + 0.25, "steel")
	wall_x(30.6, -28.0, -14.4, SALOON, SALOON + 3.0, "trim", [[-24.6, 2.0, 2.5], [-18.4, 3.0, 2.3, 0.95]], 0.2)
	wall_z(-28.0, 30.7, 39.6, SALOON, SALOON + 3.0, "trim", [[36.6, 2.0, 2.5]], 0.2)
	fill(-24.6, -21.4, SALOON, SALOON + 0.9, 35.2, 36.8, "oak")
	fill(-16.0, -14.8, SALOON, SALOON + 2.0, 33.0, 37.0, "steel")
	fill(-32.4, -30.0, SALOON, SALOON + 1.0, 26.6, 27.8, "oak")
	fill(-26.6, -25.2, SALOON, SALOON + 1.4, 25.0, 26.6, "machine")
	# On the ground: rollers, a press, plates on edge.
	fill(-43.6, -36.8, 0, 1.0, 32.6, 34.4, "machine")
	fill(-37.6, -36.4, 0, 2.6, 25.4, 28.0, "machine")
	fill(-43.4, -42.0, 0, 1.3, 24.4, 26.6, "rusty")
	fill(-30.4, -26.4, 0, 2.2, 33.0, 33.4, "rusty")
	fill(-30.4, -26.4, 0, 1.9, 34.2, 34.6, "steel")
	fill(-21.0, -17.6, 0, 1.0, 26.8, 28.2, "oak")
	fill(-28.6, -27.2, 0, 1.6, 26.0, 28.6, "steel")
	crate(-17.2, 0, 37.4, 1.4, 1.4, 10.0)
	for x: float in [-29.0, -19.0]:
		lamp(x, SALOON - 0.3, 28.0, 3.0, 0.3)
		lamp(x, TALL - 0.7, 27.0, 3.0, 0.3)
	# Outside, towards the dock and at the back.
	fill(-34.0, -30.6, 0, 1.2, 18.8, 20.2, "rusty")
	fill(-46.0, -43.0, 0, 1.0, 17.4, 18.6, "steel")
	crate(-11.0, 0, 24.6, 1.4, 1.4)
	container(-10.6, 0, 37.4, 0.0, "rust")
	fill(-30.0, -27.4, 0, 1.2, 42.4, 43.6, "oak")
	fill(-41.0, -39.8, 0, 2.2, 41.0, 43.0, "steel")


func _yard() -> void:
	# On the south quay: a section of the next ship, standing on trestles, with a
	# deck to climb to.
	fill(-36, -22, 0, 0.35, -37, -27, "rusty")
	for x: float in [-35.7, -31.0, -26.6, -22.3]:
		fill(x - 0.15, x + 0.15, 0.35, 3.5, -37, -36.4, "rusty")
		fill(x - 0.15, x + 0.15, 0.35, 3.5, -27.6, -27, "rusty")
	fill(-36, -22, 0.35, 3.5, -37.2, -37.0, "boot")
	wall_x(-26.9, -36, -22, 0.35, 3.5, "boot", [[-29.0, 3.0, 2.6]], 0.2, "boot")
	fill(-36, -22, 3.5, 3.8, -37.2, -26.8, "rusty")
	fill(-30.0, -28.4, 0.35, 2.3, -33.2, -31.4, "steel")
	fill(-33.8, -32.2, 3.8, 5.0, -31.6, -29.4, "steel")
	fill(-26.4, -24.2, 3.8, 4.9, -35.8, -34.6, "oak")
	rail_x(-37.1, -36, -22, 3.8, "crane")
	rail_x(-26.9, -36, -22, 3.8, "crane")
	rail_z(-22.06, -37, -27, 3.8, "crane")
	rail_z(-35.94, -37, -27, 3.8, "crane", [[-30.0, 1.0]])
	ladder(Vector3(-36.08, 0, -30.0), 3.8, Vector3.LEFT, "steel")
	# A propeller to be fitted, an anchor and its chain, stacks of plate.
	fill(-17.4, -16.8, 0.2, 4.6, -31.5, -30.5, "brass")
	fill(-17.4, -16.8, 1.9, 2.9, -33.2, -28.8, "brass")
	fill(-17.8, -16.4, 0, 0.9, -32.0, -30.0, "oak")
	fill(-42.6, -38.6, 0, 1.0, -21.4, -19.6, "rusty")
	fill(-42.4, -38.8, 1.0, 1.4, -21.2, -19.8, "steel")
	fill(-31.0, -28.2, 0, 1.2, -21.6, -20.2, "rusty")
	fill(-24.4, -23.0, 0, 2.2, -22.4, -19.0, "steel")
	container(-14.0, 0, -22.0, 90.0, "navy", true)
	container(-46.4, 0, -36.4, 0.0, "mustard")
	container(-46.4, 2.6, -36.8, 6.0, "teal")
	container(-14.4, 0, -40.6, 80.0, "rust")
	crate(-10.4, 0, -36.4, 1.4, 1.4, 25.0)
	crate(-44.4, 0, -40.6, 1.3, 1.3)
	fill(-29.0, -26.4, 0, 1.0, -42.6, -41.4, "oak")
	fill(-8.6, -5.0, 0, 1.4, -31.4, -30.0, "red")
	fill(-52.4, -51.0, 0, 1.2, -29.0, -25.4, "steel")


func _west_quay() -> void:
	# Between the base and the bow: the queue for a ferry that is not sailing.
	lorry(-58.4, 0, 4.2, 92.0, "orange")
	car(-58.0, 0, -3.0, 86.0, "navy")
	van(-56.6, 0, 11.4, 80.0, "mustard")
	car(-56.8, 0, -11.6, 100.0, "white")
	fill(-54.6, -53.9, 0, 1.0, -10.0, -9.2, "tyre")
	fill(-54.6, -53.9, 0, 1.0, 9.2, 10.0, "tyre")
	fill(-59.4, -57.6, 0, 2.4, 20.0, 22.0, "trim")
	fill(-56.0, -52.4, 0, 1.2, 27.0, 28.4, "oak")
	crate(-51.4, 0, 33.6, 1.4, 1.4, 15.0)
	fill(-60.6, -58.0, 0, 1.4, 36.0, 38.0, "rusty")
	fill(-59.0, -56.0, 0, 1.1, -39.6, -38.4, "steel")
	# The wall of the customs yard, with five ways out of it. No door of the shed
	# is behind one of them.
	for run: Vector2 in [Vector2(-45, -40.6), Vector2(-35.4, -25.5), Vector2(-22.5, -15.6), Vector2(-10.4, -5.0), Vector2(5.0, 15.0), Vector2(20.0, 28.6), Vector2(33.4, 45)]:
		fill(-67.0, -66.6, 0, 3.6, run.x, run.y, "brick")
		fill(-67.1, -66.5, 3.6, 3.8, run.x, run.y, "orange")
	fill(-64.0, -63.4, 0, 2.6, -2.6, 2.6, "trim")
	container(-63.2, 0, 17.6, 0.0, "navy")
	container(-63.6, 0, 31.0, 0.0, "rust")
	fill(-63.6, -62.2, 0, 1.2, -14.6, -11.6, "oak")
	crate(-73.4, 0, 19.0, 1.4, 1.4)
	crate(-73.6, 0, -27.0, 1.3, 1.3)
	fill(-74.6, -73.0, 0, 2.4, -20.6, -15.6, "steel")


func _customs_shed() -> void:
	const HIGH := 4.8
	hall(-87, -75, -45, 45, HIGH,
			[[-42.8, 2.4, 2.6], [-31.6, 2.6, 2.6], [-24.0, 2.4, 2.7], [-7.7, 2.6, 2.6], [10.0, 2.6, 2.6], [24.3, 2.6, 2.6], [39.0, 2.6, 2.6]],
			[[-37.0, 2.8, 2.6], [-16.0, 2.8, 2.6], [1.0, 2.8, 2.6], [17.0, 2.8, 2.6], [31.8, 2.8, 2.6]],
			{wall = "brick", inner = "white", floor = "quay", roof = "steel", trim = "orange"})
	wall_x(-26.4, -87, -78.35, 0, HIGH, "white", [[-83.8, 2.6, 2.6]], 0.3, "orange")
	wall_x(8.8, -87, -78.35, 0, HIGH, "white", [[-83.0, 2.6, 2.6]], 0.3, "orange")
	# The passage to the pump house.
	for z: float in [-25.35, -22.65]:
		fill(-75.0, -66.0, 0, 3.0, z - 0.15, z + 0.15, "brick")
	overhead = true
	fill(-75.0, -66.0, 3.0, 3.25, -25.7, -22.3, "steel")
	overhead = false
	clip(-75.0, -66.0, 3.25, 40.0, -25.5, -22.5)
	lamp(-70.4, 3.0, -24.0, 2.0, 0.25)
	# Bonded goods.
	shelves(-87, -86.2, 0, -39.4, -33.0, 2.3, "oak", "steel")
	fill(-84.0, -82.4, 0, 1.2, -36.8, -34.4, "oak")
	crate(-83.4, 1.2, -35.4, 0.9, 0.9, 20.0)
	fill(-80.2, -78.8, 0, 2.0, -34.6, -33.0, "rusty")
	# Where the baggage is looked at: long tables, and lockers along the wall.
	for z: float in [-17.6, -1.0]:
		fill(-83.8, -82.4, 0, 0.9, z - 2.4, z + 2.4, "steel")
		box(Vector3(-83.0, 1.15, z + 1.0), Vector3(0.5, 0.5, 0.8), "red", 10.0)
	shelves(-87, -86.4, 0, -20.0, -12.8, 2.0, "seat", "steel", 0.8)
	fill(-87, -86.1, 0, 1.05, -0.6, 5.4, "oak")
	# The waiting room.
	for z: float in [16.0, 28.6, 31.6]:
		fill(-84.6, -84.0, 0, 0.45, z - 1.6, z + 1.6, "seat")
		fill(-84.7, -84.6, 0, 0.95, z - 1.6, z + 1.6, "seat")
	fill(-87, -86.0, 0, 2.2, 24.4, 27.0, "red")
	shelves(-87, -86.4, 0, 39.0, 44.2, 2.0, "seat", "steel", 0.8)
	fill(-81.4, -80.0, 0, 1.1, 36.0, 37.6, "oak")
	# Things in the way of a long look down the lobby.
	fill(-78.0, -76.8, 0, 2.2, -29.4, -28.0, "oak")
	fill(-76.6, -75.5, 0, 2.0, -39.4, -38.0, "steel")
	fill(-76.6, -75.5, 0, 2.2, -13.6, -12.0, "rusty")
	fill(-78.0, -76.8, 0, 1.2, -5.0, -3.0, "oak")
	fill(-76.6, -75.5, 0, 2.2, 5.0, 6.4, "seat")
	fill(-78.0, -76.8, 0, 2.0, 21.0, 22.4, "steel")
	fill(-76.6, -75.5, 0, 2.2, 34.4, 35.8, "oak")


func _boundary() -> void:
	fill(-75, 75, -0.6, 4.2, 45, 45.6, "brick")
	fill(-75, 75, 4.2, 4.5, 44.9, 45.7, "trim")
	clip(-75, 75, 4.5, 40, 45, 45.6)
	# Sheds, stacks and other cranes behind it.
	overhead = true
	for b: Array in [[-70, -44, 50, 62, 11.0, "brick"], [-40, -18, 50, 60, 15.0, "trim"], [-12, 12, 52, 64, 9.0, "brick"], [18, 40, 50, 62, 13.0, "steel"], [46, 72, 50, 60, 17.0, "brick"],
			[-104, -92, -46, -18, 12.0, "steel"], [-106, -92, -12, 14, 16.0, "brick"], [-102, -92, 20, 46, 10.0, "trim"]]:
		fill(b[0], b[1], -0.6, b[4], b[2], b[3], b[5])
		fill(b[0] - 0.3, b[1] + 0.3, b[4], b[4] + 0.6, b[2] - 0.3, b[3] + 0.3, "steel")
	fill(-15.2, -14.0, 0, 26, 51, 52.2, "brick")
	fill(28.6, 29.8, 13, 30, 55, 56.2, "crane")
	fill(12.0, 40.0, 30, 31.2, 55, 56.2, "crane")
	twin = ALONE
	slab(-108, 108, -66, 66, -0.6, "quay", 0.3, [[-86, 86, -44, 44]])
	twin = TURNED
	overhead = false


# ------------------------------------------------------------------ light

## A grey, bright morning by the sea. At night the crane, the decks and the
## quays are lit.
func build_environment() -> void:
	var l := DayLight.new()
	l.own_hour = 10.4
	l.sun_angles = Vector3(-46.0, 52.0, 0.0)
	l.sun_color = Color(1.0, 0.95, 0.87)
	l.sun_energy = 0.66
	l.sky_top = Color(0.34, 0.47, 0.62)
	l.sky_horizon = Color(0.78, 0.82, 0.84)
	l.ground_bottom = Color(0.3, 0.41, 0.46) # the sea
	l.ambient_color = Color(0.82, 0.83, 0.82)
	l.ambient_energy = 0.56
	l.ambient_sky = 0.3
	l.fog_color = Color(0.76, 0.8, 0.82)
	l.fog_density = 0.0016
	l.shadow_distance = 120.0
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 0.8
	l.night_ambient = 0.72
	add_light(l)
	var white := Color(1.0, 0.9, 0.72)
	for side: float in [-1.0, 1.0]:
		l.add_lamp(Vector3(-22 * side, -1.4, 0), 15.0, 0.9, 1.2, white)
		l.add_lamp(Vector3(-24 * side, 3.8, 1.0 * side), 15.0, 0.5, 1.3, white)
		l.add_lamp(Vector3(-22 * side, 8.0, 0), 13.0, 0.4, 1.3, white)
		l.add_lamp(Vector3(-54 * side, DOCK + 2.4, -20.4 * side), 14.0, 1.0, 1.1, white)
		l.add_lamp(Vector3(-1.9 * side, 14.6, 17.6 * side), 24.0, 0.0, 2.0, white, Vector3(0.5, 0.5, 0.5))
		l.add_lamp(Vector3(-28 * side, 4.2, 29 * side), 17.0, 0.3, 1.5, white)
		l.add_lamp(Vector3(-36 * side, 8.6, 29 * side), 17.0, 0.0, 1.5, white)
		l.add_lamp(Vector3(-66.4 * side, 4.4, 10 * side), 19.0, 0.0, 1.7, white, Vector3(0.3, 0.4, 1.0))
		l.add_lamp(Vector3(-44.6 * side, 5.6, -36.4 * side), 19.0, 0.0, 1.6, white, Vector3(0.4, 0.4, 0.4))
		l.add_lamp(Vector3(-70.4 * side, 2.6, -24.0 * side), 9.0, 0.4, 1.0, white)
		for z: float in [-36.0, -17.0, 0.0, 17.0, 35.0]:
			l.add_lamp(Vector3(-82.4 * side, 4.0, z * side), 16.0, 0.5, 1.5, white)
			l.add_lamp(Vector3(-76.6 * side, 4.0, z * side), 12.0, 0.35, 1.2, white)
	l.add_lamp(Vector3(0, 4.2, 0), 12.0, 0.4, 1.2, white)
