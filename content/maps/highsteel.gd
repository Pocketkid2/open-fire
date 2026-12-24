extends KitMap
## Highsteel: a tower going up in the middle of a building site.
##
## 124 x 84 m on the ground and 20 m from the bottom to the top, the same after
## half a turn. Orange comes out of the site hall in the west, Blue out of the one
## in the east: by five doors to a roofed walk behind the fence, over a covered
## bridge to the offices, or down a tunnel to the pit. The tower is a bare frame,
## 28 x 24 m, with seven levels to fight on:
##
##   16 m   the top deck, where both crane jibs arrive
##   12 m   half a floor: two of its corners are not there yet
##    8 m   the same with the other two corners, so the two make tall rooms
##    4 m   the first floor to be fitted out: glass along both long sides
##    0 m   the ground floor, reached over a gangway across the pit
##   -4 m   the basement, open to an excavation pit on each side
##
## Up and down: a stairwell in the west and in the east of the tower, a scaffold
## with a ladder along each long side, and two ladders up each crane, from whose
## top the jib leads straight on to the top deck. The two lift shafts in the core
## are the quick way down: there is no lift.

const BASEMENT := -4.0
const FLOORS := [4.0, 8.0, 12.0, 16.0]
const TOP := 16.0
## Half the length and half the depth of the tower.
const HX := 14.0
const HZ := 12.0
## The stairwell: the two lanes of the west one, and where it starts and ends.
const LANE := -12.4
const LANES := 2.15
const RUN := 3.0
## Where the west crane stands.
const MAST := Vector3(-9, 0, 32)
## The hole in the floor of the west hall for the stairs to the tunnel.
const SHAFT_WAY := [-59.8, -53.6, -5.5, -3.1]


func build() -> void:
	display_name = "Highsteel"
	palette.merge({
		"dirt": Color(0.46, 0.37, 0.26),
		"mud": Color(0.34, 0.27, 0.19),
		"street": Color(0.27, 0.275, 0.29),
		"slab": Color(0.55, 0.54, 0.5),
		"column": Color(0.62, 0.6, 0.55),
		"pile": Color(0.42, 0.27, 0.19),
		"steel": Color(0.5, 0.23, 0.14),
		"scaffold": Color(0.55, 0.57, 0.58),
		"plank": Color(0.62, 0.47, 0.27),
		"crane": Color(0.9, 0.66, 0.08),
		"rail": Color(0.85, 0.42, 0.08),
		"net": Color(0.16, 0.4, 0.27),
		"block": Color(0.6, 0.59, 0.55),
		"board": Color(0.68, 0.64, 0.55),
		"white": Color(0.7, 0.7, 0.67),
		"tyre": Color(0.09, 0.09, 0.1),
		"tower": Color(0.4, 0.45, 0.5),
		"brick": Color(0.47, 0.28, 0.21),
		"glassy": Color(0.17, 0.24, 0.31),
		"orange": Color(0.88, 0.38, 0.1),
		"blue": Color(0.12, 0.4, 0.72),
		"lamp": Color(1.0, 0.95, 0.82),
	})
	unlit = ["lamp"]
	twin_colors = {"orange": "blue"}

	_ground()
	_pit()
	_basement()
	_frame()
	_core()
	_stairwells()
	_ground_floor()
	_first_floor()
	_open_floors()
	_top_deck()
	_scaffold()
	_crane()
	_yard()
	_works()
	_cabins()
	_base()
	_surroundings()

	# [x, z] and which gap in the wall it faces.
	for p: Array in [[-57.0, -38.0, -31.4], [-60.0, -35.0, -31.4], [-57.0, -27.0, -31.4], [-60.0, -24.5, -31.4], [-57.4, -20.6, -31.4],
			[-60.0, -15.0, -13.0], [-60.0, -10.0, -13.0], [-57.0, -8.0, -13.0], [-57.0, -0.8, 7.6], [-60.0, 3.5, 7.6], [-57.6, 14.0, 7.6], [-60.0, 17.5, 7.6],
			[-60.0, 24.8, 32.4], [-55.6, 26.4, 32.4], [-60.0, 36.5, 32.4], [-56.0, 40.4, 32.4]]:
		spawn_to(p[0], p[1], -53.2, p[2])
	lookout(-43.4, 1.7, -9.0, -100.0)

	hotspot(Vector3(-6, TOP, -6)) # top deck
	hotspot(Vector3(-9, TOP, 20)) # out on the jib
	hotspot(Vector3(-2, 12, 9)) # upper half floor
	hotspot(Vector3(-2, 8, -9)) # lower half floor
	hotspot(Vector3(-6, 4, 7)) # first floor
	hotspot(Vector3(-7, 0, 8)) # ground floor
	hotspot(Vector3(-6, BASEMENT, -6))
	hotspot(Vector3(-21, BASEMENT, -5)) # the pit
	hotspot(Vector3(-24, 0, 22)) # the yard

	point_spot(Vector3(-34, 0, 4)) # before the pit
	point_spot(Vector3(-28, 0, 28)) # the yard
	point_spot(Vector3(-24, 0, -20)) # the other side of it
	point_spot(Vector3(-20, BASEMENT, -6)) # the pit
	point_spot(Vector3(-14, 0, 32)) # by the crane
	point_spot(Vector3(-16, 0, -28))
	point_spot(Vector3(-2, 0, 24)) # along the tower
	point_spot(Vector3(0, 0, 8)) # its ground floor
	point_spot(Vector3(0, 4, 8)) # first floor
	point_spot(Vector3(-4, 12, 6)) # upper half floor
	point_spot(Vector3(-8, TOP, 2)) # top deck
	point_spot(Vector3(0, BASEMENT, 6))
	hill_spot(Vector3(0, 0, 4))
	hill_spot(Vector3(0, BASEMENT, 4))
	hill_spot(Vector3(0, 4, 4))
	hill_spot(Vector3(0, TOP, 4))


