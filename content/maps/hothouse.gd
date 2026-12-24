extends KitMap
## Hothouse: the glasshouses of a botanical garden.
##
## 156 x 82 m, the same after half a turn. Orange comes from the west, Blue from
## the east. In the middle stands the palm house, 15 m high, round a tree older
## than the garden:
##
##   9 m     a platform in the crown, with a bridge to a balcony under the roof
##   4.5 m   the canopy walk: along all four walls, out to the tree on two
##           bridges, and out of the building over the avenue to either base.
##           A ladder on either side of the tree goes on up
##   0 m     paths between the beds
##  -3.4 m   the boiler room, at the end of a tunnel from each base
##
## A team comes in inside its potting house, a long shed along the end of the
## garden: five doors behind the tall hedges, and stairs down to the tunnel.
##
## Each side has a desert house, with a hill of rock in it, and a fernery round a
## gully 2.4 m deep that a branch of the tunnel comes out in. Outside there are a
## hedge garden and a pergola along one edge, and along the other a lily pool
## with a belvedere at the end of it.
##
## Nearly every wall is glass on a metre of brick. Little of it lasts.

const WALK := 4.5
const CROWN := 9.0
const EAVES := 12.0
const RIDGE := 15.5
const TUNNEL := -3.4
const GULLY := -2.4
const LOW := 5.0 ## height of the walls of the smaller houses
const UPSTAIRS := 3.8 ## the terrace of the belvedere

const STAIRS_TUNNEL := [-55.0, -49.4, -1.3, 1.3]
const STAIRS_BASE := [-75.2, -69.6, -4.35, -1.75]
const STAIRS_BOILERS := [-8.6, -3.0, -8.7, -6.5]
const GORGE := [-41.5, -26.5, -21.0, -9.0]
const POOL := [-40.0, -16.0, -36.5, -28.5]


func build() -> void:
	display_name = "Hothouse"
	palette.merge({
		"grass": Color(0.24, 0.36, 0.13),
		"gravel": Color(0.53, 0.47, 0.37),
		"paving": Color(0.47, 0.46, 0.42),
		"tiles": Color(0.5, 0.42, 0.35),
		"sand": Color(0.66, 0.53, 0.33),
		"rock": Color(0.55, 0.38, 0.25),
		"moss": Color(0.2, 0.28, 0.13),
		"slate": Color(0.27, 0.3, 0.3),
		"soil": Color(0.2, 0.14, 0.1),
		"brick": Color(0.47, 0.24, 0.17),
		"coping": Color(0.55, 0.51, 0.43),
		"iron": Color(0.55, 0.58, 0.54),
		"green_iron": Color(0.12, 0.27, 0.2),
		"deck": Color(0.42, 0.32, 0.2),
		"bark": Color(0.33, 0.25, 0.17),
		"leaf": Color(0.16, 0.36, 0.12),
		"leaf_light": Color(0.35, 0.5, 0.14),
		"leaf_dark": Color(0.09, 0.24, 0.12),
		"hedge": Color(0.12, 0.26, 0.1),
		"cactus": Color(0.25, 0.43, 0.24),
		"bloom": Color(0.75, 0.22, 0.38),
		"wisteria": Color(0.45, 0.33, 0.63),
		"water": Color(0.1, 0.3, 0.32),
		"pot": Color(0.65, 0.32, 0.17),
		"copper": Color(0.26, 0.5, 0.43),
		"steel": Color(0.42, 0.44, 0.46),
		"limewash": Color(0.74, 0.72, 0.66),
		"orange": Color(0.88, 0.38, 0.1),
		"blue": Color(0.12, 0.4, 0.72),
		"lamp": Color(1.0, 0.94, 0.78),
	})
	unlit = ["lamp"]
	twin_colors = {"orange": "blue"}

	_ground()
	_tunnels()
	_palm_house()
	_canopy_walk()
	_old_tree()
	_palm_beds()
	_desert_house()
	_fernery()
	_avenue()
	_boiler_house()
	_hedge_garden()
	_lily_pool()
	_belvedere()
	_base()
	_boundary()

	# [x, z] and which gap in the wall it faces.
	for p: Array in [[-76.4, -39.0, -34.5], [-73.2, -39.6, -34.5], [-73.6, -29.6, -34.5], [-76.2, -27.0, -20.0], [-73.0, -25.2, -20.0], [-76.2, -14.6, -20.0],
			[-76.4, -8.6, 6.4], [-72.2, -8.4, 6.4], [-76.4, 1.6, 6.4], [-73.0, 10.0, 6.4],
			[-76.2, 14.6, 20.0], [-73.0, 25.2, 20.0], [-76.2, 27.0, 20.0], [-73.4, 29.8, 34.5], [-76.4, 38.8, 34.5], [-73.0, 39.6, 34.5]]:
		spawn_to(p[0], p[1], -69.2, p[2])
	lookout(-57.0, 1.7, 8.0, -80.0)

	hotspot(Vector3(-4, CROWN, 0)) # up in the tree
	hotspot(Vector3(0, WALK, -13.5)) # the canopy walk
	hotspot(Vector3(-7, 0, 0)) # the palm house
	hotspot(Vector3(-7, TUNNEL, 0)) # the boiler room
	hotspot(Vector3(-34, 1.2, 16)) # the hill in the desert house
	hotspot(Vector3(-32, GULLY, -16)) # the gully
	hotspot(Vector3(-38, 0, 30)) # the hedge garden
	hotspot(Vector3(-28, -0.4, -33)) # the lily pool
	hotspot(Vector3(-7, UPSTAIRS, -35)) # the belvedere

	point_spot(Vector3(-38, -0.4, -30)) # the lily pool
	point_spot(Vector3(-20, 0, 28)) # the hedge garden
	point_spot(Vector3(-34, 1.2, 16)) # the hill in the desert house
	point_spot(Vector3(-34, GULLY, -14)) # the gully
	point_spot(Vector3(-20, 0, 0)) # the avenue
	point_spot(Vector3(-12, 0, 18)) # beside the palm house
	point_spot(Vector3(0, 0, -20))
	point_spot(Vector3(0, 0, 28)) # the lawn
	point_spot(Vector3(0, 0, 8)) # inside the palm house
	point_spot(Vector3(-6, TUNNEL, -2)) # the boiler room
	hill_spot(Vector3(0, 0, 4))
	hill_spot(Vector3(0, TUNNEL, 4))
	hill_spot(Vector3(0, CROWN, 3))


# ------------------------------------------------------------------ the ground

func _turned(hole: Array) -> Array:
	return [-hole[1], -hole[0], -hole[3], -hole[2]]


