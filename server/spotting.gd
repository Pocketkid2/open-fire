class_name Spotting
extends RefCounted
## Players pointed out to the other side. Pressing the key spots every enemy in
## view close to the crosshair, and the whole team then sees them marked. It
## lasts for as long as anyone on that team has them in view, and LAST_TICKS more.
##
## Whether somebody can still be seen is asked a few times a second, of whoever
## saw them last first, so that it seldom takes more than a ray or two.

## How far from the crosshair is close, as a share of the way from there to the
## top of the screen. Aiming zooms in, so then it is a smaller angle.
const CLOSE := 0.25
## And how far out somebody is still on the screen at all.
const ON_SCREEN := 1.4
const BODY := 0.3 ## metres from the middle of somebody to their side
const LAST_TICKS := 5 * NetConfig.TICK_RATE
const LOOK_EVERY := 15 ## ticks

var server: GameServer
var total := 0
var _until := {} ## pid of everybody spotted -> the tick it wears off
var _away := {} ## pid of those of them who were out of view when last looked for
var _seer := {} ## pid of everybody spotted -> pid of whoever saw them last
var _spotter := {} ## pid of everybody spotted -> the ServerPlayer who marked them
var changed := false ## there is news to send


func has(pid: int) -> bool:
	return _until.has(pid)


## Who gets the credit for `q` being marked: whoever pressed the key first. It
## stays theirs until the mark is gone, however often others press it, unless
## they leave or change sides. null if there is nobody.
func spotter_of(q: ServerPlayer) -> ServerPlayer:
	var by: ServerPlayer = _spotter.get(q.pid)
	return by if by != null and server.players.get(by.pid) == by and by.team != q.team else null


## `p` pressed the key. `lag` is how many ticks ago the others stood where `p`
## saw them.
func spot(p: ServerPlayer, lag: float) -> void:
	for q: ServerPlayer in server.players.values():
		if q.team == p.team or not q.state.alive:
			continue
		q.history_at(server.tick - lag)
		if not q.hist_alive or not sees(p.state, CLOSE, q.hist_pos, q.hist_crouch, q.hist_yaw, q.hist_tilt):
			continue
		if not _until.has(q.pid):
			total += 1
			changed = true
		elif _away.erase(q.pid):
			changed = true
		if spotter_of(q) == null:
			_spotter[q.pid] = p
		_until[q.pid] = server.tick + LAST_TICKS
		_seer[q.pid] = p.pid


## Once a tick: who is still in view, who no longer counts, and the news of it.
func update() -> void:
	for pid: int in _until.keys():
		var q: ServerPlayer = server.players.get(pid)
		var look := (server.tick + pid) % LOOK_EVERY == 0
		if q == null or not q.state.alive:
			_forget(pid)
		elif look and _in_view(q):
			_until[pid] = server.tick + LAST_TICKS
			if _away.erase(pid):
				changed = true
		elif server.tick >= _until[pid]:
			_forget(pid)
		elif look and not _away.has(pid):
			_away[pid] = true
			changed = true
	if changed:
		_tell_everyone()


func clear() -> void:
	for pid: int in _until.keys():
		_forget(pid)
	if changed:
		_tell_everyone()


func _tell_everyone() -> void:
	changed = false
	for p: ServerPlayer in server.players.values():
		if not p.is_bot:
			server.transport.send(p.peer, news_for(p), true)


## The whole list of enemies that `p` sees marked, each with the time it has
## left, and whether they are marked themselves. It only goes out when that may
## have changed: nobody needs telling that a mark is still wearing off.
func news_for(p: ServerPlayer) -> PackedByteArray:
	var marked := PackedByteArray()
	for pid: int in _until:
		var q: ServerPlayer = server.players.get(pid)
		if q != null and q.team != p.team:
			marked.append(pid)
			marked.append(ceili((_until[pid] - server.tick) * 0.5) if _away.has(pid) else Protocol.MARK_HELD)
	var w := Protocol.writer(Protocol.S_SPOTTED)
	w.put_u8(1 if _until.has(p.pid) else 0)
	w.put_u8(marked.size() / 2)
	w.put_data(marked)
	return w.data_array


## Whether a player in state `st` has somebody within `share` of the way to the
## top of their screen, with nothing solid in between.
func sees(st: PlayerState, share: float, feet: Vector3, crouch_t: float, yaw: float, tilt: float) -> bool:
	var eye := st.eye_pos()
	var ahead := DetRng.cone(st.yaw, st.pitch, 0.0, 0)
	var along := (Hitbox.chest(feet, crouch_t, yaw, tilt) - eye).dot(ahead)
	if along <= 0.0:
		return false
	var at := eye + ahead * along
	var off := maxf(at.distance_to(Hitbox.nearest(feet, crouch_t, yaw, tilt, at)) - BODY, 0.0)
	var fov := lerpf(80.0, st.def().ads_fov, st.aim_t)
	return off <= along * share * tan(deg_to_rad(fov * 0.5)) and server.probe.sees(eye, feet, crouch_t, yaw, tilt)


## Whether anybody on the other side has `q` on their screen.
func _in_view(q: ServerPlayer) -> bool:
	var s := q.state
	var last: ServerPlayer = server.players.get(_seer.get(q.pid, -1))
	if last != null and last.team != q.team and last.state.alive and sees(last.state, ON_SCREEN, s.pos, s.crouch_t, s.yaw, s.lie_tilt):
		return true
	for p: ServerPlayer in server.players.values():
		if p != last and p.team != q.team and p.state.alive and sees(p.state, ON_SCREEN, s.pos, s.crouch_t, s.yaw, s.lie_tilt):
			_seer[q.pid] = p.pid
			return true
	return false


func _forget(pid: int) -> void:
	_until.erase(pid)
	_away.erase(pid)
	_seer.erase(pid)
	_spotter.erase(pid)
	changed = true
