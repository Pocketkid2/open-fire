class_name PlayerMotor
extends RefCounted
## Player movement: walk, sprint, crouch, lie down, slide, jump, step-up, vault,
## mantle and climb ladders.
##
## step() is a pure function of (state, input, static world). The client runs it
## to predict, the server runs it for the truth, and the client re-runs it to
## replay inputs after a correction, so it must not keep hidden state anywhere.

# --- hull
const RADIUS := 0.34
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15
const PRONE_HEIGHT := 0.72
const EYE_STAND := 1.62
const EYE_CROUCH := 1.0
const EYE_PRONE := 0.46

# --- tuning
const GRAVITY := 18.0
const JUMP_SPEED := 6.5
const TERMINAL_SPEED := 45.0
const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.0
const CROUCH_SPEED := 2.7
const PRONE_SPEED := 1.25
const GROUND_ACCEL := 11.0
const GROUND_FRICTION := 8.0
const STOP_SPEED := 2.0
const AIR_ACCEL := 22.0
const AIR_WISH_CAP := 1.4
const CROUCH_RATE := 6.5
const PRONE_RATE := 3.2 ## from a crouch to lying flat, and back
const SPRINT_IN := 0.16
const SPRINT_OUT := 0.14

const SLIDE_ENTER_SPEED := 5.8
const SLIDE_BOOST := 1.6
const SLIDE_MAX_SPEED := 11.5
const SLIDE_FRICTION := 0.85
const SLIDE_END_SPEED := 3.2
const SLIDE_MAX_TIME := 1.3
const SLIDE_STEER := 2.4

# Lying down. The hull is where the head and chest are; the rest of the body is
# behind it, and has to fit between walls and along the slope of the ground.
const LIE_LENGTH := 1.6 ## from under the eyes to the feet
const LIE_FEEL := 0.4 ## how high above the ground walls behind are felt for
const LIE_SHORT := 0.35 ## how much of that length may be missing
const LIE_PUSH := 3.0 ## metres a second away from a wall the legs are in
const LIE_TILT_MAX := 0.79
const LIE_TILT_RATE := 2.5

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
const CLIMB_EXIT_MAX := 5.5

# Vaulting. Anything box-shaped that is low and thin enough is a ledge to
# vault: it is found by feeling for it with the player's own hull, so a map
# needs no markers and a ledge can never be marked wrongly or forgotten.
## Tops this far above the feet can be vaulted or climbed straight from the
## ground. Below that is a step, above it needs a jump first.
const LEDGE_MIN := 0.5
const LEDGE_MAX := 1.5
## A ledge deeper than this is climbed onto instead of vaulted over.
const VAULT_DEPTH := 0.95
## How far ahead of the hull a ledge is felt for: this much standing still,
## and this many seconds' worth of ground at speed, so that jumping on the
## approach to a wall carries over it in one movement.
const LEDGE_REACH := 0.4
const LEDGE_REACH_TIME := 0.11
## Jumping at a ledge and pushing on carries over it without holding jump, as
## long as its top is no more than this far above the feet by then and the
## fall has not got going.
const LEDGE_CATCH := 0.75
const LEDGE_CATCH_FALL := -4.0
const VAULT_IN_MIN := 1.6
const VAULT_OUT_MIN := 3.8
const VAULT_OUT_MAX := 7.5
const VAULT_FALL := 2.0 ## downward speed on the way off the far side
## Seconds it takes to lift the body a metre onto a ledge, from a standstill
## and at a run.
const VAULT_LIFT_SLOW := 0.2
const VAULT_LIFT_FAST := 0.14

# Ladders. Towards the rungs is up and away from them is down, whichever way you
# look, so that walking on over the edge at the top climbs down.
const CLIMB_SPEED := 3.2
## With sprint, up and down. The gun is lowered for it, as it is for a run.
const CLIMB_FAST_UP := 5.0
const CLIMB_FAST_DOWN := 7.0
## Moving this much sideways goes off the side of the ladder, at this speed.
const CLIMB_ASIDE := 0.8
const CLIMB_ASIDE_SPEED := 2.2
const CLIMB_SETTLE := 8.0 ## how hard one is pulled to the middle of it
const CLIMB_GRAB := 0.12 ## further off than STAND_OFF by up to this much, it can be taken hold of
const CLIMB_STEP_OFF := 0.6 ## with the feet this far under the floor, up is onto it
const CLIMB_PUSH_OFF := Vector2(3.0, 2.0) ## what a jump gives: away from it, and up

