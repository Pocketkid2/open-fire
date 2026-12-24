class_name CharacterModel
extends Node3D
## Third-person player figure: a chunky toy soldier made of rounded blocks.
## A broad torso, a big round head with a helmet, and one stiff block for each
## arm and leg: no elbows, no knees, no hands, no feet, no separate waist, no
## joint pieces. A limb is a plain block that runs a little way into the torso
## and turns about a point inside it, so it simply clips through the body as it
## swings. Every pose is computed from the player's
## state each frame (stride from distance travelled, lean from speed, crouch,
## slide, aim pitch), so there are no animation clips to author and nothing
## that can fall out of sync with the simulation. Heights follow the server's
## hitboxes. When the player dies, Ragdoll takes these same pieces over.

## The torso is as tall as the legs you see under it.
const TORSO := Vector3(0.62, 0.71, 0.35)
## From the hip hinge to the sole. The hinge is HIP_INSET inside the torso.
## With the torso and the head on top it comes to the height of the hitboxes.
const LEG := 0.805
const ARM := 0.6
const HIP_INSET := 0.06
## The legs run this far past their hinge, which keeps the torso closed
## underneath when they swing.
const LEG_TOP := 0.05
const SPINE_Y := -0.015 - HIP_INSET # the torso block starts 0.015 below the spine
const HEAD_Y := TORSO.y + 0.16 # above the spine
const SHOULDER_Y := TORSO.y - 0.13 # above the spine
const HEAD_WIDTH := 0.2 # radius
const ARM_WIDTH := 0.29
const ARM_ROUNDING := 0.0325 / ARM_WIDTH ## of its edges, as a share of the width
const LEG_WIDTH := Vector2(0.302, 0.33)
const LEG_X := 0.152
## The shoulder hinge is inside the arm, and the arm overlaps the torso.
const SHOULDER_X := TORSO.x * 0.5 + ARM_WIDTH * 0.5 - 0.055
const STRIDE := 1.9 # metres per full walk cycle
const CLIMB_STRIDE := 1.2 # the same up a ladder
## How far the chest turns away from the gun side when shouldering a long gun,
## which is what lets a stiff arm reach the fore-end.
const LONG_GUN_TWIST := -0.7
## Legs cannot fold, so in a crouch they split front and back this far and
## are drawn shorter to make up the rest.
const CROUCH_SPLIT := 0.85
## Lying down, the hips tip this far forward and the spine this far back up,
## which lifts the shoulders off the ground.
const LIE_HIPS := -1.5
const LIE_SPINE := 0.24
const LIE_LEGS := -0.06 ## and the legs this far from straight, down to the ground
const HAND_REACH := ARM * 0.96
## A gun lies on top of the arms, as it does in first person: arms this thick
## would swallow it if they pointed straight at it. The grip, a magazine or a
## stock may be inside an arm; the action and the barrel are not. This is how
## far the top of an arm comes above what its hand holds.
const GRIP_SUNK := 0.045
const SUPPORT_SUNK := 0.0
const HAND_HIGHEST := -0.03 ## above the grip, while reloading

## Everyone looks the same: one face colour and one dark uniform. What tells
## a teammate from an enemy is the name over a teammate's head.
const SKIN := Color(0.93, 0.78, 0.4)
const UNIFORM := Color(0.2, 0.21, 0.22) # jersey
const PLATE := Color(0.12, 0.115, 0.11) # chest plate
const HELMET := Color(0.265, 0.226, 0.187)
const STRAP := Color(0.085, 0.08, 0.075)
const LIMBS := Color(0.24, 0.215, 0.185) # sleeves and trousers alike

var team := 0
var weapon_id := -1
var weapon_mods := 0

var _hips: Node3D
var _spine: Node3D
var _chest: Node3D
var _head: Node3D
var _aim_pivot: Node3D
var _gun_mount: Node3D
var _gun: Node3D
var _bipod: Node3D
var _legs: Array[Node3D] = [] # [left, right]
var _arms: Array[Node3D] = [] # [left, right]
var _flash: MeshInstance3D

