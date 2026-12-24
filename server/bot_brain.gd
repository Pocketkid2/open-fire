class_name BotBrain
extends RefCounted
## Server-side bot. A bot produces the same InputCmd a human client would and
## goes through exactly the same simulation, so bots exercise the real game
## rules and cannot do anything a player could not.
##
## Behaviour: walk the navmesh between points of interest, notice enemies in
## view after a reaction delay, then strafe and shoot with imperfect, smoothed aim.
## `skill` makes all of that better, and from certain values on a bot does things
## it did not do before: see the constants called ..._SKILL, and UNLOCKS.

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
const STUCK_FORGOTTEN := 240 ## ticks of getting on after being stuck
const STEPS_STRAIGHT := 1.8 ## metres from the next place on its way
const LISTENS_AGAIN := 180 ## ticks it goes on its way after stopping for a noise, whatever it hears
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
## With points or a hill to fight over, how often it goes for one of those when
## it has nowhere to be, and how often after somebody it has lost sight of.
const FOR_THE_POINTS := 0.85
const AFTER_SOMEBODY := 0.2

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

var _target: ServerPlayer ## whom it is fighting
var _lost_ticks := 0
## Somebody it has seen and will turn to at _react_tick. Until then it goes on
## with whatever it was doing.
var _noticed: ServerPlayer
var _noticed_at := Vector3.ZERO
var _react_tick := 0
var _last_seen := Vector3.ZERO
var _has_last_seen := false
## Where a noise or a bullet came from. It looks that way between these ticks.
var _alert_pos := Vector3.ZERO
var _alert_from := 0
var _alert_until := 0
var _alert_hurt := false ## it was a bullet

var _path := PackedVector3Array()
var _path_i := 0
var _has_goal := false
var _repath_tick := 0
var _rest_until := 0 ## standing about until this tick
var _rest_yaw := 0.0 ## and looking this way
var _watch_there := false ## it has just lost sight of somebody

var _strafe := 0.0 ## the way it steps in a fight: -1 left, 1 right, 0 not at all
var _strafe_was := 1.0 ## and the last way it did
var _strafe_until := 0
var _crouch_until := 0
var _swap_next := 0 ## not another gun before this tick
var _chase := PackedVector3Array() ## the way to somebody out of its gun's range
var _chase_i := 0
var _chase_until := 0
var _stuck_ref := Vector3.ZERO
var _stuck_check_tick := 0
var _stuck_count := 0
var _stuck_last := 0 ## when it last was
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
var _at_head := false ## going for the head in this fight

var _grenade: Grenade ## the nearest one it has seen that could hurt it
var _grenade_tick := 0 ## when it has taken that in
var _wants_throw := false ## it will throw a grenade in this life, if there is an occasion
var _plan := -1 ## which way of throwing it is thinking through, or -1
var _plan_off := INF ## how far from _throw_spot the best one so far ends up
var _plan_pitch := 0.0
var _throw_spot := Vector3.ZERO
var _throw_next := 0 ## not before this tick
var _throw_had := 0 ## grenades it had before the one it is throwing, 0 when it is not

## With this many rounds in, a gun loaded one by one is worth firing again.
const ENOUGH_IN := 2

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
## Further out than its gun's range by this much, a bot runs.
const CLOSING_SPRINT_MARGIN := 3.0
## It thinks of the way to them afresh this often, in ticks.
const CHASE_TICKS := 60
## An SMG or a pistol is held until its bullets do this much of the difference
## between their most and their least damage.
const SHORT_GUN_REACH := 0.5
## A sniper rifle is no use on somebody nearer than this, in metres: the bot takes
## its other gun, and has the rifle back out once they are this much further away.
const SNIPER_LEAST := 15.0
const SNIPER_AGAIN := 6.0
## No bot changes guns more often than this, in ticks.
const SWAP_TICKS := 90
## In a fight a bot steps to one side for between so many ticks, then stands for
## between so many before it steps again, more often than not the other way.
const STEP_TICKS := [60, 140]
const STAND_TICKS := [35, 90]
const OTHER_WAY := 0.65
## Where it was going, it stands and looks about for between so many ticks before
## it goes anywhere else: after a walk, in a place it is there to take or keep,
## and after a fight.
const REST_WALK := [40, 110]
const REST_PLACE := [120, 300]
const REST_FIGHT := [25, 60]
## It looks where it can see this far, if there is such a way.
const LOOK_ABOUT := 14.0

