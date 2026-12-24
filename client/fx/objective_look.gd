class_name ObjectiveLook
extends Node3D
## Draws one Objective: a lit flare in the middle and a fence of light round the
## edge, both in the colour of whoever has it.

const FENCE := 1.1 ## metres high
const HILL_FENCE := 1.35
const STEP := 0.7 ## metres of fence between two looks at the ground
const CLIMB := 0.72 ## metres up in one STEP: more is not ground but something on it
const PUFFS := 34
const PLUME := 5.0 ## metres the smoke rises, where there is no ceiling
const NOBODYS := Color(0.93, 0.93, 0.86)

static var _puff: SphereMesh

var client: GameClient
var objective: Objective

var _shown := NOBODYS
var _fence: ShaderMaterial
var _smoke: ShaderMaterial
var _glare: ShaderMaterial
var _glow: ShaderMaterial
var _tip: StandardMaterial3D
var _wait := 3 ## ticks until a new map is solid


func _init(p_client: GameClient, p_objective: Objective) -> void:
	client = p_client
	objective = p_objective


## The colour of a team's things, or of nobody's.
static func paint(team: int) -> Color:
	return NOBODYS if team == Objective.NOBODY else NetConfig.TEAM_COLORS[team]


func _ready() -> void:
	position = objective.pos
	_build_flare()


func _physics_process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0:
		return
	set_physics_process(false)
	# On what there is to see: a road or a lawn lies a little over the ground.
	var under := client.probe.ray(objective.pos + Vector3.UP * 0.3, objective.pos + Vector3.DOWN * 0.3)
	if not under.is_empty():
		for part: Node3D in get_children():
			part.position.y += under.position.y - objective.pos.y
	_build_fence()
	var up := client.probe.ray(objective.pos + Vector3.UP, objective.pos + Vector3.UP * (PLUME + 1.0))
	if not up.is_empty():
		_smoke.set_shader_parameter("tall", maxf(up.position.y - objective.pos.y - 0.9, 0.5))


## How high the ground is at `out` from the middle, over the floor there, or INF
## where the fence has nothing to stand on: past the edge of a deck, or so far
## down that nobody there would be in it. It goes up and down with steps and
## slopes, from `last` on, and behind a crate, not over it.
func _ground(out: Vector3, last: float) -> float:
	var from := objective.pos + out + Vector3.UP * 1.6
	for i in 3:
		var hit := client.probe.ray(from, objective.pos + out + Vector3.DOWN * Objective.BELOW)
		if hit.is_empty():
			return INF
		var up: float = hit.position.y - objective.pos.y
		if up < CLIMB or up - last < CLIMB:
			return up
		from = hit.position + Vector3.DOWN * 0.05
	return INF


func _build_fence() -> void:
	var tall := HILL_FENCE if objective.hill else FENCE
	var n := ceili(TAU * objective.radius / STEP)
	var feet: Array[Vector3] = []
	var last := 0.0
	for i in n + 1:
		var out := Vector3(cos(TAU * i / n), 0.0, sin(TAU * i / n)) * objective.radius
		out.y = _ground(out, last)
		last = out.y if out.y < INF else 0.0
		feet.append(out)
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var along := TAU * objective.radius / n
	for i in n:
		var a := feet[i]
		var b := feet[i + 1]
		if a.y == INF or b.y == INF:
			continue
		for corner: Array in [[a, 0, 0.0], [b, 1, 0.0], [b, 1, tall], [a, 0, 0.0], [b, 1, tall], [a, 0, tall]]:
			at.append(corner[0] + Vector3.UP * corner[2])
			uv.append(Vector2((i + corner[1]) * along, corner[2]))
	if at.is_empty():
		return
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = at
	parts[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_fence = _material("res://client/fx/fence.gdshader")
	_fence.set_shader_parameter("tall", tall)
	_add(mesh, _fence)
	_color()


func _build_flare() -> void:
	var own := hash(objective.letter) % 100 * 0.1
	# The stick, stuck in the ground at a slant.
	var tilt := Basis(Vector3.RIGHT, 0.22)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.022
	stick.bottom_radius = 0.022
	stick.height = 0.34
	stick.radial_segments = 8
	stick.rings = 0
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.62, 0.16, 0.12)
	body.roughness = 0.8
	_add(stick, body).transform = Transform3D(tilt, tilt * Vector3(0.0, 0.17, 0.0))
	var tip := SphereMesh.new()
	tip.radius = 0.035
	tip.height = 0.09
	tip.radial_segments = 8
	tip.rings = 4
	_tip = StandardMaterial3D.new()
	_tip.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add(tip, _tip).position = tilt * Vector3(0.0, 0.37, 0.0)

	var sheet := QuadMesh.new()
	_glare = _material("res://client/fx/flare_light.gdshader")
	_glare.set_shader_parameter("own", own)
	var glare := _add(sheet, _glare)
	glare.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.5), tilt * Vector3(0.0, 0.38, 0.0))

	var ground := PlaneMesh.new()
	ground.size = Vector2.ONE * (7.0 if objective.hill else 5.0)
	_glow = _material("res://client/fx/ground_glow.gdshader")
	_glow.set_shader_parameter("full", 0.75)
	_add(ground, _glow).position.y = 0.03

	if _puff == null:
		_puff = SphereMesh.new()
		_puff.radius = 1.0
		_puff.height = 2.0
		_puff.radial_segments = 10
		_puff.rings = 5
	var puffs := MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.mesh = _puff
	puffs.instance_count = PUFFS
	for i in PUFFS:
		puffs.set_instance_transform(i, Transform3D.IDENTITY)
	# The shader moves them, so where they are is not to be told from the mesh.
	puffs.custom_aabb = AABB(Vector3(-2.0, 0.0, -2.0), Vector3(4.0, PLUME + 1.5, 4.0))
	_smoke = _material("res://client/fx/flare_smoke.gdshader")
	_smoke.set_shader_parameter("many", float(PUFFS))
	_smoke.set_shader_parameter("tall", PLUME)
	_smoke.set_shader_parameter("own", own)
	var plume := MultiMeshInstance3D.new()
	plume.multimesh = puffs
	plume.material_override = _smoke
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plume)
	_color()


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _material(shader: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	return mat


func _process(delta: float) -> void:
	_shown = _shown.lerp(wanted(objective, Time.get_ticks_msec() / 1000.0), 1.0 - exp(-delta * 9.0))
	_color()


## Its owner's colour, going back and forth with that of whoever is taking it,
## and with white while both are in it.
static func wanted(o: Objective, now: float) -> Color:
	var own := paint(o.owner)
	if o.contested():
		return own.lerp(Color.WHITE, 0.5 + 0.5 * sin(now * 9.0))
	if o.alone() != Objective.NOBODY and o.alone() != o.owner:
		return own.lerp(paint(o.alone()), 0.5 + 0.5 * sin(now * 6.0))
	return own


func _color() -> void:
	var c := Vector3(_shown.r, _shown.g, _shown.b)
	for mat: ShaderMaterial in [_fence, _smoke, _glare, _glow]:
		if mat != null:
			mat.set_shader_parameter("tint", c)
	if _tip != null:
		_tip.albedo_color = _shown.lerp(Color.WHITE, 0.7)
	if _smoke != null:
		_smoke.set_shader_parameter("glow", ZoneLook.daylight(client.map))
