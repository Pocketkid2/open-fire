class_name ZoneLook
extends Node3D
## Draws one Zone: the smoke or the fire a grenade has left, patch for patch as
## the server reckons with it.

const TONGUES := 5.5 ## flames to a patch a metre in radius; a larger one has more

static var _puff: SphereMesh
static var _tongue: CylinderMesh

var client: GameClient
var zone: Zone

var _mats: Array[ShaderMaterial] = []


func _init(p_client: GameClient, p_zone: Zone) -> void:
	client = p_client
	zone = p_zone


## How light it is outdoors, for smoke, which is drawn without any lights.
static func daylight(map: MapBase) -> Color:
	return map.light.glow() if map != null and map.light != null else Color(0.8, 0.8, 0.8)


func _ready() -> void:
	if zone.smoke:
		_build_smoke()
	else:
		_build_fire()
	_show()


func _build_smoke() -> void:
	if _puff == null:
		_puff = SphereMesh.new()
		_puff.radius = 1.0
		_puff.height = 2.0
		_puff.radial_segments = 14
		_puff.rings = 7
	var at: Array[Transform3D] = []
	for i in zone.spots.size():
		at.append(Transform3D(Basis.from_scale(Vector3.ONE * zone.sizes[i]), zone.spots[i]))
	_many(_puff, "res://client/fx/smoke.gdshader", at)
	_mats[0].set_shader_parameter("glow", daylight(client.map))


func _build_fire() -> void:
	if _tongue == null:
		_tongue = CylinderMesh.new()
		_tongue.top_radius = 0.0
		_tongue.bottom_radius = 0.5
		_tongue.height = 1.0
		_tongue.radial_segments = 6
		_tongue.rings = 2
		_tongue.cap_bottom = false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone.pos)
	var at: Array[Transform3D] = []
	for i in zone.spots.size():
		for k in roundi(TONGUES * zone.sizes[i] * zone.sizes[i]):
			var out := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * zone.sizes[i] * 0.62
			var wide := rng.randf_range(0.34, 0.62)
			at.append(Transform3D(Basis.from_scale(Vector3(wide, rng.randf_range(0.6, 1.35), wide)), zone.spots[i] + out))
	_many(_tongue, "res://client/fx/flames.gdshader", at)
	if zone.spots.is_empty():
		return
	var glow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * WeaponDB.get_def(zone.weapon).range_far * 3.4
	glow.mesh = plane
	glow.material_override = _material("res://client/fx/ground_glow.gdshader")
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	glow.position = zone.spots[0] + Vector3(0.0, 0.03, 0.0)
	if client.probe != null and client.probe.zones.has(zone):
		client.sfx.loop_on(glow, "fire", -3.0)


func _many(mesh: Mesh, shader: String, at: Array[Transform3D]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = at.size()
	for i in at.size():
		many.set_instance_transform(i, at[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _material(shader)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _material(shader: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	_mats.append(mat)
	return mat


func _process(_delta: float) -> void:
	if zone.over() or not client.probe.zones.has(zone):
		queue_free()
		return
	_show()


func _show() -> void:
	var ahead := Engine.get_physics_interpolation_fraction()
	var full := zone.fullness(ahead)
	if zone.smoke:
		var spread := zone.spread(ahead)
		transform = Transform3D(Basis.from_scale(Vector3.ONE * spread), zone.source(ahead) * (1.0 - spread))
		full /= spread
	for mat in _mats:
		mat.set_shader_parameter("full", full)
