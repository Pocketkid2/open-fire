extends PropMap
## Vespers: a cathedral and its close, on a low hill in a walled town at sunset.
##
## 320 x 251 m, a mirror image of itself in the plane x = 0: the west half is
## described here. Orange comes in outside the west gate of the town, Blue outside
## the east gate. North (+Z) and south are different places, which is how players
## tell where they are:
##
##   middle     the cathedral, 111 m long from its great door in the north to the
##              apse in the south, so that both teams come at it from the side
##   under it   the crypt, with stairs in the choir aisles and behind the altar, and
##              two passages out to the tombs in the graveyard
##   beside it  the cloister, with the chapter house, the library and the refectory
##              round it, a green, and the bishop's palace
##   north      the parvis, the tithe barn, a brewery
##   south      the graveyard, the orchard and the herb garden
##   the town   a market street of narrow houses, a market hall, a timber yard; and
##              the yard of the masons who restore the cathedral, a bell-founder's
##              workshop and a vineyard
##   round it   the town wall, with a walk on top from tower to tower, a gatehouse
##              and four posterns on each side
##
## Heights: the town 0, the close 3, the crypt -1.35. In the close there is an upper
## level at 7 (the roof of the cloister, the library, the refectory, the palace),
## with bridges to the galleries over the aisles at 8.35. In the crossing a walk runs
## round at 12.75, and ladders go on up to the bells at 20.35.

const HILL := 3.0
const FLOOR := HILL + 0.15 ## of everything in the close
const UPPER := FLOOR + 3.9
const GALLERY := FLOOR + 5.2
const EAVES := 12.35 ## under the roofs of the aisles
const WALK := 12.75 ## round the crossing
const VAULT := 16.75 ## of nave, choir and transepts
const BELFRY := 20.35
const CRYPT := -1.35
const GRAVES := 2.0
const TOWN := 0.15 ## floors in the town
const WALL := 5.0 ## the walk on the town wall

## The cathedral: the lines of its piers and the outsides of its walls.
const PIERS := 8.0
const AISLE := 17.5
const ARM := 27.0
const NORTH := 56.0
const APSE := -38.0
const BAY := 6.0

const PLOTS := [
	[-119, 70, 84, 126, 0.0, 4],
	[-119, 70, -126, -99, 0.0, 4],
	[-119, -70, -126, 126, 0.0, 4],
	[-70, 70, -62, 78, HILL, 8],
	[-46, 46, -97, -68, GRAVES, 6],
	[-146, -123, -36, 36, -0.12, 5],
	[-164, -148, -33, 33, -0.6, 3],
]
const STAINED := [GlassPane.RED, GlassPane.AMBER, GlassPane.VIOLET, GlassPane.GREEN, GlassPane.AMBER]


func build() -> void:
	display_name = "Vespers"
	twin = MIRRORED
	twin_colors = {"orange": "blue"}
	edges(-160, 160, -125.6, 125.6, -12.0)
	_ground()
	_base()
	_fields()
	_town_wall()
	_gatehouse()
	_square()
	_street()
	_market_hall()
	_timber_yard()
	_brewery()
	_barn()
	_masons()
	_foundry()
	_vineyard()
	_cathedral()
	_furnish()
	_crossing()
	_crypt()
	_cloister()
	_chapter_house()
	_library()
	_refectory()
	_palace()
	_close()
	_graveyard()
	_orchard()
	_beyond()
	_places()

	# The last hour of a warm day, with the sun low in the west-south-west.
	mood = DayLight.new()
	mood.own_hour = 17.4
	mood.sun_angles = Vector3(-25.0, -115.0, 0.0)
	mood.sun_color = Color(1.0, 0.82, 0.6)
	mood.sun_energy = 0.95
	mood.sky_top = Color(0.22, 0.34, 0.6)
	mood.sky_horizon = Color(1.0, 0.66, 0.42)
	mood.ground_bottom = Color(0.74, 0.53, 0.42)
	mood.ambient_color = Color(0.82, 0.74, 0.78)
	mood.ambient_energy = 0.92
	mood.ambient_sky = 0.4
	mood.fog_color = Color(0.93, 0.68, 0.5)
	mood.fog_density = 0.0014
	mood.shadow_distance = 72.0
	mood.shadow_layers = 2
	mood.shadow_bias = 0.07
	mood.shadow_normal_bias = 2.0


# ------------------------------------------------------------------ the ground

func _height(x: float, z: float) -> float:
	var y := 0.5 * sin(x * 0.11 + 1.0) * sin(z * 0.075) + 0.2 * sin(z * 0.19 + x * 0.05)
	if z < -62.0 and x > -70.0:
		y = 0.25 * sin(x * 0.13) * sin(z * 0.17)
	y = levelled(y, x, z, PLOTS)
	# Hills behind the roofs of the town.
	y = lerpf(y, 17.0 + 5.0 * sin(x * 0.05 + z * 0.02), smoothstep(150.0, 176.0, absf(z)))
	if absf(z) > 33.0 or x < -164.0:
		y = lerpf(y, 12.0 + 4.0 * sin(z * 0.06), smoothstep(-164.0, -186.0, x))
	return y


func _color(place: Vector3, _up: Vector3) -> String:
	var x := place.x
	var z := place.z
	if absf(z) > 126.0 or x < -161.0:
		return "meadow"
	if x < -116.0:
		if absf(z) < 4.0 or beyond(x, z, -148, -120, -36, 36) == 0.0:
			return "gravel"
		return "meadow" if z > 0.0 else "grass"
	# The town. All of these are on the lines between the triangles, 4 m apart.
	if x < -76.0:
		if z > -16.0 and z < 88.0:
			return "cobble"
		if z >= 88.0:
			return "dirt" if x > -108.0 else "grass"
		if z > -64.0:
			return "gravel"
		return "dirt" if z > -100.0 else "earth"
	if absf(z) < 4.0 and x < -24.0:
		return "cobble"
	# The close.
	if z > 56.0 and z < 80.0 and x > -60.0:
		return "paving" if absf(x) < 28.0 else "gravel"
	if z >= 84.0:
		return "cobble" if z < 92.0 else ("dirt" if x < -60.0 or (z < 116.0 and x < -28.0) else "grass")
	if beyond(x, z, -24, 24, -60, 60) == 0.0:
		return "gravel"
	if z < -60.0:
		if absf(x) < 4.0 and z > -100.0 or absf(z + 100.0) < 4.0 or absf(x + 26.0) < 2.0 and z > -100.0:
			return "gravel"
		return "earth" if beyond(x, z, -68, -44, -124, -104) == 0.0 else "grass"
	return "lawn"


func _ground() -> void:
	paint("cobble", Color(0.26, 0.235, 0.21), Surface.GROUND)
	paint("lawn", Color(0.12, 0.25, 0.05), Surface.GROUND)
	paint("earth", Color(0.19, 0.12, 0.07), Surface.GROUND)
	paint("copper", Color(0.012, 0.18, 0.155), Surface.METAL)
	terrain(-200, 200, -180, 180, 4.0, _height, _color, [], [
		[-11.3, -9.2, -21.0, -14.2],
		[-1.1, 1.1, -45.2, -38.4],
		[-10.5, -7.5, -73.4, -68.8],
	])


# ------------------------------------------------------------------ things in one piece

## Many blocks as one body, which is all the physics have to keep track of: there is
## more in this town than there can be bodies. Each of `parts` is [where its middle is
## from `place`, as a Vector3 or a Transform3D, size, colour, skin], where a skin of 0
## is solid, as for hollow(). LOOKS is only there to be seen, and of FACE there is no
## more than its side at +Z.
const LOOKS := -1.0
const FACE := -2.0

func _piece(place: Transform3D, parts: Array) -> void:
	_add_piece(place, parts, false)
	if _twinned(place.origin):
		_add_piece(_other_place(place), parts, true)


func _add_piece(place: Transform3D, parts: Array, flip: bool) -> void:
	const FLIP := Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3.BACK)
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.transform = place
	var made := PackedFloat32Array()
	var faces := {}
	for p: Array in parts:
		var here: Transform3D = p[0] if p[0] is Transform3D else Transform3D(Basis.IDENTITY, p[0])
		if flip:
			here = Transform3D(FLIP * here.basis * FLIP, FLIP * here.origin)
		var color: String = twin_colors.get(p[2], p[2]) if flip else p[2]
		if p[3] >= 0.0:
			var shape := BoxShape3D.new()
			shape.size = p[1]
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.transform = here
			body.add_child(cs)
			body.collision_layer = MoveProbe.WORLD_MASK
			made.append(made_of[color])
			made.append(p[3])
		if visual:
			var unit := _box_shape(31 if p[3] == FACE else 0)
			if not faces.has(color):
				faces[color] = [PackedVector3Array(), PackedVector3Array()]
			faces[color][0].append_array(here * Transform3D(Basis.from_scale(p[1]), Vector3.ZERO) * (unit[0] as PackedVector3Array))
			faces[color][1].append_array(Transform3D(here.basis, Vector3.ZERO) * (unit[1] as PackedVector3Array))
	Surface.dress(body, made)
	for color: String in faces:
		var mi := MeshInstance3D.new()
		mi.mesh = ArrayMesh.new() if merged else _quads(faces[color][0], faces[color][1])
		mi.material_override = _material(color)
		_stair_shapes[mi.mesh] = faces[color]
		body.add_child(mi)
		_stairs_drawn.append(mi)
	_geometry.add_child(body)
	if overhead:
		_overhead.append(body)


func _skin_of(color: String) -> float:
	return BOARD if made_of.get(color, 0) == Surface.WOOD else TIN


# What the kit has of these comes in many bodies each.

func crates(x: float, y: float, z: float, yaw := 0.0, tall := true) -> void:
	var parts := []
	for c: Array in [[Vector3(-0.62, 0, 0), 1.15, 1.15, 3.0, "wood"], [Vector3(0.6, 0, 0.12), 1.1, 1.1, -6.0, "plank"], [Vector3(-0.5, 1.15, 0.05), 0.9, 0.85, 12.0, "plank"]]:
		if c[0].y > 0.0 and not tall:
			continue
		var here := at(c[0].x, c[0].y, c[0].z, c[3])
		parts.append([here * at(0, c[2] * 0.5, 0), Vector3(c[1], c[2], c[1]), c[4], BOARD])
		parts.append([here * at(0, c[2] - 0.04, 0), Vector3(c[1] + 0.03, 0.1, c[1] + 0.03), "timber", LOOKS])
	_piece(at(x, y, z, yaw), parts)


func rack(x: float, y: float, z: float, long: float, yaw := 0.0, high := 3.0, deep := 1.0, color := "orange", levels := 3) -> void:
	var parts := []
	var n := maxi(roundi(long / 2.6), 1)
	for i in n + 1:
		for s: float in [-1.0, 1.0]:
			parts.append([Vector3(-long * 0.5 + i * long / n, high * 0.5, s * (deep * 0.5 - 0.05)), Vector3(0.09, high, 0.09), color, 0.004])
	for l in levels:
		var h := 0.12 + l * (high - 0.1) / levels
		parts.append([Vector3(0, h, 0), Vector3(long - 0.02, 0.06, deep), "plank", 0.0])
		var i := 0
		var from := -long * 0.5 + 0.25
		while from < long * 0.5 - 0.9:
			var pick := fposmod(sin((x + from) * 12.9 + (z + l) * 78.2) * 437.5, 1.0)
			var wide := 0.7 + pick * 0.7
			if pick > 0.22 and from + wide < long * 0.5 - 0.1:
				var tall := minf((high - 0.1) / levels - 0.24, 0.45 + 0.6 * fposmod(pick * 7.3, 1.0))
				parts.append([Vector3(from + wide * 0.5, h + 0.03 + tall * 0.5, 0), Vector3(wide, tall, deep * 0.86), ["wood", "plank", "wood", "timber"][i % 4], BOARD])
			from += wide + 0.14
			i += 1
	_piece(at(x, y, z, yaw), parts)


func bench(x: float, y: float, z: float, yaw := 0.0, long := 2.0) -> void:
	var parts := [
		[Vector3(0, 0.42, 0), Vector3(long, 0.07, 0.44), "plank", 0.0],
		[Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.78, -0.26)), Vector3(long, 0.36, 0.05), "plank", 0.0]]
	for end: float in [-1.0, 1.0]:
		parts.append([Vector3(end * (long * 0.5 - 0.2), 0.2, -0.02), Vector3(0.08, 0.4, 0.4), "dark", 0.0])
	_piece(at(x, y, z, yaw), parts)


func table(x: float, y: float, z: float, long: float, yaw := 0.0, wide := 0.9) -> void:
	var parts := [[Vector3(0, 0.8, 0), Vector3(long, 0.06, wide), "plank", 0.0]]
	for sx: float in [-1.0, 1.0]:
		parts.append([Vector3(sx * (long * 0.5 - 0.15), 0.385, 0), Vector3(0.08, 0.77, wide - 0.2), "timber", 0.0])
	_piece(at(x, y, z, yaw), parts)


func counter(x: float, y: float, z: float, long: float, yaw := 0.0, color := "wood", high := 0.95, deep := 0.7) -> void:
	_piece(at(x, y, z, yaw), [
		[Vector3(0, high * 0.5 - 0.02, 0), Vector3(long, high - 0.04, deep), color, _skin_of(color)],
		[Vector3(0, high - 0.02, 0), Vector3(long + 0.08, 0.05, deep + 0.08), "timber" if _skin_of(color) == BOARD else "black", LOOKS]])


func lockers(x: float, y: float, z: float, long: float, yaw := 0.0, color := "teal", high := 2.0, deep := 0.55) -> void:
	var parts := [[Vector3(0, high * 0.5, 0), Vector3(long, high, deep), color, TIN]]
	var n := maxi(roundi(long / 0.6), 1)
	for i in n - 1:
		parts.append([Vector3(-long * 0.5 + (i + 1) * long / n, high * 0.5, 0), Vector3(0.03, high - 0.1, deep + 0.02), "black", FACE])
	_piece(at(x, y, z, yaw), parts)


func machine(x: float, y: float, z: float, wide: float, high: float, deep: float, yaw := 0.0, color := "green") -> void:
	_piece(at(x, y, z, yaw), [
		[Vector3(0, high * 0.5, 0), Vector3(wide, high, deep), color, SHED],
		[Vector3(0, 0.08, 0), Vector3(wide + 0.06, 0.16, deep + 0.06), "black", LOOKS],
		[Vector3(-wide * 0.2, high * 0.66, deep * 0.5), Vector3(wide * 0.4, high * 0.3, 0.05), "dark", FACE],
		[Vector3(wide * 0.28, high * 0.6, deep * 0.5), Vector3(wide * 0.24, high * 0.4, 0.04), "black", FACE]])


func stall(x: float, y: float, z: float, yaw := 0.0, color := "red", long := 3.0) -> void:
	var parts := [[Vector3(0, 0.46, 0.55), Vector3(long, 0.92, 0.7), "plank", BOARD]]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append([Vector3(sx * long * 0.5, 1.2, sz), Vector3(0.08, 2.4, 0.08), "steel", TIN])
	for i in 3:
		parts.append([Vector3((i - 1) * long * 0.3, 1.02, 0.55), Vector3(long * 0.24, 0.2, 0.5), ["orange", "green", "yellow"][i], LOOKS])
	_piece(at(x, y, z, yaw), parts)
	overhead = true
	_piece(at(x, y, z, yaw), [[Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 2.5, 0.1)), Vector3(long + 0.5, 0.06, 2.7), color, 0.003]])
	overhead = false


func detail_ring(x: float, y: float, z: float, r: float, high: float, sides: int, color: String) -> void:
	_piece(at(x, y, z), _ring_of(r, 0.0, high, sides, color))


func _ring_of(r: float, up: float, high: float, sides: int, color: String) -> Array:
	var wide := 2.0 * r * tan(PI / sides) + 0.01
	var parts := []
	for i in sides:
		var turn := TAU * i / sides
		parts.append([Transform3D(Basis(Vector3.UP, turn), Vector3(sin(turn) * r, up, cos(turn) * r)), Vector3(wide, high, 0.03), color, FACE])
	return parts


# ------------------------------------------------------------------ stonework

## The stone in the head of an opening `wide` metres across that comes to a point at
## its top: two wedges, `tall` metres high, in the plane X-Y of `place`, which is the
## middle of its head.
func _point(place: Transform3D, wide: float, tall: float, thick: float, color: String) -> void:
	for s: float in [-0.5, 0.5]:
		extrude(place, [Vector2(s * wide, -tall), Vector2(0.0, 0.0), Vector2(s * wide, 0.0)], thick, color)


## Coloured glass in lead, in an opening whose middle is at `place`, facing +Z.
func _stained(place: Transform3D, wide: float, high: float, cols: int, rows: int, pick: int) -> void:
	for c in cols:
		for r in rows:
			var edge := c == 0 or c == cols - 1 or r == 0 or r == rows - 1
			tint = STAINED[posmod(pick + (0 if edge else 1) + (c + r) % 2 * 2, STAINED.size())]
			pane(place * at((c + 0.5) * wide / cols - wide * 0.5, (r + 0.5) * high / rows - high * 0.5, 0), Vector3(wide / cols - 0.02, high / rows - 0.02, 0.04))
	tint = GlassPane.CLEAR
	var lead := []
	for c in range(1, cols):
		lead.append([Vector3(c * wide / cols - wide * 0.5, 0, 0), Vector3(0.09, high, 0.1), "black", LOOKS])
	for r in range(1, rows):
		lead.append([Vector3(0, r * high / rows - high * 0.5, 0), Vector3(wide, 0.07, 0.08), "black", LOOKS])
	_piece(place, lead)


## A wall with church windows: `mids` are their middles, `doors` are other openings.
func _church_wall(along_x: bool, line: float, a0: float, a1: float, y: float, high: float, color: String, mids: Array, wide: float, sill: float, head: float, grid: Vector2i, doors: Array = [], thick := 1.0) -> void:
	var openings: Array = mids.map(func(m: float) -> Array: return gap(m, wide, head, sill)) + doors
	_wall(along_x, line, a0, a1, y, y + high, color, openings, thick, "")
	for m: float in mids:
		var place := at(m, y, line) if along_x else at(line, y, m, 90)
		_point(place * at(0, head, 0), wide, minf(wide * 0.5, 1.6), thick, color)
		_stained(place * at(0, (sill + head) * 0.5, 0), wide, head - sill, grid.x, grid.y, roundi(m + y))


## Piers and pointed arches along Z at `x`, one floor of them: `n` bays from `z0`.
func _arcade(x: float, z0: float, n: int, spring: float, top: float) -> void:
	for i in n:
		var middle := z0 + (i + 0.5) * BAY
		fill(x - 0.6, x + 0.6, top - 0.8, top, middle - BAY * 0.5, middle + BAY * 0.5, "pale")
		_point(at(x, top - 0.8, middle, 90), BAY - 1.5, top - 0.8 - spring, 1.0, "pale")


## A solid railing of wood along the edge of a floor, from `a` to `b`.
func _rail(a: Vector3, b: Vector3, high := 1.0) -> void:
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	var middle := (a + b) * 0.5
	var long := a.distance_to(b)
	_piece(at(middle.x, middle.y, middle.z, yaw), [
		[Vector3(0, high * 0.5, 0), Vector3(0.07, high, long), "plank", 0.0],
		[Vector3(0, high, 0), Vector3(0.16, 0.08, long), "timber", LOOKS]])


## A wall of `wide` by `high` with one opening in it, in blocks: its outside is the
## plane Z = 0 of `place`, whose origin is the middle of its foot, and the inside is
## at -Z.
func _facet(place: Transform3D, wide: float, high: float, thick: float, color: String, opening: float, sill: float, head: float) -> void:
	_piece(place, _framed(Transform3D.IDENTITY, wide, high, thick, color, opening, sill, head))