# ------------------------------------------------------------------ the ground

func _ground() -> void:
	# The pits: a ramp down from the base and a deep part against the tower.
	var ramp_w := [-40.0, -28.0, -12.0, -7.0]
	var deep_w := [-28.0, -14.0, -12.0, 4.0]
	var ramp_e := [28.0, 40.0, 7.0, 12.0]
	var deep_e := [14.0, 28.0, -4.0, 12.0]
	var under := [-HX, HX, -HZ, HZ]
	twin = ALONE
	slab(-50, 50, -42, 42, 0.0, "dirt", 0.4, [ramp_w, deep_w, ramp_e, deep_e, under])
	# The road outside, to be seen from up there.
	slab(-72, 72, -62, 62, -0.1, "street", 0.3, [[-62, 62, -42, 42]])
	twin = TURNED
	# Tracks the lorries have left.
	fill(-41, -15, 0, 0.03, 9.0, 13.0, "mud")
	fill(-41, -15, 0, 0.03, -18.4, -14.6, "mud")


func _pit() -> void:
	fill(-28, -14, BASEMENT - 0.4, BASEMENT, -12, 4, "mud")
	incline(Vector3(-28, BASEMENT, -9.56), Vector3(-40, 0, -9.56), 4.88, "dirt", "pile", [1])
	# Sheet piles hold the sides back.
	fill(-40, -14, BASEMENT - 0.4, -0.4, -12.4, -12, "pile")
	wall_z(-28.2, -7, 4.4, BASEMENT - 0.4, -0.4, "pile", [[-4.3, 2.4, 3.2]], 0.4)
	fill(-40, -28.4, BASEMENT - 0.4, -0.4, -7, -6.6, "pile")
	fill(-28, -14, BASEMENT - 0.4, -0.4, 4, 4.4, "pile")
	fill(-40.4, -40, BASEMENT - 0.4, -0.4, -12.4, -6.6, "pile")
	for x: float in [-25.0, -21.0, -17.0]:
		fill(x - 0.2, x + 0.2, BASEMENT, -0.4, -12, -11.8, "steel")
	# A ladder out of it on the west side, and the gangway over it.
	ladder(Vector3(-27.86, BASEMENT, 2.2), 0, Vector3.RIGHT, "scaffold", 0.14)
	fill(-28.1, -13.9, -0.25, 0.0, -2.4, 0, "plank")
	rail_x(0.06, -28, -14, 0, "rail")
	rail_x(-2.46, -28, -14, 0, "rail")
	fill(-21.3, -20.9, BASEMENT, -0.25, -1.4, -1.0, "steel")
	# Rails round the edge.
	rail_x(-12.1, -40, -14, 0, "rail")
	rail_x(-6.9, -40, -28, 0, "rail")
	rail_z(-28.1, -6.9, 4.1, 0, "rail", [[-1.2, 2.4], [2.2, 1.0]])
	rail_x(4.1, -28, -14.4, 0, "rail")
	# Work going on down there.
	fill(-25.6, -23.2, BASEMENT, BASEMENT + 1.2, -5.4, -3.8, "block")
	fill(-19.6, -18.4, BASEMENT, BASEMENT + 2.0, -10.4, -7.4, "board")
	fill(-18.6, -16.2, BASEMENT, BASEMENT + 1.0, -2.0, -0.8, "steel")
	crate(-26.6, BASEMENT, 0.6, 1.2, 1.2, 12.0)
	crate(-16.4, BASEMENT, 1.8, 1.1, 1.1)


func _basement() -> void:
	twin = ALONE
	fill(-HX, HX, BASEMENT - 0.4, BASEMENT, -HZ, HZ, "slab")
	twin = TURNED
	# Its outer walls, open to the pit.
	fill(-HX, HX, BASEMENT, -0.4, 11.7, 12, "slab")
	# The second way in comes out under the high end of the stairs.
	wall_z(-13.85, -11.7, 11.7, BASEMENT, -0.4, "slab", [[-9.2, 3.4, 3.0], [2.0, 2.6, 3.0]])
	# Half-built walls and what is stored between them.
	fill(-8.0, -7.7, BASEMENT, -0.4, 3.0, 11.7, "block")
	fill(-7.6, -7.3, BASEMENT, BASEMENT + 2.4, -8.6, -4.6, "block")
	fill(-3.4, -3.1, BASEMENT, -0.4, -11.7, -6.6, "block")
	fill(-12.4, -10.0, BASEMENT, BASEMENT + 1.8, 7.4, 9.0, "teal")
	fill(-1.6, 1.0, BASEMENT, BASEMENT + 1.1, 7.6, 9.2, "board")
	crate(-10.8, BASEMENT, -7.0, 1.2, 1.2)
	crate(-5.6, BASEMENT, 9.6, 1.4, 1.4, 20.0)
	for at: Vector2 in [Vector2(-10.6, -9.6), Vector2(-5.6, 5.0), Vector2(-10.8, 5.6)]:
		lamp(at.x, -0.4, at.y, 0.3, 1.8)


# ------------------------------------------------------------------ the tower

## The holes the west stairwell needs in the floor at `level`.
func _well(level: float) -> Array:
	var odd := int(roundf((level - BASEMENT) / 4.0)) % 2 == 0
	var x := LANE + (LANES if odd else 0.0)
	return [x - 1.0, x + 1.0, -RUN, RUN]


func _both(hole: Array) -> Array:
	return [hole, [-hole[1], -hole[0], -hole[3], -hole[2]]]


const SHAFT := [-3.3, -0.3, -2.4, 2.4]


