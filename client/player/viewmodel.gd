class_name Viewmodel
extends Node3D
## The first-person weapon. Nothing here is a canned animation: the pose is
## rebuilt every frame from the player's state and a handful of springs.
##
##   sway      the gun lags behind mouse movement, then catches up
##   drift     it trails the direction you are moving and rolls into strafes
##   bob       a walk cycle in step with the view's own
##   kick      each shot punches the gun back and up, and it springs home
##   landing   hitting the ground dips it
##   poses     hip, aim-down-sights, sprint, equip, reload, mantle and slide
##             are blended by timers that live in the simulated player state
##
## Because the blend weights come from simulated state, the weapon motion is
## always exactly in step with what the game rules say is happening.

## An empty of `gun` leaves it, from `port`, in the world.
signal case_thrown(gun: WeaponDef, port: Transform3D)

const HIP_POS := Vector3(0.18, -0.19, -0.5)
## The support hand goes this far ahead of the grip and no further. On a long
## gun that leaves it well short of the fore-end, which looks better than an
## arm that stretches the length of the screen to get there. A hand that
## cannot reach comes up from underneath instead, just ahead of the magazine.
const SUPPORT_REACH := 0.3

## How far through its bob the gun is behind the head, in radians.
const BOB_BEHIND := 0.35

## How far behind the grip the eye is when aiming. With the cheek on a stock it is
## right behind the receiver, so that none of the stock is in view: on a gun that
## breaks open, where the stock begins sooner, closer still. What has no stock is
## held out at arm's length.
const EYE_STOCK := 0.14
const EYE_BREAK := 0.1
const EYE_HAND := 0.46
## The distance at which the motions of the gun were tuned. Closer to the eye they
## are that much smaller, so that they look the same.
const EYE_TUNED := 0.4

## How thick our own arms are, and how far their top is above the hand's hold.
## They are the figure's arms (CharacterModel.ARM_WIDTH) at two thirds of the
## size, because they are held half a metre from the eye, in the way.
const ARM := 0.2
const ARM_TOP := 0.051

## Bolt and pump guns are worked between shots: the cycle starts this far
## into the gap before the next shot and takes cycle_seconds().
const CYCLE_START := 0.16

## Holding the gun by its magazine, to fire what is under it.
const BY_MAG := Vector3(0.0, -0.125, 0.045)
const BY_MAG_TURN := Vector3(0.62, 0.3, 0.0)

var def: WeaponDef
## What the trigger fires: that, or what is under it.
var firing: WeaponDef
var gun: Node3D
var flash: MeshInstance3D

var _weapon_id := -1
var _mods := 0
## 0..1: how far a scope has taken over the view. The HUD draws the scope
## picture at this strength and the gun itself is hidden behind it.
var scope_t := 0.0
var _reload: ReloadMotion
var _slide: Node3D # a pistol's
var _slide_t := 0.0
var _pump: Node3D
var _pump_rest := Vector3.ZERO
var _worked := 0.0 # how far the pump or the bolt had been worked last time
var _throws := false # there is an empty to come out
var _bolt: Node3D
var _bolt_rest := Vector3.ZERO
var _muzzle: Node3D
var _under_muzzle: Node3D
var _under := 0.0 # 0..1: how far the hands have gone over to the gun under the gun
var _sight_height := 0.1
var _ads_pos := Vector3.ZERO
var _left_arm: Node3D
var _left_rest := Vector3.ZERO
var _left_rest_rot := Vector3.ZERO
var _right_arm: Node3D

var _sway := Spring.new(5.5, 0.72)
var _drift := Spring.new(5.0, 0.85)
var _kick_pos := Spring.new(11.0, 0.55)
var _kick_rot := Spring.new(9.5, 0.5)
var _land := Spring.new(4.2, 0.55)
var _bob_amount := 0.0
var _lower := 0.0
var _sliding := 0.0
var _lying := 0.0
var _flash_t := 0.0
var _last_reload_p := 0.0
var _last_count := 0
var _rng := RandomNumberGenerator.new()
var _melee := false
var _swing_t := 0.0
var _last_cooldown := 0.0
var _frag := false # a grenade is what is in hand
var _throw_arm: Node3D
var _throw_grenade: Node3D
var _nade: WeaponDef # which kind that is
var _throw_side := 0.0 # -1: the left hand throws, 1: the right
var _pin: Node3D # in the grenade, or none
var _rag: Node3D # the flame on one that is a bottle
var _pin_arm: Node3D # the other hand, with the pin it has pulled
var _pulled: Node3D
var _pin_u := 0.0 # 0..1 pulling the pin, 1..2 taking it away
var _busy := 0.0 # 0..1: how far the hands have gone over to a grenade
var _timer := 0.0
var _timer_age := 0.0
var _stab_arm: Node3D
var _stab_def: WeaponDef # what is in that hand
var _vault_arm: Node3D
var _vault := 0.0
var _point_arm: Node3D
var _point_t := 0.0
var _point_off := 0.0 # 0..1: called back to the gun early
const SWING_TIME := 0.3
## Pointing somebody out, from the hand leaving the gun to its being back.
const POINT_TIME := 1.0
const SLIDE_TIME := 0.055
## A pump or a bolt is all the way back at this point of being worked, and out
## goes the empty.
const PUMP_BACK := 0.42
const BOLT_BACK := 0.46
const RIGHT_REST := Vector3(0.0, -0.055, 0.035)
const RIGHT_TURN := Vector3(0.593, 0.384, 0.0)
## The same with a melee weapon: closer to its own line, so that the back of the
## handle stays inside the fist.
const FIST_REST := Vector3(0.0, -0.03, 0.02)
const FIST_TURN := Vector3(0.35, 0.3, 0.0)