func _framed(here: Transform3D, wide: float, high: float, thick: float, color: String, opening: float, sill: float, head: float) -> Array:
	var post := (wide - opening) * 0.5
	var parts := []
	for s: float in [-1.0, 1.0]:
		parts.append([here * at(s * (opening + post) * 0.5, high * 0.5, -thick * 0.5), Vector3(post, high, thick), color, 0.0])
	if high - head > 0.01:
		parts.append([here * at(0, (high + head) * 0.5, -thick * 0.5), Vector3(opening, high - head, thick), color, 0.0])
	if sill > 0.01:
		parts.append([here * at(0, sill * 0.5, -thick * 0.5), Vector3(opening, sill, thick), color, 0.0])
	return parts


## Eight walls round (x, z), `r` metres from the middle to the outside of each. They
## are counted from the north one (0) by way of the east (2). `doors` says which have
## a doorway, `blind` which have nothing. The others have a window.
func _octagon(x: float, y: float, z: float, r: float, high: float, thick: float, color: String, doors: Array, wide: float, sill: float, head: float, grid := Vector2i.ZERO, blind: Array = []) -> void:
	var side := 2.0 * r * tan(PI / 8.0)
	var parts := []
	for i in 8:
		var place := at(0, 0, 0, i * 45.0) * at(0, 0, r)
		if doors.has(i):
			parts.append_array(_framed(place, side, high, thick, color, 1.9, 0.0, 2.4))
		elif blind.has(i):
			parts.append([place * at(0, high * 0.5, -thick * 0.5), Vector3(side, high, thick), color, 0.0])
		else:
			parts.append_array(_framed(place, side, high, thick, color, wide, sill, head))
			if grid != Vector2i.ZERO:
				_stained(at(x, y, z) * place * at(0, (sill + head) * 0.5, -thick * 0.5), wide, head - sill, grid.x, grid.y, i * 2)
	_piece(at(x, y, z), parts)


## A floor in the shape given by its corners (x, z), convex.
func _floor(corners: Array, top: float, color: String, thick: float) -> void:
	var middle := Vector2.ZERO
	for p: Vector2 in corners:
		middle += p / corners.size()
	if absf(middle.x) < 0.01:
		middle.x = 0.0
	extrude(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(middle.x, top - thick * 0.5, middle.y)),
			corners.map(func(p: Vector2) -> Vector2: return Vector2(p.x - middle.x, middle.y - p.y)), thick, color)


# ------------------------------------------------------------------ the bases

func _base() -> void:
	hall(-160, -144, -30, 30, 5.0,
			[door(-21, 3.0, 2.8), door(1, 3.4, 2.8), door(20, 3.0, 2.8)],
			[door(-10, 3.0, 2.8), door(11, 3.0, 2.8)],
			{"wall": "concrete", "inner": "cement", "floor": "tiles", "roof": "steel", "trim": "orange"})
	for z in [-26.0, -18.0, -3.0, 4.0, 18.0, 26.0]:
		lockers(-159.6, 0, z, 3.0, 90.0, "orange")
	for z in [-26.4, -4.0, 6.0, 26.6]:
		bench(-149.4, 0, z, 270.0, 3.0)
	crates(-157.6, 0, 11.4, 90)
	for z in [-24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0]:
		for x in [-156.0, -152.0]:
			spawn_to(x, z, -147.0, -10.0 if z < 0.0 or (z == 0.0 and x < -153.0) else 11.0, 0.0)
	# The coach park before it, with a wall that hides each door from afar.
	for z in [-21.0, 1.0, 20.0]:
		fill(-136.6, -136.0, -0.6, 2.6, z - 3.4, z + 3.4, "concrete")
		fill(-136.7, -135.9, 2.6, 2.75, z - 3.5, z + 3.5, "orange")
	vehicle("bus", Vector3(-129.5, -0.12, -14), 24.0, "orange")
	vehicle("bus", Vector3(-127.4, -0.12, 27), 164.0, "yellow")
	vehicle("van", Vector3(-131, -0.12, 11.5), 100.0, "sky")
	vehicle("car", Vector3(-139.6, -0.12, -9.6), 4.0, "red")
	shelter(-139.8, -0.12, 11, 90)
	crates(-124.4, -0.12, 8.6, 10)
	planter(-123.4, -0.1, -7.4, 4.0, 90)
	planter(-131.0, -0.12, 4.6, 5.0, 0)
	for z in [-31.0, 31.5]:
		street_lamp(-141.6, -0.12, z, 90.0, 5.2, z < 0.0)
	street_lamp(-124.0, -0.1, 5.0, 180.0, 5.2, false)
	lookout(-140, 10, -36, -112)


# ------------------------------------------------------------------ outside the walls

func _fields() -> void:
	# What shuts them in: walls of field stone, and trees behind those.
	fill(-160.4, -114, -1.0, 2.6, 125.0, 125.6, "concrete")
	fill(-160.4, -114, -1.0, 2.6, -125.6, -125.0, "concrete")
	fill(-160.6, -160.0, -1.0, 2.6, 30.4, 125.6, "concrete")
	fill(-160.6, -160.0, -1.0, 2.6, -125.6, -30.4, "concrete")
	# North: hay, a hayshed and hedges.
	for b: Array in [[-150, 44, 20], [-146.5, 58, 70], [-138, 50, 110], [-131, 62, 10], [-124, 48, 80], [-152, 82, 40], [-141, 76, 160], [-128, 82, 60], [-134, 98, 20], [-152, 108, 130], [-122.6, 112, 50]]:
		bale(b[0], ground(b[0], b[1]), b[1], b[2])
	for h: Array in [[-150, 38, 14, 0], [-127, 40, 12, 0], [-143, 66, 16, 4], [-122, 70, 8, 90], [-134, 90, 14, -8], [-154, 94, 9, 60], [-127, 104, 10, 20], [-145, 116, 12, 0]]:
		hedge(h[0], ground(h[0], h[1]) - 0.15, h[1], h[2], h[3], 1.6, 0.9)
	hollow(SHED, func() -> void:
		wall_z(-146.0, 98, 110, 0, 3.6, "red", [door(104, 3.0, 2.6)], 0.16)
		wall_x(110.0, -145.9, -137, 0, 3.6, "red", [], 0.16))
	for p: Vector2 in [Vector2(-137.2, 98.4), Vector2(-141.6, 98.4), Vector2(-137.2, 104.0)]:
		post(p.x, 0, p.y, 3.6, 0.22, "steel")
	lid(-146, -137, 98, 110, 3.6, "steel", 0.16)
	vehicle("cart", Vector3(-141, ground(-141, 102), 102), 30.0, "wood")
	crates(-139, ground(-139, 107.6), 107.6, 10)
	for t: Array in [[-157, 70, 8, 5], [-155.6, 118, 9, 6], [-120, 92, 8, 5], [-138, 121, 7.5, 5], [-157, 52, 7, 4.6]]:
		tree(t[0], ground(t[0], t[1]), t[1], t[2], t[3], t[0] * 9.0)
	# South: a travelling fair that has not been put up yet.
	for v: Array in [["van", -150, -46, 70, "yellow"], ["lorry", -135, -52, 100, "red"], ["pickup", -124, -45, 20, "green"], ["van", -152, -74, 160, "teal"], ["truck", -146, -98, 80, "sky"], ["cart", -127, -110, 130, "wood"]]:
		vehicle(v[0], Vector3(v[1], ground(v[1], v[2]) - 0.04, v[2]), v[3], v[4])
	for s: Array in [[-143, -61, 20, "red"], [-134, -66, -30, "yellow"], [-141, -84, 100, "green"], [-134, -97, 0, "red"], [-153, -88, 60, "yellow"], [-122, -70, 90, "sky"]]:
		stall(s[0], ground(s[0], s[1]), s[1], s[2], s[3])
	for c: Array in [[-145, -52, 10], [-128, -62, 40], [-148, -82, 0], [-136, -76, 70], [-139, -106, 30], [-152, -112, 60]]:
		crates(c[0], ground(c[0], c[1]) - 0.03, c[1], c[2])
	for h: Array in [[-150, -38, 14, 0], [-128, -38, 9, 0], [-121, -96, 9, 90], [-143, -116, 14, 5]]:
		hedge(h[0], ground(h[0], h[1]) - 0.15, h[1], h[2], h[3], 1.6, 0.9)
	container(-156, ground(-156, -62) - 0.05, -62, 5, "blue")
	tank(-121, ground(-121, -116), -116, 1.6, 2.6, "yellow", 10)
	for t: Array in [[-157, -100, 8, 5], [-156, -119, 9, 6], [-131, -120, 8, 5]]:
		tree(t[0], ground(t[0], t[1]), t[1], t[2], t[3], t[0] * 9.0)


# ------------------------------------------------------------------ the town wall

## The wall is 3.2 m thick and one walks on it. Teeth stand on its outer edge, and a
## railing of wood along the inner one, with gaps at the stairs.
func _town_wall() -> void:
	var out := -114.0
	var inner := -110.8
	for s: float in [1.0, -1.0]:
		_wall(false, (out + inner) * 0.5, 9.0 if s > 0.0 else -125.2, 125.2 if s > 0.0 else -9.0, 0, WALL, "concrete",
				[door(s * 44.0, 3.0, 3.0), door(s * 100.0, 3.0, 3.0)], 3.2, "")
	fill(inner, 0, -0.6, WALL, 122.0, 125.2, "concrete")
	fill(inner, 0, -0.6, WALL, -125.2, -122.0, "concrete")
	# The parapet.
	fill(out, out + 0.5, WALL, WALL + 0.9, 9.0, 125.2, "concrete")
	fill(out, out + 0.5, WALL, WALL + 0.9, -125.2, -9.0, "concrete")
	for z in [124.7, -125.2]:
		fill(out + 0.5, 0, WALL, WALL + 0.9, z, z + 0.5, "concrete")
	for i in 27:
		for s: float in [1.0, -1.0]:
			var z: float = s * (12.4 + i * 4.2)
			fill(out, out + 0.5, WALL + 0.9, WALL + 1.8, z - 1.1, z + 1.1, "concrete")
	for i in 25:
		var x := -104.6 + i * 4.2
		for z in [124.7, -125.2]:
			fill(x - 1.1, x + 1.1, WALL + 0.9, WALL + 1.8, z, z + 0.5, "concrete")
	# Its towers: at the corners, and one on each stretch.
	for t: Array in [[-111.4, 122.6, [2, 4], "navy"], [-111.4, -122.6, [0, 2], "red"], [-112.4, 66.0, [0, 4], "red"], [-112.4, -66.0, [0, 4], "navy"], [-55.0, 123.4, [2, 6], "red"], [-55.0, -123.4, [2, 6], "navy"]]:
		_round_tower(t[0], t[1], t[2], t[3])
	# Stairs up, and the railing between them.
	var gaps := {1.0: [], -1.0: []}
	for f: Array in [[1.0, 12.0], [1.0, 76.0], [-1.0, 14.0], [-1.0, 76.0]]:
		var s: float = f[0]
		var z: float = s * f[1]
		flight(Vector3(inner + 1.0, 0.0, z), Vector3(inner + 1.0, WALL, z + s * 7.4), 2.0, "steel", "steel", [1 if s > 0.0 else -1])
		fill(inner, inner + 2.2, WALL - 0.2, WALL, z + s * 7.4, z + s * 9.6, "steel")
		_rail(Vector3(inner + 2.16, WALL, z + s * 7.5), Vector3(inner + 2.16, WALL, z + s * 9.6))
		_rail(Vector3(inner, WALL, z + s * 9.56), Vector3(inner + 2.2, WALL, z + s * 9.56))
		gaps[s].append([z + s * 8.5, 2.2])
	for s: float in [1.0, -1.0]:
		var runs := [9.0, f_from(gaps[s][0], s) , f_to(gaps[s][0], s), 61.6, 70.4, f_from(gaps[s][1], s), f_to(gaps[s][1], s), 118.0]
		for i in range(0, runs.size(), 2):
			_rail(Vector3(inner - 0.09, WALL, s * runs[i]), Vector3(inner - 0.09, WALL, s * runs[i + 1]))
	for s: float in [1.0, -1.0]:
		var z := s * 122.09
		var foot := -36.0
		flight(Vector3(foot, 0.0, z - s * 1.09), Vector3(foot + 7.4, WALL, z - s * 1.09), 2.0, "steel", "steel", [1 if s > 0.0 else -1])
		fill(foot + 7.4, foot + 9.6, WALL - 0.2, WALL, z - s * 2.3, z - s * 0.09, "steel")
		_rail(Vector3(foot + 7.5, WALL, z - s * 2.25), Vector3(foot + 9.6, WALL, z - s * 2.25))
		_rail(Vector3(foot + 9.56, WALL, z - s * 2.2), Vector3(foot + 9.56, WALL, z))
		for run: Array in [[-107.0, -59.6], [-50.4, foot + 7.4], [foot + 9.6, 0.0]]:
			_rail(Vector3(run[0], WALL, z), Vector3(run[1], WALL, z))
	# What has been left up there.
	for c: Array in [[-112.9, 30.0], [-112.9, -36.0], [-112.9, 90.0], [-112.9, -92.0]]:
		crate(c[0], WALL, c[1], 1.0, 1.0, 8)
	for x: float in [-84.0, -14.0]:
		crate(x, WALL, 124.1, 1.0, 1.0, 20)
		crate(x - 6.0, WALL, -124.1, 1.0, 1.0, -10)


static func f_from(g: Array, s: float) -> float:
	return s * g[0] - g[1] * 0.5


static func f_to(g: Array, s: float) -> float:
	return s * g[0] + g[1] * 0.5


## A tower on the wall: solid up to the walk, a room on that, and a cone over it. A
## pillar in the middle keeps anybody from looking right through it.
func _round_tower(x: float, z: float, doors: Array, roof: String) -> void:
	const R := 4.6
	lathe(at(x, 0, z), [Vector2(R + 0.5, -0.8), Vector2(R, 1.2), Vector2(R, WALL)], 8, "concrete")
	_octagon(x, WALL, z, R, 3.6, 0.7, "concrete", doors, 0.7, 0.9, 2.3, Vector2i.ZERO, range(8).filter(func(i: int) -> bool: return i % 2 == 0))
	column(x, z, WALL, WALL + 3.6, 1.5, "wall")
	overhead = true
	lathe(at(x, WALL + 3.6, z), [Vector2(R + 0.5, 0.0), Vector2(R + 0.5, 0.25), Vector2(0.15, 5.6)], 8, roof)
	overhead = false
	crate(x + 2.0, WALL, z - 2.0, 0.8, 0.8, 30)


# ------------------------------------------------------------------ the gatehouse

## The road goes through it. A guardroom stands on either side, one with stairs to the
## room over the gate, from where the walk on the wall goes north and south, and a
## ladder goes up to the roof.
func _gatehouse() -> void:
	var x0 := -119.0
	var x1 := -107.0
	for s: float in [1.0, -1.0]:
		var near := s * 3.4
		var far := s * 9.0
		wall_x(near - s * 0.4, x0, x1, 0, WALL - 0.3, "concrete", [door(-110.6 if s > 0.0 else -115.6)], 0.8)
		wall_x(far - s * 0.4, x0, x1, 0, WALL - 0.3, "concrete", [], 0.8)
		wall_z(x1 - 0.4, minf(near, far) + (0.0 if s > 0.0 else 0.8), maxf(near, far) - (0.8 if s > 0.0 else 0.0), 0, WALL - 0.3, "concrete", [door(s * 5.2, 1.7)], 0.8)
		wall_z(x0 + 0.4, minf(near, far) + (0.0 if s > 0.0 else 0.8), maxf(near, far) - (0.8 if s > 0.0 else 0.0), 0, WALL - 0.3, "concrete", [gap(s * 5.8, 0.6, 2.2, 1.1)], 0.8)
		# Towers at the corners to the road, for looks and for cover.
		lathe(at(x0 - 0.2, 0, s * 4.6), [Vector2(1.7, -0.6), Vector2(1.5, WALL + 4.6)], 8, "concrete")
	slab(x0, x1, -9, 9, WALL, "concrete", 0.3, [[-116.9, -109.9, 6.0, 8.2]])
	flight(Vector3(-109.9, 0.0, 7.2), Vector3(-116.9, WALL, 7.2), 2.0, "steel", "steel", [-1])
	rail_x(5.94, -116.9, -109.9, WALL, "plank")
	rail_z(-109.84, 5.9, 8.2, WALL, "plank")
	storey(x0, x1, -9, 9, WALL, 3.4, "concrete", {
		"w": [win(0, 3.0, 2.3, 1.0)], "e": [win(-5.4, 1.6), win(0, 3.0, 2.3, 1.0), win(4.4, 1.6)],
		"s": [door(-112.4)], "n": [door(-112.4)]}, 0.8)
	slab(x0 - 0.2, x1 + 0.2, -9.2, 9.2, WALL + 3.7, "concrete", 0.3, [[-110.94, -109.5, -7.6, -6.4]])
	parapet(x0 - 0.2, x1 + 0.2, -9.2, 9.2, WALL + 3.7, "concrete", {}, 0.9, 0.4)
	for i in 5:
		for x: float in [x0 - 0.2, x1 - 0.2]:
			fill(x, x + 0.4, WALL + 4.6, WALL + 5.4, i * 4.0 - 9.0, i * 4.0 - 7.0, "concrete")
	ladder(Vector3(-111.0, WALL, -7.0), WALL + 3.7, Vector3.RIGHT, "steel")
	# The portcullis, drawn up, and arms over the arch.
	for i in 6:
		detail(at(-117.4, 4.3, -2.2 + i * 0.88), Vector3(0.1, 1.3, 0.1), "black")
	detail(at(-117.4, 3.95, 0), Vector3(0.12, 0.12, 5.2), "black")
	detail(at(-119.06, 4.2, 0), Vector3(0.1, 0.8, 4.2), "orange")
	detail(at(-106.94, 4.2, 0), Vector3(0.1, 0.8, 4.2), "orange")
	post(-113.0, WALL + 3.7, 0, 5.5, 0.14, "steel")
	detail(at(-113.0, WALL + 8.3, 1.2), Vector3(0.04, 1.3, 2.2), "orange")
	table(-114.6, WALL, -4.6, 2.0)
	lockers(-115.3, WALL, -7.9, 2.0, 0, "red")
	crates(-117.0, 0.0, -5.6, 90, false)
	barrel(-108.8, 0.0, -7.4)
	barrel(-109.6, 0.0, -7.5)
	wall_lamp(-113.0, 4.3, 2.4, 180, 9.0, 1.4)


## A barrel of wood.
func barrel(x: float, y: float, z: float) -> void:
	hollow(BOARD, func() -> void: lathe(at(x, y, z), [Vector2(0.29, 0.0), Vector2(0.36, 0.45), Vector2(0.29, 0.95)], 10, "wood"))
	_piece(at(x, y, z), _ring_of(0.345, 0.22, 0.05, 10, "dark") + _ring_of(0.345, 0.7, 0.05, 10, "dark"))


# ------------------------------------------------------------------ the market