func _frame() -> void:
	var corner_8 := [-HX, -4.5, 6.0, HZ]
	var corner_12 := [-HX, -4.5, -HZ, -6.0]
	twin = ALONE
	slab(-HX, HX, -HZ, HZ, 0.0, "slab", 0.4, _both(_well(0)) + _both(SHAFT))
	slab(-HX, HX, -HZ, HZ, 4.0, "slab", 0.35, _both(_well(4)) + _both(SHAFT))
	slab(-HX, HX, -HZ, HZ, 8.0, "slab", 0.35, _both(_well(8)) + _both(SHAFT) + _both(corner_8))
	slab(-HX, HX, -HZ, HZ, 12.0, "slab", 0.35, _both(_well(12)) + _both(SHAFT) + _both(corner_12))
	slab(-HX, HX, -HZ, HZ, TOP, "slab", 0.35, _both(_well(16)) + _both(SHAFT))
	twin = TURNED
	for x: float in [-13.6, -4.5]:
		for z: float in [-11.6, -4.0, 4.0, 11.6]:
			fill(x - 0.35, x + 0.35, BASEMENT, TOP - 0.35, z - 0.35, z + 0.35, "column")
	# Beams across the corners that have no floor yet.
	for z: float in [9.0, 11.6]:
		fill(-13.25, -4.85, 7.6, 8.0, z - 0.15, z + 0.15, "steel")
		fill(-13.25, -4.85, 11.6, 12.0, -z - 0.15, -z + 0.15, "steel")
	fill(-13.75, -13.45, 7.6, 8.0, 6.0, 11.3, "steel")
	fill(-13.75, -13.45, 11.6, 12.0, -11.3, -6.0, "steel")
	# Steel waiting for the next floor.
	for x: float in [-13.6, -4.5]:
		for z: float in [-11.6, 11.6]:
			fill(x - 0.12, x + 0.12, TOP, TOP + 2.6, z - 0.12, z + 0.12, "steel")


func _core() -> void:
	# Two lift shafts back to back, x -3.6..3.6. The west one has its doorways on
	# the north side and the east one on the south side. They go down to the
	# basement, where there is sand to land on and a way out.
	var doors := []
	for level: float in [BASEMENT, 0.0] + FLOORS:
		var high: float = 4.0 if level < TOP else 2.8
		var under: float = 0.0 if level == TOP else (0.4 if level < 0.0 else 0.35)
		wall_x(2.6, -3.6, 0.0, level, level + high - under, "block", [[-1.8, 1.6, 2.4]], 0.4)
		wall_x(-2.6, -3.6, 0.0, level, level + high - under, "block", [], 0.4)
		wall_z(-3.45, -2.4, 2.4, level, level + high - under, "block", [], 0.3)
		doors.append(level)
	twin = ALONE
	fill(-0.3, 0.3, BASEMENT, TOP + 2.8, -2.4, 2.4, "block")
	overhead = true
	fill(-3.8, 3.8, TOP + 2.8, TOP + 3.1, -2.8, 2.8, "slab")
	overhead = false
	twin = TURNED
	fill(-3.3, -0.3, BASEMENT, BASEMENT + 0.3, -2.4, 2.4, "plank")
	# The number of each floor, in dots, by the doorway.
	for i in FLOORS.size():
		for dot in i + 1:
			fill(-3.3 + dot * 0.22, -3.14 + dot * 0.22, FLOORS[i] + 1.6, FLOORS[i] + 1.76, 2.8, 2.83, "orange")


func _stairwells() -> void:
	var levels := [BASEMENT, 0.0, 4.0, 8.0, 12.0, TOP]
	stairwell(Vector3(LANE, 0, -RUN), levels, RUN * 2.0, 1.9, LANES, 1, "scaffold", "rail")
	for i in range(1, levels.size()):
		guard(_well(levels[i]), levels[i], "rail", ["z1", "x0"] if i % 2 == 1 else ["z0", "x0"])


func _ground_floor() -> void:
	# Open all round, with half a wall here and there.
	fill(-13.9, -13.6, 0, 1.2, 5.0, 11.2, "block")
	fill(-9.6, -5.4, 0, 2.4, 11.4, 11.7, "block")
	fill(0.5, 5.0, 0, 1.2, 11.4, 11.7, "block")
	fill(-8.2, -7.9, 0, 3.6, -9.6, -5.4, "block")
	fill(-11.4, -9.0, 0, 1.2, 7.0, 8.2, "block")
	fill(-3.2, -0.8, 0, 1.4, -7.6, -6.4, "board")
	fill(1.8, 3.0, 0, 1.0, 6.4, 8.8, "plank")
	crate(-12.0, 0, -9.0, 1.2, 1.2, 8.0)
	crate(-6.0, 0, 8.4, 1.0, 1.0, 30.0)
	for at: Vector2 in [Vector2(-7.0, 7.0), Vector2(-7.0, -2.0)]:
		lamp(at.x, 3.65, at.y, 0.3, 2.0)


