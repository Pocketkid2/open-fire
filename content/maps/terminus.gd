extends KitMap
## Terminus: an underground railway station, 154 x 53 m, all of it indoors.
##
## A mirror image of itself in the plane x = 0: Orange comes in through the west
## entrance hall, Blue through the east one. North and south are not the same,
## which is how players tell where they are: shops along the north side, tickets
## and waiting rooms along the south side.
##
##   4.6 m   galleries along both sides, joined by a bridge under the clock
##     0 m   the concourse, from one row of ticket gates to the other
##    -6 m   the platforms: an island in the middle, a track either side of it,
##           a platform beyond each track and a service passage behind that
##
## Three trains stand at the platforms with their doors open, one in the middle
## of the north track and two at the ends of the south one: a way across the
## track, and a way along it. Two light wells look down from the concourse on to
## the island. A team comes in in the staff rooms behind its entrance hall, which
## have five doors to the hall and stairs of their own down to both service
## passages. From the hall it goes in through the gates, up to either gallery,
## down to the end of the island, or down to the tunnels.

const DEEP := -6.0
const BED := -7.1
const GALLERY := 4.6
const ROOF := 10.5
## Underside of the concourse floor.
const VAULT := -0.5
const STAFF := 4.4 ## height of the staff rooms


func build() -> void:
	display_name = "Terminus"
	palette.merge({
		"terrazzo": Color(0.5, 0.47, 0.42),
		"terrazzo_dark": Color(0.36, 0.34, 0.32),
		"platform": Color(0.42, 0.42, 0.41),
		"tile": Color(0.7, 0.72, 0.68),
		"tile_green": Color(0.13, 0.33, 0.28),
		"plaster": Color(0.66, 0.62, 0.53),
		"stone": Color(0.52, 0.49, 0.44),
		"ballast": Color(0.25, 0.24, 0.23),
		"railway": Color(0.45, 0.36, 0.3),
		"steel": Color(0.5, 0.53, 0.56),
		"iron": Color(0.16, 0.25, 0.24),
		"oak": Color(0.4, 0.26, 0.15),
		"brass": Color(0.7, 0.54, 0.22),
		"train": Color(0.72, 0.7, 0.63),
		"train_band": Color(0.55, 0.12, 0.12),
		"train_floor": Color(0.3, 0.32, 0.35),
		"seat": Color(0.14, 0.3, 0.5),
		"black": Color(0.05, 0.05, 0.06),
		"yellow": Color(0.86, 0.68, 0.12),
		"red": Color(0.64, 0.14, 0.11),
		"white": Color(0.76, 0.76, 0.73),
		"orange": Color(0.88, 0.38, 0.1),
		"blue": Color(0.12, 0.4, 0.72),
		"lamp": Color(1.0, 0.95, 0.82),
		"skylight": Color(0.9, 0.95, 1.0),
		"board_text": Color(1.0, 0.72, 0.2),
	})
	unlit = ["lamp", "skylight", "board_text"]
	twin = MIRRORED
	twin_colors = {"orange": "blue"}

	_floors()
	_shell()
	_staff_rooms()
	_entrance_hall()
	_gates()
	_concourse()
	_galleries()
	_north_side()
	_south_side()
	_platforms()
	_tracks()
	_trains()
	_passages()
	_ceiling()

	for s: float in [-1.0, 1.0]:
		# [x, z] and which gap in the wall it faces.
		for p: Array in [[-75.8, 5.4, 4.6], [-72.4, 4.9, 4.6], [-75.8, 1.8, 4.6], [-72.0, 1.4, 4.6],
				[-72.2, 11.0, 15.4], [-70.6, 21.4, 15.4], [-73.2, 24.6, 15.4], [-75.8, 21.8, 15.4]]:
			spawn_to(p[0], p[1] * s, -68.2, p[2] * s)
	lookout(-44.0, GALLERY + 1.7, 17.0, -70.0)

	hotspot(Vector3(0, GALLERY, 3)) # the bridge
	hotspot(Vector3(0, 0, -7)) # under it
	hotspot(Vector3(0, DEEP, 0)) # the island
	hotspot(Vector3(-4, DEEP, 9.5)) # the north train
	hotspot(Vector3(-28, DEEP, -9.5)) # a south train
	hotspot(Vector3(-20, 0, 22)) # the shops
	hotspot(Vector3(-10, 0, -22)) # the waiting room
	hotspot(Vector3(-30, GALLERY, 20))
	hotspot(Vector3(0, DEEP, -21)) # a service passage

	point_spot(Vector3(0, 0, -18)) # the waiting room
	point_spot(Vector3(-11, 0, -16)) # either end of it
	point_spot(Vector3(0.2, 0, 12.5)) # the concourse
	point_spot(Vector3(-10, 0, 10))
	point_spot(Vector3(0, GALLERY, 22)) # the galleries
	point_spot(Vector3(0, GALLERY, -20))
	point_spot(Vector3(0, DEEP, 2)) # the island
	point_spot(Vector3(-12, DEEP, -2))
	point_spot(Vector3(-9, DEEP, 14)) # the platforms
	point_spot(Vector3(-9, DEEP, -17))
	hill_spot(Vector3(0, 0, 6))
	hill_spot(Vector3(0, DEEP, 0))


# ------------------------------------------------------------------ the shell

