extends BlockoutMap
## Coldstore: a distribution warehouse, 130 x 90 m, all under one roof.
##
## The map is a mirror image of itself in the plane x = 0, so both teams get
## the same building: Orange starts in the west loading dock (-X), Blue in the
## east one (+X). North (+Z) and south (-Z) are deliberately different, which
## is how players tell where they are:
##
##   north corridor ── pipes, behind the cold rooms
##   cold rooms       ── a block of small rooms with a mezzanine on its roof
##   sorting floor    ── conveyors, one of them climbing to that mezzanine
##   racking          ── tall pallet racks west and east of the middle
##   catwalk          ── crosses the hall north to south over a central platform
##   tunnel           ── a cross-shaped service tunnel under the middle
##   container yard   ── stacked containers to climb, next to the catwalk
##   staff block      ── workshop, lockers and break room, offices on top
##   south corridor   ── behind the staff block
##
## Ways from one dock to the other: either side corridor, through the cold
## rooms or the staff block, over either mezzanine, across the hall floor
## between the racks, and under the middle through the tunnel. The catwalk,
## the room doors and the tunnel's cross arm link them.
##
## The roof and everything else overhead is added after the navmesh is baked
## (see _ready), and the bake is then stripped of every scrap that is not
## joined to the floor (see bake_navigation), so bots only ever get a navmesh
## for places they can walk to.

const ROOF_Y := 12.0
## Walking height of both mezzanines, the catwalk and its platform.
const DECK_Y := 4.0
## Ceiling height of the rooms under the mezzanines (the deck is 0.3 thick).
const ROOM_H := 3.7
const TUNNEL_Y := -3.4
## Top of the office walls on the south mezzanine.
const OFFICE_TOP := 7.0
## Hall-side face of the two side corridors, and the partition between each
## loading dock and the hall.
const CORRIDOR_Z := 40.0
const DOCK_X := 49.0

const RACK_BAY := 3.4
const RACK_LEVELS := [2.5, 4.2, 5.9]
const RACK_TOP := 7.7
const RACK_LOADS := ["wood", "cream", "white", "wood", "cream", "teal", "white", "rust"]

## Colours drawn at full brightness whatever the light: the sky seen through
## the roof, and lamps.
const UNLIT := ["skylight", "lamp"]

## Parts are [offset, size, colour] in the prop's own frame, +Z forward.
const FORKLIFT := [
	[Vector3(0, 0.6, -0.2), Vector3(1.2, 1.0, 1.9), "yellow"],
	[Vector3(0, 0.95, -1.3), Vector3(1.2, 1.5, 0.5), "dark"],
	[Vector3(0, 2.2, -0.3), Vector3(1.15, 0.1, 1.4), "dark"],
	[Vector3(0, 1.5, 0.85), Vector3(1.0, 3.0, 0.16), "dark"],
	[Vector3(0, 0.12, 1.55), Vector3(1.0, 0.08, 1.3), "steel"],
]
const PALLET_TRUCK := [
	[Vector3(0, 0.12, 0.2), Vector3(0.7, 0.14, 1.5), "rust"],
	[Vector3(0, 0.6, -0.65), Vector3(0.12, 1.1, 0.12), "dark"],
]


func _ready() -> void:
	super()
	# Overhead pieces go in their own node, after the bake: a roof is a floor
	# as far as a navmesh is concerned, and nothing should ever path up there.
	_geometry = Node3D.new()
	_geometry.name = "Overhead"
	add_child(_geometry)
	_overhead()


## The bake also leaves scraps of navmesh inside hollow boxes and on top of
## things no bot can walk to: containers, chillers, storage cages. A path
## asked for a point on one of those islands sends a bot nowhere useful, and
## for some of them the engine logs an error. Keep only the mesh that is all
## one piece with the floor.
func bake_navigation() -> void:
	super()
	var mesh := _nav_region.navigation_mesh
	var verts := mesh.get_vertices()
	# Polygons do not share vertex indices, so join them by vertex position.
	var parent := PackedInt32Array()
	parent.resize(verts.size())
	var first_at := {}
	for i in verts.size():
		var key := Vector3i((verts[i] * 100.0).round())
		if not first_at.has(key):
			first_at[key] = i
		parent[i] = first_at[key]
	var polys: Array[PackedInt32Array] = []
	for p in mesh.get_polygon_count():
		var poly := mesh.get_polygon(p)
		polys.append(poly)
		var a := _nav_root(parent, poly[0])
		for j in range(1, poly.size()):
			var b := _nav_root(parent, poly[j])
			if a != b:
				parent[b] = a
	var size_of := {}
	var biggest := -1
	for poly in polys:
		var r := _nav_root(parent, poly[0])
		size_of[r] = size_of.get(r, 0) + 1
		if biggest < 0 or size_of[r] > size_of[biggest]:
			biggest = r
	if size_of.size() < 2:
		return
	mesh.clear_polygons()
	for poly in polys:
		if _nav_root(parent, poly[0]) == biggest:
			mesh.add_polygon(poly)
	_nav_region.navigation_mesh = mesh
	NavigationServer3D.region_set_navigation_mesh(_nav_region.get_rid(), mesh)
	NavigationServer3D.map_force_update(get_world_3d().navigation_map)


func _nav_root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