## Seconds until a bot does anything about somebody it has seen or been hit by,
## at no skill and at full skill, and up to REACTION_VARIES more.
const REACTION_EASY := 1.2
const REACTION_HARD := 0.2
const REACTION_VARIES := 0.2
## Somebody this near to where a bullet came from is whoever it was waiting for.
const EXPECTED_WITHIN := 6.0
## The share of its fights in which a bot at full skill goes for the head. That
## goes down to none at HEADSHOT_SKILL.
const HEAD_FIGHTS := 0.25
## The skill from which bots carry each class of gun. The rest are for everybody,
## and so is the first gun there is, whatever its class.
const UNLOCKS := {
	WeaponDef.CLASS_ASSAULT: 0.15,
	WeaponDef.CLASS_SHOTGUN: 0.25,
	WeaponDef.CLASS_SMG: 0.35,
	WeaponDef.CLASS_MACHINE_GUN: 0.4,
	WeaponDef.CLASS_SNIPER: 0.5,
}
## From here on a bot whose gun is empty goes for somebody this close with its
## melee weapon.
const MELEE_SKILL := 0.6
const MELEE_WITHIN := 5.0
## Better than this it stays away from live grenades and fires. Worse than
## RECKLESS_SKILL it drifts towards them, at no skill with this share of its
## walking speed, from this far away.
const WARY_SKILL := 0.7
const RECKLESS_SKILL := 0.2
const RECKLESS_PULL := 0.5
const RECKLESS_WITHIN := 12.0
## How far outside the reach of a grenade is far enough.
const GRENADE_BERTH := 0.5
## From here on it throws a frag or a smoke grenade itself, in this share of its
## lives and never more than one.
const GRENADE_SKILL := 0.75
const THROW_CHANCE := 0.17
## It tries this many throws in its head, one a tick, from the lowest to the
## highest, and takes the best if that ends up near enough.
const THROW_TRIES := 16
const THROW_LOW := -0.6
const THROW_HIGH := 1.3
const THROW_NEAR := 2.5


static func fire_style(def: WeaponDef) -> int:
	match def.weapon_class:
		WeaponDef.CLASS_ASSAULT:
			return FIRE_HOLD if def.automatic else FIRE_SINGLE
		WeaponDef.CLASS_SMG:
			return FIRE_SHORT_BURSTS if def.automatic else FIRE_SINGLE
		WeaponDef.CLASS_SNIPER:
			return FIRE_SETTLED
	return FIRE_RANGE_BURSTS if def.automatic else FIRE_SINGLE


## How close the target has to be before a bot fires this weapon. SMGs, pistols
## and shotguns have a limit. That of a shotgun follows from the pattern, not
## from which muzzle is fitted: the bare gun 10 m, a duckbill 12 m (the same
## pellets over three quarters of the area), a half choke 13 m, a full choke
## 20 m. Birdshot spreads wider and brings it in; a slug has no pattern to wait
## for. Never past the range at which the shell has nothing left.
static func engage_range(def: WeaponDef) -> float:
	if def.weapon_class == WeaponDef.CLASS_SMG or def.weapon_class == WeaponDef.CLASS_PISTOL:
		return lerpf(def.range_near, def.range_far, SHORT_GUN_REACH)
	if def.weapon_class != WeaponDef.CLASS_SHOTGUN:
		return INF
	if def.is_slug():
		return def.range_far
	var across := tan(deg_to_rad(maxf(def.spread_ads, 0.05))) * sqrt(maxf(def.spread_wide * def.spread_tall, 0.01))
	return minf(SHOTGUN_PATTERN_RADIUS / across, def.range_far)


## Whether a bot of that skill carries this gun. None knows how to lob grenades
## with a launcher.
static func may_carry(def: WeaponDef, with_skill: float) -> bool:
	return not def.launches() and (with_skill >= UNLOCKS.get(def.weapon_class, 0.0) or def.id == WeaponDB.primaries[0])


## One of `ids` that it may carry.
func pick_gun(ids: Array[int]) -> int:
	var open := ids.filter(func(id: int) -> bool: return may_carry(WeaponDB.get_def(id), skill))
	return open[rng.randi() % open.size()] if not open.is_empty() else ids[0]


## The kind of grenade it carries: one it can use, if it can.
func pick_grenade() -> int:
	var known := WeaponDB.grenades.filter(func(id: int) -> bool: return skill < GRENADE_SKILL or _can_use(WeaponDB.get_def(id)))
	return known[rng.randi() % known.size()] if not known.is_empty() else WeaponDB.grenade_id


## The frag, which is the first grenade there is, and smoke.
static func _can_use(def: WeaponDef) -> bool:
	return def.id == WeaponDB.grenade_id or def.effect == WeaponDef.EFFECT_SMOKE


func on_spawn() -> void:
	_yaw = me.state.yaw
	_pitch = 0.0
	_target = null
	_noticed = null
	_lost_ticks = 0
	_has_goal = false
	_path = PackedVector3Array()
	_stuck_ref = me.state.pos
	_stuck_check_tick = 0
	_stuck_count = 0
	_unstick_until = 0
	_alert_until = 0
	_alert_hurt = false
	_grenade = null
	_wants_throw = skill >= GRENADE_SKILL and rng.randf() < THROW_CHANCE
	_throw_had = 0
	_throw_next = 0
	_plan = -1
	_shots_seen = me.state.shots
	_burst_until = 0
	_pause_until = 0
	_semi_next = 0
	_swap_next = 0
	_strafe = 0.0
	_strafe_until = 0
	_rest_until = 0
	_chase = PackedVector3Array()
	_chase_until = 0
	_aim_afresh()