func _first_floor() -> void:
	# Glass along the long sides, plasterboard rooms inside.
	wall_x(11.85, -HX, HX, 4.0, 7.65, "board", [[-11.2, 3.4, 2.7, 0.9], [-7.0, 3.4, 2.7, 0.9], [-1.6, 4.0, 2.7, 0.9],
			[3.0, 1.8, 2.5], [6.8, 3.0, 2.7, 0.9], [11.0, 1.8, 2.5]], 0.3, "white")
	rail_z(-13.94, -11.7, 11.7, 4.0, "rail")
	wall_z(-7.0, 4.6, 11.7, 4.0, 7.65, "board", [[7.6, 1.8, 2.5]], 0.2)
	wall_x(4.6, -9.4, -4.8, 4.0, 7.65, "board", [[-8.2, 1.8, 2.5]], 0.2)
	wall_z(1.4, 4.6, 11.7, 4.0, 7.65, "board", [[9.6, 1.8, 2.5]], 0.2)
	wall_x(-5.0, -8.4, -1.0, 4.0, 7.65, "board", [[-3.0, 1.8, 2.5]], 0.2)
	fill(-12.6, -10.2, 4.0, 5.0, 8.6, 9.8, "plank")
	fill(-4.6, -2.2, 4.0, 5.0, 7.4, 8.6, "white")
	fill(6.6, 9.2, 4.0, 5.1, 7.6, 8.8, "board")
	fill(-6.6, -5.4, 4.0, 5.8, -10.2, -7.8, "board")
	crate(-10.8, 4.0, -9.4, 1.2, 1.2)
	for at: Vector2 in [Vector2(-10.4, 8.0), Vector2(-3.0, 8.4), Vector2(-7.0, -8.6), Vector2(6.4, 8.4)]:
		lamp(at.x, 7.65, at.y, 1.8, 0.3)


func _open_floors() -> void:
	# 8 m: without its north-west and south-east corners. 12 m: without the
	# other two. Rails follow the edge, with a gap to drop through.
	rail_z(-13.94, -HZ, 6.0, 8.0, "rail")
	rail_x(5.94, -HX, -4.5, 8.0, "rail", [[-7.2, 1.8]])
	rail_z(-4.44, 6.0, HZ, 8.0, "rail")
	rail_x(11.94, -4.5, HX, 8.0, "rail", [[3.0, 1.8], [11.0, 1.8]])
	rail_z(-13.94, -6.0, HZ, 12.0, "rail")
	rail_x(-5.94, -HX, -4.5, 12.0, "rail", [[-7.2, 1.8]])
	rail_z(-4.44, -HZ, -6.0, 12.0, "rail")
	rail_x(11.94, -HX, 4.5, 12.0, "rail", [[3.0, 1.8]])
	# Cover: stacks of formwork, a mixer, sheets of board.
	fill(-8.6, -6.0, 8.0, 9.2, -9.6, -8.4, "board")
	fill(-12.6, -11.4, 8.0, 10.0, -8.4, -5.4, "plank")
	fill(-1.8, 0.6, 8.0, 9.0, 8.0, 9.2, "block")
	fill(-1.4, -0.2, 8.0, 10.2, -6.8, -4.4, "board")
	fill(5.6, 6.8, 8.0, 9.2, 4.8, 7.4, "steel")
	fill(-8.8, -6.4, 12.0, 13.2, 7.4, 8.8, "block")
	fill(-12.8, -11.4, 12.0, 14.0, 6.2, 9.4, "board")
	fill(-1.0, 1.4, 12.0, 13.0, 6.0, 7.4, "plank")
	fill(-3.0, -1.8, 12.0, 14.2, -9.6, -6.8, "net")
	fill(5.4, 7.8, 12.0, 13.1, 2.2, 3.4, "block")
	for level: float in [11.65, 15.65]:
		lamp(-6.6, level, 0.0, 0.3, 2.4)
		lamp(-1.0, level, 8.0 if level > 12.0 else -8.0, 2.4, 0.3)


func _top_deck() -> void:
	# The jib comes in at x -9.
	rail_x(11.94, -HX, HX, TOP, "rail", [[-9.0, 2.7], [3.0, 1.8]])
	rail_z(-13.94, -HZ, HZ, TOP, "rail")
	# Concrete walls of the next floor, in their forms.
	fill(-8.4, -4.2, TOP, TOP + 2.4, 5.4, 5.8, "plank")
	fill(-8.0, -7.6, TOP, TOP + 1.2, -9.4, -5.6, "plank")
	fill(-1.2, 1.4, TOP, TOP + 1.1, 7.2, 8.6, "steel")
	fill(-12.4, -10.6, TOP, TOP + 1.3, -8.8, -7.0, "board")
	fill(4.4, 8.0, TOP, TOP + 1.2, 6.6, 7.8, "block")
	crate(-10.0, TOP, 7.6, 1.2, 1.2, 15.0)


func _scaffold() -> void:
	# Along the eastern half of the north side, a board to every floor, with
	# a ladder from the ground to the first of them and netting outside.
	for level: float in FLOORS:
		fill(0, HX, level - 0.15, level, 12, 14.2, "plank")
		rail_x(14.14, 0, HX, level, "scaffold", [], 1.0, 0.08)
		rail_z(0.04, 12, 14.2, level, "scaffold", [], 1.0, 0.08)
		rail_z(HX - 0.04, 12, 14.2, level, "scaffold", [[13.1, 1.0]] if level == 4.0 else [], 1.0, 0.08)
	for x: float in [0.1, 4.7, 9.3, 13.9]:
		fill(x - 0.07, x + 0.07, 0, TOP + 1.0, 14.2, 14.34, "scaffold")
	ladder(Vector3(14.08, 0, 13.1), 4.0, Vector3.RIGHT, "scaffold")
	overhead = true
	fill(4.8, 9.2, 5.6, 7.6, 14.34, 14.4, "net")
	fill(9.4, 13.8, 9.4, 11.6, 14.34, 14.4, "net")
	fill(0.2, 4.6, 9.4, 11.6, 14.34, 14.4, "net")
	fill(4.8, 9.2, 13.4, 15.6, 14.34, 14.4, "net")
	overhead = false


