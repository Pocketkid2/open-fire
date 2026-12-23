extends BlockoutMap
## Vespers: a cathedral-sized church with its cloisters and outbuildings, all
## indoors except the two cloister garths.
##
## The plan is point-symmetric through the crossing, so both teams get the same
## building: a nave with pews and side aisles runs from each end to a walled
## choir under the crossing tower. Orange spawns at -X, Blue at +X, each in a
## porch (narthex) with a hall either side of it.
##
## Ways across, from the middle outwards:
##   nave floor  porch -> nave -> choir screen door -> choir -> the other nave
##   aisles      beside the nave, past the choir through the transepts
##   galleries   organ loft -> gallery over an aisle -> bridge over the transept;
##               the screen lofts link the two sides, ramps climb to the tower room
##   crypt       stairs in an aisle and in each transept, under the choir
##   sides       cloister -> transept or the slype behind it -> the other team's
##               sacristy, service passage and chapter house (and the reverse)
##
## Directions in the comments: west is -X, east +X, south +Z, north -Z.
## Everything is described for the west half (and the south transept) and
## mirrored through the centre; pieces centred on the origin are added once.

const GALLERY := 5.0 # floor height of galleries, lofts and transept walkways
const LANTERN := 10.0 # floor height of the tower room
const CRYPT := -3.4 # crypt floor
const SLAB := 0.3 # thickness of upper floors
# Furniture is either 0.4 m high or less (players and bots walk over it) or
# 0.8 m and more (cover; players mantle it, the navmesh goes round). Heights in
# between are avoided: the navmesh would climb what the player motor cannot.

var _roofs: Array[StaticBody3D] = []


func build() -> void:
	display_name = "Vespers"
	palette.merge({
		"stone": Color(0.63, 0.59, 0.51),
		"stone_dark": Color(0.44, 0.42, 0.39),
		"crypt": Color(0.4, 0.4, 0.42),
		"flag": Color(0.4, 0.38, 0.35),
		"board": Color(0.42, 0.3, 0.19),
		"oak": Color(0.3, 0.19, 0.11),
		"tile": Color(0.5, 0.27, 0.2),
		"carpet": Color(0.46, 0.1, 0.11),
		"linen": Color(0.78, 0.75, 0.68),
		"brass": Color(0.72, 0.56, 0.2),
		"slate": Color(0.24, 0.25, 0.29),
		"plaster": Color(0.74, 0.7, 0.62),
		"rafter": Color(0.4, 0.29, 0.19),
		"grass": Color(0.22, 0.36, 0.17),
		"leaf": Color(0.15, 0.3, 0.14),
		"orange": Color(0.85, 0.32, 0.1),
		"blue": Color(0.12, 0.42, 0.72),
	})
	symmetric = true
	_floors()
	_shell()
	_nave()
	_porch()
	_choir()
	_tower_room()
	_transept()
	_crypt()
	_cloister()
	_halls()
	_chapels()
	_back_rooms()
	_roofing()
	_team_colours()
	_spawns()

	hotspot(Vector3(-4.0, 0.6, 0.0)) # choir
	hotspot(Vector3(-10.5, GALLERY, 0.0)) # screen loft
	hotspot(Vector3(-13.5, CRYPT, 0.0)) # crypt
	hotspot(Vector3(-5.0, LANTERN, 5.2)) # tower room
	hotspot(Vector3(-30.0, 0.0, 0.0)) # nave
	hotspot(Vector3(-26.0, 0.0, 23.0)) # cloister garth


# --- helpers

## A box given by its extents instead of centre and size.
func fill(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: String) -> void:
	box(Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), color)


## A wall along X at depth z. `doors` is a list of [centre, width] gaps, all
## door_h high; above them the wall carries on as one band up to y1.
func wall_x(z: float, x0: float, x1: float, y0: float, y1: float, color: String, doors: Array = [], door_h := 2.8, thick := 0.6) -> void:
	_wall(false, z, x0, x1, y0, y1, color, doors, door_h, thick)


## The same, along Z at a given x.
func wall_z(x: float, z0: float, z1: float, y0: float, y1: float, color: String, doors: Array = [], door_h := 2.8, thick := 0.6) -> void:
	_wall(true, x, z0, z1, y0, y1, color, doors, door_h, thick)


func _wall(along_z: bool, at: float, a0: float, a1: float, y0: float, y1: float, color: String, doors: Array, door_h: float, thick: float) -> void:
	var top := y1 if doors.is_empty() else minf(y0 + door_h, y1)
	var gaps := doors.duplicate()
	gaps.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var from := a0
	for gap: Array in gaps:
		var to: float = gap[0] - gap[1] * 0.5
		if to > from + 0.01:
			_wall_piece(along_z, at, from, to, y0, top, color, thick)
		from = gap[0] + gap[1] * 0.5
	if a1 > from + 0.01:
		_wall_piece(along_z, at, from, a1, y0, top, color, thick)
	if top < y1:
		_wall_piece(along_z, at, a0, a1, top, y1, color, thick)


func _wall_piece(along_z: bool, at: float, a0: float, a1: float, y0: float, y1: float, color: String, thick: float) -> void:
	if along_z:
		fill(at - thick * 0.5, at + thick * 0.5, y0, y1, a0, a1, color)
	else:
		fill(a0, a1, y0, y1, at - thick * 0.5, at + thick * 0.5, color)


## A column: two square boxes, one turned 45 degrees, read as an octagon.
func column(x: float, z: float, y0: float, y1: float, width: float, color: String) -> void:
	var c := Vector3(x, (y0 + y1) * 0.5, z)
	box(c, Vector3(width, y1 - y0, width), color)
	box(c, Vector3(width, y1 - y0, width), color, 45.0)


