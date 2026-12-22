class_name PlayerMotor
extends RefCounted
## Player movement: walk, sprint, crouch, slide, jump, step-up and mantle.
##
## step() is a pure function of (state, input, static world). The client runs it
## to predict, the server runs it for the truth, and the client re-runs it to
## replay inputs after a correction, so it must not keep hidden state anywhere.

# --- hull
const RADIUS := 0.34
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15
const EYE_STAND := 1.62
const EYE_CROUCH := 1.0

# --- tuning
const GRAVITY := 18.0
const JUMP_SPEED := 6.5
const TERMINAL_SPEED := 45.0
const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.0
const CROUCH_SPEED := 2.7
const GROUND_ACCEL := 11.0
const GROUND_FRICTION := 8.0
const STOP_SPEED := 2.0
const AIR_ACCEL := 22.0
const AIR_WISH_CAP := 1.4
const CROUCH_RATE := 6.5
const SPRINT_IN := 0.16
const SPRINT_OUT := 0.14

const SLIDE_ENTER_SPEED := 5.8
const SLIDE_BOOST := 1.6
const SLIDE_MAX_SPEED := 11.5
const SLIDE_FRICTION := 0.85
const SLIDE_END_SPEED := 3.2
const SLIDE_MAX_TIME := 1.3
const SLIDE_STEER := 2.4

const STEP_HEIGHT := 0.45
const SNAP_DIST := 0.3
const GROUND_CHECK := 0.06
const FLOOR_MIN_Y := 0.7
const PITCH_LIMIT := 1.553 # 89 degrees
const MAX_BUMPS := 4

const MANTLE_MIN := 0.55
const MANTLE_MAX := 2.0
const MANTLE_REACH := 0.6
const MANTLE_BASE_TIME := 0.22
const MANTLE_TIME_PER_M := 0.13
const MANTLE_EXIT_SPEED := 3.0

# Scratch outputs of the slide helpers (GDScript has no cheap multi-return).
static var _out_pos := Vector3.ZERO
static var _out_vel := Vector3.ZERO
static var _out_blocked := false