func _floors() -> void:
	# The concourse, with its wells and stairs.
	var holes := []
	for side: float in [-1.0, 1.0]:
		var west := [
			[-18.0, -8.0, -4.2, 4.2], # light well
			[-33.0, -23.0, -3.7, 3.7], # escalators to the island
		]
		for s: float in [-1.0, 1.0]:
			west.append([-45.0, -35.0, minf(12.0 * s, 14.8 * s), maxf(12.0 * s, 14.8 * s)]) # to a side platform
			west.append([-60.0, -50.0, minf(2.6 * s, 5.4 * s), maxf(2.6 * s, 5.4 * s)]) # hall to the island
			west.append([-60.0, -50.0, minf(14.6 * s, 17.4 * s), maxf(14.6 * s, 17.4 * s)]) # hall to the tunnel
		for h: Array in west:
			holes.append(h if side < 0.0 else [-h[1], -h[0], h[2], h[3]])
	twin = ALONE
	slab(-65, 65, -26.5, 26.5, 0.0, "terrazzo", 0.5, holes)
	twin = MIRRORED
	# A darker border in the floor.
	for z: float in [-11.6, 11.2]:
		fill(-45.5, 0, 0, 0.02, z, z + 0.4, "terrazzo_dark")


func _shell() -> void:
	for s: float in [-1.0, 1.0]:
		fill(-65, 0, -0.5, ROOF, 26.5 * s, 27.0 * s, "plaster")
		# The platforms are narrower than the concourse.
		fill(-65, 0, DEEP - 0.4, VAULT, 23.0 * s, 23.4 * s, "stone")
	wall_z(-65.25, -27, 27, BED - 0.4, -0.4, "plaster", [[-21.3, 3.4, 4.7, 1.5, false], [21.3, 3.4, 4.7, 1.5, false]], 0.5)
	fill(-65.5, -65, STAFF, ROOF, -27, 27, "plaster")
	# Between the hall and the concourse: three openings, the middle one tall.
	wall_z(-46.8, -26.5, 26.5, 0, GALLERY - 0.3, "stone", [[-20.8, 3.0, 2.9], [-8.6, 4.0, 3.4], [0.0, 5.0, 3.8], [8.6, 4.0, 3.4], [20.8, 3.0, 2.9]], 0.6)
	wall_z(-46.8, -15.0, 15.0, GALLERY - 0.3, ROOF, "stone", [], 0.6)
	for s: float in [-1.0, 1.0]:
		wall_z(-46.8, minf(15.0 * s, 26.5 * s), maxf(15.0 * s, 26.5 * s), GALLERY - 0.3, ROOF, "stone", [[20.0 * s, 2.4, 2.9]], 0.6)
	# The team's colour over the way in, on both sides.
	fill(-47.14, -46.46, 4.6, 5.6, -7.0, 7.0, "orange")


func _staff_rooms() -> void:
	# Porters in the middle, parcels to the north, lost property to the south.
	var holes := []
	for s: float in [-1.0, 1.0]:
		holes.append([-76.8, -74.2, minf(9.6 * s, 19.6 * s), maxf(9.6 * s, 19.6 * s)])
	hall(-77, -65, -26.5, 26.5, STAFF,
			[[-21.6, 2.6, 2.8], [-9.6, 2.8, 2.8], [0.0, 2.8, 2.8], [9.6, 2.8, 2.8], [21.6, 2.6, 2.8]],
			[[-15.6, 2.8, 2.6], [-4.8, 2.6, 2.6], [4.8, 2.6, 2.6], [15.6, 2.8, 2.6]],
			{wall = "plaster", inner = "tile", floor = "terrazzo_dark", roof = "plaster", trim = "orange"}, holes)
	for s: float in [-1.0, 1.0]:
		wall_x(7.2 * s, -77, -68.35, 0, STAFF, "tile", [[-71.0, 2.4, 2.6]], 0.3, "orange")
		# Down to the service passage.
		stairs(Vector3(-75.5, DEEP, 19.6 * s), Vector3(-75.5, 0, 9.6 * s), 2.6, "terrazzo")
		guard(holes[0 if s < 0.0 else 1], 0, "iron", ["z1" if s < 0.0 else "z0"])
		fill(-77.2, -65.5, DEEP - 0.4, DEEP, 19.6 * s, 23.0 * s, "terrazzo_dark")
		fill(-77.2, -76.8, DEEP - 0.4, -0.4, 9.2 * s, 23.4 * s, "stone")
		fill(-76.8, -65.5, DEEP - 0.4, -0.4, 23.0 * s, 23.4 * s, "stone")
		fill(-76.8, -74.2, DEEP - 0.4, -0.4, 9.2 * s, 9.6 * s, "stone")
		fill(-74.2, -73.8, DEEP - 0.4, -0.4, 9.2 * s, 19.6 * s, "stone")
		fill(-73.8, -65.5, DEEP - 0.4, -0.4, 19.2 * s, 19.6 * s, "stone")
		lamp(-70.0, -0.4, 21.3 * s, 3.0, 0.25)
		lamp(-75.5, -0.4, 21.3 * s, 0.3, 2.0)
		fill(-69.4, -68.0, DEEP, DEEP + 1.1, 19.6 * s, 20.6 * s, "oak")
		# Lockers and a bench.
		shelves(-77, -76.4, 0, minf(-0.3 * s, -5.6 * s), maxf(-0.3 * s, -5.6 * s), 2.0, "tile_green", "iron", 0.75)
		fill(-74.2, -73.8, 0, 0.45, minf(2.6 * s, 5.8 * s), maxf(2.6 * s, 5.8 * s), "oak")
		# Things in the way of a long look down the lobby.
		fill(-68.0, -66.9, 0, 2.2, 12.0 * s, 13.4 * s, "oak")
		fill(-66.5, -65.5, 0, 1.9, 17.6 * s, 19.0 * s, "steel")
		fill(-66.6, -65.5, 0, 1.2, 3.8 * s, 5.8 * s, "red")
	fill(-74.6, -73.0, 0, 0.8, -1.0, 1.0, "oak")
	# Parcels.
	shelves(-77, -76.3, 0, 23.4, 26.2, 2.2, "oak", "iron", 0.9)
	fill(-70.4, -68.6, 0, 1.0, 24.8, 26.0, "oak")
	crate(-69.4, 1.0, 25.4, 0.7, 0.7, 20.0)
	crate(-72.0, 0, 17.6, 1.1, 1.1, 12.0)
	# Lost property.
	shelves(-73.6, -69.6, 0, -26.5, -25.9, 2.2, "oak", "iron", 0.6)
	fill(-72.6, -71.0, 0, 1.0, -18.8, -17.4, "red")
	fill(-72.4, -71.2, 1.0, 1.5, -18.6, -17.6, "oak")