## A solid balustrade down one side of a ramp: give the ramp's two ends moved
## sideways to its edge. Without one the navmesh lets bots step onto a ramp
## from the side where it is still low, which the player motor cannot do.
func rail(bottom: Vector3, top: Vector3, color: String) -> void:
	var parts := balustrade(bottom, top, 0.12, 0.9, 0.1)
	ramp(parts[0][0], parts[0][1], 0.12, color, parts[0][2])
	box(parts[1][0], parts[1][1], color)
	box(parts[2][0], parts[2][1], color)


## The same as window(), given by the extents of the opening.
func glaze(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	window(Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)))


## There is nothing outside the building to stand on. The glass in an outside
## window breaks like any other, so behind it goes something that lets bullets
## through and nobody who tries to follow them.
func keep_in(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var center := Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5
	var size := Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	add_clip(center, size)
	if symmetric:
		add_clip(Vector3(-center.x, center.y, -center.z), size)


## A flat roof whose underside is at y. Roofs stop bullets and grenades but are
## left out of the navmesh (see bake_navigation).
func roof(x0: float, x1: float, z0: float, z1: float, y: float, color := "rafter") -> void:
	var first := _geometry.get_child_count()
	fill(x0, x1, y, y + 0.3, z0, z1, color)
	_mark_roofs(first)


## A sloping roof pane, given like a ramp.
func roof_pane(bottom: Vector3, top: Vector3, width: float, color := "rafter") -> void:
	var first := _geometry.get_child_count()
	ramp(bottom, top, width, color)
	_mark_roofs(first)


func _mark_roofs(first: int) -> void:
	for i in range(first, _geometry.get_child_count()):
		_roofs.append(_geometry.get_child(i) as StaticBody3D)


## Nobody can get onto a roof, so bots must never be sent to one: take the
## roofs off the world layer while the navmesh is baked.
func bake_navigation() -> void:
	for body in _roofs:
		body.collision_layer = 0
	super()
	for body in _roofs:
		body.collision_layer = MoveProbe.WORLD_MASK


# --- areas

func _floors() -> void:
	# One stone floor at y 0, in strips that leave four stairwells down to the
	# crypt: one in an aisle and one in a transept on each side of the centre.
	fill(-60, 60, -0.4, 0, 0, 10.6, "flag")
	fill(-60, -27, -0.4, 0, 10.6, 13.0, "flag")
	fill(-21, 60, -0.4, 0, 10.6, 13.0, "flag")
	fill(-60, 60, -0.4, 0, 13.0, 18.0, "flag")
	fill(-60, -5, -0.4, 0, 18.0, 24.0, "flag")
	fill(-2.6, 60, -0.4, 0, 18.0, 24.0, "flag")
	fill(-60, 60, -0.4, 0, 24.0, 38.6, "flag")
	# A runner down the middle of the nave.
	fill(-46.6, -10.0, 0, 0.03, -1.2, 1.2, "carpet")


func _shell() -> void:
	# Outer walls. The west front rises above the nave roof.
	fill(-60, -59.4, 0, 11.4, -38.6, 38.6, "stone")
	fill(-60, -59.4, 11.4, 19.4, -8.2, 8.2, "stone")
	fill(-60, 60, 0, 7.0, 38.0, 38.6, "stone")
	# Aisle walls. South: doors to the south hall and the cloister.
	wall_x(13.3, -59.4, -9.6, 0, 9.6, "stone", [[-55.0, 2.2], [-42.0, 2.2], [-17.0, 2.2]])
	# North: a door to the north hall, the arches of two chapels, a door to the
	# stair hall, and a door from its landing onto the gallery.
	wall_x(-13.3, -59.4, -9.6, 0, GALLERY, "stone", [[-55.0, 2.2], [-45.5, 5.0], [-36.5, 5.0], [-24.0, 2.2]], 4.0)
	wall_x(-13.3, -59.4, -9.6, GALLERY, 9.6, "stone", [[-30.5, 1.8]], 2.6)


func _nave() -> void:
	# Tall middle vessel, z -7..7, from the porch wall at x -50 to the choir
	# screen at x -9, with an aisle either side under a gallery.
	for side: float in [-1.0, 1.0]:
		var z := 7.0 * side
		for x: float in [-45.0, -39.0, -33.0, -27.0, -21.0, -15.0]:
			column(x, z, 0, 14.0, 1.2, "stone")
		fill(-50.5, -49.5, 0, 14.0, z - 0.5, z + 0.5, "stone")
		# Arcade beam, gallery parapet, then the clerestory: a band of wall, a
		# row of window openings between the columns, and the wall head.
		fill(-50, -9, 3.9, 4.7, z - 0.3, z + 0.3, "stone")
		fill(-50, -12.4, GALLERY, 6.1, 6.6 * side, 6.9 * side, "stone_dark")
		fill(-59.4, -9, 9.6, 10.8, z - 0.3, z + 0.3, "stone")
		fill(-59.4, -9, 13.0, 14.2, z - 0.3, z + 0.3, "stone")
		for x: float in [-42.0, -30.0, -18.0]:
			fill(x - 0.3, x + 0.3, 10.8, 13.0, z - 0.25, z + 0.25, "stone")
		# The clerestory windows are the gaps between all of those.
		var from := -59.4
		for solid: Vector2 in [Vector2(-50.5, -49.5), Vector2(-45.6, -44.4), Vector2(-42.3, -41.7), Vector2(-39.6, -38.4),
				Vector2(-33.6, -32.4), Vector2(-30.3, -29.7), Vector2(-27.6, -26.4), Vector2(-21.6, -20.4),
				Vector2(-18.3, -17.7), Vector2(-15.6, -14.4), Vector2(-9.0, -9.0)]:
			glaze(from, solid.x, 10.8, 13.0, z - 0.25, z + 0.25)
			from = solid.y
		keep_in(-59.4, -9.0, 10.8, 13.0, z - 0.05, z + 0.05)
		# Pews in two blocks: cover when crouched, and they can be vaulted.
		for x: float in [-42.0, -40.0, -38.0, -36.0, -24.0, -22.0, -20.0, -18.0, -16.0]:
			fill(x - 0.28, x + 0.28, 0, 0.95, 1.6 * side, 5.2 * side, "oak")
	# Gallery floors. The south one leaves a well for the porch ramp.
	fill(-59.4, -9, GALLERY - SLAB, GALLERY, -13.0, -6.6, "board")
	fill(-57.2, -9, GALLERY - SLAB, GALLERY, 6.6, 13.0, "board")
	fill(-59.4, -57.2, GALLERY - SLAB, GALLERY, 11.2, 13.0, "board")
	# Screens that stand out from the gallery walls and break the long view.
	fill(-36.3, -35.7, GALLERY, 7.4, 9.4, 13.0, "oak")
	fill(-24.3, -23.7, GALLERY, 7.4, 7.6, 10.6, "oak")
	fill(-40.3, -39.7, GALLERY, 7.4, -10.6, -7.6, "oak")
	fill(-20.3, -19.7, GALLERY, 7.4, -13.0, -9.4, "oak")
	# Tie beams under the roof.
	for x: float in [-45.0, -33.0, -21.0]:
		fill(x - 0.25, x + 0.25, 13.5, 14.0, -7.0, 7.0, "oak")
	# Brass chandeliers hang from two of them.
	for x: float in [-33.0, -21.0]:
		fill(x - 0.05, x + 0.05, 9.0, 13.5, -0.05, 0.05, "dark")
		fill(x - 1.0, x + 1.0, 8.8, 9.0, -1.0, 1.0, "brass")
	# A draught screen inside the west door hides the porch from the nave.
	fill(-47.4, -47.1, 0, 2.6, -2.4, 2.4, "oak")

	# Between the pew blocks: scaffolding on the south side, with a ramp up...
	fill(-34.6, -30.6, 2.2, 2.4, 2.2, 5.6, "wood")
	ramp(Vector3(-27.1, 0, 3.9), Vector3(-30.6, 2.4, 3.9), 2.6, "wood", 0.2)
	rail(Vector3(-27.1, 0, 2.66), Vector3(-30.6, 2.4, 2.66), "wood")
	rail(Vector3(-27.1, 0, 5.14), Vector3(-30.6, 2.4, 5.14), "wood")
	for x: float in [-34.45, -30.75]:
		for z: float in [2.35, 5.45]:
			fill(x - 0.12, x + 0.12, 0, 2.2, z - 0.12, z + 0.12, "dark")
	fill(-34.6, -34.4, 2.4, 3.4, 2.2, 5.6, "wood")
	fill(-33.4, -32.2, 0, 1.0, 2.6, 3.8, "wood")
	# ...and the font and a tomb on the north side.
	column(-30.0, -3.6, 0, 1.15, 1.7, "stone_dark")
	fill(-27.4, -25.8, 0, 1.1, -5.4, -2.6, "stone_dark")
	# Pulpit by the screen: a block to mantle onto, with a front to stand behind.
	fill(-14.2, -12.6, 0, 1.3, -6.2, -4.4, "oak")
	fill(-14.2, -12.6, 1.3, 2.3, -4.6, -4.4, "oak")
	fill(-14.2, -14.0, 1.3, 2.3, -6.2, -4.6, "oak")

	# Aisles. South: the crypt stairwell rails. A low tomb wall fills one bay
	# of each arcade; a confessional and a chest stand in the north aisle.
	fill(-27.0, -21.0, 0, 0.9, 10.3, 10.6, "stone_dark")
	fill(-21.0, -20.7, 0, 0.9, 10.3, 13.0, "stone_dark")
	fill(-38.3, -33.7, 0, 1.1, 6.8, 7.2, "stone_dark")
	fill(-26.3, -21.7, 0, 1.1, -7.2, -6.8, "stone_dark")
	fill(-30.0, -27.6, 0, 2.5, -12.9, -10.8, "oak")
	fill(-18.5, -16.0, 0, 1.0, -12.9, -11.9, "wood")
	fill(-34.6, -32.6, 0, 1.0, 11.9, 12.9, "wood")
	# Each aisle ends in a wall with an arch into the transept. The arches of
	# the two aisles on one side are out of line, so nobody sees the whole
	# length of the church along an aisle.
	fill(-9.6, -9.0, 0, GALLERY - SLAB, 10.4, 13.0, "stone")
	fill(-9.6, -9.0, 0, GALLERY - SLAB, -10.8, -8.1, "stone")


func _porch() -> void:
	# The narthex, x -59.4..-50, under the organ loft. Three doors into the
	# church, a door at each end into a hall, and a ramp up to the loft.
	wall_z(-50, -13.0, 13.0, 0, GALLERY - SLAB, "stone", [[-10.0, 2.2], [0.0, 3.2], [10.0, 2.2]], 3.4)
	stairs(Vector3(-58.3, 0, 3.2), Vector3(-58.3, GALLERY, 11.2), 2.2, "oak")
	rail(Vector3(-57.26, 0, 3.2), Vector3(-57.26, GALLERY, 11.2), "oak")
	fill(-57.2, -56.95, GALLERY, 6.0, 6.6, 11.2, "oak")
	fill(-53.6, -52.6, 0, 1.1, 4.4, 6.6, "wood")
	fill(-58.9, -57.9, 0, 1.1, -7.4, -4.4, "wood")
	fill(-59.3, -58.8, 0, 0.4, -12.4, -8.4, "oak")
	fill(-51.4, -50.4, 0, 2.2, -5.6, -3.4, "oak")
	# Organ loft: the floor reaches out over the nave as a balcony.
	fill(-59.4, -47.6, GALLERY - SLAB, GALLERY, -6.6, 6.6, "board")
	fill(-47.9, -47.6, GALLERY, 6.1, -6.6, 6.6, "stone_dark")
	fill(-49.5, -47.9, GALLERY, 6.1, 6.3, 6.6, "stone_dark")
	fill(-49.5, -47.9, GALLERY, 6.1, -6.6, -6.3, "stone_dark")
	# The organ: a case against the west wall, pipes above, the console in front.
	fill(-59.4, -58.2, GALLERY, 7.6, -4.6, 4.6, "oak")
	fill(-59.3, -58.5, 7.6, 12.6, -1.2, 1.2, "brass")
	fill(-59.3, -58.5, 7.6, 10.2, 1.2, 3.1, "brass")
	fill(-59.3, -58.5, 7.6, 10.2, -3.1, -1.2, "brass")
	fill(-59.3, -58.5, 7.6, 11.6, 3.1, 4.4, "brass")
	fill(-59.3, -58.5, 7.6, 11.6, -4.4, -3.1, "brass")
	fill(-56.4, -55.6, GALLERY, 6.2, -1.3, 1.3, "oak")


func _choir() -> void:
	# The crossing, x -9..9, z -7..7: four big piers carry the tower. A stone
	# screen with one door closes each nave off; its loft joins the galleries.
	for x: float in [-9.0, 9.0]:
		box(Vector3(x, 8.0, 7.0), Vector3(2.2, 16.0, 2.2), "stone")
	wall_z(-9.0, -5.9, 5.9, 0, GALLERY - SLAB, "stone_dark", [[0.0, 2.6]], 3.2, 0.8)
	fill(-12.4, -8.6, GALLERY - SLAB, GALLERY, -6.6, 6.6, "board")
	fill(-12.4, -12.1, GALLERY, 6.1, -6.6, 6.6, "oak")
	fill(-8.9, -8.6, GALLERY, 6.1, -5.9, 5.9, "oak")
	fill(-12.3, -11.9, 0, GALLERY - SLAB, 3.6, 4.0, "oak")
	fill(-12.3, -11.9, 0, GALLERY - SLAB, -4.0, -3.6, "oak")
	# Stalls along both sides, with a gap in the middle through to each transept.
	for side: float in [-1.0, 1.0]:
		fill(1.6 * side, 7.6 * side, 0, 1.9, 6.0, 6.4, "oak")
		fill(1.6 * side, 7.6 * side, 0, 0.9, 5.3, 6.0, "oak")
	# Altars back to back against the shrine.
	fill(-1.9, -0.6, 0.6, 1.7, -1.4, 1.4, "linen")
	symmetric = false
	# Two steps up to the choir floor, and a tall shrine in the middle that
	# blocks the view from one screen door to the other.
	fill(-6.6, 6.6, 0, 0.3, -5.1, 5.1, "stone_dark")
	fill(-6.0, 6.0, 0, 0.6, -4.5, 4.5, "tile")
	fill(-0.6, 0.6, 0.6, 4.2, -1.6, 1.6, "stone")
	fill(-0.9, 0.9, 4.2, 4.5, -1.9, 1.9, "brass")
	symmetric = true


func _tower_room() -> void:
	# A room in the tower above the choir, entered from a landing in each
	# transept. It has a well in the floor and windows down both naves and both
	# transepts.
	fill(-9, 9, LANTERN - SLAB, LANTERN, 3.0, 7.0, "board")
	fill(-9, -3, LANTERN - SLAB, LANTERN, -3.0, 3.0, "board")
	fill(-3.0, 3.3, LANTERN, 11.0, 3.0, 3.3, "stone_dark")
	fill(-3.3, -3.0, LANTERN, 11.0, -3.0, 3.3, "stone_dark")
	# West wall: three windows over the nave. Its head closes the nave roof.
	fill(-9.3, -8.7, LANTERN - SLAB, 11.1, -5.9, 5.9, "stone")
	fill(-9.3, -8.7, 11.1, 13.2, -2.4, -1.4, "stone")
	fill(-9.3, -8.7, 11.1, 13.2, 1.4, 2.4, "stone")
	fill(-9.3, -8.7, 13.2, 19.0, -5.9, 5.9, "stone")
	for span: Vector2 in [Vector2(-5.9, -2.4), Vector2(-1.4, 1.4), Vector2(2.4, 5.9)]:
		glaze(-9.3, -8.7, 11.1, 13.2, span.x, span.y)
	# South wall: windows over the transept and the door from the landing.
	fill(-7.9, 2.0, LANTERN - SLAB, 11.1, 6.7, 7.3, "stone")
	fill(3.8, 7.9, LANTERN - SLAB, 11.1, 6.7, 7.3, "stone")
	fill(-3.5, -2.5, 11.1, 13.2, 6.7, 7.3, "stone")
	fill(1.0, 2.0, 11.1, 13.2, 6.7, 7.3, "stone")
	fill(3.8, 4.8, 11.1, 13.2, 6.7, 7.3, "stone")
	fill(-7.9, 7.9, 13.2, 16.3, 6.7, 7.3, "stone")
	for span: Vector2 in [Vector2(-7.9, -3.5), Vector2(-2.5, 1.0), Vector2(4.8, 7.9)]:
		glaze(span.x, span.y, 11.1, 13.2, 6.7, 7.3)
	# The bell hangs from a beam over the well.
	symmetric = false
	fill(-7.9, 7.9, 14.6, 15.0, -0.25, 0.25, "oak")
	fill(-0.7, 0.7, 12.9, 14.6, -0.7, 0.7, "brass")
	symmetric = true
	# Crates.
	fill(-7.6, -6.4, LANTERN, 11.2, 4.4, 5.6, "wood")
	fill(-7.4, -6.4, LANTERN, 11.0, -2.2, -1.2, "wood")


func _transept() -> void:
	# South transept, x -9..9, z 7..28 (the north one is its mirror image).
	# West wall: a door to the cloister, then the slype door further south.
	wall_z(-9.3, 13.6, 38.0, 0, 5.5, "stone", [[20.0, 2.2], [33.5, 2.2]])
	fill(-9.6, -9.0, 5.5, 14.3, 13.6, 28.6, "stone")
	fill(-9.6, -9.0, 9.3, 14.3, 7.6, 13.6, "stone")
	# End wall: a door to the slype under three tall windows.
	wall_x(28.3, -9.6, 9.6, 0, 6.0, "stone", [[0.0, 2.4]], 3.0)
	for x: float in [-7.3, -2.5, 2.5, 7.3]:
		var w := 4.6 if absf(x) > 5.0 else 1.6
		fill(x - w * 0.5, x + w * 0.5, 6.0, 12.0, 28.0, 28.6, "stone")
	fill(-9.6, 9.6, 12.0, 14.3, 28.0, 28.6, "stone")
	glaze(-5.0, -3.3, 6.0, 12.0, 28.0, 28.6)
	glaze(-1.7, 1.7, 6.0, 12.0, 28.0, 28.6)
	glaze(3.3, 5.0, 6.0, 12.0, 28.0, 28.6)
	keep_in(-9.6, 9.6, 6.0, 12.0, 28.25, 28.35)

	# Upper level: a bridge between the galleries, a walkway along the west
	# wall and a balcony across the end, reached by a ramp from the floor.
	fill(-9, 9, GALLERY - SLAB, GALLERY, 7.0, 10.4, "board")
	fill(-7.9, 7.9, GALLERY, 6.1, 7.0, 7.3, "oak")
	fill(-6.4, 9.0, GALLERY, 6.1, 10.1, 10.4, "oak")
	fill(-9, -6.4, GALLERY - SLAB, GALLERY, 10.4, 24.6, "board")
	fill(-6.7, -6.4, GALLERY, 6.1, 12.6, 24.6, "oak")
	fill(-9, 9, GALLERY - SLAB, GALLERY, 24.6, 28.0, "board")
	fill(-6.4, 2.8, GALLERY, 6.1, 24.6, 24.9, "oak")
	fill(5.2, 9.0, GALLERY, 6.1, 24.6, 24.9, "oak")
	fill(-6.4, -6.0, 0, GALLERY - SLAB, 24.6, 25.0, "oak")
	fill(5.6, 6.0, 0, GALLERY - SLAB, 24.6, 25.0, "oak")
	stairs(Vector3(4.0, 0, 16.6), Vector3(4.0, GALLERY, 24.6), 2.4, "oak")
	rail(Vector3(2.86, 0, 16.6), Vector3(2.86, GALLERY, 24.6), "oak")
	rail(Vector3(5.14, 0, 16.6), Vector3(5.14, GALLERY, 24.6), "oak")
	fill(2.8, 5.2, 0, 2.2, 21.6, 24.6, "oak")
	# Where a gallery meets the open transept without a walkway, a parapet.
	fill(-9.3, -9.0, GALLERY, 6.1, -13.0, -10.4, "oak")
	# Ramp from the walkway up to the tower room's landing.
	stairs(Vector3(-6.4, GALLERY, 11.5), Vector3(1.6, LANTERN, 11.5), 2.2, "oak")
	fill(1.6, 4.2, LANTERN - SLAB, LANTERN, 7.3, 12.6, "board")
	fill(1.6, 4.2, LANTERN, 11.0, 12.6, 12.85, "oak")
	fill(4.2, 4.45, LANTERN, 11.0, 7.3, 12.85, "oak")

	for z: float in [14.0, 21.0]:
		fill(-9.0, 9.0, 13.7, 14.3, z - 0.25, z + 0.25, "oak")

	# On the floor: rails round the crypt stair, a tomb, a side altar.
	fill(-5.3, -5.0, 0, 0.9, 18.0, 24.0, "stone_dark")
	fill(-2.6, -2.3, 0, 0.9, 18.0, 24.0, "stone_dark")
	fill(-5.3, -2.3, 0, 0.9, 17.7, 18.0, "stone_dark")
	fill(-1.3, 1.3, 0, 1.1, 13.4, 14.6, "stone_dark")
	fill(5.8, 8.6, 0, 1.2, 26.9, 28.0, "linen")
	fill(-8.9, -7.9, 0, 1.0, 14.6, 16.8, "wood")

	# The slype: a room behind the transept that links this side's cloister to
	# the other side's back rooms. A press in the middle makes it a dog-leg.
	fill(-0.6, 0.6, 0, 3.0, 31.6, 36.2, "oak")
	fill(-8.9, -7.9, 0, 1.0, 29.0, 31.0, "wood")
	fill(5.5, 6.5, 0, 1.0, 36.6, 37.9, "wood")


func _crypt() -> void:
	# Under the choir: a pillared hall x -21..21, z -6..6, with an arm under
	# each transept and a lobby at each end where the aisle stair comes down.
	fill(-6.6, 6.6, CRYPT - 0.4, CRYPT, 6.6, 18.6, "flag")
	fill(-21.6, -16.0, CRYPT - 0.4, CRYPT, 6.6, 13.6, "flag")
	stairs(Vector3(-21.0, CRYPT, 11.8), Vector3(-27.0, 0, 11.8), 2.4, "stone_dark")
	stairs(Vector3(-3.8, CRYPT, 18.0), Vector3(-3.8, 0, 24.0), 2.4, "stone_dark")
	var top := -0.4
	# West end of the hall, the aisle stair and its lobby.
	fill(-21.6, -21.0, CRYPT, top, -6.6, 10.6, "crypt")
	fill(-27.3, -21.6, CRYPT, top, 10.0, 10.6, "crypt")
	fill(-27.3, -16.0, CRYPT, top, 13.0, 13.6, "crypt")
	fill(-16.6, -16.0, CRYPT, top, 6.0, 13.0, "crypt")
	# South side of the hall and the arm, with the transept stair at its end.
	fill(-16.0, -6.6, CRYPT, top, 6.0, 6.6, "crypt")
	fill(-6.6, -6.0, CRYPT, top, 6.0, 18.6, "crypt")
	fill(-6.0, -5.0, CRYPT, top, 18.0, 18.6, "crypt")
	fill(-5.6, -5.0, CRYPT, top, 18.6, 24.3, "crypt")
	fill(-2.6, -2.0, CRYPT, top, 18.6, 24.3, "crypt")
	fill(-2.6, 6.6, CRYPT, top, 18.0, 18.6, "crypt")
	fill(6.0, 6.6, CRYPT, top, 6.0, 18.0, "crypt")
	fill(6.6, 21.6, CRYPT, top, 6.0, 6.6, "crypt")
	# Pillars, a baffle wall, tombs.
	for x: float in [-17.0, -11.5, -6.0]:
		for z: float in [-2.6, 2.6]:
			fill(x - 0.45, x + 0.45, CRYPT, top, z - 0.45, z + 0.45, "stone")
	for x: float in [-2.9, 2.9]:
		fill(x - 0.45, x + 0.45, CRYPT, top, 10.6, 11.5, "stone")
	fill(-9.3, -8.7, CRYPT, top, -6.0, -1.0, "crypt")
	fill(-3.3, -3.0, CRYPT, CRYPT + 1.7, 2.6, 2.9, "brass")
	fill(-20.9, -20.6, CRYPT, CRYPT + 1.7, -5.9, -5.6, "brass")
	fill(-15.2, -12.8, CRYPT, CRYPT + 1.0, 3.9, 5.0, "stone_dark")
	fill(-4.6, -3.4, CRYPT, CRYPT + 1.0, -5.4, -3.2, "stone_dark")
	fill(3.8, 6.0, CRYPT, CRYPT + 1.1, 9.5, 13.0, "stone_dark")
	fill(-6.0, -4.9, CRYPT, CRYPT + 1.0, 13.6, 16.4, "stone_dark")
	fill(-19.6, -17.4, CRYPT, CRYPT + 1.0, 8.2, 9.3, "stone_dark")
	symmetric = false
	fill(-21.6, 21.6, CRYPT - 0.4, CRYPT, -6.6, 6.6, "flag")
	# The shrine's footing fills the middle of the hall from floor to vault.
	fill(-5.4, 5.4, CRYPT, CRYPT + 0.03, -5.4, 5.4, "tile")
	fill(-1.3, 1.3, CRYPT, top, -1.7, 1.7, "stone")
	fill(-1.6, 1.6, CRYPT, CRYPT + 0.9, -2.0, 2.0, "stone_dark")
	symmetric = true


func _cloister() -> void:
	# South of the west nave: a covered walk round a garth that is open to the
	# sky, x -49.7..-9.6, z 13.6..38. Doors: two into the aisle, two into the
	# south hall, one into the transept and one into the slype.
	wall_z(-50, 13.6, 38.0, 0, 5.5, "stone", [[20.0, 2.2], [32.0, 2.2]])
	roof(-49.7, -9.6, 13.6, 17.8, 4.6)
	roof(-49.7, -9.6, 33.8, 38.0, 4.6)
	roof(-49.7, -45.5, 17.8, 33.8, 4.6)
	roof(-13.8, -9.6, 17.8, 33.8, 4.6)
	# Arcade: posts and a low wall, with gaps into the garth.
	var xs: Array[float] = [-45.5, -39.2, -32.8, -26.5, -20.1, -13.8]
	for z: float in [17.8, 33.8]:
		for x in xs:
			fill(x - 0.3, x + 0.3, 0, 4.6, z - 0.3, z + 0.3, "stone")
		for bay: int in [0, 2, 4]:
			fill(xs[bay] + 0.3, xs[bay + 1] - 0.3, 0, 0.9, z - 0.2, z + 0.2, "stone_dark")
	for x: float in [-45.5, -13.8]:
		for z: float in [23.1, 28.5]:
			fill(x - 0.3, x + 0.3, 0, 4.6, z - 0.3, z + 0.3, "stone")
		fill(x - 0.2, x + 0.2, 0, 0.9, 18.1, 22.8, "stone_dark")
		fill(x - 0.2, x + 0.2, 0, 0.9, 28.8, 33.5, "stone_dark")
	# The garth: grass, a well, two trees, hedges and grave slabs.
	fill(-45.2, -14.1, 0, 0.04, 18.1, 33.5, "grass")
	column(-29.6, 25.8, 0, 1.0, 2.0, "stone_dark")
	fill(-39.3, -38.7, 0, 3.4, 21.7, 22.3, "wood")
	fill(-40.8, -37.2, 3.4, 6.6, 20.2, 23.8, "leaf")
	fill(-19.3, -18.7, 0, 3.4, 29.7, 30.3, "wood")
	fill(-20.8, -17.2, 3.4, 6.6, 28.2, 31.8, "leaf")
	fill(-37.5, -33.5, 0, 1.2, 29.4, 30.2, "leaf")
	fill(-25.5, -21.5, 0, 1.2, 21.2, 22.0, "leaf")
	fill(-36.2, -35.2, 0, 0.9, 23.5, 26.0, "stone_dark")
	fill(-24.0, -23.0, 0, 0.9, 26.2, 28.7, "stone_dark")
	# In the walks.
	fill(-34.0, -30.0, 0, 0.4, 13.7, 14.4, "oak")
	fill(-48.6, -47.4, 0, 1.2, 25.4, 26.6, "wood")
	fill(-27.0, -25.0, 0, 1.0, 36.8, 37.9, "wood")
	fill(-12.6, -11.4, 0, 1.2, 25.0, 26.2, "wood")


func _halls() -> void:
	# A hall at each end of the porch, x -59.4..-50. Each team spawns in its
	# porch and both halls.
	# South hall: a long table and benches. Doors to the cloister walk.
	fill(-56.0, -54.4, 0, 1.0, 21.5, 30.0, "oak")
	fill(-57.3, -56.7, 0, 0.4, 21.5, 30.0, "oak")
	fill(-53.7, -53.1, 0, 0.4, 21.5, 30.0, "oak")
	fill(-59.3, -58.5, 0, 2.3, 32.5, 36.0, "oak")
	fill(-51.6, -50.4, 0, 1.2, 25.4, 26.6, "wood")
	fill(-59.4, -50.3, 0, 0.03, 13.6, 38.0, "board")
	fill(-55.8, -54.6, 0, 1.3, 15.6, 17.0, "oak")
	# North hall: doors to the service passage and the chapter house.
	wall_z(-50, -38.0, -13.6, 0, 5.5, "stone", [[-22.0, 2.0], [-31.0, 2.2]])
	fill(-50.3, -49.7, 5.5, 9.0, -20.6, -13.6, "stone")
	fill(-59.3, -58.4, 0, 2.3, -30.0, -24.0, "oak")
	fill(-55.6, -54.0, 0, 1.0, -30.5, -25.5, "oak")
	fill(-52.0, -50.4, 0, 1.2, -27.6, -26.0, "wood")
	fill(-56.5, -55.3, 0, 1.2, -19.4, -18.2, "wood")
	fill(-59.4, -50.3, 0, 0.03, -38.0, -13.6, "board")
	# Cots along the west wall.
	for z: float in [-36.5, -33.5, -22.0]:
		fill(-59.3, -57.3, 0, 0.4, z - 0.5, z + 0.5, "linen")


func _chapels() -> void:
	# North of the west nave, against the aisle (z -20..-13.6), west to east:
	# two chapels open to the aisle, the stair hall, the sacristy. Doors in the
	# cross walls line them up as a second way along the aisle.
	wall_x(-20.3, -49.7, -9.6, 0, 9.0, "stone", [[-45.0, 2.2], [-36.0, 2.2], [-13.0, 2.2]])
	wall_z(-41.0, -20.0, -13.6, 0, 9.0, "plaster", [[-17.0, 2.2]])
	wall_z(-32.0, -20.0, -13.6, 0, 9.0, "plaster", [[-17.0, 2.2]])
	wall_z(-21.0, -20.0, -13.6, 0, 9.0, "plaster", [[-16.0, 2.2]])
	fill(-49.7, -41.3, 0, 0.03, -20.0, -13.6, "tile")
	fill(-40.7, -32.3, 0, 0.03, -20.0, -13.6, "tile")
	fill(-20.7, -9.6, 0, 0.03, -20.0, -13.6, "board")
	# Chapel altars and a tomb in each.
	fill(-49.6, -48.6, 0, 1.1, -18.6, -15.4, "linen")
	fill(-45.6, -43.2, 0, 1.0, -17.2, -16.0, "stone_dark")
	fill(-33.4, -32.4, 0, 1.1, -19.8, -18.4, "linen")
	fill(-38.4, -36.0, 0, 1.0, -16.6, -15.4, "stone_dark")
	# Stair hall: stairs up the back wall to a landing with a door onto the
	# north gallery. They stop well short of the walls at both ends, where
	# people have to turn onto them round the end of the rail.
	stairs(Vector3(-23.3, 0, -18.9), Vector3(-30.2, GALLERY, -18.9), 2.2, "oak")
	rail(Vector3(-23.3, 0, -17.86), Vector3(-30.2, GALLERY, -17.86), "oak")
	fill(-31.7, -30.2, GALLERY - SLAB, GALLERY, -20.0, -17.8, "board")
	fill(-31.7, -29.3, GALLERY - SLAB, GALLERY, -17.8, -13.6, "board")
	fill(-29.3, -29.05, GALLERY, 6.1, -17.8, -13.6, "oak")
	fill(-27.5, -25.5, 0, 1.0, -15.0, -13.7, "wood")
	# Sacristy: a vestment press and cupboards. A door into the transept.
	fill(-16.6, -13.4, 0, 1.0, -17.6, -16.2, "oak")
	fill(-20.6, -19.8, 0, 2.3, -19.8, -17.4, "oak")
	# The wall these rooms and the back rooms share with the north transept.
	wall_z(-9.3, -38.0, -13.6, 0, 5.5, "stone", [[-17.0, 2.2], [-22.0, 2.0], [-33.5, 2.2]])
	fill(-9.6, -9.0, 5.5, 14.3, -28.6, -13.6, "stone")
	fill(-9.6, -9.0, 9.3, 14.3, -13.6, -7.6, "stone")


func _back_rooms() -> void:
	# Behind the chapels: a narrow service passage (z -23.4..-20.6) the whole
	# way from the north hall to the transept, and beyond it the chapter
	# house, the vestry and a store with a door into the north slype.
	wall_x(-23.7, -49.7, -9.6, 0, 5.5, "plaster", [[-40.0, 2.2], [-25.5, 2.2], [-14.0, 2.2]])
	wall_z(-31.0, -38.0, -24.0, 0, 5.5, "plaster", [[-33.0, 2.2]])
	wall_z(-20.0, -38.0, -24.0, 0, 5.5, "plaster", [[-28.0, 2.2]])
	fill(-49.5, -9.8, 0, 0.03, -22.6, -21.4, "carpet")
	fill(-49.7, -31.3, 0, 0.03, -38.0, -24.0, "tile")
	fill(-30.7, -20.3, 0, 0.03, -38.0, -24.0, "board")
	# Cupboards jut into the passage so it is not one straight lane.
	fill(-34.6, -33.4, 0, 2.3, -23.4, -22.3, "oak")
	fill(-21.6, -20.4, 0, 2.3, -21.7, -20.6, "oak")
	# Chapter house: a middle column, benches round the walls, a lectern.
	column(-40.5, -31.0, 0, 5.5, 1.1, "stone")
	fill(-49.7, -49.1, 0, 0.4, -38.0, -32.4, "stone_dark")
	fill(-49.1, -32.0, 0, 0.4, -38.0, -37.4, "stone_dark")
	fill(-31.9, -31.3, 0, 0.4, -31.6, -24.0, "stone_dark")
	fill(-37.0, -36.0, 0, 1.2, -34.6, -33.6, "oak")
	fill(-46.6, -43.4, 0, 1.0, -28.6, -27.0, "oak")
	# Vestry: wardrobes and a table.
	fill(-30.6, -29.8, 0, 2.3, -31.5, -25.0, "oak")
	fill(-26.6, -23.6, 0, 0.9, -34.0, -32.6, "oak")
	fill(-21.4, -20.4, 0, 2.3, -37.9, -34.4, "oak")
	# Store: stacked crates.
	fill(-17.6, -15.2, 0, 1.2, -32.0, -30.8, "wood")
	fill(-17.0, -15.8, 1.2, 2.2, -31.9, -30.9, "wood")
	fill(-13.4, -12.2, 0, 1.2, -37.6, -35.2, "wood")
	fill(-12.6, -9.8, 0, 2.3, -27.0, -26.2, "oak")
	fill(-19.6, -18.6, 0, 1.0, -36.6, -35.2, "wood")


func _roofing() -> void:
	# Nave: an open timber roof, two panes up to a ridge. Lean-to roofs over
	# the galleries, flat roofs over everything else. The cloister walks are
	# roofed in _cloister; the garths are the only places open to the sky.
	roof_pane(Vector3(-34.5, 14.0, 7.9), Vector3(-34.5, 18.8, 0.0), 51.0)
	roof_pane(Vector3(-34.5, 14.0, -7.9), Vector3(-34.5, 18.8, 0.0), 51.0)
	roof_pane(Vector3(-34.5, 9.75, 13.9), Vector3(-34.5, 11.0, 7.0), 51.0)
	roof_pane(Vector3(-34.5, 9.75, -13.9), Vector3(-34.5, 11.0, -7.0), 51.0)
	roof(-9.6, 9.6, 7.3, 28.6, 14.3)
	roof(-9.6, 9.6, 28.6, 38.6, 5.5)
	roof(-60, -49.7, 13.0, 38.6, 5.5)
	roof(-60, -49.7, -38.6, -13.0, 5.5)
	roof(-50.3, -9.0, -20.6, -13.0, 9.0)
	roof(-49.7, -9.0, -38.6, -20.6, 5.5)
	symmetric = false
	roof(-10.1, 10.1, -8.1, 8.1, 16.0)
	symmetric = true
	# The tower's saddle roof, seen from the garths. It is too steep to stand
	# on, so it is an ordinary piece, and it keeps the navmesh off the pier
	# heads below it.
	ramp(Vector3(0, 16.2, 8.4), Vector3(0, 26.2, 0), 20.2, "slate")
	fill(-10.1, -9.5, 16.3, 20.6, -4.6, 4.6, "stone")
	fill(-10.1, -9.5, 20.6, 23.8, -2.0, 2.0, "stone")


func _team_colours() -> void:
	# Hangings in each team's colour tell the two ends apart.
	symmetric = false
	for end: float in [-1.0, 1.0]:
		var color := "orange" if end < 0.0 else "blue"
		fill(47.55 * end, 47.5 * end, 5.1, 6.0, -2.0, 2.0, color)
		for z: float in [-6.38, 6.38]:
			fill(44.5 * end, 45.5 * end, 6.4, 9.4, z - 0.03, z + 0.03, color)
			fill(20.5 * end, 21.5 * end, 6.4, 9.4, z - 0.03, z + 0.03, color)
	symmetric = true


func _spawns() -> void:
	# Porch.
	spawn_pair(Vector3(-55.5, 0, -10.0), -90.0)
	spawn_pair(Vector3(-53.0, 0, -4.0), -90.0)
	spawn_pair(Vector3(-55.5, 0, 0.0), -90.0)
	spawn_pair(Vector3(-54.5, 0, 9.5), -90.0)
	# South hall.
	spawn_pair(Vector3(-52.0, 0, 17.0), -90.0)
	spawn_pair(Vector3(-57.5, 0, 18.0), -90.0)
	spawn_pair(Vector3(-52.0, 0, 29.0), -90.0)
	spawn_pair(Vector3(-55.0, 0, 34.5), -90.0)
	# North hall.
	spawn_pair(Vector3(-52.5, 0, -17.0), -90.0)
	spawn_pair(Vector3(-57.5, 0, -16.5), -90.0)
	spawn_pair(Vector3(-52.5, 0, -34.0), -90.0)
	spawn_pair(Vector3(-57.0, 0, -35.0), -90.0)


# --- light

## Almost all of this map is under a roof, where the sun and sky never reach.
## So the base light is a flat warm ambient that does not come from the sky,
## shaped by two soft lights without shadows (they pass through the roof and
## shade walls by the way they face). The sun still casts shadows: it lights
## the garths and comes in through the south windows. A few warm lamps mark
## the choir, the crypt and the porches.
func build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.46, 0.7)
	sky_mat.sky_horizon_color = Color(0.86, 0.8, 0.7)
	sky_mat.ground_bottom_color = Color(0.3, 0.27, 0.25)
	sky_mat.ground_horizon_color = Color(0.86, 0.8, 0.7)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.93, 0.84)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.72, 0.6)
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -24.0, 0.0)
	sun.light_color = Color(1.0, 0.9, 0.74)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.0
	add_child(sun)

	_fill_light(Vector3(-62.0, 38.0, 0.0), Color(1.0, 0.94, 0.84), 0.34)
	_fill_light(Vector3(-24.0, -146.0, 0.0), Color(0.78, 0.84, 1.0), 0.2)

	_lamp(Vector3(0, 7.6, 0), 17.0, 1.5)
	_lamp(Vector3(0, 14.2, 0), 13.0, 1.0)
	for end: float in [-1.0, 1.0]:
		_lamp(Vector3(12.5 * end, -1.0, 0), 13.0, 1.3)
		_lamp(Vector3(54.5 * end, 3.6, 0), 13.0, 1.0)


func _fill_light(rotation_deg: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = rotation_deg
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = false
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(light)


func _lamp(pos: Vector3, reach: float, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.2
	lamp.light_color = Color(1.0, 0.76, 0.48)
	lamp.light_energy = energy
	lamp.shadow_enabled = false
	add_child(lamp)
