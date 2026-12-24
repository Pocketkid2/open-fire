extends BlockoutMap
## Ridgeline: a wide valley cut in two by a long terraced ridge.
##
## 280 x 190 m. Orange spawns behind an earth bank at -X, Blue at +X, and the map
## is a mirror image left to right (x -> -x), so both teams get the same ground.
## North (+Z) and south are different places:
##
##   north   the hamlet: a street of houses, an inn and a chapel
##   centre  the ridge: three terraces up to a crest with a ruined watchtower
##           and a radio mast, cut through by the gorge of a dry river
##   south   the farm: a big barn with a ladder to the hayloft, farmhouses, pens
##           and walled fields
##
## Ways across: the lane through the hamlet, over the ridge by its dirt paths,
## along the riverbed and through the gorge under the stone bridge, and the farm
## road in the south. The riverbed, two humpback road bridges and the roads that
## run north to south tie the routes together.
##
## Heights: fields 0, riverbed -2.4, terraces 1.8 / 3.6 / 5.4.

const RIVER := -2.4
const T1 := 1.8
const T2 := 3.6
const T3 := 5.4

## Colours that change sides with the mirror, so the two halves can be told apart.
const MIRROR_COLOR := {"orange_wall": "blue_wall", "orange": "blue"}

## When true, every piece added is repeated on the other side of x = 0.
var mirror := false


func build() -> void:
	display_name = "Ridgeline"
	palette.merge({
		"grass": Color(0.27, 0.37, 0.17),
		"heath": Color(0.4, 0.4, 0.2),
		"earth": Color(0.37, 0.28, 0.19),
		"gravel": Color(0.43, 0.38, 0.28),
		"rock": Color(0.4, 0.38, 0.36),
		"cliff": Color(0.34, 0.32, 0.3),
		"stone": Color(0.48, 0.44, 0.38),
		"road": Color(0.4, 0.32, 0.22),
		"hedge": Color(0.19, 0.31, 0.15),
		"leaf": Color(0.25, 0.4, 0.17),
		"bark": Color(0.31, 0.23, 0.16),
		"hay": Color(0.72, 0.58, 0.22),
		"roof": Color(0.56, 0.26, 0.18),
		"slate": Color(0.28, 0.31, 0.36),
		"barn": Color(0.52, 0.17, 0.13),
		"sandbag": Color(0.55, 0.48, 0.33),
		"canvas": Color(0.42, 0.45, 0.3),
		"orange_wall": Color(0.7, 0.56, 0.38),
		"blue_wall": Color(0.46, 0.56, 0.62),
		"orange": Color(0.88, 0.36, 0.1),
		"blue": Color(0.12, 0.5, 0.74),
	})

	_terrain()
	_river()
	_ridge()
	_crest()
	_hamlet()
	_farm()
	_lane_and_orchard()
	_river_loop()
	_south_fields()
	_motor_pool()
	_bases()
	_boundary()

	# Three groups per team behind the bank, each next to its own way out.
	for z in [38.0, 4.0, -70.0]:
		_spawn_both(Vector3(-128.0, 0.0, z + 12.0), -90.0)
		_spawn_both(Vector3(-124.0, 0.0, z + 8.0), -90.0)
		_spawn_both(Vector3(-128.0, 0.0, z + 4.0), -90.0)
		_spawn_both(Vector3(-124.0, 0.0, z), -90.0)

	mirror = false
	_hot(Vector3(0, T3, 0)) # the stone bridge
	_hot(Vector3(0, T3, 16)) # crest, below the watchtower
	_hot(Vector3(0, T3, -14)) # crest, by the mast
	_hot(Vector3(0, RIVER, 0)) # the gorge
	_hot(Vector3(0, 0, 65)) # hamlet square
	_hot(Vector3(0, 0, -71)) # farmyard
	point_spot(Vector3(0, 0, 65))
	point_spot(Vector3(0, 0, -64))
	point_spot(Vector3(0, T3, 16))
	point_spot(Vector3(0, T3, -14))
	point_spot(Vector3(0, RIVER, 0))
	hill_spot(Vector3(0, T3, 0)) # the stone bridge
	hill_spot(Vector3(0, RIVER, 0)) # under it
	hill_spot(Vector3(0, T3, 16))
	mirror = true
	_hot(Vector3(-25, 0, 72)) # the street outside the inn
	_hot(Vector3(-58, 0.6, 17)) # road bridge
	_hot(Vector3(-58, 0, -45)) # the road between the walled fields
	_hot(Vector3(-6, 0, -81)) # inside the barn
	point_spot(Vector3(-26, 0, 74)) # the street
	point_spot(Vector3(-14, 0, 84)) # behind it
	point_spot(Vector3(-18, 0, 54)) # below the terraces
	point_spot(Vector3(-23, 0, -64)) # the farm road
	point_spot(Vector3(-16, 0, -82)) # the farmyard
	point_spot(Vector3(-18, RIVER, 0)) # in the river
	point_spot(Vector3(-23, T1, -16)) # the first terrace
	point_spot(Vector3(-23, T1, 34))


# ------------------------------------------------------------------ helpers

func box(center: Vector3, size: Vector3, color: String, yaw_deg := 0.0) -> void:
	super.box(center, size, color, yaw_deg)
	if mirror and absf(center.x) > 0.001:
		super.box(Vector3(-center.x, center.y, center.z), size, MIRROR_COLOR.get(color, color), -yaw_deg)


func ramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness := 0.3) -> void:
	super.ramp(bottom, top, width, color, thickness)
	if mirror and (absf(bottom.x) > 0.001 or absf(top.x) > 0.001):
		super.ramp(Vector3(-bottom.x, bottom.y, bottom.z), Vector3(-top.x, top.y, top.z), width, MIRROR_COLOR.get(color, color), thickness)


func ladder(foot: Vector3, top: float, out: Vector3, color: String, wall := 0.0) -> void:
	super.ladder(foot, top, out, color, wall)
	if mirror and absf(foot.x) > 0.001:
		super.ladder(Vector3(-foot.x, foot.y, foot.z), top, Vector3(-out.x, 0.0, out.z), MIRROR_COLOR.get(color, color), wall)


func window(center: Vector3, size: Vector3) -> void:
	super.window(center, size)
	if mirror and absf(center.x) > 0.001:
		super.window(Vector3(-center.x, center.y, center.z), size)


func vehicle(kind: String, at: Vector3, yaw_deg: float, color: String, uphill_deg := 0.0) -> void:
	super(kind, at, yaw_deg, color, uphill_deg)
	if mirror and absf(at.x) > 0.001:
		super(kind, Vector3(-at.x, at.y, at.z), -yaw_deg, color, uphill_deg)


func _spawn_both(pos: Vector3, yaw_deg: float) -> void:
	add_spawn(0, pos, yaw_deg)
	add_spawn(1, Vector3(-pos.x, pos.y, pos.z), -yaw_deg)


func counterpart(pos: Vector3) -> Vector3:
	return Vector3(-pos.x, pos.y, pos.z) if mirror else pos


func _hot(pos: Vector3) -> void:
	hotspots.append(pos)
	if mirror and absf(pos.x) > 0.001:
		hotspots.append(Vector3(-pos.x, pos.y, pos.z))


## A ramp that is solid underneath: a bank of earth or a flight of stone steps.
func _slope(bottom: Vector3, top: Vector3, width: float, color: String) -> void:
	ramp(bottom, top, width, color, top.y - bottom.y)