func _ground() -> void:
	var holes := []
	for h: Array in [STAIRS_TUNNEL, STAIRS_BOILERS, GORGE, POOL]:
		holes.append(h)
		holes.append(_turned(h))
	twin = ALONE
	slab(-66, 66, -41, 41, 0.0, "grass", 0.4, holes)
	slab(-17.8, 17.8, -14.8, 14.8, 0.03, "tiles", 0.05, [STAIRS_BOILERS, _turned(STAIRS_BOILERS)])
	twin = TURNED
	fill(-40, -16, -0.8, -0.4, -36.5, -28.5, "water")
	# The paths: down the avenue, round both houses, and along the edges.
	slab(-66, -18.2, -4.4, 4.6, 0.03, "gravel", 0.05, [STAIRS_TUNNEL])
	fill(-48.4, -44.2, -0.02, 0.03, 4.6, 41, "gravel")
	fill(-48.4, -44.2, -0.02, 0.03, -41, -4.4, "gravel")
	fill(-44.2, 0, -0.02, 0.03, 24.2, 27.0, "gravel")
	fill(-44.2, 0, -0.02, 0.03, -28.5, -24.2, "paving")
	fill(-44.2, -16, -0.02, 0.03, -40.4, -36.5, "paving")
	fill(-23.8, -18.2, -0.02, 0.03, 4.6, 24.2, "gravel")
	fill(-23.8, -18.2, -0.02, 0.03, -24.2, -4.4, "gravel")


func _tunnels() -> void:
	# From the boiler house to the boiler room, z -1.3..1.3.
	fill(-49.6, -12.0, TUNNEL - 0.4, TUNNEL, -1.7, 1.7, "slate")
	fill(-55.4, -12.0, TUNNEL - 0.4, -0.4, 1.3, 1.7, "brick")
	wall_x(-1.5, -55.4, -12.0, TUNNEL - 0.4, -0.4, "brick", [[-34.0, 2.6, 3.4], [-47.9, 2.4, 3.0]], 0.4)
	fill(-34.0 - 1.3, -34.0 + 1.3, TUNNEL - 0.4, TUNNEL, -1.7, -1.3, "slate")
	fill(-55.4, -55.0, TUNNEL - 0.4, -0.4, -1.3, 1.3, "brick")
	overhead = true
	fill(-49.4, -12.0, -0.43, -0.4, -1.3, 1.3, "coping")
	fill(-35.3, -32.7, -0.43, -0.4, -9.0, -1.3, "coping")
	slab(-12, 0, -9, 9, -0.4, "coping", 0.03, [STAIRS_BOILERS])
	overhead = false
	flight(Vector3(-49.4, TUNNEL, 0), Vector3(-55.0, 0, 0), 2.6, "slate", "green_iron", [])
	guard(STAIRS_TUNNEL, 0, "green_iron", ["x0"])
	# The way from the potting house, beside the one from the boiler house.
	fill(-70.0, -46.3, TUNNEL - 0.4, TUNNEL, -4.75, -1.7, "slate")
	fill(-75.6, -46.3, TUNNEL - 0.4, -0.4, -4.75, -4.35, "brick")
	fill(-75.6, -55.4, TUNNEL - 0.4, -0.4, -1.75, -1.3, "brick")
	fill(-75.6, -75.2, TUNNEL - 0.4, -0.4, -4.35, -1.75, "brick")
	fill(-46.7, -46.3, TUNNEL - 0.4, -0.4, -4.35, -1.7, "brick")
	overhead = true
	fill(-69.6, -46.7, -0.43, -0.4, -4.35, -1.75, "coping")
	overhead = false
	flight(Vector3(-69.6, TUNNEL, -3.05), Vector3(-75.2, 0, -3.05), 2.6, "slate", "green_iron", [])
	guard(STAIRS_BASE, 0, "green_iron", ["x0"])
	fill(-64.6, -63.2, TUNNEL, TUNNEL + 1.0, -4.35, -3.5, "wood")
	fill(-54.4, -53.0, TUNNEL, TUNNEL + 0.9, -2.6, -1.75, "deck")
	for x: float in [-66.0, -58.0, -50.0]:
		lamp(x, -0.43, -3.05, 1.6, 0.25)
	# The branch up to the gully.
	fill(-35.7, -32.3, TUNNEL - 0.4, TUNNEL, -9.0, -1.7, "slate")
	incline(Vector3(-34, TUNNEL, -4.4), Vector3(-34, GULLY, -8.9), 2.6, "slate", "iron", [])
	fill(-35.7, -35.3, TUNNEL - 0.4, -0.4, -9.4, -1.7, "brick")
	fill(-32.7, -32.3, TUNNEL - 0.4, -0.4, -9.4, -1.7, "brick")
	# Pipes along the wall, a barrow, sacks.
	fill(-48.0, -12.0, -1.0, -0.75, 1.0, 1.3, "copper")
	fill(-48.0, -12.0, -1.4, -1.2, 1.1, 1.3, "steel")
	fill(-42.0, -40.6, TUNNEL, TUNNEL + 0.9, -1.3, -0.5, "deck")
	fill(-26.0, -24.4, TUNNEL, TUNNEL + 1.1, 0.3, 1.3, "wood")
	fill(-18.6, -17.4, TUNNEL, TUNNEL + 0.9, -1.3, -0.4, "wood")
	for x: float in [-45.0, -34.0, -22.0]:
		lamp(x, -0.43, 0, 1.6, 0.25)
	# The boiler room under the palm house, x -12..12, z -9..9.
	twin = ALONE
	fill(-12.4, 12.4, TUNNEL - 0.4, TUNNEL, -9.4, 9.4, "slate")
	fill(-2.2, 2.2, TUNNEL, -0.4, -1.8, 1.8, "soil")
	twin = TURNED
	wall_z(-12.2, -9.4, 9.4, TUNNEL, -0.4, "brick", [[0.0, 2.6, 2.7]], 0.4, "coping")
	fill(-12, 12, TUNNEL, -0.4, -9.4, -9.0, "brick")
	fill(-3.4, -2.2, TUNNEL, TUNNEL + 0.9, -1.2, 0.8, "bark")
	fill(-1.0, 1.4, TUNNEL, TUNNEL + 1.6, -2.7, -1.8, "bark")
	flight(Vector3(-3.0, TUNNEL, -7.6), Vector3(-8.6, 0, -7.6), 2.2, "steel", "green_iron")
	guard(STAIRS_BOILERS, 0.03, "green_iron", ["x0"])
	for x: float in [-9.6, -5.4]:
		fill(x - 1.4, x + 1.4, TUNNEL, TUNNEL + 2.2, 4.4, 8.4, "green_iron")
		fill(x - 1.0, x + 1.0, TUNNEL + 0.4, TUNNEL + 1.2, 4.34, 4.4, "orange")
		fill(x - 0.25, x + 0.25, TUNNEL + 2.2, -0.4, 6.0, 6.5, "copper")
	fill(-11.6, -9.8, TUNNEL, TUNNEL + 1.0, -8.6, -5.4, "soil")
	fill(-8.4, -7.2, TUNNEL, TUNNEL + 1.2, -3.6, -2.2, "wood")
	for x: float in [-7.5, 3.0]:
		lamp(x, -0.43, 2.8, 2.6, 0.3)


# ------------------------------------------------------------------ glass