func _square() -> void:
	# A market cross on steps, and a trough.
	lathe(at(-92, 0, 0), [Vector2(2.6, -0.3), Vector2(2.6, 0.2)], 8, "pale")
	lathe(at(-92, 0, 0), [Vector2(1.8, 0.1), Vector2(1.8, 0.4)], 8, "pale")
	lathe(at(-92, 0.4, 0), [Vector2(0.9, 0.0), Vector2(0.7, 1.4), Vector2(0.4, 4.4)], 8, "concrete")
	detail(at(-92, 5.5, 0), Vector3(0.24, 2.2, 0.24), "yellow")
	detail(at(-92, 5.8, 0), Vector3(1.4, 0.24, 0.24), "yellow")
	for s: Array in [[-101.4, -7.4, 30, "red"], [-99.6, 7.8, 170, "yellow"], [-84.4, -8.0, -20, "green"], [-83.4, 7.6, 200, "sky"], [-92.6, 9.6, 180, "red"], [-93.4, -9.8, 0, "yellow"]]:
		stall(s[0], 0, s[1], s[2], s[3])
	vehicle("van", Vector3(-87.6, 0, -4.8), 70.0, "yellow")
	vehicle("cart", Vector3(-104.2, 0, 3.6), 10.0, "wood")
	crates(-97.4, 0, -11.4, 0)
	crates(-81.4, 0, 1.6, 90)
	for p: Vector2 in [Vector2(-98.0, 4.4), Vector2(-98.7, 4.8), Vector2(-98.2, 5.3), Vector2(-88.2, 6.6), Vector2(-88.9, 6.9)]:
		barrel(p.x, 0, p.y)
	fill(-87.0, -84.4, 0.0, 0.85, 3.4, 4.6, "cement")
	bench(-96.2, 0, -2.0, 90)
	street_lamp(-100.0, 0, 0.0, 90)
	street_lamp(-82.0, 0, -4.4, 0, 5.2, false)
	# A low wall under the houses on the west side of the square keeps to the south.
	wall_x(-14.0, -105, -80, 0, 2.2, "concrete", [[-92.5, 5.0, 9.0], [-83.0, 2.6, 9.0]], 0.5)


const HOUSE := 8.8

func _street() -> void:
	_row(-105.0, -96.0, 14.0, ["pale", "concrete", "cement", "pale", "concrete"], ["teal", "red", "yellow", "navy", "green"], ["red", "navy", "red", "steel", "red"])
	_row(-79.0, -88.0, 14.0, ["concrete", "pale", "wall", "concrete", "pale"], ["yellow", "sky", "red", "olive", "teal"], ["navy", "red", "steel", "red", "navy"])
	# A covered bridge over the street.
	var y := TOWN + 3.5
	fill(-95.4, -88.6, y - 0.2, y, 34.6, 37.4, "dark")
	hollow(SHED, func() -> void:
		for z in [34.68, 37.32]:
			wall_x(z, -95.4, -88.6, y, y + 2.6, "green", [win(-92, 4.4, 2.0, 1.0)], 0.16))
	overhead = true
	hollow(SHED, func() -> void: extrude(at(-92, y + 2.6, 36, 90), [Vector2(-1.7, 0), Vector2(1.7, 0), Vector2(0, 1.1)], 6.6, "red"))
	overhead = false
	# On the street.
	stall(-94.2, 0, 19.0, 90, "green")
	stall(-89.8, 0, 28.4, 270, "red")
	stall(-94.2, 0, 47.0, 90, "yellow")
	vehicle("van", Vector3(-90.4, 0, 45.0), 6.0, "red")
	vehicle("cart", Vector3(-93.6, 0, 31.4), 190.0, "wood")
	crates(-90.2, 0, 21.6, 90, false)
	crates(-93.8, 0, 55.4, 90)
	for p: Vector2 in [Vector2(-89.2, 53.4), Vector2(-89.0, 54.2), Vector2(-94.8, 40.6), Vector2(-94.6, 41.4)]:
		barrel(p.x, 0, p.y)
	bench(-89.0, 0, 38.6, 270)
	for z in [24.0, 50.0]:
		street_lamp(-95.0, 0, z, 90, 3.4, z < 30.0)
	# The lane behind the houses, along the wall.
	skip(-109.4, 0, 27, 90, "green")
	crates(-106.4, 0, 38, 90)
	drums(-109.6, 0, 48.4, 0, ["red", "navy", "red"])
	logs(-108.4, 0, 57.6, 0, 3.0)
	# And the one under the hill.
	crates(-77.0, 0, 20.4, 90)
	skip(-76.8, 0, 33.0, 90, "navy")
	crates(-77.0, 0, 48.0, 80, false)


## Five narrow houses side by side, 9 m deep from `back` to `front`: a shop below, a
## room over it that stands out over the street, and a roof with its gable in front.
## Every other house has stairs. Doors in the party walls join the rooms above.
func _row(back: float, front: float, z0: float, stone: Array, sheets: Array, roofs: Array) -> void:
	var d := signf(front - back)
	var y := TOWN + 3.5
	var across := func(u: float) -> float: return back + d * u
	var lo := func(a: float, b: float) -> Array: return [minf(across.call(a), across.call(b)), maxf(across.call(a), across.call(b))]
	var holes := []
	for i in [0, 2, 4]:
		var zb: float = z0 + (i + 1) * HOUSE - 0.15
		var span: Array = lo.call(2.1, 7.1)
		holes.append([span[0], span[1], zb - 1.82, zb])
	var all: Array = lo.call(0.0, 9.0)
	var above: Array = lo.call(0.0, 9.6)
	slab(all[0], all[1], z0 - 0.15, z0 + 5 * HOUSE + 0.15, TOWN, "tiles", 0.5)
	slab(above[0], above[1], z0 - 0.15, z0 + 5 * HOUSE + 0.15, y, "cement", 0.3, holes)
	# Party walls.
	var low: Array = lo.call(0.3, 8.7)
	var high: Array = lo.call(0.16, 9.44)
	for i in 6:
		var z := z0 + i * HOUSE
		wall_x(z, low[0], low[1], TOWN, y - 0.3, "cement", [win(across.call(3.0), 1.4, 2.2, 0.9)] if i == 0 else [], 0.3)
		var way := []
		if i in [1, 3]:
			way = [door(across.call(8.3), 1.7, 2.2)]
		elif i in [2, 4]:
			way = [door(across.call(2.4), 1.7, 2.2)]
		else:
			way = [win(across.call(4.4), 1.6)] if i == 0 else []
		wall_x(z, high[0], high[1], y, y + 2.8, "cement", way, 0.3)
	for i in 5:
		var a := z0 + i * HOUSE
		var b := a + HOUSE
		var steps := i % 2 == 0
		wall_z(across.call(8.85), a, b, TOWN, y - 0.3, stone[i], [door(a + 2.0, 1.8, 2.4), win(a + 5.9, 3.6, 2.4, 0.95)], 0.3)
		wall_z(across.call(0.15), a, b, TOWN, y - 0.3, stone[i], [win(a + 2.4, 1.2)] if steps else [door(a + 2.6), win(a + 6.4, 1.6)], 0.3)
		hollow(SHED, func() -> void:
			var over: Array = [win(a + 2.3, 1.8, 2.1, 0.95), win(a + 6.5, 1.8, 2.1, 0.95)]
			wall_z(across.call(9.52), a, b, y, y + 2.8, sheets[i], [door(36.0, 1.9)] if i == 2 else over, 0.16)
			wall_z(across.call(0.08), a, b, y, y + 2.8, sheets[i], [win(a + 4.4, 2.2, 2.1, 0.95)], 0.16)
			gable(above[0], above[1], a, b, y + 2.8, 2.9, true, roofs[i], sheets[i], 0.14, 0.2))
		# Beams under the room in front, and a sign over the door.
		var looks := [[Vector3(-d * 0.25, TOWN + 2.75 - y, 1.5), Vector3(0.12, 0.5, 3.6), sheets[(i + 2) % 5], LOOKS]]
		for off: float in [-3.8, -1.3, 1.2, 3.7]:
			looks.append([Vector3(0, -0.38, off), Vector3(0.6, 0.16, 0.16), "timber", LOOKS])
		_piece(at(across.call(9.3), y, a + 4.4), looks)
		if steps:
			var z := b - 0.15 - 0.85
			flight(Vector3(across.call(2.1), TOWN, z), Vector3(across.call(7.1), y, z), 1.7, "steel", "steel", [int(d)])
			rail_x(b - 1.97 - 0.06, minf(across.call(2.1), across.call(7.1)), maxf(across.call(2.1), across.call(7.1)), y, "plank")
			rail_z(across.call(2.04), b - 2.09, b - 0.15, y, "plank")
			table(across.call(5.4), y, a + 2.6, 2.0, 90)
			lockers(across.call(0.62), y, a + 3.6, 1.8, 90, "olive", 1.9)
		else:
			partition_z(across.call(5.0), a + 0.15, b - 0.15, y, y + 2.8, "orange" if i == 1 else "navy", [door(a + (3.0 if i == 1 else 6.0))])
			counter(across.call(1.3), y, b - 4.4, 1.8, 90, "wood", 0.9, 0.9)
			crate(across.call(8.6), y, a + 3.6 if i == 3 else b - 1.0, 0.9, 0.9, 6)
		# The shop.
		counter(across.call(6.0), TOWN, a + 4.9, 2.6, 90)
		if i > 0:
			rack(across.call(3.4), TOWN, a + 0.75, 3.6, 0, 2.2, 0.7, ["orange", "red", "yellow", "green", "sky"][i], 2)
		if not steps:
			crates(across.call(2.6), TOWN, b - 1.6, 0, i == 1)
		lamp(across.call(5.0), y - 0.3, a + 4.4, 1.4, 0.2)
	for i in [3 if d > 0.0 else 1]:
		light_up(Vector3(across.call(5.0), y - 0.8, z0 + (i + 0.5) * HOUSE), 17.0, 0.3, 1.6, Color(1.0, 0.8, 0.55))


## Open below, with stalls between the pillars, and a room for the guilds above.
func _market_hall() -> void:
	var y := 4.2
	slab(-100, -80, 64, 84, 0.12, "tiles", 0.5)
	for x in [-99.4, -93.2, -86.8, -80.6]:
		for z in [64.6, 70.8, 77.2, 83.4]:
			hollow(SHED, func() -> void: lathe(at(x, 0.12, z), [Vector2(0.24, 0.0), Vector2(0.2, y - 0.42)], 8, "green"))
	slab(-100, -80, 64, 84, y, "copper", 0.3, [[-93.0, -86.6, 73.0, 75.12]])
	flight(Vector3(-93.0, 0.12, 74.0), Vector3(-86.6, y, 74.0), 1.9, "dark", "dark")
	rail_x(72.94, -93.0, -86.6, y, "plank")
	rail_x(75.18, -93.0, -86.6, y, "plank")
	rail_z(-93.06, 72.88, 75.24, y, "plank")
	hollow(SHED, func() -> void:
		storey(-100, -80, 64, 84, y, 3.0, "navy", {
			"w": row(67.5, 80.5, 4, win(0, 2.0)), "e": [win(67, 2.0), door(73.4), win(80, 2.0)],
			"s": row(-96.5, -83.5, 4, win(0, 2.0)), "n": row(-96.5, -83.5, 3, win(0, 2.0))}, 0.16, "yellow")
		gable(-100, -80, 64, 84, y + 3.0, 4.4, true, "red", "navy"))
	flight(Vector3(-78.9, 0.0, 65.4), Vector3(-78.9, y, 71.8), 1.9, "dark", "dark")
	fill(-80.0, -77.9, y - 0.2, y, 71.8, 75.0, "dark")
	_rail(Vector3(-77.96, y, 71.8), Vector3(-77.96, y, 75.0))
	_rail(Vector3(-80.0, y, 74.96), Vector3(-77.9, y, 74.96))
	post(-78.2, 0, 74.6, y - 0.2, 0.2, "dark")
	partition_z(-90.0, 64.16, 71.0, y, y + 3.0, "teal", [door(68.6)])
	partition_z(-90.0, 77.4, 83.84, y, y + 3.0, "teal", [door(80.0)])
	table(-95.6, y, 67.6, 3.0)
	bench(-95.6, y, 69.0, 180, 2.6)
	lockers(-86.8, y, 83.4, 2.4, 180, "red", 1.9)
	for z in [65.4, 82.4]:
		_hanging(-90.1, y + 1.7, z, 270, "red")
	table(-85.4, y, 79.6, 3.0)
	bench(-85.4, y, 78.4, 0, 2.6)
	rack(-98.8, y, 77.0, 4.4, 90, 2.2, 0.8, "yellow", 2)
	crates(-84.0, y, 67.0, 20)
	for s: Array in [[-96.4, 67.6, 0, "orange"], [-90.0, 67.6, 0, "green"], [-83.6, 68.0, 0, "red"], [-96.4, 80.4, 180, "sky"], [-83.8, 80.4, 180, "yellow"]]:
		counter(s[0], 0.12, s[1], 2.8, s[2])
		crate(s[0] + 0.6, 0.12, s[1] + (1.6 if s[2] == 0 else -1.6), 0.9, 0.9, 12)
	for p: Vector2 in [Vector2(-90.4, 81.0), Vector2(-89.6, 81.2), Vector2(-90.0, 80.4), Vector2(-97.0, 73.4), Vector2(-96.4, 74.0)]:
		barrel(p.x, 0.12, p.y)
	strip_light(-90, 3.9, 70, true, 14.0, 0.2, 1.3, Color(1.0, 0.85, 0.6))
	strip_light(-90, 3.9, 79, true)
	vehicle("lorry", Vector3(-104.0, 0, 74), 4.0, "teal")
	dragon(-73.4, ground(-73.4, 84), 84, 10)


func _timber_yard() -> void:
	# A saw shed, open to the south, between stacks of trunks and boards.
	hollow(SHED, func() -> void:
		wall_x(116.0, -100, -82, 0, 4.0, "yellow", [door(-91, 2.4, 2.8)], 0.16)
		wall_z(-100.0, 104, 115.9, 0, 4.0, "yellow", [win(110, 3.0)], 0.16)
		wall_z(-82.0, 104, 115.9, 0, 4.0, "yellow", [door(110, 2.4, 2.8)], 0.16))
	for x in [-99.8, -94.0, -88.0, -82.2]:
		post(x, 0, 104.2, 4.0, 0.24, "dark")
	lid(-100, -82, 104, 116, 4.0, "steel", 0.16)
	machine(-94.0, 0, 109.6, 4.0, 1.1, 1.4, 0, "green")
	detail(Transform3D(Basis.IDENTITY, Vector3(-94, 1.3, 109.6)), Vector3(0.05, 1.0, 1.0), "steel")
	rack(-86.0, 0, 114.8, 5.0, 0, 2.6, 1.0, "red", 3)
	strip_light(-91, 4.0, 110, true, 14.0, 0.3, 1.2)
	for l: Array in [[-102.4, 95, 0, 5.0], [-97.6, 95.4, 4, 5.0], [-87.0, 97.0, 88, 6.0], [-76.0, 95.0, 10, 5.0], [-71.0, 103.6, 90, 5.0], [-76.6, 113.4, 0, 6.0], [-104.6, 109.4, 0, 6.0], [-68.0, 114.0, 30, 5.0]]:
		logs(l[0], 0, l[1], l[2], l[3])
	for b: Array in [[-92.4, 92.4, 0], [-81.4, 91.0, 90], [-78.0, 104.6, 0], [-70.0, 96.0, 20], [-64.6, 107.4, 0], [-88.0, 119.4, 0]]:
		var here := at(b[0], 0, b[1], b[2])
		for i in 3:
			block(here * at(0, 0.24 + i * 0.44, 0), Vector3(3.4, 0.34, 1.2), ["plank", "wood", "plank"][i])
			for e: float in [-1.2, 1.2]:
				detail(here * at(e, 0.04 + i * 0.44, 0), Vector3(0.12, 0.1, 1.2), "timber")
	vehicle("forklift", Vector3(-85.4, 0, 100.6), 40.0, "yellow")
	vehicle("lorry", Vector3(-64.0, 0, 98.0), 4.0, "green")
	reel(-73.4, 0, 108.6, 40)
	street_lamp(-79.4, 0, 99.0, 200, 5.2, false)
	boards(Vector3(-60.0, 0, 92.0), Vector3(-60.0, 0, 104.0), 2.0)
	boards(Vector3(-60.0, 0, 108.0), Vector3(-60.0, 0, 119.6), 2.0)


## Sheet metal round tanks of copper, with a platform between them.
func _brewery() -> void:
	var y := TOWN
	slab(-54, -28, 94, 114, y, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(-54, -28, 94, 114, y, 6.6, "teal", {
			"w": [door(98, 2.0), win(108, 5.0, 4.8, 2.0)], "e": [door(110, 2.0), win(100, 5.0, 4.8, 2.0)],
			"s": [door(-41, 3.6, 3.2), win(-49, 4.0, 5.2, 1.0), win(-33, 4.0, 5.2, 1.0)], "n": [door(-46, 2.0), win(-34, 5.0, 4.8, 2.0)]}, 0.16, "yellow")
		gable(-54, -28, 94, 114, y + 6.6, 3.2, true, "steel", "teal"))
	for p: Vector2 in [Vector2(-49.4, 103.6), Vector2(-49.4, 109.6), Vector2(-43.6, 109.8)]:
		tank(p.x, y, p.y, 2.2, 4.4, "orange", 12)
	for p: Vector2 in [Vector2(-32.6, 104.4), Vector2(-32.6, 108.6)]:
		lying_tank(p.x, y, p.y, 1.0, 3.6, 90, "yellow")
	slab(-46.6, -36.6, 102.4, 107.0, y + 3.2, "dark", 0.2)
	flight(Vector3(-41.6, y, 97.4), Vector3(-41.6, y + 3.2, 102.4), 1.9, "steel", "steel")
	_rail(Vector3(-46.6, y + 3.2, 102.44), Vector3(-42.7, y + 3.2, 102.44))
	_rail(Vector3(-40.5, y + 3.2, 102.44), Vector3(-36.6, y + 3.2, 102.44))
	_rail(Vector3(-46.56, y + 3.2, 102.5), Vector3(-46.56, y + 3.2, 107.0))
	_rail(Vector3(-46.6, y + 3.2, 106.96), Vector3(-38.2, y + 3.2, 106.96))
	_rail(Vector3(-36.64, y + 3.2, 102.5), Vector3(-36.64, y + 3.2, 107.0))
	for p: Vector2 in [Vector2(-46.3, 106.7), Vector2(-36.9, 106.7), Vector2(-46.3, 102.7), Vector2(-36.9, 102.7)]:
		post(p.x, y, p.y, 3.0, 0.2, "dark")
	ladder(Vector3(-37.4, y, 107.04), y + 3.2, Vector3.BACK, "steel")
	pipe(Vector3(-49.4, y + 5.4, 103.6), Vector3(-32.6, y + 5.4, 103.6), 0.14, "red")
	pipe(Vector3(-43.6, y + 5.2, 109.8), Vector3(-43.6, y + 5.2, 103.6), 0.14, "red")
	machine(-37.4, y, 112.6, 2.6, 1.8, 1.4, 180, "green")
	crates(-50.4, y, 96.4, 0)
	for p: Vector2 in [Vector2(-31.0, 96.0), Vector2(-31.8, 95.8), Vector2(-30.2, 95.7), Vector2(-31.4, 96.8), Vector2(-52.6, 99.8 + 1.0), Vector2(-38.6, 99.0), Vector2(-39.3, 98.4)]:
		barrel(p.x, y, p.y)
	strip_light(-48, y + 6.5, 99, true)
	strip_light(-34, y + 6.5, 101, true)
	light_up(Vector3(-41, y + 6.0, 102), 19.0, 0.5, 1.8)
	# The yard in front of it, and what stands behind.
	vehicle("lorry", Vector3(-51.0, 0, 88.4), 96.0, "yellow")
	vehicle("cart", Vector3(-32.0, 0, 88.6), 250.0, "wood")
	tank(-22.6, 0, 101.0, 2.6, 6.4, "sky", 12)
	tank(-22.6, 0, 108.0, 2.6, 6.4, "sky", 12)
	crates(-20.0, 0, 94.0, 30)
	pallet(-26.0, 0, 90.4, 10, 1.3)
	crates(-56.4, 0, 111.0, 90)
	container(-44.0, 0, 118.2, 90, "red")
	drums(-33.0, 0, 117.6, 0, ["orange", "orange", "navy", "orange"])
	hedge(-22.0, 0, 114.6, 7.0, 0, 1.7)