## A sniper starts lining up a shot from the beginning.
func _aim_afresh() -> void:
	_aimed = 0
	_aim_need = int(lerpf(AIM_TICKS_EASY, AIM_TICKS_HARD, skill)) + rng.randi_range(0, AIM_VARIES)


func on_hurt(from: Vector3, tick: int) -> void:
	# One surprise is enough: more bullets do not put it off any further.
	if tick > _alert_until or not _alert_hurt:
		_alert_from = tick + _reaction()
	_alert_hurt = true
	_alert_pos = from
	_alert_until = maxi(tick, _alert_from) + 120


func on_heard(from: Vector3, tick: int) -> void:
	if _target == null and tick > _alert_until + LISTENS_AGAIN:
		_alert_from = tick + _reaction()
		_alert_hurt = false
		_alert_pos = from
		_alert_until = _alert_from + 90


## Ticks from something happening to doing anything about it.
func _reaction() -> int:
	return int((lerpf(REACTION_EASY, REACTION_HARD, skill) + rng.randf() * REACTION_VARIES) / DT)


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
		_has_goal = false # the way it was going starts somewhere else
		_rest(tick, REST_FIGHT)
	if tick < me.dazzled_until:
		# Blinded: down, and wait for it to pass.
		_target = null
		_noticed = null
		cmd.buttons = _without_sliding(st, InputCmd.CROUCH)
		cmd.yaw = _yaw
		cmd.pitch = _pitch
		cmd.quantize()
		return cmd
	if _noticed != null and not _noticed.state.alive:
		_noticed = null
	if _noticed != null and tick >= _react_tick:
		_engage()
	var in_view := _target != null and _lost_ticks == 0
	if (tick + me.pid) % (GLANCE_EVERY if in_view else LOOK_EVERY) == 0:
		_look_around(tick, eye)
	elif _target != null and (tick + me.pid) % WATCH_EVERY == 0:
		_keep_track(_sees(_target, eye))
	if (tick + me.pid) % WATCH_EVERY == 0:
		_watch_grenades(tick, eye)

	var buttons := 0
	var move := Vector2.ZERO # x = strafe, y = forward
	var want_yaw := _yaw
	var want_pitch := 0.0
	var turn_scale := 1.0

	if _target != null:
		# ---------------------------------------------------------- combat
		var ts := _target.state
		var visible := _lost_ticks == 0
		var aim_at := _last_seen + Vector3(0.0, 1.2, 0.0)
		if visible:
			aim_at = ts.pos + Vector3(0.0, Hitbox.head_y(ts.crouch_t), 0.0) if _at_head and _good_for_heads(def) else Hitbox.chest(ts.pos, ts.crouch_t, ts.yaw, ts.lie_tilt)
		var dist := eye.distance_to(aim_at)
		var style := fire_style(def)
		# Out of the gun's range: no shooting, close the distance.
		var engage := engage_range(def)
		var closing := dist > engage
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
			if dist > MELEE_WITHIN * 1.5 and (tick + me.pid) % 20 == 0:
				buttons |= _loaded_gun(st)
			elif dist > def.reach:
				buttons |= InputCmd.SPRINT
		elif st.ammo() == 0 and skill >= MELEE_SKILL and visible and dist < MELEE_WITHIN:
			if (tick + me.pid) % 4 == 0:
				buttons |= InputCmd.SLOT_C
		elif st.ammo() == 0 and st.reserve() == 0:
			# Nothing left for this gun: the other one, or else up to them if it can
			# do something there.
			if (tick + me.pid) % 20 == 0:
				buttons |= _loaded_gun(st)
			if skill >= MELEE_SKILL and _loaded_gun(st) == 0:
				prefer = 1.0
		elif visible:
			buttons |= _gun_for(tick, st, dist)
		if dist > prefer * 1.5:
			move.y = 1.0
		elif dist < prefer * 0.5:
			move.y = -1.0
		_step_aside(tick, st, dist)
		move.x = _strafe
		if closing:
			var way := _way_to(tick, st.pos, ts.pos if visible else _last_seen)
			if dist > engage + CLOSING_SPRINT_MARGIN:
				buttons |= InputCmd.SPRINT
				# It looks where it runs.
				if way != Vector3.ZERO:
					want_yaw = _yaw_to(way)
					want_pitch = 0.0
				move = Vector2(0.0, 1.0)
			else:
				move = Vector2(0.0, 1.0) if way == Vector3.ZERO else _seen_from_here(way)
		elif tick < _crouch_until:
			buttons |= InputCmd.CROUCH
			move.x *= 0.3
		# A sniper stops dead to take the shot.
		var settling := style == FIRE_SETTLED and visible and tick >= _semi_next - SETTLE_TICKS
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
			if melee:
				if dist < def.reach + 0.3 and off < def.swing_across():
					buttons |= InputCmd.FIRE
			elif not closing and off < tolerance and steady and (st.reload_left <= 0.0 or (def.loads_singly() and st.ammo() >= ENOUGH_IN)):
				if pull_trigger(tick, def, dist):
					buttons |= InputCmd.FIRE
					_aim_afresh()
		_think_of_throwing(tick, st, ts.pos if visible else _last_seen, visible)
		_stuck_ref = Vector3.INF # where it was before the fight says nothing
	else:
		# ---------------------------------------------------------- roam
		if _watch_there:
			_watch_there = false
			_rest(tick, REST_FIGHT)
			_rest_yaw = _yaw_to(_last_seen - eye)
		var resting := tick < _rest_until and st.on_floor and not st.climbing
		if (not _has_goal or tick >= _repath_tick) and not st.climbing and not resting:
			_pick_goal(tick)
		var was_going := _has_goal
		var wp := _next_waypoint(st.pos)
		if was_going and not _has_goal and _path_i >= _path.size():
			_rest(tick, REST_WALK if _place_here() == null else REST_PLACE)
		if resting:
			want_yaw = _rest_yaw
			turn_scale = 0.5
		if _has_goal:
			var to_wp := wp - st.pos
			to_wp.y = 0.0
			var d := to_wp.length()
			if d > 0.05:
				want_yaw = atan2(-to_wp.x, -to_wp.z)
			var facing := absf(angle_difference(_yaw, want_yaw))
			move.y = 1.0 if facing < 1.2 else 0.25
			if d > 0.05 and d < STEPS_STRAIGHT:
				# Straight at it, whichever way it looks. One that turns slowly would
				# otherwise run rings round it for ever.
				move = _seen_from_here(to_wp / d)
			var remaining := _path_remaining(st.pos)
			if facing < 0.4 and remaining > 9.0 and not _ladder_down(st):
				buttons |= InputCmd.SPRINT
		if tick >= _alert_from and tick < _alert_until:
			# Something shot at us or made noise: turn to look, keep moving.
			var to_alert := _alert_pos - eye
			want_yaw = atan2(-to_alert.x, -to_alert.z)
			want_pitch = atan2(to_alert.y, Vector2(to_alert.x, to_alert.z).length())
			move = Vector2(0.0, 0.0)
			turn_scale = 1.4
		# Top up between fights.
		if st.reload_left <= 0.0 and st.reserve() > 0 and st.ammo() < def.mag_size * 0.45 and (tick + me.pid) % 30 == 0:
			buttons |= InputCmd.RELOAD
		# Out of everything for this gun, or done with the knife or the sidearm.
		if (tick + me.pid) % 30 == 0 and (def.is_melee() or (st.ammo() == 0 and st.reserve() == 0) or (st.slot == 1 and st.ammo_a + st.reserve_a > 0)):
			buttons |= _loaded_gun(st)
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
	if _throw_had > 0:
		if _throwing(tick, st):
			# Hands and eyes are on the grenade, and the feet stand still.
			want_yaw = _yaw_to(_throw_spot - eye)
			want_pitch = _plan_pitch
			move = Vector2.ZERO
			buttons = InputCmd.GRENADE if _hold_pin(st) else 0
	# In a fire: out of it, before anything else.
	var away := _out_of_fire(st)
	if away != Vector2.ZERO:
		move = away
		buttons &= ~(InputCmd.CROUCH | InputCmd.AIM)
	elif not st.climbing:
		if skill > WARY_SKILL:
			away = _clear_of_grenade(tick, st)
			if away != Vector2.ZERO:
				move = away
				buttons = (buttons & ~(InputCmd.CROUCH | InputCmd.AIM | InputCmd.FIRE)) | InputCmd.SPRINT
			else:
				var past := _around_hazards(tick, st, move)
				if past != move:
					# Held up by that, not stuck: no jumping, least of all into it.
					_stuck_ref = Vector3.INF
					_unstick_until = 0
					buttons &= ~InputCmd.JUMP
				move = past
		elif skill < RECKLESS_SKILL:
			move = _drift(tick, st, move)

	# Turn like a hand on a mouse: fast when far off, easing in, with a speed cap.
	var max_step := deg_to_rad(lerpf(160.0, 520.0, skill)) * DT * turn_scale
	var k := lerpf(0.13, 0.32, skill)
	_yaw = wrapf(_yaw + clampf(angle_difference(_yaw, want_yaw) * k, -max_step, max_step), -PI, PI)
	_pitch = clampf(_pitch + clampf((want_pitch - _pitch) * k, -max_step, max_step), -1.4, 1.4)

	if move.length_squared() > 1.0:
		move = move.normalized()
	cmd.move_x = roundi(move.x * 127.0)
	cmd.move_y = roundi(move.y * 127.0)
	cmd.buttons = _without_sliding(st, buttons)
	cmd.yaw = _yaw
	cmd.pitch = _pitch
	cmd.quantize()
	return cmd


