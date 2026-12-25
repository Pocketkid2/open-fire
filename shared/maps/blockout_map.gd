class_name BlockoutMap
extends MapBase
## A map assembled from boxes and ramps in code. Good for test maps: quick to
## change, no art needed, and it produces collision, visuals and a navmesh from
## one description. Subclasses override build().

const SHADER := preload("res://shared/maps/blockout.gdshader")
const UNLIT_SHADER := preload("res://shared/maps/unlit.gdshader")

## Everything a map is painted with, by name: [colour, what it is made of]. The two
## go together, so that somebody who sees a thing knows what a bullet does to it.
## Concrete is grey, from mid-grey to nearly white. Metal is black, dark grey or a
## strong colour. Wood is brown. What one walks on out of doors (GROUND) and what
## grows there (PLANT) look like themselves. Glass is not painted: see window().
## tests/run_tests.gd holds every map to that.
const PAINTS := {
	"pale": [Color(0.68, 0.67, 0.65), Surface.CONCRETE],
	"concrete": [Color(0.47, 0.465, 0.45), Surface.CONCRETE],
	"cement": [Color(0.36, 0.36, 0.355), Surface.CONCRETE],
	"wall": [Color(0.27, 0.27, 0.27), Surface.CONCRETE],
	"slate": [Color(0.17, 0.172, 0.18), Surface.CONCRETE],
	"black": [Color(0.012, 0.012, 0.014), Surface.METAL],
	"dark": [Color(0.03, 0.032, 0.037), Surface.METAL],
	"steel": [Color(0.06, 0.065, 0.075), Surface.METAL],
	"red": [Color(0.5, 0.03, 0.025), Surface.METAL],
	"yellow": [Color(0.72, 0.42, 0.015), Surface.METAL],
	"green": [Color(0.03, 0.2, 0.07), Surface.METAL],
	"olive": [Color(0.1, 0.15, 0.03), Surface.METAL],
	"teal": [Color(0.01, 0.24, 0.27), Surface.METAL],
	"navy": [Color(0.015, 0.045, 0.2), Surface.METAL],
	"sky": [Color(0.05, 0.27, 0.6), Surface.METAL],
	"orange": [Color(0.75, 0.2, 0.02), Surface.METAL],
	"blue": [Color(0.03, 0.17, 0.62), Surface.METAL],
	"wood": [Color(0.4, 0.22, 0.09), Surface.WOOD],
	"plank": [Color(0.5, 0.31, 0.15), Surface.WOOD],
	"timber": [Color(0.17, 0.085, 0.035), Surface.WOOD],
	"bark": [Color(0.12, 0.07, 0.035), Surface.WOOD],
	"ground": [Color(0.24, 0.235, 0.225), Surface.GROUND],
	"asphalt": [Color(0.085, 0.087, 0.092), Surface.GROUND],
	"paving": [Color(0.38, 0.36, 0.33), Surface.GROUND],
	"tiles": [Color(0.55, 0.53, 0.48), Surface.GROUND],
	"grass": [Color(0.13, 0.24, 0.05), Surface.GROUND],
	"meadow": [Color(0.2, 0.28, 0.06), Surface.GROUND],
	"dirt": [Color(0.24, 0.16, 0.09), Surface.GROUND],
	"gravel": [Color(0.33, 0.31, 0.28), Surface.GROUND],
	"rock": [Color(0.3, 0.27, 0.24), Surface.GROUND],
	"sand": [Color(0.5, 0.36, 0.205), Surface.GROUND],
	"dune": [Color(0.56, 0.41, 0.24), Surface.GROUND],
	"snow": [Color(0.8, 0.84, 0.88), Surface.GROUND],
	"carpet": [Color(0.3, 0.03, 0.035), Surface.CARPET],
	"rug": [Color(0.05, 0.09, 0.2), Surface.CARPET],
	"water": [Color(0.05, 0.16, 0.2), Surface.GROUND],
	"leaf": [Color(0.07, 0.19, 0.03), Surface.PLANT],
	"hedge": [Color(0.04, 0.14, 0.03), Surface.PLANT],
	"cactus": [Color(0.1, 0.24, 0.09), Surface.PLANT],
	"hay": [Color(0.6, 0.42, 0.12), Surface.PLANT],
	"sack": [Color(0.42, 0.32, 0.19), Surface.GROUND],
	"line": [Color(0.75, 0.74, 0.7), Surface.GROUND],
	"line_yellow": [Color(0.75, 0.5, 0.06), Surface.GROUND],
	"lamp": [Color(1.0, 0.95, 0.82), Surface.METAL],
	"skylight": [Color(0.78, 0.86, 0.94), Surface.METAL],
}
## The colours in use, name -> colour, and what each is made of, name -> material.
## What is in neither is drawn pink.
var palette := {}
var made_of := {}