## The tithe barn stands in the middle, with a loft at either end.
func _barn() -> void:
	var y := TOWN
	once(func() -> void:
		slab(-15, 15, 94, 113, y, "cement", 0.5)
		storey(-15, 15, 94, 113, y, 5.6, "wall", {
			"w": [door(103.5, 3.2, 3.2)], "e": [door(103.5, 3.2, 3.2)],
			"s": [door(0, 4.0, 3.6), win(-9, 1.4, 5.0, 3.7), win(9, 1.4, 5.0, 3.7)], "n": [door(0, 4.0, 3.6), win(-9, 1.4, 5.0, 3.7), win(9, 1.4, 5.0, 3.7)]}, 0.5)
		gable(-15, 15, 94, 113, y + 5.6, 4.4, true, "red", "wall"))
	# One loft, and its twin.
	slab(-14.5, -6.0, 104.9, 112.5, y + 3.3, "dark", 0.2)
	_rail(Vector3(-6.04, y + 3.3, 104.9), Vector3(-6.04, y + 3.3, 109.2))
	_rail(Vector3(-14.4, y + 3.3, 104.94), Vector3(-6.0, y + 3.3, 104.94))
	flight(Vector3(-0.8, y, 110.4), Vector3(-6.0, y + 3.3, 110.4), 1.8, "steel", "steel")
	fill(-6.06, -5.98, y + 3.3, y + 4.3, 111.5, 112.5, "plank")
	for p: Vector2 in [Vector2(-6.4, 105.3), Vector2(-10.4, 105.3)]:
		post(p.x, y, p.y, 3.1, 0.24, "dark")
	for x in [-10.0, -5.0]:
		overhead = true
		detail(at(x, y + 5.5, 103.5), Vector3(0.24, 0.3, 18.6), "timber")
		overhead = false
	bale(-12.8, y + 3.3, 107.4, 90)
	bale(-9.4, y + 3.3, 111.2, 0)
	bale(-12.6, y, 96.4, 90)
	bale(-12.6, y, 97.9, 90)
	bale(-9.0, y, 96.0, 10)
	crates(-12.6, y, 110.4, 0)
	vehicle("cart", Vector3(-7.6, y, 101.4), 70.0, "wood")
	once(func() -> void:
		crates(0.0, y, 103.4, 20)
		strip_light(0, y + 5.4, 103, true, 16.0, 0.4, 1.3, Color(1.0, 0.85, 0.6)))
	# North of it a paddock.
	rails(Vector3(-15, 0, 118.4), Vector3(-6, 0, 118.4))
	crates(-3.4, 0, 117.6, 0)
	fill(-10.6, -8.0, 0.0, 0.85, 115.2, 116.2, "cement")


# ------------------------------------------------------------------ the masons and the founder

func _masons() -> void:
	# A shed open to the east.
	hollow(SHED, func() -> void:
		wall_z(-104.4, -46, -24, 0, 4.2, "olive", [door(-40, 2.2, 2.6), win(-31, 4.0)], 0.16)
		wall_x(-46.0, -104.32, -96, 0, 4.2, "olive", [], 0.16)
		wall_x(-24.0, -104.32, -96, 0, 4.2, "olive", [door(-99.6, 2.0)], 0.16)
		partition_x(-35.6, -104.2, -98.4, 0, 4.2, "steel"))
	for z in [-45.8, -38.6, -31.4, -24.2]:
		post(-96.2, 0, z, 4.2, 0.26, "dark")
	lid(-104.4, -96, -46, -24, 4.2, "steel", 0.16)
	machine(-102.4, 0, -43.0, 2.4, 1.6, 1.4, 0, "yellow")
	table(-102.6, 0, -28.4, 2.6, 90)
	rack(-100.6, 0, -34.6, 4.0, 0, 2.4, 0.9, "orange", 3)
	strip_light(-100, 4.2, -40.6, false, 12.0, 0.4, 1.2)
	strip_light(-100, 4.2, -30.0, false)
	# Blocks of stone in rows, and under a crane.
	portal_crane(-87.0, 0, -36.0, 90, 20, 9.0, "yellow", -0.1)
	for b: Array in [[-89.4, -44.6, 1.6, 1.4], [-87.2, -44.8, 1.4, 1.1], [-84.8, -44.4, 1.8, 1.5], [-89.0, -33.0, 1.5, 1.2], [-86.6, -33.4, 1.7, 1.5], [-84.4, -32.8, 1.3, 1.0], [-90.4, -39.0, 1.6, 1.1], [-83.4, -38.4, 1.7, 1.4], [-92.6, -21.4, 1.6, 1.3], [-90.4, -21.0, 1.4, 1.0], [-80.6, -54.0, 1.6, 1.4], [-82.8, -54.4, 1.5, 1.1]]:
		fill(b[0] - b[2] * 0.5, b[0] + b[2] * 0.5, 0.0, b[3], b[1] - b[2] * 0.36, b[1] + b[2] * 0.36, ["pale", "concrete", "cement"][absi(int(b[0])) % 3])
	fill(-88.2, -86.0, 1.5, 2.6, -34.2, -32.8, "pale")
	# An angel, half done, and one that is.
	_statue(-93.4, 0, -29.4, 0.9)
	_statue(-79.6, 0, -24.6, 1.0)
	vehicle("lorry", Vector3(-80.6, 0, -43.0), 6.0, "red")
	pallet(-80.6, 0, -34.4, 0, 0.9, "pale")
	pallet(-92.8, 0, -52.6, 10, 1.1)
	vehicle("truck", Vector3(-96.0, 0, -55.0), 78.0, "olive")
	vehicle("forklift", Vector3(-88.6, 0, -26.2), 200.0, "orange")
	crates(-102.0, 0, -51.0, 0)
	crates(-86.0, 0, -58.4, 40)
	container(-106.4, 0, -60.0, 8, "teal", true)
	drums(-93.8, 0, -47.0, 0, ["yellow", "navy", "navy"])
	skip(-105.0, 0, -18.4, 0, "yellow")
	street_lamp(-94.0, 0, -58.8, 0)
	street_lamp(-82.0, 0, -18.6, 180, 5.2, false)
	wall_x(-64.0, -105, -78, 0, 2.2, "concrete", [[-98.0, 5.0, 9.0], [-84.0, 3.0, 9.0]], 0.5)


## Somebody in stone, with folded wings, on a block.
func _statue(x: float, y: float, z: float, size := 1.0) -> void:
	lathe(at(x, y, z), [Vector2(0.75 * size, -0.2), Vector2(0.75 * size, 0.85 * size)], 8, "cement")
	lathe(at(x, y + 0.85 * size, z), [Vector2(0.46 * size, 0.0), Vector2(0.42 * size, 0.9 * size), Vector2(0.3 * size, 1.6 * size)], 8, "pale")
	lathe(at(x, y + 2.42 * size, z), [Vector2(0.1 * size, 0.0), Vector2(0.18 * size, 0.18 * size), Vector2(0.1 * size, 0.38 * size)], 8, "pale")
	for s: float in [-1.0, 1.0]:
		block(at(x, y + 2.0 * size, z, 0) * Transform3D(Basis(Vector3.BACK, s * -0.24), Vector3(s * 0.42 * size, 0, -0.2 * size)), Vector3(0.36, 1.6 * size, 0.21), "pale")


func _foundry() -> void:
	var y := TOWN
	var roof := y + 5.8
	slab(-104, -80, -94, -70, y, "wall", 0.5)
	hollow(SHED, func() -> void:
		storey(-104, -80, -94, -70, y, 5.8, "red", {
			"w": [door(-88, 2.2, 2.6), win(-77, 6.0, 4.6, 2.2)], "e": [door(-76, 3.4, 3.4), win(-87, 6.0, 4.6, 2.2)],
			"s": [door(-86, 2.2, 2.6), win(-97, 6.0, 4.6, 2.2)], "n": [door(-98, 3.4, 3.4), win(-87, 6.0, 4.6, 2.2)]}, 0.16, "yellow")
		gable(-104, -80, -94, -70, roof, 3.6, false, "steel", "red"))
	# The furnace and its chimney.
	fill(-103.4, -99.2, y, y + 2.6, -83.6, -79.8, "concrete")
	fill(-102.6, -100.0, y + 2.6, y + 4.2, -83.0, -80.4, "concrete")
	detail(at(-99.17, y + 0.9, -81.7), Vector3(0.08, 1.0, 1.4), "lamp")
	light_up(Vector3(-98.4, y + 1.0, -81.7), 9.0, 0.9, 1.5, Color(1.0, 0.45, 0.15))
	overhead = true
	hollow(SHED, func() -> void: lathe(at(-101.3, y + 4.2, -81.7), [Vector2(0.8, 0.0), Vector2(0.6, 9.0)], 10, "dark"))
	overhead = false
	# Bells: in their moulds, on trestles, and one as high as a man.
	_bell(-92.0, y, -82.0, 1.5)
	_bell(-86.4, y, -80.4, 1.0)
	_bell(-85.6, y, -84.0, 0.8)
	_bell(-95.6, y, -76.6, 1.0)
	_bell(-98.4, y, -91.2, 0.8)
	fill(-94.0, -88.0, y, y + 0.9, -86.6, -86.0, "cement")
	machine(-83.0, y, -91.6, 2.4, 1.7, 1.5, 0, "green")
	crates(-83.0, y, -72.4, 0)
	crates(-102.4, y, -77.2, 90, false)
	lockers(-91.6, y, -93.4, 3.0, 0, "navy")
	# A platform along the north side, for the hoist.
	slab(-95.0, -81.0, -75.4, -70.2, y + 3.3, "dark", 0.2)
	flight(Vector3(-101.2, y, -73.4), Vector3(-95.0, y + 3.3, -73.4), 1.9, "steel", "steel")
	_rail(Vector3(-95.0, y + 3.3, -75.36), Vector3(-81.0, y + 3.3, -75.36))
	_rail(Vector3(-94.96, y + 3.3, -75.3), Vector3(-94.96, y + 3.3, -74.5))
	_rail(Vector3(-94.96, y + 3.3, -72.3), Vector3(-94.96, y + 3.3, -70.2))
	_rail(Vector3(-81.04, y + 3.3, -75.4), Vector3(-81.04, y + 3.3, -70.2))
	for x in [-94.6, -88.0, -81.4]:
		post(x, y, -75.1, 3.1, 0.22, "dark")
	crate(-84.0, y + 3.3, -71.4, 1.0, 1.0, 10)
	barrel(-90.0, y + 3.3, -71.0)
	overhead = true
	fill(-103.8, -80.2, roof - 0.5, roof - 0.1, -82.2, -81.8, "yellow")
	overhead = false
	detail(at(-92.0, roof - 1.4, -82.0), Vector3(0.06, 2.0, 0.06), "black")
	strip_light(-92, roof, -88, true, 15.0, 0.4, 1.2)
	strip_light(-86, roof, -77, true)
	# Round it.
	vehicle("lorry", Vector3(-74.4, ground(-74.4, -84) - 0.03, -84), 176.0, "sky")
	pallet(-77.4, 0, -72.0, 0, 1.2)
	drums(-106.6, 0, -78.0, 0, ["red", "red", "navy", "red"])
	crates(-107.6, 0, -90.4, 90)
	container(-73.6, ground(-73.6, -70.6) - 0.1, -70.6, 84, "orange")
	street_lamp(-78.0, 0, -79.6, 90, 5.2, false)
	crates(-68.4, ground(-68.4, -76), -76, 30)


## A bell, mouth down, `r` metres across half its rim: metal as thick as an arm.
func _bell(x: float, y: float, z: float, r: float) -> void:
	hollow(0.05, func() -> void:
		lathe(at(x, y, z), [Vector2(r, 0.0), Vector2(r * 0.98, r * 0.16), Vector2(r * 0.72, r * 0.9), Vector2(r * 0.58, r * 1.45), Vector2(r * 0.3, r * 1.66)], 12, "yellow"))


func _vineyard() -> void:
	wall_z(-60.4, -122, -100, 0, 1.6, "concrete", [[-111, 3.0, 9.0]], 0.5)
	for i in 5:
		var z := -119.0 + i * 4.4
		for s: Array in [[-105.0, 9.4], [-93.4, 9.0], [-81.8, 9.6], [-70.2, 9.0]]:
			var x: float = s[0] + 2.4 + (1.6 if i % 2 else 0.0)
			hedge(x + 1.4, ground(x, z) - 0.1, z, s[1] - 1.2, 0, 1.75, 0.6)
			for e: float in [-0.5, 0.5]:
				post(x + 1.4 + e * (s[1] - 1.0), ground(x, z), z, 2.0, 0.12, "timber")
	for p: Vector2 in [Vector2(-64.0, -103.0), Vector2(-64.8, -103.2), Vector2(-64.3, -103.9), Vector2(-88.0, -98.6), Vector2(-88.8, -98.4)]:
		barrel(p.x, 0, p.y)
	vehicle("cart", Vector3(-78.0, 0, -98.4), 84.0, "wood")
	vehicle("pickup", Vector3(-97.4, 0, -98.4), 96.0, "green")
	crates(-107.0, 0, -100.4, 0)
	crates(-63.6, 0, -119.6, 20)


# ------------------------------------------------------------------ the cathedral

func _cathedral() -> void:
	var stone := "concrete"
	# The floor, as one, and that of the arms and of the apse.
	once(func() -> void:
		slab(-AISLE, AISLE, -45.25, NORTH, FLOOR, "tiles", 0.6, [[-11.3, -9.2, -21.0, -14.2], [9.2, 11.3, -21.0, -14.2], [-1.1, 1.1, -45.2, -38.4]]))
	fill(-ARM, -AISLE, FLOOR - 0.6, FLOOR, -8.0, 8.0, "tiles")
	_floor([Vector2(-AISLE, -45.25), Vector2(-7.25, -55.5), Vector2(7.25, -55.5), Vector2(AISLE, -45.25)], FLOOR, "tiles", 0.6)

	# The outer walls of the aisles, below and beside the galleries.
	var nave := [11.0, 17.0, 23.0, 29.0, 35.0, 41.0, 47.0, 53.0]
	var choir := [-11.0, -17.0, -23.0, -29.0, -35.0, -41.6]
	var but := func(from: Array, without: Array) -> Array: return from.filter(func(m: float) -> bool: return not without.has(m))
	var low := GALLERY - FLOOR
	var high := EAVES + 0.3 - GALLERY
	_church_wall(false, -17.0, 8, NORTH, FLOOR, low, stone, but.call(nave, [11.0, 41.0]), 2.6, 1.4, 4.7, Vector2i(2, 3), [door(11.0, 2.2, 2.8), door(41.0, 2.2, 2.8)])
	_church_wall(false, -17.0, 8, NORTH, GALLERY, high, stone, but.call(nave, [35.0]), 2.6, 1.2, 3.8, Vector2i(2, 2), [door(35.0, 1.9, 2.5)])
	_church_wall(false, -17.0, -45.25, -8, FLOOR, low, stone, but.call(choir, [-29.0]), 2.6, 1.4, 4.7, Vector2i(2, 3), [door(-29.0, 2.2, 2.8)])
	_church_wall(false, -17.0, -45.25, -8, GALLERY, high, stone, but.call(choir, [-23.0, -35.0]), 2.6, 1.2, 3.8, Vector2i(2, 2), [door(-23.0, 1.9, 2.5), door(-35.0, 1.9, 2.5)])
	# The piers between nave and aisles, two floors of arches, and the wall with the
	# upper windows on them.
	for z in [14.0, 20.0, 26.0, 32.0, 38.0, 44.0, 50.0, -14.0, -20.0, -26.0, -32.0, -38.0]:
		fill(-PIERS - 0.75, -PIERS + 0.75, FLOOR, EAVES + 0.3, z - 0.75, z + 0.75, "pale")
	for run: Array in [[8.0, 8], [-38.0, 5]]:
		_arcade(-PIERS, run[0], run[1], FLOOR + 2.9, GALLERY)
		_arcade(-PIERS, run[0], run[1], GALLERY + 2.4, EAVES + 0.3)
	_church_wall(false, -PIERS, 8, NORTH - 1.2, EAVES + 0.3, VAULT - EAVES - 0.3, "pale", nave, 2.2, 0.6, 3.5, Vector2i(2, 2))
	_church_wall(false, -PIERS, APSE, -8, EAVES + 0.3, VAULT - EAVES - 0.3, "pale", but.call(choir, [-41.6]), 2.2, 0.6, 3.5, Vector2i(2, 2))
	# The floor of the galleries, with room for the stairs up.
	slab(-16.5, -8.6, 7.0, NORTH - 1.0, GALLERY, "cement", 0.4, [[-16.5, -14.38, 44.4, 52.2]])
	slab(-16.5, -8.6, -45.25, -7.0, GALLERY, "cement", 0.4, [[-16.5, -14.38, -43.6, -35.8]])
	flight(Vector3(-15.5, FLOOR, 44.4), Vector3(-15.5, GALLERY, 52.2), 2.0, "dark", "dark", [1])
	flight(Vector3(-15.5, FLOOR, -35.8), Vector3(-15.5, GALLERY, -43.6), 2.0, "dark", "dark", [-1])
	for h: Array in [[44.4, 52.2, 44.36], [-43.6, -35.8, -35.76]]:
		_rail(Vector3(-14.33, GALLERY, h[0]), Vector3(-14.33, GALLERY, h[1]))
		_rail(Vector3(-16.5, GALLERY, h[2]), Vector3(-14.3, GALLERY, h[2]))
	# Railings in the arches above. The bays with the lofts across the nave have none.
	for m: float in nave + choir:
		if not m in [53.0, -11.0, -41.6]:
			_rail(Vector3(-8.0, GALLERY, m - 2.25), Vector3(-8.0, GALLERY, m + 2.25))
	# Roofs of the aisles, of lead, and over the middle, of copper gone green.
	overhead = true
	fill(-AISLE - 0.3, -PIERS, EAVES + 0.3, EAVES + 0.5, 8.0, NORTH - 7.6, "steel")
	fill(-AISLE - 0.3, -PIERS, EAVES + 0.3, EAVES + 0.5, -45.25, -8.0, "steel")
	fill(-16.5, -8.5, EAVES, EAVES + 0.3, 8.0, NORTH - 1.2, "cement")
	fill(-16.5, -8.5, EAVES, EAVES + 0.3, -45.25, -8.0, "cement")
	overhead = false
	once(func() -> void:
		overhead = true
		fill(-8.6, 8.6, VAULT, VAULT + 0.3, 9.2, NORTH, "cement")
		fill(-8.6, 8.6, VAULT, VAULT + 0.3, APSE, -9.2, "cement")
		overhead = false
		gable(-8.6, 8.6, 8.8, NORTH, VAULT + 0.3, 3.1, false, "teal", "concrete", 0.2, 0.3)
		gable(-8.6, 8.6, APSE, -8.8, VAULT + 0.3, 3.1, false, "teal", "concrete", 0.2, 0.3))
	# Ribs under the vault.
	for z in [14.0, 20.0, 26.0, 32.0, 38.0, 44.0, 50.0, -14.0, -20.0, -26.0, -32.0, -38.0]:
		overhead = true
		extrude(at(-3.75, VAULT, z), [Vector2(-3.75, -2.9), Vector2(3.75, 0.0), Vector2(-3.75, 0.0)], 0.5, "pale")
		overhead = false
	# Buttresses, each with a pinnacle and an arm to hold the upper wall.
	for z in [14.0, 20.0, 26.0, 32.0, 38.0, 44.0, 50.0, -14.0, -20.0, -26.0, -32.0, -38.0, -45.0]:
		fill(-19.2, -AISLE, FLOOR - 0.6, EAVES + 1.0, z - 0.6, z + 0.6, "concrete")
		if z < 48.0 and z > -44.0:
			overhead = true
			ramp(Vector3(-18.6, EAVES + 1.1, z), Vector3(-8.4, VAULT - 0.9, z), 0.7, "concrete", 0.6)
			lathe(at(-18.5, EAVES + 1.0, z, 45), [Vector2(0.55, 0.0), Vector2(0.55, 1.2), Vector2(0.06, 3.4)], 4, "pale")
			overhead = false

	_front()
	_arms()
	_apse()