const LEDGE_NONE := 0
const LEDGE_VAULT := 1
const LEDGE_CLIMB := 2

# Scratch outputs of the slide helpers (GDScript has no cheap multi-return).
static var _out_pos := Vector3.ZERO
static var _out_vel := Vector3.ZERO
static var _out_blocked := false
# What find_ledge() found: where the feet end up, how high they pass, and how
# far along the way they have to be that high.
static var _ledge_to := Vector3.ZERO
static var _ledge_top := 0.0
static var _ledge_near := 0.0
# What lie_room() found: how the ground slopes along the body.
static var _lie_tilt := 0.0


static func step(st: PlayerState, cmd: InputCmd, probe: MoveProbe, dt: float, speed_mult: float) -> void:
	st.yaw = cmd.yaw
	st.pitch = clampf(cmd.pitch, -PITCH_LIMIT, PITCH_LIMIT)
	var pressed := cmd.buttons & ~st.prev_buttons

	if st.mantle_left > 0.0:
		if st.vaulting:
			_step_vault(st, dt, cmd.buttons & InputCmd.SPRINT != 0)
		else:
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
		if probe.cast(st.pos, Vector3(0.0, -GROUND_CHECK, 0.0), st.hull()) and probe.normal.y >= FLOOR_MIN_Y:
			grounded = true
			ground_n = probe.normal
			ground_gap = probe.travel.y

	# --- lying down: only on the ground, and where a body fits
	var lie_push := 0.0
	if st.prone or cmd.buttons & InputCmd.PRONE != 0:
		var short := lie_room(st.pos, basis.z, ground_n, probe) if grounded else LIE_LENGTH
		var fits := grounded and cmd.buttons & InputCmd.PRONE != 0
		if fits and short > LIE_SHORT:
			# The legs are in a wall. Is there space to pull them out of it?
			var need := 0.05 if st.prone else short - LIE_SHORT
			fits = not probe.cast(st.pos, fwd * need, MoveProbe.PRONE)
		if fits:
			st.prone = true
			st.sliding = false
			st.lie_tilt = move_toward(st.lie_tilt, _lie_tilt, LIE_TILT_RATE * dt)
			lie_push = minf(short / dt, LIE_PUSH)
		elif st.prone and not probe.cast(st.pos, Vector3(0.0, CROUCH_HEIGHT - PRONE_HEIGHT, 0.0), MoveProbe.PRONE):
			st.prone = false
	elif st.crouch_t <= 1.0:
		st.lie_tilt = 0.0

	# --- crouch and slide state
	var want_crouch := cmd.buttons & (InputCmd.CROUCH | InputCmd.PRONE) != 0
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

	if want_crouch or st.sliding or st.prone or st.crouch_t > 1.0:
		st.crouched = true
	elif st.crouched:
		# Only stand back up if there is headroom.
		if not probe.cast(st.pos, Vector3(0.0, STAND_HEIGHT - CROUCH_HEIGHT, 0.0), MoveProbe.CROUCH):
			st.crouched = false
	var low := 2.0 if st.prone else (1.0 if st.crouched else 0.0)
	st.crouch_t = move_toward(st.crouch_t, low, (PRONE_RATE if maxf(st.crouch_t, low) > 1.0 and st.crouch_t >= 1.0 else CROUCH_RATE) * dt)

	if not probe.ladders.is_empty() and _step_ladder(st, cmd, wish, pressed, grounded, want_crouch, probe, dt, speed_mult):
		return

	# --- sprint
	# Holding a grenade back is no reason to slow down, whichever key does it.
	var busy := cmd.buttons & (InputCmd.FIRE | InputCmd.AIM) != 0 and st.slot != PlayerState.SLOT_GRENADE
	# Sprinting works in every direction, not only forwards.
	st.sprinting = (cmd.buttons & InputCmd.SPRINT) != 0 and wish_len > 0.3 and not st.crouched and not busy
	if st.sprinting:
		st.sprint_t = move_toward(st.sprint_t, 1.0, dt / SPRINT_IN)
	else:
		st.sprint_t = move_toward(st.sprint_t, 0.0, dt / SPRINT_OUT)

	var max_speed := WALK_SPEED
	if st.prone:
		max_speed = PRONE_SPEED
	elif st.crouched:
		max_speed = CROUCH_SPEED
	elif st.sprinting:
		max_speed = SPRINT_SPEED
	max_speed *= speed_mult

	# --- jump, or go over whatever is in the way
	# From the ground you have to be up on your knees first.
	var may_jump := pressed & InputCmd.JUMP != 0 and not st.prone and st.crouch_t <= 1.0
	if may_jump and my > 0.3:
		var reach := LEDGE_REACH + maxf(st.vel.x * wish_dir.x + st.vel.z * wish_dir.z, 0.0) * LEDGE_REACH_TIME if grounded else LEDGE_REACH
		if _try_ledge(st, wish_dir, probe, reach, LEDGE_MIN if grounded else 0.05, LEDGE_MAX, Vector3(st.vel.x, 0.0, st.vel.z)):
			_step_vault(st, dt, st.sprinting)
			return
	if grounded and may_jump:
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
			# At a slow pace the last of the friction must not eat all of the push.
			vh = _friction(vh, GROUND_FRICTION, minf(STOP_SPEED, max_speed * 0.5), dt)
			vh = _accelerate(vh, wish_dir, max_speed * wish_len, GROUND_ACCEL, dt)
			if lie_push > 0.0:
				vh += fwd * maxf(lie_push - vh.dot(fwd), 0.0)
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
		_step_slide_move(st.pos, v, dt, st.hull(), probe)
		st.pos = _out_pos
		v = _out_vel
		if probe.cast(st.pos, Vector3(0.0, -SNAP_DIST, 0.0), st.hull()) and probe.normal.y >= FLOOR_MIN_Y:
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
		_slide_move(st.pos, v, dt, st.hull(), probe, false)
		st.pos = _out_pos
		st.vel = _out_vel
		st.on_floor = false
		if _out_blocked and my > 0.3 and not st.prone:
			if (cmd.buttons & InputCmd.JUMP) != 0:
				if not _try_ledge(st, wish_dir, probe, 0.3, 0.05, LEDGE_MAX, vh):
					_try_mantle(st, fwd, probe)
			elif st.vel.y > LEDGE_CATCH_FALL:
				_try_ledge(st, wish_dir, probe, 0.3, 0.05, LEDGE_CATCH, vh)


