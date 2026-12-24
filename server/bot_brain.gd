class_name BotBrain
extends RefCounted
## Server-side bot. A bot produces the same InputCmd a human client would and
## goes through exactly the same simulation, so bots exercise the real game
## rules and cannot do anything a player could not.
##
## Behaviour: walk the navmesh between points of interest, notice enemies in
## view after a reaction delay, then strafe and shoot with imperfect, smoothed aim.

const DT := NetConfig.TICK_DT
const NAMES: Array[String] = [
	"Alder", "Birch", "Cedar", "Dune", "Fennel", "Gale", "Hazel", "Iris",
	"Juniper", "Kite", "Lark", "Moss", "Nimbus", "Onyx", "Pike", "Quill",
	"Rowan", "Sorrel", "Thistle", "Umber", "Vale", "Wren", "Yarrow", "Zinc",
]
const VIEW_RANGE := 110.0
const FOV_DOT := 0.2 # about 78 degrees either side
## How often a bot looks for somebody to fight, in ticks. This is most of what a
## bot costs: a line has to be traced to everyone in front of it.
const LOOK_EVERY := 8
## Someone it is fighting is watched more closely, and that takes only one line.
const WATCH_EVERY := 4
## With them in view it glances round for somebody nearer.
const GLANCE_EVERY := 16
const FORGET_TICKS := 45
## A trip to a place on the map is walked to its end, however many stairs that
## takes, and given up only after this many ticks. A hunt is aimed afresh every
## few seconds, since whoever is hunted moves.
const TRIP_TICKS := 2400

## 0 = easy, 1 = hard.
var skill := 0.5
## "" plays normally. "still" and "strafe" are target dummies for tests.
var mode := ""
var me: ServerPlayer
var server: GameServer
var rng := RandomNumberGenerator.new()

var _seq := 0
var _yaw := 0.0
var _pitch := 0.0

var _target: ServerPlayer
var _lost_ticks := 0
var _react_tick := 0
var _last_seen := Vector3.ZERO
var _has_last_seen := false
var _alert_pos := Vector3.ZERO
var _alert_until := 0

var _path := PackedVector3Array()
var _path_i := 0
var _has_goal := false
var _repath_tick := 0

var _strafe := 1.0
var _strafe_until := 0
var _crouch_until := 0
var _slide_until := 0
var _stuck_ref := Vector3.ZERO
var _stuck_check_tick := 0
var _stuck_count := 0
var _unstick_until := 0
var _unstick_dir := 1.0

var _aim_err := Vector2.ZERO
var _aim_err_goal := Vector2.ZERO
var _aim_err_until := 0
var _burst_until := 0
var _pause_until := 0
var _semi_next := 0
var _shots_seen := 0
var _aimed := 0 ## ticks a sniper has had this shot lined up
var _aim_need := 0 ## and how many it wants

## How a bot works the trigger. It goes by the kind of weapon in its hands.
const FIRE_HOLD := 0 ## assault rifles: the trigger stays down while the sights are on
const FIRE_SHORT_BURSTS := 1 ## SMGs: a few rounds, a breath, a few more
const FIRE_RANGE_BURSTS := 2 ## other automatics: long bursts up close, short ones far off
const FIRE_SINGLE := 3 ## marksman rifles, shotguns, pistols: one shot at a time, briskly
const FIRE_SETTLED := 4 ## sniper rifles: stop, hold the sights on them a good while, one careful shot, a long wait
## A sniper's aim wanders this much less than anyone else's.
const SETTLED_STEADINESS := 0.35
## It stands still from this many ticks before the rifle is ready again.
const SETTLE_TICKS := 24
## Then it keeps the sights on the target for this many ticks before it shoots,
## at no skill and at full skill, and up to AIM_VARIES more. Out of sight that
## runs back down, this much faster than it went up.
const AIM_TICKS_EASY := 180.0
const AIM_TICKS_HARD := 60.0
const AIM_VARIES := 30
const AIM_FADES := 3
## A bot worse than this keeps its shots off people's heads: it does not fire
## with its sights over their shoulders and this near the middle of the head
## (metres). They all aim at the chest, but aim wanders and guns climb.
const HEADSHOT_SKILL := 0.5
const HEAD_BERTH := 0.5
## A shotgun is held until the shell will land: the distance at which its
## aimed pattern has spread to a circle of this radius (metres), about a body
## across. A choke tightens the pattern, so it reaches further.
const SHOTGUN_PATTERN_RADIUS := 0.44
## Further out than its range by this much, a bot with a shotgun runs.
const CLOSING_SPRINT_MARGIN := 3.0


