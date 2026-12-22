class_name Ragdoll
extends Node3D
## A fallen player: the figure's own pieces handed to the physics engine.
##
## When a player dies their figure is hidden and one of these takes its place,
## in exactly the pose the figure was in. Six rigid pieces (torso, head, two
## arms, two legs) hang together on five limited joints. Nothing about the
## shapes lets a body balance: the pelvis is a ball and the legs are rounded
## rods, so it cannot end up sitting or kneeling upright, and it is tipped
## over as it is let go.
##
## It is decoration only, and only on the machine drawing it. The server never
## hears of it and no two players see quite the same fall. The pieces sit on
## their own physics layer and collide with the world alone: not with each
## other, not with other bodies, and nothing in the game simulation can touch
## or see them, so they cannot affect movement or bullets.
##
## Physics runs at the 60 Hz tick; the visible pieces are blended between
## ticks, like everything else, so the fall is smooth at any frame rate.

const LAYER := 4 ## physics layer 3, used by nothing else
const LIFE := 9.0 ## seconds lying there; then it is simply gone
## A body that is still twitching after this long is slowed right down, and
## after FREEZE it is fixed in place, so no corpse costs anything for long.
const SETTLE := 2.5
const FREEZE := 5.0

## The hip swings from 55 degrees back to 105 forward; the joint is centred
## in the middle of that.
const HIP_CENTRE := 0.436
const HIP_SWING := 1.4

const ARM := CharacterModel.ARM
const LEG := CharacterModel.LEG

## Bodies currently simulating, across every ragdoll. For the cost readout.
static var awake_bodies := 0

var _bodies: Array[RigidBody3D] = []
var _holders: Array[Node3D] = []
var _prev: Array[Transform3D] = []
var _curr: Array[Transform3D] = []
var _joints: Array[RID] = []
var _age := 0.0
var _ticks := 0
var _counted := 0

static var _material: PhysicsMaterial


