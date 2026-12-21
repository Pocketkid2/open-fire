class_name Protocol
extends RefCounted
## Wire format. Every packet starts with one byte naming its type. All numbers
## are little-endian. See docs/NETCODE.md for the reasoning behind the layout.

# --- client to server
const C_HELLO := 1 ## u16 protocol, string name, u8 primary (255 = any)
const C_INPUT := 2 ## u32 newest seq, u8 count, then `count` commands, newest first
const C_PING := 3 ## u32 client msec
const C_LOADOUT := 4 ## u8 primary, used from the next spawn

# --- server to client
const S_WELCOME := 16
const S_REJECT := 17 ## string reason
const S_JOIN := 18 ## roster entry
const S_LEAVE := 19 ## u8 pid
const S_SNAPSHOT := 20
const S_SHOT := 21 ## u8 pid, u8 weapon, v3 origin, u8 n, n x packed direction
const S_HIT := 22 ## to the shooter: u8 victim, u8 damage, u8 zone, u8 killed
const S_HURT := 23 ## to the victim: u8 attacker, u8 damage, v3 from
const S_DEATH := 24 ## u8 victim, u8 killer (255 = none), u8 weapon, u8 headshot
const S_PONG := 25 ## u32 client msec, echoed
const S_SCORES := 26 ## u8 n, n x (u8 pid, u16 kills, u16 deaths, u16 ping)
const S_ROUND := 27 ## u8 phase, u8 winner (255 = draw), u16 seconds

const NO_PLAYER := 255

const PHASE_PLAYING := 0
const PHASE_INTERMISSION := 1

## Bytes per remote player in a snapshot.
const ENTITY_SIZE := 28


static func writer(type: int) -> StreamPeerBuffer:
	var w := StreamPeerBuffer.new()
	w.put_u8(type)
	return w


static func reader(data: PackedByteArray) -> StreamPeerBuffer:
	var r := StreamPeerBuffer.new()
	r.data_array = data
	return r


static func put_v3(w: StreamPeerBuffer, v: Vector3) -> void:
	w.put_float(v.x)
	w.put_float(v.y)
	w.put_float(v.z)


static func get_v3(r: StreamPeerBuffer) -> Vector3:
	var x := r.get_float()
	var y := r.get_float()
	var z := r.get_float()
	return Vector3(x, y, z)


## Unit vector in 6 bytes.
static func put_dir(w: StreamPeerBuffer, d: Vector3) -> void:
	w.put_16(clampi(roundi(d.x * 32767.0), -32767, 32767))
	w.put_16(clampi(roundi(d.y * 32767.0), -32767, 32767))
	w.put_16(clampi(roundi(d.z * 32767.0), -32767, 32767))


static func get_dir(r: StreamPeerBuffer) -> Vector3:
	var x := r.get_16() / 32767.0
	var y := r.get_16() / 32767.0
	var z := r.get_16() / 32767.0
	return Vector3(x, y, z).normalized()


## One remote player as other clients see it: enough to draw and animate, no more.
static func put_entity(w: StreamPeerBuffer, pid: int, st: PlayerState) -> void:
	w.put_u8(pid)
	w.put_u8(st.flags())
	put_v3(w, st.pos)
	w.put_16(clampi(roundi(st.vel.x * 100.0), -32767, 32767))
	w.put_16(clampi(roundi(st.vel.y * 100.0), -32767, 32767))
	w.put_16(clampi(roundi(st.vel.z * 100.0), -32767, 32767))
	w.put_u16(roundi(wrapf(st.yaw, 0.0, TAU) / TAU * 65535.0) & 0xFFFF)
	w.put_8(clampi(roundi(st.pitch / (PI * 0.5) * 127.0), -127, 127))
	w.put_u8(clampi(st.health, 0, 255))
	w.put_u8(st.weapon_id())
	w.put_u8(roundi(st.crouch_t * 255.0))
	w.put_u8(roundi(st.aim_t * 255.0))
	w.put_u8(st.spawn_count)


static func roster_entry(w: StreamPeerBuffer, pid: int, team: int, is_bot: bool, pname: String, kills: int, deaths: int) -> void:
	w.put_u8(pid)
	w.put_u8(team)
	w.put_u8(1 if is_bot else 0)
	w.put_utf8_string(pname)
	w.put_u16(kills)
	w.put_u16(deaths)