static func fire_style(def: WeaponDef) -> int:
	match def.weapon_class:
		WeaponDef.CLASS_ASSAULT:
			return FIRE_HOLD if def.automatic else FIRE_SINGLE
		WeaponDef.CLASS_SMG:
			return FIRE_SHORT_BURSTS if def.automatic else FIRE_SINGLE
		WeaponDef.CLASS_SNIPER:
			return FIRE_SETTLED
	return FIRE_RANGE_BURSTS if def.automatic else FIRE_SINGLE


## How close the target has to be before a bot fires this weapon. Only a
## shotgun has a limit. It follows from the pattern, not from which muzzle is
## fitted: the bare gun 10 m, a duckbill 12 m (the same pellets over three
## quarters of the area), a half choke 13 m, a full choke 20 m. Birdshot
## spreads wider and brings it in; a slug has no pattern to wait for. Never past
## the range at which the shell has nothing left.
static func engage_range(def: WeaponDef) -> float:
	if def.weapon_class != WeaponDef.CLASS_SHOTGUN:
		return INF
	if def.is_slug():
		return def.range_far
	var across := tan(deg_to_rad(maxf(def.spread_ads, 0.05))) * sqrt(maxf(def.spread_wide * def.spread_tall, 0.01))
	return minf(SHOTGUN_PATTERN_RADIUS / across, def.range_far)


func on_spawn() -> void:
	_yaw = me.state.yaw
	_pitch = 0.0
	_target = null
	_lost_ticks = 0
	_has_goal = false
	_path = PackedVector3Array()
	_stuck_ref = me.state.pos
	_stuck_check_tick = 0
	_stuck_count = 0
	_unstick_until = 0
	_alert_until = 0
	_shots_seen = me.state.shots
	_burst_until = 0
	_pause_until = 0
	_semi_next = 0
	_aim_afresh()


## A sniper starts lining up a shot from the beginning.
func _aim_afresh() -> void:
	_aimed = 0
	_aim_need = int(lerpf(AIM_TICKS_EASY, AIM_TICKS_HARD, skill)) + rng.randi_range(0, AIM_VARIES)


func on_hurt(from: Vector3, tick: int) -> void:
	_alert_pos = from
	_alert_until = tick + 120


func on_heard(from: Vector3, tick: int) -> void:
	if _target == null and tick > _alert_until:
		_alert_pos = from
		_alert_until = tick + 90