func set_weapon(p_def: WeaponDef) -> void:
	if p_def.id == _weapon_id and p_def.mods == _mods:
		return
	_weapon_id = p_def.id
	_mods = p_def.mods
	def = p_def
	if gun:
		gun.queue_free()
	_frag = def.is_grenade()
	# A grenade is drawn in the throwing hand, not where a gun would be.
	gun = GunBuilder.build(def) if not _frag else Node3D.new()
	add_child(gun)
	_slide = gun.get_node_or_null("Slide") as Node3D
	_slide_t = 0.0
	_muzzle = gun.get_node_or_null("Muzzle") as Node3D
	_under_muzzle = gun.get_node_or_null("UnderMuzzle") as Node3D
	_under = 0.0
	firing = def
	_pump = gun.get_node_or_null("UnderPump" if def.under != null else "Pump") as Node3D
	_pump_rest = _pump.position if _pump else Vector3.ZERO
	_worked = 0.0
	_throws = false
	_bolt = gun.get_node_or_null("Bolt") as Node3D
	_bolt_rest = _bolt.position if _bolt else Vector3.ZERO
	_melee = def.is_melee()
	_swing_t = 0.0
	_sight_height = gun.get_meta("sight_height", def.body_size.y)
	# Aiming puts the sight line on the camera axis.
	_ads_pos = Vector3(0.0, -_sight_height, -eye_distance(def))
	_build_arms()
	_reload = null
	if gun.get_node_or_null("Mag") != null and _left_arm != null:
		_reload = ReloadMotion.new(def, gun, _left_rest, _left_rest_rot)
		_reload.rest()
		_last_reload_p = 0.0
	_build_flash()
	_no_shadows(gun)
	_kick_pos.reset()
	_kick_rot.reset()


## From the eye to the grip with the sights up.
static func eye_distance(p_def: WeaponDef) -> float:
	if p_def.stock_length <= 0.0:
		return EYE_HAND
	return EYE_BREAK if p_def.mag_kind() == WeaponDef.MAG_BREAK else EYE_STOCK


func _build_arms() -> void:
	if _frag:
		_left_arm = null
		_right_arm = null
		return
	var cloth := CharacterModel.sleeve_material()
	# Right arm: from the grip back towards the shoulder.
	_right_arm = Node3D.new()
	_right_arm.position = FIST_REST if _melee else RIGHT_REST
	_right_arm.rotation = FIST_TURN if _melee else RIGHT_TURN
	_arm_mesh(_right_arm, cloth, 1.0 if _melee else 0.75, _melee)
	gun.add_child(_right_arm)
	if _melee:
		_left_arm = null # the other hand stays out of it
		return
	# Left arm: under the handguard, or cupping the grip on a pistol.
	_left_arm = Node3D.new()
	_left_rest = gun.get_meta("support", Vector3(-0.03, -0.07, 0.03))
	_left_rest_rot = Vector3(deg_to_rad(21.0), deg_to_rad(-27.0), 0.0)
	if def.stock_length <= 0.0:
		_left_rest_rot = Vector3(deg_to_rad(30.0), deg_to_rad(-30.0), 0.0)
	if (def.grip == null or def.grip.shape == GunBuilder.BIPOD) and _left_rest.z < -SUPPORT_REACH and _pump == null:
		# Too far: come up from underneath just ahead of the magazine.
		var ahead := -0.2
		var mag := gun.get_node_or_null("Mag") as Node3D
		if mag != null:
			ahead = minf(ahead, mag.position.z - def.mag_dims.z * 0.5 - 0.075)
		_left_rest = Vector3(-0.008, -0.045, maxf(ahead, -SUPPORT_REACH))
		_left_rest_rot = Vector3(deg_to_rad(48.0), deg_to_rad(-30.0), 0.0)
	_left_arm.position = _left_rest
	_left_arm.rotation = _left_rest_rot
	_arm_mesh(_left_arm, cloth, 1.0)
	gun.add_child(_left_arm)


## An arm like the figure's: one rounded block, long enough to run off the
## bottom of the screen. It holds things with its end: a gun lies on top of it,
## a knife is in the middle of it.
func _arm_mesh(arm: Node3D, cloth: Material, length: float, around := false) -> void:
	var block := MeshInstance3D.new()
	block.mesh = RoundMesh.box(Vector3(ARM, ARM, length), ARM * CharacterModel.ARM_ROUNDING)
	block.material_override = cloth
	block.position = Vector3(0.0, 0.0 if around else ARM_TOP - ARM * 0.5, length * 0.5 - 0.055)
	arm.add_child(block)


static var _flash_mat: StandardMaterial3D


## One shared material for every first-person muzzle flash.
static func flash_material() -> StandardMaterial3D:
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.albedo_color = Color(1.0, 0.84, 0.5)
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return _flash_mat


func _build_flash() -> void:
	flash = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.1, 0.1, 0.16)
	flash.mesh = mesh
	flash.material_override = flash_material()
	flash.visible = false
	if _muzzle:
		flash.position = _muzzle.position + Vector3(0.0, 0.0, -0.07)
	gun.add_child(flash)


func _no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_shadows(child)


func muzzle_position() -> Vector3:
	var from := _under_muzzle if firing != def and _under_muzzle else _muzzle
	return from.global_position if from else global_position


