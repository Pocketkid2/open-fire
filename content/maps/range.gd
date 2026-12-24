extends BlockoutMap
## Range: a flat, open test map. Orange spawns at one end and Blue at measured
## distances in front of it, in plain view. It exists for netcode and weapon
## tests (see tools/test_netcode.sh), and is handy for trying out weapon tuning.


func _init() -> void:
	fixed_ends = true


func build() -> void:
	display_name = "Range"
	box(Vector3(0, -0.5, 0), Vector3(90, 1, 60), "ground")
	box(Vector3(0, 3, 30.5), Vector3(92, 6, 1), "wall")
	box(Vector3(0, 3, -30.5), Vector3(92, 6, 1), "wall")
	box(Vector3(45.5, 3, 0), Vector3(1, 6, 60), "wall")
	box(Vector3(-45.5, 3, 0), Vector3(1, 6, 60), "wall")
	# Distance markers every 10 m from the firing line.
	for i in range(1, 7):
		box(Vector3(-30.0 + i * 10.0, 0.02, -14.0), Vector3(0.3, 0.04, 2.0), "mustard")
	# A few movement obstacles off to one side.
	box(Vector3(-30, 0.5, 20), Vector3(1, 1, 1), "wood")
	box(Vector3(-26, 1.3, 20), Vector3(6, 2.6, 2.5), "teal")
	ramp(Vector3(-20, 0, 24), Vector3(-14, 1.5, 24), 3.0, "concrete")
	box(Vector3(-11, 0.75, 24), Vector3(6, 1.5, 4), "concrete")

	for z in [-6.0, -2.0, 2.0, 6.0]:
		add_spawn(0, Vector3(-30.0, 0.0, z), -90.0)
	for x in [-10.0, 0.0, 10.0, 25.0]:
		for z in [-8.0, 0.0, 8.0]:
			add_spawn(1, Vector3(x, 0.0, z), 90.0)
	hotspot(Vector3(-20, 0, 0))
	hotspot(Vector3(10, 0, 0))
	# The middle between the two teams is not that of the map here.
	for x in [-28.0, -12.0, 4.0]:
		point_spot(Vector3(x, 0, 14))
		point_spot(Vector3(x, 0, -14))
	hill_spot(Vector3(-12, 0, 0))