## A wall of glass on a foot of brick, from a0 to a1 along X or Z, with a post
## about every `bay` metres. Doors are [centre, width].
func glaze(along_x: bool, at: float, a0: float, a1: float, y0: float, y1: float, doors: Array = [], bay := 3.7, foot := "brick") -> void:
	const SILL := 1.0
	const DOOR := 2.9
	var ends := [a0]
	var gaps := []
	var bays := []
	var sorted := doors.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for d: Array in sorted:
		ends.append_array([d[0] - d[1] * 0.5, d[0] + d[1] * 0.5])
		gaps.append([d[0], d[1], SILL])
		bays.append([d[0], d[1], DOOR - SILL])
	ends.append(a1)
	for i in range(0, ends.size(), 2):
		var long: float = ends[i + 1] - ends[i]
		if long < 1.4:
			continue
		var n := maxi(roundi(long / bay), 1)
		for k in n:
			bays.append([ends[i] + (k + 0.5) * long / n, long / n - 0.36, y1 - y0 - SILL - 0.4, 0.0])
	_wall(along_x, at, a0, a1, y0, y0 + SILL, foot, gaps, 0.3, "")
	_wall(along_x, at, a0, a1, y0 + SILL, y1, "iron", bays, 0.2, "")


## The bare ribs of a glass roof over x0..x1, z0..z1 with the ridge along X.
func ribs(x0: float, x1: float, z0: float, z1: float, eaves: float, ridge: float, every: float, thick: float) -> void:
	overhead = true
	var n := roundi((x1 - x0) / every)
	var middle := (z0 + z1) * 0.5
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		strut(Vector3(x, eaves, z0), Vector3(x, ridge, middle), thick, "iron")
		strut(Vector3(x, eaves, z1), Vector3(x, ridge, middle), thick, "iron")
	for z: float in [z0, z1]:
		var half := (z + middle) * 0.5
		fill(x0, x1, (eaves + ridge) * 0.5 - 0.02, (eaves + ridge) * 0.5 + thick * 0.6, half - thick * 0.4, half + thick * 0.4, "iron")
		fill(x0 - 0.15, x1 + 0.15, eaves - 0.02, eaves + 0.25, z - 0.2, z + 0.2, "iron")
	fill(x0 - 0.15, x1 + 0.15, ridge - 0.1, ridge + 0.35, middle - 0.2, middle + 0.2, "iron")
	overhead = false


# ------------------------------------------------------------------ the palm house

func _palm_house() -> void:
	# x -18..18, z -15..15, in three tiers.
	glaze(false, -18.0, -15, 15, 0, 4.2, [[-9.5, 2.8], [0.0, 3.6], [9.5, 2.8]])
	glaze(true, -15.0, -18, 18, 0, 4.2, [[-1.5, 3.0], [12.0, 3.0]])
	fill(-18.2, -17.8, 4.2, WALK, -15.2, 15.2, "iron")
	fill(-18, 18, 4.2, WALK, -15.2, -14.8, "iron")
	glaze(false, -18.0, -15, 15, WALK, 8.6, [[2.9, 2.2]], 4.3, "iron")
	glaze(true, -15.0, -18, 18, WALK, 8.6, [], 4.3, "iron")
	fill(-18.2, -17.8, 8.6, CROWN, -15.2, 15.2, "iron")
	fill(-18, 18, 8.6, CROWN, -15.2, -14.8, "iron")
	glaze(false, -18.0, -15, 15, CROWN, EAVES, [], 4.6, "iron")
	glaze(true, -15.0, -18, 18, CROWN, EAVES, [], 4.6, "iron")
	fill(-18.25, -17.75, 0, EAVES, -15.25, -14.75, "iron")
	fill(17.75, 18.25, 0, EAVES, -15.25, -14.75, "iron")
	twin = ALONE
	ribs(-18, 18, -15, 15, EAVES, RIDGE, 4.5, 0.26)
	twin = TURNED
	overhead = true
	for z: float in [-7.5, 0.0]:
		fill(-18.12, -17.88, EAVES, 13.7 if z < 0.0 else RIDGE, z - 0.12, z + 0.12, "iron")
	fill(-18.4, -18.2, 6.9, 8.3, -2.4, 0.6, "orange")
	overhead = false
	# The glazed passages to the two houses.
	for z: float in [9.5, -9.5]:
		glaze(true, z - 1.5, -23.85, -18.15, 0, 3.2, [], 5.7)
		glaze(true, z + 1.5, -23.85, -18.15, 0, 3.2, [], 5.7)
		fill(-23.9, -18.1, -0.02, 0.035, z - 1.4, z + 1.4, "tiles")
		overhead = true
		for x: float in [-23.7, -21.0, -18.3]:
			fill(x - 0.1, x + 0.1, 3.2, 3.4, z - 1.6, z + 1.6, "iron")
		fill(-23.8, -18.2, 3.4, 3.5, z - 0.1, z + 0.1, "iron")
		overhead = false


func _canopy_walk() -> void:
	# All the way round at 4.5 m, against the glass.
	fill(-17.8, 17.8, WALK - 0.25, WALK, -14.8, -12.2, "deck")
	fill(-17.8, -15.2, WALK - 0.25, WALK, -12.2, 12.2, "deck")
	fill(-15.2, -12.8, WALK - 0.25, WALK, -12.2, -9.8, "deck")
	flight(Vector3(-5.2, 0, -11.0), Vector3(-12.8, WALK, -11.0), 2.1, "green_iron", "iron")
	rail_x(-12.14, -12.7, 15.2, WALK, "iron")
	rail_z(-15.14, -9.8, 12.2, WALK, "iron", [[0.0, 2.3]])
	rail_x(-9.74, -15.2, -12.8, WALK, "iron")
	for x: float in [-9.0, 0.0, 9.0]:
		fill(x - 0.12, x + 0.12, 0, WALK - 0.25, -12.42, -12.18, "iron")
	for z: float in [-5.5, 5.5]:
		fill(-15.42, -15.18, 0, WALK - 0.25, z - 0.12, z + 0.12, "iron")
	# Out to the tree.
	fill(-15.2, -6.0, WALK - 0.25, WALK, -1.2, 1.2, "deck")
	for z: float in [-1.14, 1.14]:
		rail_x(z, -15.1, -6.0, WALK, "iron")
	# Two rings round the trunk, and a ladder between them from a bay in the lower.
	twin = ALONE
	for y: float in [WALK, CROWN]:
		slab(-6, 6, -4, 4, y, "deck", 0.25, [[-1.5, 1.5, -1.5, 1.5]])
	twin = TURNED
	fill(0.4, 4.4, WALK - 0.25, WALK, 4.0, 6.4, "deck")
	rail_x(3.94, -5.9, 5.9, WALK, "iron", [[1.65, 2.5]])
	rail_z(-5.94, -4.0, 4.0, WALK, "iron", [[0.0, 2.3]])
	rail_x(6.34, 0.4, 4.4, WALK, "iron")
	for x: float in [0.46, 4.34]:
		rail_z(x, 4.0, 6.28, WALK, "iron")
	ladder(Vector3(3.4, WALK, 4.08), CROWN, Vector3.BACK, "green_iron")
	rail_z(5.94, -12.2, 4.0, CROWN, "iron")
	rail_x(3.94, -3.9, 5.88, CROWN, "iron", [[3.4, 1.0]])
	# From the upper one to a balcony under the eaves.
	fill(-6.0, -3.9, CROWN - 0.25, CROWN, 4.0, 12.2, "deck")
	rail_z(-3.96, 4.0, 12.2, CROWN, "iron")
	fill(-13.0, 3.0, CROWN - 0.25, CROWN, 12.2, 14.8, "deck")
	rail_x(12.26, -13.0, 3.0, CROWN, "iron", [[-4.95, 2.1]])
	rail_z(-12.94, 12.2, 14.8, CROWN, "iron")
	rail_z(2.94, 12.2, 14.8, CROWN, "iron")
	fill(-10.0, -8.6, CROWN, CROWN + 1.0, 13.6, 14.4, "pot")
	fill(0.2, 1.4, CROWN, CROWN + 1.0, 12.6, 13.4, "pot")
	fill(-0.6, 0.8, WALK, WALK + 1.0, -14.5, -13.7, "pot")
	fill(11.0, 12.2, WALK, WALK + 1.0, -13.1, -12.4, "pot")