## A shot was fired this tick. `share` is how much of the kick gets through.
func on_shot(aim_t: float, share := 1.0) -> void:
	if def == null:
		return
	if _melee:
		_swing_t = SWING_TIME # it lands now
		return
	var ads := lerpf(1.0, 0.55, aim_t) * share
	var w := TAU * _kick_pos.frequency
	_kick_pos.impulse(Vector3(_rng.randf_range(-0.25, 0.25), 0.2, 1.0) * firing.kick_back * w * 1.5 * ads)
	var wr := TAU * _kick_rot.frequency
	_kick_rot.impulse(Vector3(deg_to_rad(firing.kick_up), deg_to_rad(firing.kick_up) * _rng.randf_range(-0.35, 0.35),
			deg_to_rad(firing.kick_up) * _rng.randf_range(-0.6, 0.6)) * wr * 1.4 * ads)
	_slide_t = SLIDE_TIME
	_throws = firing.action == 0
	if firing.suppressed:
		return
	var from := _under_muzzle if firing != def and _under_muzzle else _muzzle
	if from:
		flash.position = from.position + Vector3(0.0, 0.0, -0.07)
	_flash_t = 0.045
	flash.visible = true
	flash.rotation.z = _rng.randf() * TAU
	var s := _rng.randf_range(0.8, 1.35)
	flash.scale = Vector3(s, s, s)


## The player landed at `speed` m/s downwards.
func on_land(speed: float) -> void:
	_land.impulse(Vector3(0.0, -clampf(speed, 0.0, 14.0) * 0.045, 0.0))


func on_jump() -> void:
	_land.impulse(Vector3(0.0, -0.12, 0.0))


## The player pointed at something. A hand that is busy stays where it is.
func on_spot(st: PlayerState) -> void:
	if st.reload_left <= 0.0 and not st.hands_full() and st.mantle_left <= 0.0:
		_point_t = POINT_TIME
		_point_off = 0.0


func reset_motion() -> void:
	_point_t = 0.0
	_sway.reset()
	_drift.reset()
	_kick_pos.reset()
	_kick_rot.reset()
	_land.reset()
	_lower = 0.0
	_vault = 0.0


## Where a step `phase` has carried the gun at a walk: across and down, once
## each for every time the view goes (ViewRig.bob_offset), just behind it.
static func bob_offset(phase: float) -> Vector3:
	var s := sin(phase - BOB_BEHIND)
	return Vector3(s * 0.0052, 0.003 - s * s * 0.006, 0.0)