## Take hold of a ladder within reach, or go on climbing the one in hand. False if
## there is nothing to climb, or this tick is where it ends; then it is an
## ordinary step.
static func _step_ladder(st: PlayerState, cmd: InputCmd, wish: Vector3, pressed: int, grounded: bool, want_crouch: bool, probe: MoveProbe, dt: float, speed_mult: float) -> bool:
	var ladder := probe.ladder_at(st.pos)
	if ladder == null or want_crouch or st.prone:
		st.climbing = false
		return false
	var rel := st.pos - ladder.foot
	var side := ladder.side()
	var off := rel.dot(ladder.out)
	var aside := rel.dot(side)
	var up := -wish.dot(ladder.out)
	var sprint := cmd.buttons & InputCmd.SPRINT != 0
	if not st.climbing:
		var leaving := st.vel.dot(ladder.out)
		var ahead := -(Basis(Vector3.UP, st.yaw).z)
		if up > 0.5 and off <= Ladder.STAND_OFF + CLIMB_GRAB and absf(aside) < 0.55 and leaving < 0.5 \
				and ahead.dot(ladder.out) < -0.2 and st.pos.y < ladder.top - 0.25:
			st.climbing = true # walked or jumped into it
		elif not grounded and not sprint and leaving > 0.3 and st.vel.y <= 0.0 and off > 0.0 \
				and st.pos.y > ladder.top - 0.9 and st.pos.y < ladder.top + 0.1:
			st.climbing = true # walked off the floor above
		else:
			return false
		st.sliding = false
	elif grounded and up < 0.1:
		st.climbing = false # back on the ground
		return false
	if pressed & InputCmd.JUMP != 0:
		st.climbing = false
		st.on_floor = false
		st.vel = ladder.out * CLIMB_PUSH_OFF.x + Vector3(0.0, CLIMB_PUSH_OFF.y, 0.0)
		return true

	# --- the last bit is a climb onto the floor
	if up > 0.3 and st.pos.y >= ladder.top - CLIMB_STEP_OFF:
		if _try_ledge(st, -ladder.out, probe, LEDGE_REACH, 0.02, LEDGE_MAX, Vector3.ZERO):
			st.climbing = false
			_step_vault(st, dt, sprint)
			return true

	var busy := cmd.buttons & (InputCmd.FIRE | InputCmd.AIM) != 0 and st.slot != PlayerState.SLOT_GRENADE
	st.sprinting = sprint and absf(up) > 0.3 and not busy and not st.crouched
	st.sprint_t = move_toward(st.sprint_t, 1.0 if st.sprinting else 0.0, dt / (SPRINT_IN if st.sprinting else SPRINT_OUT))
	var speed := CLIMB_SPEED
	if st.sprinting:
		speed = CLIMB_FAST_UP if up > 0.0 else CLIMB_FAST_DOWN
	# Not quite straight at it is as good as straight.
	var v := Vector3(0.0, clampf(up * 1.5, -1.0, 1.0) * speed * speed_mult, 0.0)
	v.y = minf(v.y, maxf(ladder.top - st.pos.y, 0.0) / dt)
	var over := wish.dot(side)
	if absf(over) > CLIMB_ASIDE:
		v = side * signf(over) * CLIMB_ASIDE_SPEED
	else:
		v += side * clampf(-aside * CLIMB_SETTLE, -2.0, 2.0)
	v += ladder.out * clampf((Ladder.STAND_OFF - off) * CLIMB_SETTLE, -2.0, 2.0)
	_slide_move(st.pos, v, dt, st.hull(), probe, false)
	st.pos = _out_pos
	st.vel = _out_vel
	st.on_floor = false
	return true


