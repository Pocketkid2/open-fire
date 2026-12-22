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

var _visual := true
var _unit_box: BoxMesh
var _materials := {}
var _geometry: Node3D


func _ready() -> void:
	_visual = MapBase.is_visual()
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)
	if _visual:
		_unit_box = BoxMesh.new()
		_unit_box.size = Vector3.ONE
	build()
	build_glass_visual()
	if _visual:
		build_environment()
	bake_navigation()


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


func spawn_pair(pos: Vector3, yaw_deg: float) -> void:
	add_spawn(0, pos, yaw_deg)
	add_spawn(1, Vector3(-pos.x, pos.y, -pos.z), yaw_deg + 180.0)


func hotspot(pos: Vector3) -> void:
	hotspots.append(pos)
	if symmetric and (absf(pos.x) > 0.01 or absf(pos.z) > 0.01):
		hotspots.append(Vector3(-pos.x, pos.y, -pos.z))


func _add_ramp(bottom: Vector3, top: Vector3, width: float, color: String, thickness: float) -> void:
	var along := top - bottom
	var length := along.length()
	var z := along / length
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	var center := (bottom + top) * 0.5 - y * thickness * 0.5
	_add_block(Transform3D(Basis(x, y, z), center), Vector3(width, thickness, length), color)


func _add_block(xform: Transform3D, size: Vector3, color: String) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = MoveProbe.WORLD_MASK
	body.collision_mask = 0
	body.transform = xform
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	if _visual:
		var mi := MeshInstance3D.new()
		mi.mesh = _unit_box
		mi.scale = size
		mi.material_override = _material(color)
		body.add_child(mi)
	_geometry.add_child(body)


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
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.42, 0.68)
	sky_mat.sky_horizon_color = Color(0.93, 0.74, 0.58)
	sky_mat.ground_bottom_color = Color(0.3, 0.27, 0.25)
	sky_mat.ground_horizon_color = Color(0.93, 0.74, 0.58)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.76, 0.64)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -52.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.6
	sun.shadow_blur = 1.0
	add_child(sun)
