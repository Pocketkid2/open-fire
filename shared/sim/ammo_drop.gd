class_name AmmoDrop
extends RefCounted
## What a player was carrying, left where they fell: the gun they held and
## the loose rounds for both their weapons.
##
## Walking over it is enough to take the loose rounds that fit a weapon you
## carry. While the gun lies there, anyone can also swap the gun in their
## hands for it (the "use" key): the gun comes with whatever is in its
## magazine and its own spare rounds, and the one put down takes its place
## here with its own. So a swap can always be undone by swapping back.
##
## The server owns the list and decides every pickup and swap; clients keep a
## copy so they can show the prompt and the weapon on the ground. Both use the
## same functions, so the prompt promises exactly what the server will do.

const LIFE_TICKS := 30 * NetConfig.TICK_RATE
const REACH := 2.4 ## metres along the ground
const REACH_UP := 1.8

var id := 0
var pos := Vector3.ZERO
## The two weapons the rounds came from, and how many rounds of each are left.
## These are the loose rounds: anyone with a weapon of that ammo type takes them.
var weapons := PackedInt32Array([0, 0])
var rounds := PackedInt32Array([0, 0])
## Which of the two is the gun on the ground, its attachments, and the rounds
## in its magazine. Those stay in the gun and go to whoever swaps for it.
var held := 0
var held_mods := 0
var mag := 0
## What is left for the gun under that one: loaded, and to load.
var under := PackedInt32Array([0, 0])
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
	d.mag = st.ammo_a if d.held == 0 else st.ammo_b
	d.rounds[d.held] -= d.mag
	if d.held == 0:
		d.under = PackedInt32Array([st.ammo_u, st.reserve_u])
	d.born_tick = tick
	return d


## No loose rounds left. The gun may still be there to swap for.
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
		var def := WeaponDB.get_def(st.wpn_a, st.mods_a) if s == 0 else WeaponDB.get_def(st.wpn_b, st.mods_b)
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


## Which of `st`'s weapons a swap would put down: the one in hand, or with
## the knife out, the one of the same kind as the gun on the ground.
func swap_slot(st: PlayerState) -> int:
	if st.slot < 2:
		return st.slot
	return 1 if WeaponDB.sidearms.has(weapons[held]) else 0


## Whether `st` may swap for the gun on the ground right now. There is no
## point swapping for the very same gun, and no hands free mid-throw or mid-swing.
func can_swap(st: PlayerState) -> bool:
	if not st.alive or st.hands_full():
		return false
	var s := swap_slot(st)
	var mine := st.wpn_a if s == 0 else st.wpn_b
	var mine_mods := st.mods_a if s == 0 else st.mods_b
	return mine != weapons[held] or mine_mods != held_mods


## Exchange the gun on the ground for one of `st`'s. Each gun keeps what is in
## its magazine and brings its own spare rounds. The drop moves to where the
## exchange happened and its time on the ground starts again.
func swap(st: PlayerState, tick: int) -> void:
	var s := swap_slot(st)
	var got_id := weapons[held]
	var got_mods := held_mods
	var got_mag := mag
	var got_spare := rounds[held]
	if s == 0:
		weapons[held] = st.wpn_a
		held_mods = st.mods_a
		mag = st.ammo_a
		rounds[held] = st.reserve_a
		var got_under := under
		under = PackedInt32Array([st.ammo_u, st.reserve_u])
		st.wpn_a = got_id
		st.mods_a = got_mods
		st.ammo_a = got_mag
		st.reserve_a = got_spare
		st.ammo_u = got_under[0]
		st.reserve_u = got_under[1]
	else:
		weapons[held] = st.wpn_b
		held_mods = st.mods_b
		mag = st.ammo_b
		rounds[held] = st.reserve_b
		st.wpn_b = got_id
		st.mods_b = got_mods
		st.ammo_b = got_mag
		st.reserve_b = got_spare
	# The new gun comes up like any weapon being drawn.
	WeaponSim.draw(st, s)
	st.snap_floats()
	pos = st.pos
	born_tick = tick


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
	w.put_u32(held_mods)
	w.put_u8(clampi(mag, 0, 255))
	w.put_u8(under[0] | under[1] << 4)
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
	d.held_mods = r.get_u32()
	d.mag = r.get_u8()
	var hung := r.get_u8()
	d.under = PackedInt32Array([hung & 0xF, hung >> 4])
	d.born_tick = tick - r.get_u16()
	return d