## Field level ground over the rectangle: turf on a bank of earth that goes
## down to the riverbed.
func _ground(x0: float, x1: float, z0: float, z1: float) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	box(Vector3(cx, -0.15, cz), Vector3(x1 - x0, 0.3, z1 - z0), "grass")
	box(Vector3(cx, -1.4, cz), Vector3(x1 - x0, 2.2, z1 - z0), "earth")


## A block of raised ground from y0 up to y1 with turf on top.
func _mass(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, body := "rock", cap := "heath") -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	box(Vector3(cx, (y0 + y1 - 0.15) * 0.5, cz), Vector3(x1 - x0, y1 - 0.15 - y0, z1 - z0), body)
	box(Vector3(cx, y1 - 0.075, cz), Vector3(x1 - x0, 0.15, z1 - z0), cap)


## A straight wall between two ground points (x, z), from y0 up to y1, running
## along x or along z. Each opening is [distance from `a` to its centre, width,
## bottom, top], heights measured from y0, listed in order along the wall. One
## that starts above the ground is a window and gets glass.
## Walls along x cover the corners; walls along z stop at them.
func _wall(a: Vector2, b: Vector2, y0: float, y1: float, color: String, openings: Array = [], thick := 0.4) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	var pad := thick * 0.5 if absf(dir.x) > 0.5 else 0.0
	var cursor := -pad
	for o: Array in openings:
		var o0: float = o[0] - o[1] * 0.5
		var o1: float = o[0] + o[1] * 0.5
		_wall_piece(a, dir, cursor, o0, y0, y1, color, thick)
		_wall_piece(a, dir, o0, o1, y0, y0 + o[2], color, thick)
		_wall_piece(a, dir, o0, o1, y0 + o[3], y1, color, thick)
		if o[2] > 0.0:
			var mid := a + dir * float(o[0])
			var gap := Vector3(o[1], o[3] - o[2], thick) if absf(dir.x) > 0.5 else Vector3(thick, o[3] - o[2], o[1])
			window(Vector3(mid.x, y0 + (o[2] + o[3]) * 0.5, mid.y), gap)
		cursor = o1
	_wall_piece(a, dir, cursor, length + pad, y0, y1, color, thick)


func _wall_piece(a: Vector2, dir: Vector2, s0: float, s1: float, yb: float, yt: float, color: String, thick: float) -> void:
	if s1 - s0 < 0.02 or yt - yb < 0.02:
		return
	var mid := a + dir * (s0 + s1) * 0.5
	var size := Vector3(s1 - s0, yt - yb, thick) if absf(dir.x) > 0.5 else Vector3(thick, yt - yb, s1 - s0)
	box(Vector3(mid.x, (yb + yt) * 0.5, mid.y), size, color)


## A pitched roof over the rectangle with its eaves at `eave_y`, and a block
## of wall under each gable.
func _gable_roof(x0: float, x1: float, z0: float, z1: float, eave_y: float, rise: float, color: String, wall_color: String, ridge_along_x := true) -> void:
	var over := 0.5
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	if ridge_along_x:
		var half := (z1 - z0) * 0.5
		var drop := rise * over / half
		ramp(Vector3(cx, eave_y - drop, z0 - over), Vector3(cx, eave_y + rise, cz), x1 - x0 + over * 2.0, color, 0.25)
		ramp(Vector3(cx, eave_y - drop, z1 + over), Vector3(cx, eave_y + rise, cz), x1 - x0 + over * 2.0, color, 0.25)
		for gx: float in [x0, x1]:
			box(Vector3(gx, eave_y + rise * 0.22 - 0.1, cz), Vector3(0.4, rise * 0.44 + 0.2, half * 1.06), wall_color)
	else:
		var half := (x1 - x0) * 0.5
		var drop := rise * over / half
		ramp(Vector3(x0 - over, eave_y - drop, cz), Vector3(cx, eave_y + rise, cz), z1 - z0 + over * 2.0, color, 0.25)
		ramp(Vector3(x1 + over, eave_y - drop, cz), Vector3(cx, eave_y + rise, cz), z1 - z0 + over * 2.0, color, 0.25)
		for gz: float in [z0, z1]:
			box(Vector3(cx, eave_y + rise * 0.22 - 0.1, gz), Vector3(half * 1.06, rise * 0.44 + 0.2, 0.4), wall_color)


## A long thin piece between two ground points at any angle: hedge, wall, sandbags.
func _run(a: Vector2, b: Vector2, height: float, thick: float, color: String, y := 0.0) -> void:
	var d := b - a
	box(Vector3((a.x + b.x) * 0.5, y + height * 0.5, (a.y + b.y) * 0.5), Vector3(d.length(), height, thick), color, rad_to_deg(atan2(-d.y, d.x)))


## Hedges hide a standing player and can be vaulted, but bots must use the gaps.
func _hedge(a: Vector2, b: Vector2) -> void:
	_run(a, b, 1.9, 1.3, "hedge")


## Low walls and sandbags: cover when crouched, exposed when standing.
func _low_wall(a: Vector2, b: Vector2, y := 0.0) -> void:
	_run(a, b, 1.1, 0.5, "stone", y)


func _sandbags(a: Vector2, b: Vector2, y := 0.0) -> void:
	_run(a, b, 1.1, 0.9, "sandbag", y)


func _rock(x: float, z: float, size: Vector3, yaw_deg: float, y := 0.0) -> void:
	box(Vector3(x, y + size.y * 0.5 - 0.2, z), size, "rock", yaw_deg)


func _tree(x: float, z: float, trunk := 3.4, crown := 3.8, yaw_deg := 0.0) -> void:
	box(Vector3(x, trunk * 0.5, z), Vector3(0.8, trunk, 0.8), "bark", yaw_deg)
	box(Vector3(x, trunk + crown * 0.3, z), Vector3(crown, crown * 0.75, crown), "leaf", yaw_deg)


## A tall narrow tree: a solid column of leaves to hide behind.
func _poplar(x: float, z: float, height := 6.5, yaw_deg := 0.0) -> void:
	box(Vector3(x, height * 0.5, z), Vector3(1.7, height, 1.7), "leaf", yaw_deg)


func _hay(x: float, z: float, yaw_deg := 0.0) -> void:
	box(Vector3(x, 0.75, z), Vector3(2.4, 1.5, 1.5), "hay", yaw_deg)


func _haystack(x: float, z: float, yaw_deg := 0.0) -> void:
	box(Vector3(x, 1.2, z), Vector3(3.4, 2.4, 3.0), "hay", yaw_deg)


## One piece of a prop that is built facing +X and then turned as a whole.
func _part(origin: Vector3, yaw_deg: float, offset: Vector3, size: Vector3, color: String) -> void:
	box(origin + Basis(Vector3.UP, deg_to_rad(yaw_deg)) * offset, size, color, yaw_deg)


## An old truck facing -X, before it is turned.
func _truck(x: float, z: float, yaw_deg: float, color := "rust") -> void:
	vehicle("truck", Vector3(x, 0, z), yaw_deg - 90.0, color)


## A cart with its shafts to +X.
func _cart(x: float, z: float, yaw_deg: float) -> void:
	vehicle("cart", Vector3(x, 0, z), yaw_deg + 90.0, "wood")