func _old_tree() -> void:
	twin = ALONE
	column(0, 0, 0, EAVES + 0.5, 3.0, "bark")
	overhead = true
	fill(-6.6, 6.6, 11.3, 13.2, -4.6, 4.6, "leaf")
	fill(-4.6, 4.6, 13.2, 14.5, -2.6, 2.6, "leaf_light")
	box(Vector3(0, 12.0, 0), Vector3(12.4, 1.2, 7.6), "leaf_dark", 24.0)
	overhead = false
	twin = TURNED
	# Its roots, and branches that go out over the walk.
	fill(-3.7, -1.5, 0, 0.85, -0.8, 0.5, "bark")
	fill(-0.7, 0.8, 0, 0.85, -3.4, -1.5, "bark")
	box(Vector3(-2.0, 0.85, 1.9), Vector3(1.0, 1.7, 2.4), "bark", -45.0)
	overhead = true
	strut(Vector3(-1.0, 7.2, 1.0), Vector3(-9.4, 11.4, 6.0), 0.55, "bark")
	fill(-12.0, -7.4, 10.9, 12.3, 4.2, 8.2, "leaf")
	strut(Vector3(-1.0, 11.0, -1.0), Vector3(-9.0, 12.0, -5.2), 0.5, "bark")
	fill(-11.4, -7.0, 11.5, 12.9, -7.2, -3.6, "leaf_light")
	overhead = false


## A palm: a bare trunk and eight drooping leaves.
func palm(x: float, z: float, foot: float, high: float, reach: float, turn := 0.0, leaf := "leaf") -> void:
	fill(x - 0.2, x + 0.2, foot, foot + high, z - 0.2, z + 0.2, "bark")
	overhead = true
	var top := Vector3(x, foot + high, z)
	for i in 8:
		var way := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(turn + i * 45.0))
		var long := reach * (1.0 if i % 2 == 0 else 0.78)
		ramp(top + way * long + Vector3(0, -0.34 * long, 0), top + Vector3(0, 0.25 if i % 2 == 0 else 0.5, 0), 0.6, leaf if i % 2 == 0 else "leaf_light", 0.1)
	overhead = false


func _palm_beds() -> void:
	# Raised beds with a kerb of brick to hide behind.
	fill(-14.0, -9.4, 0, 0.9, 2.6, 8.2, "brick")
	fill(-13.8, -9.6, 0.9, 0.95, 2.8, 8.0, "soil")
	palm(-12.4, 6.6, 0.9, 7.8, 3.4, 10.0)
	palm(-10.4, 4.0, 0.9, 5.4, 2.6, 30.0, "leaf_dark")
	box(Vector3(-12.6, 1.35, 3.9), Vector3(1.5, 0.9, 1.5), "leaf_light", 20.0)
	fill(-13.4, -10.4, 0, 0.9, -7.4, -3.2, "brick")
	fill(-13.2, -10.6, 0.9, 0.95, -7.2, -3.4, "soil")
	palm(-11.9, -5.4, 0.9, 6.6, 3.0, 0.0)
	fill(-13.0, -11.0, 0.95, 1.6, -4.4, -3.6, "bloom")
	# Free-standing pots and a bench or two; ferns one can walk over.
	fill(4.4, 9.0, 0, 0.35, -11.4, -9.6, "leaf_dark")
	fill(4.6, 5.6, 0, 1.1, -7.8, -6.8, "pot")
	box(Vector3(5.1, 1.5, -7.3), Vector3(1.4, 0.8, 1.4), "leaf", 30.0)
	fill(1.4, 3.8, 0, 0.4, -9.0, -8.3, "deck")
	fill(-7.6, -6.4, 0, 1.0, 9.4, 10.6, "pot")
	box(Vector3(-7.0, 1.6, 10.0), Vector3(1.9, 1.2, 1.9), "leaf_light", 15.0)
	fill(-1.4, 1.0, 0, 0.4, 10.6, 11.3, "deck")
	fill(-8.6, -7.8, 0, 1.0, 1.6, 2.4, "pot")


# ------------------------------------------------------------------ the two houses

func _desert_house() -> void:
	# x -44..-24, z 6..24.
	const X0 := -44.0
	const X1 := -24.0
	glaze(true, 6.0, X0, X1, 0, LOW, [[-40.0, 2.8]])
	glaze(true, 24.0, X0, X1, 0, LOW, [[-29.0, 2.8]])
	glaze(false, X0, 6, 24, 0, LOW, [[15.0, 3.0]])
	glaze(false, X1, 6, 24, 0, LOW, [[9.5, 2.8]])
	for x: float in [X0, X1]:
		for z: float in [6.0, 24.0]:
			fill(x - 0.2, x + 0.2, 0, LOW, z - 0.2, z + 0.2, "iron")
	ribs(X0, X1, 6, 24, LOW, 7.4, 4.0, 0.18)
	fill(-43.85, -24.15, -0.02, 0.03, 6.15, 23.85, "sand")
	# A hill of flat rocks. Each is low enough to walk up.
	fill(-39.4, -29.0, 0, 0.4, 11.8, 20.0, "rock")
	fill(-37.8, -30.0, 0.4, 0.8, 13.0, 18.8, "sand")
	fill(-36.4, -31.6, 0.8, 1.2, 14.0, 17.8, "rock")
	box(Vector3(-36.6, 1.4, 18.0), Vector3(1.8, 1.4, 1.2), "rock", 20.0)
	box(Vector3(-31.4, 1.3, 13.8), Vector3(1.5, 1.2, 1.7), "rock", -25.0)
	box(Vector3(-41.6, 0.7, 21.0), Vector3(2.0, 1.4, 1.8), "rock", 12.0)
	box(Vector3(-27.0, 0.65, 14.4), Vector3(1.6, 1.3, 2.4), "rock", -18.0)
	box(Vector3(-34.4, 0.55, 9.0), Vector3(2.6, 1.1, 1.0), "rock", 8.0)
	for at: Array in [[-41.6, 11.8, 3.4], [-33.2, 21.6, 2.8], [-27.2, 11.8, 3.8], [-38.4, 9.4, 2.2]]:
		cactus(at[0], 0, at[1], at[2])
	cactus(-34.0, 1.2, 16.9, 3.0)
	for at: Array in [[-30.2, 8.6], [-42.4, 17.8], [-25.8, 21.8]]:
		box(Vector3(at[0], 0.45, at[1]), Vector3(0.9, 0.9, 0.9), "cactus", 22.0)
		fill(at[0] - 0.2, at[0] + 0.2, 0.9, 1.05, at[1] - 0.2, at[1] + 0.2, "bloom")