func _entrance_hall() -> void:
	for s: float in [-1.0, 1.0]:
		# Up to the gallery, along the outer wall.
		flight(Vector3(-59.4, 0, 25.1 * s), Vector3(-51.4, GALLERY, 25.1 * s), 2.8, "terrazzo", "iron", [1 if s > 0.0 else -1])
		fill(-51.4, -46.5, GALLERY - 0.3, GALLERY, 18.6 * s, 26.5 * s, "terrazzo")
		rail_x(18.66 * s, -51.4, -47.1, GALLERY, "iron")
		rail_z(-51.34, minf(18.6 * s, 23.6 * s), maxf(18.6 * s, 23.6 * s), GALLERY, "iron")
		fill(-51.3, -50.9, 0, GALLERY - 0.3, 18.8 * s, 19.2 * s, "stone")
		# Down to the island, and down to the tunnel the other way round.
		stairs(Vector3(-50, DEEP, 4.0 * s), Vector3(-60, 0, 4.0 * s), 2.8, "terrazzo_dark")
		guard([-60, -50, minf(2.6 * s, 5.4 * s), maxf(2.6 * s, 5.4 * s)], 0, "iron", ["x0"])
		stairs(Vector3(-60, DEEP, 16.0 * s), Vector3(-50, 0, 16.0 * s), 2.8, "terrazzo_dark")
		guard([-60, -50, minf(14.6 * s, 17.4 * s), maxf(14.6 * s, 17.4 * s)], 0, "iron", ["x1"])
		for x: float in [-54.6]:
			column(x, 10.0 * s, 0, ROOF, 1.0, "stone")
		fill(-65, -64.8, 3.4, 3.9, 8.0 * s, 11.2 * s, "yellow")
		fill(-65, -64.1, 0, 2.2, 13.6 * s, 17.0 * s, "tile_green")
	fill(-65, -64.8, 3.4, 3.9, -1.6, 1.6, "yellow")
	fill(-56.4, -53.6, 0, 0.4, -0.5, 0.5, "oak")
	fill(-49.8, -49.0, 0, 2.3, -3.4, -1.0, "tile_green")
	crate(-61.4, 0, -14.6, 1.1, 1.1, 12.0)
	crate(-61.2, 0, 19.0, 1.2, 1.2)


# ------------------------------------------------------------------ the concourse

func _gates() -> void:
	# A row of ticket gates and, by the walls, open barriers for luggage.
	for z: float in [-10.6, -8.2, -5.8, -2.6, 2.6, 5.8, 8.2, 10.6]:
		fill(-42.0, -40.0, 0, 1.05, z - 0.28, z + 0.28, "steel")
		fill(-41.9, -41.5, 1.05, 1.3, z - 0.2, z + 0.2, "orange")
	fill(-41.8, -40.2, 0, 2.5, -1.1, 1.1, "tile_green")
	fill(-41.9, -40.1, 1.2, 2.1, -1.0, 1.0, "white")
	for s: float in [-1.0, 1.0]:
		rail_z(-33.0 - 0.1, minf(11.0 * s, 12.0 * s), maxf(11.0 * s, 12.0 * s), 0, "iron")