## How much of a body lying at `pos` with its legs towards `back` (level, one
## metre long) is inside a wall, in metres. Writes _lie_tilt, the slope from the
## head down to the feet.
static func lie_room(pos: Vector3, back: Vector3, ground_n: Vector3, probe: MoveProbe) -> float:
	var from := pos + Vector3(0.0, LIE_FEEL, 0.0)
	var side := Vector3(back.z, 0.0, -back.x) * 0.2
	var room := LIE_LENGTH
	var rises := 0.0
	for off: Vector3 in [side, -side]:
		var met := probe.ray(from + off, from + off + back * LIE_LENGTH)
		if met.is_empty():
			continue
		var n: Vector3 = met.normal
		var far: float = (met.position - from - off).dot(back)
		if n.y >= FLOOR_MIN_Y:
			# Ground that comes up behind. Lie along it, feet higher than head.
			var slope := -n.dot(back) / n.y
			rises = maxf(rises, LIE_FEEL + (LIE_LENGTH - far) * slope)
		else:
			room = minf(room, far)
	# What the ground under the legs does, as far back as they go.
	var reach := maxf(room - 0.1, 0.3)
	var tilt := atan((ground_n.x * back.x + ground_n.z * back.z) / ground_n.y)
	if rises > 0.0:
		tilt = -atan(rises / LIE_LENGTH)
		var up_along := probe.ray(from, from + back * LIE_LENGTH + Vector3(0.0, rises, 0.0))
		if not up_along.is_empty() and up_along.normal.y < FLOOR_MIN_Y:
			room = minf(room, (up_along.position - from).dot(back))
	elif reach > RADIUS:
		var at := from + back * reach
		var ground := probe.ray(at, at - Vector3(0.0, LIE_FEEL + reach, 0.0))
		if not ground.is_empty():
			tilt = atan((pos.y - ground.position.y) / reach)
	_lie_tilt = clampf(tilt, -LIE_TILT_MAX, LIE_TILT_MAX)
	return LIE_LENGTH - room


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
static func _slide_move(pos: Vector3, vel: Vector3, dt: float, hull: int, probe: MoveProbe, walking: bool) -> void:
	var time_left := dt
	var planes: Array[Vector3] = []
	var original := vel
	_out_blocked = false
	for _bump in MAX_BUMPS:
		var motion := vel * time_left
		var motion_len := motion.length()
		if motion_len < 0.00001:
			break
		if not probe.cast(pos, motion, hull):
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
static func _step_slide_move(pos: Vector3, vel: Vector3, dt: float, hull: int, probe: MoveProbe) -> void:
	_slide_move(pos, vel, dt, hull, probe, true)
	if not _out_blocked:
		return
	var flat_pos := _out_pos
	var flat_vel := _out_vel

	probe.cast(pos, Vector3(0.0, STEP_HEIGHT, 0.0), hull)
	var up := probe.travel.y
	if up < 0.02:
		return
	var raised := pos + Vector3(0.0, up, 0.0)
	_slide_move(raised, Vector3(vel.x, 0.0, vel.z), dt, hull, probe, true)
	var step_pos := _out_pos
	var step_vel := _out_vel
	if not probe.cast(step_pos, Vector3(0.0, -(up + 0.02), 0.0), hull) or probe.normal.y < FLOOR_MIN_Y:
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