## The north front, with the great door, a rose over it and two towers.
func _front() -> void:
	var z := NORTH - 0.6
	once(func() -> void:
		_wall(true, z, -16.5, 16.5, FLOOR, GALLERY, "concrete", [door(-12.4, 2.2, 3.0), door(0, 3.6, 4.2), door(12.4, 2.2, 3.0)], 1.2, "")
		_wall(true, z, -16.5, 16.5, GALLERY, VAULT + 0.3, "concrete", [gap(-12.4, 2.4, 3.7, 1.1), gap(0, 6.6, 7.7, 1.1), gap(12.4, 2.4, 3.7, 1.1)], 1.2, "")
		# The rose: squares of glass, darker and lighter by how far out they are, behind
		# tracery of iron.
		for c in 6:
			for r in 6:
				var off := Vector2(c - 2.5, r - 2.5)
				tint = [GlassPane.AMBER, GlassPane.RED, GlassPane.VIOLET, GlassPane.GREEN][mini(int(off.length()), 3)]
				pane(at(off.x * 1.1, GALLERY + 4.4 + off.y * 1.1, z), Vector3(1.08, 1.08, 0.04))
		tint = GlassPane.CLEAR
		for i in 6:
			detail(Transform3D(Basis(Vector3.BACK, PI * i / 6.0), Vector3(0, GALLERY + 4.4, z)), Vector3(6.6 if i % 3 == 0 else 7.0, 0.12, 0.14), "black")
		for r: float in [1.3, 3.2]:
			for i in 12:
				var turn := Transform3D(Basis(Vector3.BACK, TAU * (i + 0.5) / 12.0), Vector3(0, GALLERY + 4.4, z))
				detail(turn * at(0, r, 0), Vector3(r * 0.56, 0.14, 0.16), "black"))
	for corner: Array in [[-1, 1], [-1, -1]]:
		extrude(at(-3.3, GALLERY + 4.4 + corner[1] * 3.3, z), [Vector2(0, 0), Vector2(1.9, 0), Vector2(0, -corner[1] * 1.9)], 1.2, "concrete")
	for c: float in [-12.4]:
		_point(at(c, GALLERY + 3.7, z), 2.4, 1.2, 1.2, "concrete")
		_stained(at(c, GALLERY + 2.4, z), 2.4, 2.6, 2, 2, 1)
	# A porch of stone over the great door, and buttresses.
	fill(-3.4, -2.2, FLOOR - 0.6, FLOOR + 4.4, NORTH, NORTH + 2.4, "concrete")
	once(func() -> void: extrude(at(0, FLOOR + 4.4, NORTH + 1.2), [Vector2(-3.8, 0), Vector2(3.8, 0), Vector2(0, 2.4)], 2.4, "concrete"))
	for x in [-17.0, -8.0]:
		fill(x - 0.6, x + 0.6, FLOOR - 0.6, EAVES + 6.0, NORTH, NORTH + 1.4, "concrete")
	# The towers: nobody gets up there.
	overhead = true
	fill(-17.6, -8.0, EAVES + 0.3, 27.0, NORTH - 8.0, NORTH + 0.1, "concrete")
	fill(-17.9, -7.7, 27.0, 27.6, NORTH - 8.3, NORTH + 0.4, "pale")
	for h: float in [15.4, 21.2]:
		for off: float in [-2.0, 2.0]:
			detail(at(-12.8 + off, h + 2.0, NORTH + 0.1), Vector3(1.5, 4.0, 0.1), "black")
			detail(at(-17.6, h + 2.0, NORTH - 4.0 + off), Vector3(0.1, 4.0, 1.5), "black")
			detail(at(-12.8 + off, h + 2.0, NORTH - 8.0), Vector3(1.5, 4.0, 0.1), "black")
	hollow(SHED, func() -> void: lathe(at(-12.8, 27.6, NORTH - 3.95), [Vector2(4.4, 0.0), Vector2(0.15, 11.0)], 8, "teal"))
	overhead = false


## The arms of the cross, each with a door at the end, a great window over that, and
## a walk at the height of the galleries that joins them.
func _arms() -> void:
	var tall := VAULT + 0.3 - FLOOR
	_wall(false, -ARM + 0.5, -8, 8, FLOOR, GALLERY, "concrete", [door(0.0, 3.2, 4.0)], 1.0, "")
	_church_wall(false, -ARM + 0.5, -8, 8, GALLERY, VAULT + 0.3 - GALLERY, "concrete", [0.0], 7.2, 1.2, 7.2, Vector2i(5, 4))
	for s: float in [1.0, -1.0]:
		_church_wall(true, s * 7.5, -ARM + 1.0, -AISLE, FLOOR, tall, "concrete", [-21.8], 2.8, 6.8, 12.0, Vector2i(2, 4))
		# Between the arm and the aisle: an arch on each floor, and a window over both.
		fill(-AISLE, -16.4, FLOOR, EAVES + 0.3, s * 7.0, s * 8.0, "concrete")
		for top: float in [GALLERY, EAVES + 0.3]:
			fill(-16.4, -9.2, top - 0.8, top, s * 7.0, s * 8.0, "pale")
			_point(at(-12.8, top - 0.8, s * 7.5), 7.2, 1.6, 0.9, "pale")
		_church_wall(true, s * 7.5, -AISLE, -9.2, EAVES + 0.3, VAULT - EAVES, "concrete", [-13.4], 2.6, 0.6, 3.6, Vector2i(2, 2))
		# The walk.
		slab(-21.0, -9.2, minf(s * 4.8, s * 7.0), maxf(s * 4.8, s * 7.0), GALLERY, "copper", 0.2)
	slab(-26.0, -21.0, -7.0, 7.0, GALLERY, "copper", 0.2)
	fill(-21.0, -17.6, GALLERY - 0.2, GALLERY, -4.8, -2.7, "copper")
	_rail(Vector3(-21.0, GALLERY, 4.84), Vector3(-9.2, GALLERY, 4.84))
	_rail(Vector3(-21.04, GALLERY, -2.7), Vector3(-21.04, GALLERY, 4.8))
	_rail(Vector3(-21.0, GALLERY, -2.74), Vector3(-17.6, GALLERY, -2.74))
	_rail(Vector3(-17.5, GALLERY, -4.84), Vector3(-9.2, GALLERY, -4.84))
	for z in [4.7, -2.9]:
		post(-20.9, FLOOR, z, GALLERY - FLOOR - 0.2, 0.3, "dark")
	# On up to the walk round the crossing.
	flight(Vector3(-17.6, GALLERY, -3.8), Vector3(-11.0, WALK, -3.8), 1.8, "dark", "dark")
	fill(-11.0, -9.2, WALK - 0.2, WALK, -4.9, -2.7, "copper")
	_rail(Vector3(-11.0, WALK, -4.86), Vector3(-9.2, WALK, -4.86))
	_rail(Vector3(-11.0, WALK, -2.74), Vector3(-9.2, WALK, -2.74))
	overhead = true
	fill(-ARM, -9.2, VAULT, VAULT + 0.3, -7.0, 7.0, "cement")
	overhead = false
	gable(-ARM, -8.8, -8.0, 8.0, VAULT + 0.3, 3.1, true, "teal", "concrete", 0.2, 0.3)
	for z in [-8.0, 8.0]:
		fill(-ARM - 1.2, -ARM, FLOOR - 0.6, EAVES + 2.0, z - 0.7, z + 0.7, "concrete")
		overhead = true
		lathe(at(-ARM - 0.5, EAVES + 2.0, z, 45), [Vector2(0.6, 0.0), Vector2(0.6, 1.4), Vector2(0.06, 4.0)], 4, "pale")
		overhead = false


## The aisles go on round the end of the choir, in five sides of an eight-sided
## figure round (0, APSE).
func _apse() -> void:
	var side := 14.5
	var low := GALLERY - FLOOR
	var high := EAVES + 0.3 - GALLERY
	var slant := at(0, FLOOR, APSE, -135.0) * at(0, 0, AISLE)
	for half: float in [-1.0, 1.0]:
		var place := slant * at(half * side * 0.25, 0, 0)
		_facet(place, side * 0.5, low, 1.0, "concrete", 2.8, 1.4, 4.7)
		_facet(place * at(0, low, 0), side * 0.5, high, 1.0, "concrete", 2.8, 1.2, 3.8)
		_point(place * at(0, 4.7, -0.5), 2.8, 1.3, 1.0, "concrete")
		_point(place * at(0, low + 3.8, -0.5), 2.8, 1.3, 1.0, "concrete")
		_stained(place * at(0, 3.05, -0.5), 2.8, 3.3, 2, 3, 3 + int(half))
		_stained(place * at(0, low + 2.5, -0.5), 2.8, 2.6, 2, 2, 2 + int(half))
	once(func() -> void:
		_church_wall(true, -55.0, -7.25, 7.25, FLOOR, low, "concrete", [-4.4, 4.4], 2.6, 1.4, 4.7, Vector2i(2, 3), [door(0, 2.4, 3.0)])
		_church_wall(true, -55.0, -7.25, 7.25, GALLERY, high, "concrete", [-4.4, 0.0, 4.4], 2.6, 1.2, 3.8, Vector2i(2, 2)))
	block(slant * at(0, 4.6, 0.8), Vector3(1.2, 10.4, 1.6), "concrete")
	# The gallery round it, and the roof over that.
	_ring()
	overhead = true
	_floor([Vector2(-AISLE, -45.25), Vector2(-7.25, -55.5), Vector2(7.25, -55.5), Vector2(AISLE, -45.25)], EAVES + 0.5, "steel", 0.2)
	_floor([Vector2(-16.6, -45.25), Vector2(-6.8, -54.9), Vector2(6.8, -54.9), Vector2(16.6, -45.25)], EAVES + 0.3, "cement", 0.3)
	overhead = false
	# The columns between it and the altar, and the wall with windows they carry.
	for p: Vector2 in [Vector2(-8.0, -41.4), Vector2(-3.4, -46.0)]:
		column(p.x, p.y, FLOOR, EAVES + 0.3, 1.1, "pale")
	for top: float in [GALLERY - 0.01, EAVES + 0.3]: # the floor up there goes over them
		fill(-8.6, -7.4, top - 0.8, top, -41.4, APSE, "pale")
		block(at(-5.7, top - 0.4, -43.7, 45), Vector3(6.5, 0.8, 1.2), "pale")
		once(func() -> void: fill(-3.4, 3.4, top - 0.8, top, -46.6, -45.4, "pale"))
	_rail(Vector3(-8.0, GALLERY, -40.7), Vector3(-8.0, GALLERY, -38.8))
	_rail(Vector3(-7.5, GALLERY, -41.9), Vector3(-3.9, GALLERY, -45.5))
	once(func() -> void: _rail(Vector3(-2.7, GALLERY, -46.0), Vector3(2.7, GALLERY, -46.0)))
	var up := VAULT - EAVES
	_facet(at(-5.7, EAVES + 0.3, -43.7, -135.0) * at(0, 0, 0.6), 6.6, up, 1.0, "pale", 2.8, 0.6, 3.6)
	_stained(at(-5.7, EAVES + 2.4, -43.7, -135.0), 2.8, 3.0, 2, 2, 1)
	fill(-8.6, -7.6, EAVES + 0.3, VAULT + 0.3, -41.4, APSE, "pale")
	once(func() -> void:
		_church_wall(true, -46.1, -3.5, 3.5, EAVES + 0.3, up, "pale", [0.0], 3.0, 0.6, 3.6, Vector2i(3, 2))
		overhead = true
		lathe(at(0, VAULT + 0.3, APSE), [Vector2(9.0, 0.0), Vector2(0.2, 3.2)], 8, "teal")
		overhead = false)


## The gallery behind the altar, from one aisle to the other, in three pieces that
## leave the middle open.
func _ring() -> void:
	_floor([Vector2(-16.5, -45.2), Vector2(-6.9, -54.8), Vector2(-3.2, -46.6), Vector2(-8.6, -41.2)], GALLERY, "cement", 0.4)
	once(func() -> void: _floor([Vector2(-6.95, -54.5), Vector2(-3.2, -46.5), Vector2(3.2, -46.5), Vector2(6.95, -54.5)], GALLERY, "cement", 0.4))


# ------------------------------------------------------------------ what is in it

func _furnish() -> void:
	# A carpet from the door to the altar, and pews either side of it.
	once(func() -> void:
		marking(Vector3(0, FLOOR, 31), 2.0, 44.0, "carpet")
		marking(Vector3(0, FLOOR, -20.6), 2.0, 17.0, "carpet"))
	for half: float in [15.4, 30.25]:
		var parts := []
		for i in 7:
			parts.append_array(_pew_of(Vector3(0, 0, i * 1.75), 5.0))
		_piece(at(-4.3, FLOOR, half), parts)
	# The font, under the loft where the organ is.
	once(func() -> void:
		lathe(at(0, FLOOR, 46.4), [Vector2(1.2, 0.0), Vector2(1.2, 0.2)], 8, "pale")
		lathe(at(0, FLOOR + 0.2, 46.4), [Vector2(0.4, 0.0), Vector2(0.7, 0.6), Vector2(0.75, 0.95)], 8, "cement")
		slab(-7.4, 7.4, 50.0, NORTH - 1.2, GALLERY, "dark", 0.2)
		_rail(Vector3(-7.4, GALLERY, 50.04), Vector3(7.4, GALLERY, 50.04)))
	for x in [-6.9, -3.4]:
		post(x, FLOOR, 50.3, GALLERY - FLOOR - 0.2, 0.26, "dark")
	hollow(BOARD, func() -> void: block(at(-5.6, GALLERY + 0.6, 54.0), Vector3(2.6, 1.2, 1.0), "timber"))
	for i in 7:
		var tall := 3.0 + 1.6 * absf(i - 3.0) / 3.0
		hollow(0.003, func() -> void: lathe(at(-6.7 + i * 0.37, GALLERY + 1.2, 54.0), [Vector2(0.15, 0.0), Vector2(0.15, tall)], 8, "yellow" if i % 2 else "steel"))
	once(func() -> void: counter(0, GALLERY, 51.8, 1.8, 0, "timber", 1.1, 0.7))
	# Screens of wood inside the great door.
	for h: Array in [[-2.6, 53.4]]:
		block(at(h[0], FLOOR + 1.2, h[1]), Vector3(0.08, 2.4, 2.8), "wood")
		detail(at(h[0], FLOOR + 2.42, h[1]), Vector3(0.16, 0.1, 2.9), "timber")
	# In the aisles: boxes to confess in, tombs, saints and candles.
	for z in [20.0, 32.0]:
		_confessional(-15.6, z)
	_tomb(-12.6, 26.2, 0)
	_tomb(-13.2, 39.0, 90)
	_tomb(-13.6, -25.0, 0)
	_statue(-15.2, FLOOR, 14.2, 0.9)
	_statue(-15.2, FLOOR, 26.0, 0.9)
	_statue(-15.2, FLOOR, -20.2, 0.9)
	_statue(-14.6, FLOOR, -46.4, 0.9)
	_statue(-24.6, FLOOR, 5.6, 1.1)
	_candles(-10.6, 17.0)
	_candles(-10.8, 35.0)
	_candles(-24.4, -5.4)
	table(-14.0, FLOOR, 47.4, 2.0, 90)
	# In the arms: chapels behind iron and wood, and what the masons need.
	_pew(-20.6, 1.9, 4.6)
	_pew(-20.6, 3.7, 4.6)
	_pew(-20.6, -2.0, 4.6)
	crates(-12.4, FLOOR, 5.2, 0)
	crate(-18.6, FLOOR, -5.8, 1.2, 1.1, 8)
	# The choir: a screen of stone with a loft on it, stalls, and the altar on its step.
	fill(-6.8, -1.5, FLOOR, FLOOR + 2.8, -10.9, -10.3, "pale")
	for x in [-6.3, -4.0, -1.8]:
		post(x, FLOOR + 2.8, -10.6, GALLERY - FLOOR - 3.0, 0.24, "dark")
	once(func() -> void:
		slab(-7.4, 7.4, -13.2, -9.2, GALLERY, "dark", 0.2)
		_rail(Vector3(-7.4, GALLERY, -9.24), Vector3(7.4, GALLERY, -9.24))
		_rail(Vector3(-7.4, GALLERY, -13.16), Vector3(7.4, GALLERY, -13.16))
		detail(at(0, GALLERY + 1.9, -9.2), Vector3(0.2, 2.6, 0.2), "yellow")
		detail(at(0, GALLERY + 2.4, -9.2), Vector3(1.5, 0.2, 0.2), "yellow"))
	for run: Array in [[-23.0, 5.0], [-17.2, 4.4]]:
		var z: float = run[0]
		var long: float = run[1]
		var parts := [
			[Vector3(-6.5, 1.25, 0), Vector3(0.08, 2.5, long), "timber", 0.0],
			[Vector3(-6.1, 0.2, 0), Vector3(0.7, 0.4, long), "wood", 0.0],
			[Vector3(-4.4, 0.5, 0), Vector3(0.12, 1.0, long), "wood", 0.0],
			[Vector3(-4.5, 1.0, 0), Vector3(0.5, 0.06, long), "timber", LOOKS]]
		for i in roundi(long / 0.8) + 1:
			parts.append([Vector3(-6.2, 0.75, i * long / roundi(long / 0.8) - long * 0.5), Vector3(0.6, 0.6, 0.06), "timber", LOOKS])
		_piece(at(-0.01, FLOOR, z), parts)
	once(func() -> void:
		slab(-5.4, 5.4, -37.4, -30.4, FLOOR + 0.3, "pale", 0.3)
		hollow(0.0, func() -> void: block(at(0, FLOOR + 0.85, -34.6), Vector3(3.2, 1.1, 1.2), "cement"))
		detail(at(0, FLOOR + 1.43, -34.6), Vector3(3.5, 0.08, 1.4), "line")
		block(at(0, FLOOR + 1.9, -36.8), Vector3(4.6, 3.2, 0.09), "timber")
		detail(at(0, FLOOR + 2.4, -36.7), Vector3(0.2, 1.7, 0.1), "yellow")
		detail(at(0, FLOOR + 2.7, -36.7), Vector3(1.1, 0.2, 0.1), "yellow"))
	_candles(-3.8, -34.4, 0.3)
	block(at(-1.24, FLOOR + 0.5, -41.8), Vector3(0.08, 1.0, 6.8), "plank")
	once(func() -> void: block(at(0, FLOOR + 0.5, -38.36), Vector3(2.56, 1.0, 0.08), "plank"))
	# Lamps: rings of candles on chains, and some in the aisles and on the galleries.
	once(func() -> void:
		for z: float in [19.0, 38.0, -24.0]:
			_chandelier(z))
	light_up(Vector3(-12.6, EAVES - 0.8, 29), 15.0, 0.4, 1.9)
	light_up(Vector3(-12.6, EAVES - 0.8, -29), 15.0, 0.4, 1.9)
	light_up(Vector3(-20.0, FLOOR + 4.2, 0), 14.0, 0.4, 1.8)


func _pew(x: float, z: float, long: float) -> void:
	_piece(at(x, FLOOR, z), _pew_of(Vector3.ZERO, long))