static func step(st: PlayerState, cmd: InputCmd, probe: MoveProbe, dt: float, speed_mult: float) -> void:
	st.yaw = cmd.yaw
	st.pitch = clampf(cmd.pitch, -PITCH_LIMIT, PITCH_LIMIT)
	var pressed := cmd.buttons & ~st.prev_buttons

	if st.mantle_left > 0.0:
		_step_mantle(st, dt)
		return

	var basis := Basis(Vector3.UP, st.yaw)
	var fwd := -basis.z
	var mx := cmd.move_x / 127.0
	var my := cmd.move_y / 127.0
	var wish := basis.x * mx + fwd * my
	wish.y = 0.0
	var wish_len := wish.length()
	var wish_dir := Vector3.ZERO
	if wish_len > 0.001:
		wish_dir = wish / wish_len
		wish_len = minf(wish_len, 1.0)
	else:
		wish_len = 0.0

	# --- are we standing on something?
	var grounded := false
	var ground_n := Vector3.UP
	var ground_gap := 0.0
	if st.vel.y <= 0.001:
		if probe.cast(st.pos, Vector3(0.0, -GROUND_CHECK, 0.0), st.crouched) and probe.normal.y >= FLOOR_MIN_Y:
			grounded = true
			ground_n = probe.normal
			ground_gap = probe.travel.y

	# --- crouch and slide state
	var want_crouch := cmd.buttons & InputCmd.CROUCH != 0
	var hspeed := Vector2(st.vel.x, st.vel.z).length()
	if st.sliding:
		st.slide_time += dt
		if not grounded or not want_crouch or hspeed < SLIDE_END_SPEED or st.slide_time > SLIDE_MAX_TIME:
			st.sliding = false
	elif grounded and (pressed & InputCmd.CROUCH) != 0 and st.sprint_t > 0.5 and hspeed > SLIDE_ENTER_SPEED:
		st.sliding = true
		st.slide_time = 0.0
		var boosted := minf(maxf(hspeed + SLIDE_BOOST, hspeed), SLIDE_MAX_SPEED)
		var k := boosted / hspeed
		st.vel.x *= k
		st.vel.z *= k

	if want_crouch or st.sliding:
		st.crouched = true
	elif st.crouched:
		# Only stand back up if there is headroom.
		if not probe.cast(st.pos, Vector3(0.0, STAND_HEIGHT - CROUCH_HEIGHT, 0.0), true):
			st.crouched = false
	st.crouch_t = move_toward(st.crouch_t, 1.0 if st.crouched else 0.0, CROUCH_RATE * dt)

	# --- sprint
	var busy := cmd.buttons & (InputCmd.FIRE | InputCmd.AIM) != 0
	# Sprinting works in every direction, not only forwards.
	st.sprinting = (cmd.buttons & InputCmd.SPRINT) != 0 and wish_len > 0.3 and not st.crouched and not busy
	if st.sprinting:
		st.sprint_t = move_toward(st.sprint_t, 1.0, dt / SPRINT_IN)
	else:
		st.sprint_t = move_toward(st.sprint_t, 0.0, dt / SPRINT_OUT)

	var max_speed := WALK_SPEED
	if st.crouched:
		max_speed = CROUCH_SPEED
	elif st.sprinting:
		max_speed = SPRINT_SPEED
	max_speed *= speed_mult

	# --- jump
	if grounded and (pressed & InputCmd.JUMP) != 0:
		st.vel.y = JUMP_SPEED
		grounded = false
		st.sliding = false

	if grounded:
		var vh := Vector3(st.vel.x, 0.0, st.vel.z)
		if st.sliding:
			vh = _friction(vh, SLIDE_FRICTION, 0.0, dt)
			# Steer a slide by turning its direction, never by adding speed.
			if wish_len > 0.0:
				var sp := vh.length()
				if sp > 0.01:
					vh = (vh / sp).slerp(wish_dir, minf(SLIDE_STEER * dt, 1.0)).normalized() * sp
			# Slopes speed a slide up or slow it down.
			var g := Vector3(0.0, -GRAVITY, 0.0)
			var g_t := g - ground_n * g.dot(ground_n)
			vh.x += g_t.x * dt
			vh.z += g_t.z * dt
		else:
			vh = _friction(vh, GROUND_FRICTION, STOP_SPEED, dt)
			vh = _accelerate(vh, wish_dir, max_speed * wish_len, GROUND_ACCEL, dt)
		if vh.length_squared() < 0.000001:
			# Standing still: close any gap left by landing, then touch nothing
			# else so a player can never creep down a slope.
			if ground_gap < -0.002:
				st.pos.y += ground_gap
			st.vel = Vector3.ZERO
			st.on_floor = true
			return
		# Follow the ground plane while keeping horizontal speed constant on slopes.
		var v := Vector3(vh.x, -(ground_n.x * vh.x + ground_n.z * vh.z) / ground_n.y, vh.z)
		_step_slide_move(st.pos, v, dt, st.crouched, probe)
		st.pos = _out_pos
		v = _out_vel
		if probe.cast(st.pos, Vector3(0.0, -SNAP_DIST, 0.0), st.crouched) and probe.normal.y >= FLOOR_MIN_Y:
			# Snap straight down only; sideways depenetration here would cause drift.
			st.pos.y += probe.travel.y
			st.vel = Vector3(v.x, 0.0, v.z)
			st.on_floor = true
		else:
			st.vel = v
			st.on_floor = false
	else:
		st.vel.y = maxf(st.vel.y - GRAVITY * dt, -TERMINAL_SPEED)
		var vh := Vector3(st.vel.x, 0.0, st.vel.z)
		vh = _accelerate(vh, wish_dir, minf(max_speed * wish_len, AIR_WISH_CAP), AIR_ACCEL, dt)
		var v := Vector3(vh.x, st.vel.y, vh.z)
		_slide_move(st.pos, v, dt, st.crouched, probe, false)
		st.pos = _out_pos
		st.vel = _out_vel
		st.on_floor = false
		if _out_blocked and (cmd.buttons & InputCmd.JUMP) != 0 and my > 0.3:
			_try_mantle(st, fwd, probe)


