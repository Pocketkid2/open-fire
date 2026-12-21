class_name MapBase
extends Node3D
## What the game needs from a map, whatever it is built from:
## static world collision on physics layer 1, team spawn points, points of
## interest for bots, and a navigation mesh baked from the collision.

const KILL_Y := -25.0

var display_name := "Map"
## Per team: Array of [Vector3 position, float yaw].
var spawns: Array = [[], []]
## Places bots like to fight over.
var hotspots: Array[Vector3] = []

var _nav_region: NavigationRegion3D
var _nav_ready := false


## Headless servers skip everything that is only there to be looked at.
static func is_visual() -> bool:
	return DisplayServer.get_name() != "headless"


func add_spawn(team: int, pos: Vector3, yaw_deg: float) -> void:
	spawns[team].append([pos, deg_to_rad(yaw_deg)])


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
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, source, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, source)
	_nav_region = NavigationRegion3D.new()
	_nav_region.navigation_mesh = nm
	add_child(_nav_region)
	# Build the map on the main thread so paths are available straight away
	# rather than a few frames later.
	var nav_map := get_world_3d().navigation_map
	NavigationServer3D.map_set_use_async_iterations(nav_map, false)
	NavigationServer3D.region_set_use_async_iterations(_nav_region.get_rid(), false)
	NavigationServer3D.map_force_update(nav_map)
	_nav_ready = nm.get_polygon_count() > 0
	if not _nav_ready:
		push_warning("%s: navmesh bake produced no polygons; bots will not path." % display_name)


func nav_polygon_count() -> int:
	return _nav_region.navigation_mesh.get_polygon_count() if _nav_region else 0


func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if not _nav_ready:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(get_world_3d().navigation_map, from, to, true)


func closest_nav_point(p: Vector3) -> Vector3:
	if not _nav_ready:
		return p
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