func _crates(x: float, z: float, yaw_deg := 0.0, y := 0.0) -> void:
	var o := Vector3(x, y, z)
	_part(o, yaw_deg, Vector3(0, 0.75, 0), Vector3(1.3, 1.5, 1.3), "wood")
	_part(o, yaw_deg, Vector3(1.3, 0.5, 0.15), Vector3(1.0, 1.0, 1.0), "wood")


## An A-frame tent open at both ends, its ridge along z.
func _tent(x: float, z: float) -> void:
	ramp(Vector3(x - 2.1, 0, z), Vector3(x, 2.7, z), 7.0, "canvas", 0.12)
	ramp(Vector3(x + 2.1, 0, z), Vector3(x, 2.7, z), 7.0, "canvas", 0.12)


# ------------------------------------------------------------------ terrain

func _terrain() -> void:
	# The riverbed is the floor of the whole map; the fields are laid on top of
	# it everywhere except along the river's course.
	mirror = false
	box(Vector3(0, RIVER - 1.5, 0), Vector3(280, 3, 190), "gravel")
	_ground(-81, 81, 22, 95)
	_ground(-34, 34, 5, 22)
	_ground(-112, 112, -95, -15)
	_ground(-44, 44, -15, -5)
	mirror = true
	_ground(-140, -112, -95, 95)
	_ground(-112, -81, -5, 95)
	_ground(-71, -44, -15, 12)


func _river() -> void:
	# The dry river leaves each base down a wide slope at z -15..-5, runs east,
	# turns north (x -81..-71), east again (z 12..22), south past the foot of the
	# ridge (x -44..-34) and through the gorge at z -5..5. It is 10 m wide and
	# 2.4 m deep: out of sight of the fields, in plain view from the bridges.
	mirror = true
	_slope(Vector3(-104, RIVER, -10), Vector3(-112, 0, -10), 10.0, "earth")
	# Slumped banks to climb in and out by. Each leaves 4 m of bed to pass.
	_slope(Vector3(-95, RIVER, -9), Vector3(-95, 0, -15), 4.0, "earth")
	_slope(Vector3(-88, RIVER, -11), Vector3(-88, 0, -5), 4.0, "earth")
	_slope(Vector3(-75, RIVER, 5), Vector3(-81, 0, 5), 4.0, "earth")
	_slope(Vector3(-77, RIVER, -4), Vector3(-71, 0, -4), 4.0, "earth")
	_slope(Vector3(-67, RIVER, 16), Vector3(-67, 0, 22), 4.0, "earth")
	_slope(Vector3(-49, RIVER, 18), Vector3(-49, 0, 12), 4.0, "earth")
	_slope(Vector3(-38, RIVER, 3), Vector3(-44, 0, 3), 4.0, "earth")
	_slope(Vector3(-40, RIVER, 13), Vector3(-34, 0, 13), 4.0, "earth")
	_slope(Vector3(-28, RIVER, 1), Vector3(-28, 0, -5), 4.0, "earth")
	# Boulders in the bed.
	_rock(-99, -8, Vector3(2.6, 1.8, 2.0), 25, RIVER)
	_rock(-84.5, -12.5, Vector3(2.2, 1.5, 2.6), -20, RIVER)
	_rock(-78.5, -9, Vector3(2.0, 1.4, 1.8), 40, RIVER)
	_rock(-73.5, 12.5, Vector3(2.8, 2.0, 2.2), 15, RIVER)
	_rock(-62.5, 14.2, Vector3(2.0, 1.3, 2.4), -30, RIVER)
	_rock(-45.4, 14.6, Vector3(2.4, 1.7, 2.0), 20, RIVER)
	_rock(-41.5, 19.5, Vector3(2.2, 1.3, 1.8), 55, RIVER)
	_rock(-36.5, -2.5, Vector3(2.6, 1.8, 2.2), -15, RIVER)
	_rock(-21, 2.8, Vector3(2.4, 1.6, 2.0), 30, RIVER)
	_rock(-10.5, -2.6, Vector3(2.2, 1.9, 2.4), -25, RIVER)

	# A humpback road bridge over the northern reach.
	box(Vector3(-58, 0.4, 17), Vector3(5, 0.4, 7), "stone")
	ramp(Vector3(-58, 0, 25), Vector3(-58, 0.6, 20.5), 5.0, "stone", 0.4)
	ramp(Vector3(-58, 0, 9), Vector3(-58, 0.6, 13.5), 5.0, "stone", 0.4)
	box(Vector3(-58, -1.1, 21.3), Vector3(5, 2.6, 1.4), "stone")
	box(Vector3(-58, -1.1, 12.7), Vector3(5, 2.6, 1.4), "stone")
	box(Vector3(-60.7, 0.65, 17), Vector3(0.4, 1.3, 12), "stone")
	box(Vector3(-55.3, 0.65, 17), Vector3(0.4, 1.3, 12), "stone")


# ------------------------------------------------------------------ the ridge

