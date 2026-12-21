class_name MoveProbe
extends Node3D
## Collision queries for player movement.
##
## Players have no physics bodies of their own. Movement is a pure function of
## (state, input), and this node answers "how far can a player-shaped hull move
## from here?" using two shared hulls, one standing and one crouched. That keeps
## the simulation stateless, which is what makes client-side rewind and replay
## cheap and exact.

const WORLD_MASK := 1
const PROBE_LAYER := 2
const MARGIN := 0.001

## Result of the last cast().
var hit := false
var travel := Vector3.ZERO
var remainder := Vector3.ZERO
var normal := Vector3.UP

var _stand: CharacterBody3D
var _crouch: CharacterBody3D
var _params := PhysicsTestMotionParameters3D.new()
var _result := PhysicsTestMotionResult3D.new()
var _ray := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	_stand = _make_hull(PlayerMotor.STAND_HEIGHT)
	_crouch = _make_hull(PlayerMotor.CROUCH_HEIGHT)
	_params.margin = MARGIN
	_params.max_collisions = 1
	_ray.collision_mask = WORLD_MASK
	_ray.hit_from_inside = false


func _make_hull(height: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = PROBE_LAYER
	body.collision_mask = WORLD_MASK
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
func cast(from: Vector3, motion: Vector3, crouched: bool) -> bool:
	_params.from = Transform3D(Basis.IDENTITY, from)
	_params.motion = motion
	var body := _crouch if crouched else _stand
	hit = PhysicsServer3D.body_test_motion(body.get_rid(), _params, _result)
	travel = _result.get_travel()
	if hit:
		remainder = _result.get_remainder()
		normal = _result.get_collision_normal(0)
	else:
		remainder = Vector3.ZERO
	return hit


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
