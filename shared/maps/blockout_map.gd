class_name BlockoutMap
extends MapBase
## A map assembled from boxes and ramps in code. Good for test maps: quick to
## change, no art needed, and it produces collision, visuals and a navmesh from
## one description. Subclasses override build().

const SHADER := preload("res://shared/maps/blockout.gdshader")
const UNLIT_SHADER := preload("res://shared/maps/unlit.gdshader")

## Named colours a map can paint with.
var palette := {
	"ground": Color(0.3, 0.29, 0.28),
	"concrete": Color(0.5, 0.48, 0.44),
	"wall": Color(0.4, 0.4, 0.39),
	"dark": Color(0.2, 0.21, 0.23),
	"rust": Color(0.58, 0.22, 0.15),
	"teal": Color(0.12, 0.42, 0.44),
	"mustard": Color(0.66, 0.46, 0.1),
	"navy": Color(0.14, 0.2, 0.36),
	"cream": Color(0.58, 0.52, 0.4),
	"wood": Color(0.5, 0.34, 0.18),
}.merged(VehicleKit.COLORS)

## Names from the palette drawn at full brightness whatever the light: lamps, or
## the sky seen through a roof.
var unlit: Array[String] = []

## Colours that say whose end it is. They trade places when the teams do.
var team_colors := {"orange": "blue", "blue": "orange", "orange_wall": "blue_wall", "blue_wall": "orange_wall"}

## When true, every piece added is mirrored through the map centre as well.
var symmetric := false

## While true, the pieces added are roofs, beams, or houses outside the map: as
## solid as any other, but nobody can get there, so the navmesh is baked without
## them. To the baker a roof is one more floor, and the ground next door is
## something to search.
var overhead := false

## Whether to make anything to look at. A test may want to on a machine without
## a screen.
var visual := MapBase.is_visual()
## Whether to put all the blocks together into a few meshes. See _merge_visuals().
var merged := true

## The two ends of every flight of stairs, bottom first.
var flights: Array = []
## The same for every slope wide enough to walk on, stairs or not, and its width.
var slopes: Array = []

var _unit_box: BoxMesh
var _materials := {}
var _geometry: Node3D
var _overhead: Array[StaticBody3D] = []
var _ladder_guards: Array[StaticBody3D] = []
var _drawn: Array[MeshInstance3D] = [] # every block to be seen
var _stairs_drawn: Array[MeshInstance3D] = [] # and ladders
var _stair_meshes := {}
var _stair_shapes := {} # mesh -> [corners, normals], four corners to a face
var _plain := {} # mesh -> true, for those without the lines of the metre grid


func _ready() -> void:
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)
	if visual:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	build()
	build_glass_visual()
	if visual:
		build_environment()
	if for_bots:
		bake_navigation()
	if visual:
		_part_faces()
		finish_drawing()


## Put what is to be drawn together, unless a test wants it in pieces.
func finish_drawing() -> void:
	if not merged:
		return
	_merge_visuals()
	_drawn.clear()
	_stairs_drawn.clear()
	_unseen.clear()
	_face_in.clear()


## Override: describe the map with box(), ramp(), add_spawn(), hotspots and
## the places for points and the hill.
func build() -> void:
	pass


func box(center: Vector3, size: Vector3, color: String, yaw_deg := 0.0) -> void:
	_add_block(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), center), size, color)
	if symmetric:
		var twin := Vector3(-center.x, center.y, -center.z)
		_add_block(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), twin), size, color)


## Glaze an upright rectangular opening. `center` and `size` describe the
## opening; the thinner of its two sideways measures is taken as the thickness
## of the wall, and the glass goes in the middle of that.
func window(center: Vector3, size: Vector3) -> void:
	_add_window(center, size)
	if symmetric:
		_add_window(Vector3(-center.x, center.y, -center.z), size)


## A window wider than MAX_PANE is made of several panes side by side.
const MAX_PANE := 4.5

func _add_window(center: Vector3, size: Vector3) -> void:
	var across_x := size.x >= size.z
	var width := size.x if across_x else size.z
	var n := ceili(width / MAX_PANE - 0.001)
	var each := width / n
	for i in n:
		var off := (i + 0.5) * each - width * 0.5
		if across_x:
			add_pane(center + Vector3(off, 0.0, 0.0), Vector3(each, size.y, GLASS_THICKNESS))
		else:
			add_pane(center + Vector3(0.0, 0.0, off), Vector3(GLASS_THICKNESS, size.y, each))


