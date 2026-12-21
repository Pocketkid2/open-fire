class_name Viewmodel
extends Node3D
## The first-person weapon. Nothing here is a canned animation: the pose is
## rebuilt every frame from the player's state and a handful of springs.
##
##   sway      the gun lags behind mouse movement, then catches up
##   drift     it trails the direction you are moving and rolls into strafes
##   bob       a walk cycle driven by distance actually covered
##   kick      each shot punches the gun back and up, and it springs home
##   landing   hitting the ground dips it
##   poses     hip, aim-down-sights, sprint, equip, reload, mantle and slide
##             are blended by timers that live in the simulated player state
##
## Because the blend weights come from simulated state, the weapon motion is
## always exactly in step with what the game rules say is happening.

const HIP_POS := Vector3(0.18, -0.19, -0.5)

var def: WeaponDef
var gun: Node3D
var flash: MeshInstance3D

var _weapon_id := -1
var _mag: Node3D
var _mag_rest := Vector3.ZERO
var _muzzle: Node3D
var _sight_height := 0.1
var _ads_pos := Vector3.ZERO
var _left_arm: Node3D
var _left_rest := Vector3.ZERO
var _handle := Vector3.ZERO # where the support hand works the action

var _sway := Spring.new(5.5, 0.72)
var _drift := Spring.new(5.0, 0.85)
var _kick_pos := Spring.new(11.0, 0.55)
var _kick_rot := Spring.new(9.5, 0.5)
var _land := Spring.new(4.2, 0.55)
var _bob_phase := 0.0
var _bob_amount := 0.0
var _lower := 0.0
var _slide := 0.0
var _flash_t := 0.0
var _last_reload_p := 0.0
var _rng := RandomNumberGenerator.new()
var _look := 0


## `look` is the player's id, which picks the same skin tone as their figure.
func set_look(look: int) -> void:
	_look = look


func set_weapon(id: int) -> void:
	if id == _weapon_id:
		return
	_weapon_id = id
	def = WeaponDB.get_def(id)
	if gun:
		gun.queue_free()
	gun = GunBuilder.build(def)
	add_child(gun)
	_mag = gun.get_node_or_null("Mag") as Node3D
	_mag_rest = _mag.position if _mag else Vector3.ZERO
	_muzzle = gun.get_node_or_null("Muzzle") as Node3D
	_sight_height = gun.get_meta("sight_height", def.body_size.y)
	# Aiming puts the sight line on the camera axis. Short guns sit closer.
	var back := 0.4 if def.stock_length > 0.0 else 0.46
	_ads_pos = Vector3(0.0, -_sight_height, -back)
	_build_arms()
	_build_flash()
	_no_shadows(gun)
	_kick_pos.reset()
	_kick_rot.reset()


func _build_arms() -> void:
	var skin := CharacterModel.skin_material(_look)
	# Right arm: from the grip back towards the shoulder.
	var right := Node3D.new()
	right.position = Vector3(0.0, -0.055, 0.035)
	right.rotation = Vector3(deg_to_rad(34.0), deg_to_rad(22.0), 0.0)
	_arm_meshes(right, skin, 0.75)
	gun.add_child(right)
	# Left arm: under the handguard, or cupping the grip on a pistol.
	_left_arm = Node3D.new()
	var front := -(def.body_size.z - 0.09)
	if def.stock_length > 0.0:
		_left_rest = Vector3(-0.012, def.body_size.y * 0.1, front - def.barrel_length * 0.22)
		_left_arm.rotation = Vector3(deg_to_rad(21.0), deg_to_rad(-27.0), 0.0)
	else:
		_left_rest = Vector3(-0.03, -0.07, 0.03)
		_left_arm.rotation = Vector3(deg_to_rad(30.0), deg_to_rad(-30.0), 0.0)
	_left_arm.position = _left_rest
	if def.stock_length > 0.0:
		_handle = Vector3(-0.045, def.body_size.y * 0.7, front * 0.35)
	else:
		_handle = Vector3(-0.035, def.body_size.y * 0.85, 0.02)
	_arm_meshes(_left_arm, skin, 1.0)
	gun.add_child(_left_arm)