func _pew_of(off: Vector3, long: float) -> Array:
	var parts := [
		[off + Vector3(0, 0.47, -0.24), Vector3(long, 0.94, 0.06), "wood", 0.0],
		[off + Vector3(0, 0.42, 0), Vector3(long, 0.06, 0.42), "wood", 0.0]]
	for e: float in [-1.0, 1.0]:
		parts.append([off + Vector3(e * (long * 0.5 - 0.03), 0.5, -0.02), Vector3(0.08, 1.0, 0.56), "timber", LOOKS])
	return parts


func _confessional(x: float, z: float) -> void:
	_piece(at(x, FLOOR, z, 90), [
		[Vector3(0, 1.2, 0), Vector3(2.6, 2.4, 1.2), "wood", BOARD],
		[Vector3(0, 2.44, 0), Vector3(2.8, 0.14, 1.4), "timber", LOOKS],
		[Vector3(-0.85, 1.1, 0.6), Vector3(0.6, 1.9, 0.05), "carpet", LOOKS],
		[Vector3(0.85, 1.1, 0.6), Vector3(0.6, 1.9, 0.05), "carpet", LOOKS]])


func _tomb(x: float, z: float, yaw: float, y := FLOOR) -> void:
	var here := at(x, y, z, yaw)
	block(here * at(0, 0.42, 0), Vector3(1.0, 0.84, 2.3), "cement")
	block(here * at(0, 0.94, 0), Vector3(1.2, 0.2, 2.5), "pale")
	lathe(here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.06, -0.1)), [Vector2(0.2, -0.9), Vector2(0.27, 0.3), Vector2(0.16, 0.8)], 8, "pale")


func _candles(x: float, z: float, up := 0.0) -> void:
	var parts := [
		[Vector3(0, 0.45, 0), Vector3(0.08, 0.9, 0.08), "black", LOOKS],
		[Vector3(0, 0.92, 0), Vector3(1.0, 0.05, 0.3), "black", LOOKS]]
	for i in 5:
		parts.append([Vector3(-0.4 + i * 0.2, 1.06, 0), Vector3(0.05, 0.24, 0.05), "lamp", LOOKS])
	_piece(at(x, FLOOR + up, z), parts)


func _chandelier(z: float) -> void:
	var y := FLOOR + 6.6
	var parts := _ring_of(1.3, 0.0, 0.12, 12, "black")
	for i in 6:
		var a := TAU * i / 6.0
		parts.append([Vector3(sin(a) * 1.3, 0.2, cos(a) * 1.3), Vector3(0.09, 0.28, 0.09), "lamp", LOOKS])
	parts.append([Vector3(0, (VAULT - y) * 0.5, 0), Vector3(0.05, VAULT - y, 0.05), "black", LOOKS])
	parts.append([Vector3.ZERO, Vector3(2.6, 0.06, 0.06), "black", LOOKS])
	_piece(at(0, y, z), parts)
	light_up(Vector3(0, y + 0.1, z), 22.0 if z > 0.0 else 14.8, 2.0, 5.0, Color(1.0, 0.74, 0.44))


# ------------------------------------------------------------------ the crossing and the bells

func _crossing() -> void:
	var top := BELFRY - 0.4
	for z in [-8.0, 8.0]:
		fill(-9.2, -6.8, FLOOR, top, z - 1.2, z + 1.2, "pale")
	once(func() -> void:
		# A walk round it on beams.
		slab(-9.2, 9.2, -9.2, 9.2, WALK, "copper", 0.25, [[-4.8, 4.8, -4.8, 4.8]])
		for s: float in [-1.0, 1.0]:
			_rail(Vector3(-4.8, WALK, s * 4.84), Vector3(4.8, WALK, s * 4.84))
			_rail(Vector3(s * 4.84, WALK, -4.8), Vector3(s * 4.84, WALK, 4.8))
			_rail(Vector3(-6.8, WALK, s * 9.16), Vector3(6.8, WALK, s * 9.16)))
	_rail(Vector3(-9.16, WALK, -2.7), Vector3(-9.16, WALK, 6.8))
	_rail(Vector3(-9.16, WALK, -6.8), Vector3(-9.16, WALK, -4.9))
	crate(-6.0, WALK, 6.0, 0.9, 0.9, 20)
	# The arches that carry the tower, and its walls, with windows into the roof.
	for s: float in [-1.0, 1.0]:
		overhead = true
		once(func() -> void:
			fill(-6.8, 6.8, VAULT - 0.9, VAULT + 0.3, s * 9.2, s * 8.2, "pale"))
		extrude(at(-6.8, VAULT - 0.9, s * 8.7), [Vector2(0, -2.4), Vector2(4.6, 0.0), Vector2(0, 0)], 0.9, "pale")
		extrude(at(-8.7, VAULT - 0.9, s * -6.8, 90), [Vector2(0, 0), Vector2(0, -2.4) , Vector2(4.6 * s, 0.0)], 0.9, "pale")
		overhead = false
	overhead = true
	fill(-9.2, -8.2, VAULT - 0.9, VAULT + 0.3, -6.8, 6.8, "pale")
	overhead = false
	fill(-9.2, -8.4, VAULT + 0.3, BELFRY, -9.2, 9.2, "concrete")
	once(func() -> void:
		for s: float in [-1.0, 1.0]:
			fill(-8.4, 8.4, VAULT + 0.3, BELFRY, minf(s * 9.2, s * 8.4), maxf(s * 9.2, s * 8.4), "concrete")
		slab(-8.4, 8.4, -8.4, 8.4, BELFRY, "copper", 0.4, [[-6.74, -5.5, -8.4, -7.1], [5.5, 6.74, -8.4, -7.1], [-1.4, 1.4, -1.4, 1.4]]))
	ladder(Vector3(-6.74, WALK, -7.8), BELFRY, Vector3.RIGHT, "dark", 0.05)
	# The room for the bells, open to the four winds.
	once(func() -> void:
		storey(-9.2, 9.2, -9.2, 9.2, BELFRY, 5.0, "concrete", {
			"w": [gap(-4.2, 2.4, 3.6, 0.95), gap(0.2, 2.4, 3.6, 0.95), gap(4.6, 2.4, 3.6, 0.95)], "e": [gap(-4.2, 2.4, 3.6, 0.95), gap(0.2, 2.4, 3.6, 0.95), gap(4.6, 2.4, 3.6, 0.95)],
			"s": [gap(0, 2.4, 3.6, 0.95), gap(-3.9, 2.0, 3.6, 0.95), gap(3.9, 2.0, 3.6, 0.95)], "n": row(-4.6, 4.6, 3, gap(0, 2.4, 3.6, 0.95))}, 0.8)
		_bell(0, BELFRY + 1.7, 0, 1.25)
		overhead = true
		block(at(0, BELFRY + 3.95, 0), Vector3(16.8, 0.3, 0.3), "timber")
		fill(-9.6, 9.6, BELFRY + 5.0, BELFRY + 5.5, -9.6, 9.6, "pale")
		hollow(SHED, func() -> void: lathe(at(0, BELFRY + 5.5, 0), [Vector2(9.0, 0.0), Vector2(5.4, 4.4), Vector2(0.14, 21.0)], 8, "teal"))
		detail(at(0, BELFRY + 27.4, 0), Vector3(0.16, 2.6, 0.16), "yellow")
		detail(at(0, BELFRY + 27.8, 0), Vector3(1.3, 0.16, 0.16), "yellow")
		overhead = false
		rail_x(-1.46, -1.52, 1.52, BELFRY, "plank")
		rail_x(1.46, -1.52, 1.52, BELFRY, "plank")
		rail_z(-1.46, -1.4, 1.4, BELFRY, "plank")
		rail_z(1.46, -1.4, 1.4, BELFRY, "plank"))
	_bell(-4.8, BELFRY + 2.2, 0, 0.85)
	detail(at(-4.8, BELFRY + 3.75, 0), Vector3(0.1, 0.5, 0.1), "black")
	overhead = true
	for z in [-9.4, 9.4]:
		lathe(at(-9.4, BELFRY + 5.5, z), [Vector2(0.9, 0.0), Vector2(0.9, 1.2), Vector2(0.08, 5.0)], 8, "pale")
	overhead = false
	crates(-6.6, BELFRY, 6.4, 90, false)
	barrel(-7.6, BELFRY, -3.4)
	once(func() -> void:
		light_up(Vector3(0, WALK + 3.4, 0), 18.0, 0.8, 4.0))


# ------------------------------------------------------------------ the crypt

func _crypt() -> void:
	var y := CRYPT
	var roof := FLOOR - 0.6
	once(func() -> void:
		slab(-12.0, 12.0, -38.4, -2.0, y, "cement", 0.4)
		_wall(true, -38.6, -12.4, 12.4, y - 0.4, roof, "wall", [[-9.0, 2.6, 3.2], [0.0, 2.4, 3.9], [9.0, 2.6, 3.2]], 0.4, "")
		fill(-12.4, 12.4, y - 0.4, roof, -2.0, -1.6, "wall"))
	fill(-12.4, -12.0, y - 0.4, roof, -38.4, -2.0, "wall")
	# The stairs from the aisles of the choir.
	flight(Vector3(-10.25, y, -21.0), Vector3(-10.25, FLOOR, -14.2), 1.86, "steel", "steel", [])
	for x in [-11.24, -9.26]:
		fill(x - 0.06, x + 0.06, FLOOR, FLOOR + 1.0, -21.0, -14.2, "plank")
	fill(-11.3, -9.2, FLOOR, FLOOR + 1.0, -21.12, -21.0, "plank")
	# The one behind the altar comes down facing north.
	once(func() -> void:
		flight(Vector3(0, y, -38.4), Vector3(0, FLOOR, -45.2), 2.2, "steel", "steel", []))
	fill(-1.5, -1.1, y - 0.4, roof, -45.4, -38.8, "wall")
	once(func() -> void: fill(-1.5, 1.5, y - 0.4, roof, -45.6, -45.2, "wall"))
	# Piers, low arches, and the dead.
	for z in [-33.0, -26.6, -13.0, -6.6]:
		for x in [-4.2] + ([-8.4] if z < -24.0 or z > -8.0 else []):
			column(x, z, y, roof, 1.0, "concrete")
			overhead = true
			lathe(at(x, roof - 0.8, z), [Vector2(0.62, 0.0), Vector2(1.5, 0.8)], 8, "concrete")
			overhead = false
	_tomb(-6.4, -29.8, 0, y)
	_tomb(-6.4, -23.0, 90, y)
	_tomb(-4.4, -9.8, 0, y)
	_tomb(-10.6, -26.6, 0, y)
	once(func() -> void:
		_tomb(0, -30.0, 0, y)
		partition_x(-10.2, -2.6, 2.6, y, y + 2.4, "red"))
	partition_z(-7.4, -9.0, -2.0, y, roof, "copper", [door(-5.6)])
	lockers(-10.2, y, -2.4, 3.0, 180, "yellow", 1.8)
	crates(-10.6, y, -7.6, 0)
	rack(-11.4, y, -11.2, 3.4, 90, 2.4, 0.8, "dark", 3)
	barrel(-6.8, y, -15.4)
	barrel(-6.1, y, -15.0)
	once(func() -> void: light_up(Vector3(0, roof - 0.7, -20.0), 10.0, 1.2, 2.6, Color(1.0, 0.75, 0.48)))
	for p: Vector2 in [Vector2(-2.6, -20.0), Vector2(-9.0, -31.0), Vector2(-9.4, -5.4)]:
		detail(at(p.x, roof - 0.35, p.y), Vector3(0.24, 0.3, 0.24), "lamp")
		if p.y < -30.0:
			light_up(Vector3(p.x, roof - 0.7, p.y), 14.0, 1.2, 2.2, Color(1.0, 0.75, 0.48))

	# The passages to the tombs in the graveyard, and one that joins them.
	fill(-10.6, -7.4, y - 0.4, y, -68.0, -38.8, "cement")
	fill(-10.9, -10.5, y - 0.4, 1.9, -74.0, -38.8, "wall")
	_wall(false, -7.3, -74.0, -38.8, y, 1.9, "wall", [door(-57.0, 2.6, 2.6)], 0.4, "")
	once(func() -> void:
		fill(-7.4, 7.4, y - 0.4, y - 0.01, -58.6, -55.4, "cement")
		fill(-7.1, 7.1, y - 0.4, 1.9, -58.9, -58.5, "wall")
		fill(-7.1, 7.1, y - 0.4, 1.9, -55.5, -55.1, "wall")
		overhead = true
		fill(-7.1, 7.1, 1.5, 1.9, -58.5, -55.5, "wall")
		overhead = false)
	overhead = true
	fill(-10.5, -7.5, 1.5, 1.9, -68.8, -38.8, "wall")
	overhead = false
	crate(-9.9, y, -47.4, 0.9, 0.9, 10)
	barrel(-8.0, y, -63.8)
	_tomb(-3.6, -57.9, 90, y)
	for z in [-50.0, -63.0]:
		detail(at(-9.0, 1.35, z), Vector3(0.24, 0.3, 0.24), "lamp")
	light_up(Vector3(-9.0, 0.9, -54.0), 8.9, 1.0, 1.9, Color(1.0, 0.75, 0.48))
	flight(Vector3(-9.0, y, -68.0), Vector3(-9.0, GRAVES + 0.15, -73.4), 3.0, "steel", "steel", [])
	fill(-10.9, -7.1, y - 0.4, GRAVES - 0.3, -73.8, -73.4, "wall")


# ------------------------------------------------------------------ round the cloister

const CLOISTER := [-56.0, -24.0, 14.0, 50.0]
const GARTH := [-51.6, -28.4, 18.4, 45.6]

## A covered walk round a garden. One can walk on its roof, from the library to the
## refectory and over a bridge into the cathedral.
func _cloister() -> void:
	var x0: float = CLOISTER[0]
	var x1: float = CLOISTER[1]
	var z0: float = CLOISTER[2]
	var z1: float = CLOISTER[3]
	slab(x0, x1, z0, z1, FLOOR, "tiles", 0.5, [GARTH])
	slab(x0, x1, z0, z1, UPPER, "cement", 0.3, [GARTH])
	wall_x(z0 + 0.25, x0, x1, FLOOR, UPPER - 0.3, "concrete", [door(-40, 2.6, 2.8), gap(-49, 1.6, 2.6, 1.3), gap(-31, 1.6, 2.6, 1.3)], 0.5)
	wall_z(x1 - 0.25, z0 + 0.5, z1, FLOOR, UPPER - 0.3, "concrete", [door(41, 2.4, 2.8), door(20, 2.4, 2.8), gap(30.5, 1.6, 2.6, 1.3)], 0.5)
	# The arches to the garden: a low wall between piers, open in the middle of each side.
	var along: Array = [door(-40, 2.8, 2.8)]
	for m: float in [-49.4, -46.2, -43.0, -37.0, -33.8, -30.6]:
		along.append(gap(m, 2.4, 2.8, 0.85))
	for z in [GARTH[2] - 0.2, GARTH[3] + 0.2]:
		wall_x(z, GARTH[0] - 0.4, GARTH[1] + 0.4, FLOOR, UPPER - 0.3, "pale", along, 0.4)
	var up: Array = [door(32, 2.8, 2.8)]
	for m: float in [20.6, 23.8, 27.0, 37.0, 40.2, 43.4]:
		up.append(gap(m, 2.4, 2.8, 0.85))
	for x in [GARTH[0] - 0.2, GARTH[1] + 0.2]:
		wall_z(x, GARTH[2], GARTH[3], FLOOR, UPPER - 0.3, "pale", up, 0.4)
	for m: float in [-49.4, -46.2, -43.0, -40.0, -37.0, -33.8, -30.6]:
		for z in [GARTH[2] - 0.2, GARTH[3] + 0.2]:
			_point(at(m, FLOOR + 2.8, z), 2.4 if m != -40.0 else 2.8, 0.7, 0.36, "pale")
	for m: float in [20.6, 23.8, 27.0, 32.0, 37.0, 40.2, 43.4]:
		for x in [GARTH[0] - 0.2, GARTH[1] + 0.2]:
			_point(at(x, FLOOR + 2.8, m, 90), 2.4 if m != 32.0 else 2.8, 0.7, 0.36, "pale")
	# The parapet of the walk above, and the stairs to it from the garden.
	parapet(GARTH[0] - 0.4, GARTH[1] + 0.4, GARTH[2] - 0.4, GARTH[3] + 0.4, UPPER, "pale", {"n": [[-36.6, 2.0]]}, 0.9)
	parapet(x0, x1, z0, z1, UPPER, "pale", {"w": null, "n": null, "e": [[35, 2.4]]}, 0.9)
	flight(Vector3(-44.0, HILL, 44.4), Vector3(-37.6, UPPER, 44.4), 1.9, "steel", "steel")
	fill(-37.6, -35.6, UPPER - 0.2, UPPER, 43.4, 45.6, "steel")
	_rail(Vector3(-37.6, UPPER, 43.44), Vector3(-35.6, UPPER, 43.44))
	_rail(Vector3(-35.64, UPPER, 43.4), Vector3(-35.64, UPPER, 45.6))
	post(-35.9, HILL, 43.7, UPPER - HILL - 0.2, 0.2, "steel")
	# The bridge.
	flight(Vector3(-24.0, UPPER, 35), Vector3(-20.0, GALLERY, 35), 2.0, "steel", "steel")
	fill(-20.0, -AISLE, GALLERY - 0.2, GALLERY, 33.9, 36.1, "steel")
	for z in [33.96, 36.04]:
		rail_x(z, -20.0, -AISLE, GALLERY, "steel")
	# The garden.
	well(-40, HILL, 32, 0.4)
	for h: Array in [[-46.4, 25.0, 6.0, 0], [-33.6, 25.0, 6.0, 0], [-46.4, 38.6, 6.0, 0], [-33.6, 38.6, 6.0, 0], [-49.0, 28.0, 5.0, 90], [-31.0, 28.0, 5.0, 90], [-31.0, 36.0, 4.0, 90]]:
		hedge(h[0], HILL, h[1], h[2], h[3], 1.0, 0.8)
	tree(-46.4, HILL, 21.6, 7.5, 5.0, 20)
	tree(-33.4, HILL, 41.6, 6.5, 4.4, 70)
	bench(-40, HILL, 27.4, 0)
	bush(-33.4, HILL, 21.8, 2.0)
	bush(-47.4, HILL, 35.4, 1.8, "hedge")
	# In the walk, and on it.
	for p: Vector2 in [Vector2(-54.6, 22.0), Vector2(-26.2, 26.0), Vector2(-45.0, 48.6), Vector2(-35.0, 15.6)]:
		var wide := p.x < -54.0 or p.x > -27.0
		bench(p.x + (0.4 if p.x > -27.0 else 0.0) if wide else p.x, FLOOR, p.y, (90.0 if p.x < -40.0 else 270.0) if wide else (180.0 if p.y > 30.0 else 0.0), 2.2)
	crates(-53.6, UPPER, 16.8, 20, false)
	crates(-26.8, UPPER, 24.0, 90)
	crate(-31.0, UPPER, 47.8, 1.0, 1.0, 10)
	planter(-40, UPPER, 16.0, 4.0)
	wall_lamp(-40, FLOOR + 3.1, 14.55, 0, 13.0, 1.2, 0.15)