## `local_vel` is velocity in view space: x right, y up, z back. `stride` is
## the phase of the walk, which the view bobs to as well.
func update(delta: float, st: PlayerState, mouse: Vector2, local_vel: Vector3, stride := 0.0) -> void:
	if st.weapon_id() != _weapon_id or st.weapon_mods() != _mods:
		set_weapon(st.held_def())
	firing = st.def()
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			flash.visible = false

	var aim := st.aim_t * st.aim_t * (3.0 - 2.0 * st.aim_t)
	var sprint := st.sprint_t * st.sprint_t * (3.0 - 2.0 * st.sprint_t)
	var calm := 1.0 - 0.82 * aim # most motion is damped while aiming
	# The hands go over to a grenade and stay on it until it is on its way.
	var at_it := st.pin_left > 0.0 or st.cook > 0 or st.throw_left > WeaponSim.THROW_RELEASE
	_busy = move_toward(_busy, 1.0 if at_it else 0.0, delta * (8.0 if at_it else 4.5))
	var busy := smoothstep(0.0, 1.0, _busy)
	if _frag:
		sprint *= 1.0 - busy

	# --- sway: mouse movement throws the gun, the spring brings it back
	var throw := Vector3(-mouse.y, -mouse.x, -mouse.x * 1.4) * 0.0105 * calm
	_sway.impulse(throw.limit_length(1.6))
	_sway.step(delta)

	# --- drift: trail the movement direction
	_drift.target = Vector3(-local_vel.x * 0.0042, -local_vel.y * 0.0038, -local_vel.z * 0.0032).limit_length(0.045) * calm
	_drift.step(delta)

	# --- bob: goes by the steps taken, so it can never slide out of step
	var hspeed := Vector2(local_vel.x, local_vel.z).length()
	var want_bob := clampf(hspeed / PlayerMotor.WALK_SPEED, 0.0, 1.6) if st.on_floor and not st.sliding else 0.0
	if st.climbing:
		want_bob = clampf(absf(local_vel.y) / PlayerMotor.CLIMB_SPEED, 0.0, 1.6)
	_bob_amount = lerpf(_bob_amount, want_bob, minf(delta * 9.0, 1.0))
	var bob_scale := _bob_amount * calm * (1.0 + sprint * 1.5) * (3.0 if st.prone else 1.0) # a crawl is slow but rocks
	var bob := bob_offset(stride) * bob_scale

	_kick_pos.step(delta)
	_kick_rot.step(delta)
	_land.step(delta)

	# --- poses
	var pos := HIP_POS.lerp(_ads_pos, aim)
	var rot := Vector3(0.0, deg_to_rad(1.5) * (1.0 - aim), 0.0)
	if _frag:
		# From here on these are how far the hand is from where it holds it.
		pos = Vector3.ZERO
		rot = Vector3.ZERO

	# Sprint: gun swings across the body and down.
	pos += Vector3(-0.06, -0.075, 0.06) * sprint
	rot += Vector3(deg_to_rad(-24.0), deg_to_rad(42.0), deg_to_rad(14.0)) * sprint

	# Over to what is under the gun: that comes up nearer to the middle.
	_under = move_toward(_under, 1.0 if st.under else 0.0, delta / WeaponSim.UNDER_TIME)
	var over := smoothstep(0.0, 1.0, _under) * (1.0 - aim) * (1.0 - sprint)
	pos += Vector3(-0.025, 0.035, 0.03) * over
	rot += Vector3(deg_to_rad(2.0), deg_to_rad(1.5), deg_to_rad(7.0)) * over
	pos.y -= 0.03 * sin(PI * _under)

	# Equip: comes up from below the screen.
	if st.equip_left > 0.0 and def.equip_time > 0.0 and _under <= 0.0 and not st.under:
		var e := clampf(st.equip_left / def.equip_time, 0.0, 1.0)
		e = e * e
		pos.y -= 0.26 * e
		rot.x -= 0.95 * e
		rot.z += 0.3 * e

	# Hauling up a wall: hands are busy, drop the gun out of view.
	var vaulting := st.mantle_left > 0.0 and st.vaulting
	_lower = lerpf(_lower, 1.0 if st.mantle_left > 0.0 and not vaulting else 0.0, minf(delta * 14.0, 1.0))
	pos.y -= 0.2 * _lower
	rot.x -= 0.7 * _lower

	# Vault: one hand goes down on the ledge, the other tucks the gun in
	# against the chest, muzzle up.
	_vault = lerpf(_vault, 1.0 if vaulting else 0.0, minf(delta * (17.0 if vaulting else 9.0), 1.0))
	pos += Vector3(0.0, -0.035, 0.09) * _vault
	rot += Vector3(deg_to_rad(30.0), deg_to_rad(26.0), deg_to_rad(-20.0)) * _vault
	if vaulting and (_frag or not at_it):
		_pose_vault(1.0 - st.mantle_left / PlayerMotor.vault_duration(st))
	elif _vault_arm != null:
		_vault_arm.visible = false

	# Slide: tilt the gun over.
	_sliding = lerpf(_sliding, 1.0 if st.sliding else 0.0, minf(delta * 10.0, 1.0))
	rot.z += deg_to_rad(16.0) * _sliding * (1.0 - aim * 0.6)
	pos.y -= 0.012 * _sliding

	_lying = move_toward(_lying, 1.0 if st.lying() else 0.0, delta * 3.5)
	GunBuilder.pose_bipod(gun, smoothstep(0.0, 1.0, _lying))
	GunBuilder.pose_ladder(gun, smoothstep(0.2, 0.9, st.aim_t))

	_slide_t = maxf(_slide_t - delta, 0.0)
	_hold_pos = Vector3.ZERO
	_hold_rot = Vector3.ZERO
	_pose_hands(st, delta)
	var close := lerpf(1.0, minf(-_ads_pos.z / EYE_TUNED, 1.0), aim)
	pos += _hold_pos * close
	rot += _hold_rot
	if _left_arm != null:
		_left_arm.visible = _vault < 0.25

	if _melee:
		# Held to the right, standing up beside the crosshair and not in front of
		# it; a swing cuts across the view.
		pos += Vector3(0.08, -0.02, 0.06)
		rot += Vector3(deg_to_rad(34.0), deg_to_rad(10.0), deg_to_rad(-12.0)) * (1.0 - sprint)
		var chops := def.blade >= WeaponDef.BLADE_HATCHET
		if chops:
			# Heavy at the far end, so that is up.
			rot += Vector3(deg_to_rad(20.0), 0.0, 0.0) * (1.0 - sprint)
		# Something that takes a moment to land is drawn back first.
		if def.windup > 0.0 and st.cooldown > _last_cooldown + 0.05:
			_swing_t = SWING_TIME + def.windup
		_last_cooldown = st.cooldown
		_right_arm.rotation = FIST_TURN
		if _swing_t > 0.0:
			_swing_t = maxf(_swing_t - delta, 0.0)
			var back := smoothstep(0.0, 1.0, 1.0 - (_swing_t - SWING_TIME) / def.windup) if _swing_t > SWING_TIME else 0.0
			var u := clampf(1.0 - _swing_t / SWING_TIME, 0.0, 1.0)
			var out := sin(u * PI)
			if def.windup > 0.0 and _swing_t <= SWING_TIME:
				back = 1.0 - smoothstep(0.0, 0.3, u)
			if chops:
				# Up over the shoulder and down through the middle of the view.
				var down := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.55, 1.0, u))
				pos += Vector3(0.0, 0.15, 0.06) * back + Vector3(-0.17, -0.02, -0.24) * down
				rot += Vector3(0.7, 0.1, -0.1) * back + Vector3(-0.72, 0.1, 0.12) * down
			elif def.blade == WeaponDef.BLADE_SPIKE:
				# Straight in and straight out again.
				var thrust := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.4, 1.0, u))
				pos += Vector3(-0.17, 0.05, -0.3) * thrust
				rot += Vector3(-0.2, -0.05, 0.25) * thrust
			else:
				var across := smoothstep(0.05, 0.6, u) * out
				pos += Vector3(0.09, 0.03, 0.06) * back + Vector3(-0.3 * across + 0.05 * out, 0.05 * out, -0.2 * out)
				rot += Vector3(0.0, -0.45, -0.2) * back + Vector3(-0.61 * out, 1.32 * across, 0.9 * across)
				# Most of that is the wrist, or the elbow would come into view.
				_right_arm.rotation.y -= 0.8 * across

	# A grenade from behind the gun: that goes down while both hands are on it.
	if not _frag:
		pos += Vector3(0.05, -0.3, 0.05) * busy
		rot += Vector3(-0.5, -0.2, 0.3) * busy

	# A quick swing: the gun goes aside in one hand while the other has the knife.
	if st.stab_left > 0.0:
		var blade := WeaponDB.get_def(st.melee)
		var u := 1.0 - st.stab_left / blade.quick
		var aside := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.5, 1.0, u))
		pos += Vector3(0.07, -0.1, 0.04) * aside
		rot += Vector3(-0.12, -0.32, -0.4) * aside
		if _left_arm != null:
			_left_arm.visible = u > 0.7
		_pose_stab(blade, blade.quick - st.stab_left)
	elif _stab_arm != null:
		_stab_arm.visible = false

	var carried := _drift.pos + bob + Vector3(0.0, _land.pos.y, 0.0)
	pos += (carried + Vector3(_kick_pos.pos.x, _kick_pos.pos.y, _kick_pos.pos.z)) * close
	rot += Vector3(_sway.pos.x, _sway.pos.y, _sway.pos.z) * 0.05
	rot += Vector3(_kick_rot.pos.x, _kick_rot.pos.y, _kick_rot.pos.z)
	rot.x += _land.pos.y * 0.9
	rot.z += -local_vel.x * 0.011 * calm + sin(stride - BOB_BEHIND) * 0.012 * bob_scale

	# Pointing takes the other hand off the gun, which sinks a little.
	var away := 0.0
	if _point_t > 0.0:
		_point_t = maxf(_point_t - delta, 0.0)
		_point_off = move_toward(_point_off, 1.0 if st.reload_left > 0.0 else 0.0, delta * 8.0)
		if st.hands_full() or st.mantle_left > 0.0 or _point_off >= 1.0:
			_point_t = 0.0
		var u := 1.0 - _point_t / POINT_TIME
		away = smoothstep(0.0, 0.24, u) * (1.0 - smoothstep(0.7, 1.0, u)) * (1.0 - _point_off)
		pos += Vector3(0.012, -0.014, 0.01) * away * (1.0 - aim)
		rot += Vector3(-0.02, -0.03, -0.06) * away * (1.0 - aim)

	if _frag:
		_pose_grenade(st, delta, pos, rot)
		pos = HIP_POS
		rot = Vector3.ZERO
	elif st.throwing() or _pin_u > 0.0:
		_pose_grenade(st, delta, carried, Vector3(_sway.pos.x, _sway.pos.y, _sway.pos.z) * 0.05)
	elif _throw_arm != null:
		_throw_arm.visible = false
	position = pos
	rotation = rot
	if _throws:
		_throws = false
		var port := gun.get_node_or_null("UnderPort" if firing != def else "Port") as Node3D
		if port != null and firing.throws_cases():
			case_thrown.emit(firing, port.global_transform)

	# Through a scope you see the scope picture, not the gun.
	var scoped := def.sight != null and def.sight.scope_overlay
	scope_t = smoothstep(0.78, 0.97, st.aim_t) if scoped and st.reload_left <= 0.0 else 0.0
	gun.visible = scope_t < 0.5
	if _point_t > 0.0 and gun.visible:
		_pose_point(1.0 - _point_t / POINT_TIME, away)
	elif _point_arm != null:
		_point_arm.visible = false


