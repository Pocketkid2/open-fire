class_name Protocol
extends RefCounted
## Wire format. Every packet starts with one byte naming its type. All numbers
## are little-endian. See docs/NETCODE.md for the reasoning behind the layout.

# --- client to server
const C_HELLO := 1 ## u16 protocol, string build id (BuildInfo.id), string name (up to here the same in every version), loadout, u8 team (ANY_TEAM = no preference), string id of this copy of the game (Settings.player_id), and after S_PASSWORD: Door.answer(), 32 bytes
const C_INPUT := 2 ## u32 newest seq, u8 count, then `count` commands, newest first
const C_PING := 3 ## u32 client msec
const C_LOADOUT := 4 ## loadout, used from the next spawn
const C_TEAM := 5 ## u8 team: asks to change sides
const C_SPAWN := 7 ## u8 flags: SPAWN_AUTO, SPAWN_NOW
const C_VOTE := 6 ## what they want next: u8 VOTE_MAP and a u8 place in MapDB.ballot(), or VOTE_MODE and a u8 GameMode (NO_VOTE takes the vote back)
const C_LEAVE := 8 ## leaving on purpose; who goes without this has lost the connection
const C_ADMIN := 9 ## u8 what (ADMIN_...), then ADMIN_PROVE: Door.answer(), 32 bytes. ADMIN_KICK, ADMIN_BAN: u8 pid, string name. ADMIN_LIFT: string Door.Ban.key(). ADMIN_WATCH: u8 pid, NO_PLAYER for nobody any more

# --- server to client
const S_WELCOME := 16
const S_REJECT := 17 ## string reason, and if it is for the version: string build id (the same in every version)
const S_JOIN := 18 ## roster entry
const S_LEAVE := 19 ## u8 pid, u8 how: LEFT, or thrown out: KICKED or BANNED
const S_SNAPSHOT := 20
const S_SHOT := 21 ## u8 pid, u8 weapon, v3 origin, u8 n, n x packed direction
const S_HIT := 22 ## to the shooter: u8 victim, u8 damage, u8 zone, u8 killed
const S_HURT := 23 ## to the victim: u8 attacker, u8 damage, v3 from
const S_DEATH := 24 ## u8 victim, u8 killer (255 = none), u8 weapon, u8 headshot, distance, u8 has drop, then the drop (AmmoDrop.write)
const S_PONG := 25 ## u32 client msec, echoed
const S_SCORES := 26 ## u8 n, n x (u8 pid, u16 score, u16 kills, u16 deaths, u16 ping)
const S_ROUND := 27 ## u8 phase, u8 winner (255 = draw), u16 seconds, DayClock, and what the round is about: u8 GameMode, u16 score that ends it, u8 n, n x u8 place in the map's list of places to take
const S_LOADOUT := 28 ## u8 pid, loadout: what that player spawned with
const S_LOOT := 29 ## loose rounds picked up: u16 drop, u16 rounds left x2, u8 pid, u16 rounds taken x2
const S_GRENADE := 30 ## a grenade leaving a hand (Grenade.write)
const S_EXPLODE := 31 ## u16 grenade, then what goes off (Zone.write_blast)
const S_AWARD := 32 ## to the player who earned it: u8 reason, u16 points, u8 pid it was about, distance
const S_SWAP := 33 ## a gun exchanged with one on the ground: u8 pid, loadout they now carry, the drop as it now is
const S_DROP_GONE := 34 ## u16 drop: cleared away before its time
const S_GLASS := 35 ## a window breaking: u16 pane, v3 where, packed direction the pieces are thrown
const S_TEAM := 36 ## the answer to C_TEAM, to whoever asked: u8 the side they are on now, string why not ("" when it was done)
const S_VOTES := 37 ## votes for the next map, in the order of MapDB.ballot(): u8 your own (NO_VOTE = none), u8 n, n x u8 votes. Then the same for the next GameMode
const S_MAP := 38 ## the match moves to another map, or the teams change ends on this one: string name, u8 1 if ends are swapped, u8 seconds until the round starts there, u8 GameMode of that round
const S_SPOTTED := 39 ## who is spotted right now: u8 whether you are, u8 n, n x (u8 pid of an enemy who is, u8 how long for: MARK_HELD or half the ticks left)
const S_POINT := 40 ## u8 pid: they pressed the key to spot, so their arm goes up
const S_STUCK := 41 ## u16 grenade, u8 pid it stuck to (255 = it falls off), v3 where on them, or where it falls from
const S_DAZZLED := 42 ## to whoever a flash blinded: u8 for how long, in fiftieths of a second
const S_AIM := 44 ## to admins: how people shoot. u8 n, n x (u8 pid, u32 shots, u8 how many in a hundred of the last ones hit, u8 and of those in the head, u8 AimRecord signs)
const S_ADMIN := 43 ## the answer to C_ADMIN: u8 whether you are an admin, string what to say about it, u8 n, n x (string key, string name, string day) of the bans, newest first