static func _yaw_to(to: Vector3) -> float:
	return atan2(-to.x, -to.z)


## The key for a gun that still has rounds, or 0 if there is none but the one in
## hand.
func _loaded_gun(st: PlayerState) -> int:
	if st.slot != 0 and st.ammo_a + st.reserve_a > 0:
		return InputCmd.SLOT_A
	if st.slot != 1 and st.ammo_b + st.reserve_b > 0:
		return InputCmd.SLOT_B
	return 0


## The key for the gun that suits somebody this far away, or 0 if that is the one
## in hand. It is about sniper rifles: up close anything else is better.
func _gun_for(tick: int, st: PlayerState, dist: float) -> int:
	if tick < _swap_next or st.slot > 1 or st.ammo_a + st.reserve_a == 0:
		return 0
	if WeaponDB.get_def(st.wpn_a, st.mods_a).weapon_class != WeaponDef.CLASS_SNIPER:
		return 0
	var key := 0
	if st.slot == 0 and dist < SNIPER_LEAST and st.ammo_b + st.reserve_b > 0:
		key = InputCmd.SLOT_B
	elif st.slot == 1 and dist > SNIPER_LEAST + SNIPER_AGAIN:
		key = InputCmd.SLOT_A
	if key != 0:
		_swap_next = tick + SWAP_TICKS
	return key