func cactus(x: float, y: float, z: float, high: float) -> void:
	fill(x - 0.25, x + 0.25, y, y + high, z - 0.25, z + 0.25, "cactus")
	fill(x + 0.25, x + 0.8, y + high * 0.45, y + high * 0.45 + 0.35, z - 0.18, z + 0.18, "cactus")
	fill(x + 0.5, x + 0.85, y + high * 0.45, y + high * 0.8, z - 0.18, z + 0.18, "cactus")
	fill(x - 0.75, x - 0.25, y + high * 0.6, y + high * 0.6 + 0.32, z - 0.16, z + 0.16, "cactus")
	fill(x - 0.78, x - 0.46, y + high * 0.6, y + high * 0.95, z - 0.16, z + 0.16, "cactus")


func _fernery() -> void:
	# x -44..-24, z -24..-6, round a gully.
	const X0 := -44.0
	const X1 := -24.0
	glaze(true, -6.0, X0, X1, 0, LOW, [[-29.0, 2.8]])
	glaze(true, -24.0, X0, X1, 0, LOW, [[-38.0, 2.8]])
	glaze(false, X0, -24, -6, 0, LOW, [[-13.0, 3.0]])
	glaze(false, X1, -24, -6, 0, LOW, [[-9.5, 2.8]])
	for x: float in [X0, X1]:
		for z: float in [-24.0, -6.0]:
			fill(x - 0.2, x + 0.2, 0, LOW, z - 0.2, z + 0.2, "iron")
	ribs(X0, X1, -24, -6, LOW, 7.4, 4.0, 0.18)
	slab(-43.85, -24.15, -23.85, -6.15, 0.03, "slate", 0.05, [GORGE])
	# The gully, walled in rock.
	fill(-41.5, -26.5, GULLY - 0.4, GULLY, -21.0, -9.0, "moss")
	fill(-41.9, -41.5, GULLY - 0.4, -0.4, -21.4, -8.6, "slate")
	fill(-26.5, -26.1, GULLY - 0.4, -0.4, -21.4, -8.6, "slate")
	fill(-41.5, -26.5, GULLY - 0.4, -0.4, -21.4, -21.0, "slate")
	wall_x(-8.8, -41.5, -26.5, GULLY - 0.4, -0.4, "slate", [[-34.0, 2.6, 2.4]], 0.4)
	flight(Vector3(-37.0, GULLY, -19.9), Vector3(-41.5, 0, -19.9), 2.2, "slate", "iron", [1])
	flight(Vector3(-31.0, GULLY, -10.1), Vector3(-26.5, 0, -10.1), 2.2, "slate", "iron", [1])
	fill(-35.1, -32.9, -0.25, 0, -21.0, -9.0, "deck")
	for x: float in [-35.04, -32.96]:
		rail_z(x, -21.0, -9.0, 0, "iron")
	rail_x(-8.94, -41.5, -26.5, 0, "iron", [[-34.0, 2.0]])
	rail_x(-21.06, -41.5, -26.5, 0, "iron", [[-34.0, 2.0]])
	rail_z(-41.56, -21.0, -9.0, 0, "iron", [[-19.9, 2.2]])
	rail_z(-26.44, -21.0, -9.0, 0, "iron", [[-10.1, 2.2]])
	# A stream from a fall in the west wall.
	fill(-41.5, -41.3, GULLY, -0.4, -15.6, -13.8, "water")
	fill(-41.3, -26.5, GULLY, GULLY + 0.02, -15.4, -14.0, "water")
	box(Vector3(-38.6, GULLY + 0.55, -12.0), Vector3(2.0, 1.1, 1.4), "slate", 18.0)
	box(Vector3(-29.6, GULLY + 0.6, -18.2), Vector3(1.6, 1.2, 1.8), "slate", -14.0)
	box(Vector3(-31.4, GULLY + 0.45, -13.0), Vector3(1.2, 0.9, 1.2), "moss", 30.0)
	fill(-36.4, -35.0, GULLY, GULLY + 0.35, -18.2, -16.4, "leaf_dark")
	fill(-28.4, -27.0, GULLY, GULLY + 0.35, -13.2, -11.6, "leaf")
	# Tree ferns come up through it and hang over the bridge.
	palm(-37.8, -16.6, GULLY, 5.4, 2.8, 15.0, "leaf_dark")
	palm(-29.2, -15.8, GULLY, 6.0, 3.0, 0.0)
	palm(-42.7, -7.4, 0, 3.2, 1.9, 20.0)
	palm(-25.4, -22.4, 0, 3.4, 2.0, 5.0, "leaf_dark")
	fill(-40.6, -39.4, 0, 1.0, -7.4, -6.4, "pot")
	fill(-30.4, -28.0, 0, 0.9, -23.4, -22.6, "deck")
	fill(-43.6, -42.8, 0, 1.0, -22.8, -21.8, "pot")


# ------------------------------------------------------------------ the avenue

func _avenue() -> void:
	# The canopy walk goes on over it, down to the ground by the boiler house.
	fill(-39.0, -18.2, WALK - 0.25, WALK, 1.73, 4.07, "deck")
	for z: float in [1.79, 4.01]:
		rail_x(z, -39.0, -18.2, WALK, "green_iron")
	flight(Vector3(-46.4, 0, 2.9), Vector3(-39.0, WALK, 2.9), 2.1, "green_iron", "green_iron")
	for x: float in [-38.6, -31.8, -25.0]:
		for z: float in [1.94, 3.86]:
			fill(x - 0.12, x + 0.12, 0, WALK - 0.25, z - 0.12, z + 0.12, "green_iron")
	# A fountain, benches, clipped trees.
	fill(-34.6, -30.6, 0, 0.85, -3.4, 0.4, "coping")
	fill(-34.2, -31.0, 0.85, 0.87, -3.0, 0.0, "water")
	fill(-33.0, -32.2, 0.85, 2.2, -1.9, -1.1, "coping")
	fill(-33.6, -31.6, 2.2, 2.45, -2.5, -0.5, "coping")
	for x: float in [-43.0, -38.2, -26.6, -21.6]:
		fill(x - 0.6, x + 0.6, 0, 0.9, -4.0, -2.8, "pot")
		box(Vector3(x, 1.7, -3.4), Vector3(1.4, 1.6, 1.4), "leaf_dark")
		box(Vector3(x, 2.9, -3.4), Vector3(0.9, 0.8, 0.9), "leaf_dark")
	fill(-41.4, -39.6, 0, 0.4, -4.0, -3.3, "deck")
	fill(-25.0, -23.2, 0, 0.4, -4.0, -3.3, "deck")
	fill(-28.8, -27.4, 0, 1.0, 2.2, 3.4, "wood")
	fill(-22.4, -21.2, 0, 1.0, 5.0, 6.4, "pot")
	# The courts beside the palm house: a water tank, a hand cart, timber.
	fill(-22.8, -20.8, 0, 2.2, 14.0, 17.0, "copper")
	fill(-20.4, -19.0, 0, 1.0, 20.4, 22.6, "wood")
	fill(-23.0, -21.6, 0, 1.2, -17.4, -15.2, "steel")
	crate(-19.8, 0, -21.6, 1.3, 1.3, 12.0)