func _concourse() -> void:
	# Escalators to the island: two flights with a solid spine between them.
	for z: float in [-2.1, 2.1]:
		stairs(Vector3(-23, DEEP, z), Vector3(-33, 0, z), 2.6, "steel")
	rail(Vector3(-23, DEEP, 0), Vector3(-33, 0, 0), "iron", 0.95, 0.4, 1.6)
	for s: float in [-1.0, 1.0]:
		rail(Vector3(-23, DEEP, 3.55 * s), Vector3(-33, 0, 3.55 * s), "iron", 0.95, 0.6, 0.3)
	guard([-33, -23, -3.7, 3.7], 0, "iron", ["x0"])
	guard([-18, -8, -4.2, 4.2], 0, "iron")
	fill(-20.9, -20.1, 0, 1.0, -3.4, 3.4, "oak")
	fill(-20.7, -20.3, 0, 2.2, -3.2, 3.2, "oak")
	# Down to the side platforms.
	for s: float in [-1.0, 1.0]:
		stairs(Vector3(-35, DEEP, 13.4 * s), Vector3(-45, 0, 13.4 * s), 2.8, "terrazzo_dark")
		guard([-45, -35, minf(12.0 * s, 14.8 * s), maxf(12.0 * s, 14.8 * s)], 0, "iron", ["x0"])
	# Up to the galleries.
	for s: float in [-1.0, 1.0]:
		flight(Vector3(-15.6, 0, 13.5 * s), Vector3(-23.6, GALLERY, 13.5 * s), 2.4, "terrazzo", "iron")
		fill(-26.2, -23.6, GALLERY - 0.3, GALLERY, 12.2 * s, 15.0 * s, "terrazzo")
		rail_z(-26.14, minf(12.2 * s, 15.0 * s), maxf(12.2 * s, 15.0 * s), GALLERY, "iron")
		rail_x(12.26 * s, -26.2, -23.6, GALLERY, "iron")
		fill(-26.1, -25.7, 0, GALLERY - 0.3, 12.3 * s, 12.7 * s, "iron")
	# The information desk under the bridge, with the clock over it.
	column(0, 0, 0, 1.15, 5.0, "oak")
	column(0, 0, 1.15, GALLERY - 0.4, 1.5, "tile_green")
	# Kiosks, benches and barrows on the open floor.
	fill(-30.6, -27.8, 0, 2.7, 7.4, 9.8, "red")
	fill(-30.8, -27.6, 2.7, 2.9, 7.2, 10.0, "white")
	fill(-13.8, -11.0, 0, 2.7, -9.6, -7.2, "tile_green")
	fill(-14.0, -10.8, 2.7, 2.9, -9.8, -7.0, "white")
	fill(-15.4, -12.4, 0, 0.4, 7.4, 8.2, "oak")
	fill(-15.4, -12.4, 0.4, 0.95, 7.7, 7.9, "oak")
	fill(-36.4, -33.8, 0, 0.4, -8.6, -7.8, "oak")
	fill(-36.4, -33.8, 0.4, 0.95, -8.3, -8.1, "oak")
	fill(-26.8, -24.6, 0, 1.2, -9.0, -7.8, "oak")
	fill(-26.4, -25.2, 1.2, 1.8, -8.8, -8.0, "red")
	fill(-6.4, -4.2, 0, 1.2, 8.4, 9.6, "oak")
	crate(-37.6, 0, 8.4, 1.1, 1.1, 20.0, "oak")
	fill(-1.6, 0, 0, 1.2, -10.4, -9.4, "brass")


func _galleries() -> void:
	for s: float in [-1.0, 1.0]:
		fill(-46.5, 0, GALLERY - 0.3, GALLERY, 15.0 * s, 26.5 * s, "terrazzo")
		rail_x(15.1 * s, -46.5, 0, GALLERY, "iron", [[-24.9, 2.4], [-0.9, 1.8]], 1.05, 0.2)
		for x: float in [-43.5, -34.0, -29.0, -14.5, -5.0]:
			column(x, 15.6 * s, 0, GALLERY - 0.3, 0.7, "stone")
			column(x, 15.6 * s, GALLERY, ROOF, 0.6, "stone")
	# The bridge.
	twin = ALONE
	fill(-1.8, 1.8, GALLERY - 0.3, GALLERY, -15.0, 15.0, "terrazzo")
	twin = MIRRORED
	rail_z(-1.74, -15.0, 15.0, GALLERY, "iron", [], 1.05)
	fill(-1.62, -0.5, GALLERY, GALLERY + 1.25, -6.8, -5.8, "oak")
	fill(-0.6, 0, GALLERY, GALLERY + 2.4, -0.15, 0.15, "tile_green")
	# Up on the galleries: a café to the north, offices to the south.
	fill(-38.4, -30.8, GALLERY, GALLERY + 1.0, 23.4, 24.2, "oak")
	fill(-38.4, -30.8, GALLERY, GALLERY + 2.4, 25.8, 26.5, "oak")
	for at: Vector2 in [Vector2(-40.4, 18.4), Vector2(-34.6, 19.8), Vector2(-28.0, 18.2), Vector2(-20.6, 21.4)]:
		fill(at.x - 0.6, at.x + 0.6, GALLERY, GALLERY + 0.85, at.y - 0.6, at.y + 0.6, "oak")
	fill(-25.4, -25.0, GALLERY, GALLERY + 2.6, 20.0, 26.5, "plaster")
	fill(-16.4, -14.0, GALLERY, GALLERY + 1.0, 23.0, 24.4, "tile_green")
	fill(-11.6, -11.2, GALLERY, GALLERY + 2.6, 17.4, 22.6, "plaster")
	fill(-7.0, -4.6, GALLERY, GALLERY + 1.0, 21.6, 23.0, "red")
	wall_x(-19.4, -42.0, -6.0, GALLERY, GALLERY + 3.2, "plaster", [[-38.6, 2.0, 2.5], [-33.6, 3.4, 2.3, 0.9], [-26.4, 2.0, 2.5],
			[-19.6, 3.4, 2.3, 0.9], [-14.2, 2.0, 2.5], [-9.4, 3.0, 2.3, 0.9]], 0.25, "oak")
	for x: float in [-42.0, -6.0]:
		wall_z(x, -26.5, -19.28, GALLERY, GALLERY + 3.2, "plaster", [[-23.4, 1.9, 2.5]], 0.25)
	for x: float in [-30.0, -17.6]:
		wall_z(x, -26.5, -19.53, GALLERY, GALLERY + 3.2, "plaster", [[-24.0, 1.9, 2.5]], 0.25)
	fill(-37.2, -34.0, GALLERY, GALLERY + 0.9, -24.4, -23.0, "oak")
	fill(-26.4, -23.4, GALLERY, GALLERY + 0.9, -22.8, -21.4, "oak")
	fill(-13.4, -10.8, GALLERY, GALLERY + 0.9, -24.0, -22.6, "oak")
	fill(-20.6, -18.0, GALLERY, GALLERY + 2.2, -26.4, -25.6, "steel")
	overhead = true
	fill(-42.1, -5.9, GALLERY + 3.2, GALLERY + 3.4, -26.5, -19.2, "plaster")
	overhead = false


