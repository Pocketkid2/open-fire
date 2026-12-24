extends KitMap
## Yard: a small freight yard built around a covered loading dock. Nobody plays
## here: it is what is behind the main menu, and where the tests that need any old
## map run, some of which know their way about it by heart.
##
## The map is point-symmetric through its centre, so both teams get an identical
## layout. Three routes cross it: the open south lane, the dock in the middle,
## and the north lane past a two-storey office that overlooks the dock.
## Orange spawns at -X, Blue at +X.

const CONTAINER_LONG := Vector3(6.0, 2.6, 2.5)
const CONTAINER_CROSS := Vector3(2.5, 2.6, 6.0)


func build() -> void:
	display_name = "Yard"
	twin = ALONE # `symmetric` does it here
	area = Rect2(-52, -34, 104, 68)

	# --- ground and boundary (one-offs, not mirrored)
	box(Vector3(0, -0.5, 0), Vector3(104, 1, 68), "ground")
	symmetric = true
	box(Vector3(0, 3.5, 33.5), Vector3(104, 7, 1), "wall")
	box(Vector3(51.5, 3.5, 0), Vector3(1, 7, 68), "wall")

	_base()
	_dock()
	_office()
	_yard()

	for z in [-10.0, -4.0, 4.0, 10.0]:
		spawn_pair(Vector3(-46.0, 0.0, z), -90.0)
		spawn_pair(Vector3(-43.0, 0.0, z + 1.5), -90.0)

	hotspot(Vector3(0, 1.2, 3))
	hotspot(Vector3(-13, 0, -21))
	hotspot(Vector3(0, 0, -25))
	hotspot(Vector3(-24, 3.5, 22))
	hotspot(Vector3(-23, 0, -4))
	hotspot(Vector3(-13, 0, 13))
	hotspot(Vector3(-6, 0, 27))

	point_spot(Vector3(-4, 0, 26))
	point_spot(Vector3(-10, 0, -24))
	point_spot(Vector3(0, 0, 18))
	point_spot(Vector3(0, 0, -11))
	point_spot(Vector3(-6, 0, 14))
	point_spot(Vector3(0, 1.2, 2)) # the dock
	point_spot(Vector3(0, 1.2, 7))
	hill_spot(Vector3(0, 1.2, 2))


func _base() -> void:
	# A wall shields each spawn; players leave through the middle or round either end.
	box(Vector3(-38, 2, -14.5), Vector3(0.6, 4, 15), "concrete")
	box(Vector3(-38, 2, 14.5), Vector3(0.6, 4, 15), "concrete")
	# A container stops anyone watching the middle gap from the dock.
	hollow(0.015, func() -> void: box(Vector3(-33, 1.3, 0), CONTAINER_CROSS, "navy"))


func _dock() -> void:
	symmetric = false
	box(Vector3(0, 0.6, 0), Vector3(20, 1.2, 14), "concrete")
	box(Vector3(0, 2.7, 0), Vector3(2.4, 3.0, 2.4), "dark")
	box(Vector3(0, 5.75, 0), Vector3(22, 0.3, 16), "pale")
	symmetric = true
	# Ramps at both ends, steps on both sides.
	ramp(Vector3(-16, 0, 0), Vector3(-10, 1.2, 0), 5.0, "concrete")
	box(Vector3(0, 0.4, 7.4), Vector3(6, 0.8, 0.8), "concrete")
	box(Vector3(0, 0.2, 8.2), Vector3(6, 0.4, 0.8), "concrete")
	# Canopy pillars.
	box(Vector3(-9.5, 3.4, -6.5), Vector3(0.5, 4.4, 0.5), "dark")
	box(Vector3(-9.5, 3.4, 6.5), Vector3(0.5, 4.4, 0.5), "dark")
	# Cover on top of the dock.
	hollow(BOARD, func() -> void: box(Vector3(-5, 1.8, 3), Vector3(1.2, 1.2, 1.2), "wood"))
	hollow(BOARD, func() -> void: box(Vector3(-6.2, 1.5, 3.1), Vector3(0.6, 0.6, 0.6), "wood"))
	box(Vector3(2, 1.75, -4.6), Vector3(5, 1.1, 0.5), "wall")
	box(Vector3(-7.5, 1.75, -3), Vector3(0.5, 1.1, 3), "wall")