func _boiler_house() -> void:
	# x -57..-48.5, z -4.5..4.5, over the stairs to the tunnel.
	wall_z(-56.85, -4.5, 4.5, 0, 3.6, "brick", [[0.0, 2.4, 2.6], [-3.0, 1.6, 2.4, 1.0], [3.0, 1.6, 2.4, 1.0]], 0.3, "coping")
	wall_z(-48.65, -4.5, 4.5, 0, 3.6, "brick", [[-3.0, 2.2, 2.6], [1.4, 3.0, 2.4, 1.0]], 0.3, "coping")
	wall_x(4.35, -56.7, -48.8, 0, 3.6, "brick", [[-54.6, 2.4, 2.6], [-51.0, 2.6, 2.4, 1.0]], 0.3, "coping")
	wall_x(-4.35, -56.7, -48.8, 0, 3.6, "brick", [[-51.4, 2.4, 2.6], [-54.8, 2.4, 2.4, 1.0]], 0.3, "coping")
	overhead = true
	fill(-57.3, -48.2, 3.6, 3.9, -4.9, 4.9, "slate")
	fill(-55.6, -49.9, 3.9, 4.7, -2.6, 2.6, "slate")
	overhead = false
	fill(-50.6, -49.0, 0, 13.0, 5.2, 6.8, "brick")
	fill(-50.8, -48.8, 13.0, 13.5, 5.0, 7.0, "coping")
	lamp(-52.6, 3.6, -2.8, 2.0, 0.3)
	lamp(-52.6, 3.6, 2.8, 2.0, 0.3)


# ------------------------------------------------------------------ the gardens

func _hedge_garden() -> void:
	# Along the north edge on the west side: hedges to get lost in.
	for h: Array in [
			[-43.6, -38.6, 28.4, 29.3], [-35.2, -26.0, 28.4, 29.3], [-43.6, -42.7, 29.3, 33.6], [-43.6, -42.7, 36.4, 41.0],
			[-26.9, -26.0, 31.8, 38.0], [-40.2, -32.0, 37.2, 38.1], [-40.4, -39.5, 31.6, 35.2], [-37.0, -29.6, 31.6, 32.5],
			[-34.4, -33.5, 32.5, 35.0], [-30.5, -29.6, 34.4, 38.1]]:
		fill(h[0], h[1], 0, 2.4, h[2], h[3], "hedge")
	fill(-37.8, -36.0, 0, 0.9, 34.0, 35.6, "coping")
	fill(-37.3, -36.5, 0.9, 2.6, 34.4, 35.2, "copper")
	for at: Vector2 in [Vector2(-41.6, 30.4), Vector2(-28.0, 30.6), Vector2(-32.0, 39.6)]:
		box(Vector3(at.x, 0.6, at.y), Vector3(1.3, 1.2, 1.3), "bloom", 20.0)
	# The pergola.
	for x: float in [-21.4, -17.2, -13.0, -8.8, -4.6]:
		for z: float in [30.0, 33.6]:
			fill(x - 0.2, x + 0.2, 0, 2.9, z - 0.2, z + 0.2, "coping")
	overhead = true
	for x: float in [-21.4, -17.2, -13.0, -8.8, -4.6]:
		fill(x - 0.12, x + 0.12, 2.9, 3.15, 29.4, 34.2, "deck")
	for z: float in [30.0, 33.6]:
		fill(-22.0, -4.0, 3.15, 3.35, z - 0.12, z + 0.12, "deck")
	fill(-20.6, -14.2, 3.35, 3.7, 29.6, 32.4, "wisteria")
	fill(-12.0, -5.6, 3.35, 3.75, 31.4, 34.0, "leaf")
	overhead = false
	fill(-19.6, -14.8, 0, 0.9, 35.0, 36.2, "bloom")
	fill(-12.0, -7.4, 0, 0.9, 27.6, 28.6, "bloom")
	fill(-16.2, -14.0, 0, 0.4, 31.4, 32.1, "deck")
	fill(-20.6, -19.6, 0, 1.0, 38.0, 39.6, "pot")
	fill(-10.4, -9.0, 0, 1.2, 37.6, 38.8, "wood")
	tree(-13.6, 0, 38.9, 7.0, 3.2, 15.0)
	# On the grass between it and the palm house.
	tree(-14.0, 0, 20.4, 8.0, 3.8, 20.0, "leaf_light")
	fill(-7.6, -5.0, 0, 1.0, 19.0, 20.2, "hedge")
	fill(-4.0, -3.0, 0, 1.0, 22.6, 24.0, "pot")


func _lily_pool() -> void:
	# Along the south edge on the west side. One can wade through it.
	fill(-40.4, -15.6, 0, 0.06, -28.5, -28.1, "coping")
	fill(-40.4, -15.6, 0, 0.06, -36.9, -36.5, "coping")
	fill(-40.4, -40.0, 0, 0.06, -36.5, -28.5, "coping")
	fill(-16.0, -15.6, 0, 0.06, -36.5, -28.5, "coping")
	for z: float in [-35.4, -33.5, -31.6, -29.7]:
		fill(-30.7, -29.3, -0.4, 0, z - 0.65, z + 0.65, "coping")
	for at: Vector3 in [Vector3(-37.6, -34.6, 1.6), Vector3(-36.0, -31.2, 1.2), Vector3(-33.4, -33.4, 1.4), Vector3(-26.4, -30.4, 1.6), Vector3(-24.4, -34.4, 1.3), Vector3(-20.6, -32.0, 1.7), Vector3(-18.4, -35.0, 1.2)]:
		box(Vector3(at.x, -0.38, at.y), Vector3(at.z, 0.06, at.z), "leaf_light", at.x * 11.0)
	box(Vector3(-36.0, -0.2, -31.2), Vector3(0.4, 0.3, 0.4), "bloom", 20.0)
	box(Vector3(-20.6, -0.2, -32.0), Vector3(0.5, 0.3, 0.5), "bloom", 40.0)
	# Something to stand behind in the water, and round it.
	fill(-26.0, -24.2, -0.4, 1.0, -33.0, -31.6, "coping")
	fill(-25.5, -24.7, 1.0, 2.5, -32.7, -31.9, "copper")
	fill(-35.8, -33.4, 0, 1.0, -39.4, -38.6, "hedge")
	fill(-24.6, -21.4, 0, 1.0, -39.0, -38.0, "hedge")
	fill(-42.0, -41.0, 0, 1.0, -30.4, -29.0, "pot")
	fill(-34.0, -31.6, 0, 1.0, -27.4, -26.6, "hedge")
	fill(-19.4, -17.0, 0, 0.4, -26.8, -26.0, "deck")
	fill(-27.0, -24.6, 0, 0.4, -26.8, -26.0, "deck")
	tree(-42.4, 0, -38.6, 7.6, 4.0, 10.0, "leaf_light")
	tree(-14.2, 0, -24.6, 8.4, 3.8, 35.0)
	fill(-13.6, -12.0, 0, 1.2, -29.2, -27.8, "hedge")
	fill(-10.6, -7.6, 0, 1.0, -20.4, -19.2, "hedge")