func _crane() -> void:
	var x := MAST.x
	var z := MAST.z
	fill(x - 2.4, x + 2.4, 0, 0.4, z - 2.4, z + 2.4, "slab")
	# The mast: four legs with rungs and braces between them.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			fill(x + sx * 1.1 - 0.13, x + sx * 1.1 + 0.13, 0.4, 24, z + sz * 1.1 - 0.13, z + sz * 1.1 + 0.13, "crane")
	overhead = true
	for i in 6:
		var y := 0.6 + i * 4.0
		var zig := 1.0 if i % 2 == 0 else -1.0
		for side: float in [-1.1, 1.1]:
			fill(x - 1.0, x + 1.0, y + 3.7, y + 3.9, z + side - 0.08, z + side + 0.08, "crane")
			fill(x + side - 0.08, x + side + 0.08, y + 3.7, y + 3.9, z - 1.0, z + 1.0, "crane")
			strut(Vector3(x - zig, y, z + side), Vector3(x + zig, y + 3.7, z + side), 0.14, "crane")
			strut(Vector3(x + side, y, z - zig), Vector3(x + side, y + 3.7, z + zig), 0.14, "crane")
	# The cab, the arm above the walkway with its ties, and the counterweight.
	fill(x + 1.3, x + 3.1, 17.6, 19.8, z - 3.0, z - 1.2, "white")
	fill(x + 1.34, x + 3.14, 18.5, 19.4, z - 3.04, z - 1.16, "glassy")
	fill(x - 0.15, x + 0.15, 20.0, 20.3, 6.0, z + 8.0, "crane")
	for i in 6:
		var from := 13.4 + i * 3.0
		for side: float in [-1.5, 1.5]:
			if i == 5 and side < 0.0:
				continue # where the ladder comes up
			strut(Vector3(x + side, 17.0, from), Vector3(x, 20.0, from + 1.5), 0.1, "crane")
			strut(Vector3(x + side, 17.0, from + 3.0), Vector3(x, 20.0, from + 1.5), 0.1, "crane")
	strut(Vector3(x, 20.2, 12.0), Vector3(x, 25.6, z), 0.12, "scaffold")
	strut(Vector3(x, 20.2, z + 7.4), Vector3(x, 25.6, z), 0.12, "scaffold")
	fill(x - 0.3, x + 0.3, 24, 25.8, z - 0.3, z + 0.3, "crane")
	fill(x - 1.2, x + 1.2, 18.0, 20.0, z + 5.4, z + 7.8, "slab")
	# A bundle of girders on the hook.
	fill(x - 0.05, x + 0.05, 9.0, 20.0, 20.95, 21.05, "tyre")
	fill(x - 2.6, x + 2.6, 8.0, 8.9, 20.4, 21.6, "steel")
	overhead = false
	# The walkway along the jib, with a few things to hide behind.
	fill(x - 1.5, x + 1.5, TOP - 0.2, TOP, 12, z - 1.4, "scaffold")
	rail_z(x + 1.44, 12, z - 1.4, TOP, "crane")
	rail_z(x - 1.44, 12, z - 1.4, TOP, "crane", [[z - 2.6, 1.0]])
	rail_x(z - 1.46, x - 1.5, x + 1.5, TOP, "crane")
	fill(x - 1.38, x - 0.4, TOP, TOP + 1.3, 17.0, 17.8, "crane")
	fill(x + 0.4, x + 1.38, TOP, TOP + 1.3, 23.0, 23.8, "crane")
	# Two ladders on the west side, with a platform halfway tied to the mast.
	const REST := 8.0
	fill(x - 4.6, x - 1.5, REST - 0.2, REST, z - 4.1, z - 1.1, "scaffold")
	rail_x(z - 4.04, x - 4.6, x - 1.5, REST, "rail")
	rail_x(z - 1.16, x - 4.6, x - 1.5, REST, "rail")
	rail_z(x - 1.56, z - 4.1, z - 1.1, REST, "rail")
	rail_z(x - 4.54, z - 4.1, z - 1.1, REST, "rail", [[z - 2.6, 1.0]])
	for pz: float in [z - 3.98, z - 1.22]:
		fill(x - 4.56, x - 4.4, 0, REST - 0.2, pz - 0.08, pz + 0.08, "scaffold")
		fill(x - 1.72, x - 1.56, 0, TOP - 0.2, pz - 0.08, pz + 0.08, "scaffold")
	ladder(Vector3(x - 4.68, 0, z - 2.6), REST, Vector3.LEFT, "scaffold")
	ladder(Vector3(x - 1.7, REST, z - 2.6), TOP, Vector3.LEFT, "scaffold")


# ------------------------------------------------------------------ the site

func _yard() -> void:
	# North of the pit: deliveries, and the foot of the crane.
	lorry(-31.0, 0, 17.0, 100.0, "teal")
	fill(-22.0, -16.0, 0, 1.2, 17.4, 19.0, "steel")
	fill(-21.6, -16.4, 1.2, 2.0, 17.6, 18.8, "steel")
	fill(-26.4, -24.0, 0, 1.6, 8.0, 9.2, "block")
	fill(-26.2, -24.2, 1.6, 2.4, 8.1, 9.1, "block")
	fill(-20.4, -18.0, 0, 1.4, 7.0, 8.2, "block")
	fill(-22.8, -21.6, 0, 1.2, 23.6, 26.4, "plank")
	fill(-28.6, -25.6, 0, 2.4, 25.2, 26.4, "board")
	fill(-37.4, -36.2, 0, 1.2, 9.6, 12.0, "block")
	container(-22.8, 0, 34.0, 90.0, "rust", true)
	container(-31.0, 0, 35.6, 0.0, "navy")
	container(-33.6, 0, 35.6, 0.0, "mustard")
	container(-32.3, 2.6, 35.6, 4.0, "teal")
	crate(-28.9, 0, 33.4, 1.3, 1.3)
	fill(-36.8, -35.6, 0, 1.1, 24.0, 28.6, "steel")
	crate(-4.0, 0, 26.0, 1.2, 1.2, 10.0)
	fill(-3.4, -1.0, 0, 1.4, 35.0, 37.0, "block")
	fill(0.6, 1.8, 0, 2.2, 30.4, 34.0, "board")
	fill(-6.4, -4.0, 0, 1.0, 17.6, 18.8, "plank")
	van(-13.4, 0, 20.6, 35.0, "white")