func think(tick: int) -> InputCmd:
	var cmd := InputCmd.new()
	_seq += 1
	cmd.seq = _seq
	cmd.render_tick = tick
	var st := me.state
	if not st.alive:
		cmd.yaw = _yaw
		cmd.pitch = _pitch
		return cmd

	if mode != "":
		# Target dummy: face where it spawned, optionally pace side to side.
		cmd.yaw = _yaw
		if mode == "strafe":
			cmd.move_x = 127 if ((tick + me.pid * 37) / 100) % 2 == 0 else -127
		cmd.quantize()
		return cmd

	var eye := st.eye_pos()
	var def := st.def()
	if _target != null and not _target.state.alive:
		_target = null
		_lost_ticks = 0
	if tick < me.dazzled_until:
		# Blinded: down, and wait for it to pass.
		_target = null
		cmd.buttons = InputCmd.CROUCH
		cmd.yaw = _yaw
		cmd.pitch = _pitch
		cmd.quantize()
		return cmd
	var in_view := _target != null and _lost_ticks == 0
	if (tick + me.pid) % (GLANCE_EVERY if in_view else LOOK_EVERY) == 0:
		_look_around(tick, eye)
	elif _target != null and (tick + me.pid) % WATCH_EVERY == 0:
		_keep_track(_sees(_target, eye))

	var buttons := 0
	var move := Vector2.ZERO # x = strafe, y = forward
	var want_yaw := _yaw
	var want_pitch := 0.0
	var turn_scale := 1.0

	if _target != null:
		# ---------------------------------------------------------- combat
		var ts := _target.state
		var visible := _lost_ticks == 0
		var aim_at := Hitbox.chest(ts.pos, ts.crouch_t, ts.yaw, ts.lie_tilt) if visible else _last_seen + Vector3(0.0, 1.2, 0.0)
		var dist := eye.distance_to(aim_at)
		var style := fire_style(def)
		# Out of a shotgun's range: no shooting, close the distance.
		var engage := engage_range(def)
		var closing := visible and dist > engage
		if visible:
			# Lead a moving target and hold over for bullet drop.
			aim_at += ts.vel * def.flight_time(dist) * lerpf(0.5, 1.0, skill)
			aim_at.y += def.drop_at(dist)
		var to := aim_at - eye
		want_yaw = atan2(-to.x, -to.z)
		want_pitch = atan2(to.y, Vector2(to.x, to.z).length())

		# Wandering aim error: bigger when easy, when the target moves, and when we move.
		if tick >= _aim_err_until:
			var base := lerpf(3.2, 0.7, skill)
			var moving := 1.0 + Vector2(ts.vel.x, ts.vel.z).length() * 0.12 + Vector2(st.vel.x, st.vel.z).length() * 0.08
			var mag := deg_to_rad(base * moving)
			if style == FIRE_SETTLED:
				mag *= SETTLED_STEADINESS
			_aim_err_goal = Vector2(rng.randfn(0.0, mag), rng.randfn(0.0, mag * 0.6))
			_aim_err_until = tick + rng.randi_range(14, 34)
		_aim_err = _aim_err.lerp(_aim_err_goal, 0.12)
		# Every shot knocks the aim up and aside, and it takes a moment to come
		# back. A long burst climbs off a distant target; a short one does not.
		if st.shots != _shots_seen:
			_shots_seen = st.shots
			var kick := lerpf(1.6, 0.6, skill)
			_aim_err += Vector2(deg_to_rad(def.recoil_yaw) * rng.randf_range(-1.0, 1.0), deg_to_rad(def.recoil_pitch)) * kick
		want_yaw += _aim_err.x
		want_pitch += _aim_err.y

		# Keep a range that suits the weapon, and strafe.
		var prefer := clampf(def.range_near * 0.8, 5.0, 32.0)
		var melee := def.is_melee()
		if melee:
			prefer = 1.0 # get right in
		elif st.ammo() == 0 and st.reserve() == 0 and (tick + me.pid) % 20 == 0:
			# Nothing left for this gun: the other one, then the knife.
			buttons |= InputCmd.SLOT_B if st.slot == 0 else InputCmd.SLOT_C
		if dist > prefer * 1.5:
			move.y = 1.0
		elif dist < prefer * 0.5:
			move.y = -1.0
		if tick >= _strafe_until:
			_strafe = -_strafe if rng.randf() < 0.75 else _strafe
			_strafe_until = tick + rng.randi_range(22, 70)
			if rng.randf() < 0.15 * skill and dist > 12.0:
				_crouch_until = tick + rng.randi_range(40, 90)
		move.x = _strafe
		if closing:
			move.y = 1.0
			if dist > engage + CLOSING_SPRINT_MARGIN:
				buttons |= InputCmd.SPRINT
		elif tick < _crouch_until:
			buttons |= InputCmd.CROUCH
			move.x *= 0.3
		# A sniper stops dead to take the shot.
		var settling := style == FIRE_SETTLED and visible and tick >= _react_tick and tick >= _semi_next - SETTLE_TICKS
		if settling:
			move = Vector2.ZERO

		if not visible:
			_aimed = maxi(_aimed - AIM_FADES, 0)
		else:
			var aim := dist > 11.0 or style == FIRE_SETTLED
			if def.weapon_class == WeaponDef.CLASS_SHOTGUN and not def.is_slug():
				# From the hip up close, sights up for the far half of its range.
				aim = dist > def.range_near and not closing
			if aim and not melee:
				buttons |= InputCmd.AIM
			# Shoot when the crosshair is actually close to the target.
			var view_dir := Basis.from_euler(Vector3(_pitch, _yaw, 0.0)) * Vector3.FORWARD
			var off := view_dir.angle_to(to.normalized())
			var tolerance := atan(0.45 / maxf(dist, 1.0)) + deg_to_rad(1.2)
			var steady := not _too_high(view_dir, to, ts)
			if style == FIRE_SETTLED:
				# Only when the sights are right on, fully up, and nothing is moving.
				tolerance = atan(0.25 / maxf(dist, 1.0)) + deg_to_rad(0.15)
				steady = steady and st.aim_t >= 0.95 and Vector2(st.vel.x, st.vel.z).length() < 0.6
				if steady and tick >= _semi_next:
					_aimed += 1
				steady = steady and _aimed >= _aim_need
			# Bots carry grenades like everyone else but never throw them.
			if melee:
				if tick >= _react_tick and dist < def.reach + 0.3 and off < def.swing_across():
					buttons |= InputCmd.FIRE
			elif not closing and tick >= _react_tick and off < tolerance and steady and st.reload_left <= 0.0:
				if pull_trigger(tick, def, dist):
					buttons |= InputCmd.FIRE
					_aim_afresh()
	else:
		# ---------------------------------------------------------- roam
		if (not _has_goal or tick >= _repath_tick) and not st.climbing:
			_pick_goal(tick)
		var wp := _next_waypoint(st.pos)
		if _has_goal:
			var to_wp := wp - st.pos
			to_wp.y = 0.0
			var d := to_wp.length()
			if d > 0.05:
				want_yaw = atan2(-to_wp.x, -to_wp.z)
			var facing := absf(angle_difference(_yaw, want_yaw))
			move.y = 1.0 if facing < 1.2 else 0.25
			var remaining := _path_remaining(st.pos)
			if facing < 0.4 and remaining > 9.0 and not _ladder_down(st):
				buttons |= InputCmd.SPRINT
				if tick >= _slide_until + 240 and st.sprint_t > 0.95 and rng.randf() < 0.004:
					_slide_until = tick + 40
			if tick < _slide_until:
				buttons |= InputCmd.SPRINT | InputCmd.CROUCH
		if tick < _alert_until:
			# Something shot at us or made noise: turn to look, keep moving.
			var to_alert := _alert_pos - eye
			want_yaw = atan2(-to_alert.x, -to_alert.z)
			want_pitch = atan2(to_alert.y, Vector2(to_alert.x, to_alert.z).length())
			move = Vector2(0.0, 0.0)
			turn_scale = 1.4
		# Top up between fights.
		if st.reload_left <= 0.0 and st.reserve() > 0 and st.ammo() < def.mag_size * 0.45 and (tick + me.pid) % 30 == 0:
			buttons |= InputCmd.RELOAD
		# Out of everything for this gun: swap to one that has something, or
		# failing that the knife.
		if (tick + me.pid) % 30 == 0 and (def.is_melee() or (st.ammo() == 0 and st.reserve() == 0)):
			if st.ammo_a + st.reserve_a > 0:
				if st.slot != 0:
					buttons |= InputCmd.SLOT_A
			elif st.ammo_b + st.reserve_b > 0:
				if st.slot != 1:
					buttons |= InputCmd.SLOT_B
			elif st.slot != PlayerState.SLOT_MELEE:
				buttons |= InputCmd.SLOT_C
		_check_stuck(tick, st, move)

	if st.climbing:
		# Up or down and nothing else, whoever is shooting.
		var way := _climb_way(st).rotated(Vector3.UP, -_yaw)
		move = Vector2(way.x, -way.z)
		buttons &= ~InputCmd.CROUCH
	elif tick < _unstick_until:
		move = Vector2(_unstick_dir, 1.0)
		if (tick & 15) == 0:
			buttons |= InputCmd.JUMP
	# In a fire: out of it, before anything else.
	var away := _out_of_fire(st)
	if away != Vector2.ZERO:
		move = away
		buttons &= ~(InputCmd.CROUCH | InputCmd.AIM)

	# Turn like a hand on a mouse: fast when far off, easing in, with a speed cap.
	var max_step := deg_to_rad(lerpf(160.0, 520.0, skill)) * DT * turn_scale
	var k := lerpf(0.13, 0.32, skill)
	_yaw = wrapf(_yaw + clampf(angle_difference(_yaw, want_yaw) * k, -max_step, max_step), -PI, PI)
	_pitch = clampf(_pitch + clampf((want_pitch - _pitch) * k, -max_step, max_step), -1.4, 1.4)

	if move.length_squared() > 1.0:
		move = move.normalized()
	cmd.move_x = roundi(move.x * 127.0)
	cmd.move_y = roundi(move.y * 127.0)
	cmd.buttons = buttons
	cmd.yaw = _yaw
	cmd.pitch = _pitch
	cmd.quantize()
	return cmd


