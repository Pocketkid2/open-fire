class_name ClientPlayer
extends RefCounted
## Another player as this client knows them: roster details plus a short buffer
## of server snapshots. Remote players are drawn slightly in the past, blended
## between two real snapshots, so their motion is smooth however unevenly
## packets arrive.

const CLIMB_STEPS := 2.1 ## a metre up a ladder is as many footfalls as this many on the ground
const MAX_SNAPS := 40
const MAX_EXTRAPOLATE_TICKS := 6.0

var pid := 0
var name := "?"
var team := 0
var known := false ## the server has told us their name and side
var is_bot := false
var score := 0
var kills := 0
var deaths := 0
var ping := 0
## For admins only, how they shoot: shots, how many in a hundred of the last ones hit,
## how many of those in the head, and AimRecord signs. Empty for bots.
var shooting := PackedInt32Array()
var model: CharacterModel
## What they spawned with, announced by the server at each spawn.
var wpn_a := 0
var mods_a := 0
var wpn_b := 0
var mods_b := 0
var melee := 0
var nade := 0
## Set when the server announces this player's death, until the body has been
## dropped: where the shot came from, what fired it, and what they left behind.
var death_from := Vector3.INF
var death_weapon := 0
var death_headshot := false
var death_drop := 0


## The name as shown on screen. Bots are marked so nobody mistakes one for a
## person. Use this everywhere a player's name is displayed.
func label() -> String:
	return "[BOT] " + name if is_bot else name

# Snapshot buffer, oldest first.
var _tick := PackedInt32Array()
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _pitch := PackedFloat32Array()
var _crouch := PackedFloat32Array()
var _tilt := PackedFloat32Array()
var _aim := PackedFloat32Array()
var _flags := PackedInt32Array()
var _spawn := PackedByteArray()

# Latest values, not interpolated.
var health := -1 ## -1 as long as the server does not say
var weapon := 0
var has_data := false ## there is somebody to show
## The first snapshot in a row without them, or -1: the server only tells of enemies
## who could be seen or heard.
var gone := -1

# Sampled for the current frame.
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var crouch_t := 0.0
var lie_tilt := 0.0
var aim_t := 0.0
var flags := 0
var alive := false
var spawn_count := -1
var step_distance := 0.0
var was_sliding := false
## Set when the server announces this player's death. Death notices are
## reliable and arrive ahead of the interpolated snapshots, so this lets the
## body drop the moment the kill is confirmed instead of 100 ms later.
var death_mark := -1


func push(tick: int, p: Vector3, v: Vector3, p_yaw: float, p_pitch: float, p_flags: int, p_crouch: float, p_tilt: float, p_aim: float, p_spawn: int) -> void:
	if not _tick.is_empty() and tick <= _tick[_tick.size() - 1]:
		return
	gone = -1
	if _tick.size() >= MAX_SNAPS:
		_tick.remove_at(0)
		_pos.remove_at(0)
		_vel.remove_at(0)
		_yaw.remove_at(0)
		_pitch.remove_at(0)
		_crouch.remove_at(0)
		_tilt.remove_at(0)
		_aim.remove_at(0)
		_flags.remove_at(0)
		_spawn.remove_at(0)
	_tick.append(tick)
	_pos.append(p)
	_vel.append(v)
	_yaw.append(p_yaw)
	_pitch.append(p_pitch)
	_crouch.append(p_crouch)
	_tilt.append(p_tilt)
	_aim.append(p_aim)
	_flags.append(p_flags)
	_spawn.append(p_spawn)
	has_data = true


## The snapshot of `tick` does not have them.
func miss(tick: int) -> void:
	if gone < 0 and has_data:
		gone = tick


## Nothing is known of them any more: they are not lying there, they are out of sight.
func _vanish() -> void:
	gone = -1
	has_data = false
	alive = false
	was_sliding = false
	_tick.clear()
	_pos.clear()
	_vel.clear()
	_yaw.clear()
	_pitch.clear()
	_crouch.clear()
	_tilt.clear()
	_aim.clear()
	_flags.clear()
	_spawn.clear()