## Feel for a ledge within `reach` metres of the hull along `dir` whose top is
## between `low` and `high` metres above the feet. Returns LEDGE_VAULT if there is
## a way over it, LEDGE_CLIMB if there is room to stand on it, or LEDGE_NONE.
## A window is a ledge too: the sill is the top and the crouched hull has to
## fit through the opening, a little to one side if need be.
static func find_ledge(pos: Vector3, dir: Vector3, probe: MoveProbe, reach: float, low := LEDGE_MIN, high := LEDGE_MAX) -> int:
	if not probe.cast(pos, dir * reach, MoveProbe.CROUCH) or absf(probe.normal.y) > 0.3:
		return LEDGE_NONE
	var n := Vector3(probe.normal.x, 0.0, probe.normal.z).normalized()
	var facing := -n.dot(dir)
	if facing < 0.5:
		return LEDGE_NONE
	var gap := probe.travel.length()
	var contact := pos + probe.travel
	var face := contact - n * RADIUS

	# How high is it...
	var at := face - n * 0.08
	var hit := probe.ray(Vector3(at.x, pos.y + high + 0.05, at.z), Vector3(at.x, pos.y + low, at.z))
	if hit.is_empty() or hit.normal.y < 0.5:
		return LEDGE_NONE
	var top: float = hit.position.y
	if top - pos.y > high:
		return LEDGE_NONE

	# ...and how deep?
	var depth := -1.0
	for k: float in [0.2, 0.35, 0.5, 0.65, 0.8, VAULT_DEPTH + 0.02]:
		var q := face - n * k
		if not probe.ray(Vector3(q.x, top + 0.25, q.z), Vector3(q.x, top - 0.3, q.z)).is_empty():
			continue
		# Past the far edge. Look back at it for the exact place.
		var back := probe.ray(Vector3(q.x, top - 0.1, q.z), Vector3(face.x, top - 0.1, face.z))
		depth = k if back.is_empty() else (back.position - face).dot(-n)
		break

	if depth >= 0.0:
		# Straight on the way we are going if it fits, otherwise square through,
		# a little to either side if the opening is not dead ahead.
		var past := depth + RADIUS * 2.0 + 0.1
		var side := Vector3(n.z, 0.0, -n.x)
		var ends: Array[Vector3] = []
		if facing > 0.7:
			ends.append(contact + dir * (past / facing))
		for off: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
			ends.append(contact - n * past + side * off)
		for lift: float in [0.02, 0.2, 0.4]:
			var over := Vector3(pos.x, top + lift, pos.z)
			if probe.cast(pos, over - pos, MoveProbe.CROUCH):
				break # no headroom on this side
			for end in ends:
				if probe.cast(over, Vector3(end.x, over.y, end.z) - over, MoveProbe.CROUCH):
					continue
				_ledge_top = over.y
				_ledge_near = maxf(gap + RADIUS - 0.1, 0.2)
				_ledge_to = Vector3(end.x, over.y, end.z)
				return LEDGE_VAULT

	# No way over. Is there somewhere to stand on top?
	var up := Vector3(pos.x, top + 0.02, pos.z)
	if probe.cast(pos, up - pos, MoveProbe.CROUCH) or probe.cast(up, dir * (gap + MANTLE_REACH), MoveProbe.CROUCH):
		return LEDGE_NONE
	var over := up + probe.travel
	if not probe.cast(over, Vector3(0.0, -0.3, 0.0), MoveProbe.CROUCH) or probe.normal.y < FLOOR_MIN_Y:
		return LEDGE_NONE
	_ledge_to = over + probe.travel
	_ledge_top = _ledge_to.y
	_ledge_near = maxf(gap + RADIUS - 0.1, 0.2)
	return LEDGE_CLIMB