func _works() -> void:
	# South of the pit: concrete.
	column(-25.0, -31.0, 1.4, 11.0, 3.2, "scaffold")
	for dx: float in [-1.3, 1.3]:
		for dz: float in [-1.3, 1.3]:
			fill(-25.0 + dx - 0.15, -25.0 + dx + 0.15, 0, 1.4, -31.0 + dz - 0.15, -31.0 + dz + 0.15, "tyre")
	fill(-26.6, -23.4, 0, 1.2, -28.0, -26.8, "slab")
	prop(Vector3(-31.6, 0, -23.0), 75.0, [
		[Vector3(0, 0.45, 0), Vector3(2.4, 0.9, 7.6), "tyre"],
		[Vector3(0, 1.7, 3.0), Vector3(2.4, 1.8, 1.8), "crane"],
		[Vector3(0, 2.1, -1.0), Vector3(2.2, 2.2, 3.8), "white"],
		[Vector3(0, 2.6, -3.2), Vector3(1.4, 1.4, 1.0), "white"],
	])
	# Forms for walls, set up in a row: a maze to fight through.
	for p: Array in [[-19.0, -22.4, 0.0, 4.4], [-16.2, -26.0, 90.0, 4.4], [-18.6, -30.4, 0.0, 3.6], [-14.0, -32.0, 90.0, 4.0], [-20.6, -35.6, 90.0, 4.0], [-11.4, -21.0, 90.0, 4.0]]:
		prop(Vector3(p[0], 0, p[1]), p[2], [
			[Vector3(0, 1.3, 0), Vector3(0.25, 2.6, p[3]), "plank"],
			[Vector3(-0.45, 0.45, 0), Vector3(0.65, 0.9, 0.2), "steel"],
		])
	# An excavator at the edge of the pit.
	prop(Vector3(-34.6, 0, -15.4), -70.0, [
		[Vector3(-1.0, 0.45, 0), Vector3(0.7, 0.9, 3.6), "tyre"],
		[Vector3(1.0, 0.45, 0), Vector3(0.7, 0.9, 3.6), "tyre"],
		[Vector3(0, 1.6, -0.3), Vector3(2.4, 1.4, 2.8), "crane"],
		[Vector3(0.7, 2.6, 0.4), Vector3(0.9, 1.0, 1.2), "glassy"],
		[Vector3(-0.3, 2.9, 2.2), Vector3(0.4, 0.5, 3.4), "crane"],
		[Vector3(-0.3, 1.7, 3.8), Vector3(0.36, 2.6, 0.4), "crane"],
		[Vector3(-0.3, 0.5, 3.8), Vector3(1.0, 1.0, 0.9), "tyre"],
	])
	fill(-38.4, -36.0, 0, 1.0, -28.6, -27.4, "steel")
	fill(-38.4, -36.0, 0, 1.4, -34.6, -32.0, "dirt")
	fill(-31.6, -30.0, 0, 1.2, -36.6, -34.4, "board")
	container(-8.0, 0, -37.0, 84.0, "mustard")
	crate(-12.4, 0, -36.4, 1.3, 1.3)
	fill(-7.0, -5.8, 0, 1.2, -28.4, -25.0, "block")
	fill(-10.4, -8.0, 0, 1.0, -16.6, -15.4, "steel")
	crate(-2.0, 0, -18.4, 1.2, 1.2, 40.0)


func _cabins() -> void:
	# The fence between the base and the site, with five ways through, and a roof
	# from there to the hall, so that nobody on the tower looks down on them.
	for run: Vector2 in [Vector2(-42, -33.6), Vector2(-29.4, -21.4), Vector2(-17.2, -13), Vector2(-6, 7.6), Vector2(24.4, 30), Vector2(34, 42)]:
		fill(-42.6, -42.3, 0, 3.2, run.x, run.y, "white")
		fill(-42.62, -42.28, 1.9, 2.3, run.x, run.y, "orange")
	for z: float in [-31.5, -19.3, -9.5, 32.0]:
		fill(-42.6, -42.3, 2.8, 3.2, z - 3.5, z + 3.5, "crane")
	overhead = true
	fill(-50, -42.0, 3.2, 3.4, -42, 11.3, "tower")
	fill(-50, -42.0, 3.2, 3.4, 23.9, 42, "tower")
	overhead = false
	clip(-50, -42.0, 3.4, 40, -42, 11.3)
	clip(-50, -42.0, 3.4, 40, 23.9, 42)
	for z: float in [-36.0, -24.0, -12.0, 0.0, 30.0, 38.0]:
		lamp(-46.3, 3.2, z, 0.3, 2.4)
	# Site offices, two high, x -46.4..-41.6, z 11.6..23.6. The upper one is
	# reached from the yard and looks out over it.
	for level: float in [0.0, 3.1]:
		wall_z(-46.3, 11.6, 23.6, level, level + 2.8, "white", [[14.2, 1.8, 2.3]] if level == 0.0 else [[14.0, 1.8, 2.3], [20.6, 2.2, 2.2, 0.9]], 0.2)
		wall_z(-41.7, 11.6, 23.6, level, level + 2.8, "white", [[14.6, 2.4, 2.2, 0.9], [18.2, 1.8, 2.3]] + ([] if level == 0.0 else [[21.4, 2.4, 2.2, 0.9]]), 0.2)
		var ends := [[-44.0, 2.0, 2.2, 0.9]] if level == 0.0 else []
		wall_x(11.7, -46.2, -41.8, level, level + 2.8, "white", ends, 0.2)
		wall_x(23.5, -46.2, -41.8, level, level + 2.8, "white", ends, 0.2)
		fill(-45.9, -45.0, level, level + 0.9, 17.2, 20.6, "plank")
		fill(-43.6, -41.9, level, level + 0.9, 15.9, 16.9, "plank")
		lamp(-44.0, level + 2.8, 17.6, 0.3, 4.0)
	fill(-46.4, -41.6, 2.8, 3.1, 11.6, 23.6, "tower")
	overhead = true
	fill(-46.6, -41.4, 5.9, 6.2, 11.4, 23.8, "tower")
	fill(-46.64, -41.36, 5.95, 6.15, 11.36, 23.84, "orange")
	overhead = false
	fill(-41.6, -39.7, 2.9, 3.1, 11.6, 19.6, "scaffold")
	rail_z(-39.76, 11.6, 19.6, 3.1, "rail")
	rail_x(11.66, -41.6, -39.8, 3.1, "rail")
	flight(Vector3(-40.7, 0, 24.6), Vector3(-40.7, 3.1, 19.6), 1.7, "scaffold", "rail")
	for z: float in [11.8, 19.4]:
		fill(-40.0, -39.84, 0, 2.9, z - 0.08, z + 0.08, "scaffold")
	# Portable lavatories, a skip.
	for z: float in [-21.6, -20.2, -18.8]:
		fill(-49.8, -48.6, 0, 2.3, z, z + 1.1, "teal")
	fill(-45.6, -43.6, 0, 1.4, -9.4, -5.8, "crane")
	crate(-44.6, 0, 9.4, 1.2, 1.2)
	fill(-39.4, -38.4, 0, 2.4, -34.4, -30.0, "board")
	fill(-39.6, -38.6, 0, 2.4, 29.6, 34.6, "board")
	fill(-39.0, -37.8, 0, 2.2, -21.8, -17.0, "net")