func _ridge() -> void:
	# Three terraces each side of the gorge. Every step is 1.8 m: a player can
	# pull up it anywhere, bots take the dirt paths.
	mirror = false
	_mass(-26, 26, 5, 48, 0, T1)
	_mass(-16, 16, 5, 41, T1, T2)
	_mass(-7, 7, 5, 34, T2, T3)
	_mass(-26, 26, -54, -5, 0, T1)
	_mass(-16, 16, -47, -5, T1, T2)
	_mass(-7, 7, -40, -5, T2, T3)
	# Paths up the north and south ends, on the centre line.
	_slope(Vector3(0, 0, 53), Vector3(0, T1, 48), 6.0, "earth")
	_slope(Vector3(0, T1, 45.5), Vector3(0, T2, 41), 6.0, "earth")
	_slope(Vector3(0, T2, 38.5), Vector3(0, T3, 34), 6.0, "earth")
	_slope(Vector3(0, 0, -59), Vector3(0, T1, -54), 6.0, "earth")
	_slope(Vector3(0, T1, -51.5), Vector3(0, T2, -47), 6.0, "earth")
	_slope(Vector3(0, T2, -44.5), Vector3(0, T3, -40), 6.0, "earth")

	mirror = true
	# A shoulder on the north flank and a knoll on the south.
	_mass(-34, -26, 26, 40, 0, T1)
	_mass(-34, -26, -24, -12, 0, T1)
	# North path: three ramps in a line from the field to the crest.
	_slope(Vector3(-31, 0, 18), Vector3(-26, T1, 18), 5.0, "earth")
	_slope(Vector3(-21, T1, 18), Vector3(-16, T2, 18), 5.0, "earth")
	_slope(Vector3(-12, T2, 18), Vector3(-7, T3, 18), 5.0, "earth")
	_slope(Vector3(-39, 0, 33), Vector3(-34, T1, 33), 5.0, "earth")
	_slope(Vector3(-21, T1, 36), Vector3(-16, T2, 36), 4.0, "earth")
	# South path.
	_slope(Vector3(-31, 0, -30), Vector3(-26, T1, -30), 5.0, "earth")
	_slope(Vector3(-21, T1, -30), Vector3(-16, T2, -30), 5.0, "earth")
	_slope(Vector3(-12, T2, -30), Vector3(-7, T3, -30), 5.0, "earth")
	_slope(Vector3(-31, 0, -47), Vector3(-26, T1, -47), 5.0, "earth")
	_slope(Vector3(-21, T1, -42), Vector3(-16, T2, -42), 4.0, "earth")

	# Plank footbridges over the gorge on the lowest terrace.
	box(Vector3(-21, T1 - 0.15, 0), Vector3(3.0, 0.3, 10), "wood")
	box(Vector3(-22.45, T1 + 0.5, 0), Vector3(0.12, 1.0, 10), "wood")
	box(Vector3(-19.55, T1 + 0.5, 0), Vector3(0.12, 1.0, 10), "wood")

	# Lowest terrace: sandbags looking out over the fields, rocks behind them.
	_sandbags(Vector2(-25.2, 8), Vector2(-25.2, 13), T1)
	_sandbags(Vector2(-25.2, 23), Vector2(-25.2, 25.5), T1)
	_rock(-21.5, 27.5, Vector3(3.2, 1.9, 2.2), 20, T1)
	_sandbags(Vector2(-33.2, 27.5), Vector2(-33.2, 30.5), T1)
	_rock(-29, 38, Vector3(2.6, 1.6, 2.0), -35, T1)
	_rock(-20, 44.5, Vector3(3.0, 2.0, 2.4), 40, T1)
	_crates(-8.5, 45, 15, T1)
	_sandbags(Vector2(-25.2, -9), Vector2(-25.2, -11.5), T1)
	_rock(-30, -18, Vector3(2.8, 1.7, 2.2), 30, T1)
	_sandbags(Vector2(-25.2, -35), Vector2(-25.2, -40), T1)
	_rock(-21, -21, Vector3(3.0, 1.8, 2.0), -25, T1)
	_rock(-20.5, -50.5, Vector3(3.4, 2.1, 2.4), 15, T1)
	_crates(-9, -51, -20, T1)
	# Middle terrace.
	_rock(-12.5, 9.5, Vector3(2.8, 1.8, 2.2), -20, T2)
	_sandbags(Vector2(-15.2, 24), Vector2(-15.2, 29), T2)
	_rock(-10.5, 31, Vector3(2.4, 1.5, 2.0), 35, T2)
	_rock(-9.5, 39, Vector3(2.6, 1.7, 1.8), 10, T2)
	_rock(-12, -10, Vector3(2.6, 1.9, 2.2), 25, T2)
	_sandbags(Vector2(-15.2, -18), Vector2(-15.2, -23), T2)
	_rock(-11, -37, Vector3(2.8, 1.6, 2.2), -30, T2)
	_rock(-9, -45, Vector3(2.4, 1.6, 2.0), 20, T2)


func _crest() -> void:
	# The stone bridge joins the two halves of the crest over the gorge.
	mirror = false
	box(Vector3(0, T3 - 0.25, 0), Vector3(6, 0.5, 10), "stone")
	box(Vector3(0, 1.25, 4.4), Vector3(6, 7.3, 1.2), "stone")
	box(Vector3(0, 1.25, -4.4), Vector3(6, 7.3, 1.2), "stone")
	mirror = true
	box(Vector3(-2.8, T3 + 0.55, 0), Vector3(0.4, 1.1, 10), "stone")
	_sandbags(Vector2(-6.5, 7.6), Vector2(-3.7, 7.6), T3)
	_sandbags(Vector2(-6.5, -7.6), Vector2(-3.7, -7.6), T3)
	_rock(-4.6, 12.5, Vector3(2.4, 1.7, 1.8), 25, T3)
	_rock(-4.4, -12, Vector3(2.6, 1.6, 2.0), -20, T3)
	_rock(-5, -36.5, Vector3(2.2, 1.5, 1.8), 30, T3)

	# North crest: a ruined watchtower. The south door leads under a timber
	# floor; a slope of rubble climbs from the fallen north side up onto it.
	mirror = false
	var y := T3
	_wall(Vector2(-4, 22), Vector2(4, 22), y, y + 6.2, "stone", [[1.6, 1.3, 4.3, 5.5], [4, 2.0, 0, 2.6], [6.4, 1.3, 4.3, 5.5]], 0.6)
	box(Vector3(0, y + 3.05, 24.15), Vector3(7.4, 0.3, 3.7), "wood")
	_slope(Vector3(0, y, 31.2), Vector3(0, y + 3.2, 26), 2.4, "stone")
	mirror = true
	_wall(Vector2(-4, 22), Vector2(-4, 26), y, y + 6.2, "stone", [[2.2, 1.4, 4.3, 5.5]], 0.6)
	_wall(Vector2(-4, 26), Vector2(-4, 30), y, y + 2.4, "stone", [], 0.6)
	box(Vector3(-3.0, y + 0.45, 30.2), Vector3(2.6, 0.9, 0.6), "stone")
	_rock(-5.6, 31.5, Vector3(1.6, 1.0, 1.4), 30, y)

	# South crest: the radio mast, seen from everywhere, and its equipment hut.
	mirror = false
	box(Vector3(0, y + 0.2, -22), Vector3(7, 0.4, 7), "concrete")
	box(Vector3(0, y + 12.4, -22), Vector3(0.7, 24, 0.7), "dark")
	box(Vector3(0, y + 4.0, -22), Vector3(5.6, 0.25, 5.6), "dark")
	box(Vector3(0, y + 1.3, -34), Vector3(4.6, 2.6, 3.0), "concrete")
	box(Vector3(0, y + 2.7, -34), Vector3(5.2, 0.2, 3.6), "slate")
	mirror = true
	box(Vector3(-2.6, y + 2.15, -19.4), Vector3(0.45, 3.5, 0.45), "dark")
	box(Vector3(-2.6, y + 2.15, -24.6), Vector3(0.45, 3.5, 0.45), "dark")
	box(Vector3(-2.2, y + 0.95, -22), Vector3(1.0, 1.1, 2.2), "teal")


# ------------------------------------------------------------------ the hamlet

func _hamlet() -> void:
	# One street (z 68..76) from base to base, with a square where the ridge
	# path comes down. Houses north and south of it, the chapel on the square.
	mirror = false
	box(Vector3(0, 0.03, 72), Vector3(217, 0.06, 6), "road")
	_chapel()
	_cart(0.5, 73.6, 12)
	# The well in the middle of the square.
	box(Vector3(0, 0.5, 61), Vector3(2.6, 1.0, 2.6), "stone")
	box(Vector3(0, 2.75, 61), Vector3(3.2, 0.3, 3.2), "roof")
	mirror = true
	box(Vector3(-1.1, 1.8, 61), Vector3(0.25, 1.6, 0.25), "wood")
	_inn()
	_stair_house()
	_cottage()
	_workshop()

	# Cover in the street and the square.
	_cart(-34.5, 70.2, 20)
	_crates(-12, 75.2, 10)
	_low_wall(Vector2(-13, 54.5), Vector2(-13, 59))
	_low_wall(Vector2(-9.5, 66.5), Vector2(-5.5, 66.5))
	_cart(-8, 57, -30)
	# The garden between the inn and the chapel.
	_low_wall(Vector2(-18.4, 77.6), Vector2(-12.5, 77.6))
	_tree(-11.5, 83.5)
	_hay(-15.5, 86.5, 8)
	# Behind the north row, under the cliff.
	_crates(-34.5, 91.5, 90)
	_rock(-52, 90.5, Vector3(3.0, 1.8, 2.4), 20)
	# The west end of the street.
	_low_wall(Vector2(-55, 77.2), Vector2(-49.5, 77.2))
	_tree(-52, 83)
	_crates(-49.5, 69.5, -15)
	# Back yards between the south row and the ridge.
	_low_wall(Vector2(-33, 53), Vector2(-26, 53))
	_tree(-31, 49)
	_low_wall(Vector2(-47, 52), Vector2(-40, 52))
	_hay(-21, 51.5, -12)
	_rock(-12.5, 51.5, Vector3(2.6, 1.5, 2.0), 30)


