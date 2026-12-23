class_name BlockoutMap
extends MapBase
## A map assembled from boxes and ramps in code. Good for test maps: quick to
## change, no art needed, and it produces collision, visuals and a navmesh from
## one description. Subclasses override build().

const SHADER := preload("res://shared/maps/blockout.gdshader")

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
}

## When true, every piece added is mirrored through the map centre as well.
var symmetric := false

## Whether to make anything to look at. A test may want to on a machine without
## a screen.
var visual := MapBase.is_visual()
## Whether to put all the blocks together into a few meshes. See _merge_visuals().
var merged := true

## The two ends of every flight of stairs, bottom first.
var flights: Array = []

var _unit_box: BoxMesh
var _materials := {}
var _geometry: Node3D
var _drawn: Array[MeshInstance3D] = [] # every block to be seen
var _stairs_drawn: Array[MeshInstance3D] = []
var _stair_meshes := {}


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
	bake_navigation()
	if visual:
		_part_faces()
		finish_drawing()


## Everything added since the last time is to be drawn as it is now. A map that
## builds more after _ready() calls this again.
func finish_drawing() -> void:
	if merged:
		_merge_visuals()
	_drawn.clear()
	_stairs_drawn.clear()


## Override: describe the map with box(), ramp(), add_spawn() and hotspots.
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


func spawn_pair(pos: Vector3, yaw_deg: float) -> void:
	add_spawn(0, pos, yaw_deg)
	add_spawn(1, Vector3(-pos.x, pos.y, -pos.z), yaw_deg + 180.0)


func hotspot(pos: Vector3) -> void:
	hotspots.append(pos)
	if symmetric and (absf(pos.x) > 0.01 or absf(pos.z) > 0.01):
		hotspots.append(Vector3(-pos.x, pos.y, -pos.z))


func _add_ramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness: float, steps := false) -> void:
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
	return body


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
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
		s.set_normal(normal)
		for p: Vector3 in [a, c, b, a, d, c]:
			s.add_vertex(p)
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
	_stair_meshes[key] = s.commit()
	return _stair_meshes[key]


## Blocks run into each other all over a map, and where two of different colours
## have a face in the very same place it flickers between them. The smaller face
## of the two is drawn this much further in, which puts it out of sight inside
## the other block. Only what is drawn moves. What is solid stays where it was.
const PART := 0.01
const SAME_PLANE := 0.004

func _part_faces() -> void:
	# Every face as [distance along its normal, area, centre, two half edges,
	# colour, block, axis, which end, how far it was moved], by the way it faces.
	var facing := {}
	for mi in _drawn:
		var body: Node3D = mi.get_parent()
		var size := mi.scale
		for axis in 3:
			var u := body.basis[(axis + 1) % 3] * size[(axis + 1) % 3] * 0.5
			var v := body.basis[(axis + 2) % 3] * size[(axis + 2) % 3] * 0.5
			for end in 2:
				var n := body.basis[axis] * (1.0 if end == 1 else -1.0)
				var centre := body.position + n * size[axis] * 0.5
				var key := Vector3i((n * 500.0 + Vector3.ONE * 0.3).round())
				if not facing.has(key):
					facing[key] = []
				facing[key].append([n.dot(centre), u.length() * v.length(), centre, u, v, mi.material_override, mi, axis, end, 0])
	for faces: Array in facing.values():
		faces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var from := 0
		while from < faces.size():
			var to := from + 1
			while to < faces.size() and faces[to][0] - faces[to - 1][0] < SAME_PLANE:
				to += 1
			if to - from > 1:
				_part_plane(faces.slice(from, to))
			from = to


## The same for faces that all lie in one plane: the largest stays, and each
## one after that goes behind whatever larger ones it overlaps.
func _part_plane(faces: Array) -> void:
	faces.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for i in range(1, faces.size()):
		var f: Array = faces[i]
		for j in i:
			var g: Array = faces[j]
			if f[5] != g[5] and g[9] >= f[9] and faces_overlap(f[2], f[3], f[4], g[2], g[3], g[4]):
				f[9] = g[9] + 1
		if f[9] == 0:
			continue
		var mi: MeshInstance3D = f[6]
		var axis: int = f[7]
		mi.scale[axis] = maxf(mi.scale[axis] - PART * f[9], 0.001)
		mi.position[axis] += PART * f[9] * (0.5 if f[8] == 0 else -0.5)


## A thousand boxes drawn one by one is a lot to ask, and the sun's shadows ask
## for them again up to four times over. So what is drawn is put together into a
## few large meshes, one for each square of MERGE_CELL metres, with the colours
## in the vertices. In squares, so that one behind the camera is still skipped
## and a lamp only touches what is near it. Collision is untouched.
const MERGE_CELL := 40.0

func _merge_visuals() -> void:
	var cells := {}
	for mi in _drawn + _stairs_drawn:
		var body: Node3D = mi.get_parent()
		var at := body.position / MERGE_CELL
		# What has a material of its own keeps it.
		var own: Material = mi.material_override if (mi.material_override as ShaderMaterial).shader != SHADER else null
		var key := [floori(at.x), floori(at.z), mi.cast_shadow, own]
		if not cells.has(key):
			cells[key] = []
		cells[key].append(mi)
	var together := ShaderMaterial.new()
	together.shader = SHADER
	together.set_shader_parameter("vertex_colors", true)
	for key: Array in cells:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for mi: MeshInstance3D in cells[key]:
			var xf := (mi.get_parent() as Node3D).transform * mi.transform
			var turn := xf.basis.inverse().transposed()
			var color: Color = Color.WHITE if key[3] != null else (mi.material_override as ShaderMaterial).get_shader_parameter("base_color")
			var from := verts.size()
			var arrays := mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in v.size():
				verts.append(xf * v[i])
				normals.append((turn * n[i]).normalized())
				colors.append(color)
			if arrays[Mesh.ARRAY_INDEX] == null:
				for i in v.size():
					indices.append(from + i)
			else:
				for i: int in arrays[Mesh.ARRAY_INDEX]:
					indices.append(from + i)
			mi.free()
		var whole := []
		whole.resize(Mesh.ARRAY_MAX)
		whole[Mesh.ARRAY_VERTEX] = verts
		whole[Mesh.ARRAY_NORMAL] = normals
		whole[Mesh.ARRAY_COLOR] = colors
		whole[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole)
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = together if key[3] == null else key[3]
		piece.cast_shadow = key[2]
		add_child(piece)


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
	m.shader = SHADER
	m.set_shader_parameter("base_color", palette.get(color, Color.MAGENTA))
	_materials[color] = m
	return m


## Sun, sky and fog. Override for a different mood.
func build_environment() -> void:
	add_light(DayLight.new())