func build() -> void:
	display_name = "Coldstore"
	palette.merge({
		"floor": Color(0.46, 0.46, 0.45),
		"ice": Color(0.62, 0.76, 0.84),
		"white": Color(0.8, 0.8, 0.77),
		"steel": Color(0.5, 0.55, 0.6),
		"orange": Color(0.85, 0.4, 0.1),
		"blue": Color(0.15, 0.29, 0.56),
		"yellow": Color(0.86, 0.69, 0.1),
		"green": Color(0.2, 0.43, 0.27),
		"belt": Color(0.13, 0.13, 0.14),
		"skylight": Color(0.93, 0.97, 1.0),
		"lamp": Color(1.0, 0.96, 0.84),
	})

	_shell()
	_tunnel()
	_docks()
	_corridors()
	_cold_rooms()
	_staff_block()
	_catwalk()
	_racking()
	_sorting_floor()
	_container_yard()
	_hall_floor()

	# Each team starts in its own dock, spread along the bays.
	for z: float in [-30.0, -18.0, -7.75, 7.75, 18.0, 30.0]:
		_spawn_pair(Vector3(-61.0, 0.0, z), -90.0)
	for z: float in [-36.0, -24.0, -12.0, 12.0, 24.0, 36.0]:
		_spawn_pair(Vector3(-54.5, 0.0, z), -90.0)

	hotspot(Vector3(0, DECK_Y, 2))          # catwalk platform
	hotspot(Vector3(0, TUNNEL_Y, 0))        # tunnel crossing
	hotspot(Vector3(0, DECK_Y, 32))         # cold-room mezzanine
	hotspot(Vector3(0, 0, 31))              # freezer room
	hotspot(Vector3(0, DECK_Y, -28))        # office balcony
	hotspot(Vector3(0, 0, -34))             # break room
	_hotspot_pair(Vector3(-7, 0, -11))      # container yard
	_hotspot_pair(Vector3(-30, 0, 10))      # north racking aisle
	_hotspot_pair(Vector3(-37.2, 0, -14))   # south racking aisle


# --- helpers ---------------------------------------------------------------

## A box given by its extents rather than its centre and size.
func _b(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: String) -> void:
	box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
			Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), color)


## The same box twice: where it is given, and mirrored into the other half.
func _m(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: String) -> void:
	_b(x0, x1, y0, y1, z0, z1, color)
	_b(-x1, -x0, y0, y1, z0, z1, color)


func _mbox(center: Vector3, size: Vector3, color: String, yaw_deg := 0.0) -> void:
	box(center, size, color, yaw_deg)
	box(Vector3(-center.x, center.y, center.z), size, color, -yaw_deg)


func _mramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness := 0.3) -> void:
	ramp(bottom, top, width, color, thickness)
	ramp(Vector3(-bottom.x, bottom.y, bottom.z), Vector3(-top.x, top.y, top.z), width, color, thickness)


## A stair: steps with a solid balustrade along each open side (`sides` holds
## 1.0 for the left of someone climbing, -1.0 for the right) and a crate at
## the foot of each balustrade. Without the balustrade the navmesh lets bots
## step onto the first metre of a stair from beside it, and anyone can walk
## off the edge half-way up. The crate is there because a bot turning back
## round the thin end of the balustrade cuts the corner and slides along the
## wrong side of it; round a block it slides the right way. Mirrored.
func _stair(bottom: Vector3, top: Vector3, width: float, sides: Array) -> void:
	stairs(bottom, top, width, "steel")
	stairs(Vector3(-bottom.x, bottom.y, bottom.z), Vector3(-top.x, top.y, top.z), width, "steel")
	var run := top - bottom
	run.y = 0.0
	run = run.normalized()
	var across := Vector3.UP.cross(run)
	for side: float in sides:
		var off := across * side * (width * 0.5 + 0.075)
		var parts := balustrade(bottom + off, top + off, 0.15, 1.0, 0.5)
		_mramp(parts[0][0], parts[0][1], 0.15, "teal", parts[0][2])
		_mbox(parts[1][0], parts[1][1], "teal")
		_mbox(parts[2][0], parts[2][1], "teal")
		_mbox(bottom + across * side * (width * 0.5 + 0.5) + run * 0.5 + Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 1.0), "wood")


func _spawn_pair(pos: Vector3, yaw_deg: float) -> void:
	add_spawn(0, pos, yaw_deg)
	add_spawn(1, Vector3(-pos.x, pos.y, pos.z), -yaw_deg)


func _hotspot_pair(pos: Vector3) -> void:
	hotspot(pos)
	hotspot(Vector3(-pos.x, pos.y, pos.z))


## A straight wall with openings cut in it. With `along_x` it runs from a0 to
## a1 in x at z = pos, otherwise from a0 to a1 in z at x = pos. An opening is
## [centre, width, head] for a doorway or [centre, width, head, sill] for a
## window with glass in it, heights measured from the foot of the wall; the wall is closed
## above the head (in the `trim` colour, if one is given) and below the sill.
func _wall(along_x: bool, pos: float, a0: float, a1: float, y0: float, y1: float, color: String,
		openings := [], thick := 0.4, mirror := false, trim := "") -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var at := a0
	for o: Array in sorted:
		var lo: float = o[0] - o[1] * 0.5
		var hi: float = o[0] + o[1] * 0.5
		if lo > at + 0.01:
			_wall_piece(along_x, pos, at, lo, y0, y1, color, thick, mirror)
		if y0 + o[2] < y1 - 0.01:
			_wall_piece(along_x, pos, lo, hi, y0 + o[2], y1, trim if trim != "" else color, thick, mirror)
		if o.size() > 3:
			_wall_piece(along_x, pos, lo, hi, y0, y0 + o[3], color, thick, mirror)
			var middle := Vector3(o[0], y0 + (o[2] + o[3]) * 0.5, pos)
			var gap := Vector3(o[1], o[2] - o[3], thick)
			if not along_x:
				middle = Vector3(middle.z, middle.y, middle.x)
				gap = Vector3(gap.z, gap.y, gap.x)
			window(middle, gap)
			if mirror:
				window(Vector3(-middle.x, middle.y, middle.z), gap)
		at = hi
	if a1 > at + 0.01:
		_wall_piece(along_x, pos, at, a1, y0, y1, color, thick, mirror)


func _wall_piece(along_x: bool, pos: float, a0: float, a1: float, y0: float, y1: float, color: String,
		thick: float, mirror: bool) -> void:
	var h := thick * 0.5
	if along_x:
		_b(a0, a1, y0, y1, pos - h, pos + h, color)
		if mirror:
			_b(-a1, -a0, y0, y1, pos - h, pos + h, color)
	else:
		_b(pos - h, pos + h, y0, y1, a0, a1, color)
		if mirror:
			_b(-pos - h, -pos + h, y0, y1, a0, a1, color)