func _chapel() -> void:
	# x -5.5..5.5, z 78..88. A door onto the square and one in each side wall.
	mirror = false
	box(Vector3(0, 0.03, 83), Vector3(11, 0.06, 10), "concrete")
	_wall(Vector2(-5.5, 78), Vector2(5.5, 78), 0, 5.5, "stone", [[5.5, 2.4, 0, 3.0]], 0.5)
	_wall(Vector2(-5.5, 88), Vector2(5.5, 88), 0, 5.5, "stone", [], 0.5)
	for sx: float in [-5.5, 5.5]:
		_wall(Vector2(sx, 78), Vector2(sx, 88), 0, 5.5, "stone", [[3, 1.2, 1.2, 4.0], [7.2, 2.0, 0, 2.4]], 0.5)
	box(Vector3(0, 5.6, 83), Vector3(11, 0.2, 10), "wood")
	_gable_roof(-5.5, 5.5, 78, 88, 5.7, 3.2, "slate", "stone", false)
	# The bell tower stands against the cliff.
	box(Vector3(0, 7.5, 91.2), Vector3(5, 15, 6), "stone")
	box(Vector3(0, 15.3, 91.2), Vector3(5.8, 0.6, 6.8), "slate")
	box(Vector3(0, 16.4, 91.2), Vector3(3, 1.6, 3.6), "slate")
	box(Vector3(0, 0.55, 86.4), Vector3(2.4, 1.1, 1.0), "stone")
	mirror = true
	for z: float in [80.2, 82.2]:
		box(Vector3(-2.9, 0.45, z), Vector3(3.2, 0.9, 0.6), "wood")


func _inn() -> void:
	# Two storeys, x -31..-19, z 78..88. Doors to the street, the alley and the
	# garden; the stairs run up the back wall.
	var c := "orange_wall"
	box(Vector3(-25, 0.03, 83), Vector3(12, 0.06, 10), "wood")
	_wall(Vector2(-31, 78), Vector2(-19, 78), 0, 3.3, c, [[6, 2.0, 0, 2.4], [9.5, 1.8, 1.0, 2.2]])
	_wall(Vector2(-31, 88), Vector2(-19, 88), 0, 6.1, c)
	_wall(Vector2(-31, 78), Vector2(-31, 88), 0, 3.3, c, [[3, 2.0, 0, 2.4]])
	_wall(Vector2(-19, 78), Vector2(-19, 88), 0, 3.3, c, [[4, 2.0, 0, 2.4]])
	# Upper floor, with a well for the stairs.
	box(Vector3(-25, 3.15, 81.9), Vector3(12, 0.3, 7.8), "wood")
	box(Vector3(-30.05, 3.15, 86.9), Vector3(1.9, 0.3, 2.2), "wood")
	box(Vector3(-21.25, 3.15, 86.9), Vector3(4.5, 0.3, 2.2), "wood")
	ramp(Vector3(-23.5, 0, 86.8), Vector3(-29.1, 3.3, 86.8), 2.0, "wood")
	box(Vector3(-27, 0.55, 81), Vector3(3.6, 1.1, 0.8), "wood")
	_wall(Vector2(-31, 78), Vector2(-19, 78), 3.3, 6.1, c, [[6, 4.0, 1.0, 2.8]])
	_wall(Vector2(-31, 78), Vector2(-31, 88), 3.3, 6.1, c, [[4, 1.8, 1.0, 2.8]])
	_wall(Vector2(-19, 78), Vector2(-19, 88), 3.3, 6.1, c, [[4, 1.8, 1.0, 2.8]])
	box(Vector3(-25, 6.2, 83), Vector3(12, 0.2, 10), "wood")
	_gable_roof(-31, -19, 78, 88, 6.3, 2.4, "roof", c)


func _stair_house() -> void:
	# Two storeys, x -27..-16, z 56..66. Stone steps up the outside of the west
	# wall; the upstairs windows look south at the ridge.
	var c := "orange_wall"
	box(Vector3(-21.5, 0.03, 61), Vector3(11, 0.06, 10), "wood")
	_wall(Vector2(-27, 66), Vector2(-16, 66), 0, 3.3, c, [[5.5, 2.0, 0, 2.4], [9, 1.6, 1.0, 2.2]])
	_wall(Vector2(-27, 56), Vector2(-16, 56), 0, 3.3, c, [[8, 2.0, 0, 2.4]])
	_wall(Vector2(-27, 56), Vector2(-27, 66), 0, 3.3, c)
	_wall(Vector2(-16, 56), Vector2(-16, 66), 0, 3.3, c, [[5, 1.6, 1.0, 2.2]])
	box(Vector3(-21.5, 3.15, 61), Vector3(11, 0.3, 10), "wood")
	_wall(Vector2(-27, 66), Vector2(-16, 66), 3.3, 6.1, c, [[5.5, 1.8, 1.0, 2.8]])
	_wall(Vector2(-27, 56), Vector2(-16, 56), 3.3, 6.1, c, [[5.5, 4.0, 1.0, 2.8]])
	_wall(Vector2(-27, 56), Vector2(-27, 66), 3.3, 6.1, c, [[2.3, 2.0, 0, 2.8]])
	_wall(Vector2(-16, 56), Vector2(-16, 66), 3.3, 6.1, c, [[5, 1.8, 1.0, 2.8]])
	box(Vector3(-21.5, 6.2, 61), Vector3(11, 0.2, 10), "wood")
	_gable_roof(-27, -16, 56, 66, 6.3, 2.4, "roof", c)
	_slope(Vector3(-28.35, 0, 65.6), Vector3(-28.35, 3.3, 59.8), 2.3, "stone")
	box(Vector3(-28.35, 3.15, 58.3), Vector3(2.3, 0.3, 3.0), "stone")
	box(Vector3(-29.56, 3.65, 58.3), Vector3(0.12, 1.3, 3.0), "wood")


func _cottage() -> void:
	# One storey, x -47..-38, z 78..86, at the west end of the north row.
	var c := "orange_wall"
	box(Vector3(-42.5, 0.03, 82), Vector3(9, 0.06, 8), "wood")
	_wall(Vector2(-47, 78), Vector2(-38, 78), 0, 3.0, c, [[3, 2.0, 0, 2.4], [7, 1.6, 1.0, 3.0]])
	_wall(Vector2(-47, 86), Vector2(-38, 86), 0, 3.0, c)
	_wall(Vector2(-47, 78), Vector2(-47, 86), 0, 3.0, c, [[4, 1.6, 1.0, 3.0]])
	_wall(Vector2(-38, 78), Vector2(-38, 86), 0, 3.0, c, [[5, 2.0, 0, 2.4]])
	box(Vector3(-42.5, 3.1, 82), Vector3(9, 0.2, 8), "wood")
	_gable_roof(-47, -38, 78, 86, 3.2, 2.0, "roof", c)


