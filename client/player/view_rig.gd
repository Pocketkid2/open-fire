class_name ViewRig
extends Node3D
## The local player's camera and first-person weapon.
##
## Position comes from the predicted simulation, blended between the previous
## and current tick so 60 Hz simulation looks smooth at any frame rate. View
## angles come straight from the mouse, so looking around never waits for a tick.

## How far a step at a walk moves the view, in metres.
const BOB_ACROSS := 0.04
const BOB_DOWN := 0.075

var client: GameClient
var camera: Camera3D
var viewmodel: Viewmodel

var _fov := 80.0
var _roll := 0.0
var _land := Spring.new(4.5, 0.65)
var _death_look := Vector3.ZERO
var _death_t := 0.0
var _death_from := Transform3D.IDENTITY
var _watching := false
var _bob_amount := 0.0
var _watch_pos := Vector3.ZERO
var _shake := Spring.new(9.0, 0.3)
var _over := 0.0 # 0..1: how much the view leans into a vault


func _ready() -> void:
	camera = Camera3D.new()
	camera.near = 0.03
	camera.far = 400.0
	camera.fov = Settings.fov
	_fov = Settings.fov
	add_child(camera)
	camera.make_current()
	camera.add_child(OcclusionSheet.new())
	viewmodel = Viewmodel.new()
	camera.add_child(viewmodel)
	if AudioServer.get_bus_count() > 0:
		var listener := AudioListener3D.new()
		camera.add_child(listener)
		listener.make_current()


func on_land(speed: float) -> void:
	_land.impulse(Vector3(0.0, -clampf(speed, 0.0, 16.0) * 0.05, 0.0))
	viewmodel.on_land(speed)


## Jolt the view, as a blast nearby does. `strength` of 1 is a close one.
func shake(strength: float) -> void:
	var s := clampf(strength, 0.0, 1.5)
	_shake.impulse(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0).normalized() * s * 1.6)
	_land.impulse(Vector3(0.0, -0.5 * s, 0.0))


func on_death(look_at_pos: Vector3) -> void:
	_death_look = look_at_pos
	_death_t = 0.0
	_death_from = camera.global_transform
	_watching = false


## Nobody to look out of yet: a still view from `eye`, facing `yaw`.
func look_on(eye: Vector3, yaw: float) -> void:
	_death_from = Transform3D(Basis(Vector3.UP, yaw), eye)
	_death_look = eye + _death_from.basis * Vector3(0.0, 0.0, -10.0)
	_death_t = 10.0 # already there
	_watching = false


## Until the respawn, fly over to whoever eliminated the player and follow
## them from behind the shoulder, the way a spectator would see them.
func _watch(killer: ClientPlayer, delta: float) -> void:
	var facing := Basis(Vector3.UP, killer.yaw)
	var focus := killer.pos + Vector3(0.0, Hitbox.chest_y(killer.crouch_t) + 0.25, 0.0)
	var want := focus + facing * Vector3(0.75, 0.65, 3.3)
	# Stay on the killer's side of any wall.
	var hit := client.probe.ray(focus, want)
	if not hit.is_empty():
		want = focus.lerp(hit.position, 0.88)
	if not _watching:
		_watching = true
		_watch_pos = want
	_watch_pos = _watch_pos.lerp(want, minf(delta * 7.0, 1.0))

	var t := smoothstep(0.25, 1.05, _death_t)
	camera.global_position = _death_from.origin.lerp(_watch_pos, t)
	var aim := (focus - camera.global_position)
	if aim.length_squared() > 0.01:
		var look := Basis.looking_at(aim.normalized(), Vector3.UP)
		camera.global_transform.basis = _death_from.basis.orthonormalized().slerp(look, t).orthonormalized()
	camera.fov = lerpf(camera.fov, Settings.fov, minf(delta * 6.0, 1.0))


## See what `p` sees, as an admin.
func _look_through(p: ClientPlayer, delta: float) -> void:
	_death_from = camera.global_transform # where the view goes on from when that ends
	_watching = false
	if not p.alive:
		return
	if p.model != null:
		p.model.visible = false
	camera.global_position = p.pos + Vector3(0.0, Hitbox.by_stance(p.crouch_t, PlayerMotor.EYE_STAND, PlayerMotor.EYE_CROUCH, PlayerMotor.EYE_PRONE), 0.0)
	camera.rotation = Vector3(p.pitch, p.yaw, 0.0)
	camera.fov = lerpf(camera.fov, fov_at(p.held_def(), p.aim_t), minf(delta * 16.0, 1.0))


func on_spawn() -> void:
	_watching = false
	_bob_amount = 0.0
	_land.reset()
	_roll = 0.0
	_over = 0.0
	viewmodel.reset_motion()


## Where a step `phase` has carried the head at a walk: across and down.
static func bob_offset(phase: float) -> Vector3:
	var s := sin(phase)
	return Vector3(s * BOB_ACROSS, -s * s * BOB_DOWN, 0.0)