func _north_side() -> void:
	# Under the north gallery: a row of shops with glass fronts, and doors from
	# one to the next at the back.
	wall_x(18.4, -46.5, 0, 0, GALLERY - 0.3, "tile_green", [[-41.6, 2.2, 2.6], [-37.4, 4.0, 2.7, 0.9], [-31.0, 4.0, 2.7, 0.9], [-26.4, 2.2, 2.6],
			[-21.4, 4.0, 2.7, 0.9], [-15.0, 2.2, 2.6], [-10.4, 4.0, 2.7, 0.9], [-2.0, 2.2, 2.6]], 0.3, "brass")
	for x: float in [-33.6, -18.4, -6.4]:
		wall_z(x, 18.55, 26.5, 0, GALLERY - 0.3, "plaster", [[24.2, 2.0, 2.6]], 0.3)
	# The bookshop.
	for x: float in [-43.6, -39.6, -36.0]:
		fill(x - 0.35, x + 0.35, 0, 1.9, 21.0, 24.6, "oak")
	fill(-46.4, -45.6, 0, 2.6, 22.6, 26.0, "oak") # clear of the door from the hall
	# The café: a counter, tables, stools.
	fill(-32.6, -26.0, 0, 1.05, 22.6, 23.4, "oak")
	fill(-32.0, -29.6, 0, 0.85, 19.6, 20.8, "white")
	fill(-24.4, -23.2, 0, 0.85, 19.8, 21.0, "white")
	fill(-21.4, -20.2, 0, 0.85, 23.8, 25.0, "white")
	# The luggage shop.
	fill(-16.6, -15.6, 0, 1.2, 20.6, 22.0, "brass")
	fill(-12.6, -9.4, 0, 1.0, 21.2, 22.2, "oak")
	fill(-12.0, -11.0, 1.0, 1.6, 21.3, 22.1, "red")
	fill(-9.0, -7.4, 0, 2.0, 25.4, 26.5, "oak")
	# The flower shop in the middle, open to both sides.
	fill(-3.8, -2.6, 0, 1.0, 21.0, 24.0, "tile_green")
	fill(-3.6, -2.8, 1.0, 1.5, 21.2, 23.8, "red")
	fill(-0.9, 0, 0, 2.4, 25.2, 26.5, "tile_green")
	for x: float in [-40.0, -26.0, -12.4, -3.2]:
		lamp(x, GALLERY - 0.3, 21.6, 2.6, 0.3)


func _south_side() -> void:
	# Under the south gallery: the ticket hall, lockers and a waiting room.
	wall_x(-18.4, -46.5, 0, 0, GALLERY - 0.3, "tile", [[-42.0, 3.0, 3.0], [-34.0, 3.0, 3.0], [-23.0, 2.2, 2.6], [-17.6, 3.6, 2.7, 0.9],
			[-12.0, 2.2, 2.6], [-6.4, 4.0, 2.7, 0.9], [-1.6, 2.0, 2.6]], 0.3, "tile_green")
	wall_z(-28.6, -26.5, -18.55, 0, GALLERY - 0.3, "tile", [[-24.2, 2.0, 2.6]], 0.3)
	wall_z(-14.6, -26.5, -18.55, 0, GALLERY - 0.3, "tile", [[-24.2, 2.0, 2.6]], 0.3)
	# Ticket windows on an island of their own.
	fill(-41.0, -33.0, 0, 1.05, -23.4, -22.6, "oak")
	fill(-41.0, -33.0, 1.05, 2.6, -23.1, -22.9, "steel")
	fill(-45.8, -44.6, 0, 1.9, -25.8, -22.6, "tile_green")
	fill(-31.0, -30.2, 0, 1.9, -22.6, -20.0, "tile_green")
	# Lockers, back to back.
	for z: float in [-24.0, -20.6]:
		fill(-26.4 if z < -22.0 else -24.8, -17.2 if z < -22.0 else -18.4, 0, 2.1, z - 0.4, z + 0.4, "steel")
	# The waiting room: rows of benches and a stove.
	for z: float in [-20.6, -22.6, -24.6]:
		fill(-10.6, -4.0, 0, 0.4, z - 0.4, z + 0.4, "oak")
		fill(-10.6, -4.0, 0.4, 0.95, z - 0.08, z + 0.08, "oak")
	fill(-0.6, 0, 0, 2.6, -24.0, -22.6, "iron")
	fill(-13.8, -13.0, 0, 2.2, -21.6, -19.6, "red")
	for x: float in [-38.0, -21.6, -7.2]:
		lamp(x, GALLERY - 0.3, -21.6, 2.6, 0.3)


# ------------------------------------------------------------------ underneath