func _workshop() -> void:
	# One storey of stone under a flat roof, x -45..-35, z 57..66, open to the street.
	box(Vector3(-40, 0.03, 61.5), Vector3(10, 0.06, 9), "concrete")
	_wall(Vector2(-45, 66), Vector2(-35, 66), 0, 3.0, "stone", [[5, 4.4, 0, 2.7]])
	_wall(Vector2(-45, 57), Vector2(-35, 57), 0, 3.0, "stone", [[7.5, 2.0, 0, 2.4]])
	_wall(Vector2(-45, 57), Vector2(-45, 66), 0, 3.0, "stone", [[4.5, 1.6, 1.0, 3.0]])
	_wall(Vector2(-35, 57), Vector2(-35, 66), 0, 3.0, "stone")
	box(Vector3(-40, 3.15, 61.5), Vector3(11, 0.3, 10), "slate")
	box(Vector3(-43.6, 0.5, 60.5), Vector3(1.0, 1.0, 3.0), "wood")
	box(Vector3(-38.5, 0.6, 63.5), Vector3(1.2, 1.2, 1.2), "wood")


# ------------------------------------------------------------------ the farm

func _farm() -> void:
	# The farm road (z -69..-63) with the yard, the barn and the houses south of it.
	mirror = false
	box(Vector3(0, 0.03, -66), Vector3(121, 0.06, 5), "road")
	_barn()
	mirror = true
	# The roads that join the farm to the hamlet, either side of the ridge.
	box(Vector3(-58, 0.03, 47), Vector3(5, 0.06, 44), "road")
	box(Vector3(-58, 0.03, -27.25), Vector3(5, 0.06, 72.5), "road")
	_farmhouse()
	_truck(-57.5, -15, 62, "mustard")
	_cart(-58.6, 45, 75)
	# Silos beside the barn.
	box(Vector3(-15.5, 5.5, -73.5), Vector3(4.4, 11, 4.4), "concrete")
	box(Vector3(-15.5, 11.3, -73.5), Vector3(3.2, 0.6, 3.2), "slate")
	# The yard wall along the road, with gates.
	_low_wall(Vector2(-41, -70.2), Vector2(-26, -70.2))
	_low_wall(Vector2(-21, -70.2), Vector2(-18.5, -70.2))
	_low_wall(Vector2(-12, -70.2), Vector2(-4.5, -70.2))
	_low_wall(Vector2(-41, -70.2), Vector2(-41, -75))
	_truck(-22.5, -76, 100, "teal")
	_hay(-6, -73.5, 15)
	_haystack(-20.5, -86, 5)
	_crates(-13.5, -91.3, 0)
	# Pens west of the farmhouse.
	_low_wall(Vector2(-53, -77), Vector2(-45.5, -77))
	_low_wall(Vector2(-53, -77), Vector2(-53, -89))
	_low_wall(Vector2(-53, -89), Vector2(-42, -89))
	_low_wall(Vector2(-42, -89), Vector2(-42, -81))
	_hay(-49, -85.5, 25)
	_poplar(-45.5, -91.5, 6.0, 0)
	# Between the road and the south end of the ridge.
	_low_wall(Vector2(-16, -61.3), Vector2(-7, -61.3))
	_hay(-20, -58.5, -15)
	_poplar(-33.5, -60.5, 6.5, 35)
	_cart(-44, -61.5, 15)
	_rock(-38, -55, Vector3(3.2, 1.9, 2.4), 25)


func _barn() -> void:
	# x -11..11, z -90..-76. Wagon doors in both ends make it a way through; a
	# ladder climbs to a hayloft along the back wall with a window at each end.
	mirror = false
	box(Vector3(0, 0.03, -83), Vector3(22, 0.06, 14), "earth")
	_wall(Vector2(-11, -76), Vector2(11, -76), 0, 6, "barn", [[5, 1.8, 1.0, 2.2], [11, 2.6, 0, 2.8], [17, 1.8, 1.0, 2.2]])
	_wall(Vector2(-11, -90), Vector2(11, -90), 0, 6, "barn")
	for sx: float in [-11.0, 11.0]:
		_wall(Vector2(sx, -90), Vector2(sx, -76), 0, 6, "barn", [[2, 1.8, 4.1, 5.3], [8.5, 5.0, 0, 4.0]])
	box(Vector3(0, 3.05, -88), Vector3(22, 0.3, 4), "wood")
	ladder(Vector3(0, 0, -85.92), 3.2, Vector3.BACK, "wood")
	box(Vector3(0, 6.1, -83), Vector3(22, 0.2, 14), "wood")
	_gable_roof(-11, 11, -90, -76, 6.2, 3.0, "slate", "barn")
	mirror = true
	box(Vector3(-5.75, 3.7, -86.06), Vector3(10.5, 1.0, 0.12), "wood")
	_hay(-7.5, -78.5, 0)
	_haystack(-4.5, -84.5, 90)
	box(Vector3(-5, 3.75, -88.6), Vector3(2.4, 1.1, 1.4), "hay")


func _farmhouse() -> void:
	# One storey, x -37..-28, z -89..-80, facing the yard.
	var c := "orange_wall"
	box(Vector3(-32.5, 0.03, -84.5), Vector3(9, 0.06, 9), "wood")
	_wall(Vector2(-37, -80), Vector2(-28, -80), 0, 3.0, c, [[2.5, 1.6, 1.0, 3.0], [6, 2.0, 0, 2.4]])
	_wall(Vector2(-37, -89), Vector2(-28, -89), 0, 3.0, c)
	_wall(Vector2(-37, -89), Vector2(-37, -80), 0, 3.0, c, [[4.5, 1.6, 1.0, 3.0]])
	_wall(Vector2(-28, -89), Vector2(-28, -80), 0, 3.0, c, [[4.5, 2.0, 0, 2.4]])
	box(Vector3(-32.5, 3.1, -84.5), Vector3(9, 0.2, 9), "wood")
	_gable_roof(-37, -28, -89, -80, 3.2, 2.0, "roof", c, false)


# ------------------------------------------------------------------ the fields