func _belvedere() -> void:
	# x -11..-3, z -39.5..-31.5: arches below, a terrace on top.
	for x: float in [-11.0, -4.2]:
		for z: float in [-39.5, -32.7]:
			fill(x, x + 1.2, 0, UPSTAIRS - 0.3, z, z + 1.2, "coping")
	for x: float in [-10.9, -3.9]:
		wall_z(x + 0.4, -38.3, -32.7, 2.6, UPSTAIRS - 0.3, "brick", [], 0.6)
	wall_x(-32.1, -9.8, -4.2, 2.6, UPSTAIRS - 0.3, "brick", [], 0.6)
	wall_x(-38.9, -9.8, -4.2, 0, UPSTAIRS - 0.3, "brick", [[-7.0, 2.4, 2.6]], 0.6)
	fill(-11.2, -2.8, UPSTAIRS - 0.3, UPSTAIRS, -39.7, -31.3, "paving")
	fill(-7.8, -6.2, 0, 1.0, -36.2, -34.8, "coping")
	# Stairs down its east side.
	fill(-2.8, -0.5, UPSTAIRS - 0.3, UPSTAIRS, -39.7, -37.6, "paving")
	flight(Vector3(-1.7, 0, -31.2), Vector3(-1.7, UPSTAIRS, -37.6), 2.1, "paving", "coping")
	rail_z(-11.08, -39.7, -31.3, UPSTAIRS, "coping", [], 1.0, 0.24)
	rail_x(-31.42, -11.2, -2.8, UPSTAIRS, "coping", [], 1.0, 0.24)
	rail_x(-39.58, -11.2, -0.5, UPSTAIRS, "coping", [], 1.0, 0.24)
	rail_z(-2.92, -37.5, -31.3, UPSTAIRS, "coping", [], 1.0, 0.24)
	rail_z(-0.56, -39.7, -37.6, UPSTAIRS, "coping")
	for x: float in [-10.6, -3.8]:
		for z: float in [-39.64, -31.76]:
			fill(x, x + 0.4, UPSTAIRS, UPSTAIRS + 2.8, z, z + 0.4, "iron")
	overhead = true
	fill(-11.4, -2.6, UPSTAIRS + 2.8, UPSTAIRS + 3.1, -39.9, -31.1, "copper")
	fill(-9.8, -4.2, UPSTAIRS + 3.1, UPSTAIRS + 3.8, -38.3, -32.7, "copper")
	fill(-8.0, -6.0, UPSTAIRS + 3.8, UPSTAIRS + 4.5, -36.5, -34.5, "copper")
	overhead = false
	fill(-8.2, -5.8, UPSTAIRS, UPSTAIRS + 0.4, -35.9, -35.1, "deck")


func _base() -> void:
	_potting_house()
	# Tall hedges between it and the garden, with five ways through.
	for run: Vector2 in [Vector2(-41, -37.6), Vector2(-32.4, -22.6), Vector2(-17.4, -8.0), Vector2(8.0, 17.4), Vector2(22.6, 32.4), Vector2(37.6, 41)]:
		fill(-58.9, -57.9, 0, 2.7, run.x, run.y, "hedge")
	for z: float in [-37.4, -32.6, -22.4, -17.6, 17.6, 22.4, 32.6, 37.4]:
		fill(-58.8, -58.0, 0, 3.1, z - 0.4, z + 0.4, "brick")
		fill(-58.9, -57.9, 3.1, 3.4, z - 0.5, z + 0.5, "orange")
	# Cold frames, a potting shed, compost.
	for z: float in [11.0, 14.4]:
		fill(-54.6, -51.0, 0, 0.9, z, z + 1.6, "brick")
		fill(-54.5, -51.1, 0.9, 0.96, z + 0.1, z + 1.5, "iron")
	wall_z(-55.4, -21.0, -11.0, 0, 3.0, "deck", [[-13.0, 2.0, 2.5], [-17.6, 2.4, 2.3, 1.0]], 0.2)
	wall_z(-49.8, -21.0, -11.0, 0, 3.0, "deck", [[-19.0, 2.0, 2.5], [-14.4, 2.4, 2.3, 1.0]], 0.2)
	wall_x(-20.9, -55.3, -49.9, 0, 3.0, "deck", [[-52.6, 2.0, 2.5]], 0.2)
	wall_x(-11.1, -55.3, -49.9, 0, 3.0, "deck", [[-52.6, 2.4, 2.3, 1.0]], 0.2)
	overhead = true
	fill(-55.8, -49.4, 3.0, 3.3, -21.4, -10.6, "green_iron")
	overhead = false
	fill(-53.2, -52.0, 0, 0.9, -17.8, -14.0, "wood")
	lamp(-52.6, 3.0, -16.0, 0.3, 3.0)
	for z: float in [22.0, 25.4]:
		fill(-55.2, -52.6, 0, 1.2, z, z + 2.4, "wood")
		fill(-55.0, -52.8, 1.2, 1.3, z + 0.2, z + 2.2, "soil")
	fill(-54.0, -50.6, 0, 1.0, 33.0, 34.4, "wood")
	fill(-53.6, -51.4, 0, 1.4, -36.6, -34.8, "soil")
	fill(-54.4, -52.6, 0, 1.0, -29.4, -27.4, "pot")
	tree(-51.6, 0, 37.8, 7.6, 3.6, 25.0)
	tree(-51.2, 0, -25.0, 7.0, 3.4, 40.0, "leaf_light")
	crate(-64.6, 0, 21.6, 1.3, 1.3, 10.0)
	fill(-65.6, -64.2, 0, 1.0, -24.0, -21.0, "wood")
	fill(-65.8, -64.4, 0, 1.0, -7.4, -5.2, "pot")
	fill(-62.6, -61.4, 0, 1.6, 7.6, 9.4, "wood")