## Put away anything that is not the gun itself.
func stow() -> void:
	if _throw_arm != null:
		_throw_arm.visible = false
	if _pin_arm != null:
		_pin_arm.visible = false
	_pin_u = 0.0
	_busy = 0.0
	if _vault_arm != null:
		_vault_arm.visible = false
	if _stab_arm != null:
		_stab_arm.visible = false
	if _point_arm != null:
		_point_arm.visible = false


## Pointing: the hand comes off the gun and up, swings forward and down until it
## points ahead, and goes back. All of it stays in the bottom half of the screen,
## with no more than two thirds of an arm as long as the figure's in view, at any
## field of view. `u` runs 0 to 1; `away` is how far the hand is from its hold.
func _pose_point(u: float, away: float) -> void:
	if _point_arm == null:
		_point_arm = Node3D.new()
		_arm_mesh(_point_arm, CharacterModel.sleeve_material(), 1.0)
		get_parent().add_child(_point_arm)
		_no_shadows(_point_arm)
	var hand := ReloadMotion.track(u, [0.0, Vector3(-0.27, -0.34, -0.4), 0.22, Vector3(-0.24, -0.15, -0.43), 0.28, Vector3(-0.24, -0.145, -0.43), 0.44, Vector3(-0.1, -0.255, -0.57), 0.56, Vector3(-0.1, -0.235, -0.57)])
	var turn := ReloadMotion.track(u, [0.0, Vector3(1.0, -0.2, 0.0), 0.22, Vector3(1.3, -0.12, 0.1), 0.28, Vector3(1.33, -0.12, 0.1), 0.44, Vector3(0.16, -0.36, 0.0), 0.56, Vector3(0.24, -0.36, 0.0)])
	var there := Transform3D(Basis.from_euler(turn), hand)
	# From its hold on the gun, wherever that is now, or from below with a knife out.
	var hold := Transform3D(Basis.from_euler(Vector3(0.9, -0.3, 0.0)), Vector3(-0.3, -0.62, -0.4))
	if _left_arm != null:
		hold = transform * gun.transform * _left_arm.transform
		_left_arm.visible = false
	var at := hold.interpolate_with(there, away)
	# A wide view would show more of it, so it is drawn that much nearer.
	var view := tan(deg_to_rad(80.0) * 0.5) / tan(deg_to_rad((get_parent() as Camera3D).fov) * 0.5)
	var near := lerpf(1.0, clampf(view, 0.3, 1.35), away)
	_point_arm.transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, near)), Vector3.ZERO) * at
	_point_arm.visible = true