func update(delta: float, frac: float) -> void:
	var st := client.state
	var prev := client.prev_state
	var input := client.input
	_land.step(delta)
	_shake.step(delta)

	if not st.alive:
		_death_t += delta
		viewmodel.visible = false
		viewmodel.stow()
		if client.watched() != null:
			_look_through(client.watched(), delta)
			return
		var killer: ClientPlayer = client.players.get(client.killer_pid)
		if killer != null and killer.has_data:
			_watch(killer, delta)
			return
		# Nobody to show: drift up and back, facing where it came from.
		var t := clampf(_death_t / 1.2, 0.0, 1.0)
		t = 1.0 - (1.0 - t) * (1.0 - t)
		var away := (_death_from.origin - _death_look)
		away.y = 0.0
		away = away.normalized() if away.length_squared() > 0.01 else Vector3.BACK
		var cam_pos := _death_from.origin + Vector3(0.0, 1.1 * t, 0.0) + away * 1.6 * t
		# Do not push the camera through a wall.
		var hit := client.probe.ray(_death_from.origin, cam_pos)
		if not hit.is_empty():
			cam_pos = _death_from.origin.lerp(hit.position, 0.85)
		camera.global_position = cam_pos
		var target_xf := camera.global_transform.looking_at(_death_look + Vector3(0.0, 1.0, 0.0), Vector3.UP)
		camera.global_transform.basis = _death_from.basis.slerp(target_xf.basis.orthonormalized(), t).orthonormalized()
		camera.fov = lerpf(camera.fov, Settings.fov, minf(delta * 6.0, 1.0))
		return

	viewmodel.visible = true
	var eye := prev.eye_pos().lerp(st.eye_pos(), frac) + client.smooth_offset
	eye.y += _land.pos.y
	var yaw := input.view_yaw()
	var pitch := input.view_pitch()

	var basis_y := Basis(Vector3.UP, yaw)
	var local_vel := Vector3(st.vel.dot(basis_y.x), st.vel.y, st.vel.dot(basis_y.z))
	# The view stays level when strafing; only a slide tips it.
	var want_roll := deg_to_rad(3.5) if st.sliding else 0.0
	_roll = lerpf(_roll, want_roll, minf(delta * 8.0, 1.0))

	# Going over a ledge the head tips towards the hand on it and dips as the
	# weight comes on, and is level again before the feet are down.
	var over := 0.0
	if st.mantle_left > 0.0 and st.vaulting:
		over = sin(PI * clampf(1.0 - st.mantle_left / PlayerMotor.vault_duration(st), 0.0, 1.0))
	_over = lerpf(_over, over * minf(Settings.view_bob, 1.0), minf(delta * 16.0, 1.0))

	# View bob: the camera dips a little with each step and drifts from side
	# to side between them, more at a sprint. It moves; it never tilts or
	# turns, so what is in the middle of the screen is still what gets hit.
	var ground_speed := Vector2(st.vel.x, st.vel.z).length()
	var moving := st.on_floor and not st.sliding and st.mantle_left <= 0.0
	var want_bob := clampf(ground_speed / PlayerMotor.WALK_SPEED, 0.0, 1.0) if moving else 0.0
	if st.climbing:
		want_bob = clampf(absf(st.vel.y) / PlayerMotor.CLIMB_SPEED, 0.0, 1.0) * 0.7
	want_bob *= lerpf(1.0, 1.7, st.sprint_t) * lerpf(1.0, 0.25, st.aim_t) * (0.25 if st.prone else (0.6 if st.crouched else 1.0))
	_bob_amount = lerpf(_bob_amount, want_bob, minf(delta * 8.0, 1.0))
	# One full sway, two dips, for every two steps taken.
	var stride := lerpf(client.prev_steps, client.steps, frac) * PI
	var bob := _bob_amount * Settings.view_bob
	eye += basis_y * bob_offset(stride) * bob

	camera.global_position = eye
	camera.rotation = Vector3(pitch + _shake.pos.x * 0.05 - deg_to_rad(2.6) * _over, yaw + _shake.pos.y * 0.05, _roll + deg_to_rad(4.2) * _over)

	# Field of view: zoom for aiming, widen slightly at speed.
	var base := Settings.fov
	var want := fov_at(st.def(), st.aim_t) + st.sprint_t * 3.5 + (5.0 if st.sliding else 0.0)
	_fov = lerpf(_fov, want, minf(delta * 16.0, 1.0))
	camera.fov = _fov
	input.zoom_scale = tan(deg_to_rad(_fov) * 0.5) / tan(deg_to_rad(base) * 0.5)

	viewmodel.update(delta, st, input.sway_accum, local_vel, stride)
	input.sway_accum = Vector2.ZERO


## The field of view with `def` in hand and the sights `aim_t` of the way up.
static func fov_at(def: WeaponDef, aim_t: float) -> float:
	return lerpf(Settings.fov, def.ads_fov * Settings.fov / 80.0, aim_t * aim_t * (3.0 - 2.0 * aim_t))