static func _friction(vh: Vector3, friction: float, stop_speed: float, dt: float) -> Vector3:
	var speed := vh.length()
	if speed < 0.02:
		return Vector3.ZERO
	var drop := maxf(speed, stop_speed) * friction * dt
	return vh * (maxf(speed - drop, 0.0) / speed)


static func _accelerate(vh: Vector3, wish_dir: Vector3, wish_speed: float, accel: float, dt: float) -> Vector3:
	if wish_speed <= 0.0:
		return vh
	var add := wish_speed - vh.dot(wish_dir)
	if add <= 0.0:
		return vh
	return vh + wish_dir * minf(accel * dt * wish_speed, add)


## Move, sliding along whatever is hit. Writes _out_pos, _out_vel and
## _out_blocked (true if a wall, not a floor, got in the way). With `walking`
## set, meeting a walkable slope bends the path along it at full horizontal
## speed instead of bleeding speed into it.
static func _slide_move(pos: Vector3, vel: Vector3, dt: float, crouched: bool, probe: MoveProbe, walking: bool) -> void:
	var time_left := dt
	var planes: Array[Vector3] = []
	var original := vel
	_out_blocked = false
	for _bump in MAX_BUMPS:
		var motion := vel * time_left
		var motion_len := motion.length()
		if motion_len < 0.00001:
			break
		if not probe.cast(pos, motion, crouched):
			pos += probe.travel
			break
		pos += probe.travel
		var n := probe.normal
		if n.y < FLOOR_MIN_Y:
			_out_blocked = true
		time_left *= clampf(probe.remainder.length() / motion_len, 0.0, 1.0)
		if walking and n.y >= FLOOR_MIN_Y:
			vel.y = -(n.x * vel.x + n.z * vel.z) / n.y
			original = vel
			continue
		planes.append(n)
		# Clip against every plane touched so far; slide along the crease of two.
		var clipped := vel
		var ok := false
		for i in planes.size():
			clipped = vel - planes[i] * minf(vel.dot(planes[i]), 0.0)
			ok = true
			for j in planes.size():
				if j != i and clipped.dot(planes[j]) < -0.0001:
					ok = false
					break
			if ok:
				break
		if ok:
			vel = clipped
		elif planes.size() == 2:
			var crease := planes[0].cross(planes[1]).normalized()
			vel = crease * crease.dot(vel)
		else:
			vel = Vector3.ZERO
			break
		# Never bounce back against the original direction of travel.
		if vel.dot(original) <= 0.0:
			vel = Vector3.ZERO
			break
	_out_pos = pos
	_out_vel = vel