## One run of double-deep pallet racking from a0 to a1 (in x if `along_x`,
## else in z), centred on `pos` across. `pick` chooses the loads; most runs
## leave one bay empty at floor level, which makes a way through to the next
## aisle. Always mirrored.
##
## The shelves are 1.7 m apart, floor loads stay under 1.7 m and a tie beam
## runs low over the top shelf, more than a step above its loads: all too
## tight for the navmesh bake to see standing room, so no stray navmesh forms
## inside or on top of a rack.
func _rack(along_x: bool, pos: float, a0: float, a1: float, pick: int) -> void:
	var bays := maxi(roundi((a1 - a0) / RACK_BAY), 1)
	var bay := (a1 - a0) / bays
	var rng := RandomNumberGenerator.new()
	rng.seed = pick * 7919 + 17
	for i in bays + 1:
		var a := a0 + i * bay
		_rack_piece(along_x, pos, a - 0.07, a + 0.07, 0.0, RACK_TOP, 2.4, "blue")
	for y: float in RACK_LEVELS:
		_rack_piece(along_x, pos, a0, a1, y - 0.14, y, 2.3, "orange")
	var open_bay := pick % bays if bays >= 3 else -1
	for i in bays:
		var lo := a0 + i * bay + 0.3
		var hi := lo + bay - 0.6
		if i != open_bay:
			_rack_piece(along_x, pos, lo, hi, 0.0, rng.randf_range(1.3, 1.7), 2.2, _load_color(rng))
		for level in 2:
			if rng.randf() < 0.45:
				var y: float = RACK_LEVELS[level]
				_rack_piece(along_x, pos, lo + rng.randf() * 0.6, hi - rng.randf() * 0.6, y,
						y + rng.randf_range(0.8, 1.4), 2.0, _load_color(rng))
	# One long load on the top level, short of one end, and the tie beam.
	var top: float = RACK_LEVELS[2]
	var cut := rng.randf_range(1.0, bay)
	if rng.randf() < 0.5:
		_rack_piece(along_x, pos, a0 + 0.3, a1 - cut, top, top + rng.randf_range(0.7, 1.1), 2.0, _load_color(rng))
	else:
		_rack_piece(along_x, pos, a0 + cut, a1 - 0.3, top, top + rng.randf_range(0.7, 1.1), 2.0, _load_color(rng))
	_rack_piece(along_x, pos, a0, a1, RACK_TOP - 0.2, RACK_TOP, 0.6, "blue")


func _rack_piece(along_x: bool, pos: float, a0: float, a1: float, y0: float, y1: float, depth: float,
		color: String) -> void:
	if along_x:
		_m(a0, a1, y0, y1, pos - depth * 0.5, pos + depth * 0.5, color)
	else:
		_m(pos - depth * 0.5, pos + depth * 0.5, y0, y1, a0, a1, color)


func _load_color(rng: RandomNumberGenerator) -> String:
	return RACK_LOADS[rng.randi() % RACK_LOADS.size()]


## A prop built from boxes (see FORKLIFT), standing at `origin` and turned by
## `yaw_deg`. Mirrored like everything else.
func _prop(origin: Vector3, yaw_deg: float, parts: Array) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	for p: Array in parts:
		_mbox(origin + turn * (p[0] as Vector3), p[1], p[2], yaw_deg)


## A ceiling lamp: a flat strip, `long_x` by `long_z`, hung under `ceiling`.
func _lamp(x: float, z: float, long_x: float, long_z: float, ceiling: float, mirror := true) -> void:
	_b(x - long_x * 0.5, x + long_x * 0.5, ceiling - 0.08, ceiling, z - long_z * 0.5, z + long_z * 0.5, "lamp")
	if mirror:
		_b(-x - long_x * 0.5, -x + long_x * 0.5, ceiling - 0.08, ceiling, z - long_z * 0.5, z + long_z * 0.5, "lamp")


## Skylights and lamps get a material no light affects.
func _material(color: String) -> ShaderMaterial:
	if not UNLIT.has(color) or _materials.has(color):
		return super(color)
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded;\nuniform vec3 glow : source_color;\nvoid fragment() {\n\tALBEDO = glow;\n}\n"
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("glow", palette[color])
	_materials[color] = m
	return m


# --- the building ----------------------------------------------------------

func _shell() -> void:
	# The floor is a 0.4 m slab in pieces, leaving four openings where the
	# tunnel ramps come up (see _tunnel).
	_m(-65, -22, -0.4, 0, -45, 45, "floor")
	_b(-22, 22, -0.4, 0, 22, 45, "floor")
	_b(-22, 22, -0.4, 0, -45, -22, "floor")
	_m(-22, -2.4, -0.4, 0, 2.4, 22, "floor")
	_m(-22, -2.4, -0.4, 0, -22, -2.4, "floor")
	_b(-15, 15, -0.4, 0, -2.4, 2.4, "floor")
	_b(-2.4, 2.4, -0.4, 0, 2.4, 15, "floor")
	_b(-2.4, 2.4, -0.4, 0, -15, -2.4, "floor")
	# Outer walls.
	_m(-66, -65, -0.4, ROOF_Y, -46, 46, "wall")
	_b(-65, 65, -0.4, ROOF_Y, 45, 46, "wall")
	_b(-65, 65, -0.4, ROOF_Y, -46, -45, "wall")
	# Roof columns out on the hall floor.
	for p: Vector2 in [Vector2(-32, 3.6), Vector2(-32, 22.6), Vector2(-16, 22.6), Vector2(-44.5, -4.2)]:
		_m(p.x - 0.3, p.x + 0.3, 0, ROOF_Y, p.y - 0.3, p.y + 0.3, "steel")