func _office() -> void:
	# Two storeys at x -30..-18, z 16..28. The upper floor looks out over the dock.
	box(Vector3(-24, 3.35, 22), Vector3(12, 0.3, 12), "concrete")
	# Ground floor: doors east and west make it a through route.
	box(Vector3(-24, 1.6, 27.8), Vector3(12, 3.2, 0.4), "pale")
	box(Vector3(-24, 1.6, 16.2), Vector3(12, 3.2, 0.4), "pale")
	for x in [-29.8, -18.2]:
		box(Vector3(x, 1.6, 18.25), Vector3(0.4, 3.2, 4.5), "pale")
		box(Vector3(x, 1.6, 25.75), Vector3(0.4, 3.2, 4.5), "pale")
	# Upper floor: solid back walls, a low parapet on the sides facing the fight.
	box(Vector3(-29.8, 5.0, 22), Vector3(0.4, 3.0, 12), "pale")
	box(Vector3(-24, 5.0, 27.8), Vector3(12, 3.0, 0.4), "pale")
	box(Vector3(-18.2, 4.05, 22), Vector3(0.4, 1.1, 12), "teal")
	box(Vector3(-22, 4.05, 16.2), Vector3(8, 1.1, 0.4), "teal")
	# Outside ramp along the south face, with a landing at the top.
	ramp(Vector3(-17, 0, 14.7), Vector3(-26, 3.5, 14.7), 2.6, "concrete")
	box(Vector3(-28, 3.35, 14.7), Vector3(4, 0.3, 2.6), "concrete")
	box(Vector3(-28, 1.6, 13.6), Vector3(0.4, 3.2, 0.4), "dark")
	# A desk-height block inside for cover.
	hollow(BOARD, func() -> void: box(Vector3(-25, 0.55, 22.5), Vector3(0.6, 1.1, 3), "wood"))


func _yard() -> void:
	# South lane.
	hollow(0.015, func() -> void: box(Vector3(-24, 1.3, -22), CONTAINER_LONG, "red"))
	hollow(0.015, func() -> void: box(Vector3(-12, 1.3, -27), CONTAINER_LONG, "teal"))
	hollow(0.015, func() -> void: box(Vector3(-12, 3.9, -27), CONTAINER_LONG, "yellow"))
	hollow(0.015, func() -> void: box(Vector3(-6, 1.3, -18), CONTAINER_CROSS, "navy"))
	hollow(0.015, func() -> void: box(Vector3(0, 1.3, -24), CONTAINER_LONG, "red"))
	# Between base and dock.
	hollow(0.015, func() -> void: box(Vector3(-22, 1.3, 6), CONTAINER_LONG, "yellow"))
	hollow(BOARD, func() -> void: box(Vector3(-18.4, 0.5, 6), Vector3(1.0, 1.0, 1.0), "wood"))
	hollow(0.015, func() -> void: box(Vector3(-14.5, 1.3, -9.5), CONTAINER_LONG, "teal", 32.0))
	# North lane, past the office.
	hollow(0.015, func() -> void: box(Vector3(-10, 1.3, 23), CONTAINER_CROSS, "red"))
	hollow(0.015, func() -> void: box(Vector3(-36, 1.3, 27), CONTAINER_LONG, "navy"))
	# Low walls: cover when crouched, exposed when standing.
	box(Vector3(-27, 0.55, -8), Vector3(0.4, 1.1, 5), "wall")
	box(Vector3(-20, 0.55, -14.5), Vector3(5, 1.1, 0.4), "wall")
	box(Vector3(-14, 0.55, 12), Vector3(0.4, 1.1, 4), "wall")
	box(Vector3(-19.5, 0.4, -3), Vector3(0.6, 0.8, 3), "wall")
	# Crates.
	hollow(BOARD, func() -> void: box(Vector3(-30, 0.5, -16), Vector3(1.0, 1.0, 1.0), "wood"))
	hollow(BOARD, func() -> void: box(Vector3(-30, 0.5, -17.1), Vector3(1.0, 1.0, 1.0), "wood"))
	hollow(BOARD, func() -> void: box(Vector3(-30, 1.3, -16.5), Vector3(0.6, 0.6, 0.6), "wood"))
	hollow(BOARD, func() -> void: box(Vector3(-9, 0.5, 11), Vector3(1.0, 1.0, 1.0), "wood"))
	hollow(BOARD, func() -> void: box(Vector3(-3.5, 0.5, -12.5), Vector3(1.0, 1.0, 1.0), "wood"))
	hollow(BOARD, func() -> void: box(Vector3(-2.4, 0.5, -12.2), Vector3(1.0, 1.0, 1.0), "wood", 20.0))


## A late sun, and lamps for the night: under the canopy of the dock, in the
## offices and on the walls round the yard.
func build_environment() -> void:
	super()
	var white := Color(1.0, 0.9, 0.72)
	light.add_lamp(Vector3(0, 5.5, 0), 15.0, 0.0, 1.6, white, Vector3(4.0, 0.1, 0.3))
	for side: float in [-1.0, 1.0]:
		light.add_lamp(Vector3(24 * side, 3.1, -22 * side), 10.0, 0.0, 1.1, white, Vector3(1.6, 0.1, 0.3))
		light.add_lamp(Vector3(50.7 * side, 6.0, 0), 20.0, 0.0, 1.6, white, Vector3(0.3, 0.4, 1.6))
		light.add_lamp(Vector3(14 * side, 6.0, 32.7 * side), 20.0, 0.0, 1.6, white, Vector3(1.6, 0.4, 0.3))