## Eight-sided, with glass on six sides and one pillar that carries the roof.
func _chapter_house() -> void:
	var x := -62.0
	var z := 20.0
	_floor_eight(x, z, 6.0, FLOOR, "tiles")
	_octagon(x, FLOOR, z, 6.0, 6.0, 0.6, "pale", [2, 6], 2.6, 1.1, 4.6, Vector2i(2, 3), [0])
	column(x, z, FLOOR, FLOOR + 6.0, 0.9, "concrete")
	overhead = true
	lathe(at(x, FLOOR + 4.8, z), [Vector2(0.6, 0.0), Vector2(2.0, 1.2)], 8, "pale")
	hollow(SHED, func() -> void: lathe(at(x, FLOOR + 6.0, z), [Vector2(6.5, 0.0), Vector2(6.5, 0.2), Vector2(0.14, 6.4)], 8, "teal"))
	overhead = false
	for i in [1, 3, 5, 7]:
		block(at(x, FLOOR + 0.22, z, i * 45.0) * at(0, 0, 4.9), Vector3(3.4, 0.44, 0.6), "wood")
	table(x + 0.2, FLOOR, z - 2.6, 2.4)
	light_up(Vector3(x + 1.4, FLOOR + 4.2, z), 12.0, 0.35, 1.2)


func _floor_eight(x: float, z: float, r: float, top: float, color: String) -> void:
	lathe(at(x, top - 0.6, z), [Vector2(r, 0.0), Vector2(r, 0.6)], 8, color)


## Two floors of bookcases, west of the cloister.
func _library() -> void:
	slab(-68, -56, 27, 50, FLOOR, "carpet", 0.5)
	storey(-68, -56, 27, 50, FLOOR, 3.6, "concrete", {
		"w": [win(31, 2.0, 2.7, 0.95), door(38.6), win(48.5, 1.6, 2.7, 0.95)], "e": [door(32.0), win(45, 2.0, 2.7, 1.0)],
		"s": [win(-60, 1.8, 2.6, 1.0)], "n": []}, 0.4)
	slab(-68, -56, 27, 50, UPPER, "cement", 0.3, [[-67.6, -65.58, 40.2, 46.2]])
	storey(-68, -56, 27, 50, UPPER, 3.6, "concrete", {
		"w": row(31, 46, 4, win(0, 2.0, 2.7, 0.95)), "e": [win(31, 2.0, 2.7, 0.95), door(40.4), win(46, 2.0, 2.7, 0.95)],
		"s": row(-64.0, -60.0, 4, win(0, 0.7, 2.7, 0.9)), "n": [door(-59.0)]}, 0.4)
	gable(-68, -56, 27, 50, UPPER + 3.6, 3.0, false, "red", "concrete")
	flight(Vector3(-66.65, FLOOR, 46.2), Vector3(-66.65, UPPER, 40.2), 1.9, "steel", "steel", [-1])
	rail_z(-65.52, 40.2, 46.2, UPPER, "plank")
	rail_x(46.26, -67.6, -65.46, UPPER, "plank")
	for z in [29.4, 34.6, 42.0, 45.6]:
		_books(-60.6, FLOOR, z, 5.6 if z != 34.6 else 4.4)
	_books(-65.4, FLOOR, 34.4, 3.0)
	for z in [29.6, 33.4, 37.2, 43.6, 47.4]:
		_books(-60.4 if z != 43.6 else -61.4, UPPER, z, 4.6)
	_books(-66.0, UPPER, 33.4, 2.6)
	table(-63.6, FLOOR, 38.6, 2.4, 90)
	table(-64.4, UPPER, 29.0, 2.2)
	crate(-66.6, UPPER, 37.0, 0.9, 0.8, 5)
	strip_light(-62, UPPER - 0.3, 36, false, 15.0, 0.5, 1.6, Color(1.0, 0.86, 0.62))
	strip_light(-63, UPPER - 0.3, 43.8, false)


## A bookcase, `long` metres along X: boards at the back and between, and books on
## both sides, with room to look and shoot through over the lower ones.
func _books(x: float, y: float, z: float, long: float) -> void:
	var parts := [
		[Vector3(0, 0.6, 0), Vector3(long, 1.2, 0.5), "timber", BOARD],
		[Vector3(0, 2.0, 0), Vector3(long, 0.7, 0.42), "timber", BOARD]]
	for e: float in [-1.0, 1.0]:
		parts.append([Vector3(e * (long * 0.5 + 0.03), 1.2, 0), Vector3(0.06, 2.4, 0.56), "wood", 0.0])
	var colors := ["red", "navy", "green", "yellow", "teal", "carpet", "olive"]
	for s: float in [-1.0, 1.0]:
		for shelf: Array in [[0.12, 0.42, 0.25], [0.66, 0.42, 0.25], [1.72, 0.44, 0.21]]:
			var from := -long * 0.5 + 0.06
			var i := 0
			while from < long * 0.5 - 0.5:
				var wide := 0.5 + 0.7 * fposmod(sin(x + from * 7.0 + z * 3.0 + shelf[0] * 5.0 + s) * 43.7, 1.0)
				wide = minf(wide, long * 0.5 - 0.06 - from)
				parts.append([at(from + wide * 0.5, shelf[0] + shelf[1] * 0.5 - 0.02 * (i % 2), s * shelf[2], 90.0 - 90.0 * s), Vector3(wide - 0.03, shelf[1] - 0.05 * (i % 3), 0.06), colors[(i + roundi(z) + int(shelf[0] * 3.0)) % colors.size()], FACE])
				from += wide
				i += 1
	_piece(at(x, y, z), parts)


## North of the cloister: a hall to eat in with the kitchen beside it, and over the
## hall where everybody slept.
func _refectory() -> void:
	slab(-56, -28, 50, 62, FLOOR, "tiles", 0.5)
	storey(-56, -28, 50, 62, FLOOR, 3.6, "concrete", {
		"w": null, "e": [door(56, 2.2, 2.6)], "s": [door(-52, 2.2, 2.6), win(-44, 2.0, 2.6, 1.0), door(-33, 2.2, 2.6)],
		"n": [win(-52, 2.2, 2.7, 0.95), win(-47, 2.2, 2.7, 0.95), door(-42, 2.6, 2.7)]}, 0.4)
	slab(-56, -28, 50, 62, UPPER, "cement", 0.3, [[-37.4, -31.4, 59.58, 61.6]])
	storey(-56, -28, 50, 62, UPPER, 3.2, "concrete", {
		"w": [win(56, 2.0, 2.4, 0.95)], "e": [win(53, 2.0, 2.4, 0.95)], "s": [door(-50), win(-42, 2.4, 2.4, 0.95), door(-31)],
		"n": row(-52.5, -40.5, 3, win(0, 2.2, 2.4, 0.95))}, 0.4)
	gable(-56, -28, 50, 62, UPPER + 3.2, 3.2, true, "red", "concrete")
	flight(Vector3(-37.4, FLOOR, 60.6), Vector3(-31.4, UPPER, 60.6), 2.0, "steel", "steel", [1])
	rail_x(59.52, -37.4, -31.4, UPPER, "plank")
	rail_z(-37.46, 59.46, 61.6, UPPER, "plank")
	for z in [54.0, 57.4]:
		table(-46.4, FLOOR, z, 5.0)
		table(-38.4 + (0.6 if z > 55.0 else 0.0), FLOOR, z, 4.0)
		for off: float in [-0.9, 0.9]:
			bench(-46.4, FLOOR, z + off, 0 if off < 0.0 else 180, 4.6)
	_statue(-29.6, FLOOR, 52.0, 0.8)
	for x in [-49.5, -44.6]:
		_hanging(x, FLOOR + 1.9, 61.58, 180, "red")
	for x in [-48.6, -40.4, -36.4]:
		_hanging(x, FLOOR + 1.9, 50.42, 0, "teal" if x > -45.0 else "red")
	counter(-29.4, FLOOR, 58.8, 2.0, 270)
	# Beds, with partitions between them.
	partition_z(-45.6, 53.2, 61.6, UPPER, UPPER + 3.2, "teal", [door(55.0)])
	partition_z(-37.0 - 1.4, 50.4, 58.0, UPPER, UPPER + 3.2, "olive", [door(52.0)])
	for b: Array in [[-54.4, 60.2], [-51.2, 60.2], [-48.0, 60.2], [-43.4, 60.2], [-41.0, 60.2], [-36.6, 51.8], [-34.6, 51.8]]:
		hollow(BOARD, func() -> void: block(at(b[0], UPPER + 0.2, b[1]), Vector3(1.0, 0.4, 2.0), "plank"))
		detail(at(b[0], UPPER + 0.44, b[1]), Vector3(0.94, 0.1, 1.9), "rug")
	lockers(-55.2, UPPER, 53.4, 2.2, 90, "steel", 1.9)
	lockers(-29.0 + 0.2, UPPER, 57.6, 2.4, 270, "steel", 1.9)
	strip_light(-44, UPPER - 0.3, 56, true, 16.0, 0.5, 1.7, Color(1.0, 0.86, 0.62))
	strip_light(-37, UPPER - 0.3, 56, true)
	# The kitchen.
	slab(-68, -56, 50, 62, FLOOR, "cement", 0.5)
	storey(-68, -56, 50, 62, FLOOR, 3.6, "wall", {
		"w": [door(53.0, 2.0), win(58, 2.2, 2.6, 1.0)], "e": [door(59.4, 2.0), win(54.4, 2.6, 2.2, 1.1)], "s": [], "n": [door(-60, 2.0), win(-65, 2.0, 2.6, 1.0)]}, 0.4)
	slab(-68, -56, 50, 62, UPPER, "concrete", 0.3)
	parapet(-68, -56, 50, 62, UPPER, "concrete", {"s": null, "e": null}, 0.9)
	fill(-67.6, -64.2, FLOOR, FLOOR + 2.4, 55.0 - 0.6, 56.6, "concrete")
	detail(at(-64.17, FLOOR + 0.7, 55.5), Vector3(0.06, 0.8, 1.2), "lamp")
	counter(-61.6, FLOOR, 56.4, 3.0, 90)
	counter(-61.6, FLOOR, 52.0, 2.4, 0, "steel")
	lockers(-57.8, FLOOR, 50.8, 2.0, 0, "steel", 2.0)
	barrel(-66.8, FLOOR, 60.8)
	barrel(-66.0, FLOOR, 61.0)
	machine(-62.0, UPPER, 58.0, 2.2, 1.5, 1.6, 0, "dark")
	overhead = true
	fill(-67.4, -65.8, UPPER, UPPER + 3.4, 54.8, 56.4, "concrete")
	overhead = false
	crates(-59.4, UPPER, 54.0, 0)
	light_up(Vector3(-62, UPPER - 0.8, 55), 6.0, 0.9, 2.2, Color(1.0, 0.7, 0.42))


# ------------------------------------------------------------------ the palace

func _palace() -> void:
	var x0 := -64.0
	var x1 := -40.0
	var z0 := -50.0
	var z1 := -31.0
	slab(x0, x1, z0, z1, FLOOR, "tiles", 0.5)
	storey(x0, x1, z0, z1, FLOOR, 3.6, "pale", {
		"w": [win(-46, 2.2, 2.7, 0.95), door(-37.4, 2.0)], "e": [door(-45, 2.0), win(-39, 2.2, 2.7, 0.95)],
		"n": [win(-60, 2.4, 2.7, 0.95), win(-56, 2.4, 2.7, 0.95), door(-52, 3.0, 2.8), win(-48, 2.4, 2.7, 0.95), win(-44, 2.4, 2.7, 0.95)],
		"s": [win(-60, 2.4, 2.7, 0.95), door(-52, 2.2, 2.6), win(-44, 2.4, 2.7, 0.95)]}, 0.45)
	var well_hole := [-55.0, -49.0, -41.72, -39.6]
	slab(x0, x1, z0, z1, UPPER, "cement", 0.3, [well_hole])
	storey(x0, x1, z0, z1, UPPER, 3.4, "pale", {
		"w": [win(-46, 2.2, 2.5, 0.95), win(-36, 2.2, 2.5, 0.95)], "e": [win(-45, 2.2, 2.5, 0.95), door(-35, 2.0)],
		"n": [win(-60, 2.4, 2.5, 0.95), win(-56, 2.4, 2.5, 0.95), door(-52, 2.0), win(-48, 2.4, 2.5, 0.95), win(-44, 2.4, 2.5, 0.95)],
		"s": row(-60, -44, 4, win(0, 2.4, 2.5, 0.95))}, 0.45)
	gable(x0, x1, z0, z1, UPPER + 3.4, 4.6, true, "navy", "pale")
	flight(Vector3(-49.0, FLOOR, -40.66), Vector3(-55.0, UPPER, -40.66), 1.9, "dark", "dark")
	guard(well_hole, UPPER, "plank", ["x0"])
	marking(Vector3(-52, FLOOR, -34.6), 2.2, 6.4, "carpet")
	# Rooms below: a hall through the middle, an office, a chapel, a cellar for wine.
	partition_z(-56.6, -49.55, -31.45, FLOOR, FLOOR + 3.6, "red", [door(-34.6), door(-46.4)])
	partition_z(-46.6, -49.55, -31.45, FLOOR, FLOOR + 3.6, "navy", [door(-36.6), door(-46.8)])
	partition_x(-41.0, -63.55, -56.66, FLOOR, FLOOR + 3.6, "red", [door(-58.4)])
	partition_x(-42.6, -46.54, -40.45, FLOOR, FLOOR + 3.6, "navy")
	counter(-60.4, FLOOR, -35.4, 2.4, 90, "timber")
	_books_wood(-63.0, FLOOR, -33.4, 3.0, 90)
	table(-60.8, FLOOR, -46.4, 3.6)
	rack(-42.0, FLOOR, -49.0, 3.0, 0, 2.3, 0.8, "dark", 3)
	for p: Vector2 in [Vector2(-41.4, -43.6), Vector2(-42.2, -43.4), Vector2(-45.6, -49.0)]:
		barrel(p.x, FLOOR, p.y)
	for z in [-33.4, -35.0, -38.8]:
		_pew(-43.7, z, 3.0)
	_statue(-53.8, FLOOR, -48.4, 0.8)
	for z in [-37.6, -43.6]:
		_hanging(-56.5, FLOOR + 1.9, z, 90, "navy")
		_hanging(-46.7, FLOOR + 1.9, z - 1.0 if z < -40.0 else z - 2.0, 270, "red")
		_hanging(-46.5, UPPER + 1.8, z + 1.0, 270, "teal")
	bench(-56.1, FLOOR, -37.6, 90, 2.2)
	bench(-47.1, FLOOR, -43.6, 270, 2.2)
	table(-51.6, FLOOR, -45.2, 2.6)
	# Rooms above, and a balcony over the door.
	partition_z(-57.0, -49.55, -31.45, UPPER, UPPER + 3.4, "green", [door(-38.0)])
	partition_z(-46.4, -49.55, -31.45, UPPER, UPPER + 3.4, "yellow", [door(-34.6), door(-46.8)])
	partition_x(-43.4, -46.34, -40.45, UPPER, UPPER + 3.4, "yellow")
	fill(-54.0, -50.0, UPPER - 0.25, UPPER, -31.0, -28.6, "dark")
	_rail(Vector3(-54.0, UPPER, -28.64), Vector3(-50.0, UPPER, -28.64))
	_rail(Vector3(-53.96, UPPER, -31.0), Vector3(-53.96, UPPER, -28.7))
	_rail(Vector3(-50.04, UPPER, -31.0), Vector3(-50.04, UPPER, -28.7))
	for x in [-53.8, -50.2]:
		hollow(SHED, func() -> void: lathe(at(x, HILL, -28.9), [Vector2(0.22, -0.2), Vector2(0.18, UPPER - HILL - 0.25)], 8, "dark"))
	hollow(BOARD, func() -> void: block(at(-61.6, UPPER + 0.35, -46.4), Vector3(2.2, 0.4, 2.4), "timber"))
	hollow(BOARD, func() -> void: block(at(-62.8, UPPER + 0.7, -46.4), Vector3(0.14, 1.4, 2.4), "timber"))
	_books_wood(-58.6, UPPER, -48.6, 2.6, 0)
	table(-51.4, UPPER, -46.8, 3.0)
	_books_wood(-51.6, UPPER, -49.0, 4.0, 0)
	counter(-43.4, UPPER, -47.6, 2.2, 0)
	crates(-54.4, UPPER, -34.0, 90, false)
	strip_light(-51.6, UPPER - 0.3, -36, true, 11.5, 0.5, 1.6, Color(1.0, 0.86, 0.62))
	strip_light(-60.6, UPPER - 0.3, -45, true)
	light_up(Vector3(-51.6, UPPER + 3.0, -38), 11.5, 0.4, 1.5)
	# The bridge from there to the gallery over the choir.
	fill(-40.0, -25.0, UPPER - 0.25, UPPER, -36.2, -33.8, "steel")
	flight(Vector3(-25.0, UPPER, -35), Vector3(-21.0, GALLERY, -35), 2.0, "steel", "steel")
	fill(-21.0, -AISLE, GALLERY - 0.2, GALLERY, -36.1, -33.9, "steel")
	hollow(SHED, func() -> void:
		for z in [-36.12, -33.88]:
			wall_x(z, -40.0, -25.0, UPPER, UPPER + 2.6, "green", [win(-36.4, 4.0, 2.0, 1.0), win(-29.2, 4.0, 2.0, 1.0)], 0.16))
	overhead = true
	hollow(SHED, func() -> void: extrude(at(-32.5, UPPER + 2.6, -35, 90), [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, 0.9)], 15.2, "navy"))
	overhead = false
	for z in [-36.04, -33.96]:
		rail_x(z, -21.0, -AISLE, GALLERY, "steel")
	for x in [-34.0, -26.4]:
		column(x, -35, HILL - 0.3, UPPER - 0.25, 0.9, "concrete")
	# The court in front of it.
	wall_x(-15.4, x0 - 2, x1 + 4, HILL, HILL + 1.9, "pale", [[-52, 4.0, 9.0], [-40.4, 2.2, 9.0]], 0.4)
	wall_z(x1 + 3.8, -29, -15.6, HILL, HILL + 1.9, "pale", [[-24, 2.6, 9.0]], 0.4)
	vehicle("estate", Vector3(-58.6, HILL, -24.0), 100.0, "black")
	vehicle("car", Vector3(-43.6, HILL, -19.4), 190.0, "red")
	hedge(-60.6, HILL, -19.0, 6.0, 0, 1.1)
	hedge(-46.0, HILL, -27.0, 5.0, 0, 1.1)
	fill(-53.4, -50.6, HILL - 0.2, HILL + 0.85, -23.4, -20.6, "cement")
	lathe(at(-52, HILL + 0.85, -22), [Vector2(0.7, 0.0), Vector2(0.3, 0.9), Vector2(0.5, 1.2)], 8, "pale")
	street_lamp(-56.0, HILL, -17.0, 180, 3.6, false)


## A hanging on a wall, as wide as a door, facing +Z: only to be seen.
func _hanging(x: float, y: float, z: float, yaw: float, color: String, trim := "yellow") -> void:
	_piece(at(x, y, z, yaw), [
		[Vector3(0, 0, 0.02), Vector3(1.1, 2.0, 0.05), color, FACE],
		[Vector3(0, -0.72, 0.03), Vector3(1.1, 0.14, 0.05), trim, FACE],
		[Vector3(0, 0.1, 0.03), Vector3(0.16, 1.0, 0.05), trim, FACE],
		[Vector3(0, 0.3, 0.03), Vector3(0.6, 0.16, 0.05), trim, FACE],
		[Vector3(0, 1.03, 0.04), Vector3(1.4, 0.07, 0.07), "timber", LOOKS]])


## The same bookcase against a wall, turned.
func _books_wood(x: float, y: float, z: float, long: float, yaw: float) -> void:
	var parts := [[Vector3(0, 1.1, 0), Vector3(long, 2.2, 0.45), "timber", BOARD]]
	var n := roundi(long / 0.8)
	for l in 3:
		for i in n:
			parts.append([Vector3(-long * 0.5 + (i + 0.5) * long / n, 0.45 + l * 0.66, 0), Vector3(long / n - 0.12, 0.46, 0.48), ["red", "green", "navy", "carpet"][(i + l * 2) % 4], FACE])
	_piece(at(x, y, z, yaw), parts)