## A bare rounded forearm, like the figure's, with a slightly fuller hand,
## long enough to run off the bottom of the screen.
func _arm_meshes(arm: Node3D, skin: Material, length: float) -> void:
	var hand := MeshInstance3D.new()
	hand.mesh = RoundMesh.box(Vector3(0.074, 0.078, 0.1), 0.028, 2)
	hand.material_override = skin
	arm.add_child(hand)
	var fore := MeshInstance3D.new()
	fore.mesh = RoundMesh.box(Vector3(0.07, 0.07, length), 0.028, 2)
	fore.material_override = skin
	fore.position = Vector3(0.0, -0.004, 0.035 + length * 0.5)
	arm.add_child(fore)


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
	return _muzzle.global_position if _muzzle else global_position


## A shot was fired this tick.
func on_shot(aim_t: float) -> void:
	if def == null:
		return
	var ads := lerpf(1.0, 0.55, aim_t)
	var w := TAU * _kick_pos.frequency
	_kick_pos.impulse(Vector3(_rng.randf_range(-0.25, 0.25), 0.2, 1.0) * def.kick_back * w * 1.5 * ads)
	var wr := TAU * _kick_rot.frequency
	_kick_rot.impulse(Vector3(deg_to_rad(def.kick_up), deg_to_rad(def.kick_up) * _rng.randf_range(-0.35, 0.35),
			deg_to_rad(def.kick_up) * _rng.randf_range(-0.6, 0.6)) * wr * 1.4 * ads)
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


func reset_motion() -> void:
	_sway.reset()
	_drift.reset()
	_kick_pos.reset()
	_kick_rot.reset()
	_land.reset()
	_lower = 0.0


## `local_vel` is velocity in view space: x right, y up, z back.
func update(delta: float, st: PlayerState, mouse: Vector2, local_vel: Vector3) -> void:
	if st.weapon_id() != _weapon_id:
		set_weapon(st.weapon_id())
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			flash.visible = false

	var aim := st.aim_t * st.aim_t * (3.0 - 2.0 * st.aim_t)
	var sprint := st.sprint_t * st.sprint_t * (3.0 - 2.0 * st.sprint_t)
	var calm := 1.0 - 0.82 * aim # most motion is damped while aiming

	# --- sway: mouse movement throws the gun, the spring brings it back
	var throw := Vector3(-mouse.y, -mouse.x, -mouse.x * 1.4) * 0.0105 * calm
	_sway.impulse(throw.limit_length(1.6))
	_sway.step(delta)

	# --- drift: trail the movement direction
	_drift.target = Vector3(-local_vel.x * 0.0042, -local_vel.y * 0.0038, -local_vel.z * 0.0032).limit_length(0.045) * calm
	_drift.step(delta)

	# --- bob: advances with ground covered, so it can never slide out of step
	var hspeed := Vector2(local_vel.x, local_vel.z).length()
	var want_bob := clampf(hspeed / PlayerMotor.WALK_SPEED, 0.0, 1.6) if st.on_floor and not st.sliding else 0.0
	_bob_amount = lerpf(_bob_amount, want_bob, minf(delta * 9.0, 1.0))
	_bob_phase = fmod(_bob_phase + hspeed * delta * 3.3, TAU)
	var bob_scale := _bob_amount * calm * (1.0 + sprint * 1.5)
	var bob := Vector3(sin(_bob_phase) * 0.0052, -absf(cos(_bob_phase)) * 0.006 + 0.003, 0.0) * bob_scale

	_kick_pos.step(delta)
	_kick_rot.step(delta)
	_land.step(delta)

	# --- poses
	var pos := HIP_POS.lerp(_ads_pos, aim)
	var rot := Vector3(0.0, deg_to_rad(1.5) * (1.0 - aim), 0.0)

	# Sprint: gun swings across the body and down.
	pos += Vector3(-0.06, -0.075, 0.06) * sprint
	rot += Vector3(deg_to_rad(-24.0), deg_to_rad(42.0), deg_to_rad(14.0)) * sprint

	# Equip: comes up from below the screen.
	if st.equip_left > 0.0 and def.equip_time > 0.0:
		var e := clampf(st.equip_left / def.equip_time, 0.0, 1.0)
		e = e * e
		pos.y -= 0.26 * e
		rot.x -= 0.95 * e
		rot.z += 0.3 * e

	# Mantle: hands are busy, drop the gun out of view.
	_lower = lerpf(_lower, 1.0 if st.mantle_left > 0.0 else 0.0, minf(delta * 14.0, 1.0))
	pos.y -= 0.2 * _lower
	rot.x -= 0.7 * _lower

	# Slide: tilt the gun over.
	_slide = lerpf(_slide, 1.0 if st.sliding else 0.0, minf(delta * 10.0, 1.0))
	rot.z += deg_to_rad(16.0) * _slide * (1.0 - aim * 0.6)
	pos.y -= 0.012 * _slide

	_pose_reload(st, pos, rot)
	pos = _reload_pos
	rot = _reload_rot

	pos += _drift.pos + bob + Vector3(0.0, _land.pos.y, 0.0)
	pos += Vector3(_kick_pos.pos.x, _kick_pos.pos.y, _kick_pos.pos.z)
	rot += Vector3(_sway.pos.x, _sway.pos.y, _sway.pos.z) * 0.05
	rot += Vector3(_kick_rot.pos.x, _kick_rot.pos.y, _kick_rot.pos.z)
	rot.x += _land.pos.y * 0.9
	rot.z += -local_vel.x * 0.011 * calm + sin(_bob_phase) * 0.012 * bob_scale

	position = pos
	rotation = rot