## A walkable slab whose top surface runs from `bottom` to `top` (both are
## centre points of the walking surface).
func ramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness := 0.3) -> void:
	_add_ramp(bottom, top, width, color, thickness)
	if symmetric:
		_add_ramp(Vector3(-bottom.x, bottom.y, -bottom.z), Vector3(-top.x, top.y, -top.z), width, color, thickness)


## A ramp to walk on that looks like a flight of stairs. The slope runs through
## the middle of the steps, so feet are never more than half a step off them.
func stairs(bottom: Vector3, top: Vector3, width: float, color: String, thickness := 0.3) -> void:
	_add_ramp(bottom, top, width, color, thickness, true)
	flights.append([bottom, top])
	if symmetric:
		flights.append([Vector3(-bottom.x, bottom.y, -bottom.z), Vector3(-top.x, top.y, -top.z)])
		_add_ramp(Vector3(-bottom.x, bottom.y, -bottom.z), Vector3(-top.x, top.y, -top.z), width, color, thickness, true)


## The solid balustrade for one side of a ramp or stairs that run along X or Z,
## as blocks: the slope in between as [bottom, top, thickness] for ramp(), then
## a [centre, size] for box() at either end. `bottom` and `top` are the ends of
## the walking surface below it. It comes `above` that and goes `below` it.
##
## A block tilted by itself will not do. Its ends are square to the slope, so the
## upper one would lean out over the landing at knee height, in the way of
## anybody turning onto the stairs, and the lower one would leave a gap at the
## floor. This stops short at the top and has an upright post at each end.
static func balustrade(bottom: Vector3, top: Vector3, wide: float, above: float, below: float) -> Array:
	var run := Vector3(top.x - bottom.x, 0.0, top.z - bottom.z)
	var length := run.length()
	var way := run / length
	var angle := atan2(top.y - bottom.y, length)
	var tall := above + below
	var lean := tall * sin(angle)
	var over := Vector3(0.0, above, 0.0)
	var across := Vector3(absf(way.z), 0.0, absf(way.x)) * wide
	var along := Vector3(absf(way.x), 0.0, absf(way.z)) * lean
	var stop := bottom.lerp(top, 1.0 - lean / length)
	# The upper post reaches down as far as the slope's own underside.
	var post := tall / cos(angle)
	return [
		[bottom + over, stop + over, tall],
		[bottom + way * lean * 0.5 + over * 0.5, along + across + over],
		[top - way * lean * 0.5 + over - Vector3(0.0, post * 0.5, 0.0), along + across + Vector3(0.0, post, 0.0)],
	]


## A ladder from the ground at `foot`, which is in the plane of its rungs, up to
## the floor at `top`, climbed from the side `out` points to. The edge of that
## floor has to be right behind the rungs, with no rail there. `wall` is how far
## behind them there is something to fix it to, or 0 for one that stands by
## itself, which nobody walks through.
func ladder(foot: Vector3, top: float, out: Vector3, color: String, wall := 0.0) -> void:
	_add_ladder(foot, top, out, color, wall)
	if symmetric:
		_add_ladder(Vector3(-foot.x, foot.y, -foot.z), top, Vector3(-out.x, 0.0, -out.z), color, wall)


const LADDER_BAR := 0.07
const LADDER_RUNG := 0.04
const LADDER_STEP := 0.3
const LADDER_HOLD := 1.05 ## how far the uprights go on above the floor, to hold on to
const LADDER_BRACKETS := 2.4