var _phase := 0.0
var _last_pos := Vector3.ZERO
var _has_last := false
var _flash_t := 0.0
var _lean := Vector2.ZERO
var _twist := 0.0
var _suppressed := false
var _melee := false
var _frag := false # a grenade is what is in hand
var _swing_t := 0.0
var _chops := false
var _throw_t := 0.0
var _throw_right := false
var _stab_t := 0.0
var _point_t := 0.0
var _knife: Node3D
var _vault := 0.0 # 0..1: how far into the vaulting pose
var _climb := 0.0 # the same for a ladder
## Which way the rungs are of the ladder this player is on, in the world.
var rungs := Vector3.FORWARD
var _reload: ReloadMotion
var _reload_t := 0.0 # seconds into a reload
var _reload_p := 0.0 # and how far through it that is, 0..1
var _reload_time := 1.0
var _shells := 1
var _fired := 0 # shots seen since the last reload
var _breaks: WeaponDef # the gun in hand, if it is one that breaks open
var _under_time := 1.0
const SWING_TIME := 0.32
const THROW_TIME := 0.5
const STAB_TIME := 0.5
const POINT_TIME := 0.9
# Where the gun sits and where the hands go, set per weapon.
var _long_gun := true
var _mount_rest := Vector3(0.06, -0.06, -0.4)
var _grip := Vector3(0.0, -0.05, 0.03)
var _support_sunk := 0.0
var _support := Vector3(-0.01, 0.0, 0.0)
var _support_want := 0.4 # metres ahead of the grip
var _support_min := 0.2

static var _mats := {}
static var _eye_mesh: SphereMesh


## Every figure looks the same whatever its team.
func _init(p_team := 0) -> void:
	team = p_team


## The sleeves of the first-person arms: the figure's, without the shine. Seen
## edge-on, right in front of the eye, they would mirror the sky.
static func sleeve_material() -> StandardMaterial3D:
	var m := _mat(LIMBS, 0.9)
	m.metallic_specular = 0.08
	return m