## Ducking at a run is a slide, and bots do not slide: they slow down first.
static func _without_sliding(st: PlayerState, buttons: int) -> int:
	if buttons & InputCmd.CROUCH and st.sprint_t > 0.0 and Vector2(st.vel.x, st.vel.z).length() > PlayerMotor.SLIDE_ENTER_SPEED - 0.5:
		return buttons & ~InputCmd.CROUCH
	return buttons


## In a fight: a few steps to one side, a stop, a few more. Never on into a wall
## or over an edge.
func _step_aside(tick: int, st: PlayerState, dist: float) -> void:
	if tick >= _strafe_until:
		if _strafe != 0.0:
			_strafe = 0.0
			_strafe_until = tick + rng.randi_range(STAND_TICKS[0], STAND_TICKS[1])
			if rng.randf() < 0.3 * skill and dist > 12.0:
				_crouch_until = _strafe_until
		else:
			_strafe = -_strafe_was if rng.randf() < OTHER_WAY else _strafe_was
			_strafe_was = _strafe
			_strafe_until = tick + rng.randi_range(STEP_TICKS[0], STEP_TICKS[1])
	if _strafe != 0.0 and server != null and (tick + me.pid) % WATCH_EVERY == 0 and st.on_floor:
		var chest := st.pos + Vector3(0.0, 1.0, 0.0)
		var there := chest + _in_the_world(Vector2(_strafe, 0.0)) * 1.2
		if not server.probe.line_clear(chest, there) or server.probe.line_clear(there, there + Vector3.DOWN * 2.2):
			_strafe = 0.0
			_strafe_until = tick + rng.randi_range(STAND_TICKS[0], STAND_TICKS[1])


## The direction to walk in from `pos` to get to `goal`, or zero if there is no
## way there or no map to ask.
func _way_to(tick: int, pos: Vector3, goal: Vector3) -> Vector3:
	if server == null or server.map == null:
		return Vector3.ZERO
	if tick >= _chase_until:
		_chase_until = tick + CHASE_TICKS
		_chase = server.map.find_path(pos, server.map.closest_nav_point(goal))
		_chase_i = 1
	while _chase_i < _chase.size():
		var to := _chase[_chase_i] - pos
		to.y = 0.0
		if to.length() > 0.75:
			return to.normalized()
		_chase_i += 1
	return Vector3.ZERO


## Whether this gun is one to aim at the head with. A shell full of shot is for
## the middle of somebody.
func _good_for_heads(def: WeaponDef) -> bool:
	return not def.is_melee() and (def.weapon_class != WeaponDef.CLASS_SHOTGUN or def.is_slug())


# ------------------------------------------------------------------ hazards

## Whether this fire burns this bot.
func _burnt_by(z: Zone) -> bool:
	return not z.smoke and not z.dud and (z.team != me.team or z.owner == me.pid)


## Which way to step to get out of a fire that burns this bot, or zero.
func _out_of_fire(st: PlayerState) -> Vector2:
	if server == null:
		return Vector2.ZERO
	for z in server.probe.zones:
		if _burnt_by(z) and z.burns(st.pos):
			return _way_from(st, z.pos)
	return Vector2.ZERO