## Vault or climb the ledge ahead if there is one. `moving` is the velocity to
## carry over it. Climbing is the same motion as a vault, except that it ends
## on top.
static func _try_ledge(st: PlayerState, dir: Vector3, probe: MoveProbe, reach: float, low: float, high: float, moving: Vector3) -> bool:
	if dir == Vector3.ZERO:
		return false
	var kind := find_ledge(st.pos, dir, probe, reach, low, high)
	if kind == LEDGE_NONE:
		return false
	var way := _ledge_to - st.pos
	way.y = 0.0
	way = way.normalized()
	var speed := maxf(moving.dot(way), 0.0)
	st.mantle_from = st.pos
	st.mantle_to = _ledge_to
	st.vaulting = true
	st.vault_top = _ledge_top
	st.vault_near = _ledge_near
	st.vault_in = clampf(speed, VAULT_IN_MIN, VAULT_OUT_MAX + 1.0)
	st.vault_out = clampf(speed, MANTLE_EXIT_SPEED, CLIMB_EXIT_MAX)
	if kind == LEDGE_VAULT:
		st.vault_out = clampf(speed, VAULT_OUT_MIN, VAULT_OUT_MAX)
		# Come off the far side already on the way down, or set down on
		# whatever is there if it is nearly as high.
		var drop := RADIUS * 0.5 * VAULT_FALL / st.vault_out
		if probe.cast(_ledge_to, Vector3(0.0, -0.35, 0.0), MoveProbe.CROUCH):
			drop = minf(drop, -probe.travel.y)
		st.mantle_to.y -= drop
	st.mantle_left = vault_duration(st)
	st.vel = Vector3.ZERO
	st.on_floor = false
	st.sliding = false
	st.crouched = true
	return true


static func vault_duration(st: PlayerState) -> float:
	var plan := _vault_plan(st)
	return plan.x + plan.w


## How a vault is paced, worked out from what the state carries, so that it
## comes out the same on every machine: seconds spent coming up to the ledge
## (x), the speed over the ground it starts at (y), the speed the edge is
## crossed at (z), and seconds from there to the far side (w).
##
## Legs only lift a body so fast. Started a stride away at a run, a vault keeps
## its pace all through. Started right up against the ledge, it slows while the
## body rises and picks up again on the way across.
static func _vault_plan(st: PlayerState) -> Vector4:
	var flat := Vector2(st.mantle_to.x - st.mantle_from.x, st.mantle_to.z - st.mantle_from.z).length()
	var height := maxf(st.vault_top - st.mantle_from.y, 0.0)
	var lift := height * lerpf(VAULT_LIFT_SLOW, VAULT_LIFT_FAST, clampf(st.vault_in / VAULT_OUT_MAX, 0.0, 1.0))
	var rise := maxf(maxf(st.vault_near / st.vault_in, lift), 0.05)
	var pace := st.vault_near / rise
	var from := minf(st.vault_in, pace * 3.0)
	var edge := minf((st.vault_in + st.vault_out) * 0.5, pace * 3.0 - from * 0.5)
	return Vector4(rise, from, edge, 2.0 * maxf(flat - st.vault_near, 0.0) / (edge + st.vault_out))


