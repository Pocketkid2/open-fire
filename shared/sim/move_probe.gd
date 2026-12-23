class_name MoveProbe
extends Node3D
## Collision queries for player movement.
##
## Players have no physics bodies of their own. Movement is a pure function of
## (state, input), and this node answers "how far can a player-shaped hull move
## from here?" using three shared hulls: standing, crouched and lying. That keeps
## the simulation stateless, which is what makes client-side rewind and replay
## cheap and exact.

## Hulls to cast().
const STAND := 0
const CROUCH := 1
const PRONE := 2

const WORLD_MASK := 1
const PROBE_LAYER := 2
const MARGIN := 0.001
## Solids closer together than this are one to a bullet going through them.
const JOINT := 0.01

## Result of the last cast().
var hit := false
var travel := Vector3.ZERO
var remainder := Vector3.ZERO
var normal := Vector3.UP
## Which way the surface faces that the last depth_behind() came out of.
var exit_normal := Vector3.UP
## The smoke and fire there is right now. Nobody sees through smoke.
var zones: Array[Zone] = []
## Those of the map that is being played.
var ladders: Array[Ladder] = []

var _hulls: Array[RID] = []
var _params := PhysicsTestMotionParameters3D.new()
var _result := PhysicsTestMotionResult3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _inside_ray := PhysicsRayQueryParameters3D.new()
var _glass_ray := PhysicsRayQueryParameters3D.new()
var _glass_body := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	for height: float in [PlayerMotor.STAND_HEIGHT, PlayerMotor.CROUCH_HEIGHT, PlayerMotor.PRONE_HEIGHT]:
		_hulls.append(_make_hull(height).get_rid())
	_params.margin = MARGIN
	_params.max_collisions = 1
	_ray.collision_mask = WORLD_MASK
	_ray.hit_from_inside = false
	_inside_ray.collision_mask = WORLD_MASK
	_inside_ray.hit_from_inside = true
	_glass_ray.collision_mask = GlassPane.LAYER
	_glass_ray.hit_from_inside = false
	var body := CylinderShape3D.new()
	body.radius = PlayerMotor.RADIUS - 0.04
	body.height = PlayerMotor.CROUCH_HEIGHT
	_glass_body.shape = body
	_glass_body.collision_mask = GlassPane.LAYER


func _make_hull(height: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = PROBE_LAYER
	body.collision_mask = WORLD_MASK | MapBase.CLIP_LAYER
	# A cylinder, not a capsule: the flat bottom lands squarely on step and
	# ledge tops instead of balancing on their edges.
	var shape := CylinderShape3D.new()
	shape.radius = PlayerMotor.RADIUS
	shape.height = height
	shape.margin = 0.004
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0.0, height * 0.5, 0.0)
	body.add_child(cs)
	# Park the hulls far below the map so they never show up in other queries.
	body.position = Vector3(0.0, -1000.0, 0.0)
	add_child(body)
	return body


## Sweep a hull from `from` (feet position) along `motion`. Returns true if it
## was blocked; `travel` is how far it got either way.
func cast(from: Vector3, motion: Vector3, hull: int) -> bool:
	_params.from = Transform3D(Basis.IDENTITY, from)
	_params.motion = motion
	hit = PhysicsServer3D.body_test_motion(_hulls[hull], _params, _result)
	travel = _result.get_travel()
	if hit:
		remainder = _result.get_remainder()
		normal = _result.get_collision_normal(0)
	else:
		remainder = Vector3.ZERO
	return hit


## The ladder within reach of somebody with their feet there, or null.
func ladder_at(feet: Vector3) -> Ladder:
	for l in ladders:
		if l.holds(feet):
			return l
	return null


## World-only raycast. Returns an empty Dictionary on a miss.
func ray(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	return get_world_3d().direct_space_state.intersect_ray(_ray)


## True if nothing in the world blocks the straight line between two points.
func line_clear(from: Vector3, to: Vector3) -> bool:
	_ray.from = from
	_ray.to = to
	return get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


## Whether one point can be seen from another: nothing solid between them, and no
## smoke. A bullet minds only the first.
func view_clear(from: Vector3, to: Vector3) -> bool:
	return line_clear(from, to) and not Zone.hidden(zones, from, to)


## Whether somebody standing there can be seen from `eye`: their chest or their head.
func sees(eye: Vector3, feet: Vector3, crouch_t: float, yaw: float, tilt: float) -> bool:
	return view_clear(eye, Hitbox.chest(feet, crouch_t, yaw, tilt)) or view_clear(eye, feet + Vector3(0.0, Hitbox.head_y(crouch_t), 0.0))


## How many metres of solid lie behind the point where ray() met something, going
## on along `dir`: right through that block and any others touching or
## overlapping it, to open air. INF if that is more than `limit`, or if the
## solid is anything but a box, which nothing gets through.
func depth_behind(met: Dictionary, dir: Vector3, limit: float) -> float:
	const STEP := 0.002 # past the surface, to look at what comes next
	var space := get_world_3d().direct_space_state
	var found := met
	var depth := 0.0
	while true:
		depth += maxf(_box_left(found.rid, found.shape, met.position + dir * depth, dir), 0.0) + STEP
		if depth > limit:
			break
		_inside_ray.from = met.position + dir * depth
		_inside_ray.to = _inside_ray.from + dir * JOINT
		found = space.intersect_ray(_inside_ray)
		if found.is_empty():
			return depth
	return INF


## Metres from `at` to where a line along `dir` leaves a box.
func _box_left(body: RID, shape_index: int, at: Vector3, dir: Vector3) -> float:
	var shape := PhysicsServer3D.body_get_shape(body, shape_index)
	if PhysicsServer3D.shape_get_type(shape) != PhysicsServer3D.SHAPE_BOX:
		return INF
	var half: Vector3 = PhysicsServer3D.shape_get_data(shape)
	var xform: Transform3D = PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM)
	xform *= PhysicsServer3D.body_get_shape_transform(body, shape_index)
	var from := xform.affine_inverse() * at
	var along := xform.basis.inverse() * dir
	var best := INF
	for axis in 3:
		if absf(along[axis]) < 0.000001:
			continue
		var t := (signf(along[axis]) * half[axis] - from[axis]) / along[axis]
		if t < best:
			best = t
			exit_normal = xform.basis[axis].normalized() * signf(along[axis])
	return best


## Every whole pane of glass on the straight line between two points, nearest
## first, as [GlassPane, Vector3 where].
func glass_between(from: Vector3, to: Vector3) -> Array:
	var out: Array = []
	var space := get_world_3d().direct_space_state
	var seen: Array[RID] = []
	_glass_ray.from = from
	_glass_ray.to = to
	# No line in any map crosses more windows than this in one tick.
	for i in 8:
		_glass_ray.exclude = seen
		var hit_info := space.intersect_ray(_glass_ray)
		if hit_info.is_empty():
			break
		seen.append(hit_info.rid)
		var pane := hit_info.collider as GlassPane
		if pane != null and not pane.broken:
			out.append([pane, hit_info.position])
	return out


## Whole panes that somebody with their feet at `feet` is in the middle of.
func glass_around(feet: Vector3) -> Array[GlassPane]:
	var out: Array[GlassPane] = []
	_glass_body.transform = Transform3D(Basis.IDENTITY, feet + Vector3(0.0, PlayerMotor.CROUCH_HEIGHT * 0.5, 0.0))
	for found: Dictionary in get_world_3d().direct_space_state.intersect_shape(_glass_body, 4):
		var pane := found.collider as GlassPane
		if pane != null and not pane.broken:
			out.append(pane)
	return out