## Which way to step to get out of a fire that burns this bot, or zero.
func _out_of_fire(st: PlayerState) -> Vector2:
	if server == null:
		return Vector2.ZERO
	for z in server.probe.zones:
		if z.smoke or z.dud or (z.team == me.team and z.owner != me.pid) or not z.burns(st.pos):
			continue
		var out := Vector3(st.pos.x - z.pos.x, 0.0, st.pos.z - z.pos.z)
		if out.length() < 0.2:
			out = Vector3(sin(_yaw), 0.0, cos(_yaw))
		out = out.normalized()
		# Straight away from the middle, or as near to that as the walls allow.
		var chest := st.pos + Vector3(0.0, 1.0, 0.0)
		for turn: float in [0.0, 0.9, -0.9, 1.8, -1.8, PI]:
			var dir := out.rotated(Vector3.UP, turn)
			if server.probe.line_clear(chest, chest + dir * 1.2):
				var here := dir.rotated(Vector3.UP, -_yaw)
				return Vector2(here.x, -here.z)
	return Vector2.ZERO


## Whether a shot now would be one at the head from a bot not good enough to go
## for it: the sights are over the shoulders and near the head. It waits for them
## to come back down. `to` is where it aims, at the chest. Of somebody lying
## down the head may be all there is to shoot at.
func _too_high(view_dir: Vector3, to: Vector3, ts: PlayerState) -> bool:
	if skill >= HEADSHOT_SKILL or ts.crouch_t > 1.0:
		return false
	var head := to + Vector3(0.0, Hitbox.head_y(ts.crouch_t) - Hitbox.chest_y(ts.crouch_t), 0.0)
	var neck := head + Vector3(0.0, Hitbox.NECK, 0.0)
	return view_dir.y > neck.normalized().y and view_dir.angle_to(head) < atan(HEAD_BERTH / head.length())