## The melee weapon in the left hand, held as the right one holds it when it is
## drawn. A knife's cut has landed by the time it is seen, so it starts on the
## way across from the left, and drops out of view; what takes longer to land is
## seen going up first. `t` is the seconds since the key was pressed.
func _pose_stab(blade: WeaponDef, t: float) -> void:
	if _stab_arm == null or _stab_def != blade:
		if _stab_arm != null:
			_stab_arm.queue_free()
		_stab_def = blade
		_stab_arm = GunBuilder.build(blade)
		var arm := Node3D.new()
		arm.position = FIST_REST
		arm.rotation = FIST_TURN * Vector3(1.0, -1.0, 1.0)
		_arm_mesh(arm, CharacterModel.sleeve_material(), 1.1, true)
		_stab_arm.add_child(arm)
		get_parent().add_child(_stab_arm)
		_no_shadows(_stab_arm)
	var chops := blade.blade >= WeaponDef.BLADE_HATCHET
	var ready := Vector3(-0.2, -0.05, -0.5) if chops else Vector3(-0.27, -0.2, -0.5)
	var ready_turn := Vector3(1.25, -0.1, 0.1) if chops else Vector3(0.2, 0.25, 0.1)
	_stab_arm.visible = t < blade.windup + 0.49
	if t < blade.windup:
		var up := smoothstep(0.0, 0.8, t / blade.windup)
		_stab_arm.position = Vector3(-0.28, -0.6, -0.38).lerp(ready, up)
		_stab_arm.rotation = Vector3(0.7, 0.0, 0.0).lerp(ready_turn, up)
		return
	t -= blade.windup
	if chops:
		_stab_arm.position = ReloadMotion.track(t, [0.0, ready, 0.12, Vector3(-0.03, -0.13, -0.66), 0.22, Vector3(-0.02, -0.17, -0.62), 0.49, Vector3(-0.16, -0.62, -0.35)])
		_stab_arm.rotation = ReloadMotion.track(t, [0.0, ready_turn, 0.12, Vector3(0.32, -0.12, -0.1), 0.22, Vector3(0.2, -0.12, -0.1), 0.49, Vector3(0.1, -0.3, 0.0)])
		return
	_stab_arm.position = ReloadMotion.track(t, [0.0, ready, 0.14, Vector3(0.05, -0.12, -0.64), 0.224, Vector3(0.08, -0.15, -0.6), 0.49, Vector3(-0.16, -0.6, -0.35)])
	_stab_arm.rotation = ReloadMotion.track(t, [0.0, ready_turn, 0.14, Vector3(0.14, -0.72, -0.3), 0.224, Vector3(0.14, -0.8, -0.3), 0.49, Vector3(0.3, -0.5, -0.2)])


## The hand planted on a ledge: it comes in from the left, takes the weight,
## and is left behind as the body goes over it. `u` runs 0 to 1.
func _pose_vault(u: float) -> void:
	if _vault_arm == null:
		_vault_arm = Node3D.new()
		_arm_mesh(_vault_arm, CharacterModel.sleeve_material(), 0.7)
		get_parent().add_child(_vault_arm)
		_no_shadows(_vault_arm)
	_vault_arm.visible = true
	_vault_arm.position = ReloadMotion.track(u, [0.0, Vector3(-0.26, -0.46, -0.42), 0.24, Vector3(-0.2, -0.27, -0.66), 0.36, Vector3(-0.2, -0.29, -0.6), 0.72, Vector3(-0.27, -0.4, -0.22), 1.0, Vector3(-0.32, -0.75, 0.0)])
	_vault_arm.rotation = ReloadMotion.track(u, [0.0, Vector3(0.7, -0.35, 0.0), 0.24, Vector3(0.24, -0.3, 0.12), 0.72, Vector3(0.0, -0.2, 0.2), 1.0, Vector3(0.0, -0.2, 0.2)])


## Where the throwing hand is, and which way its arm goes, as the left hand does
## it: out of view, holding a grenade that is what is in hand, and with the pin
## out, ready to throw.
const NADE_AWAY := [Vector3(-0.3, -0.5, -0.32), Vector3(0.95, -0.45, 0.0)]
const NADE_IDLE := [Vector3(-0.21, -0.245, -0.5), Vector3(0.55, -0.4, 0.0)]
const NADE_HELD := [Vector3(-0.13, -0.165, -0.5), Vector3(0.8, -0.42, 0.0)]
## The pin in the hand that pulled it: on the near side, so that the hand is behind it.
const PIN_TURN := Vector3(0.5, 1.25, 0.0)
const PIN_HOLD := Vector3(-0.075, 0.045, -0.088)


func _build_grenade(nade: WeaponDef) -> void:
	for old: Node3D in [_throw_arm, _pin_arm]:
		if old != null:
			old.queue_free()
	_nade = nade
	_throw_side = 0.0
	var cloth := CharacterModel.sleeve_material()
	_throw_arm = Node3D.new()
	_arm_mesh(_throw_arm, cloth, 0.8)
	_throw_grenade = GunBuilder.grenade(nade, true)
	_throw_grenade.position = Vector3(0.0, 0.085, -0.015)
	_throw_arm.add_child(_throw_grenade)
	_pin = _throw_grenade.get_node_or_null("Pin")
	_rag = _throw_grenade.get_node_or_null("Flame")
	_pin_arm = Node3D.new()
	_arm_mesh(_pin_arm, cloth, 0.8)
	_pulled = GunBuilder.grenade_pin(nade)
	_pulled.rotation.y = PI * 0.5
	_pin_arm.add_child(_pulled)
	for arm: Node3D in [_throw_arm, _pin_arm]:
		get_parent().add_child(arm)
		_no_shadows(arm)