# ------------------------------------------------------------------ the base

func _base() -> void:
	# The site hall: stores, changing room, canteen. Out of it on foot to the
	# fence, upstairs over a covered bridge to the offices, and down a tunnel
	# to the pit.
	hall(-62, -50, -42, 42, 5.8,
			[[-37.4, 2.6, 2.6], [-25.4, 2.6, 2.6], [-1.6, 2.6, 2.6], [14.0, 1.8, 5.4, 3.1, false], [26.6, 2.6, 2.6], [38.2, 2.6, 2.6]],
			[[-31.4, 2.8, 2.6], [-13.0, 2.8, 2.6], [7.6, 2.8, 2.6], [14.0, 2.6, 5.8, 3.1, false], [32.4, 2.8, 2.6]],
			{wall = "board", inner = "white", floor = "slab", roof = "tower", trim = "orange"}, [SHAFT_WAY])
	# Three rooms.
	wall_x(-18.0, -62, -53.35, 0, 5.8, "white", [[-60.0, 2.6, 2.6]], 0.3, "orange")
	wall_x(24.0 - 1.0, -62, -53.35, 0, 5.8, "white", [[-59.6, 2.6, 2.6]], 0.3, "orange")
	# Stores.
	shelves(-62, -61.3, 0, -41.4, -36.6, 2.0, "plank", "steel")
	shelves(-62, -61.3, 0, -33.0, -28.2, 2.0, "plank", "steel")
	fill(-55.6, -54.0, 0, 1.1, -41.6, -39.6, "block")
	crate(-55.0, 0, -21.6, 1.2, 1.2, 12.0)
	crate(-55.2, 1.2, -21.5, 0.8, 0.8, 40.0, "board")
	fill(-59.4, -57.4, 0, 0.85, -31.6, -30.2, "board")
	# The changing room.
	shelves(-62, -61.4, 0, -17.6, -7.0, 1.9, "teal", "dark", 0.9)
	fill(-59.0, -58.6, 0, 0.4, -16.6, -11.6, "plank")
	shelves(-62, -61.4, 0, -1.6, 7.4, 1.9, "teal", "dark", 0.9)
	fill(-58.6, -58.2, 0, 0.4, 0.0, 6.0, "plank")
	fill(-57.0, -55.6, 0, 1.0, 0.8, 3.0, "net")
	# The canteen.
	fill(-62, -61.2, 0, 1.05, 25.0, 34.0, "white")
	fill(-62, -61.4, 1.05, 2.6, 31.6, 33.8, "steel")
	for z: float in [28.6, 33.2, 37.8]:
		fill(-58.4, -57.2, 0, 0.85, z, z + 2.4, "plank")
	fill(-54.4, -53.4, 0, 1.9, 36.6, 38.6, "crane")
	# Things in the way of a long look down the lobby and the walk outside.
	fill(-52.9, -51.7, 0, 2.2, -21.2, -19.0, "board")
	fill(-51.6, -50.4, 0, 2.0, -8.6, -6.4, "steel")
	fill(-52.9, -51.6, 0, 2.2, 2.4, 4.2, "plank")
	fill(-51.7, -50.4, 0, 2.2, 21.0, 22.8, "board")
	fill(-52.9, -51.6, 0, 1.2, 35.0, 36.6, "block")
	fill(-49.8, -47.4, 0, 2.2, -33.4, -32.0, "plank")
	fill(-45.2, -43.0, 0, 2.2, -27.2, -25.8, "block")
	fill(-49.8, -47.6, 0, 2.4, 2.6, 4.4, "net")
	fill(-49.8, -47.6, 0, 1.2, 30.2, 32.6, "steel")
	# Down to the tunnel.
	stairs(Vector3(-53.6, BASEMENT, -4.3), Vector3(-59.8, 0, -4.3), 2.4, "slab")
	guard(SHAFT_WAY, 0, "rail", ["x0"])
	fill(-54.4, -28.4, BASEMENT - 0.4, BASEMENT, -5.9, -2.7, "slab")
	for z: float in [-5.7, -2.9]:
		fill(-60.2, -28.4, BASEMENT - 0.4, -0.4, z - 0.2, z + 0.2, "pile")
	fill(-60.2, -59.8, BASEMENT - 0.4, -0.4, -5.5, -3.1, "pile")
	for x: float in [-50.0, -44.0, -38.0, -32.0]:
		fill(x - 0.15, x + 0.15, -1.0, -0.7, -5.5, -3.1, "steel")
		lamp(x + 3.0, -0.4, -4.3, 1.6, 0.25)
	fill(-46.4, -45.0, BASEMENT, BASEMENT + 1.1, -5.5, -4.5, "wood")
	fill(-37.0, -35.4, BASEMENT, BASEMENT + 1.0, -3.9, -3.1, "block")
	# Up to the bridge.
	flight(Vector3(-54.45, 0, 21.4), Vector3(-54.45, 3.1, 15.6), 2.2, "scaffold", "rail", [1])
	fill(-56.0, -50.0, 2.9, 3.1, 12.4, 15.6, "scaffold")
	rail_z(-55.94, 12.4, 15.6, 3.1, "rail")
	rail_x(12.46, -56.0, -53.35, 3.1, "rail")
	for z: float in [12.76, 15.24]:
		rail_x(z, -53.05, -50.4, 3.1, "rail")
	fill(-50.0, -46.4, 2.9, 3.1, 12.9, 15.1, "scaffold")
	for z: float in [12.8, 15.2]:
		fill(-50.0, -46.4, 2.9, 5.7, z - 0.1, z + 0.1, "white")
	overhead = true
	fill(-50.0, -46.4, 5.7, 5.9, 12.7, 15.3, "tower")
	overhead = false