## Roof, skylights, roof trusses, the solid mass above each side corridor,
## the flat roofs of the offices, and the lamps. Built after the navmesh bake.
func _overhead() -> void:
	for band: Vector2 in [Vector2(-46, -32), Vector2(-28, -12), Vector2(-8, 8), Vector2(12, 28), Vector2(32, 46)]:
		_b(-66, 66, ROOF_Y, ROOF_Y + 0.5, band.x, band.y, "white")
	for z: float in [-30.0, -10.0, 10.0, 30.0]:
		_b(-66, 66, ROOF_Y + 0.05, ROOF_Y + 0.5, z - 2.0, z + 2.0, "skylight")
		if visual:
			# Sunlight comes in through the skylights.
			var mesh := _geometry.get_child(-1).get_child(1) as MeshInstance3D
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-48.0, -32.0, -16.0, 0.0, 16.0, 32.0, 48.0]:
		_b(x - 0.25, x + 0.25, ROOF_Y - 0.9, ROOF_Y, -CORRIDOR_Z, CORRIDOR_Z, "steel")
	# The corridors are slots under a solid block, so there is no ledge above
	# them to stand on. A painted band on each says which side of the hall
	# this is: ice blue over the cold rooms, navy over the staff block.
	_b(-DOCK_X, DOCK_X, 3.6, ROOF_Y, CORRIDOR_Z, 45, "wall")
	_b(-DOCK_X, DOCK_X, 3.6, ROOF_Y, -45, -CORRIDOR_Z, "wall")
	_b(-DOCK_X + 0.3, DOCK_X - 0.3, 7.6, 8.8, CORRIDOR_Z - 0.06, CORRIDOR_Z, "ice")
	_b(-DOCK_X + 0.3, DOCK_X - 0.3, 7.6, 8.8, -CORRIDOR_Z, -CORRIDOR_Z + 0.06, "navy")
	# Office roofs.
	_b(-14.3, 14.3, OFFICE_TOP, OFFICE_TOP + 0.3, -CORRIDOR_Z, -29.7, "dark")
	_m(-65, -57.7, 3.2, 3.45, -3.85, 3.85, "dark")

	# Lamps. Corridors and tunnel: one long strip each.
	_lamp(0, 42.7, 2 * DOCK_X - 2.0, 0.25, 3.6, false)
	_lamp(0, -42.7, 2 * DOCK_X - 2.0, 0.25, 3.6, false)
	_lamp(0, 0, 29.0, 0.25, -0.4, false)
	_lamp(0, 8.5, 0.25, 12.0, -0.4, false)
	_lamp(0, -8.5, 0.25, 12.0, -0.4, false)
	# Cold rooms.
	_lamp(-19.3, 29.7, 0.3, 3.0, ROOM_H)
	_lamp(-19.3, 36.5, 0.3, 3.0, ROOM_H)
	_lamp(-12.6, 33.2, 0.3, 7.0, ROOM_H)
	_lamp(-2.0, 33.2, 0.3, 7.0, ROOM_H)
	# Workshop, lockers, break room.
	_lamp(-19.5, -34.5, 4.0, 0.3, ROOM_H)
	_lamp(-10.5, -31.0, 0.3, 5.0, ROOM_H)
	_lamp(-2.8, -30.0, 0.3, 4.0, ROOM_H)
	# Offices.
	_lamp(-9.5, -35.0, 5.0, 0.3, OFFICE_TOP)
	_lamp(0, -36.5, 5.0, 0.3, OFFICE_TOP, false)
	_lamp(-61.5, 0, 0.3, 3.0, 3.2)


## A cross-shaped service tunnel under the middle of the hall. Each arm comes
## up through an open ramp with a parapet along it and a wall across its head:
## west and east towards the racking, north on the sorting floor, south in
## the container yard.
func _tunnel() -> void:
	_b(-15.2, 15.2, TUNNEL_Y - 0.4, TUNNEL_Y, -2, 2, "concrete")
	_b(-2, 2, TUNNEL_Y - 0.4, TUNNEL_Y, 2, 15.2, "concrete")
	_b(-2, 2, TUNNEL_Y - 0.4, TUNNEL_Y, -15.2, -2, "concrete")
	_mramp(Vector3(-15, TUNNEL_Y, 0), Vector3(-22, 0, 0), 4.0, "concrete")
	ramp(Vector3(0, TUNNEL_Y, 15), Vector3(0, 0, 22), 4.0, "concrete")
	ramp(Vector3(0, TUNNEL_Y, -15), Vector3(0, 0, -22), 4.0, "concrete")
	for s: float in [1.0, -1.0]:
		# West and east arms: wall under the floor, wall beside the ramp, parapet.
		_m(-15, -2.4, TUNNEL_Y - 0.4, -0.4, s * 2, s * 2.4, "dark")
		_m(-22, -15, TUNNEL_Y - 0.4, 0, s * 2, s * 2.4, "dark")
		_m(-22, -15, 0, 1.0, s * 2, s * 2.4, "yellow")
		# North and south arms.
		_m(-2.4, -2, TUNNEL_Y - 0.4, -0.4, s * 2, s * 15, "dark")
		_m(-2.4, -2, TUNNEL_Y - 0.4, 0, s * 15, s * 22, "dark")
		_m(-2.4, -2, 0, 1.0, s * 15, s * 22, "yellow")
		_b(-2.4, 2.4, 0, 2.4, s * 14.6, s * 15, "concrete")
		# Crates for cover part-way along each arm.
		_b(s * 8.0, s * 9.2, TUNNEL_Y, TUNNEL_Y + 1.2, s * 0.8, s * 2.0, "wood")
		_b(s * -0.8, s * -2.0, TUNNEL_Y, TUNNEL_Y + 1.2, s * 8.0, s * 9.2, "wood")
	# The head walls are too tall to see or vault over: they stop anyone
	# looking the length of the hall along either axis.
	_m(-15, -14.6, 0, 2.4, -2.4, 2.4, "concrete")
	# Pipes under the tunnel ceiling.
	_b(-15, 15, -0.9, -0.65, -1.9, -1.65, "rust")
	_b(1.65, 1.9, -0.63, -0.42, -15, 15, "teal")