## Which way to step to get away from `middle`: straight, or as near to that as
## the walls allow. Zero if they do not.
func _way_from(st: PlayerState, middle: Vector3) -> Vector2:
	var out := Vector3(st.pos.x - middle.x, 0.0, st.pos.z - middle.z)
	if out.length() < 0.2:
		out = Vector3(sin(_yaw), 0.0, cos(_yaw))
	out = out.normalized()
	var chest := st.pos + Vector3(0.0, 1.0, 0.0)
	for turn: float in [0.0, 0.9, -0.9, 1.8, -1.8, PI]:
		var dir := out.rotated(Vector3.UP, turn)
		if server.probe.line_clear(chest, chest + dir * 1.2):
			return _seen_from_here(dir)
	return Vector2.ZERO


## A direction in the world as this bot's (strafe, forward), and back.
func _seen_from_here(dir: Vector3) -> Vector2:
	var here := dir.rotated(Vector3.UP, -_yaw)
	return Vector2(here.x, -here.z)


func _in_the_world(move: Vector2) -> Vector3:
	return Vector3(move.x, 0.0, -move.y).rotated(Vector3.UP, _yaw)


## Look out for live grenades that could hurt it: the nearest in view is the one
## it minds, once it has had time to take that in.
func _watch_grenades(tick: int, eye: Vector3) -> void:
	if server == null or (skill <= WARY_SKILL and skill >= RECKLESS_SKILL):
		return
	var found: Grenade = null
	var nearest := RECKLESS_WITHIN
	for g in server.grenades:
		var def := WeaponDB.get_def(g.weapon)
		if g.dud or g.host == me.pid or (g.team == me.team and g.owner != me.pid) or not (def.is_explosive() or def.effect == WeaponDef.EFFECT_FIRE):
			continue
		var d := g.pos.distance_to(me.state.pos)
		if d < nearest and server.probe.line_clear(eye, g.pos + Vector3(0.0, 0.1, 0.0)):
			nearest = d
			found = g
	if found != null and _grenade == null:
		_grenade_tick = tick + _reaction()
	_grenade = found


## How near to a grenade is too near.
static func _grenade_reach(g: Grenade) -> float:
	return WeaponDB.get_def(g.weapon).range_far + GRENADE_BERTH


## Which way to run from a live grenade, or zero.
func _clear_of_grenade(tick: int, st: PlayerState) -> Vector2:
	if _grenade == null or tick < _grenade_tick or _grenade.pos.distance_to(st.pos) > _grenade_reach(_grenade):
		return Vector2.ZERO
	return _way_from(st, _grenade.pos)


## `move` without walking into a fire or up to a live grenade: round it if there
## is a way, or else not at all.
func _around_hazards(tick: int, st: PlayerState, move: Vector2) -> Vector2:
	if server == null or move == Vector2.ZERO:
		return move
	var minds := _grenade != null and tick >= _grenade_tick
	if not minds and server.probe.zones.is_empty():
		return move
	var way := _in_the_world(move)
	var length := way.length()
	way /= length
	var chest := st.pos + Vector3(0.0, 1.0, 0.0)
	# Further ahead the faster it goes, so as to stop in time.
	var ahead := 1.2 + Vector2(st.vel.x, st.vel.z).length() * 0.25
	for turn: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
		var dir := way.rotated(Vector3.UP, turn)
		if minds and _grenade.pos.distance_to(st.pos + dir * 1.2) < minf(_grenade_reach(_grenade), _grenade.pos.distance_to(st.pos)):
			continue
		if _burns_on_the_way(st.pos, dir, ahead):
			continue
		if turn == 0.0:
			return move
		if server.probe.line_clear(chest, chest + dir * 1.2):
			return _seen_from_here(dir * length)
	return Vector2.ZERO


## Whether there is fire anywhere on the next `length` metres along `dir`.
func _burns_on_the_way(from: Vector3, dir: Vector3, length: float) -> bool:
	for z in server.probe.zones:
		if not _burnt_by(z):
			continue
		for i in range(1, ceili(length / 0.6) + 1):
			if z.burns(from + dir * minf(i * 0.6, length)):
				return true
	return false


## `move`, a little drawn to the nearest fire or live grenade in view.
func _drift(tick: int, st: PlayerState, move: Vector2) -> Vector2:
	if server == null or move == Vector2.ZERO:
		return move
	var at := Vector3.INF
	if _grenade != null and tick >= _grenade_tick:
		at = _grenade.pos
	for z in server.probe.zones:
		if _burnt_by(z) and z.pos.distance_to(st.pos) < minf(RECKLESS_WITHIN, at.distance_to(st.pos)) \
				and server.probe.line_clear(st.eye_pos(), z.pos + Vector3(0.0, 0.3, 0.0)):
			at = z.pos
	if not at.is_finite():
		return move
	var to := Vector3(at.x - st.pos.x, 0.0, at.z - st.pos.z)
	return move + _seen_from_here(to.normalized()) * RECKLESS_PULL * (1.0 - skill / RECKLESS_SKILL)