## Whether the trigger is down this tick, given that the sights are on the
## target. Keeps the rhythm of bursts and single shots between calls.
func pull_trigger(tick: int, def: WeaponDef, dist: float) -> bool:
	var per_shot := def.shot_interval() / DT
	match fire_style(def):
		FIRE_HOLD:
			return true
		FIRE_SHORT_BURSTS:
			if tick >= _pause_until:
				# Three to six rounds, then a breath: shorter when they are close.
				_burst_until = tick + ceili(rng.randi_range(3, 6) * per_shot)
				_pause_until = _burst_until + (rng.randi_range(4, 8) if dist < 6.0 else rng.randi_range(10, 22))
			return tick < _burst_until
		FIRE_RANGE_BURSTS:
			if tick >= _pause_until:
				# Longer bursts up close, short ones at range.
				_burst_until = tick + int(remap(clampf(dist, 5.0, 60.0), 5.0, 60.0, 50.0, 14.0))
				_pause_until = _burst_until + (0 if dist < 9.0 else rng.randi_range(8, 20))
			return tick < _burst_until
		FIRE_SETTLED:
			if tick < _semi_next:
				return false
			# Work the action, then take a good while finding the next shot.
			_semi_next = tick + int(per_shot) + rng.randi_range(int(lerpf(80.0, 40.0, skill)), int(lerpf(140.0, 80.0, skill)))
			return true
	if tick < _semi_next:
		return false
	# One pull at a time; a burst-fire weapon gets through its burst in between.
	_semi_next = tick + maxi(2, int(def.cycle_time() / DT) + rng.randi_range(1, int(lerpf(14.0, 4.0, skill))))
	return true