## One tick of a vault: up in time to clear the near edge, level across the
## top, and just starting to fall at the far edge, at a speed over the ground
## that never jumps.
static func _step_vault(st: PlayerState, dt: float, sprint_held: bool) -> void:
	var way := st.mantle_to - st.mantle_from
	way.y = 0.0
	var length := way.length()
	way /= maxf(length, 0.001)
	var plan := _vault_plan(st)
	var rise := plan.x
	var over := maxf(plan.w, 0.001)
	st.mantle_left = maxf(st.mantle_left - dt, 0.0)
	var t := rise + plan.w - st.mantle_left
	var y := st.vault_top
	var s := 0.0
	var speed := 0.0
	if t < rise:
		var u := t / rise
		var v := 1.0 - u
		var near := st.vault_near
		s = near * u * u * (3.0 - 2.0 * u) + rise * u * v * (plan.y * v - plan.z * u)
		speed = 6.0 * near * u * v / rise + plan.y * v * (1.0 - 3.0 * u) + plan.z * u * (3.0 * u - 2.0)
		y = lerpf(st.mantle_from.y, st.vault_top, u * u * (3.0 - 2.0 * u))
	else:
		var after := t - rise
		speed = lerpf(plan.z, st.vault_out, after / over)
		s = st.vault_near + (plan.z + speed) * 0.5 * after
		var off := clampf((s - length + RADIUS) / RADIUS, 0.0, 1.0)
		y = lerpf(st.vault_top, st.mantle_to.y, off * off)
	st.pos = Vector3(st.mantle_from.x + way.x * s, y, st.mantle_from.z + way.z * s)
	st.vel = way * speed
	st.crouched = true
	# Folding up as the feet come up, so the eyes rise once and do not dip.
	st.crouch_t = move_toward(st.crouch_t, 1.0, dt / rise)
	st.sprinting = false
	if not sprint_held:
		st.sprint_t = move_toward(st.sprint_t, 0.0, dt / SPRINT_OUT)
	st.on_floor = false
	if st.mantle_left <= 0.0:
		st.pos = st.mantle_to
		st.vel = way * st.vault_out
		st.on_floor = st.mantle_to.y >= st.vault_top
		if not st.on_floor:
			st.vel.y = -VAULT_FALL
		st.vaulting = false


## Airborne, holding jump and pushing into a wall: look for a ledge to climb.
static func _try_mantle(st: PlayerState, fwd: Vector3, probe: MoveProbe) -> void:
	var f := Vector3(fwd.x, 0.0, fwd.z).normalized()
	# There must be a wall right in front of us...
	if not probe.cast(st.pos, f * 0.3, st.hull()) or probe.normal.y > 0.3:
		return
	if probe.normal.dot(f) > -0.5:
		return
	# ...clear space above us...
	if probe.cast(st.pos, Vector3(0.0, MANTLE_MAX, 0.0), MoveProbe.CROUCH):
		if probe.travel.y < MANTLE_MIN:
			return
	var top := st.pos + probe.travel
	# ...room to move forward over the ledge...
	if probe.cast(top, f * MANTLE_REACH, MoveProbe.CROUCH):
		return
	var over := top + probe.travel
	# ...and a floor to land on.
	var drop := over.y - st.pos.y
	if not probe.cast(over, Vector3(0.0, -drop, 0.0), MoveProbe.CROUCH) or probe.normal.y < FLOOR_MIN_Y:
		return
	var target := over + probe.travel
	var height := target.y - st.pos.y
	if height < MANTLE_MIN or height > MANTLE_MAX:
		return
	st.vaulting = false
	st.vault_out = MANTLE_EXIT_SPEED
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
		st.vel = d.normalized() * st.vault_out if d.length_squared() > 0.0001 else Vector3.ZERO
		st.on_floor = true