## Both hands at a grenade. Behind a gun it is the left that has it, as in
## `throw()` on the figure; one that is what is in hand is in the right. The
## other hand takes the pin by its ring, pulls it out and leaves with it, which
## nobody but its owner sees. `off` and `tilt` move all of it.
func _pose_grenade(st: PlayerState, delta: float, off: Vector3, tilt: Vector3) -> void:
	if _nade == null or _nade.id != st.nade:
		_build_grenade(WeaponDB.get_def(st.nade))
	var side := 1.0 if _frag else -1.0
	if side != _throw_side:
		_throw_side = side
		# The ring faces the hand that pulls it.
		_throw_grenade.rotation.y = 0.0 if _frag else PI
		_pulled.position = PIN_HOLD * Vector3(-side, 1.0, 1.0)
	# The state moves in ticks; the hands should not.
	var timer := st.pin_left + st.throw_left
	_timer_age = 0.0 if timer != _timer else _timer_age + delta
	_timer = timer
	var left := maxf(timer - minf(_timer_age, NetConfig.TICK_DT), 0.0)
	var pose := NADE_IDLE if _frag else NADE_AWAY
	var hand: Vector3 = pose[0]
	var turn: Vector3 = pose[1]
	var there: Vector3 = NADE_HELD[0]
	var there_turn: Vector3 = NADE_HELD[1]
	var shown := _frag
	if st.throw_left > 0.0:
		var u := 1.0 - left / WeaponSim.THROW_TIME
		var release := 1.0 - WeaponSim.THROW_RELEASE / WeaponSim.THROW_TIME
		shown = u < 1.0
		hand = ReloadMotion.track(u, [0.0, there, release * 0.45, Vector3(-0.17, -0.09, -0.4), release, Vector3(-0.08, -0.01, -0.74), 0.8, Vector3(-0.03, -0.72, -0.55)])
		turn = ReloadMotion.track(u, [0.0, there_turn, release * 0.45, Vector3(0.95, -0.4, 0.0), release, Vector3(0.55, -0.42, 0.0), 0.8, Vector3(1.0, -0.35, 0.0)])
		_throw_grenade.visible = st.throw_left > WeaponSim.THROW_RELEASE and st.cook > 0
	elif st.cook > 0:
		shown = true
		hand = there
		turn = there_turn
		_throw_grenade.visible = true
	elif st.pin_left > 0.0:
		shown = true
		_pin_u = 1.0 - left / WeaponSim.PIN_TIME
		# It gives a little as the pin comes free.
		var up := smoothstep(0.0, 0.45, _pin_u)
		hand = hand.lerp(there, up) + Vector3(-0.014, 0.0, 0.0) * smoothstep(0.6, 1.0, _pin_u)
		turn = turn.lerp(there_turn, up)
		_throw_grenade.visible = true
	else:
		_throw_grenade.visible = _frag and st.grenades > 0
	if st.pin_left <= 0.0 and _pin_u > 0.0:
		_pin_u = maxf(_pin_u, 1.0) + delta / 0.24
		if _pin_u >= 2.0:
			_pin_u = 0.0
	var flip := Vector3(-side, 1.0, 1.0)
	var spin := Vector3(1.0, -side, -side)
	_throw_arm.visible = shown
	_throw_arm.position = hand * flip + off
	_throw_arm.rotation = turn * spin + tilt
	# The pin is in one hand or the other. With a bottle that hand has a lighter.
	var lit := st.cook > 0 or st.throw_left > 0.0 or _pin_u >= 0.55
	if _pin != null:
		_pin.visible = not lit
	if _rag != null:
		_rag.visible = lit
	_pin_arm.visible = _pin_u > 0.0
	_pulled.visible = lit or _pin == null
	if _pin_u > 0.0:
		var other_turn := ReloadMotion.track(_pin_u, [0.0, Vector3(0.75, 0.85, 0.0), 0.5, PIN_TURN, 1.0, PIN_TURN, 2.0, Vector3(0.85, 0.7, 0.0)])
		# Where the hand has to be for its fingers to meet the ring: worked out as
		# the left hand holds the grenade, like all the numbers here.
		var held := Transform3D(Basis.from_euler(there_turn), there)
		var at := GunBuilder.pin_at(_nade)
		var pin := held * (_throw_grenade.position + Vector3(-at.x, at.y, 0.0))
		var ring := pin - Basis.from_euler(PIN_TURN) * PIN_HOLD
		var other := ReloadMotion.track(_pin_u, [0.0, Vector3(0.5, -0.55, -0.36), 0.5, ring, 0.6, ring, 1.0, ring + Vector3(0.045, 0.008, 0.006), 1.35, ring + Vector3(0.17, 0.0, 0.05), 2.0, Vector3(0.6, -0.62, -0.3)])
		_pin_arm.position = other * flip + off
		_pin_arm.rotation = other_turn * spin + tilt


## How the hands' work moves the whole gun this frame.
var _hold_pos := Vector3.ZERO
var _hold_rot := Vector3.ZERO

