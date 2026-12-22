class_name AmmoDrop
extends RefCounted
## The ammunition a player was carrying, left where they fell. Anyone alive
## can walk up and take the rounds that fit a weapon they carry.
##
## The server owns the list and decides every pickup; clients keep a copy so
## they can show the prompt and the dropped weapon. Both use offer() so the
## prompt always promises exactly what the server will give.

const LIFE_TICKS := 30 * NetConfig.TICK_RATE
const REACH := 2.4 ## metres along the ground
const REACH_UP := 1.8

var id := 0
var pos := Vector3.ZERO
## The two weapons the rounds came from, and how many rounds of each are left.
var weapons := PackedInt32Array([0, 0])
var rounds := PackedInt32Array([0, 0])
## Which of the two was in the player's hands, and its attachments.
var held := 0
var held_mods := 0
var born_tick := 0


static func from_state(st: PlayerState, p_id: int, tick: int) -> AmmoDrop:
	var d := AmmoDrop.new()
	d.id = p_id
	d.pos = st.pos
	d.weapons = PackedInt32Array([st.wpn_a, st.wpn_b])
	d.rounds = PackedInt32Array([st.ammo_a + st.reserve_a, st.ammo_b + st.reserve_b])
	# With the knife out, the gun left lying there is the primary.
	d.held = st.slot if st.slot < 2 else 0
	d.held_mods = st.mods_a if d.held == 0 else st.mods_b
	d.born_tick = tick
	return d


func empty() -> bool:
	return rounds[0] <= 0 and rounds[1] <= 0


func expired(tick: int) -> bool:
	return tick - born_tick > LIFE_TICKS


func held_weapon() -> int:
	return weapons[held]


func in_reach(feet: Vector3) -> bool:
	var d := feet - pos
	return Vector2(d.x, d.z).length_squared() <= REACH * REACH and absf(d.y) <= REACH_UP


## Rounds `st` would get for its primary and its sidearm: [primary, sidearm].
## A weapon takes only its own ammo type and only what it has room to carry.
func offer(st: PlayerState) -> PackedInt32Array:
	return _move(st, false)


## Hand the rounds over. Returns what offer() would have.
func take(st: PlayerState) -> PackedInt32Array:
	return _move(st, true)


func _move(st: PlayerState, apply: bool) -> PackedInt32Array:
	var got := PackedInt32Array([0, 0])
	var left := rounds.duplicate()
	for s in 2:
		var def := WeaponDB.get_def(st.wpn_a if s == 0 else st.wpn_b)
		var have := (st.ammo_a + st.reserve_a) if s == 0 else (st.ammo_b + st.reserve_b)
		var room := maxi(def.max_rounds() - have, 0)
		for i in 2:
			if room <= 0 or left[i] <= 0 or WeaponDB.get_def(weapons[i]).ammo_type != def.ammo_type:
				continue
			var n := mini(room, left[i])
			left[i] -= n
			room -= n
			got[s] += n
	if apply:
		rounds = left
		st.reserve_a += got[0]
		st.reserve_b += got[1]
	return got


func write(w: StreamPeerBuffer, tick: int) -> void:
	w.put_u16(id)
	w.put_float(pos.x)
	w.put_float(pos.y)
	w.put_float(pos.z)
	w.put_u8(weapons[0])
	w.put_u16(clampi(rounds[0], 0, 65535))
	w.put_u8(weapons[1])
	w.put_u16(clampi(rounds[1], 0, 65535))
	w.put_u8(held)
	w.put_u16(held_mods)
	w.put_u16(clampi(tick - born_tick, 0, 65535))


## `tick` is the reader's idea of the current tick; the drop's age is on the wire.
static func read(r: StreamPeerBuffer, tick: int) -> AmmoDrop:
	var d := AmmoDrop.new()
	d.id = r.get_u16()
	var x := r.get_float()
	var y := r.get_float()
	var z := r.get_float()
	d.pos = Vector3(x, y, z)
	d.weapons[0] = r.get_u8()
	d.rounds[0] = r.get_u16()
	d.weapons[1] = r.get_u8()
	d.rounds[1] = r.get_u16()
	d.held = r.get_u8() & 1
	d.held_mods = r.get_u16()
	d.born_tick = tick - r.get_u16()
	return d
