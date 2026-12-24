class_name MapBase
extends Node3D
## What the game needs from a map, whatever it is built from:
## static world collision on physics layer 1, team spawn points, points of
## interest for bots, and a navigation mesh baked from the collision.

const KILL_Y := -25.0
## Physics layer 5: stops players and nothing else. For places nobody should
## get to but bullets may, such as the outside of a building with no ground
## round it.
const CLIP_LAYER := 16
const GLASS_THICKNESS := 0.04
## A metre up a ladder takes a bot as long as this many on the ground.
const LADDER_COST := 1.6

var display_name := "Map"
## Per end of the map: Array of [Vector3 position, float yaw]. The first is where
## Orange comes in as the map is described. See spawns_of().
var spawns: Array = [[], []]
## One place per end to look at the map from before coming in, [eye, yaw] like a
## spawn. Without one it is whichever spawn sees furthest.
var lookouts: Array = [[], []]
## Whether the teams have changed ends. Drawn for every round. Set it before the
## map is added to the tree, because an end is painted in its team's colours.
var swapped := false
## True for a map on which they never do.
var fixed_ends := false
## Places bots like to fight over.
var hotspots: Array[Vector3] = []
## Where a round can be about a place to take: the floor in the middle of each
## place a point can be, and of each the hill can be. See GameMode.
var point_spots: Array[Vector3] = []
var hill_spots: Array[Vector3] = []
## Every pane of window glass, whole or broken, in the order it was added.
var panes: Array[GlassPane] = []

## What can be climbed.
var ladders: Array[Ladder] = []

## The part of it one can be in, seen from above: x and z.
var area := Rect2()

## Whether bots walk about here. A client has no use for the navmesh, which takes
## longer than all the rest.
var for_bots := true

## What lights it, if there is anybody to see it.
var light: DayLight

var _glass_visual: MultiMeshInstance3D
var _nav_region: NavigationRegion3D
var _route_query: NavigationPathQueryParameters3D
var _route := NavigationPathQueryResult3D.new()
var _nav_ready := false


## Headless servers skip everything that is only there to be looked at.
static func is_visual() -> bool:
	return DisplayServer.get_name() != "headless"


func add_light(l: DayLight) -> void:
	light = l
	add_child(l)


## The time of day the map was made for.
func own_hour() -> float:
	return light.own_hour if light != null else 12.0


func add_spawn(end: int, pos: Vector3, yaw_deg: float) -> void:
	spawns[end].append([pos, deg_to_rad(yaw_deg)])


## Where a team comes in this round.
func spawns_of(team: int) -> Array:
	return spawns[1 - team if swapped else team]


func lookout_of(team: int) -> Array:
	return lookouts[1 - team if swapped else team]


# ------------------------------------------------------------------ places to take

## A point or a hill is at least this far from every place where either team comes
## in, in metres and leaving height aside ...
const BASE_CLEAR := 100.0
## ... or, where the map is too small for that, this share of the way from a base
## to the middle.
const BASE_SHARE := 0.8
## Points are at least this far apart, in metres and leaving height aside.
const POINTS_APART := 18.0
## Within this share of the way from the middle of the map to a base, a place is
## in the middle.
const MIDDLE := 0.16
## How much closer to one base than to the other the points of a round may be, all
## taken together: a share of that same distance.
const LEAN := 0.22

var _draws: Array[PackedInt32Array] = []


## How far from both teams' spawns a place to take has to be on this map.
func base_clearance() -> float:
	var ends := PackedVector2Array()
	for end in 2:
		var sum := Vector2.ZERO
		for sp: Array in spawns[end]:
			sum += Vector2(sp[0].x, sp[0].z)
		ends.append(sum / spawns[end].size())
	return minf(BASE_CLEAR, ends[0].distance_to(ends[1]) * 0.5 * BASE_SHARE)


## How far it is from a place to the nearest spawn of either team.
func base_distance(pos: Vector3) -> float:
	var nearest := INF
	for end in 2:
		for sp: Array in spawns[end]:
			nearest = minf(nearest, Vector2(pos.x - sp[0].x, pos.z - sp[0].z).length())
	return nearest


## Every choice of three places for points A, B and C that is fair to both ends,
## from Orange's end (as the map is described) to Blue's: one on each side and
## one in the middle, or all in the middle.
func point_draws() -> Array[PackedInt32Array]:
	if not _draws.is_empty() or spawns[0].is_empty() or spawns[1].is_empty():
		return _draws
	var ends := PackedVector3Array()
	for end in 2:
		var sum := Vector3.ZERO
		for sp: Array in spawns[end]:
			sum += sp[0]
		ends.append(sum / spawns[end].size())
	var middle := (ends[0] + ends[1]) * 0.5
	var way := (ends[1] - middle) * Vector3(1.0, 0.0, 1.0)
	var along := func(i: int) -> float: return (point_spots[i] - middle).dot(way) / way.length_squared()
	var order := range(point_spots.size())
	order.sort_custom(func(a: int, b: int) -> bool: return along.call(a) < along.call(b) or along.call(a) == along.call(b) and a < b)
	var part := func(t: float) -> int: return 0 if absf(t) <= MIDDLE else int(signf(t))
	for a in order.size():
		for b in range(a + 1, order.size()):
			for c in range(b + 1, order.size()):
				var picks := PackedInt32Array([order[a], order[b], order[c]])
				var at := [along.call(picks[0]), along.call(picks[1]), along.call(picks[2])]
				if part.call(at[1]) != 0 or part.call(at[0]) != -part.call(at[2]) or absf(at[0] + at[1] + at[2]) > LEAN:
					continue
				if _apart(picks[0], picks[1]) and _apart(picks[1], picks[2]) and _apart(picks[0], picks[2]):
					_draws.append(picks)
	return _draws