## Names from the palette drawn at full brightness whatever the light: lamps, or
## the sky seen through a roof.
var unlit: Array[String] = ["lamp", "skylight"]

## While this is more than 0 the pieces added are hollow, with a skin so many
## metres thick, as far as a bullet is concerned. See Surface.
var skin := 0.0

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
## What each of them is painted with.
var flight_colors := {}
## The same for every slope wide enough to walk on, stairs or not, and its width.
var slopes: Array = []
## And every rail beside one: [bottom, top], where the slope is below its middle.
var railings: Array = []

var _dress := {} # [material, skin] -> what Surface.dress() takes
var _unit_box: BoxMesh
var _materials := {}
var _geometry: Node3D
var _overhead: Array[StaticBody3D] = []
var _guards: Array[StaticBody3D] = [] # what stops players, and has to stop bots too
var _drawn: Array[MeshInstance3D] = [] # every block to be seen
var _stairs_drawn: Array[MeshInstance3D] = [] # and ladders
var _stair_meshes := {}
var _stair_shapes := {} # mesh -> [corners, normals], four corners to a face
var _plain := {} # mesh -> true, for those without the lines of the metre grid


func _init() -> void:
	for paints: Dictionary in [PAINTS, VehicleKit.PAINTS]:
		for paint_name: String in paints:
			paint(paint_name, paints[paint_name][0], paints[paint_name][1])


## A colour of this map's own, and what it is made of. `color` is in linear light,
## as all of them are: it looks paler on the screen.
func paint(paint_name: String, color: Color, material: int) -> void:
	palette[paint_name] = color
	made_of[paint_name] = material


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


## What the windows added from now on are tinted with. See GlassPane.
var tint := GlassPane.CLEAR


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
			add_pane(center + Vector3(off, 0.0, 0.0), Vector3(each, size.y, GLASS_THICKNESS), tint).in_wall = true
		else:
			add_pane(center + Vector3(0.0, 0.0, off), Vector3(GLASS_THICKNESS, size.y, each), tint).in_wall = true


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
	flight_colors[color] = true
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
		_guards.append(add_clip(foot + Vector3(0.0, high * 0.5, 0.0), size))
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
	Surface.dress(body, _dressed(color))
	if visual and drawn:
		body.add_child(_draw_box(size, color))
	_geometry.add_child(body)
	if overhead:
		_overhead.append(body)
	return body