## The nearest enemy in view becomes the target, though the one it has already
## is worth some extra distance.
func _look_around(tick: int, eye: Vector3) -> void:
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var candidates: Array[ServerPlayer] = []
	var scores := PackedFloat32Array()
	for q: ServerPlayer in server.players.values():
		if q.team == me.team or not q.state.alive:
			continue
		var to := q.state.pos - me.state.pos
		var d := to.length()
		if d > VIEW_RANGE or d < 0.01:
			continue
		if q != _target and d > 5.0 and fwd.dot(to / d) < FOV_DOT:
			continue
		candidates.append(q)
		scores.append(d * (0.6 if q == _target else 1.0))
	# Nearest first, so that the first one in view settles it.
	var best: ServerPlayer = null
	while best == null and not candidates.is_empty():
		var nearest := 0
		for i in range(1, scores.size()):
			if scores[i] < scores[nearest]:
				nearest = i
		if _sees(candidates[nearest], eye):
			best = candidates[nearest]
		candidates.remove_at(nearest)
		scores.remove_at(nearest)
	if best != null and best != _target:
		_target = best
		# Looking less often finds people a little later. The delay makes up for it.
		var delay := lerpf(1.2, 0.2, skill) + rng.randf() * 0.2
		_react_tick = tick + int(delay / DT) - (LOOK_EVERY - WATCH_EVERY) / 2
		_burst_until = 0
		_pause_until = 0
		_aim_afresh()
	if _target != null:
		_keep_track(best != null)


func _sees(q: ServerPlayer, eye: Vector3) -> bool:
	return server.probe.sees(eye, q.state.pos, q.state.crouch_t, q.state.yaw, q.state.lie_tilt)


## Whether the target is in view, every WATCH_EVERY ticks.
func _keep_track(seen: bool) -> void:
	if seen:
		_lost_ticks = 0
		_last_seen = _target.state.pos
		_has_last_seen = true
		return
	_lost_ticks += WATCH_EVERY
	if _lost_ticks > FORGET_TICKS:
		_target = null
		_lost_ticks = 0
		_has_goal = false # go and look where we last saw them


func _pick_goal(tick: int) -> void:
	var map := server.map
	var goal := me.state.pos
	var trip := false
	var r := rng.randf()
	if _has_last_seen and r < 0.45:
		goal = _last_seen
		_has_last_seen = false
	elif r < 0.85 and not map.hotspots.is_empty():
		goal = map.hotspots[rng.randi() % map.hotspots.size()]
		goal += Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0))
		trip = true
	else:
		# Hunt: head for wherever an enemy is right now.
		var enemies: Array[ServerPlayer] = []
		for q: ServerPlayer in server.players.values():
			if q.team != me.team and q.state.alive:
				enemies.append(q)
		if enemies.is_empty():
			if not map.hotspots.is_empty():
				goal = map.hotspots[rng.randi() % map.hotspots.size()]
		else:
			goal = enemies[rng.randi() % enemies.size()].state.pos
	_path = map.find_path(me.state.pos, map.closest_nav_point(goal))
	_path_i = 1
	_has_goal = _path.size() >= 2
	_repath_tick = tick + (30 if not _has_goal else TRIP_TICKS if trip else rng.randi_range(240, 420))