func _lane_and_orchard() -> void:
	# North-west: the lane from the base to the hamlet runs between hedges,
	# with a ruin and rough ground north of it and an orchard south of it.
	mirror = true
	_hedge(Vector2(-106, 77.2), Vector2(-93, 77.2))
	_hedge(Vector2(-87, 77.2), Vector2(-72, 77.2))
	_hedge(Vector2(-66, 77.2), Vector2(-61, 77.2))
	_hedge(Vector2(-106, 66.8), Vector2(-99, 66.8))
	_hedge(Vector2(-94, 66.8), Vector2(-80, 66.8))
	_hedge(Vector2(-75, 66.8), Vector2(-62, 66.8))
	_truck(-98, 73.4, 14)
	_cart(-81, 70.4, -25)
	_crates(-67, 73.6, 15)
	# The ruin: a roofless cottage.
	_wall(Vector2(-92, 81), Vector2(-84, 81), 0, 2.6, "stone", [[4, 2.0, 0, 2.6]], 0.5)
	_wall(Vector2(-92, 81), Vector2(-92, 88), 0, 3.2, "stone", [[3.5, 1.6, 1.0, 2.2]], 0.5)
	_wall(Vector2(-92, 88), Vector2(-87, 88), 0, 2.0, "stone", [], 0.5)
	_wall(Vector2(-84, 81), Vector2(-84, 84), 0, 1.4, "stone", [], 0.5)
	_rock(-85.3, 87, Vector3(2.2, 1.1, 1.6), 30)
	_poplar(-101, 86, 7.0, 20)
	_rock(-104, 81, Vector3(3.2, 1.8, 2.4), 25)
	_poplar(-77, 85.5, 6.0, 40)
	_hay(-72, 81.5, 20)
	_rock(-60, 84, Vector3(2.6, 1.5, 2.0), -20)
	# The orchard.
	_tree(-100, 36)
	_tree(-88.5, 34.5, 3.0, 3.4)
	_tree(-76, 37.5)
	_tree(-89, 46)
	_tree(-99.5, 58)
	_tree(-76, 59.5)
	_low_wall(Vector2(-95, 41), Vector2(-83, 41))
	_cart(-82.5, 53, 40)
	_hay(-94.5, 52.5, 10)
	_crates(-70.5, 43, 30)
	_hedge(Vector2(-104, 28.5), Vector2(-90, 28.5))
	_low_wall(Vector2(-84, 27), Vector2(-70, 27))
	_hedge(Vector2(-65.5, 29), Vector2(-65.5, 44))
	_hedge(Vector2(-65.5, 50), Vector2(-65.5, 62))
	# Between the road and the ridge: a sandbag line facing the shoulder.
	_low_wall(Vector2(-53.5, 28), Vector2(-53.5, 40))
	_low_wall(Vector2(-53.5, 48), Vector2(-53.5, 58))
	_sandbags(Vector2(-45.5, 29), Vector2(-45.5, 35))
	_sandbags(Vector2(-41.5, 24.3), Vector2(-36.5, 24.3))
	_rock(-44.5, 45.5, Vector3(3.4, 2.0, 2.6), 35)
	_rock(-42.3, 47.2, Vector3(2.0, 1.2, 1.6), -15)
	_poplar(-48.5, 42, 6.5, 30)
	_sandbags(Vector2(-39.5, 39), Vector2(-39.5, 44))


func _river_loop() -> void:
	# The ground the river bends round, west of the ridge.
	mirror = true
	# West of the bend: a rock outcrop and a few trees.
	_rock(-96, 9, Vector3(5.0, 2.6, 3.4), 20)
	_rock(-93.3, 11.6, Vector3(3.0, 1.5, 2.6), -15)
	_rock(-100.5, 19, Vector3(3.4, 1.9, 2.4), 50)
	_poplar(-88, 20.5, 7.0, 15)
	_poplar(-103, 4, 6.0, 35)
	_low_wall(Vector2(-86, 8), Vector2(-86, 15))
	box(Vector3(-98, 0.45, -1.5), Vector3(5.0, 0.9, 1.1), "bark", 10)
	_crates(-104, 13, 70)
	# Inside the bend: a wayside ruin by the road and a post that covers the bridge.
	_wall(Vector2(-70, -8), Vector2(-63, -8), 0, 3.0, "stone", [[3.5, 1.6, 1.0, 2.2]], 0.5)
	_wall(Vector2(-70, -8), Vector2(-70, -6.3), 0, 2.2, "stone", [], 0.5)
	_wall(Vector2(-63, -8), Vector2(-63, -5.5), 0, 1.5, "stone", [], 0.5)
	_rock(-65, -3, Vector3(2.0, 1.0, 1.6), 25)
	_low_wall(Vector2(-63.5, 6.5), Vector2(-63.5, 1.5))
	_sandbags(Vector2(-53, 3.5), Vector2(-48.5, 6))
	_crates(-50, -3.5, 20)
	_poplar(-47.5, -10, 6.5, 25)
	_rock(-53.5, -12.5, Vector3(3.0, 1.7, 2.2), -30)
	# At the foot of the ridge, north of the gorge.
	_rock(-30.5, 9, Vector3(2.4, 1.6, 2.0), 15)


func _south_fields() -> void:
	mirror = true
	# South of the river: rough pasture.
	_hedge(Vector2(-106, -27), Vector2(-96, -27))
	_rock(-90, -22, Vector3(3.6, 2.0, 2.6), 20)
	_poplar(-101, -35, 7.0, 10)
	_hay(-87.5, -33.5, -20)
	_rock(-66, -22, Vector3(4.5, 2.3, 3.0), 35)
	_rock(-63.4, -24.2, Vector3(2.4, 1.2, 2.0), -10)
	_poplar(-76, -25.5, 6.0, 40)
	_hedge(Vector2(-52, -22.5), Vector2(-45, -18.5))
	# Two walled fields either side of the road, haystacks inside.
	_low_wall(Vector2(-80, -34), Vector2(-74, -34))
	_low_wall(Vector2(-69, -34), Vector2(-63, -34))
	_low_wall(Vector2(-80, -58), Vector2(-63, -58))
	_low_wall(Vector2(-80, -34), Vector2(-80, -44))
	_low_wall(Vector2(-80, -49), Vector2(-80, -58))
	_low_wall(Vector2(-63, -34), Vector2(-63, -41))
	_low_wall(Vector2(-63, -47), Vector2(-63, -58))
	_haystack(-72, -42, 10)
	_hay(-75, -52.5, 30)
	_tree(-67, -51)
	_low_wall(Vector2(-53, -32), Vector2(-40, -32))
	_low_wall(Vector2(-53, -56), Vector2(-46, -56))
	_low_wall(Vector2(-53, -32), Vector2(-53, -41))
	_low_wall(Vector2(-53, -47), Vector2(-53, -56))
	_low_wall(Vector2(-40, -38), Vector2(-40, -52))
	_haystack(-46, -44.5, -8)
	_hay(-49, -37, -20)
	# The foot of the ridge.
	_sandbags(Vector2(-37, -34), Vector2(-37, -39))
	_rock(-34.5, -44, Vector3(2.6, 1.6, 2.0), 40)
	_crates(-38.5, -9.5, 30)
	_poplar(-41, -25, 6.5, 20)
	# The far south-west, between the motor pool and the pens.
	_hedge(Vector2(-78, -64.5), Vector2(-64, -64.5))
	_poplar(-72, -72, 7.0, 30)
	_haystack(-63, -80, 20)
	_hay(-78, -84, -10)
	_rock(-70, -90, Vector3(3.4, 1.9, 2.4), 15)
	_low_wall(Vector2(-57, -71), Vector2(-57, -77))


func _motor_pool() -> void:
	# A walled vehicle yard south-west of the river, x -104..-84, z -64..-42,
	# with a gate in each wall.
	mirror = true
	_wall(Vector2(-104, -42), Vector2(-84, -42), 0, 2.6, "concrete", [[10, 4.0, 0, 2.6]])
	_wall(Vector2(-104, -64), Vector2(-84, -64), 0, 2.6, "concrete", [[14, 4.0, 0, 2.6]])
	_wall(Vector2(-104, -64), Vector2(-104, -42), 0, 2.6, "concrete", [[15, 4.0, 0, 2.6]])
	_wall(Vector2(-84, -64), Vector2(-84, -42), 0, 2.6, "concrete", [[7, 4.0, 0, 2.6]])
	_truck(-98, -58.5, 0)
	_truck(-89.5, -47.5, 90, "navy")
	# Fuel shelter.
	box(Vector3(-102.3, 1.4, -45.5), Vector3(0.25, 2.8, 3.4), "dark")
	box(Vector3(-97.2, 1.4, -45.5), Vector3(0.25, 2.8, 3.4), "dark")
	box(Vector3(-99.75, 2.9, -45.5), Vector3(5.8, 0.2, 3.8), "mustard")
	box(Vector3(-100, 0.5, -44.6), Vector3(1.8, 1.0, 0.8), "rust")
	_crates(-87, -61, 90)
	box(Vector3(-94, 0.55, -52), Vector3(0.5, 1.1, 4.0), "concrete")
	# Outside the walls.
	_rock(-108, -37, Vector3(3.0, 1.8, 2.2), 30)
	_poplar(-80, -39, 6.5, 15)
	_hay(-94, -69, 12)
	_rock(-90, -80, Vector3(3.8, 2.1, 2.6), -25)
	_low_wall(Vector2(-99, -75), Vector2(-92, -75))