func _potting_house() -> void:
	# No door is in line with a gap in the hedge or in the wall behind it.
	hall(-78, -66, -41, 41, 4.4,
			[[-27.5, 2.6, 2.6], [-12.8, 2.6, 2.6], [0.0, 2.4, 2.6], [12.8, 2.6, 2.6], [27.5, 2.6, 2.6]],
			[[-34.5, 2.8, 2.6], [-20.0, 2.8, 2.6], [6.4, 2.8, 2.6], [20.0, 2.8, 2.6], [34.5, 2.8, 2.6]],
			{wall = "brick", inner = "limewash", floor = "tiles", roof = "deck", trim = "orange"}, [STAIRS_BASE])
	wall_x(-12.0, -78, -69.35, 0, 4.4, "limewash", [[-73.2, 2.4, 2.6]], 0.3, "orange")
	wall_x(12.0, -78, -69.35, 0, 4.4, "limewash", [[-75.6, 2.4, 2.6]], 0.3, "orange")
	# Piers along the front, and a coping.
	for z: float in [-41.0, -34.0, -20.0, -6.4, 6.4, 20.0, 34.0, 41.0]:
		fill(-66.0, -65.75, 0, 4.4, z - 0.35, z + 0.35, "coping")
	# Tools and barrows.
	shelves(-78, -77.4, 0, -36.4, -30.0, 2.0, "wood", "deck")
	fill(-71.6, -70.2, 0, 1.0, -31.0, -28.6, "wood")
	fill(-75.0, -73.6, 0, 0.7, -35.4, -33.4, "steel")
	fill(-78, -76.8, 0, 1.2, -24.0, -17.4, "soil")
	fill(-74.6, -73.4, 0, 0.9, -22.0, -17.6, "deck")
	for z: float in [-21.4, -20.2, -18.6]:
		box(Vector3(-74.0, 1.1, z), Vector3(0.4, 0.4, 0.4), "pot", z * 9.0)
	# The seed store, over the way down.
	shelves(-78, -77.5, 0, -7.4, -5.0, 2.2, "deck", "bark", 0.6)
	shelves(-78, -77.5, 0, 3.4, 8.6, 2.2, "deck", "bark", 0.6)
	fill(-75.0, -73.8, 0, 0.9, 3.4, 8.0, "wood")
	# Seedlings.
	for z: float in [18.4, 32.0]:
		fill(-78, -76.8, 0, 0.9, z, z + 5.0, "deck")
		fill(-77.9, -76.9, 0.9, 0.98, z + 0.1, z + 4.9, "soil")
		for k in 5:
			box(Vector3(-77.4, 1.12, z + 0.5 + k), Vector3(0.45, 0.3, 0.45), "leaf_light" if k % 2 == 0 else "leaf", k * 25.0)
	fill(-74.8, -73.6, 0, 0.9, 18.6, 22.4, "deck")
	for z: float in [19.2, 20.4, 21.8]:
		box(Vector3(-74.2, 1.1, z), Vector3(0.4, 0.4, 0.4), "pot", z * 9.0)
	fill(-74.8, -73.4, 0, 1.0, 33.4, 35.8, "wood")
	# Something in the way of a long look down the lobby.
	fill(-69.0, -67.8, 0, 2.2, -31.6, -30.2, "deck")
	fill(-67.6, -66.45, 0, 2.0, -18.0, -16.4, "wood")
	fill(-69.0, -67.8, 0, 1.2, -8.0, -5.8, "pot")
	fill(-69.0, -67.8, 0, 2.2, 2.6, 4.0, "deck")
	fill(-67.6, -66.45, 0, 2.0, 16.2, 17.8, "wood")
	fill(-69.0, -67.8, 0, 2.2, 30.0, 31.4, "deck")


func _boundary() -> void:
	fill(-66, 66, -0.4, 3.6, 41, 41.5, "brick")
	fill(-66, 66, 3.6, 3.85, 40.9, 41.6, "coping")
	clip(-66, 66, 3.85, 40, 41, 41.5)
	# The rest of the garden.
	overhead = true
	for t: Array in [[-58, 47, 12, 7.0], [-49, 50, 15, 8.0], [-39, 46.6, 11, 6.4], [-28, 49, 16, 8.4], [-16, 47, 12, 6.6], [-5, 50, 14, 8.0], [7, 47, 11, 6.4],
			[18, 50, 16, 8.6], [29, 47, 12, 7.0], [41, 49, 14, 7.6], [53, 47, 12, 6.8], [64, 50, 15, 8.0],
			[-84, -34, 13, 7.4], [-87, -22, 16, 8.4], [-84, -10, 11, 6.6], [-88, 2, 15, 8.0], [-84, 14, 12, 7.0], [-87, 26, 14, 7.8], [-84, 37, 12, 6.8]]:
		tree(t[0], -0.4, t[1], t[2], t[3], fposmod(t[0] * 17.0 + t[1] * 5.0, 90.0), ["leaf", "leaf_light", "leaf_dark"][posmod(int(t[0]), 3)])
	twin = ALONE
	slab(-102, 102, -62, 62, -0.4, "grass", 0.3, [[-77, 77, -40, 40]])
	twin = TURNED
	overhead = false


# ------------------------------------------------------------------ light

## Late in a warm afternoon after rain, with the shadows of the ribs across
## everything. At night the houses are lit from inside.
func build_environment() -> void:
	var l := DayLight.new()
	l.own_hour = 16.6
	l.sun_angles = Vector3(-36.0, -58.0, 0.0)
	l.sun_color = Color(1.0, 0.88, 0.66)
	l.sun_energy = 0.62
	l.sky_top = Color(0.27, 0.5, 0.66)
	l.sky_horizon = Color(0.86, 0.85, 0.72)
	l.ground_bottom = Color(0.3, 0.36, 0.22)
	l.ambient_color = Color(0.8, 0.86, 0.76)
	l.ambient_energy = 0.55
	l.ambient_sky = 0.3
	l.fog_color = Color(0.82, 0.84, 0.7)
	l.fog_density = 0.0022
	l.shadow_distance = 110.0
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 0.9
	l.night_ambient = 0.72
	add_light(l)
	var white := Color(1.0, 0.92, 0.74)
	for side: float in [-1.0, 1.0]:
		l.add_lamp(Vector3(-10 * side, 7.6, 9 * side), 17.0, 0.0, 1.7, white, Vector3(0.35, 0.35, 0.35))
		l.add_lamp(Vector3(-10 * side, 3.4, -8 * side), 13.0, 0.0, 1.4, white)
		l.add_lamp(Vector3(-34 * side, 4.4, 15 * side), 16.0, 0.0, 1.6, white, Vector3(0.4, 0.4, 0.4))
		l.add_lamp(Vector3(-34 * side, 3.6, -15 * side), 16.0, 0.0, 1.6, white, Vector3(0.4, 0.4, 0.4))
		l.add_lamp(Vector3(-34 * side, -1.0, 0), 13.0, 0.9, 1.1, white)
		l.add_lamp(Vector3(-16 * side, -1.0, 0), 13.0, 0.9, 1.1, white)
		l.add_lamp(Vector3(-52.6 * side, 3.2, 0), 13.0, 0.4, 1.4, white)
		l.add_lamp(Vector3(-60.0 * side, -1.0, -3.05 * side), 13.0, 0.9, 1.1, white)
		for z: float in [-31.0, -17.0, 0.0, 17.0, 31.0]:
			l.add_lamp(Vector3(-73.4 * side, 3.6, z * side), 15.0, 0.5, 1.6, white)
			l.add_lamp(Vector3(-67.4 * side, 3.6, z * side), 11.0, 0.35, 1.3, white)
		l.add_lamp(Vector3(-13 * side, 2.8, 31.8 * side), 15.0, 0.0, 1.4, white, Vector3(0.3, 0.3, 0.3))
		l.add_lamp(Vector3(-7 * side, 3.2, -35.4 * side), 14.0, 0.0, 1.4, white, Vector3(0.3, 0.3, 0.3))
	l.add_lamp(Vector3(0, -1.0, 4.0), 12.0, 0.8, 1.1, white)