func _add_ladder(foot: Vector3, top: float, out: Vector3, color: String, wall: float) -> void:
	var l := Ladder.make(foot, top, out)
	ladders.append(l)
	if wall <= 0.0:
		# Up to under the hull of somebody about to climb off.
		var high := top - PlayerMotor.LEDGE_MAX - foot.y
		var size := Vector3(absf(l.side().x), 0.0, absf(l.side().z)) * Ladder.WIDTH + l.out.abs() * LADDER_BAR + Vector3(0.0, high, 0.0)
		_ladder_guards.append(add_clip(foot + Vector3(0.0, high * 0.5, 0.0), size))
	if not visual:
		return
	var high := top - foot.y
	var half := Ladder.WIDTH * 0.5 + LADDER_BAR * 0.5
	var bars: Array = [] # [centre, size]: x along the rungs, z towards the climber
	for end: float in [-half, half]:
		bars.append([Vector3(end, (high + LADDER_HOLD) * 0.5, 0.0), Vector3(LADDER_BAR, high + LADDER_HOLD, LADDER_BAR)])
		if wall > 0.0:
			var many := maxi(ceili(high / LADDER_BRACKETS), 1)
			for i in many:
				bars.append([Vector3(end, (i + 0.5) * high / many, -wall * 0.5), Vector3(LADDER_BAR * 0.6, LADDER_BAR * 0.6, wall)])
	var rungs := floori((high - 0.02) / LADDER_STEP)
	for i in rungs:
		bars.append([Vector3(0.0, high - (rungs - 1 - i) * LADDER_STEP - 0.05, 0.0), Vector3(Ladder.WIDTH, LADDER_RUNG, LADDER_RUNG)])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var unit := _box_shape(0)
	for bar: Array in bars:
		verts.append_array(Transform3D(Basis.from_scale(bar[1]), bar[0]) * (unit[0] as PackedVector3Array))
		normals.append_array(unit[1])
	var mi := MeshInstance3D.new()
	mi.mesh = _quads(verts, normals)
	mi.material_override = _material(color)
	_stair_shapes[mi.mesh] = [verts, normals]
	var stand := Node3D.new()
	stand.transform = Transform3D(Basis(l.side(), Vector3.UP, l.out), foot)
	stand.add_child(mi)
	_geometry.add_child(stand)
	_stairs_drawn.append(mi)


func spawn_pair(pos: Vector3, yaw_deg: float) -> void:
	add_spawn(0, pos, yaw_deg)
	add_spawn(1, Vector3(-pos.x, pos.y, -pos.z), yaw_deg + 180.0)


func hotspot(pos: Vector3) -> void:
	hotspots.append(pos)
	if symmetric and (absf(pos.x) > 0.01 or absf(pos.z) > 0.01):
		hotspots.append(Vector3(-pos.x, pos.y, -pos.z))


## The same place in the other half of the map; the place itself if there is none.
func counterpart(pos: Vector3) -> Vector3:
	return Vector3(-pos.x, pos.y, -pos.z) if symmetric else pos


## The middle of a place that can be point A, B or C, on the floor, and of the
## same one in the other half.
func point_spot(pos: Vector3) -> void:
	_put_spot(point_spots, pos)


## The same for the hill. It belongs in the middle of the map.
func hill_spot(pos: Vector3) -> void:
	_put_spot(hill_spots, pos)


func _put_spot(spots: Array[Vector3], pos: Vector3) -> void:
	spots.append(pos)
	if counterpart(pos).distance_to(pos) > 0.5:
		spots.append(counterpart(pos))


func _add_ramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness: float, steps := false) -> void:
	if width > 0.9 and not overhead:
		slopes.append([bottom, top, width])
	var along := top - bottom
	var length := along.length()
	var z := along / length
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	var center := (bottom + top) * 0.5 - y * thickness * 0.5
	var body := _add_block(Transform3D(Basis(x, y, z), center), Vector3(width, thickness, length), color, not steps)
	if steps and visual:
		var mi := MeshInstance3D.new()
		mi.mesh = _stair_mesh(Vector2(along.x, along.z).length(), along.y, width, thickness)
		mi.material_override = _material(color)
		var way := Vector3(along.x, 0.0, along.z).normalized()
		mi.transform = body.transform.affine_inverse() * Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), bottom)
		body.add_child(mi)
		_stairs_drawn.append(mi)