func _platforms() -> void:
	twin = ALONE
	fill(-50, 50, DEEP - 0.4, DEEP, -7, 7, "platform")
	twin = MIRRORED
	for s: float in [-1.0, 1.0]:
		fill(-46, 0, DEEP - 0.4, DEEP, 12 * s, 19.2 * s, "platform")
		fill(-46, 0, DEEP, DEEP + 0.02, 6.2 * s, 6.6 * s, "yellow")
		fill(-46, 0, DEEP, DEEP + 0.02, 12.4 * s, 12.8 * s, "yellow")
		# The sides of the platforms.
		fill(-46, 0, BED, DEEP - 0.4, 6.6 * s, 7.0 * s, "stone")
		fill(-46, 0, BED, DEEP - 0.4, 12.0 * s, 12.4 * s, "stone")
	# The end of the island, where the stairs from the hall come down.
	wall_z(-46.2, -7.0, 7.0, DEEP, VAULT, "tile", [[0.0, 7.0, 3.2]], 0.4)
	for s: float in [-1.0, 1.0]:
		wall_x(6.8 * s, -60.4, -46.4, BED - 0.4, VAULT, "tile", [], 0.4)
		fill(-60.4, -50, DEEP - 0.4, VAULT, 5.4 * s, 6.6 * s, "stone")
		# Pillars along the island, two by two.
		for x: float in [-41.0, -34.0, -20.0, -5.0]:
			fill(x - 0.45, x + 0.45, DEEP, VAULT, 4.2 * s, 5.1 * s, "tile_green")
	fill(-60.4, -50, DEEP - 0.4, VAULT, -2.6, 2.6, "stone")
	fill(-65, -60, BED - 0.4, VAULT, -7.0, 7.0, "stone")
	# Under the escalators: a switch room nobody can see through.
	fill(-31.0, -28.0, DEEP, DEEP + 2.0, -3.6, 3.6, "tile")
	# On the island: benches, machines, a newspaper stand.
	fill(-39.0, -36.6, DEEP, DEEP + 0.4, -0.5, 0.5, "oak")
	fill(-39.0, -36.6, DEEP + 0.4, DEEP + 0.95, -0.1, 0.1, "oak")
	fill(-16.4, -14.0, DEEP, DEEP + 2.2, -1.0, 1.0, "red")
	fill(-11.2, -8.6, DEEP, DEEP + 0.4, 2.6, 3.4, "oak")
	fill(-11.2, -8.6, DEEP + 0.4, DEEP + 0.95, 2.9, 3.1, "oak")
	fill(-9.8, -8.8, DEEP, DEEP + 1.9, -3.8, -2.6, "steel")
	fill(-2.4, 0, DEEP, DEEP + 2.6, -4.6, -4.2, "white")
	fill(-1.4, 0, DEEP, DEEP + 1.1, 3.4, 4.6, "oak")
	crate(-43.6, DEEP, -4.4, 1.2, 1.2, 10.0)
	# The side platforms.
	for s: float in [-1.0, 1.0]:
		wall_x(19.4 * s, -46.0, 0, DEEP, VAULT, "tile", [[-42.4, 2.0, 2.6], [-26.0, 2.0, 2.6], [-9.0, 2.0, 2.6]], 0.4, "tile_green")
		fill(-34.2, -33.0, DEEP, VAULT, 15.4 * s, 16.4 * s, "tile_green")
		for x: float in [-22.0, -12.0]:
			fill(x - 0.45, x + 0.45, DEEP, VAULT, 15.4 * s, 16.3 * s, "tile_green")
		fill(-30.6, -28.0, DEEP, DEEP + 0.4, 18.2 * s, 19.2 * s, "oak")
		fill(-18.4, -17.4, DEEP, DEEP + 2.0, 17.8 * s, 19.2 * s, "red")
		fill(-4.6, -1.8, DEEP, DEEP + 1.1, 16.0 * s, 17.0 * s, "steel")
		fill(-5.4, -2.6, DEEP + 1.4, DEEP + 3.2, 19.1 * s, 19.2 * s, "orange")
		# Walls round the stairs down from the concourse.
		fill(-46, -38.5, DEEP, VAULT, 14.95 * s, 15.3 * s, "tile")
		for z: float in [11.94, 14.86]:
			rail(Vector3(-35, DEEP, z * s), Vector3(-45, 0, z * s), "iron")
		fill(-46, -45.6, DEEP - 0.4, VAULT, 12.0 * s, 19.6 * s, "stone")
		# Lamps in a row over every edge.
		for x: float in [-38.0, -26.0, -14.0, -2.6]:
			lamp(x, VAULT, 5.8 * s, 5.0, 0.25)
			lamp(x if x > -30.0 else -30.0, VAULT, 17.6 * s, 5.0, 0.25)


func _tracks() -> void:
	for s: float in [-1.0, 1.0]:
		fill(-65, 0, BED - 0.4, BED, 7.0 * s, 12.0 * s, "ballast")
		for z: float in [8.6, 10.4]:
			fill(-65, 0, BED, BED + 0.12, z * s - 0.06, z * s + 0.06, "railway")
		# The tunnel under the entrance hall, and steps out of it at the far end.
		fill(-60.2, -46, BED, VAULT, 12.0 * s, 12.4 * s, "stone")
		overhead = true
		fill(-65, -46, -2.2, VAULT, 7.0 * s, 12.0 * s, "stone")
		overhead = false
		stairs(Vector3(-62.6, BED, 10.2 * s), Vector3(-62.6, DEEP, 12.2 * s), 4.8, "stone")
		rail(Vector3(-60.14, BED, 10.2 * s), Vector3(-60.14, DEEP, 12.2 * s), "iron")
		fill(-49.6, -48.4, BED, BED + 1.2, 10.4 * s, 11.6 * s, "oak")
		lamp(-55.0, -2.2, 9.5 * s, 3.0, 0.2)
	# Steps between the bed and the platforms where no train stands. North:
	stairs(Vector3(-36.0, BED, 8.9), Vector3(-36.0, DEEP, 6.9), 2.2, "stone")
	stairs(Vector3(-28.4, BED, 10.1), Vector3(-28.4, DEEP, 12.1), 2.6, "stone")
	fill(-24.2, -23.0, BED, BED + 1.1, 9.0, 10.2, "oak")
	# South:
	stairs(Vector3(-9.6, BED, -8.9), Vector3(-9.6, DEEP, -6.9), 2.2, "stone")
	stairs(Vector3(-4.6, BED, -10.1), Vector3(-4.6, DEEP, -12.1), 2.2, "stone")
	stairs(Vector3(-44.6, BED, -8.9), Vector3(-44.6, DEEP, -6.9), 2.0, "stone")
	fill(-0.7, 0, BED, BED + 1.2, -10.6, -8.4, "steel")