## Work out where this player is at `render_tick` and fill the sampled fields.
func sample(render_tick: float) -> void:
	if gone >= 0 and render_tick >= gone and not (alive and spawn_count == death_mark):
		_vanish() # but whoever has just been killed falls first
	var n := _tick.size()
	if n == 0:
		return
	var prev_pos := pos
	var was_alive := alive
	var prev_spawn := spawn_count
	# Find the newest snapshot at or before render_tick.
	var i := n - 1
	while i > 0 and _tick[i] > render_tick:
		i -= 1
	if i == n - 1 or _tick[i] > render_tick:
		_take(i)
		if alive:
			# Ran out of snapshots: coast on the last known velocity for a moment. Or
			# they are only just in sight, and came from somewhere.
			pos += vel * clampf(render_tick - _tick[i], -MAX_EXTRAPOLATE_TICKS, MAX_EXTRAPOLATE_TICKS) * NetConfig.TICK_DT
	else:
		var j := i + 1
		if _spawn[i] != _spawn[j] or (_flags[i] & PlayerState.F_ALIVE) != (_flags[j] & PlayerState.F_ALIVE):
			# Never glide between a death spot and a spawn point.
			_take(i)
		else:
			var f := clampf((render_tick - _tick[i]) / float(_tick[j] - _tick[i]), 0.0, 1.0)
			pos = _pos[i].lerp(_pos[j], f)
			vel = _vel[i].lerp(_vel[j], f)
			yaw = lerp_angle(_yaw[i], _yaw[j], f)
			pitch = lerpf(_pitch[i], _pitch[j], f)
			crouch_t = lerpf(_crouch[i], _crouch[j], f)
			lie_tilt = lerpf(_tilt[i], _tilt[j], f)
			aim_t = lerpf(_aim[i], _aim[j], f)
			flags = _flags[i]
			alive = flags & PlayerState.F_ALIVE != 0
			spawn_count = _spawn[i]
	if alive and spawn_count == death_mark:
		alive = false
	if alive and was_alive and prev_spawn == spawn_count and flags & PlayerState.F_ON_FLOOR != 0:
		step_distance += Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length()
	elif alive and was_alive and prev_spawn == spawn_count and flags & PlayerState.F_CLIMBING != 0:
		step_distance += absf(pos.y - prev_pos.y) * CLIMB_STEPS
	else:
		step_distance = 0.0 if not alive else step_distance


func _take(i: int) -> void:
	pos = _pos[i]
	vel = _vel[i]
	yaw = _yaw[i]
	pitch = _pitch[i]
	crouch_t = _crouch[i]
	lie_tilt = _tilt[i]
	aim_t = _aim[i]
	flags = _flags[i]
	alive = flags & PlayerState.F_ALIVE != 0
	spawn_count = _spawn[i]


func set_loadout(lo: PackedInt32Array) -> void:
	wpn_a = lo[0]
	mods_a = lo[1]
	wpn_b = lo[2]
	mods_b = lo[3]
	melee = lo[4]
	nade = lo[5]


## Attachments on whichever of this player's weapons has the id `weapon_id`.
func mods_for(weapon_id: int) -> int:
	if weapon_id == wpn_a:
		return mods_a
	return mods_b if weapon_id == wpn_b else 0


## The weapon in hand as the last snapshot gave it, with its attachments.
func held_def() -> WeaponDef:
	return WeaponDB.get_def(weapon, mods_for(weapon))


## Not to be drawn again until they next spawn.
func mark_dead() -> void:
	if not _spawn.is_empty():
		death_mark = _spawn[_spawn.size() - 1]


func chest() -> Vector3:
	return Hitbox.chest(pos, crouch_t, yaw, lie_tilt)