var _reload_pos := Vector3.ZERO
var _reload_rot := Vector3.ZERO

## Reload, driven entirely by the simulated reload timer: tilt the gun, drop
## the magazine, bring a new one up, seat it, settle.
func _pose_reload(st: PlayerState, pos: Vector3, rot: Vector3) -> void:
	_reload_pos = pos
	_reload_rot = rot
	if _mag == null:
		return
	if st.reload_left <= 0.0 or def.reload_time <= 0.0:
		_mag.position = _mag_rest
		_mag.visible = true
		if _left_arm:
			_left_arm.position = _left_rest
		_last_reload_p = 0.0
		return
	var p := clampf(1.0 - st.reload_left / def.reload_time, 0.0, 1.0)
	# Tilt in over the first 15 %, hold, tilt back out over the last 15 %.
	var tilt := smoothstep(0.0, 0.15, p) * (1.0 - smoothstep(0.84, 1.0, p))
	_reload_rot += Vector3(deg_to_rad(16.0), deg_to_rad(-10.0), deg_to_rad(-34.0)) * tilt
	_reload_pos += Vector3(0.02, -0.035, 0.02) * tilt

	var drop := 0.0
	if p < 0.36:
		var d := smoothstep(0.14, 0.36, p)
		drop = d * d * 0.42
		_mag.visible = true
	elif p < 0.46:
		drop = 0.42
		_mag.visible = false
	else:
		var u := 1.0 - smoothstep(0.46, 0.68, p)
		drop = u * u * 0.3
		_mag.visible = true
	_mag.position = _mag_rest + Vector3(-drop * 0.15, -drop, drop * 0.2)
	if _left_arm:
		# The support hand goes with the magazine.
		var reach := smoothstep(0.08, 0.2, p) * (1.0 - smoothstep(0.7, 0.82, p))
		_left_arm.position = _left_rest.lerp(_mag.position + Vector3(-0.02, -0.06, 0.02), reach)
	# A reload from empty ends with the support hand coming back to pull the
	# action and chamber the first round. With a round still in the chamber
	# there is nothing to do, so that reload just settles.
	var chambering := WeaponSim.reload_chambers(st)
	if chambering and _left_arm:
		var to_handle := smoothstep(0.74, 0.84, p) * (1.0 - smoothstep(0.92, 0.99, p))
		var pull := smoothstep(0.84, 0.88, p) * (1.0 - smoothstep(0.88, 0.93, p))
		_left_arm.position = _left_arm.position.lerp(_handle + Vector3(0.0, 0.0, 0.07 * pull), to_handle)
	# Seating the magazine and working the action each give the gun a knock.
	if _last_reload_p < 0.68 and p >= 0.68:
		_kick_pos.impulse(Vector3(0.0, 0.9, 0.0))
		_kick_rot.impulse(Vector3(1.2, 0.0, 0.8))
	if _last_reload_p < 0.86 and p >= 0.86 and chambering:
		_kick_pos.impulse(Vector3(0.0, 0.0, 1.4))
		_kick_rot.impulse(Vector3(-1.5, 0.0, -1.0))
	_last_reload_p = p