## Ground move that can also climb small ledges: try the plain slide, and if a
## wall stopped it, try again from one step higher and keep whichever went farther.
static func _step_slide_move(pos: Vector3, vel: Vector3, dt: float, crouched: bool, probe: MoveProbe) -> void:
	_slide_move(pos, vel, dt, crouched, probe, true)
	if not _out_blocked:
		return
	var flat_pos := _out_pos
	var flat_vel := _out_vel

	probe.cast(pos, Vector3(0.0, STEP_HEIGHT, 0.0), crouched)
	var up := probe.travel.y
	if up < 0.02:
		return
	var raised := pos + Vector3(0.0, up, 0.0)
	_slide_move(raised, Vector3(vel.x, 0.0, vel.z), dt, crouched, probe, true)
	var step_pos := _out_pos
	var step_vel := _out_vel
	if not probe.cast(step_pos, Vector3(0.0, -(up + 0.02), 0.0), crouched) or probe.normal.y < FLOOR_MIN_Y:
		_out_pos = flat_pos
		_out_vel = flat_vel
		_out_blocked = true
		return
	step_pos += probe.travel

	var flat_d := Vector2(flat_pos.x - pos.x, flat_pos.z - pos.z).length_squared()
	var step_d := Vector2(step_pos.x - pos.x, step_pos.z - pos.z).length_squared()
	if step_d > flat_d + 0.000001:
		_out_pos = step_pos
		_out_vel = Vector3(step_vel.x, 0.0, step_vel.z)
		_out_blocked = false
	else:
		_out_pos = flat_pos
		_out_vel = flat_vel
		_out_blocked = true


## Airborne, holding jump and pushing into a wall: look for a ledge to climb.
static func _try_mantle(st: PlayerState, fwd: Vector3, probe: MoveProbe) -> void:
	var f := Vector3(fwd.x, 0.0, fwd.z).normalized()
	# There must be a wall right in front of us...
	if not probe.cast(st.pos, f * 0.3, st.crouched) or probe.normal.y > 0.3:
		return
	if probe.normal.dot(f) > -0.5:
		return
	# ...clear space above us...
	if probe.cast(st.pos, Vector3(0.0, MANTLE_MAX, 0.0), true):
		if probe.travel.y < MANTLE_MIN:
			return
	var top := st.pos + probe.travel
	# ...room to move forward over the ledge...
	if probe.cast(top, f * MANTLE_REACH, true):
		return
	var over := top + probe.travel
	# ...and a floor to land on.
	var drop := over.y - st.pos.y
	if not probe.cast(over, Vector3(0.0, -drop, 0.0), true) or probe.normal.y < FLOOR_MIN_Y:
		return
	var target := over + probe.travel
	var height := target.y - st.pos.y
	if height < MANTLE_MIN or height > MANTLE_MAX:
		return
	st.mantle_from = st.pos
	st.mantle_to = target
	st.mantle_left = mantle_duration(height)
	st.vel = Vector3.ZERO
	st.sliding = false
	st.crouched = true


static func mantle_duration(height: float) -> float:
	return MANTLE_BASE_TIME + MANTLE_TIME_PER_M * height


static func _step_mantle(st: PlayerState, dt: float) -> void:
	var total := mantle_duration(st.mantle_to.y - st.mantle_from.y)
	st.mantle_left = maxf(st.mantle_left - dt, 0.0)
	var t := 1.0 - st.mantle_left / total
	# Rise first, then move over the edge.
	var up_t := clampf(t / 0.7, 0.0, 1.0)
	var fwd_t := clampf((t - 0.45) / 0.55, 0.0, 1.0)
	up_t = 1.0 - (1.0 - up_t) * (1.0 - up_t)
	fwd_t = fwd_t * fwd_t * (3.0 - 2.0 * fwd_t)
	st.pos.x = lerpf(st.mantle_from.x, st.mantle_to.x, fwd_t)
	st.pos.z = lerpf(st.mantle_from.z, st.mantle_to.z, fwd_t)
	st.pos.y = lerpf(st.mantle_from.y, st.mantle_to.y, up_t)
	st.crouched = true
	st.crouch_t = move_toward(st.crouch_t, 1.0, CROUCH_RATE * dt)
	st.sprinting = false
	st.sprint_t = move_toward(st.sprint_t, 0.0, dt / SPRINT_OUT)
	st.on_floor = false
	if st.mantle_left <= 0.0:
		st.pos = st.mantle_to
		var d := st.mantle_to - st.mantle_from
		d.y = 0.0
		st.vel = d.normalized() * MANTLE_EXIT_SPEED if d.length_squared() > 0.0001 else Vector3.ZERO
		st.on_floor = true