func _add_block(xform: Transform3D, size: Vector3, color: String, drawn := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = MoveProbe.WORLD_MASK
	body.collision_mask = 0
	body.transform = xform
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	if visual and drawn:
		var mi := MeshInstance3D.new()
		mi.mesh = _unit_box
		mi.scale = size
		mi.material_override = _material(color)
		body.add_child(mi)
		_drawn.append(mi)
	_geometry.add_child(body)
	if overhead:
		_overhead.append(body)
	return body


## A vehicle of a VehicleKit kind standing at `at`, facing +Z before it is
## turned. On a slope it is `uphill_deg` higher in front.
func vehicle(kind: String, at: Vector3, yaw_deg: float, color: String, uphill_deg := 0.0) -> void:
	_add_vehicle(kind, at, yaw_deg, color, uphill_deg)
	if symmetric:
		_add_vehicle(kind, Vector3(-at.x, at.y, -at.z), yaw_deg + 180.0, color, uphill_deg)


func _add_vehicle(kind: String, at: Vector3, yaw_deg: float, color: String, uphill_deg: float) -> void:
	var made := VehicleKit.make(kind)
	var body := StaticBody3D.new()
	body.collision_layer = MoveProbe.WORLD_MASK
	body.collision_mask = 0
	body.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis(Vector3.RIGHT, -deg_to_rad(uphill_deg)), at)
	for shape in made.solids:
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	if visual:
		for flat: bool in [false, true]:
			var shapes := made.patches if flat else made.faces
			for paint: String in shapes:
				var key := [paint, flat]
				if not made.meshes.has(key):
					made.meshes[key] = _quads(shapes[paint][0], shapes[paint][1])
				var mi := MeshInstance3D.new()
				mi.mesh = made.meshes[key]
				mi.material_override = _material(color if paint == "" else paint)
				if flat:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_stair_shapes[mi.mesh] = shapes[paint]
				_plain[mi.mesh] = true
				body.add_child(mi)
				_stairs_drawn.append(mi)
	_geometry.add_child(body)


const STAIR_RISE := 0.2 ## metres, about

## Steps from the origin up to `rise` metres above and `run` metres along +Z,
## closed underneath by a slope `thickness` below them.
func _stair_mesh(run: float, rise: float, width: float, thickness: float) -> ArrayMesh:
	var key := Vector4(run, rise, width, thickness)
	if _stair_meshes.has(key):
		return _stair_meshes[key]
	var n := maxi(roundi(rise / STAIR_RISE), 1)
	var tread := run / n
	var riser := rise / n
	var slope := Vector2(run, rise).normalized()
	var under := -thickness / slope.x
	var x := width * 0.5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
		verts.append_array(PackedVector3Array([a, b, c, d]))
		normals.append_array(PackedVector3Array([normal, normal, normal, normal]))
	# Corners are given anticlockwise as seen from outside.
	for i in n:
		var z0 := i * tread
		var z1 := z0 + tread
		var y := (i + 0.5) * riser
		var before := maxf(y - riser, 0.0)
		var low0 := i * riser + under
		quad.call(Vector3(-x, y, z0), Vector3(-x, y, z1), Vector3(x, y, z1), Vector3(x, y, z0), Vector3.UP)
		quad.call(Vector3(-x, before, z0), Vector3(-x, y, z0), Vector3(x, y, z0), Vector3(x, before, z0), Vector3.FORWARD)
		quad.call(Vector3(x, low0, z0), Vector3(x, y, z0), Vector3(x, y, z1), Vector3(x, low0 + riser, z1), Vector3.RIGHT)
		quad.call(Vector3(-x, low0 + riser, z1), Vector3(-x, y, z1), Vector3(-x, y, z0), Vector3(-x, low0, z0), Vector3.LEFT)
	quad.call(Vector3(-x, under, 0.0), Vector3(x, under, 0.0), Vector3(x, rise + under, run), Vector3(-x, rise + under, run), Vector3(0.0, -slope.x, slope.y))
	quad.call(Vector3(-x, under, 0.0), Vector3(-x, 0.0, 0.0), Vector3(x, 0.0, 0.0), Vector3(x, under, 0.0), Vector3.FORWARD)
	quad.call(Vector3(x, rise + under, run), Vector3(x, rise - riser * 0.5, run), Vector3(-x, rise - riser * 0.5, run), Vector3(-x, rise + under, run), Vector3.BACK)
	_stair_meshes[key] = _quads(verts, normals)
	_stair_shapes[_stair_meshes[key]] = [verts, normals]
	return _stair_meshes[key]