## A loading dock at each end: dock doors and bay fins along the end wall, a
## dock office in the middle, and a partition with four wide doorways into
## the hall plus a door into each side corridor. The teams spawn here. The
## docks differ only in paint: rust for Orange's, teal for Blue's.
func _docks() -> void:
	_wall(false, -DOCK_X, -45, 45, 0, 7.0, "wall",
			[[-42.7, 2.4, 2.6], [-31.0, 5.0, 4.2], [-11.0, 5.0, 4.2], [11.0, 5.0, 4.2], [31.0, 5.0, 4.2], [42.7, 2.4, 2.6]],
			0.5, true, "yellow")
	for side: Array in [[-1.0, "rust", "mustard"], [1.0, "teal", "navy"]]:
		var s: float = side[0]
		# A band of team colour on both faces of the partition.
		_b(s * (DOCK_X + 0.25), s * (DOCK_X + 0.3), 5.2, 6.2, -45, 45, side[1])
		_b(s * (DOCK_X - 0.3), s * (DOCK_X - 0.25), 5.2, 6.2, -CORRIDOR_Z, CORRIDOR_Z, side[1])
		var doors := [-30.0, -18.0, -7.75, 7.75, 18.0, 30.0]
		for i in doors.size():
			var z: float = doors[i]
			_b(s * 65, s * 64.85, 0, 4.2, z - 2.0, z + 2.0, side[1 + i % 2])
			_b(s * 65, s * 64.8, 4.2, 4.6, z - 2.3, z + 2.3, "yellow")
	for z: float in [-36.0, -24.0, -12.0, 12.0, 24.0, 36.0]:
		_m(-65, -60.5, 0, 3.6, z - 0.2, z + 0.2, "concrete")
	# Dock office: a door on each side and a window onto the dock.
	_wall(false, -58, -3.65, 3.65, 0, 3.2, "cream", [[0.0, 3.6, 2.3, 1.0]], 0.3, true)
	for s: float in [1.0, -1.0]:
		_wall(true, s * 3.5, -65, -58.15, 0, 3.2, "cream", [[-61.0, 1.8, 2.4]], 0.3, true)
	_m(-59.6, -58.7, 0, 0.9, -1.6, 1.6, "wood")
	# Pallets staged for loading.
	_m(-53.4, -52.2, 0, 1.5, 1.2, 2.4, "wood")
	_m(-52.1, -50.9, 0, 1.9, -2.6, -1.4, "white")
	_m(-52.4, -50.0, 0, 1.6, 20.0, 21.2, "wood")
	_m(-52.4, -51.2, 0, 2.4, 21.3, 22.5, "cream")
	_m(-51.6, -50.4, 0, 1.4, -22.0, -19.6, "white")
	_m(-59.0, -57.8, 0, 1.3, 16.6, 19.0, "wood")
	_m(-59.4, -58.2, 0, 1.3, -31.2, -28.8, "cream")
	_m(-56.5, -55.3, 0, 2.0, -18.6, -17.4, "wood")


## A corridor along each side wall, from one dock to the other, with doors
## into the hall and into the rooms it runs behind. Storage cages on alternate
## sides turn each one into a chicane, so nobody can see down its length.
func _corridors() -> void:
	var doors := {
		1.0: [-44.0, -36.0, -19.5, -4.5, 4.5, 19.5, 36.0, 44.0],
		-1.0: [-44.0, -36.0, -19.5, -10.5, -3.0, 3.0, 10.5, 19.5, 36.0, 44.0],
	}
	for s: float in [1.0, -1.0]:
		var openings := []
		for x: float in doors[s]:
			openings.append([x, 2.0, 2.5])
		_wall(true, s * (CORRIDOR_Z + 0.2), -DOCK_X + 0.25, DOCK_X - 0.25, 0, 3.6, "cream", openings, 0.4, false, "teal")
		# Cages against the outer wall...
		_b(-1.5, 1.5, 0, 3.0, s * 42.6, s * 45, "steel")
		_m(-31.5, -28.5, 0, 3.0, s * 42.6, s * 45, "steel")
		# ...and against the hall wall.
		_m(-8.75, -7.25, 0, 3.0, s * 40.4, s * 42.8, "steel")
		_m(-27.0, -25.5, 0, 3.0, s * 40.4, s * 42.8, "steel")
		# Odd crates, and a pipe run under the ceiling.
		_m(-40.6, -39.6, 0, 1.0, s * 43.9, s * 44.9, "wood")
		_b(-DOCK_X + 0.3, DOCK_X - 0.3, 3.1, 3.35, s * 44.4, s * 44.7, "rust" if s > 0.0 else "teal")