# ------------------------------------------------------------------ throwing

## In a fight, now and then: a frag after an enemy who has just got out of sight,
## or smoke half-way to one who is in view and far off.
func _think_of_throwing(tick: int, st: PlayerState, enemy: Vector3, visible: bool) -> void:
	if not _wants_throw or _throw_had > 0 or tick < _throw_next or server == null:
		return
	if st.grenades == 0 or not st.on_floor or st.climbing or st.hands_full() or st.equip_left > 0.0:
		_plan = -1
		return
	var def := WeaponDB.get_def(st.nade)
	if _plan < 0:
		var smoke := def.effect == WeaponDef.EFFECT_SMOKE
		var far := st.pos.distance_to(enemy)
		if visible != smoke or far < (12.0 if smoke else def.range_far + 2.0) or not _can_use(def):
			return
		_throw_spot = st.pos.lerp(enemy, 0.5) if smoke else enemy
		_plan = 0
		_plan_off = INF
	# One throw a tick, thought through to the end.
	var pitch := lerpf(THROW_LOW, THROW_HIGH, float(_plan) / (THROW_TRIES - 1))
	var ev := ShotEvent.new()
	ev.origin = st.eye_pos()
	ev.dir = DetRng.cone(_yaw_to(_throw_spot - ev.origin), pitch, 0.0, 0)
	ev.weapon = st.nade
	ev.fuse = def.fuse_ticks() - ceili((WeaponSim.THROW_TIME - WeaponSim.THROW_RELEASE) / DT)
	var g := Grenade.thrown(ev, Vector3.ZERO, server.probe, 0, me.pid, me.team)
	while g.fuse > 0 and not g.resting:
		g.step(server.probe, DT)
	var off := g.pos.distance_to(_throw_spot)
	# Never one that comes back to it.
	if off < _plan_off and (not def.is_explosive() or g.pos.distance_to(st.pos) > _grenade_reach(g)):
		_plan_off = off
		_plan_pitch = pitch
	_plan += 1
	if _plan < THROW_TRIES:
		return
	_plan = -1
	_throw_next = tick + 90
	if _plan_off < THROW_NEAR:
		_throw_had = st.grenades


## Whether the throw is still going on. It is over when the grenade has left the
## hand, or when nothing has come of it for a while.
func _throwing(tick: int, st: PlayerState) -> bool:
	if st.grenades < _throw_had:
		_wants_throw = false
		_throw_had = 0
	elif tick > _throw_next + 90 and not st.throwing():
		_throw_had = 0
	return _throw_had > 0


## Whether the key for the grenade is down: from the start until the pin is out and
## the bot looks where it means to throw. It does not wait for ever.
func _hold_pin(st: PlayerState) -> bool:
	if st.throw_left > 0.0:
		return false
	if st.cook == 0:
		return true
	var fuse := WeaponDB.get_def(st.nade).fuse_ticks()
	var there := absf(angle_difference(_yaw, _yaw_to(_throw_spot - st.eye_pos()))) < 0.03 and absf(_pitch - _plan_pitch) < 0.03
	return not there and st.cook > fuse / 2


# ------------------------------------------------------------------ shooting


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
		scores.append(d * (0.6 if q == _target or q == _noticed else 1.0))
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
	if best != null and best == _target:
		_noticed = null
	elif best != null:
		if best != _noticed:
			_noticed = best
			var expected := _alert_hurt and tick >= _alert_from and tick < _alert_until and best.state.pos.distance_to(_alert_pos) < EXPECTED_WITHIN
			# Looking less often finds people a little later. The delay makes up for it.
			_react_tick = tick + (0 if expected else _reaction() - (LOOK_EVERY - WATCH_EVERY) / 2)
		_noticed_at = best.state.pos
	if _target != null:
		_keep_track(best == _target or _sees(_target, eye))


## Turn to whoever it has noticed.
func _engage() -> void:
	_target = _noticed
	_noticed = null
	_last_seen = _noticed_at
	_has_last_seen = true
	_lost_ticks = 0
	_burst_until = 0
	_pause_until = 0
	_plan = -1
	_strafe = 0.0
	_strafe_until = 0
	_chase_until = 0
	_at_head = rng.randf() < HEAD_FIGHTS * (skill - HEADSHOT_SKILL) / (1.0 - HEADSHOT_SKILL)
	_aim_afresh()
	_keep_track(_sees(_target, me.state.eye_pos()))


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
		_watch_there = true