## Blocks run into each other all over a map, and where two of different colours
## have a face in the very same place it flickers between them. The smaller face
## of the two is drawn this much further in, which puts it out of sight inside
## the other block. Only what is drawn moves. What is solid stays where it was.
##
## A face that lies flat against a larger one looking the other way, like the
## underside of a crate on the floor, cannot be seen at all and is left out.
const PART := 0.01
const SAME_PLANE := 0.004

## What a block looks like to the code below: how far it reaches along each axis,
## whether it is turned, so that this is more than it fills, and its colour. A
## face is a number: its block * 6 + its axis * 2 + which end of that axis.
var _reach_lo := PackedVector3Array()
var _reach_hi := PackedVector3Array()
var _turned_block := PackedByteArray()
var _color_of := PackedInt32Array()
var _face_in := {} # face -> how many times PART it is drawn further in
var _unseen := {} # block -> bits of the faces that are left out

func _part_faces() -> void:
	# Every face as a sortable number: how far out it is, in half millimetres,
	# and which one it is. First the ones that face along an axis, by the way
	# they face: -X, +X, -Y, +Y, -Z, +Z. Then the others.
	var facing: Array[PackedInt64Array] = [[], [], [], [], [], []]
	var askew := {}
	var colors := {}
	_reach_lo.resize(_drawn.size())
	_reach_hi.resize(_drawn.size())
	_turned_block.resize(_drawn.size())
	_color_of.resize(_drawn.size())
	for b in _drawn.size():
		var mi := _drawn[b]
		var body: Node3D = mi.get_parent()
		var half := mi.scale * 0.5
		var at := body.position
		var basis := body.basis
		if not colors.has(mi.material_override):
			colors[mi.material_override] = colors.size()
		_color_of[b] = colors[mi.material_override]
		if basis == Basis.IDENTITY:
			_reach_lo[b] = at - half
			_reach_hi[b] = at + half
			for axis in 3:
				var id := b * 6 + axis * 2
				facing[axis * 2].append(((roundi((half[axis] - at[axis]) * 2000.0) + (1 << 24)) << 24) | id)
				facing[axis * 2 + 1].append(((roundi((half[axis] + at[axis]) * 2000.0) + (1 << 24)) << 24) | (id + 1))
			continue
		_turned_block[b] = 1
		var out := basis.x.abs() * half.x + basis.y.abs() * half.y + basis.z.abs() * half.z
		_reach_lo[b] = at - out
		_reach_hi[b] = at + out
		for axis in 3:
			var n := basis[axis]
			var main := n.abs().max_axis_index()
			for end in 2:
				var id := b * 6 + axis * 2 + end
				var way := n if end == 1 else -n
				if absf(n[main]) > 0.99999:
					var far := half[axis] + at[main] * signf(way[main])
					facing[main * 2 + (1 if way[main] > 0.0 else 0)].append(((roundi(far * 2000.0) + (1 << 24)) << 24) | id)
				else:
					var key := Vector3i((way * 500.0 + Vector3.ONE * 0.3).round())
					if not askew.has(key):
						askew[key] = PackedInt64Array()
					askew[key].append(((roundi((way.dot(at) + half[axis]) * 2000.0) + (1 << 24)) << 24) | id)
	for axis in 3:
		var low := _planes(facing[axis * 2])
		var high := _planes(facing[axis * 2 + 1])
		# Planes with faces looking either way, by how far along the axis.
		var there := {}
		for plane: PackedInt32Array in high:
			there[roundi(_reach_hi[plane[0] / 6][axis] * 250.0)] = plane
		for plane: PackedInt32Array in low:
			var along := roundi(_reach_lo[plane[0] / 6][axis] * 250.0)
			for near in [along - 1, along, along + 1]:
				if there.has(near):
					_leave_out(plane, there[near], axis)
					_leave_out(there[near], plane, axis)
		for plane: PackedInt32Array in low + high:
			_part_plane(plane, axis)
	for faces: PackedInt64Array in askew.values():
		for plane: PackedInt32Array in _planes(faces):
			_part_plane(plane, -1)
	for face: int in _face_in:
		var mi := _drawn[face / 6]
		var axis := face / 2 % 3
		var by: float = PART * _face_in[face]
		mi.scale[axis] = maxf(mi.scale[axis] - by, 0.001)
		mi.position[axis] += by * (0.5 if face % 2 == 0 else -0.5)