## Reloading, and working a bolt or pump between shots. All of it follows
## timers in the simulated state (see ReloadMotion).
func _pose_hands(st: PlayerState, delta: float) -> void:
	if _reload == null:
		return
	# The last round may be in the chamber, with nothing left in the magazine.
	_reload.loaded = (st.ammo_b if st.slot == 1 else st.ammo_a) > int(def.chambered)
	if st.reload_left <= 0.0 or firing.reload_time <= 0.0:
		if _last_reload_p > 0.0:
			_reload.break_off()
		_last_reload_p = 0.0
		_reload.rest()
		_reload.ease_in(delta)
		_hold_pos = _reload.gun_pos
		_hold_rot = _reload.gun_rot
		_apply_hand()
		var cycle := -1.0
		if firing.action != 0 and st.cooldown > 0.0 and st.ammo() > 0 and st.equip_left <= 0.0:
			var interval := firing.shot_interval()
			var span := minf(cycle_seconds(firing) / interval, 0.95 - CYCLE_START)
			cycle = (1.0 - st.cooldown / interval - CYCLE_START) / span
		_work_action(cycle)
		if _slide != null:
			# Back with the shot and home again; it stays back on an empty gun.
			var u := 1.0 - _slide_t / SLIDE_TIME
			var back := 1.0 if st.ammo() == 0 and not st.under else smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.4, 1.0, u)) if _slide_t > 0.0 else 0.0
			_slide.position.z += back * float(gun.get_meta("slide_travel", 0.0))
		return
	var p := WeaponSim.reload_progress(st, firing)
	# A reload from empty ends with a round being chambered. With one still in
	# there it just settles.
	var chambering := WeaponSim.reload_chambers(st)
	var shells := st.load_count
	if _last_reload_p > 0.0 and shells != _last_count:
		# Cut short by the trigger, so further along all at once.
		_reload.break_off()
		_last_reload_p = p
	_last_count = shells
	if firing != def:
		_reload.pose_under(p)
	else:
		_reload.pose(p, chambering, shells)
	_reload.ease_in(delta)
	_hold_pos = _reload.gun_pos
	_hold_rot = _reload.gun_rot
	_apply_hand()
	var from := ReloadMotion.worked_at(firing, shells)
	_work_action((p - from) / (0.99 - from) if chambering and firing.action != 0 else -1.0)
	# Whatever makes a noise also gives the gun a knock.
	for cue: Array in ReloadMotion.cues(firing, chambering, shells):
		if _last_reload_p < cue[0] and p >= cue[0]:
			_kick_pos.impulse(Vector3(0.0, 0.8, 0.35) * cue[3])
			_kick_rot.impulse(Vector3(1.1, 0.0, 0.7) * cue[3])
	_last_reload_p = p


func _apply_hand() -> void:
	if _left_arm != null:
		_left_arm.position = _reload.hand
		_left_arm.rotation = _reload.hand_rot
	if _right_arm != null:
		_right_arm.position = RIGHT_REST + _reload.fist.origin
		_right_arm.basis = _reload.fist.basis * Basis.from_euler(RIGHT_TURN)
		if _under > 0.0:
			var mag := gun.get_node_or_null("Mag") as Node3D
			var by := smoothstep(0.0, 1.0, _under) * (1.0 - _reload.regrip)
			_right_arm.position = _right_arm.position.lerp(BY_MAG + Vector3(0.0, 0.0, mag.position.z if mag else 0.0), by)
			_right_arm.rotation = _right_arm.rotation.lerp(BY_MAG_TURN, by)


## How long it takes to work the bolt or the pump of `def`. A bolt as big as a
## wrist takes longer.
static func cycle_seconds(def: WeaponDef) -> float:
	match def.action:
		WeaponDef.ACTION_BOLT:
			return 1.1 if def.shot_interval() > 1.6 else 0.62
		WeaponDef.ACTION_PUMP:
			return 0.4
	return 0.0


## How long after a shot the empty comes out of `def`, in seconds.
static func throws_after(def: WeaponDef) -> float:
	if def.action == 0:
		return 0.0
	var back := BOLT_BACK if def.action == WeaponDef.ACTION_BOLT else PUMP_BACK
	if def.mag_size == 1:
		# It is only worked with the next one in.
		var from := ReloadMotion.worked_at(def)
		return def.shot_interval() + def.reload_time * (from + back * (0.99 - from))
	return CYCLE_START * def.shot_interval() + back * minf(cycle_seconds(def), (0.95 - CYCLE_START) * def.shot_interval())


## Work a pump or a bolt. `t` runs 0..1 through the motion; outside that the
## parts sit at rest.
func _work_action(t: float) -> void:
	var active := t > 0.0 and t < 1.0
	var back_at := BOLT_BACK if _bolt != null else PUMP_BACK
	if active and _worked > 0.0 and _worked < back_at and t >= back_at:
		_throws = true
	_worked = t if active else 0.0
	if _pump != null:
		# Back, then forward again, with the hand that holds it.
		var pull := smoothstep(0.0, PUMP_BACK, t) * (1.0 - smoothstep(0.55, 0.97, t)) if active else 0.0
		var back := Vector3(0.0, 0.0, 0.085 * pull)
		_pump.position = _pump_rest + back
		if _left_arm and active:
			_left_arm.position += back
		_hold_rot += Vector3(deg_to_rad(4.0), 0.0, deg_to_rad(-5.0)) * pull
		_hold_pos += Vector3(0.0, -0.008, 0.014) * pull
	if _bolt != null:
		# The hand leaves the trigger for the knob: up, back, forward, down.
		var lift := smoothstep(0.12, 0.26, t) * (1.0 - smoothstep(0.76, 0.88, t)) if active else 0.0
		var pull := smoothstep(0.26, 0.46, t) * (1.0 - smoothstep(0.56, 0.76, t)) if active else 0.0
		_bolt.position = _bolt_rest + Vector3(0.0, 0.0, 0.088 * pull)
		_bolt.rotation.z = 1.05 * lift
		var there := smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.88, 1.0, t)) if active else 0.0
		var knob := Vector3(def.body_size.y * 0.27 + 0.05, -0.036, 0.03)
		var grip := _bolt.position + Basis(Vector3.BACK, _bolt.rotation.z) * knob + Vector3(0.02, -0.01, 0.045)
		_right_arm.position = RIGHT_REST.lerp(grip, there)
		_right_arm.rotation = RIGHT_TURN.lerp(Vector3(0.5, 0.62, 0.0), there)
		_hold_rot += Vector3(deg_to_rad(5.0) * pull, deg_to_rad(3.0) * lift, deg_to_rad(9.0) * lift)
		_hold_pos += Vector3(-0.012 * there, -0.014 * lift, 0.018 * pull)