# ------------------------------------------------------------------ bases

func _bases() -> void:
	# Each team camps behind an earth bank 4 m high with five ways through it:
	# the lane, a gap by the orchard, the riverbed, and two gaps in the south.
	# A sandbag wall or a truck stands inside each gap so nobody can watch the
	# camp through it.
	mirror = true
	for seg: Array in [[76, 94], [28, 68], [-5, 22], [-46, -15], [-76, -52], [-94, -82]]:
		box(Vector3(-110, 1.9, (seg[0] + seg[1]) * 0.5), Vector3(3, 4.4, seg[1] - seg[0]), "heath")
	_truck(-118, 72, 82)
	box(Vector3(-118.2, 1.4, 61), Vector3(1.0, 2.8, 14), "sandbag")
	box(Vector3(-116, 1.4, 23.5), Vector3(1.0, 2.8, 19), "sandbag")
	box(Vector3(-118, 1.4, -6.5), Vector3(1.0, 2.8, 27), "sandbag")
	box(Vector3(-116, 1.4, -52), Vector3(1.0, 2.8, 16), "sandbag")
	_truck(-116.5, -79, 95, "navy")
	box(Vector3(-116.7, 1.4, -70.5), Vector3(1.0, 2.8, 10), "sandbag")
	# Walls across the camp, so it cannot be raked from end to end.
	box(Vector3(-131.5, 1.4, 59), Vector3(11, 2.8, 0.5), "concrete")
	box(Vector3(-128, 1.4, 24.5), Vector3(11, 2.8, 0.5), "concrete")
	box(Vector3(-131.5, 1.4, -24), Vector3(11, 2.8, 0.5), "concrete")
	box(Vector3(-128, 1.4, -52), Vector3(11, 2.8, 0.5), "concrete")
	# Tents, stores and a team flag by each group of spawn points.
	for z: float in [44.0, 10.0, -64.0]:
		_tent(-134.5, z)
		box(Vector3(-119.5, 3.0, z), Vector3(0.2, 6.0, 0.2), "dark")
		box(Vector3(-119.5, 5.2, z + 0.9), Vector3(0.08, 1.2, 1.6), "orange")
	_crates(-120, 34, 20)
	_crates(-120, -73, 110)
	box(Vector3(-135, 0.7, -12), Vector3(2.0, 1.4, 4.0), "wood")
	box(Vector3(-135, 0.7, 84), Vector3(2.0, 1.4, 4.0), "wood")


# ------------------------------------------------------------------ boundary

func _boundary() -> void:
	# A cliff all the way round, too high to climb, with crags against it.
	mirror = false
	box(Vector3(0, 5.5, 94.6), Vector3(282, 17, 1.2), "cliff")
	box(Vector3(0, 5.5, -94.6), Vector3(282, 17, 1.2), "cliff")
	mirror = true
	box(Vector3(-139.6, 5.5, 0), Vector3(1.2, 17, 190), "cliff")
	# Crags inside the wall.
	_crag(-126, 92.5, 18, 7.5, 6, 6)
	_crag(-70, 93.2, 16, 8.0, 4, 4)
	_crag(-124, -92.5, 16, 6.5, 6, -7)
	_crag(-88, -93, 18, 8.5, 4.5, 5)
	_crag(-138, 66, 5, 6.5, 16, 5)
	_crag(-138.3, 22, 4.5, 8.5, 20, -4)
	_crag(-138.2, -78, 5, 7.5, 18, -5)
	# Higher ground behind it, for a skyline.
	box(Vector3(-84, 8.5, 98.5), Vector3(70, 23, 7), "cliff", 2)
	box(Vector3(-70, 7.5, -98.5), Vector3(80, 21, 7), "cliff", -2)
	box(Vector3(-143.5, 8, 20), Vector3(7, 22, 90), "cliff", 2)
	mirror = false
	box(Vector3(0, 8.5, 98.5), Vector3(40, 23, 7), "cliff")
	box(Vector3(0, 8, -98.5), Vector3(30, 22, 7), "cliff")


func _crag(x: float, z: float, sx: float, height: float, sz: float, yaw_deg: float) -> void:
	box(Vector3(x, height * 0.5 - 0.3, z), Vector3(sx, height, sz), "rock", yaw_deg)


# ------------------------------------------------------------------ mood

## A clear, bright afternoon: long shadows that reach across the fields and
## only a little haze, so the far side of the valley can be seen.
func build_environment() -> void:
	var l := DayLight.new()
	l.own_hour = 14.9
	# From the south-west, so the hamlet street and the north cliff are lit.
	l.sun_angles = Vector3(-44.0, -150.0, 0.0)
	l.sun_color = Color(1.0, 0.95, 0.86)
	l.sun_energy = 0.76
	l.sky_top = Color(0.2, 0.42, 0.74)
	l.sky_horizon = Color(0.74, 0.83, 0.9)
	l.ground_bottom = Color(0.3, 0.3, 0.27)
	l.sun_glow = 10.0
	# Half sky, half a warm grey: all-sky ambient turns every shadow blue.
	l.ambient_color = Color(0.86, 0.8, 0.7)
	l.ambient_sky = 0.5
	l.fog_color = Color(0.76, 0.83, 0.88)
	l.fog_density = 0.0007
	l.shadow_distance = 170.0
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 0.8
	add_light(l)
	# At night there are lamps where people live: over the well, in the chapel
	# and the barn, by the doors of the inns and the farmhouses, in the workshops.
	var warm := Color(1.0, 0.76, 0.46)
	l.add_lamp(Vector3(0, 2.45, 61), 12.0, 0.0, 1.4, warm, Vector3(0.25, 0.25, 0.25))
	l.add_lamp(Vector3(0, 5.3, 82), 13.0, 0.0, 1.5, warm, Vector3(0.4, 0.2, 0.4))
	l.add_lamp(Vector3(0, 5.8, -81), 17.0, 0.0, 1.7, warm, Vector3(0.6, 0.2, 0.6))
	for side: float in [-1.0, 1.0]:
		l.add_lamp(Vector3(25 * side, 2.8, 77.6), 15.0, 0.0, 1.6, warm, Vector3(0.3, 0.3, 0.2))
		l.add_lamp(Vector3(40 * side, 2.85, 61.5), 13.0, 0.0, 1.4, warm, Vector3(0.5, 0.15, 0.5))
		l.add_lamp(Vector3(27.6 * side, 2.7, -84.5), 13.0, 0.0, 1.4, warm, Vector3(0.2, 0.3, 0.3))