## The cold rooms: seven rooms under one flat roof against the north
## corridor, every one with at least three doors. The roof is the north
## mezzanine, reached by a stair at each end, the catwalk and the conveyor.
func _cold_rooms() -> void:
	_b(-24, 24, ROOM_H, DECK_Y, 26, CORRIDOR_Z, "concrete")
	# Outside walls: south face onto the sorting floor, and the two ends.
	_wall(true, 26.2, -24, 24, 0, ROOM_H, "ice",
			[[-19.5, 2.0, 2.5], [-10.0, 2.0, 2.5], [0.0, 3.0, 2.7], [10.0, 2.0, 2.5], [19.5, 2.0, 2.5]], 0.4, false, "orange")
	_wall(false, -23.8, 26.4, CORRIDOR_Z, 0, ROOM_H, "ice", [[29.5, 2.0, 2.5]], 0.4, true, "orange")
	# Partitions. From each end: two small rooms, a long room, then the big
	# freezer in the middle.
	_wall(false, -15, 26.4, CORRIDOR_Z, 0, ROOM_H, "ice", [[30.0, 1.8, 2.5], [37.0, 1.8, 2.5]], 0.3, true, "orange")
	_wall(false, -7, 26.4, CORRIDOR_Z, 0, ROOM_H, "ice", [[28.6, 1.8, 2.5], [35.0, 2.0, 2.5]], 0.3, true, "orange")
	_wall(true, 33, -23.6, -15.15, 0, ROOM_H, "ice", [[-21.0, 1.8, 2.5]], 0.3, true, "orange")
	# Front-end rooms: pallets of boxes.
	_m(-17.6, -16.2, 0, 1.4, 31.0, 32.4, "white")
	_m(-23.4, -22.2, 0, 1.9, 31.4, 32.6, "cream")
	_m(-17.2, -16.0, 0, 1.0, 26.8, 28.0, "white")
	# Back-end rooms: compressors.
	_m(-23.4, -21.8, 0, 2.2, 36.3, 39.5, "steel")
	_m(-18.2, -16.6, 0, 1.6, 33.5, 35.3, "teal")
	# Long rooms: a shelving unit down the middle, crates at the back.
	_m(-11.6, -10.4, 0, 2.0, 30.6, 34.6, "steel")
	_m(-14.6, -13.4, 0, 1.2, 38.2, 39.6, "wood")
	_m(-8.4, -7.3, 0, 1.5, 30.4, 32.4, "white")
	# Freezer: two shelving islands and a tall stack in the middle.
	_m(-4.6, -3.6, 0, 2.0, 29.6, 33.4, "steel")
	_b(-1.1, 1.1, 0, 2.2, 35.6, 37.6, "white")
	_m(-6.6, -5.6, 0, 1.1, 37.0, 39.4, "wood")

	# Stairs up to the roof at both ends, against the corridor wall.
	_stair(Vector3(-32, 0, 38.7), Vector3(-24, DECK_Y, 38.7), 2.6, [1.0])
	# On the roof: railings (open where the catwalk and the conveyors arrive),
	# chiller units, ducts and a screen wall.
	_m(-24, -13.9, DECK_Y, DECK_Y + 1.0, 26, 26.2, "teal")
	_m(-12.1, -1.5, DECK_Y, DECK_Y + 1.0, 26, 26.2, "teal")
	_m(-24, -23.8, DECK_Y, DECK_Y + 1.0, 26.2, 37.25, "teal")
	_m(-20.5, -16.5, DECK_Y, DECK_Y + 2.2, 33.0, 36.0, "steel")
	_m(-20.0, -17.0, DECK_Y + 2.2, DECK_Y + 2.5, 33.5, 35.5, "dark")
	_m(-10.5, -7.5, DECK_Y, DECK_Y + 2.0, 28.6, 31.0, "steel")
	_m(-15.5, -9.0, DECK_Y, DECK_Y + 0.9, 37.8, 38.8, "dark")
	_m(-5.4, -4.2, DECK_Y, DECK_Y + 1.2, 33.4, 34.6, "wood")
	_m(-13.6, -12.6, DECK_Y, DECK_Y + 1.0, 31.5, 32.5, "wood")
	_b(-3.0, 3.0, DECK_Y, DECK_Y + 2.2, 36.6, 37.0, "ice")


## The staff block against the south corridor. Ground floor: a workshop open
## to the hall at each end, then locker rooms, then the break room in the
## middle. Its roof is the south mezzanine, with a row of offices on it whose
## windows look out over the hall floor.
func _staff_block() -> void:
	_b(-24, 24, ROOM_H, DECK_Y, -CORRIDOR_Z, -26, "concrete")
	_wall(true, -26.2, -24, 24, 0, ROOM_H, "cream",
			[[-19.5, 6.0, 3.2], [-4.2, 2.0, 2.3, 1.0], [0.0, 3.0, 2.7], [4.2, 2.0, 2.3, 1.0], [19.5, 6.0, 3.2]], 0.4, false, "navy")
	_wall(false, -23.8, -CORRIDOR_Z, -26.4, 0, ROOM_H, "cream", [[-30.0, 2.0, 2.5]], 0.4, true, "navy")
	_wall(false, -15, -CORRIDOR_Z, -26.4, 0, ROOM_H, "cream", [[-36.0, 1.8, 2.5]], 0.3, true, "navy")
	_wall(false, -6, -CORRIDOR_Z, -26.4, 0, ROOM_H, "cream", [[-30.0, 1.8, 2.5]], 0.3, true, "navy")
	# Workshop: bench, tool cabinets, a machine in the middle.
	_m(-23.6, -22.7, 0, 1.0, -39.4, -33.0, "wood")
	_m(-16.3, -15.15, 0, 2.0, -33.5, -29.5, "rust")
	_m(-20.6, -18.6, 0, 1.3, -33.4, -31.8, "teal")
	# Locker rooms: two rows of lockers and a bench.
	_m(-12.6, -12.0, 0, 2.0, -34.0, -28.0, "navy")
	_m(-8.8, -8.2, 0, 2.0, -38.6, -32.6, "navy")
	_m(-10.9, -10.4, 0, 0.5, -31.0, -28.0, "wood")
	# Break room: tables, a counter and vending machines.
	_m(-3.6, -2.0, 0, 0.8, -35.5, -32.0, "wood")
	_b(-1.0, 1.0, 0, 2.0, -39.7, -38.9, "rust")
	_m(-5.8, -5.0, 0, 1.0, -39.6, -36.0, "steel")

	# Stairs up at both ends, against the corridor wall.
	_stair(Vector3(-32, 0, -38.7), Vector3(-24, DECK_Y, -38.7), 2.6, [-1.0])
	# Offices on the roof: three rooms in a row, a balcony in front of them
	# and an open terrace at each end where the stairs arrive.
	_wall(true, -30, -14.15, 14.15, DECK_Y, OFFICE_TOP, "cream",
			[[-11.3, 2.6, 2.3, 1.0], [-7.6, 2.6, 2.3, 1.0], [-3.2, 2.2, 2.3, 1.0], [0.0, 1.8, 2.4],
			[3.2, 2.2, 2.3, 1.0], [7.6, 2.6, 2.3, 1.0], [11.3, 2.6, 2.3, 1.0]], 0.3, false, "navy")
	_wall(false, -14, -CORRIDOR_Z, -30.15, DECK_Y, OFFICE_TOP, "cream", [[-35.0, 1.8, 2.4]], 0.3, true, "navy")
	_wall(false, -5, -CORRIDOR_Z, -30.15, DECK_Y, OFFICE_TOP, "cream", [[-37.0, 1.8, 2.4]], 0.2, true, "navy")
	_m(-11.2, -8.2, DECK_Y, DECK_Y + 0.8, -34.6, -33.4, "wood")
	_m(-13.6, -13.0, DECK_Y, DECK_Y + 1.6, -39.6, -37.2, "steel")
	_b(-2.0, 2.0, DECK_Y, DECK_Y + 0.8, -35.2, -34.0, "wood")
	_m(-4.7, -4.1, DECK_Y, DECK_Y + 1.6, -33.6, -31.2, "steel")
	# Balcony and terrace railings, an air handler and crates on each terrace.
	_m(-24, -1.5, DECK_Y, DECK_Y + 1.0, -26.2, -26, "teal")
	_m(-24, -23.8, DECK_Y, DECK_Y + 1.0, -37.25, -26.2, "teal")
	_m(-21.5, -18.5, DECK_Y, DECK_Y + 1.9, -33.5, -31.5, "steel")
	_m(-16.6, -15.4, DECK_Y, DECK_Y + 1.2, -28.6, -27.4, "wood")