func _ready() -> void:
	var jersey := _mat(UNIFORM, 0.8)
	var helmet := _mat(HELMET, 0.95) # cloth, not steel
	var cloth := _mat(LIMBS, 0.85)
	var dark := _mat(PLATE, 0.7)
	var skin := _mat(SKIN, 0.9)

	_hips = Node3D.new()
	_hips.position.y = Hitbox.head_y(0.0) - SPINE_Y - HEAD_Y
	add_child(_hips)

	_spine = Node3D.new()
	_spine.position.y = SPINE_Y
	_hips.add_child(_spine)
	_chest = Node3D.new()
	_spine.add_child(_chest)
	_part(_chest, RoundMesh.box(TORSO, 0.04), Vector3(0.0, TORSO.y * 0.5 - 0.015, 0.0), jersey)
	# Armour: one plate front and back, standing a little proud of the jersey.
	_part(_chest, RoundMesh.box(Vector3(TORSO.x - 0.13, TORSO.y * 0.62, TORSO.z + 0.04), 0.0275), Vector3(0.0, TORSO.y * 0.55, 0.0), dark)

	_head = Node3D.new()
	_head.position.y = HEAD_Y
	_spine.add_child(_head)
	# The head ends inside the helmet, which is all there is above it.
	_part(_head, RoundMesh.cylinder(HEAD_WIDTH, 0.24, 0.007, 0.045, 18, 3), Vector3(0.0, -0.055, 0.0), skin)
	_part(_head, HelmetMesh.shell(), Vector3.ZERO, helmet)
	_part(_head, HelmetMesh.strap(), Vector3.ZERO, _mat(STRAP, 0.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _eye_mesh == null:
		_eye_mesh = SphereMesh.new()
		_eye_mesh.radius = 0.026
		_eye_mesh.height = 0.06
		_eye_mesh.radial_segments = 8
		_eye_mesh.rings = 4
	for side in [-1.0, 1.0]:
		var around: float = asin(0.07 / HEAD_WIDTH) * side
		var out := HEAD_WIDTH - 0.002
		var eye := _part(_head, _eye_mesh, Vector3(sin(around) * out, -0.03, -cos(around) * out), dark)
		eye.rotation.y = -around
		eye.scale.z = 0.35
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.visibility_range_end = 45.0 # too small to see past this

	# The gun turns with aim pitch; the arms hang from the chest and point at it.
	_aim_pivot = Node3D.new()
	_aim_pivot.position.y = SHOULDER_Y
	_spine.add_child(_aim_pivot)
	_gun_mount = Node3D.new()
	_gun_mount.position = _mount_rest
	_aim_pivot.add_child(_gun_mount)
	for side in 2:
		var arm := Node3D.new()
		_spine.add_child(arm)
		_part(arm, RoundMesh.box(Vector3(ARM_WIDTH, ARM + 0.1, ARM_WIDTH), ARM_WIDTH * ARM_ROUNDING), Vector3(0.0, -ARM * 0.5 + 0.05, 0.0), cloth)
		_arms.append(arm)

	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(LEG_X * side, 0.0, 0.0)
		_hips.add_child(leg)
		_part(leg, RoundMesh.box(Vector3(LEG_WIDTH.x, LEG + LEG_TOP, LEG_WIDTH.y), 0.0325), Vector3(0.0, (LEG_TOP - LEG) * 0.5, 0.0), cloth)
		_legs.append(leg)

	_flash = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.14, 0.14, 0.22)
	_flash.mesh = fm
	_flash.material_override = _glow(Color(1.0, 0.82, 0.45))
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_gun_mount.add_child(_flash)

	_pose_arms()


func set_weapon(id: int, mods := 0) -> void:
	if (id == weapon_id and mods == weapon_mods) or _gun_mount == null:
		return
	weapon_id = id
	weapon_mods = mods
	if _throw_right:
		_throw_t = 0.0 # it has something else in it now
		_throw_right = false
	if _gun:
		_gun.queue_free()
	var def := WeaponDB.get_def(id, mods)
	_gun = GunBuilder.build(def, true)
	_gun_mount.add_child(_gun)
	_bipod = _gun.get_node_or_null("Bipod") as Node3D
	_suppressed = def.suppressed
	_reload = null
	_reload_t = 0.0
	_reload_time = maxf(def.reload_time, 0.1)
	_shells = def.mag_size
	_fired = 0
	_breaks = def if def.mag_kind() == WeaponDef.MAG_BREAK else null
	_under_time = maxf(def.under.reload_time, 0.1) if def.under != null else 1.0
	if _gun.get_node_or_null("Mag") != null:
		_reload = ReloadMotion.new(def, _gun, _gun.get_meta("support", Vector3.ZERO), Vector3.ZERO)
	var muzzle := _gun.get_node_or_null("Muzzle") as Node3D
	if muzzle:
		_flash.position = muzzle.position + Vector3(0.0, 0.0, -0.1)

	# Long guns sit with the butt against the chest, which is turned so the
	# far arm reaches the fore-end; pistols are held out in front in both hands.
	_long_gun = def.stock_length > 0.0
	_melee = def.is_melee()
	_frag = def.is_grenade()
	if _frag:
		_gun.position = Vector3(0.0, 0.07, -0.03) # on top of the fist
	var body_front := def.body_size.z - 0.09
	_twist = LONG_GUN_TWIST if _long_gun else 0.0
	if _long_gun:
		_mount_rest = Vector3(0.06, 0.03, 0.0)
		_support_sunk = SUPPORT_SUNK
		_support = Vector3(-0.012, def.body_size.y * 0.1 - 0.035, 0.0)
		var tube := def.mag_dims.z > def.mag_dims.y * 2.0
		_support_min = 0.12 if tube else body_front * 0.42 + def.mag_dims.z * 0.5 + 0.06
		_support_want = body_front + def.barrel_length * 0.5
		if _gun.has_meta("support"):
			var hold: Vector3 = _gun.get_meta("support")
			_support = Vector3(hold.x, hold.y, 0.0)
			_support_want = -hold.z
			_support_min = minf(_support_min, _support_want)
	else:
		# A knife is held low in the right hand alone, in the middle of the fist,
		# and a grenade likewise.
		_mount_rest = Vector3(0.2, -0.16, 0.0) if _melee or _frag else Vector3(0.0, 0.08, 0.0)
		_support_sunk = GRIP_SUNK
		_support = Vector3(-0.03, -0.06, 0.03)
		_support_min = 0.0
		_support_want = 0.0
	# Hold the gun at arm's length: far enough out that the hand on the grip
	# is at the end of a straight arm.
	var shoulder := Basis(Vector3.UP, _twist) * Vector3(SHOULDER_X, SHOULDER_Y, 0.0)
	var grip := Vector3(0.0, SHOULDER_Y, 0.0) + _mount_rest + _grip
	var flat := Vector2(grip.x - shoulder.x, grip.y - shoulder.y).length_squared()
	_mount_rest.z = shoulder.z - sqrt(maxf(_reach_squared(_under(GRIP_SUNK)) - flat, 0.01)) - _grip.z
	_gun_mount.position = _mount_rest
	_pose_arms()


## Where the empties of `def` leave the gun: the one in hand or the one under it.
func port_transform(def: WeaponDef) -> Transform3D:
	var port := _gun.get_node_or_null("UnderPort" if def.slot_type == WeaponDef.SLOT_UNDER else "Port") as Node3D if _gun else null
	return port.global_transform if port else gun_transform()


func muzzle_position() -> Vector3:
	if _gun:
		var muzzle := _gun.get_node_or_null("Muzzle") as Node3D
		if muzzle:
			return muzzle.global_position
	return global_position + Vector3(0.0, 1.3, 0.0)


## A swing of the melee weapon `def`: the weapon arm sweeps across the body, or
## comes down from above with something heavy. With a gun in hand it is the other
## arm, and `def` is in that.
func swing(def: WeaponDef) -> void:
	_chops = def.blade >= WeaponDef.BLADE_HATCHET
	if _melee:
		_swing_t = SWING_TIME
		return
	_stab_t = STAB_TIME
	if _knife == null or _knife.get_meta("weapon") != def.id:
		if _knife != null:
			_knife.queue_free()
		_knife = GunBuilder.build(def, true)
		_knife.set_meta("weapon", def.id)
		_knife.position = Vector3(0.0, -HAND_REACH, 0.0)
		_knife.rotation.x = -PI * 0.5
		_arms[0].add_child(_knife)


## A grenade throw: an arm comes up and over, the free one if there is a gun.
func throw() -> void:
	_throw_t = THROW_TIME
	_throw_right = _frag


## Pointing somebody out: the free arm goes up, then forward and down.
func point() -> void:
	_point_t = POINT_TIME


func flash() -> void:
	_fired += 1
	if _suppressed or _melee or _frag:
		return
	_flash_t = 0.05
	_flash.visible = true
	_flash.rotation.z = randf() * TAU


## True once the figure has been posed alive at least once since it last died.
func posed() -> bool:
	return _has_last


## The pieces a ragdoll takes over, each holding the meshes drawn for it.
func segments() -> Dictionary:
	return {"hips": _hips, "spine": _spine, "chest": _chest, "head": _head, "arms": _arms, "legs": _legs}


## The gun in hand, so it can be dropped where it is.
func gun_transform() -> Transform3D:
	return _gun.global_transform if _gun else global_transform


## Pose the figure for this frame.
func apply(delta: float, pos: Vector3, vel: Vector3, yaw: float, pitch: float, flags: int, crouch_t: float, alive: bool, lie_tilt := 0.0) -> void:
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash.visible = false

	_swing_t = maxf(_swing_t - delta, 0.0)
	_throw_t = maxf(_throw_t - delta, 0.0)
	_stab_t = maxf(_stab_t - delta, 0.0)
	_point_t = maxf(_point_t - delta, 0.0)
	if _knife != null:
		_knife.visible = _stab_t > STAB_TIME * 0.2
	if not alive:
		# The body on the ground is a Ragdoll made by the game client.
		visible = false
		_has_last = false
		return
	visible = true

	global_position = pos
	rotation = Vector3(0.0, yaw, 0.0)

	# Velocity in the figure's own frame: x = right, y = forward.
	var basis_y := Basis(Vector3.UP, yaw)
	var local := Vector2(vel.dot(basis_y.x), vel.dot(-basis_y.z))
	var speed := local.length()
	var on_floor := flags & PlayerState.F_ON_FLOOR != 0
	var sliding := flags & PlayerState.F_SLIDING != 0
	var mantling := flags & PlayerState.F_MANTLING != 0
	var vaulting := flags & PlayerState.F_VAULTING != 0
	_vault = move_toward(_vault, 1.0 if vaulting else 0.0, delta * (9.0 if vaulting else 6.0))
	var over := smoothstep(0.0, 1.0, _vault)

	var climbing := flags & PlayerState.F_CLIMBING != 0
	_climb = move_toward(_climb, 1.0 if climbing else 0.0, delta * 7.0)
	if _has_last and climbing:
		_phase = fmod(_phase + (pos.y - _last_pos.y) / CLIMB_STRIDE * TAU, TAU)
	elif _has_last and on_floor and not sliding:
		var travelled := Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length()
		_phase = fmod(_phase + travelled / STRIDE * TAU * (1.0 if local.y >= -0.5 else -1.0), TAU)
	_last_pos = pos
	_has_last = true

	_lean = _lean.lerp(Vector2(clampf(local.x * 0.03, -0.2, 0.2), clampf(local.y * 0.022, -0.15, 0.22)), minf(delta * 9.0, 1.0))

	var c := minf(crouch_t, 1.0)
	var lie := smoothstep(0.0, 1.0, crouch_t - 1.0)
	var slide := c if sliding else 0.0
	var swing := clampf(speed / 5.0, 0.0, 1.3) * (0.0 if sliding or not on_floor else 1.0)
	var bob := absf(sin(_phase)) * 0.035 * swing * (1.0 - c)
	var crawl := sin(_phase * 2.0) * clampf(speed, 0.0, 1.0) * lie if on_floor else 0.0
	var sprinting := flags & PlayerState.F_SPRINTING != 0

	# Lean: the hips tip with speed and in a slide; the spine adds a share of
	# the aim pitch, less so when already bent forward in a crouch. Positive
	# leans back.
	var hips_lean := -_lean.y * 0.5 + 0.5 * slide
	var spine_lean := clampf(pitch * 0.15, -0.2, 0.2) * (1.0 - 0.7 * c) - _lean.y * 0.5 - 0.55 * slide - 0.3 * c * (1.0 - slide)
	# Lying, the body follows the ground and rolls a little as it crawls.
	hips_lean = lerpf(hips_lean, LIE_HIPS + lie_tilt, lie)
	spine_lean = lerpf(spine_lean, LIE_SPINE + clampf(pitch * 0.15, -0.05, 0.15), lie)
	# Whatever the lean, the hips go wherever keeps the head on the server's
	# head hitbox, so the head you see is the head you can hit.
	var up := SPINE_Y * cos(hips_lean) + HEAD_Y * cos(hips_lean + spine_lean)
	var back := SPINE_Y * sin(hips_lean) + HEAD_Y * sin(hips_lean + spine_lean)
	# Going over a ledge the body tips towards the hand planted on it.
	var tip := 0.34 * over
	var hip_y := Hitbox.head_y(crouch_t) - up * cos(tip)
	_hips.position = Vector3(up * sin(tip), hip_y - bob, -back if lie > 0.0 else clampf(-back, -0.4, 0.4))
	_hips.rotation = Vector3(hips_lean, 0.0, (-_lean.x + tip) * (1.0 - lie))

	# Legs swing from the hip as one piece. Positive swings a leg forward.
	var reach := acos(clampf(hip_y / LEG, -1.0, 1.0)) # the angle at which a full leg touches down
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var s := sin(_phase + (PI if i == 1 else 0.0))
		var angle := s * 0.62 * swing
		if mantling:
			angle = 1.2 if i == 0 else 0.2
		elif not on_floor and not sliding:
			angle = lerpf(0.3 * side + 0.15, angle, c)
		# Crouch: one leg forward, one back, still shuffling when moving.
		angle = lerpf(angle, minf(reach, CROUCH_SPLIT) * -side + s * 0.25 * swing, c * (1.0 - slide))
		# Slide: both legs out in front along the ground.
		angle = lerpf(angle, reach if i == 0 else reach - 0.3, slide)
		# A leg that would go through the floor is drawn shorter instead.
		var room := hip_y / maxf(cos(angle), 0.2)
		_legs[i].scale.y = lerpf(clampf(room / LEG, 0.3, 1.0), 0.86, over)
		# The legs hang from the hips, so take the hips' own tilt back out.
		# In a vault both swing up to the right and pass over beside the body.
		_legs[i].rotation = Vector3(lerpf(angle - hips_lean, 0.75 if i == 1 else 0.35, over), 0.0, (1.15 if i == 1 else 0.95) * over)
		if _climb > 0.0:
			# One foot up on a rung after the other, wherever the ladder is.
			var way := rungs * basis_y
			var lifted := 0.5 + 0.5 * s
			var bent := lerpf(0.2, 0.8, lifted)
			_legs[i].scale.y = lerpf(_legs[i].scale.y, lerpf(1.0, 0.72, lifted), _climb)
			_legs[i].rotation = _legs[i].rotation.lerp(Vector3(-way.z * bent - hips_lean, 0.0, way.x * bent), _climb)
		if lie > 0.0:
			# Straight back along the ground, a little apart, one after the other.
			_legs[i].scale.y = lerpf(_legs[i].scale.y, 1.0, lie)
			_legs[i].rotation = _legs[i].rotation.lerp(Vector3(LIE_LEGS, 0.0, 0.1 * side + 0.16 * crawl), lie)

	# The gun and the head take the rest of the aim pitch.
	_spine.rotation = Vector3(spine_lean, 0.0, 0.0)
	_head.rotation.x = pitch * 0.5 - spine_lean - hips_lean
	# A swing winds up to the right, then cuts across to the left.
	# or up, and down.
	var sweep := -0.6 * sin((1.0 - _swing_t / SWING_TIME) * TAU) if _swing_t > 0.0 else 0.0
	_aim_pivot.rotation = Vector3(pitch - spine_lean - hips_lean - (1.4 * sweep if _chops else 0.0), 0.0 if _chops else sweep, 0.0)
	var carry := 0.0
	if sprinting:
		carry = 0.5 + sin(_phase * 2.0) * 0.06
	var turned := Vector3(-carry, carry * 0.9, 0.0)
	# Reloading plays the same motion its owner sees. How far along it is comes
	# from when it was first seen: near enough for a figure across the street.
	if flags & PlayerState.F_RELOADING != 0 and _reload != null:
		_reload_t += delta
		if flags & PlayerState.F_UNDER != 0:
			_reload_p = minf(_reload_t / _under_time, 0.999)
			_reload.pose_under(_reload_p)
		else:
			# One fired out of two barrels is all that comes out.
			var some := _breaks != null and _fired > 0 and _fired < _shells
			var span := _breaks.reload_span(_fired, false) if some else _reload_time
			_reload_p = minf(_reload_t / span, 0.999)
			_reload.pose(_reload_p, not some, _fired if some else _shells)
		turned += Vector3(_reload.gun_rot.x * 0.5 - 0.12, _reload.gun_rot.y, _reload.gun_rot.z)
	elif _reload != null:
		if _reload_t > 0.0:
			_reload_t = 0.0
			if _reload_p > 0.9: # or it was broken off
				_fired = 0
			_reload.break_off()
		if _reload.settling() > 0.0:
			_reload.rest()
			_reload.ease_in(delta)
			turned += Vector3(_reload.gun_rot.x * 0.5 - 0.12 * _reload.settling(), _reload.gun_rot.y, _reload.gun_rot.z)
	if _bipod != null:
		GunBuilder.pose_bipod(_gun, lie, _bipod.global_position.y - pos.y)
	_gun_mount.rotation = turned
	_gun_mount.position = _mount_rest + Vector3(-carry * 0.1, -carry * 0.12, carry * 0.08)
	var twist := LONG_GUN_TWIST * (0.5 if sprinting else 1.0) * (1.0 - 0.75 * lie) if _long_gun else 0.0
	_twist = lerpf(_twist, twist, minf(delta * 10.0, 1.0))
	_pose_arms()


## Turn the chest and point both arms at the gun.
func _pose_arms() -> void:
	if _arms.is_empty():
		return
	_chest.rotation.y = _twist
	var turn := Basis(Vector3.UP, _twist)
	var gun := _aim_pivot.transform * _gun_mount.transform
	var left := turn * Vector3(-SHOULDER_X, SHOULDER_Y, 0.0)
	var right := turn * Vector3(SHOULDER_X, SHOULDER_Y, 0.0)
	var up := gun.basis.y
	_point(1, right, gun * _grip, up, 0.0 if _melee or _frag else _under(GRIP_SUNK))
	if _frag:
		_gun.visible = _throw_t <= 0.0
	if _throw_t > 0.0:
		# Back over the shoulder, then forward and through.
		var u := 1.0 - _throw_t / THROW_TIME
		var over := Vector3(-0.1, 0.75, 0.6).lerp(Vector3(0.1, 0.1, -1.0), smoothstep(0.25, 0.7, u))
		if not _throw_right:
			_point(0, left, left + over.normalized() * HAND_REACH)
			return
		_point(1, right, right + over.normalized() * Vector3(-1.0, 1.0, 1.0) * HAND_REACH)
	if _stab_t > 0.0:
		# Across from the left, then back to the gun.
		var u := 1.0 - _stab_t / STAB_TIME
		var cut := Vector3(-0.8, 0.0, -0.6).lerp(Vector3(0.55, -0.1, -0.85), smoothstep(0.0, 0.45, u))
		if _chops:
			cut = Vector3(-0.2, 0.85, -0.35).lerp(Vector3(0.15, -0.35, -1.0), smoothstep(0.0, 0.4, u))
		cut = (Basis(Vector3.RIGHT, _aim_pivot.rotation.x) * cut).normalized()
		var held := (gun * _support - left).normalized()
		_point(0, left, left + cut.lerp(held, smoothstep(0.65, 1.0, u)) * HAND_REACH)
		return
	if _point_t > 0.0 and _vault <= 0.0 and _reload_t <= 0.0:
		var u := 1.0 - _point_t / POINT_TIME
		var aim := Vector3(-0.3, 0.75, -0.75).lerp(Vector3(0.1, -0.05, -1.0), smoothstep(0.25, 0.5, u))
		aim = (Basis(Vector3.RIGHT, _aim_pivot.rotation.x) * aim).normalized()
		var held := (gun * _support - left).normalized() if not _melee and not _frag else Vector3(-0.07, -1.0, -0.13)
		_point(0, left, left + held.lerp(aim, smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.75, 1.0, u))) * HAND_REACH)
		return
	if _vault > 0.0:
		# Down on the ledge, a little out to the side.
		var plant := Vector3(-0.3, -1.0, -0.25).normalized()
		var held := gun * _support - left
		var gone := smoothstep(0.0, 1.0, _vault)
		_point(0, left, left + held.normalized().lerp(plant, gone) * HAND_REACH, up.lerp(Vector3.ZERO, gone), _under(_support_sunk) * (1.0 - gone))
		return
	var ahead := (rungs * global_basis).normalized()
	if _climb > 0.0 and _reload_t <= 0.0 and ahead.z < -0.3:
		# On to the next rung, unless their back is to it.
		var grab := (ahead * 0.5 + Vector3(-0.12, 0.35 + 0.3 * sin(_phase), 0.0)).normalized()
		var held := (gun * _support - left).normalized() if not _melee and not _frag else Vector3(-0.07, -1.0, -0.13)
		_point(0, left, left + held.lerp(grab, smoothstep(0.0, 1.0, _climb)) * HAND_REACH)
		return
	if _melee or _frag:
		_point(0, left, left + Vector3(-0.07, -1.0, -0.13) * HAND_REACH)
		return

	# The other hand goes on the gun wherever a straight arm ends: as far
	# forward under it as the arm reaches, within the part there is to hold.
	var origin := gun * _support
	var along := gun.basis * Vector3.FORWARD
	var rel := origin - left
	var b := along.dot(rel)
	var under := _under(_support_sunk)
	var disc := b * b - (rel.length_squared() - _reach_squared(under))
	var far := -b + sqrt(disc) if disc > 0.0 else _support_min
	var hold := origin + along * clampf(far, _support_min, maxf(_support_want, _support_min))
	if _reload_t > 0.0 or (_reload != null and _reload.settling() > 0.0):
		var busy := smoothstep(0.0, 0.08, _reload_p) * (1.0 - smoothstep(0.94, 1.0, _reload_p)) if _reload_t > 0.0 else _reload.settling()
		# It works from below, even at a handle up on the side.
		var hand := _reload.hand
		hand.y = minf(hand.y, HAND_HIGHEST)
		hold = hold.lerp(gun * hand, busy)
		under = lerpf(under, _under(GRIP_SUNK), busy)
	_point(0, left, hold, up, under)


