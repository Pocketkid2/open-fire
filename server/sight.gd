class_name Sight
extends RefCounted
## Which enemies each player is told about. A changed client can draw everything it
## is sent, so somebody who can be neither seen nor heard is not sent at all.
##
## It has to err on the side of telling: an enemy who turns up a moment late is
## worse for an honest player than one too many is good for a cheat. So it asks not
## only what a player sees now, but from everywhere they could be by the time the
## answer has reached them, and whoever has been seen is told of for a while longer.

## Ticks from one look for a player to the next, as long as there is time.
const EVERY := 6
## And how much time there is: sight lines a tick. With more to do than that
## everybody waits longer, and looks from further afield to make up for it.
const LINES := 800
## Whoever has waited longer than this is told of everybody: better than too late.
const TOO_LONG := 30
## Up to so many people there is time to look twice as closely.
const FEW := 10
## Ticks an enemy is told of after having last been seen or heard, and after a shot.
const KEEP := 60
const SHOT_KEEP := 90
## Metres at which feet are heard, running and walking. Standing still, crouching
## and lying down make no noise.
const RUN_HEARD := 60.0
const WALK_HEARD := 40.0
## How fast somebody can be away from where they were, in m/s, and how far at most
## that is worth looking from.
const PACE := 7.0
const REACH_MOST := 4.0
## How far behind a killer their victim's view of them hangs (ViewRig._watch).
const BEHIND := 3.6
## Lines from the eye itself to each enemy. From everywhere else it is one.
const FROM_EYE := 5

var server: GameServer
## For the numbers: how many enemies there were to tell of in all snapshots, how
## many of them were kept back, and the lines it took.
var total := 0
var hidden := 0
var lines := 0

var _turn := 0
var _closely := false
var _stuck := {} ## pids of those with a grenade on them, which everybody sees


## Whether `p` is told about `q`.
func tells(p: ServerPlayer, q: ServerPlayer) -> bool:
	if q.team == p.team or (p.watching >= 0 and not p.state.alive) or server.spotting.has(q.pid) or (q.pid == p.killer and not p.state.alive):
		return true
	return p.told.get(q.pid, -1) >= server.tick


## Once a tick: look for whoever is due.
func update() -> void:
	var people: Array[ServerPlayer] = []
	for p: ServerPlayer in server.players.values():
		if not p.is_bot:
			people.append(p)
	_closely = people.size() <= FEW
	_stuck.clear()
	for g in server.grenades:
		if g.host >= 0:
			_stuck[g.host] = true
	var spent := 0
	for i in people.size():
		if spent > LINES:
			_turn += i # they are first next time
			break
		var p := people[(_turn + i) % people.size()]
		if server.tick - p.looked >= EVERY:
			spent += _look(p)
	lines += spent


## Start afresh for `p`, who is somewhere else all of a sudden.
func renew(p: ServerPlayer) -> void:
	p.told.clear()
	p.lines.clear()
	p.looked = server.tick - EVERY


## `pid` is gone, and somebody else may get the number.
func forget(pid: int) -> void:
	for p: ServerPlayer in server.players.values():
		p.told.erase(pid)
		p.lines.erase(pid)


## Look round for `p`. Returns how many lines that took.
func _look(p: ServerPlayer) -> int:
	var now := server.tick
	var since := maxi(now - p.looked, 1)
	p.looked = now
	var views := _views(p, since)
	if views.is_empty() or since > TOO_LONG:
		for q: ServerPlayer in server.players.values():
			p.told[q.pid] = now + KEEP
		return 0
	var spent := 0
	for view: Array in views:
		spent += _look_from(p, view[0], view[1], view[2], since * NetConfig.TICK_DT)
	return spent


## The places `p` sees the world from: [eye, how far it will have gone, how far it
## could go to any side]. The dead see it over their killer's shoulder, and then from
## a lookout until they go back in (GameClient.done_watching).
func _views(p: ServerPlayer, since: int) -> Array[Array]:
	# Those they see are drawn INTERP_TICKS late, and what they do reaches the
	# server only after the news has reached them.
	var ahead := (since + NetConfig.INTERP_TICKS + p.ping_ms * NetConfig.TICK_RATE / 1000.0) * NetConfig.TICK_DT
	var reach := clampf(PACE * ahead, 1.0, REACH_MOST)
	if p.state.alive:
		return [[p.state.eye_pos(), p.state.vel * ahead, reach]]
	var out: Array[Array] = []
	var left := p.respawn_tick - server.tick
	if p.entered and left > -NetConfig.TICK_RATE:
		var killer: ServerPlayer = server.players.get(p.killer)
		if killer != null:
			out.append([killer.state.eye_pos(), killer.state.vel * ahead, maxf(reach, BEHIND)])
		else:
			out.append([p.state.eye_pos(), Vector3.ZERO, reach])
	if not p.entered or left < NetConfig.TICK_RATE / 2:
		var from := server.map.lookout_of(p.team)
		if not from.is_empty():
			out.append([from[0], Vector3.ZERO, 0.5])
	return out