# ------------------------------------------------------------------ round the edge

func _surroundings() -> void:
	# The hoarding, and nothing for anyone who jumps over it from the crane.
	fill(-50, 50, 0, 3.0, 42, 42.4, "net")
	fill(-50, 50, 2.6, 2.9, 41.96, 42, "white")
	clip(-50, 50, 3.0, 40.0, 42, 42.4)
	# The city across the road.
	overhead = true
	for b: Array in [[-66, -46, 54, 64, 17.0, "brick"], [-46, -28, 55, 64, 26.0, "tower"], [-28, -8, 54, 62, 13.0, "cream"], [-8, 14, 56, 66, 32.0, "tower"],
			[14, 34, 54, 62, 19.0, "brick"], [34, 52, 55, 63, 24.0, "cream"], [52, 66, 54, 62, 14.0, "tower"],
			[-74, -64, -54, -34, 22.0, "cream"], [-72, -63, -34, -14, 15.0, "tower"], [-76, -64, -14, 8, 28.0, "brick"], [-72, -63, 8, 30, 18.0, "cream"], [-74, -64, 30, 50, 24.0, "tower"]]:
		_block(b[0], b[1], b[2], b[3], b[4], b[5])
	overhead = false


func _block(x0: float, x1: float, z0: float, z1: float, high: float, color: String) -> void:
	fill(x0, x1, -0.4, high, z0, z1, color)
	var y := 2.0
	while y + 1.8 < high:
		fill(x0 - 0.05, x1 + 0.05, y, y + 1.6, z0 - 0.05, z1 + 0.05, "glassy")
		y += 4.0


# ------------------------------------------------------------------ light

## A bright afternoon with a haze of dust. At night the floodlights are on, and
## a lamp on every floor.
func build_environment() -> void:
	var l := DayLight.new()
	l.own_hour = 15.4
	l.sun_angles = Vector3(-42.0, -32.0, 0.0)
	l.sun_color = Color(1.0, 0.92, 0.78)
	l.sun_energy = 0.76
	l.sky_top = Color(0.26, 0.45, 0.72)
	l.sky_horizon = Color(0.9, 0.82, 0.7)
	l.ground_bottom = Color(0.52, 0.47, 0.41)
	l.ambient_color = Color(0.88, 0.82, 0.74)
	l.ambient_energy = 0.52
	l.ambient_sky = 0.3
	l.fog_color = Color(0.88, 0.8, 0.68)
	l.fog_density = 0.0014
	l.shadow_distance = 110.0
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 0.8
	l.night_ambient = 0.72
	add_light(l)
	var white := Color(1.0, 0.92, 0.78)
	for side: float in [-1.0, 1.0]:
		l.add_lamp(Vector3(-7 * side, -1.0, -6 * side), 14.0, 1.0, 1.3, white)
		l.add_lamp(Vector3(-7 * side, 3.0, 7 * side), 13.0, 0.3, 1.5, white)
		l.add_lamp(Vector3(-7 * side, 7.0, 8 * side), 13.0, 0.5, 1.5, white)
		l.add_lamp(Vector3(-6 * side, 11.0, -6 * side), 15.0, 0.2, 1.5, white)
		l.add_lamp(Vector3(-9 * side, 23.0, 30.4 * side), 30.0, 0.0, 2.2, white, Vector3(1.2, 0.4, 0.4))
		l.add_lamp(Vector3(-44 * side, 2.4, 17.6 * side), 10.0, 0.6, 1.4, white)
		l.add_lamp(Vector3(-41.8 * side, 4.4, -25.4 * side), 20.0, 0.0, 1.8, white, Vector3(0.4, 0.4, 1.0))
		for z: float in [-30.0, -10.0, 10.0, 32.0]:
			l.add_lamp(Vector3(-57.0 * side, 4.6, z * side), 17.0, 0.5, 1.2, white)
			l.add_lamp(Vector3(-46.4 * side, 2.4, z * side), 13.0, 0.35, 1.2, white)