## The catwalk: from one mezzanine to the other, straight across the hall,
## with a platform in the middle and a stair down from it to each side.
func _catwalk() -> void:
	_b(-1.5, 1.5, ROOM_H, DECK_Y, 4, 26, "steel")
	_b(-1.5, 1.5, ROOM_H, DECK_Y, -26, -4, "steel")
	_b(-4, 4, ROOM_H, DECK_Y, -4, 4, "steel")
	_stair(Vector3(-11, 0, 0), Vector3(-4, DECK_Y, 0), 2.6, [1.0, -1.0])
	for s: float in [1.0, -1.0]:
		# The platform stands on four piers, one each side of each stair. With
		# the stairs they close the middle of the hall to long shots east-west.
		_m(-4, -3.5, 0, ROOM_H, s * 1.3, s * 4, "dark")
		# Legs half-way along each span.
		_m(-1.5, -1.1, 0, ROOM_H, s * 13.3, s * 13.7, "dark")
		# Platform railings, open for the catwalk and the stairs.
		_m(-4, -1.5, DECK_Y, DECK_Y + 1.0, s * 3.85, s * 4, "teal")
		_m(-4, -3.85, DECK_Y, DECK_Y + 1.0, s * 1.3, s * 3.85, "teal")
	# Catwalk railings. The south span has a gap each side where a container
	# stands close enough to climb across from.
	_m(-1.5, -1.35, DECK_Y, DECK_Y + 1.0, 4, 26, "teal")
	_m(-1.5, -1.35, DECK_Y, DECK_Y + 1.0, -26, -12.5, "teal")
	_m(-1.5, -1.35, DECK_Y, DECK_Y + 1.0, -9.5, -4, "teal")
	# A signboard across the middle of the platform, so the catwalk is not
	# one 50 m shooting lane, and crates in two corners.
	_b(-1.6, 1.6, DECK_Y, DECK_Y + 2.2, -0.15, 0.15, "navy")
	_m(-3.7, -2.5, DECK_Y, DECK_Y + 1.2, -3.7, -2.5, "wood")
	_b(-1.35, -0.55, DECK_Y, DECK_Y + 1.1, 14.5, 15.7, "wood")
	_b(0.55, 1.35, DECK_Y, DECK_Y + 1.1, -18.2, -17.0, "wood")


## Pallet racking, 7.7 m tall, in two fields either side of the main aisle:
## three rows running towards the middle on the north side, two rows across
## on the south side. Runs are broken at different places in each row.
func _racking() -> void:
	# North field: rows along x.
	_rack(true, 7.0, -42.0, -31.8, 1)
	_rack(true, 7.0, -27.8, -17.6, 5)
	_rack(true, 13.0, -42.0, -35.2, 2)
	_rack(true, 13.0, -31.2, -17.6, 6)
	_rack(true, 19.0, -42.0, -28.4, 3)
	_rack(true, 19.0, -24.4, -17.6, 4)
	# South field: rows along z.
	_rack(false, -40.0, -25.0, -14.8, 7)
	_rack(false, -40.0, -10.8, -4.0, 8)
	_rack(false, -34.5, -25.0, -18.2, 9)
	_rack(false, -34.5, -14.2, -4.0, 10)


## The sorting floor in front of the cold rooms: a conveyor that runs in from
## each side, turns north and climbs to the mezzanine. The belts are 1.45 m
## up: vault them, crouch under them, or walk up the incline. The sorter and
## the two scanner hoods on the belts stand in line with the racking aisles.
func _sorting_floor() -> void:
	_m(-13.7, -2.5, 1.25, 1.45, 10.3, 11.7, "belt")
	_m(-13.7, -12.3, 1.25, 1.45, 11.7, 19.0, "belt")
	_mramp(Vector3(-13, 1.45, 19), Vector3(-13, DECK_Y, 26), 1.4, "belt", 0.2)
	for x: float in [-13.0, -6.0, -2.8]:
		_m(x - 0.1, x + 0.1, 0, 1.25, 10.5, 11.5, "steel")
	_m(-13.5, -12.5, 0, 1.25, 18.7, 18.9, "steel")
	_m(-13.2, -12.8, 0, 2.75, 22.6, 23.0, "steel")
	_m(-10.5, -6.5, 0, 2.4, 7.9, 10.3, "teal")
	_m(-10.2, -8.2, 1.45, 2.5, 10.25, 11.75, "steel")
	_m(-13.75, -12.25, 1.45, 2.6, 14.5, 17.5, "steel")
	_m(-5.0, -4.2, 1.45, 2.05, 10.6, 11.4, "wood")
	# Packing benches, roll cages and loose pallets.
	_m(-9.4, -6.4, 0, 1.0, 15.0, 16.2, "steel")
	_m(-16.6, -15.6, 0, 1.8, 13.0, 14.0, "steel")
	_m(-5.2, -4.0, 0, 1.2, 12.6, 13.8, "wood")
	# Goods waiting outside the cold rooms. One stack against the wall and
	# one out in the aisle, so the aisle along the wall is not a lane.
	_m(-17.4, -15.0, 0, 2.4, 23.2, 26.0, "white")
	_m(-7.6, -5.2, 0, 2.2, 20.4, 23.4, "cream")
	_m(-7.2, -5.8, 2.2, 3.0, 21.0, 22.6, "white")
	_m(-22.4, -21.2, 0, 1.2, 22.4, 23.6, "white")
	_m(-21.2, -20.0, 0, 1.8, 22.0, 23.2, "wood")