## Which way to push on the ladder in hand: into the rungs to go up, away from
## them to go down. On to the next place on the way, or as before without one.
func _climb_way(st: PlayerState) -> Vector3:
	var ladder := server.probe.ladder_at(st.pos)
	if ladder == null:
		return Vector3.ZERO
	var up := st.vel.y > 0.0
	if _has_goal and _path_i < _path.size():
		up = _path[_path_i].y > st.pos.y + 0.1
	return -ladder.out if up else ladder.out


## Where to walk to get up to `wp`: the middle of the rungs, if a ladder goes there.
func _foot_of_ladder(pos: Vector3, wp: Vector3) -> Vector3:
	if server != null and server.probe != null:
		for l in server.probe.ladders:
			if absf(l.foot.y - pos.y) < 0.6 and absf(l.top - wp.y) < 0.8 and l.foot.distance_to(pos) < 3.0 and l.upper_end().distance_to(wp) < 1.6:
				return l.foot + l.out * 0.15
	return wp


## The ladder whose foot or head this is, if any.
func _ladder_by(pos: Vector3) -> Ladder:
	if server == null or server.probe == null:
		return null
	for l in server.probe.ladders:
		var rel := pos - l.foot
		var off := rel.dot(l.out)
		if off > -0.9 and off < Ladder.REACH and absf(rel.dot(l.side())) < Ladder.SIDE_REACH and pos.y > l.foot.y - 0.5 and pos.y < l.top + 0.5:
			return l
	return null


## Whether the next stretch is down a ladder. Nobody gets hold of one at a run.
func _ladder_down(st: PlayerState) -> bool:
	if not _has_goal or _path_i >= _path.size():
		return false
	var next := _path[_path_i]
	return next.y < st.pos.y - 1.6 and Vector2(next.x - st.pos.x, next.z - st.pos.z).length() < 1.6


func _next_waypoint(pos: Vector3) -> Vector3:
	if me.state.climbing and _has_goal:
		return pos + _climb_way(me.state)
	while _has_goal:
		if _path_i >= _path.size():
			_has_goal = false
			break
		var wp := _path[_path_i]
		var flat := Vector2(wp.x - pos.x, wp.z - pos.z).length()
		if flat >= 0.75:
			return wp if wp.y - pos.y < 1.6 else _foot_of_ladder(pos, wp)
		if absf(wp.y - pos.y) >= 1.6:
			var ladder := _ladder_by(pos)
			if ladder != null:
				return pos + ladder.out * signf(pos.y - wp.y) - ladder.side() * (pos - ladder.foot).dot(ladder.side())
			# Right under it or over it: pushed off a landing, say. There is no
			# getting there from here, so think again.
			_has_goal = false
			break
		_path_i += 1
	return pos


func _path_remaining(pos: Vector3) -> float:
	if not _has_goal or _path_i >= _path.size():
		return 0.0
	var total := pos.distance_to(_path[_path_i])
	for i in range(_path_i, _path.size() - 1):
		total += _path[i].distance_to(_path[i + 1])
	return total


func _check_stuck(tick: int, st: PlayerState, move: Vector2) -> void:
	if tick < _stuck_check_tick:
		return
	var first := _stuck_check_tick == 0 # just spawned, and had no time to get anywhere
	_stuck_check_tick = tick + 40
	if first:
		return
	var moved := st.pos.distance_to(_stuck_ref)
	_stuck_ref = st.pos
	if move.length_squared() < 0.01 or moved > 0.5:
		_stuck_count = 0
		return
	_stuck_count += 1
	_unstick_until = tick + 28
	_unstick_dir = 1.0 if rng.randf() < 0.5 else -1.0
	if _stuck_count >= 3:
		_stuck_count = 0
		_has_goal = false