## How far below what it holds the middle of an arm runs, when its top is `sunk`
## above that.
static func _under(sunk: float) -> float:
	return ARM_WIDTH * 0.5 - sunk


## The square of how far from the shoulder something is that lies `under` above
## the end of a straight arm.
static func _reach_squared(under: float) -> float:
	return HAND_REACH * HAND_REACH + under * under


## Aim arm `i` from its shoulder at `target`, or, given which way is `up`, so
## that it passes `under` below it. The arm is stiff, so the hand lands on the
## target only when that is an arm's length away.
func _point(i: int, shoulder: Vector3, target: Vector3, up := Vector3.ZERO, under := 0.0) -> void:
	var to := target - shoulder
	# Flat side up, so that what it carries lies on it.
	var across := Vector3.RIGHT
	var side := to.cross(up)
	if side.length_squared() > 0.0001:
		side = side.normalized()
		to = to.rotated(side, -asin(clampf(under / to.length(), 0.0, 0.9)))
		across = across.lerp(side, minf(up.length(), 1.0))
	var y := -to.normalized() if to.length_squared() > 0.000001 else Vector3.UP
	var x := across - y * y.dot(across)
	x = x.normalized() if x.length_squared() > 0.0001 else Vector3.FORWARD
	_arms[i].transform = Transform3D(Basis(x, y, x.cross(y)), shoulder)


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), roughness]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	_mats[key] = m
	return m


static func _glow(color: Color) -> StandardMaterial3D:
	var key := "g|%s" % color.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m