## Faces that look the same way, put together by the plane they are in.
func _planes(faces: PackedInt64Array) -> Array[PackedInt32Array]:
	faces.sort()
	var out: Array[PackedInt32Array] = []
	var last := -100
	for key in faces:
		var far := key >> 24
		if far - last >= int(SAME_PLANE * 2000.0):
			out.append(PackedInt32Array())
		out[-1].append(key & 0xffffff)
		last = far
	return out


## Leave out those of `faces` that are right behind one of `others`, which are in
## the same place and look the other way.
func _leave_out(faces: PackedInt32Array, others: PackedInt32Array, axis: int) -> void:
	var p := (axis + 1) % 3
	var q := (axis + 2) % 3
	for g in others:
		var over := g / 6
		if _turned_block[over] == 1:
			continue
		var lo := _reach_lo[over]
		var hi := _reach_hi[over]
		var p0 := lo[p] - 0.001
		var p1 := hi[p] + 0.001
		var q0 := lo[q] - 0.001
		var q1 := hi[q] + 0.001
		for f in faces:
			var b := f / 6
			if _reach_lo[b][p] >= p0 and _reach_hi[b][p] <= p1 and _reach_lo[b][q] >= q0 and _reach_hi[b][q] <= q1:
				_unseen[b] = _unseen.get(b, 0) | (1 << (f % 6))


## The largest of the faces in one plane stays, and each one after that goes
## behind whatever larger ones of other colours it overlaps.
func _part_plane(plane: PackedInt32Array, axis: int) -> void:
	if plane.size() < 2:
		return
	var color := _color_of[plane[0] / 6]
	var plain := true
	var by_size := PackedInt64Array()
	for f in plane:
		if _unseen.has(f / 6) and _unseen[f / 6] & (1 << (f % 6)):
			continue
		plain = plain and _color_of[f / 6] == color
		var size := _drawn[f / 6].scale
		by_size.append((roundi(size[(f / 2 + 1) % 3] * size[(f / 2 + 2) % 3] * 1000.0) << 24) | (0xffffff - f))
	if plain:
		return
	by_size.sort()
	by_size.reverse()
	var p := (axis + 1) % 3
	var q := (axis + 2) % 3
	var faces := PackedInt32Array()
	var depth := PackedInt32Array()
	for key in by_size:
		faces.append(0xffffff - (key & 0xffffff))
		depth.append(0)
	for i in range(1, faces.size()):
		var a := faces[i] / 6
		var lo := _reach_lo[a] + Vector3.ONE * 0.001
		var hi := _reach_hi[a] - Vector3.ONE * 0.001
		color = _color_of[a]
		for j in i:
			var b := faces[j] / 6
			if _color_of[b] == color or depth[j] < depth[i]:
				continue
			if axis >= 0 and (lo[p] >= _reach_hi[b][p] or hi[p] <= _reach_lo[b][p] or lo[q] >= _reach_hi[b][q] or hi[q] <= _reach_lo[b][q]):
				continue
			if (axis < 0 or _turned_block[a] + _turned_block[b] > 0) and not _overlap(faces[i], faces[j]):
				continue
			depth[i] = depth[j] + 1
		if depth[i] > 0:
			_face_in[faces[i]] = depth[i]


func _overlap(f: int, g: int) -> bool:
	var sides := []
	for face: int in [f, g]:
		var body: Node3D = _drawn[face / 6].get_parent()
		var size := (body.get_child(0) as CollisionShape3D).shape as BoxShape3D
		var axis := face / 2 % 3
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		sides.append_array([body.position + body.basis[axis] * size.size[axis] * (0.5 if face % 2 == 1 else -0.5),
				body.basis[u] * size.size[u] * 0.5, body.basis[v] * size.size[v] * 0.5])
	return faces_overlap(sides[0], sides[1], sides[2], sides[3], sides[4], sides[5])


## A thousand boxes drawn one by one is a lot to ask, and the sun's shadows ask
## for them again up to four times over. So what is drawn is put together into a
## few large meshes, one for each square of MERGE_CELL metres, with the colours
## in the vertices. In squares, so that one behind the camera is still skipped
## and a lamp only touches what is near it. Collision is untouched.
const MERGE_CELL := 40.0

