class_name DroppedGun
extends Node3D
## The weapon a fallen player was holding, lying where it landed. It marks
## the spot where their ammunition can be picked up.
##
## Like Ragdoll it is decoration on the machine drawing it: one rigid box on
## the ragdoll physics layer, touching only the world. The pickup itself is an
## AmmoDrop the server owns, at the spot the player died.

const SINK := 1.0
const MARKER := "AMMO"
## How long one lasts when there is no ammunition drop to keep it there.
const LIFE_ALONE := 12.0

var drop_id := 0

var _body: RigidBody3D
var _holder: Node3D
var _tag: Label3D
var _prev := Transform3D.IDENTITY
var _curr := Transform3D.IDENTITY
var _age := 0.0
var _leaving := -1.0
var _nudges := 0

static var _material: PhysicsMaterial


## Call once this node is in the tree. `xf` is where the gun is now, `vel`
## how its owner was moving.
func build(def: WeaponDef, xf: Transform3D, vel: Vector3) -> void:
	if _material == null:
		_material = PhysicsMaterial.new()
		_material.friction = 0.85
		_material.bounce = 0.1
	xf = xf.orthonormalized()
	_holder = Node3D.new()
	_holder.transform = xf
	add_child(_holder)
	var gun := GunBuilder.build(def)
	_holder.add_child(gun)

	_body = RigidBody3D.new()
	_body.collision_layer = Ragdoll.LAYER
	_body.collision_mask = MoveProbe.WORLD_MASK
	_body.mass = 3.5
	_body.physics_material_override = _material
	_body.angular_damp = 0.8
	_body.transform = xf
	var bounds := GunBuilder.bounds(gun)
	var box := BoxShape3D.new()
	box.size = bounds.size.max(Vector3(0.04, 0.04, 0.04))
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.position = bounds.get_center()
	_body.add_child(cs)
	add_child(_body)
	# Let go of it: a little up and to the side, tumbling onto its flat.
	_body.linear_velocity = vel * 0.6 + xf.basis * Vector3(randf_range(-0.9, 0.9), 1.4, randf_range(-0.4, 0.4))
	_body.angular_velocity = xf.basis * Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), randf_range(3.0, 6.0) * (1.0 if randf() < 0.5 else -1.0))
	_prev = xf
	_curr = xf

	_tag = new_tag()
	_tag.visible = false
	add_child(_tag)


## The floating label. Also drawn once while joining (GameClient._prewarm), so
## the first weapon on the ground does not stall a frame building its shader
## and its letters.
static func new_tag() -> Label3D:
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true
	tag.pixel_size = 0.0009
	tag.font_size = 26
	tag.outline_size = 8
	tag.modulate = UiKit.ACCENT
	tag.text = MARKER
	return tag


## Text shown floating over the gun; empty hides it.
func set_marker(text: String) -> void:
	if _tag == null:
		return
	_tag.visible = text != "" and _leaving < 0.0
	if _tag.visible:
		_tag.text = text


func resting_position() -> Vector3:
	return _holder.global_position if _holder else global_position


## Sink away and go.
func remove() -> void:
	if _leaving >= 0.0:
		return
	_leaving = 0.0
	if _tag:
		_tag.visible = false
	if _body:
		_body.queue_free()
		_body = null


func _physics_process(_delta: float) -> void:
	if _body == null:
		return
	_prev = _curr
	_curr = _body.transform
	# Whatever it landed on, it ends up lying on its side.
	if _body.sleeping and _nudges < 4 and absf(_curr.basis.x.y) < 0.75:
		_nudges += 1
		_body.sleeping = false
		_body.apply_torque_impulse(_curr.basis.z * 0.35)
		_body.apply_central_impulse(Vector3(0.0, 1.2, 0.0))


func _process(delta: float) -> void:
	_age += delta
	if _leaving >= 0.0:
		_leaving += delta
		_holder.position.y -= delta * 0.3
		if _leaving >= SINK:
			queue_free()
		return
	if drop_id == 0 and _age > LIFE_ALONE:
		remove()
		return
	if _body != null and not _body.sleeping:
		_holder.transform = _prev.interpolate_with(_curr, Engine.get_physics_interpolation_fraction())
	if _tag.visible:
		_tag.global_position = _holder.global_position + Vector3(0.0, 0.42, 0.0)