func _pick_goal(tick: int) -> void:
	var map := server.map
	var goal := me.state.pos
	var trip := false
	var r := rng.randf()
	var place := _place_to_take()
	if place != null:
		goal = _within(place)
		trip = true
	elif _has_last_seen and r < 0.45:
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


## Stand here for a bit, and look the way one can see furthest of a few.
func _rest(tick: int, between: Array) -> void:
	_rest_until = tick + rng.randi_range(between[0], between[1])
	_rest_yaw = _yaw
	if server == null or server.probe == null:
		return
	var eye := me.state.eye_pos()
	for i in 4:
		var yaw := _yaw + rng.randf_range(-2.2, 2.2)
		if server.probe.line_clear(eye, eye + Vector3(-sin(yaw), 0.0, -cos(yaw)) * LOOK_ABOUT):
			_rest_yaw = yaw
			return


## The point or hill it stands in, or null.
func _place_here() -> Objective:
	if server != null:
		for o in server.objectives:
			if o.has(me.state.pos):
				return o
	return null


## Which point to go for, or the hill, or null for something else to do. It
## stays in one until its team has it, and otherwise goes for what the other team
## has or is getting, and for one close by rather than one far off.
func _place_to_take() -> Objective:
	if server.objectives.is_empty() or rng.randf() > FOR_THE_POINTS or _has_last_seen and rng.randf() < AFTER_SOMEBODY:
		return null
	var best: Objective = null
	var most := 0.0
	for o in server.objectives:
		var ours := o.owner == me.team and absf(o.hold) >= 1.0 and not o.contested()
		if not ours and o.has(me.state.pos):
			return o
		var wish := rng.randf() * (0.3 if ours else 1.0) / (20.0 + o.pos.distance_to(me.state.pos))
		if wish > most:
			most = wish
			best = o
	return best


## Somewhere to stand in it.
func _within(o: Objective) -> Vector3:
	for i in 5:
		var out := Vector2.from_angle(rng.randf() * TAU) * o.radius * 0.8 * sqrt(rng.randf())
		var at := server.map.closest_nav_point(o.pos + Vector3(out.x, 0.3, out.y))
		if o.has(at):
			return at
	return o.pos


## Which way to push on the ladder in hand: into the rungs to go up, away from
## them to go down. On to the next place on the way, or as before without one.
func _climb_way(st: PlayerState) -> Vector3:
	var ladder := server.probe.ladder_at(st.pos)
	if ladder == null:
		return Vector3.ZERO
	var up := st.vel.y > 0.0
	if _has_goal and _path_i < _path.size():
		# The way runs a little above the floor: somebody nearly down is not to go up
		# again for that.
		up = _path[_path_i].y > maxf(st.pos.y + 0.1, ladder.foot.y + 0.6)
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
		if absf(wp.y - pos.y) >= 1.6 and not _hangs_over(wp, pos):
			var ladder := _ladder_by(pos)
			if ladder != null:
				return pos + ladder.out * signf(pos.y - wp.y) - ladder.side() * (pos - ladder.foot).dot(ladder.side())
			# Right under it or over it: pushed off a landing, say. There is no
			# getting there from here, so think again.
			_has_goal = false
			break
		_path_i += 1
	return pos


## The way across hilly ground cuts corners, and can pass well over a hollow. Whether
## that is why `wp` is so far above: there is nothing under it but the ground here.
func _hangs_over(wp: Vector3, pos: Vector3) -> bool:
	if wp.y < pos.y or server == null or server.probe == null:
		return false
	var under := server.probe.ray(wp + Vector3.UP * 0.5, Vector3(wp.x, pos.y - 1.5, wp.z))
	return not under.is_empty() and absf(under.position.y - pos.y) < 1.2


func _path_remaining(pos: Vector3) -> float:
	if not _has_goal or _path_i >= _path.size():
		return 0.0
	var total := pos.distance_to(_path[_path_i])
	for i in range(_path_i, _path.size() - 1):
		total += _path[i].distance_to(_path[i + 1])
	return total


func _check_stuck(tick: int, st: PlayerState, move: Vector2) -> void:
	if move.length_squared() < 0.01:
		_stuck_ref = Vector3.INF # it means to stand there
	if tick < _stuck_check_tick:
		return
	var first := _stuck_check_tick == 0 # just spawned, and had no time to get anywhere
	_stuck_check_tick = tick + 40
	if first:
		return
	var moved := st.pos.distance_to(_stuck_ref)
	_stuck_ref = st.pos
	if moved > 0.5:
		# Stepping aside is not getting on: it may walk back into the same corner.
		if tick - _stuck_last > STUCK_FORGOTTEN:
			_stuck_count = 0
		return
	_stuck_last = tick
	_stuck_count += 1
	_unstick_until = tick + 28
	_unstick_dir = 1.0 if rng.randf() < 0.5 else -1.0
	if _stuck_count >= 3:
		_stuck_count = 0
		_has_goal = false