func _merge_visuals() -> void:
	var cells := {}
	for i in _drawn.size() + _stairs_drawn.size():
		var mi := _drawn[i] if i < _drawn.size() else _stairs_drawn[i - _drawn.size()]
		var body: Node3D = mi.get_parent()
		var at := body.position / MERGE_CELL
		# What has a material of its own keeps it.
		var own: Material = mi.material_override if (mi.material_override as ShaderMaterial).shader != SHADER else null
		var key := [floori(at.x), floori(at.z), mi.cast_shadow, own]
		if not cells.has(key):
			cells[key] = PackedInt32Array()
		cells[key].append(i)
	var together := ShaderMaterial.new()
	together.shader = SHADER
	together.set_shader_parameter("vertex_colors", true)
	var paints := {}
	for key: Array in cells:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		for i: int in cells[key]:
			var stairs_mesh := i >= _drawn.size()
			var mi := _stairs_drawn[i - _drawn.size()] if stairs_mesh else _drawn[i]
			var body: Node3D = mi.get_parent()
			var shape: Array = _stair_shapes[mi.mesh] if stairs_mesh else _box_shape(_unseen.get(i, 0))
			var turn := Transform3D(body.basis * mi.basis.orthonormalized(), Vector3.ZERO)
			var paint := PackedColorArray()
			var many: int = shape[0].size()
			var plain := stairs_mesh and _plain.has(mi.mesh)
			var kind := [mi.material_override, many, plain]
			if paints.has(kind):
				paint = paints[kind]
			else:
				paint.resize(many)
				paint.fill(Color.WHITE if key[3] != null else (mi.material_override as ShaderMaterial).get_shader_parameter("base_color"))
				if plain:
					for k in many:
						paint[k].a = 0.0
				paints[kind] = paint
			verts.append_array(body.transform * mi.transform * (shape[0] as PackedVector3Array))
			normals.append_array(turn * (shape[1] as PackedVector3Array))
			colors.append_array(paint)
			mi.free()
		if verts.is_empty():
			continue
		var piece := MeshInstance3D.new()
		piece.mesh = _quads(verts, normals, colors)
		piece.material_override = together if key[3] == null else key[3]
		piece.cast_shadow = key[2]
		add_child(piece)


## The corners and normals of a unit box without the faces whose bits are set.
static var _box_shapes := {}

static func _box_shape(without: int) -> Array:
	if _box_shapes.has(without):
		return _box_shapes[without]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for face in 6:
		if without & (1 << face):
			continue
		var n := Vector3.ZERO
		n[face / 2] = 1.0 if face % 2 == 1 else -1.0
		var u := Vector3.ZERO
		u[(face / 2 + 1) % 3] = 1.0
		var v := n.cross(u)
		for corner: Vector3 in [-u - v, u - v, u + v, v - u]:
			verts.append((n + corner) * 0.5)
			normals.append(n)
	_box_shapes[without] = [verts, normals]
	return _box_shapes[without]


## A mesh of four-cornered faces, the corners of each anticlockwise as seen from
## outside.
static func _quads(verts: PackedVector3Array, normals: PackedVector3Array, colors := PackedColorArray()) -> ArrayMesh:
	var indices := PackedInt32Array()
	indices.resize(verts.size() / 4 * 6)
	var at := 0
	for from in range(0, verts.size(), 4):
		indices[at] = from
		indices[at + 1] = from + 2
		indices[at + 2] = from + 1
		indices[at + 3] = from
		indices[at + 4] = from + 3
		indices[at + 5] = from + 2
		at += 6
	var whole := []
	whole.resize(Mesh.ARRAY_MAX)
	whole[Mesh.ARRAY_VERTEX] = verts
	whole[Mesh.ARRAY_NORMAL] = normals
	whole[Mesh.ARRAY_INDEX] = indices
	if not colors.is_empty():
		whole[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole)
	return mesh


## Whether two rectangles in one plane overlap by more than an edge. Each is a
## centre and two half edges.
static func faces_overlap(c0: Vector3, u0: Vector3, v0: Vector3, c1: Vector3, u1: Vector3, v1: Vector3) -> bool:
	var between := c1 - c0
	for edge: Vector3 in [u0, v0, u1, v1]:
		var a := edge.normalized()
		if absf(between.dot(a)) > absf(u0.dot(a)) + absf(v0.dot(a)) + absf(u1.dot(a)) + absf(v1.dot(a)) - 0.002:
			return false
	return true