const S_PASSWORD := 45 ## the answer to C_HELLO if the server has a password: 16 bytes to say hello again with, u8 1 if what came with the last one was wrong

const LEFT := 0
const KICKED := 1
const BANNED := 2

const ADMIN_PROVE := 0
const ADMIN_KICK := KICKED
const ADMIN_BAN := BANNED
const ADMIN_LIFT := 3
const ADMIN_WATCH := 4

## Why points were given (S_AWARD).
const AWARD_KILL := 0
const AWARD_ASSIST := 1 ## hurt someone who then died to something else
const AWARD_TEAM := 2 ## added to the team's score; `points` is the team's gain, the player's own score does not move
## Extra points for how a kill was made, each sent on its own right after it.
const AWARD_LONGSHOT := 3
const AWARD_SNIPE := 4
const AWARD_HEADSHOT := 5
const AWARD_MELEE := 6
const AWARD_COLLATERAL := 7 ## the same shot had killed someone else already
const AWARD_SPOT := 8 ## had spotted someone who was then killed by somebody else
const AWARD_TAKEN := 9 ## stood in a point, or on the hill, as their team took it
const AWARD_HOLD := 10 ## and for staying in it, again and again
const AWARD_DEFEND := 11 ## killed somebody near it from inside, or who was in it to take it

## Somebody has them in view, so the mark is not wearing off (S_SPOTTED).
const MARK_HELD := 255

const NO_PLAYER := 255
const NOT_SAID := 255 ## the health of anybody but your killer
const ANY_TEAM := 255
const NO_VOTE := 255
const VOTE_MAP := 0
const VOTE_MODE := 1

## How a player wants to come back after a death (C_SPAWN).
const SPAWN_AUTO := 1 ## as soon as the wait is over, every time
const SPAWN_NOW := 2 ## this once, when the wait is over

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


## How far a bullet flew, in tenths of a metre. 0 means it was not a bullet.
static func put_distance(w: StreamPeerBuffer, metres: float) -> void:
	w.put_u16(clampi(roundi(metres * 10.0), 0, 65535))


static func get_distance(r: StreamPeerBuffer) -> float:
	return r.get_u16() / 10.0


## A distance as it is shown: rounded for the wire first, so the server and
## whoever it tells agree on the metre.
static func whole_metres(metres: float) -> int:
	return roundi(roundi(metres * 10.0) / 10.0)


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


## How crouch_t (0 to 2) and lie_tilt (up to 0.8 either way) fit in a byte each.
const CROUCH_STEPS := 120.0
const TILT_STEPS := 150.0


## One remote player as other clients see it: enough to draw and animate, no more.
## Their health is only for whom they have killed.
static func put_entity(w: StreamPeerBuffer, pid: int, st: PlayerState, with_health := false) -> void:
	w.put_u8(pid)
	w.put_u16(st.flags())
	put_v3(w, st.pos)
	w.put_16(clampi(roundi(st.vel.x * 100.0), -32767, 32767))
	w.put_16(clampi(roundi(st.vel.y * 100.0), -32767, 32767))
	w.put_16(clampi(roundi(st.vel.z * 100.0), -32767, 32767))
	w.put_u16(roundi(wrapf(st.yaw, 0.0, TAU) / TAU * 65535.0) & 0xFFFF)
	w.put_16(clampi(roundi(st.pitch / (PI * 0.5) * 32767.0), -32767, 32767))
	w.put_u8(clampi(st.health, 0, 100) if with_health else NOT_SAID)
	w.put_u8(st.weapon_id())
	w.put_u8(roundi(st.crouch_t * CROUCH_STEPS))
	w.put_8(roundi(st.lie_tilt * TILT_STEPS))
	w.put_u8(roundi(st.aim_t * 255.0))
	w.put_u8(st.spawn_count)


static func roster_entry(w: StreamPeerBuffer, pid: int, team: int, is_bot: bool, pname: String, score: int, kills: int, deaths: int, st: PlayerState) -> void:
	w.put_u8(pid)
	w.put_u8(team)
	w.put_u8(1 if is_bot else 0)
	w.put_utf8_string(pname)
	w.put_u16(mini(score, 65535))
	w.put_u16(kills)
	w.put_u16(deaths)
	put_loadout(w, st.loadout())


const LOADOUT_SIZE := 12


## `lo` is [primary, its attachments, sidearm, its attachments, melee, grenade].
static func put_loadout(w: StreamPeerBuffer, lo: PackedInt32Array) -> void:
	w.put_u8(lo[0])
	w.put_u32(lo[1])
	w.put_u8(lo[2])
	w.put_u32(lo[3])
	w.put_u8(lo[4])
	w.put_u8(lo[5])


static func get_loadout(r: StreamPeerBuffer) -> PackedInt32Array:
	var lo := PackedInt32Array()
	lo.append(r.get_u8())
	lo.append(r.get_u32())
	lo.append(r.get_u8())
	lo.append(r.get_u32())
	lo.append(r.get_u8())
	lo.append(r.get_u8())
	return lo