## A train from x0 to x1 beside the island, on the north track (s = 1) or the
## south one (s = -1). Its floor is level with the platforms.
func _train(x0: float, x1: float, s: float, doors: Array, windows: Array) -> void:
	var floor_y := DEEP
	fill(x0, x1, BED + 0.35, floor_y, 7.2 * s, 11.8 * s, "train_floor")
	fill(x0 + 0.4, x1 - 0.4, BED, BED + 0.35, 8.0 * s, 11.0 * s, "black")
	var gaps := []
	for x: float in doors:
		gaps.append([x, 1.9, 2.2])
	for x: float in windows:
		gaps.append([x, 2.6, 2.05, 0.95])
	for z: float in [7.3, 11.7]:
		wall_x(z * s, x0, x1, floor_y, floor_y + 2.6, "train", gaps, 0.2, "train_band")
	# A stripe along both sides, from door to door.
	var from := x0 + 0.02
	for i in doors.size() + 1:
		var to: float = doors[i] - 0.95 if i < doors.size() else x1 - 0.02
		for z: float in [7.19, 11.81]:
			fill(from, to, floor_y + 0.42, floor_y + 0.66, (z - 0.02) * s, (z + 0.02) * s, "train_band")
		from = to + 1.9
	overhead = true
	fill(x0, x1, floor_y + 2.6, floor_y + 2.8, 7.2 * s, 11.8 * s, "train")
	fill(x0 + 0.6, x1 - 0.6, floor_y + 2.8, floor_y + 3.0, 8.2 * s, 10.8 * s, "steel")
	overhead = false


func _trains() -> void:
	# In the middle of the north track, both halves at once.
	twin = ALONE
	_train(-20, 20, 1.0, [-16.6, -9.6, -2.6, 2.6, 9.6, 16.6], [-13.1, -6.1, 6.1, 13.1])
	twin = MIRRORED
	fill(-20.0, -19.8, DEEP, DEEP + 2.6, 7.4, 11.6, "train")
	vehicle("train_front", Vector3(-20.0, DEEP, 9.5), -90.0, "train")
	# Ends of the carriages, with a way through on alternate sides.
	fill(-6.6, -6.4, DEEP, DEEP + 2.6, 7.4, 9.3, "train")
	fill(-13.6, -13.4, DEEP, DEEP + 2.6, 9.7, 11.6, "train")
	for x: float in [-13.1, -6.1]:
		fill(x - 1.3, x - 0.6, DEEP, DEEP + 0.4, 7.5, 8.1, "seat")
		fill(x + 0.6, x + 1.3, DEEP, DEEP + 0.4, 10.9, 11.5, "seat")
	fill(-0.9, 0, DEEP, DEEP + 1.0, 9.0, 10.0, "steel")
	# One at either end of the south track.
	_train(-42.2, -15.0, -1.0, [-39.4, -32.4, -25.4, -18.4], [-35.9, -28.9, -21.9])
	fill(-42.2, -42.0, DEEP, DEEP + 2.6, -11.6, -7.4, "train")
	fill(-15.2, -15.0, DEEP, DEEP + 2.6, -11.6, -7.4, "train")
	vehicle("train_front", Vector3(-42.2, DEEP, -9.5), -90.0, "train")
	vehicle("train_front", Vector3(-15.0, DEEP, -9.5), 90.0, "train")
	fill(-36.2, -36.0, DEEP, DEEP + 2.6, -9.3, -7.4, "train")
	fill(-28.9, -28.7, DEEP, DEEP + 2.6, -11.6, -9.7, "train")
	fill(-21.9, -21.7, DEEP, DEEP + 2.6, -9.3, -7.4, "train")
	for x: float in [-35.4, -21.2]:
		fill(x, x + 0.7, DEEP, DEEP + 0.4, -11.5, -10.9, "seat")
	for x: float in [-13.0, -6.0, -36.0, -21.8, -29.0]:
		lamp(x, DEEP + 2.6, 9.5 if x > -20.0 else -9.5, 3.0, 0.2)


func _passages() -> void:
	# Behind each side platform, from one entrance hall to the other: pipes and
	# cabinets, and never a view of more than a third of its length.
	for s: float in [-1.0, 1.0]:
		fill(-65, 0, DEEP - 0.4, DEEP, 19.2 * s, 23.4 * s, "terrazzo_dark")
		fill(-65, -60, DEEP - 0.4, DEEP, 12.0 * s, 19.2 * s, "terrazzo_dark")
		# Around the stairs from the hall.
		fill(-60, -46, DEEP - 0.4, VAULT, 17.4 * s, 19.6 * s, "stone")
		fill(-60, -46, DEEP - 0.4, VAULT, 12.4 * s, 14.6 * s, "stone")
		fill(-50, -46, DEEP - 0.4, VAULT, 14.6 * s, 17.4 * s, "stone")
		for b: Array in [[-54.0, 19.6, 21.3], [-46.6, 21.5, 23.0], [-36.0, 21.5, 23.0], [-32.0, 19.6, 21.1], [-19.4, 21.5, 23.0], [-14.6, 19.6, 21.1]]:
			fill(b[0] - 0.7, b[0] + 0.7, DEEP, DEEP + 2.3, b[1] * s, b[2] * s, "steel")
		fill(-0.7, 0, DEEP, DEEP + 2.3, 21.5 * s, 23.0 * s, "steel")
		fill(-64.9, 0, VAULT - 0.7, VAULT - 0.45, 22.5 * s, 22.8 * s, "red" if s > 0.0 else "tile_green")
		crate(-63.8, DEEP, 17.0 * s, 1.1, 1.1)
		for x: float in [-58.0, -40.0, -22.0, -5.0]:
			lamp(x, VAULT, 21.0 * s, 3.0, 0.25)
		lamp(-62.6, VAULT, 15.5 * s, 0.3, 3.0)