func _look_from(p: ServerPlayer, eye: Vector3, going: Vector3, reach: float, wait: float) -> int:
	var now := server.tick
	var spots: Array[Vector3] = []
	var spent := 0
	for q: ServerPlayer in server.players.values():
		if q.team == p.team or not q.state.alive or p.told.get(q.pid, -1) == now + KEEP:
			continue
		if now - q.shot_tick < SHOT_KEEP or _stuck.has(q.pid) or heard(q.state, eye):
			p.told[q.pid] = now + KEEP
			continue
		# The line that was clear the last time mostly still is.
		var line: Array = p.lines.get(q.pid, [])
		if not line.is_empty():
			spent += 1
			if server.probe.view_clear(eye + line[0], q.state.pos + line[1]):
				p.told[q.pid] = now + KEEP
				continue
			p.lines.erase(q.pid)
		if spots.is_empty():
			spots = _spots(p.state if p.state.alive else null, eye, going, reach)
			spent += spots.size()
		spent += _search(p, q, eye, spots, wait)
	return spent


## Whether somebody with ears at `ear` hears the feet of `st`.
static func heard(st: PlayerState, ear: Vector3) -> bool:
	var pace := absf(st.vel.y) if st.climbing else Vector2(st.vel.x, st.vel.z).length()
	if pace < 0.5 or (st.crouched and not st.sliding) or not (st.on_floor or st.climbing):
		return false
	var far := RUN_HEARD if st.sprinting or st.sliding else WALK_HEARD
	return st.pos.distance_squared_to(ear) < far * far


## Where the eye at `eye` could be before long, besides there: somewhere along the
## way it is going, a few steps to any side, and higher up. Walls hold it back.
func _spots(st: PlayerState, eye: Vector3, going: Vector3, reach: float) -> Array[Vector3]:
	const ROUND := 6
	var out: Array[Vector3] = []
	going = going.limit_length(REACH_MOST * 1.5)
	for share: float in [1.0, 1.0, 1.0, 0.3, 0.6]:
		_spot(out, eye, going * share)
	var turn := server.rng.randf() * TAU
	for i in ROUND:
		var far := reach if i % 2 == 0 else reach * 0.5
		_spot(out, eye, Vector3(cos(turn + i * TAU / ROUND) * far, 0.0, sin(turn + i * TAU / ROUND) * far))
	_spot(out, eye, Vector3(0.0, 0.9 + (PlayerMotor.EYE_STAND - st.eye_height() if st != null else 0.0), 0.0))
	return out


func _spot(out: Array[Vector3], eye: Vector3, off: Vector3) -> void:
	var far := off.length()
	if far < 0.3:
		return
	var hit := server.probe.ray(eye, eye + off)
	if not hit.is_empty():
		far = eye.distance_to(hit.position) - 0.15
		if far < 0.3:
			return
	out.append(eye + off.normalized() * far)


## Look for `q` from the eye, at several parts of them, and from each of the other
## spots at any one of those. They too go on moving until the next look, `wait` seconds.
func _search(p: ServerPlayer, q: ServerPlayer, eye: Vector3, spots: Array[Vector3], wait: float) -> int:
	var st := q.state
	var rng := server.rng
	var shift := st.vel * wait
	var head := st.pos + Vector3(0.0, Hitbox.head_y(st.crouch_t), 0.0)
	var chest := Hitbox.chest(st.pos, st.crouch_t, st.yaw, st.lie_tilt)
	var foot := Hitbox.foot(st.pos, st.crouch_t, st.yaw, st.lie_tilt)
	var side := (chest - eye).cross(Vector3.UP).normalized()
	var wide := Hitbox.TORSO_R + shift.length()
	var many := FROM_EYE + spots.size() * (2 if _closely else 1)
	for i in many:
		var from := eye if i < FROM_EYE else spots[(i - FROM_EYE) % spots.size()]
		var to: Vector3
		# The head comes up over cover and the shoulders round it.
		match i if i < FROM_EYE else rng.randi_range(-1, 3):
			1, 2:
				var out := wide * rng.randf_range(0.6, 1.0) * (1.0 if rng.randi() % 2 == 0 else -1.0)
				to = chest + side * out + Vector3(0.0, rng.randf_range(-0.3, 0.3), 0.0)
			3:
				to = foot + side * rng.randf_range(-0.2, 0.2) + Vector3(0.0, rng.randf_range(0.1, 0.5), 0.0)
			4:
				to = chest + shift
			_:
				to = head + shift * rng.randf() + side * rng.randf_range(-0.2, 0.2) + Vector3(0.0, rng.randf_range(-0.1, 0.2), 0.0)
		if server.probe.view_clear(from, to):
			p.told[q.pid] = server.tick + KEEP
			p.lines[q.pid] = [from - eye, to - st.pos]
			return i + 1
	return many