func _apart(a: int, b: int) -> bool:
	var d := point_spots[a] - point_spots[b]
	return Vector2(d.x, d.z).length() >= POINTS_APART


# ------------------------------------------------------------------ glass

## Glaze a window. `center` and `size` describe the pane itself, which is upright
## and runs along X or along Z.
func add_pane(center: Vector3, size: Vector3, tint := GlassPane.CLEAR) -> GlassPane:
	if size.x >= size.z:
		return add_pane_at(Transform3D(Basis.IDENTITY, center), size, tint)
	return add_pane_at(Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), center), Vector3(size.z, size.y, size.x), tint)


## The same for one that stands any other way. See GlassPane for `size` and `lean`.
func add_pane_at(place: Transform3D, size: Vector3, tint := GlassPane.CLEAR, lean := Vector2.ZERO) -> GlassPane:
	var pane := GlassPane.make(place, size, tint, lean)
	pane.index = panes.size()
	panes.append(pane)
	add_child(pane)
	return pane


## An invisible wall that only players run into.
func add_clip(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = CLIP_LAYER
	body.collision_mask = 0
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body


## Draw the panes added so far: all of them in one draw call.
func build_glass_visual() -> void:
	if panes.is_empty() or not is_visual():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	mm.mesh = unit
	mm.instance_count = panes.size()
	_glass_visual = MultiMeshInstance3D.new()
	_glass_visual.name = "GlassVisual"
	_glass_visual.multimesh = mm
	_glass_visual.material_override = glass_material()
	_glass_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass_visual)
	for pane in panes:
		_draw_pane(pane)


static func glass_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shared/maps/glass.gdshader")
	return m


func _draw_pane(pane: GlassPane) -> void:
	if _glass_visual == null:
		return
	# A broken pane is drawn with no size at all.
	var scale := Basis.from_scale(pane.size if not pane.broken else Vector3.ZERO)
	var mm := _glass_visual.multimesh
	mm.set_instance_transform(pane.index, Transform3D(pane.basis * scale, pane.position))
	mm.set_instance_color(pane.index, Color(pane.tint.srgb_to_linear(), pane.tint.a))
	mm.set_instance_custom_data(pane.index, Color(pane.lean.x / pane.size.x, pane.lean.y / pane.size.x, 0.0, 0.0))


## Break pane `index`. Returns it, or null if there is no such pane or it was
## broken already.
func break_pane(index: int) -> GlassPane:
	if index < 0 or index >= panes.size() or panes[index].broken:
		return null
	var pane := panes[index]
	pane.set_broken(true)
	_draw_pane(pane)
	return pane


## Put every pane back, for a new round.
func restore_glass() -> void:
	for pane in panes:
		if pane.broken:
			pane.set_broken(false)
			_draw_pane(pane)


func broken_panes() -> PackedInt32Array:
	var out := PackedInt32Array()
	for pane in panes:
		if pane.broken:
			out.append(pane.index)
	return out


# ------------------------------------------------------------------ navigation

## Bake a navmesh from the map's static colliders. Synchronous; call once after
## the geometry exists.
func bake_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = MoveProbe.WORLD_MASK
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 44.0
	nm.region_min_size = 4.0
	nm.region_merge_size = 2.0
	# The default way of cutting the floor into regions can make one that lies
	# over itself where stairs go round and round, and then loses parts of it.
	# This one cannot, and is quicker.
	nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE
	# In cells. Heights are looked up this often along an edge. The foot of a
	# narrow flight should not get one in the middle: where stairs lie over each
	# other that can be the height of the floor above.
	nm.detail_sample_distance = 8.0
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, source, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, source)
	_tidy_navigation(nm)
	_nav_region = NavigationRegion3D.new()
	_nav_region.navigation_mesh = nm
	add_child(_nav_region)
	for l in ladders:
		var link := NavigationLink3D.new()
		link.start_position = l.lower_end()
		link.end_position = l.upper_end()
		link.travel_cost = LADDER_COST
		add_child(link)
	# Build the map on the main thread so paths are available straight away
	# rather than a few frames later.
	var nav_map := get_world_3d().navigation_map
	NavigationServer3D.map_set_use_async_iterations(nav_map, false)
	# Corners closer together than a cell are still two corners: this is 1 cm.
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(nav_map, 0.04)
	NavigationServer3D.region_set_use_async_iterations(_nav_region.get_rid(), false)
	NavigationServer3D.map_force_update(nav_map)
	_nav_ready = nm.get_polygon_count() > 0
	if not _nav_ready:
		push_warning("%s: navmesh bake produced no polygons; bots will not path." % display_name)


## Override to take out what a bake leaves that nobody can use.
func _tidy_navigation(_mesh: NavigationMesh) -> void:
	pass


func nav_polygon_count() -> int:
	return _nav_region.navigation_mesh.get_polygon_count() if _nav_region else 0


func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if not _nav_ready:
		return PackedVector3Array()
	if _route_query == null:
		_route_query = NavigationPathQueryParameters3D.new()
		# Left alone it gives up after 4096 polygons, short of the far corner of
		# a large map.
		_route_query.path_search_max_polygons = 0
		_route_query.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_NONE
	_route_query.map = get_world_3d().navigation_map
	_route_query.start_position = from
	_route_query.target_position = to
	NavigationServer3D.query_path(_route_query, _route)
	return _route.path


func closest_nav_point(p: Vector3) -> Vector3:
	if not _nav_ready:
		return p
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