## Take over from a posed figure. Call once this node is in the tree. `vel` is
## how the player was moving; `push` is the extra shove from whatever killed
## them, in metres per second.
func build(model: CharacterModel, vel: Vector3, push: Vector3, headshot: bool) -> void:
	var seg := model.segments()
	var hips: Node3D = seg.hips
	var spine: Node3D = seg.spine
	var chest: Node3D = seg.chest
	var head: Node3D = seg.head
	var torso_xf := spine.global_transform.orthonormalized()

	# Which way it goes over: away from the shot, else the way it was heading,
	# else forwards or backwards at random.
	var fall := Vector3(push.x, 0.0, push.z)
	if fall.length_squared() < 0.04:
		fall = Vector3(vel.x, 0.0, vel.z)
	if fall.length_squared() < 1.0:
		fall = model.global_transform.basis.z * (1.0 if randf() < 0.5 else -1.0)
	fall = fall.normalized()
	var topple := Vector3.UP.cross(fall) * randf_range(2.6, 3.8)

	# --- torso: pelvis, chest and neck move as one piece. The chest is a slab
	# that lies flat on its front or back; the pelvis under it is a ball.
	var torso := _body(torso_xf, 28.0, [hips, chest, spine])
	_shape_box(torso, torso_xf.affine_inverse() * chest.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, CharacterModel.TORSO.y * 0.5 + 0.03, 0.0)), Vector3(CharacterModel.TORSO.x - 0.02, CharacterModel.TORSO.y - 0.12, CharacterModel.TORSO.z - 0.02))
	var pelvis := SphereShape3D.new()
	pelvis.radius = 0.16
	_shape(torso, torso_xf.affine_inverse() * hips.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, CharacterModel.SPINE_Y - 0.03, 0.0)), pelvis)

	# --- head
	var head_body := _body(head.global_transform.orthonormalized(), 5.0, [head])
	var cap := CapsuleShape3D.new()
	cap.radius = CharacterModel.HEAD_WIDTH + 0.01
	cap.height = 0.46
	_shape(head_body, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), cap)
	# Limited ball joint: the head can nod and turn but not spin round.
	var up := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)
	_cone(torso, _local(torso, head_body.transform * Transform3D(up, Vector3(0.0, -0.15, 0.0))),
			head_body, Transform3D(up, Vector3(0.0, -0.15, 0.0)), deg_to_rad(42.0), deg_to_rad(50.0))

	# --- arms and legs: one stiff piece each. A limb's own frame has -Y running along it.
	var down := Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var arm := _body(seg.arms[i].global_transform.orthonormalized(), 4.5, [seg.arms[i]])
		_shape_box(arm, Transform3D(Basis.IDENTITY, Vector3(0.0, -ARM * 0.5 + 0.02, 0.0)), Vector3(CharacterModel.ARM_WIDTH - 0.01, ARM + 0.04, CharacterModel.ARM_WIDTH - 0.01))
		# Shoulder: free to twist, free to swing anywhere but up and over. The
		# cone is centred a little forward and out from straight down.
		var rest := Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.BACK, 0.35 * side) * down
		var shoulder := torso_xf.affine_inverse() * arm.transform.origin
		_cone(torso, Transform3D(rest, shoulder), arm, Transform3D(down, Vector3.ZERO), deg_to_rad(115.0), PI)
		_fling(arm, vel + push, 2.0)

		var leg_node: Node3D = seg.legs[i]
		var length := LEG * leg_node.scale.y # legs are squashed short in a crouch
		var leg := _body(leg_node.global_transform.orthonormalized(), 11.0, [leg_node])
		var rod := CapsuleShape3D.new()
		rod.radius = 0.14
		# Only the part of the leg that is outside the torso can touch things.
		var inside := CharacterModel.HIP_INSET + 0.09
		rod.height = maxf(length - inside + 0.02, 0.3)
		_shape(leg, Transform3D(Basis.IDENTITY, Vector3(0.0, -(length + inside) * 0.5 + 0.01, 0.0)), rod)
		# Hip: a hinge in all but name. It swings a long way forward and some
		# way back, and only a little out to the side or round its length.
		var hip_rest := hips.global_transform.basis.orthonormalized() * Basis(Vector3.RIGHT, HIP_CENTRE)
		var hip := Transform3D(torso_xf.basis.inverse() * hip_rest, torso_xf.affine_inverse() * leg.transform.origin)
		_hinge(torso, hip, leg, Transform3D.IDENTITY, HIP_SWING, deg_to_rad(16.0), deg_to_rad(18.0))
		_fling(leg, vel + push * 0.4, 1.0)

	_fling(torso, vel + push, 1.0)
	torso.angular_velocity += topple
	var head_vel := vel + push * (2.2 if headshot else 1.2) + fall * topple.length() * 0.7
	_fling(head_body, head_vel + (Vector3(0.0, 1.5, 0.0) if headshot else Vector3.ZERO), 3.0)

	for body in _bodies:
		_prev.append(body.transform)
		_curr.append(body.transform)
	_counted = _bodies.size()
	awake_bodies += _counted


## Gone now, whatever its age. Used when too many are lying about.
func retire() -> void:
	queue_free()


func _physics_process(_delta: float) -> void:
	_ticks += 1
	if _ticks == int(SETTLE * NetConfig.TICK_RATE):
		for body in _bodies:
			body.linear_damp = 1.5
			body.angular_damp = 6.0
	elif _ticks == int(FREEZE * NetConfig.TICK_RATE):
		for body in _bodies:
			body.freeze = true
	var awake := 0
	for i in _bodies.size():
		_prev[i] = _curr[i]
		_curr[i] = _bodies[i].transform
		if not _bodies[i].sleeping and not _bodies[i].freeze:
			awake += 1
	awake_bodies += awake - _counted
	_counted = awake


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		retire()
		return
	if _counted == 0 and _age > 0.5:
		return # at rest: nothing is moving
	var f := Engine.get_physics_interpolation_fraction()
	for i in _holders.size():
		_holders[i].transform = _prev[i].interpolate_with(_curr[i], f)


func _exit_tree() -> void:
	_release()


## Hand everything back to the physics engine.
func _release() -> void:
	for j in _joints:
		PhysicsServer3D.free_rid(j)
	_joints.clear()
	for body in _bodies:
		body.queue_free()
	_bodies.clear()
	awake_bodies -= _counted
	_counted = 0