## The container yard in front of the staff block. On each side a container
## beside the catwalk (crate, container, catwalk is a climb) and a stack that
## goes up in steps to 5.2 m, the highest perch on the map.
func _container_yard() -> void:
	_m(-13.0, -7.0, 0, 2.6, -9.5, -7.0, "rust")
	_m(-4.2, -1.7, 0, 2.6, -14.0, -8.0, "navy")
	_m(-4.2, -2.9, 0, 1.3, -15.3, -14.0, "wood")
	_m(-16.0, -13.5, 0, 2.6, -21.0, -15.0, "green")
	_m(-16.0, -13.5, 2.6, 5.2, -21.0, -15.0, "mustard")
	_m(-13.5, -11.0, 0, 2.6, -21.0, -15.0, "navy")
	_m(-13.5, -12.2, 2.6, 3.9, -18.7, -17.4, "wood")
	_m(-11.0, -9.7, 0, 1.3, -17.0, -15.7, "wood")
	_m(-9.0, -3.0, 0, 2.6, -24.0, -21.5, "teal")
	_mbox(Vector3(-6.2, 3.9, -22.75), Vector3(6.0, 2.6, 2.5), "rust", 14.0)
	# Loose cover in the gaps, and a stack against the staff block wall.
	_m(-8.4, -7.2, 0, 1.2, -13.4, -12.2, "wood")
	_m(-8.4, -7.2, 1.2, 1.9, -13.4, -12.6, "cream")
	_m(-6.2, -5.4, 0, 1.0, -18.4, -17.6, "rust")
	_m(-13.2, -10.8, 0, 2.4, -25.9, -23.5, "cream")


## Everything else on the hall floor: cover in front of the dock doorways,
## pallets stacked in steps, forklifts, and the lobbies under the stairs.
func _hall_floor() -> void:
	# In front of the dock partition: a screen facing each north doorway,
	# and things against the wall between the doorways.
	_m(-46.2, -45.0, 0, 2.0, 9.4, 12.6, "white")
	_m(-46.2, -45.0, 2.0, 2.9, 10.2, 11.8, "cream")
	_m(-41.0, -35.0, 0, 2.6, 29.6, 32.1, "navy")
	_m(-41.0, -39.7, 0, 1.3, 32.1, 33.4, "wood")
	_m(-48.7, -46.4, 0, 2.4, 19.0, 21.4, "green")
	_m(-48.7, -46.4, 0, 2.2, -21.6, -19.2, "cream")
	_m(-48.7, -47.2, 0, 2.6, -1.5, 1.5, "steel")
	# South lobby: a forklift on charge, charger cabinets on the wall.
	_m(-41.5, -38.5, 0, 2.0, -39.8, -39.0, "green")
	_prop(Vector3(-40.5, 0, -34.5), 15.0, FORKLIFT)
	_m(-44.6, -43.4, 0, 1.6, -29.0, -27.8, "wood")
	_m(-37.6, -36.4, 0, 1.3, -31.6, -29.2, "white")
	# North lobby.
	_m(-29.6, -28.4, 0, 1.4, 31.0, 33.4, "cream")
	_prop(Vector3(-36.5, 0, 23.4), -80.0, PALLET_TRUCK)
	# The main aisle: things left in the way.
	_prop(Vector3(-36.0, 0, 1.4), 75.0, FORKLIFT)
	_m(-37.2, -36.0, 0, 1.2, 2.9, 4.1, "wood")
	_m(-26.0, -24.0, 0, 2.4, 2.8, 5.6, "cream")
	_m(-28.6, -27.4, 0, 1.7, -1.6, -0.4, "white")
	_m(-27.4, -26.2, 0, 1.1, -1.2, 0.0, "cream")
	# Block stacks between the south racking and the containers: pallets piled
	# in steps of 1.2 m, to climb or to fight round.
	_m(-30.5, -28.0, 0, 1.2, -24.5, -22.0, "cream")
	_m(-28.0, -25.5, 0, 2.4, -24.5, -22.0, "wood")
	_m(-30.5, -28.0, 0, 2.4, -22.0, -19.5, "white")
	_m(-28.0, -25.5, 0, 3.6, -22.0, -19.5, "cream")
	_m(-23.5, -21.0, 0, 1.2, -24.5, -22.0, "wood")
	_m(-21.0, -18.5, 0, 2.4, -24.5, -22.0, "cream")
	_m(-23.5, -21.0, 0, 2.4, -22.0, -19.5, "white")
	_m(-30.5, -28.0, 0, 3.6, -14.5, -12.0, "wood")
	_m(-28.0, -25.5, 0, 1.2, -14.5, -12.0, "white")
	_m(-30.5, -28.0, 0, 2.4, -12.0, -9.5, "cream")
	_m(-23.5, -21.0, 0, 2.4, -14.5, -12.0, "cream")
	_m(-21.0, -18.5, 0, 1.2, -14.5, -12.0, "white")
	_m(-23.5, -21.0, 0, 1.2, -12.0, -9.5, "wood")
	_m(-26.6, -25.4, 0, 1.2, -8.0, -6.8, "cream")


# --- light -----------------------------------------------------------------

## No sky to light this one. A strong flat ambient makes every corner
## readable, two shadowless fill lights give the boxes shape (they reach under
## the mezzanines and into the tunnel, being shadowless), and a sun that does
## cast shadows comes through the skylights as stripes on the floor.
func build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.66, 0.78)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.92, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.8, 0.86)
	env.fog_density = 0.0016
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	fill.light_color = Color(1.0, 0.96, 0.9)
	fill.light_energy = 0.5
	add_child(fill)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-30.0, -150.0, 0.0)
	back.light_color = Color(0.82, 0.9, 1.0)
	back.light_energy = 0.28
	add_child(back)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-68.0, 12.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 0.3
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 0.8
	sun.shadow_blur = 1.0
	add_child(sun)