# ------------------------------------------------------------------ the close

func _close() -> void:
	# A wall along the top of the hill, with a gate on the road.
	for run: Array in [[-62.0, -52.0], [-46.0, -14.0], [-9.0, -4.4], [4.4, 11.0], [27.0, 50.0], [66.0, 76.0]]:
		fill(-70.6, -70.0, HILL - 1.4, HILL + 1.3, run[0], run[1], "concrete")
	for z in [-3.7, 3.7]:
		fill(-71.2, -69.4, HILL - 1.4, HILL + 4.2, z - 0.8, z + 0.8, "concrete")
		overhead = true
		lathe(at(-70.3, HILL + 4.2, z, 45), [Vector2(1.2, 0.0), Vector2(0.08, 1.8)], 4, "slate")
		overhead = false
	overhead = true
	fill(-70.9, -69.7, HILL + 3.2, HILL + 4.0, -2.9, 2.9, "concrete")
	overhead = false
	# The green between that and the door of the west arm.
	tree(-60.0, HILL, 7.4, 10.0, 7.0, 10)
	tree(-46.0, HILL, -9.4, 9.0, 6.4, 50)
	tree(-36.0, HILL, 9.6, 8.0, 5.6, 30)
	pine(-33.0, HILL, -11.6, 8.0, 3.8)
	_statue(-44.0, HILL, 5.0, 1.3)
	hedge(-52.0, HILL, 6.6, 7.0, 0, 1.2)
	hedge(-53.0, HILL, -7.0, 7.0, 0, 1.2)
	hedge(-34.0, HILL, -5.6, 5.0, 90, 1.2)
	bench(-49.4, HILL, 4.4, 180)
	bench(-38.6, HILL, -4.6, 0)
	planter(-31.4, HILL, 5.4, 4.0, 90)
	vehicle("van", Vector3(-60.0, HILL, -4.6), 84.0, "sky")
	crates(-64.4, HILL, 4.0, 20)
	street_lamp(-41.0, HILL, -4.8, 0, 3.8)
	street_lamp(-65.0, HILL, -4.8, 0, 3.8, false)
	# Between the cloister and the cathedral.
	crates(-22.0, HILL, 17.0, 90, false)
	pallet(-20.8, HILL, 29.0, 90, 1.1, "wood")
	crates(-22.4, HILL, 46.0, 90)
	barrel(-20.4, HILL, 22.6)
	# The masons' scaffold on the choir: a ladder, two floors of boards, and a way in
	# where a window has been taken out.
	hollow(TIN, func() -> void:
		for x in [-22.7, -19.5]:
			for z in [-26.0, -23.95, -22.05, -20.0] if x < -20.0 else [-25.2, -20.8]:
				lathe(at(x, HILL, z), [Vector2(0.05, -0.2), Vector2(0.05, 8.2)], 6, "steel"))
	fill(-22.8, -19.3, GALLERY - 0.07, GALLERY, -26.2, -19.8, "plank")
	fill(-19.3, -AISLE, GALLERY - 0.07, GALLERY, -25.3, -20.7, "plank")
	fill(-22.0, -19.3, 5.9, 5.97, -26.2, -19.8, "plank")
	_rail(Vector3(-22.76, GALLERY, -26.2), Vector3(-22.76, GALLERY, -23.6))
	_rail(Vector3(-22.76, GALLERY, -22.4), Vector3(-22.76, GALLERY, -19.8))
	_rail(Vector3(-22.8, GALLERY, -26.16), Vector3(-19.3, GALLERY, -26.16))
	_rail(Vector3(-22.8, GALLERY, -19.84), Vector3(-19.3, GALLERY, -19.84))
	ladder(Vector3(-22.86, HILL, -23.0), GALLERY, Vector3.LEFT, "steel")
	detail(at(-22.7, HILL + 8.0, -23.0), Vector3(0.05, 0.05, 6.4), "steel")
	pallet(-26.0, HILL, -18.4, 0, 0.9, "pale")
	fill(-28.6, -27.2, HILL - 0.2, HILL + 1.2, -24.4, -23.0, "pale")
	fill(-28.4, -27.0, HILL - 0.2, HILL + 0.95, -21.6, -20.4, "concrete")
	vehicle("lorry", Vector3(-32.4, HILL, -22.0), 178.0, "yellow")
	crates(-24.4, HILL, -30.4, 0)
	machine(-22.0, HILL, -13.4, 1.6, 1.3, 1.2, 90, "orange")
	# South of the palace, down to the graveyard.
	tree(-34.0, HILL, -47.0, 8.0, 6.0, 0)
	hedge(-30.0, HILL, -52.6, 10.0, 0, 1.4)
	_tomb(-27.0, -42.6, 20, HILL)
	hedge(-52.0, HILL, -57.0, 14.0, 0, 1.4)
	bench(-46.0, HILL, -54.6, 180)
	pine(-66.6, HILL, -56.6, 8.0, 3.6)
	crates(-37.0, HILL, -58.4, 0, false)
	tree(-21.4, HILL, -58.0, 7.0, 5.0, 120)
	# The parvis.
	once(func() -> void:
		lathe(at(0, HILL, 63), [Vector2(1.9, -0.3), Vector2(1.9, 0.2)], 8, "pale")
		_statue(0, HILL + 0.2, 63, 1.5))
	for p: Array in [[-10.0, 63.0, 0], [-10.0, 74.0, 0], [-20.0, 68.0, 90]]:
		planter(p[0], HILL, p[1], 5.0, p[2])
	bench(-6.0, HILL, 73.4, 180)
	bench(-13.6, HILL, 66.0, 90)
	stall(-24.6, HILL, 60.6, 0, "red")
	vehicle("bus", Vector3(-34.0, HILL, 71.6), 84.0, "sky")
	vehicle("van", Vector3(-24.6, HILL, 76.0), 100.0, "red")
	crates(-46.4, HILL, 66.6, 0)
	crates(-15.0, HILL, 77.2, 20)
	fill(-7.6, -4.4, HILL - 0.4, HILL + 1.1, 78.4, 79.0, "concrete")
	fill(-20.0, -11.0, HILL - 1.4, HILL + 1.1, 79.4, 80.0, "concrete")
	fill(-46.0, -26.0, HILL - 1.4, HILL + 1.1, 79.4, 80.0, "concrete")
	tree(-54.0, HILL, 72.0, 9.0, 6.6, 80)
	tree(-62.0, HILL, 69.0, 8.0, 5.6, 20)
	bush(-49.0, HILL, 76.4, 2.2)
	hedge(-62.0, HILL, 76.0, 9.0, 0, 1.4)
	street_lamp(-17.0, HILL, 60.0, 0, 4.4)
	street_lamp(-40.0, HILL, 65.4, 0, 4.4, false)
	# The lane at the foot of the hill, north.
	crates(-8.0, 0, 88.4, 10)
	vehicle("car", Vector3(-15.4, 0, 88.6), 84.0, "yellow")
	once(func() -> void: dragon(0, 0, 86.0))
	pallet(-64.0, 0, 88.0, 30, 1.2)


# ------------------------------------------------------------------ the graveyard

func _graveyard() -> void:
	# Stones in rows, none quite upright.
	for i in 5:
		for k in 8:
			var x := -44.0 + k * 4.2 + (1.4 if i % 2 else 0.0)
			var z := -94.0 + i * 5.2
			var pick := fposmod(sin(x * 3.7 + z * 9.1) * 91.7, 1.0)
			if absf(x + 26.0) < 2.6 or pick < 0.16 or (x > -15.0 and z > -82.0) or x > -5.0:
				continue
			var tall := 0.85 + pick * 0.6
			var here := Transform3D(Basis(Vector3.UP, (pick - 0.5) * 0.3) * Basis(Vector3.RIGHT, (pick - 0.4) * 0.16), Vector3(x, ground(x, z), z))
			var parts := [[Vector3(0, tall * 0.5 - 0.1, 0), Vector3(0.8, tall + 0.2, 0.22), "pale" if pick > 0.6 else "cement", 0.0]]
			if pick > 0.7:
				parts.append([Vector3(0, tall + 0.2, 0), Vector3(0.16, 0.6, 0.16), "pale", LOOKS])
				parts.append([Vector3(0, tall + 0.28, 0), Vector3(0.44, 0.14, 0.15), "pale", LOOKS])
			elif pick < 0.4:
				parts.append([Vector3(0, 0.03, 1.1), Vector3(0.9, 0.1, 1.8), "cement", LOOKS])
			_piece(here, parts)
	_tomb(-38.0, -66.0, 80, ground(-38, -66) - 0.05)
	_tomb(-20.4, -88.0, 10, GRAVES)
	_tomb(-31.0, -78.6, 95, GRAVES)
	_tomb(-16.6, -65.0, 0, ground(-16.6, -65) - 0.05)
	for t: Array in [[-42.6, -71.4, 8.0], [-34.6, -86.6, 7.0], [-17.4, -75.6, 9.0], [-21.6, -96.0, 7.4], [-47.4, -86.0, 8.6], [-4.0, -89.0, 6.6], [-30.8, -62.0, 7.0]]:
		pine(t[0], ground(t[0], t[1]), t[1], t[2], 4.0)
	_statue(-26.0, GRAVES, -84.4, 1.3)
	bench(-28.8, GRAVES, -75.0, 90)
	bench(-6.0, GRAVES, -95.4, 0)
	# A house of the dead over each way out of the crypt.
	var y := GRAVES + 0.15
	slab(-13.0, -5.0, -80.6, -66.6, y, "slate", 0.5, [[-10.5, -7.5, -73.4, -68.8]])
	storey(-13.0, -5.0, -80.6, -66.6, y, 3.4, "wall", {
		"w": [door(-77.8, 1.8)], "e": [gap(-77.6, 1.4, 2.4, 1.1)], "s": [door(-9.0, 2.0, 2.6)], "n": []}, 0.5)
	gable(-13.0, -5.0, -80.6, -66.6, y + 3.4, 2.0, false, "steel", "wall")
	for x in [-10.56, -7.44]:
		rail_z(x, -73.4, -68.8, y, "plank")
	rail_x(-68.74, -10.62, -7.38, y, "plank")
	block(at(-6.3, y + 0.45, -74.6), Vector3(1.0, 0.9, 2.2), "cement")
	block(at(-11.7, y + 0.45, -74.6), Vector3(1.0, 0.9, 2.2), "cement")
	light_up(Vector3(-9.0, y + 2.8, -74.6), 9.0, 0.5, 1.0)
	# The wall between it and the orchard, with a roofed gate in the middle.
	for run: Array in [[-58.0, -48.0], [-44.0, -27.6], [-24.4, -12.0], [-9.0, -2.0]]:
		var low := minf(ground(run[0], -100.0), ground(run[1], -100.0))
		fill(run[0], run[1], low - 1.6, maxf(low, 0.0) + 2.4, -100.3, -99.7, "concrete")
	fill(-2.1, -1.7, 0.0, 3.4, -100.4, -99.6, "timber")
	once(func() -> void:
		overhead = true
		hollow(SHED, func() -> void: extrude(at(0, 3.4, -100), [Vector2(-3.0, 0), Vector2(3.0, 0), Vector2(0, 1.6)], 2.6, "red"))
		overhead = false)
	# Its west side, on the slope.
	fill(-50.6, -50.0, 0.0, GRAVES + 1.9, -96.0, -84.0, "concrete")
	fill(-50.6, -50.0, 0.0, GRAVES + 1.9, -80.0, -70.0, "concrete")
	pine(-58.0, ground(-58, -80), -80, 9.0, 4.4)
	hedge(-58.6, ground(-58.6, -90) - 0.1, -90, 8.0, 90, 1.5)
	tree(-62.0, ground(-62, -68), -68, 8.0, 6.0)
	hedge(-56.0, ground(-56, -72) - 0.2, -72, 6.0, 20, 1.5)
	bush(-64.0, ground(-64, -92), -92, 2.2)


# ------------------------------------------------------------------ the orchard and the herbs

func _orchard() -> void:
	for i in 5:
		for k in 3:
			var x := -38.0 + i * 8.2 + (2.0 if k % 2 else 0.0)
			var z := -115.6 + k * 6.2
			if absf(x) > 2.0:
				tree(x, ground(x, z), z, 5.6 + (i + k) % 3 * 0.6, 4.6, x * 20.0)
	for c: Array in [[-34.0, -108.0, 10, false], [-19.6, -115.4, 60, true], [-9.6, -108.6, 0, false], [-27.0, -120.0, 90, true]]:
		crates(c[0], ground(c[0], c[1]) - 0.02, c[1], c[2], c[3])
	# Hives.
	for p: Vector2 in [Vector2(-40.4, -104.6), Vector2(-38.6, -104.4), Vector2(-36.8, -104.6), Vector2(-14.6, -104.4), Vector2(-12.8, -104.6)]:
		crate(p.x, ground(p.x, p.y), p.y, 0.7, 0.9, 5, "plank")
		detail(at(p.x, ground(p.x, p.y) + 0.95, p.y, 5), Vector3(0.84, 0.1, 0.84), "timber")
	vehicle("cart", Vector3(-24.0, ground(-24, -106), -106), 120.0, "wood")
	once(func() -> void: well(0, ground(0, -111) - 0.05, -111, 0.4))
	hedge(-4.6, ground(-4.6, -117) - 0.1, -117, 5.0, 0, 1.3)
	# The herb garden, behind a wall of its own: beds, and a small glasshouse.
	wall_z(-42.8, -121, -103, 0, 2.0, "concrete", [[-112, 2.6, 9.0]], 0.5)
	for z in [-105.6, -109.0, -115.4, -118.8]:
		for x in [-62.0 + 4.4, -51.4]:
			if z < -108.0 and x < -55.0:
				continue
			planter(x + 0.4, 0, z, 4.6, 0, ["leaf", "hedge"][absi(int(z)) % 2], 0.5)
	_glasshouse(-59.4, -53.6, -119.0, -110.6)
	barrel(-45.0, 0, -104.4)
	bench(-46.0, 0, -112.0, 270)


## Panes on a frame of metal, over a low wall.
func _glasshouse(x0: float, x1: float, z0: float, z1: float) -> void:
	slab(x0, x1, z0, z1, 0.12, "paving", 0.4)
	storey(x0, x1, z0, z1, 0.12, 0.8, "concrete", {"n": [[(x0 + x1) * 0.5, 1.8, 9.0]]}, 0.25)
	tint = GlassPane.GREEN
	var bays := 3
	hollow(TIN, func() -> void:
		for i in bays + 1:
			var z := lerpf(z0 + 0.12, z1 - 0.12, float(i) / bays)
			for x: float in [x0 + 0.12, x1 - 0.12]:
				block(at(x, 1.72, z), Vector3(0.1, 1.6, 0.1), "green")
				if i < bays:
					pane(at(x, 1.7, z + (z1 - z0) / bays * 0.5, 90), Vector3((z1 - z0) / bays - 0.12, 1.5, 0.03))
			for s: float in [-1.0, 1.0]:
				overhead = true
				ramp(Vector3((x0 + x1) * 0.5 + s * (x1 - x0) * 0.5, 2.6, z), Vector3((x0 + x1) * 0.5, 4.0, z), 0.1, "green", 0.1)
				overhead = false
				if i < bays:
					var lean := atan2(1.4, (x1 - x0) * 0.5)
					pane(Transform3D(Basis(Vector3.BACK, -s * lean) * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3((x0 + x1) * 0.5 + s * (x1 - x0) * 0.25, 3.3, z + (z1 - z0) / bays * 0.5)), Vector3((z1 - z0) / bays - 0.12, Vector2(1.4, (x1 - x0) * 0.5).length() - 0.1, 0.03)))
	tint = GlassPane.CLEAR
	for x in [x0 + 0.9, x1 - 0.9]:
		counter(x, 0.12, (z0 + z1) * 0.5, z1 - z0 - 3.0, 90, "wood", 0.85, 0.8)
		detail(at(x, 1.1, (z0 + z1) * 0.5), Vector3(0.6, 0.3, z1 - z0 - 3.2), "leaf")


# ------------------------------------------------------------------ outside the walls

## Roofs of the town beyond the wall. Nobody gets there.
func _beyond() -> void:
	overhead = true
	for s: float in [1.0, -1.0]:
		for i in 13:
			var pick := fposmod(sin(i * 7.7 + s * 3.1) * 57.3, 1.0)
			var x := -110.0 + i * 8.6
			var z := s * (133.0 + pick * 7.0)
			var wide := 7.0 + pick * 1.4
			var high := 4.6 + fposmod(pick * 5.0, 1.0) * 3.4
			var yaw := 90.0 if i % 3 == 0 else 0.0
			block(at(x, high * 0.5 - 0.5, z), Vector3(wide, high + 1.0, wide + 2.0), ["pale", "concrete", "cement"][i % 3])
			extrude(at(x, high, z, yaw), [Vector2(-wide * 0.62, 0), Vector2(wide * 0.62, 0), Vector2(0, 3.6)], wide + 2.8, ["red", "red", "navy", "red", "steel"][i % 5])
	for t: Array in [[-168, 60, 9], [-166, 92, 8], [-169, -58, 9], [-167, -90, 10], [-150, 131, 9], [-130, 132, 8], [-150, -131, 9], [-128, -132, 10], [-166, 40, 8], [-166, -40, 8]]:
		tree(t[0], ground(t[0], t[1]) - 0.2, t[1], t[2], 6.6, t[0] * 3.0)
	overhead = false


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	hotspot(Vector3(-92.0, 0.0, 7.0))
	hotspot(Vector3(-92.0, 0.0, 26.0))
	hotspot(Vector3(-100.6, TOWN + 3.5, 26.6))
	hotspot(Vector3(-90.0, 0.12, 77.6))
	hotspot(Vector3(-83.0, 0.0, 95.0))
	hotspot(Vector3(-41.6, TOWN + 3.2, 104.6))
	hotspot(Vector3(-91.6, 0.0, -36.0))
	hotspot(Vector3(-89.0, TOWN, -78.6))
	hotspot(Vector3(-84.0, 0.0, -108.0))
	hotspot(Vector3(-113.0, WALL + 3.7, 3.0))
	hotspot(Vector3(-62.0, UPPER, 35.4))
	hotspot(Vector3(-40.0, HILL, 29.8))
	hotspot(Vector3(-51.0, UPPER, -36.0))
	hotspot(Vector3(-50.0, HILL, 1.0))
	hotspot(Vector3(-12.6, GALLERY, 30.0))
	hotspot(Vector3(-5.8, BELFRY, 3.0))
	hotspot(Vector3(-29.0, GRAVES, -80.0))
	hotspot(Vector3(-20.0, 0.0, -110.4))
	once(func() -> void:
		hotspot(Vector3(0, FLOOR, 0))
		hotspot(Vector3(0, CRYPT, -18))
		hotspot(Vector3(0, GALLERY, 52.6))
		hotspot(Vector3(0, HILL, 73.4)))

	point_spot(Vector3(-40.0, HILL, 28.0))
	point_spot(Vector3(-47.6, HILL, 0.0))
	point_spot(Vector3(-49.0, HILL, -21.6))
	point_spot(Vector3(-26.0, GRAVES, -79.4))
	point_spot(Vector3(-41.0, 0.0, 88.6))
	point_spot(Vector3(-30.0, HILL, 65.6))
	once(func() -> void:
		point_spot(Vector3(0, FLOOR, 0))
		point_spot(Vector3(0, HILL, 72.6))
		point_spot(Vector3(0, CRYPT, -19.6))
		point_spot(Vector3(0, GRAVES, -86.0))
		point_spot(Vector3(0, TOWN, 97.6))
		hill_spot(Vector3(0, FLOOR, 0))
		hill_spot(Vector3(0, CRYPT, -19.6))
		hill_spot(Vector3(0, HILL, 71.4)))