# ---------------------------------------------------------------- building

## One rigid piece at `xf`, drawn with copies of the meshes that hang directly
## off each of `sources`.
func _body(xf: Transform3D, mass: float, sources: Array) -> RigidBody3D:
	if _material == null:
		_material = PhysicsMaterial.new()
		_material.friction = 0.9
		_material.bounce = 0.0
	var body := RigidBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = MoveProbe.WORLD_MASK
	body.mass = mass
	body.physics_material_override = _material
	body.linear_damp = 0.05
	body.angular_damp = 1.2
	body.transform = xf
	add_child(body)
	_bodies.append(body)

	var holder := Node3D.new()
	holder.transform = xf
	add_child(holder)
	_holders.append(holder)
	for src: Node3D in sources:
		for child in src.get_children():
			var mi := child as MeshInstance3D
			if mi == null or not mi.visible:
				continue
			var copy := MeshInstance3D.new()
			copy.mesh = mi.mesh
			copy.material_override = mi.material_override
			copy.cast_shadow = mi.cast_shadow
			copy.transform = xf.affine_inverse() * mi.global_transform
			holder.add_child(copy)
	return body


func _shape_box(body: RigidBody3D, xf: Transform3D, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_shape(body, xf, box)


func _shape(body: RigidBody3D, xf: Transform3D, shape: Shape3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf.orthonormalized()
	body.add_child(cs)


## `xf` (in the ragdoll's space) expressed in `body`'s own space.
func _local(body: RigidBody3D, xf: Transform3D) -> Transform3D:
	return body.transform.affine_inverse() * xf


func _fling(body: RigidBody3D, vel: Vector3, spin: float) -> void:
	body.linear_velocity = vel
	body.angular_velocity = Vector3(randf_range(-spin, spin), randf_range(-spin, spin), randf_range(-spin, spin))


## Joint that turns freely up to `swing` either way about the frames' X axis
## and only `side` and `twist` about the other two.
func _hinge(a: RigidBody3D, frame_a: Transform3D, b: RigidBody3D, frame_b: Transform3D, swing: float, side: float, twist: float) -> void:
	var j := PhysicsServer3D.joint_create()
	PhysicsServer3D.joint_make_generic_6dof(j, a.get_rid(), frame_a, b.get_rid(), frame_b)
	var spans := [swing, twist, side] # about X, Y (along the limb) and Z
	for axis in 3:
		PhysicsServer3D.generic_6dof_joint_set_flag(j, axis, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, true)
		PhysicsServer3D.generic_6dof_joint_set_param(j, axis, PhysicsServer3D.G6DOF_JOINT_LINEAR_LOWER_LIMIT, 0.0)
		PhysicsServer3D.generic_6dof_joint_set_param(j, axis, PhysicsServer3D.G6DOF_JOINT_LINEAR_UPPER_LIMIT, 0.0)
		PhysicsServer3D.generic_6dof_joint_set_flag(j, axis, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_LIMIT, true)
		PhysicsServer3D.generic_6dof_joint_set_param(j, axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_LOWER_LIMIT, -spans[axis])
		PhysicsServer3D.generic_6dof_joint_set_param(j, axis, PhysicsServer3D.G6DOF_JOINT_ANGULAR_UPPER_LIMIT, spans[axis])
	PhysicsServer3D.joint_disable_collisions_between_bodies(j, true)
	_joints.append(j)


## Ball joint whose swing is limited to a cone around the frames' X axis.
func _cone(a: RigidBody3D, frame_a: Transform3D, b: RigidBody3D, frame_b: Transform3D, swing: float, twist: float) -> void:
	var j := PhysicsServer3D.joint_create()
	PhysicsServer3D.joint_make_cone_twist(j, a.get_rid(), frame_a, b.get_rid(), frame_b)
	PhysicsServer3D.cone_twist_joint_set_param(j, PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN, swing)
	PhysicsServer3D.cone_twist_joint_set_param(j, PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN, twist)
	PhysicsServer3D.joint_disable_collisions_between_bodies(j, true)
	_joints.append(j)