func _draw_box(size: Vector3, color: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit_box
	mi.scale = size
	mi.material_override = _material(color)
	_drawn.append(mi)
	return mi


func _dressed(color: String) -> PackedFloat32Array:
	var key := [made_of.get(color, Surface.CONCRETE), skin]
	if not _dress.has(key):
		_dress[key] = PackedFloat32Array(key)
	return _dress[key]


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
	Surface.dress(body, made.made_of)
	body.set_meta(Surface.META_PLANES, made.planes)
	for pane: Array in made.panes:
		add_pane_at(body.transform * (pane[0] as Transform3D), pane[1], made.tint if tint == GlassPane.CLEAR else tint, pane[2])
	# Nobody climbs in through a broken window, so that a cabin need not be fit to
	# walk about in.
	if not made.cabins.is_empty():
		var shut := StaticBody3D.new()
		shut.collision_layer = CLIP_LAYER
		shut.collision_mask = 0
		shut.transform = body.transform
		for shape in made.cabins:
			var cs := CollisionShape3D.new()
			cs.shape = shape
			shut.add_child(cs)
		add_child(shut)
		_guards.append(shut)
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


# ------------------------------------------------------------------ landscapes

## The ground, on maps that have any that is not flat.
var land: Terrain

## Lay the ground from `x0` to `x1` and `z0` to `z1`. See Terrain for `step`,
## `height`, `pits` and `holes`. `paint_by` is given (place, unit vector up from the
## ground) and says which colour of the palette goes there. It has to be out of
## doors stuff: GROUND.
func terrain(x0: float, x1: float, z0: float, z1: float, step: float, height: Callable, paint_by: Callable, pits: Array = [], holes: Array = []) -> void:
	land = Terrain.new(x0, x1, z0, z1, step, height, pits, holes)
	var together: ShaderMaterial = null
	for corners: PackedVector3Array in land.triangles(MERGE_CELL).values():
		var body := StaticBody3D.new()
		body.collision_layer = MoveProbe.WORLD_MASK
		body.collision_mask = 0
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(corners)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		Surface.dress(body, PackedFloat32Array([Surface.GROUND, 0.0]))
		if visual:
			if together == null:
				together = _merged_material()
			var mi := MeshInstance3D.new()
			mi.mesh = Terrain.mesh(corners, func(at: Vector3, up: Vector3) -> Color: return palette.get(paint_by.call(at, up), Color.MAGENTA))
			mi.material_override = together
			body.add_child(mi)
		_geometry.add_child(body)


## How high the ground is there.
func ground(x: float, z: float) -> float:
	return land.height(x, z) if land != null else 0.0


## Paint on a floor or on the ground: the lines on a road, a number, a zebra
## crossing. `at` is its middle, on the floor. There is nothing to it but colour.
func marking(at: Vector3, long_x: float, long_z: float, color: String, yaw_deg := 0.0) -> void:
	_add_marking(at, long_x, long_z, color, yaw_deg)
	if symmetric:
		_add_marking(Vector3(-at.x, at.y, -at.z), long_x, long_z, color, yaw_deg)


const MARK_LIFT := 0.02
static var _mark_mesh: ArrayMesh

func _add_marking(at: Vector3, long_x: float, long_z: float, color: String, yaw_deg: float) -> void:
	if not visual:
		return
	var verts := PackedVector3Array([Vector3(-0.5, 0, -0.5), Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5), Vector3(0.5, 0, -0.5)])
	var normals := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	if _mark_mesh == null:
		_mark_mesh = _quads(verts, normals)
	_stair_shapes[_mark_mesh] = [verts, normals]
	_plain[_mark_mesh] = true
	var stand := Node3D.new()
	stand.position = at + Vector3(0.0, MARK_LIFT, 0.0)
	stand.rotation.y = deg_to_rad(yaw_deg)
	var mi := MeshInstance3D.new()
	mi.mesh = _mark_mesh
	mi.scale = Vector3(long_x, 1.0, long_z)
	mi.material_override = _material(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.add_child(mi)
	_geometry.add_child(stand)
	_stairs_drawn.append(mi)


# ------------------------------------------------------------------ round things

## A block standing any way at all.
func block(place: Transform3D, size: Vector3, color: String) -> void:
	_add_block(place, size, color)
	if symmetric:
		_add_block(Transform3D(Basis(Vector3.UP, PI) * place.basis, Vector3(-place.origin.x, place.origin.y, -place.origin.z)), size, color)


## The same, but only to be seen: nothing runs into it and no bullet notices. For
## what is no thicker than paint, or too small to matter.
func detail(place: Transform3D, size: Vector3, color: String) -> void:
	_add_detail(place, size, color)
	if symmetric:
		_add_detail(Transform3D(Basis(Vector3.UP, PI) * place.basis, Vector3(-place.origin.x, place.origin.y, -place.origin.z)), size, color)


func _add_detail(place: Transform3D, size: Vector3, color: String) -> void:
	if not visual:
		return
	if merged:
		# Without a body: there are thousands, and the physics engine only takes so many.
		var stand := Node3D.new()
		stand.transform = place
		stand.add_child(_draw_box(size, color))
		_geometry.add_child(stand)
	else:
		_add_block(place, size, color).collision_layer = 0
	# The shadow of a wire is only a row of dots.
	if size[size.min_axis_index()] + size[3 - size.min_axis_index() - size.max_axis_index()] < 0.08:
		_drawn[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A flat shape given by its corners (x, y), going round and bulging outwards, made
## `long` metres thick along Z, half of it either way: a gable, a wedge, a hull.
func extrude(place: Transform3D, outline: Array, long: float, color: String) -> void:
	_add_shaped(place, [place.basis, outline, long], color)
	if symmetric:
		var turned := Transform3D(Basis(Vector3.UP, PI) * place.basis, Vector3(-place.origin.x, place.origin.y, -place.origin.z))
		_add_shaped(turned, [turned.basis, outline, long], color)


## Something turned on a lathe, with `sides` flat sides, an even number: a post, a
## drum, a tank, a cone, and pushed out of shape a boulder. `outline` goes from the
## bottom up as (distance from the middle, height), has to bulge outwards and never
## quite reaches the middle. `place` may lay it down, stretch it or lean it over.
func lathe(place: Transform3D, outline: Array, sides: int, color: String) -> void:
	_add_lathe(place, outline, sides, color)
	if symmetric:
		_add_lathe(Transform3D(Basis(Vector3.UP, PI) * place.basis, Vector3(-place.origin.x, place.origin.y, -place.origin.z)), outline, sides, color)


static var _shaped := {} # what was asked for -> [shape, planes, corners, normals, mesh]

func _add_lathe(place: Transform3D, outline: Array, sides: int, color: String) -> void:
	_add_shaped(place, [place.basis, outline, sides], color)


## `how` is [basis, outline, how many sides on a lathe or how many metres long].
func _add_shaped(place: Transform3D, how: Array, color: String) -> void:
	if not _shaped.has(how):
		_shaped[how] = _shape_of(_rings(how[1], how[2]) if how[2] is int else _ends(how[1], how[2]), how[0])
	var made: Array = _shaped[how]
	var body := StaticBody3D.new()
	body.collision_layer = MoveProbe.WORLD_MASK
	body.collision_mask = 0
	body.position = place.origin
	var cs := CollisionShape3D.new()
	cs.shape = made[0]
	body.add_child(cs)
	Surface.dress(body, _dressed(color))
	body.set_meta(Surface.META_PLANES, [made[1]])
	if visual:
		if made[4] == null:
			made[4] = _quads(made[2], made[3])
		var mi := MeshInstance3D.new()
		mi.mesh = made[4]
		mi.material_override = _material(color)
		_stair_shapes[mi.mesh] = [made[2], made[3]]
		body.add_child(mi)
		_stairs_drawn.append(mi)
	_geometry.add_child(body)
	if overhead:
		_overhead.append(body)


static func _rings(outline: Array, sides: int) -> Array[PackedVector3Array]:
	var rings: Array[PackedVector3Array] = []
	for p: Vector2 in outline:
		var ring := PackedVector3Array()
		for side in sides:
			var way := Vector2.from_angle(TAU * (side + 0.5) / sides) * p.x / cos(PI / sides)
			ring.append(Vector3(way.x, p.y, way.y))
		rings.append(ring)
	return rings


static func _ends(outline: Array, long: float) -> Array[PackedVector3Array]:
	var corners := outline.duplicate()
	# Faces have four corners, so there have to be an even number.
	if corners.size() % 2 == 1:
		corners.insert(2, (corners[1] + corners[2]) * 0.5)
	var ends: Array[PackedVector3Array] = [[], []]
	for p: Vector2 in corners:
		ends[0].append(Vector3(p.x, p.y, -long * 0.5))
		ends[1].append(Vector3(p.x, p.y, long * 0.5))
	return ends


## A convex solid from rings of corners, one after another, each closed.
static func _shape_of(rings: Array[PackedVector3Array], basis: Basis) -> Array:
	var points := PackedVector3Array()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cuts: Array[Plane] = []
	var middle := Vector3.ZERO
	for ring in rings:
		for p in ring:
			points.append(basis * p)
			middle += basis * p
	middle /= points.size()
	var sides := rings[0].size()
	var face := func(a: int, b: int, c: int, d: int) -> void:
		var corners := PackedVector3Array([points[a], points[b], points[c], points[d]])
		var n := (corners[2] - corners[0]).cross(corners[3] - corners[1]).normalized()
		if n.dot((corners[0] + corners[2]) * 0.5 - middle) < 0.0:
			corners = PackedVector3Array([points[a], points[d], points[c], points[b]])
			n = -n
		verts.append_array(corners)
		normals.append_array([n, n, n, n])
		cuts.append(Plane(n, corners[0]))
	for r in range(1, rings.size()):
		for i in sides:
			var j := (i + 1) % sides
			face.call((r - 1) * sides + i, (r - 1) * sides + j, r * sides + j, r * sides + i)
	for from: int in [0, points.size() - sides]:
		for i in range(1, sides - 1, 2):
			face.call(from, from + i, from + i + 1, from + i + 2)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return [shape, Surface.distinct(cuts), verts, normals, null]


# ------------------------------------------------------------------ wire fences

## Wire netting from `a` to `b`, `high` metres. It stops people. Bullets, grenades
## and looks go through it, so there is no saying what it is made of.
func netting(a: Vector3, b: Vector3, high: float) -> void:
	_add_netting(a, b, high)
	if symmetric:
		_add_netting(Vector3(-a.x, a.y, -a.z), Vector3(-b.x, b.y, -b.z), high)


static var _wire: ShaderMaterial

func _add_netting(a: Vector3, b: Vector3, high: float) -> void:
	var way := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var long := way.length()
	var low := minf(a.y, b.y)
	var shut := add_clip(Vector3((a.x + b.x) * 0.5, (low + maxf(a.y, b.y) + high) * 0.5, (a.z + b.z) * 0.5), Vector3(0.1, maxf(a.y, b.y) - low + high, long))
	shut.basis = Basis.looking_at(way)
	_guards.append(shut)
	if not visual:
		return
	if _wire == null:
		_wire = ShaderMaterial.new()
		_wire.shader = preload("res://shared/maps/netting.gdshader")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, a + Vector3.UP * high, b + Vector3.UP * high, b])
	var n := Vector3.UP.cross(way).normalized()
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n, n])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(0, high), Vector2(long, high), Vector2(long, 0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	(mi.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.material_override = _wire
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"two_sided", true)
	add_child(mi)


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
		var size := _drawn[face / 6].scale
		var axis := face / 2 % 3
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		sides.append_array([body.position + body.basis[axis] * size[axis] * (0.5 if face % 2 == 1 else -0.5),
				body.basis[u] * size[u] * 0.5, body.basis[v] * size[v] * 0.5])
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
	var together := _merged_material()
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
				var one := Color.WHITE
				if key[3] == null:
					var look := mi.material_override as ShaderMaterial
					one = look.get_shader_parameter("base_color")
					one.a = 0.0 if plain else int(look.get_shader_parameter("pattern")) / PATTERNS
				paint.fill(one)
				paints[kind] = paint
			verts.append_array(body.transform * mi.transform * (shape[0] as PackedVector3Array))
			normals.append_array(turn * (shape[1] as PackedVector3Array))
			colors.append_array(paint)
			mi.free()
			if not body is CollisionObject3D and body.get_child_count() == 0:
				body.free()
		if verts.is_empty():
			continue
		var piece := MeshInstance3D.new()
		piece.mesh = _quads(verts, normals, colors)
		piece.material_override = together if key[3] == null else key[3]
		piece.cast_shadow = key[2]
		add_child(piece)


static func _merged_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("vertex_colors", true)
	return m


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


## The lines drawn on each material (see blockout.gdshader). They go into the mesh
## as the last number of a colour, in so many parts of 1.
const PATTERN := {Surface.CONCRETE: 1, Surface.METAL: 2, Surface.WOOD: 3}
const PATTERNS := 4.0

func _material(color: String) -> ShaderMaterial:
	if _materials.has(color):
		return _materials[color]
	var m := ShaderMaterial.new()
	m.shader = UNLIT_SHADER if unlit.has(color) else SHADER
	var shown: String = team_colors.get(color, color) if swapped else color
	m.set_shader_parameter("base_color", palette.get(shown, Color.MAGENTA))
	m.set_shader_parameter("pattern", PATTERN.get(made_of.get(shown, Surface.CONCRETE), 0))
	_materials[color] = m
	return m


# ------------------------------------------------------------------ navigation

func bake_navigation() -> void:
	for body in _overhead:
		body.collision_layer = 0
	# What stops players has to stop bots before they try.
	for body in _guards:
		body.collision_layer = MoveProbe.WORLD_MASK
	super()
	for body in _overhead:
		body.collision_layer = MoveProbe.WORLD_MASK
	for body in _guards:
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