func _material(color: String) -> ShaderMaterial:
	if _materials.has(color):
		return _materials[color]
	var m := ShaderMaterial.new()
	m.shader = UNLIT_SHADER if unlit.has(color) else SHADER
	var paint: String = team_colors.get(color, color) if swapped else color
	m.set_shader_parameter("base_color", palette.get(paint, Color.MAGENTA))
	_materials[color] = m
	return m


# ------------------------------------------------------------------ navigation

func bake_navigation() -> void:
	for body in _overhead:
		body.collision_layer = 0
	# What stops players has to stop bots before they try.
	for body in _ladder_guards:
		body.collision_layer = MoveProbe.WORLD_MASK
	super()
	for body in _overhead:
		body.collision_layer = MoveProbe.WORLD_MASK
	for body in _ladder_guards:
		body.collision_layer = CLIP_LAYER


## The bake also leaves scraps of navmesh inside hollow boxes and on top of
## things no bot can walk to: containers, cars, sheds. A path asked for a point
## on one of those islands sends a bot nowhere useful, and for some of them the
## engine logs an error. Keep only the mesh that is all one piece with the floor,
## or joined to it by ladders.
func _tidy_navigation(mesh: NavigationMesh) -> void:
	_weld_navigation(mesh)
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
	for l in ladders:
		var below := _nav_poly_at(verts, polys, l.lower_end())
		var above := _nav_poly_at(verts, polys, l.upper_end())
		if below < 0 or above < 0:
			push_warning("%s: a ladder at %s leads nowhere for bots." % [display_name, l.foot])
			continue
		parent[_nav_root(parent, polys[above][0])] = _nav_root(parent, polys[below][0])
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


const NAV_WELD := 0.04

## Here and there, on slopes, the bake sets two corners a centimetre or two apart
## and fills the gap with slivers that lie over each other. The engine cannot join
## those and says so. Draw such corners together and leave the slivers out.
func _weld_navigation(mesh: NavigationMesh) -> void:
	var verts := mesh.get_vertices()
	var polys: Array[PackedInt32Array] = []
	var into := {} # corner -> the one it is drawn to, both as positions
	for p in mesh.get_polygon_count():
		var poly := mesh.get_polygon(p)
		polys.append(poly)
		for j in poly.size():
			var a := _welded(into, verts[poly[j]])
			var b := _welded(into, verts[poly[(j + 1) % poly.size()]])
			if a != b and a.distance_squared_to(b) < NAV_WELD * NAV_WELD:
				into[b] = a
	if into.is_empty():
		return
	for i in verts.size():
		verts[i] = _welded(into, verts[i])
	mesh.clear_polygons()
	mesh.set_vertices(verts)
	for poly in polys:
		var left := PackedInt32Array()
		var seen := {}
		for i in poly:
			if not seen.has(verts[i]):
				seen[verts[i]] = true
				left.append(i)
		if left.size() > 2:
			mesh.add_polygon(left)


func _welded(into: Dictionary, corner: Vector3) -> Vector3:
	while into.has(corner):
		corner = into[corner]
	return corner


## The polygon under or within a metre of `at`, or -1. The baker puts a floor up to
## half a metre too high.
func _nav_poly_at(verts: PackedVector3Array, polys: Array[PackedInt32Array], at: Vector3) -> int:
	var best := -1
	var least := 1.0
	for i in polys.size():
		var poly := polys[i]
		if absf(verts[poly[0]].y - at.y) > 1.0:
			continue
		var inside := true
		var near := INF
		for j in poly.size():
			var a := verts[poly[j]]
			var b := verts[poly[(j + 1) % poly.size()]]
			inside = inside and (b.x - a.x) * (at.z - a.z) - (b.z - a.z) * (at.x - a.x) >= 0.0
			near = minf(near, Geometry3D.get_closest_point_to_segment(at, a, b).distance_to(at))
		if inside:
			near = 0.0
		if near < least:
			least = near
			best = i
	return best


func _nav_root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


## Sun, sky and fog. Override for a different mood.
func build_environment() -> void:
	add_light(DayLight.new())