# ------------------------------------------------------------------ overhead

func _ceiling() -> void:
	overhead = true
	twin = ALONE
	fill(-65.5, 65.5, ROOF, ROOF + 0.4, -27, -9, "plaster")
	fill(-65.5, 65.5, ROOF, ROOF + 0.4, 9, 27, "plaster")
	# The middle of the vault is glass, set higher, between iron ribs.
	fill(-65.5, 65.5, ROOF + 1.6, ROOF + 2.0, -9, 9, "skylight")
	if visual:
		_drawn[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z: float in [-9.2, 9.2]:
		fill(-65.5, 65.5, ROOF - 0.5, ROOF + 1.6, z - 0.2, z + 0.2, "plaster")
	for x: float in [-60.0, -50.0, -40.0, -30.0, -20.0, -10.0, 0.0, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0]:
		fill(x - 0.2, x + 0.2, ROOF + 0.9, ROOF + 1.6, -9, 9, "iron")
	# The clock, over the bridge.
	fill(-0.06, 0.06, 8.6, ROOF + 0.9, -0.06, 0.06, "iron")
	fill(-0.9, 0.9, 7.2, 8.6, -0.9, 0.9, "brass")
	fill(-0.96, 0.96, 7.4, 8.4, -0.7, 0.7, "lamp")
	fill(-0.7, 0.7, 7.4, 8.4, -0.96, 0.96, "lamp")
	twin = MIRRORED
	# The departure boards, one facing each entrance.
	fill(-22.3, -22.0, 6.0, 8.6, -6.0, 6.0, "black")
	for i in 5:
		fill(-22.36, -22.3, 8.1 - i * 0.45, 8.25 - i * 0.45, -5.4, -1.0 + (i * 7 % 4) * 0.4, "board_text")
		fill(-22.36, -22.3, 8.1 - i * 0.45, 8.25 - i * 0.45, 3.0, 5.4 - (i * 5 % 3) * 0.3, "board_text")
	for z: float in [-5.4, 5.4]:
		fill(-22.2, -22.1, 8.6, ROOF + 0.9, z - 0.05, z + 0.05, "iron")
	# Globes over the galleries and the halls.
	for s: float in [-1.0, 1.0]:
		for x: float in [-58.0, -38.5, -24.0, -9.8]:
			fill(x - 0.04, x + 0.04, 9.0, ROOF, 12.6 * s - 0.04, 12.6 * s + 0.04, "iron")
			fill(x - 0.35, x + 0.35, 8.4, 9.0, 12.6 * s - 0.35, 12.6 * s + 0.35, "lamp")
	overhead = false


# ------------------------------------------------------------------ light

## Daylight through the glass of the vault on to the concourse, lamplight
## everywhere else. By night there are only the lamps.
func build_environment() -> void:
	var l := DayLight.new()
	l.own_hour = 11.0
	l.sun_angles = Vector3(-62.0, 24.0, 0.0)
	l.sun_color = Color(1.0, 0.93, 0.8)
	l.sun_energy = 0.3
	l.plain_background = Color(0.6, 0.7, 0.8)
	l.ambient_color = Color(1.0, 0.95, 0.86)
	l.ambient_energy = 0.52
	l.fog_color = Color(0.7, 0.7, 0.66)
	l.fog_density = 0.0018
	l.shadow_distance = 80.0
	l.shadow_layers = 2
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 1.3
	l.night_ambient = 0.74
	l.night_ambient_color = Color(0.86, 0.82, 0.9)
	l.night_fill = 0.55
	l.moon_energy = 0.14
	add_light(l)
	l.add_glow(_material("skylight"), "base_color", palette["skylight"], Color(0.04, 0.06, 0.13))
	l.add_fill(Vector3(-56.0, 38.0, 0.0), Color(1.0, 0.95, 0.86), 0.42)
	l.add_fill(Vector3(-28.0, -148.0, 0.0), Color(0.82, 0.88, 1.0), 0.24)
	var warm := Color(1.0, 0.8, 0.54)
	for side: float in [-1.0, 1.0]:
		l.add_lamp(Vector3(14 * side, -1.6, 0), 15.0, 1.0, 1.2, warm)
		l.add_lamp(Vector3(40 * side, -1.8, 0), 12.0, 0.9, 1.1, warm)
		l.add_lamp(Vector3(26 * side, -1.8, 16.5), 13.0, 0.9, 1.1, warm)
		l.add_lamp(Vector3(26 * side, -1.8, -16.5), 13.0, 0.9, 1.1, warm)
		l.add_lamp(Vector3(55 * side, 7.4, 0), 18.0, 0.4, 1.4, warm)
		for z: float in [-19.0, 0.0, 19.0]:
			l.add_lamp(Vector3(72 * side, 3.6, z), 15.0, 0.6, 1.4, warm)
			l.add_lamp(Vector3(66.6 * side, 3.6, z * 0.8), 11.0, 0.4, 1.2, warm)
		l.add_lamp(Vector3(28 * side, 8.0, 11), 16.0, 0.0, 1.4, warm)
		l.add_lamp(Vector3(12 * side, 8.0, -11), 16.0, 0.0, 1.4, warm)
	l.add_lamp(Vector3(0, 6.6, 0), 14.0, 0.4, 1.4, warm)
